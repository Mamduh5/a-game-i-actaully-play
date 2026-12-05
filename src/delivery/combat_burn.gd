class_name CombatBurn
extends RefCounted
## One owner's continuous Burn on one target life. Potency and tick phase
## persist across ordinary refresh. Only a stronger transfer can replace it.

const FAMILY := &"R04.burn"
const FINAL_RESONANCE := &"P16.final_resonance"
const RESONANCE_SCALE_TICKS := 180
const RESONANCE_MAX_TICKS := 360

class Application:
	var offense: CombatAction.Component
	var duration: int
	var period: int
	var growth: Quantity
	var cap: Quantity
	var final_resonance: bool

	func is_valid() -> bool:
		return (offense != null and offense.is_valid() and offense.kind == CombatAction.Damage.MAGICAL
			and offense.base.sign_value > 0 and offense.penetration.sign_value == 0 and period > 0 and duration >= period
			and growth != null and growth.sign_value >= 0 and cap != null and cap.compare(Quantity.from_count(1)) >= 0)

	func copy() -> Application:
		var result := Application.new()
		result.offense = offense.copy()
		result.duration = duration
		result.period = period
		result.growth = growth
		result.cap = cap
		result.final_resonance = final_resonance
		return result

class Tick:
	var _burn: CombatBurn
	var _revision: int
	var due: CombatDeliverySchedule.Due
	var unmitigated: Quantity
	var origin: CombatOrigin
	var source: StringName
	var source_life: int

class Transfer:
	var potency: Quantity
	var duration: int
	var period: int
	var growth: Quantity
	var cap: Quantity

var _target: StringName
var _life: int
var _source: StringName
var _source_life: int
var _origin: CombatOrigin
var _clock: CombatDeliverySchedule
var _ignition: CombatInstant
var _potency: Quantity
var _potency_intensity: Quantity
var _growth: Quantity
var _maximum: Quantity
var _revision: int
var _resonance_source_visit := -1
var _resonance_target_visit := -1


static func ignite(hit: CombatKernel.Hit, now: CombatInstant, potency: Quantity,
		duration: int, period: int, intensity_per_tick: Quantity, maximum_intensity: Quantity) -> CombatBurn:
	if (not _accepted(hit, now) or potency == null or potency.sign_value <= 0
			or intensity_per_tick == null or intensity_per_tick.sign_value < 0 or maximum_intensity == null
			or maximum_intensity.compare(Quantity.from_count(1)) < 0):
		return null
	var clock := CombatDeliverySchedule.create(now, duration, period)
	if clock == null:
		return null
	var result := CombatBurn.new()
	result._clock = clock
	result._ignition = now
	result._target = hit.target
	result._life = hit.target_life
	result._source = hit.source
	result._source_life = hit.source_life
	result._origin = hit.origin.copy()
	result._potency = potency
	result._growth = intensity_per_tick
	result._maximum = maximum_intensity
	return result


static func ignite_transfer(hit: CombatKernel.Hit, now: CombatInstant, offer: Transfer) -> CombatBurn:
	var burn := ignite(hit, now, offer.potency, offer.duration, offer.period, offer.growth, offer.cap)
	if burn != null:
		burn._potency_intensity = burn._intensity_at(burn._clock.next_tick)
	return burn if burn != null and burn._potency_intensity != null else null


func copy() -> CombatBurn:
	var result := CombatBurn.new()
	result._target = _target
	result._life = _life
	result._source = _source
	result._source_life = _source_life
	result._origin = _origin.copy()
	result._clock = _clock.copy()
	result._ignition = _ignition
	result._potency = _potency
	result._potency_intensity = _potency_intensity
	result._growth = _growth
	result._maximum = _maximum
	result._revision = _revision
	result._resonance_source_visit = _resonance_source_visit
	result._resonance_target_visit = _resonance_target_visit
	return result


func bind_resonance(source: CombatantState, target: CombatantState) -> void:
	if (source != null and source.is_alive() and source.life == _source_life and source.realm == target.realm
			and source.provenance == CombatOrigin.Provenance.SEAT and target.provenance == CombatOrigin.Provenance.SPAWN):
		_resonance_source_visit = source.realm_visit
		_resonance_target_visit = target.realm_visit


func can_resonate(source: CombatantState, target: CombatantState) -> bool:
	return (_resonance_source_visit >= 0 and source != null and source.is_alive() and source.life == _source_life
		and source.realm_visit == _resonance_source_visit and target.realm_visit == _resonance_target_visit
		and source.realm == target.realm)


func resonance_damage(at: CombatInstant) -> Quantity:
	return scaled_resonance(_tick_amount(_intensity_at(at)), at.completed_ticks_since(_ignition))


static func scaled_resonance(pulse: Quantity, age: int) -> Quantity:
	if age < 0 or pulse == null:
		return null
	var elapsed := Quantity.from_count(mini(age, RESONANCE_MAX_TICKS))
	return Quantity.quantize_ratio(pulse.multiply(elapsed), Quantity.from_count(RESONANCE_SCALE_TICKS))


func deadline() -> CombatInstant:
	var next := _clock.next_event()
	return next.instant if next != null else null


func target_life() -> int:
	return _life


func compress(tick: int) -> void:
	_clock.compress_step(tick)


func active_for(owner: CombatOrigin, at: CombatInstant, already_active: bool = false) -> bool:
	return (owner != null and owner.owner == _origin.owner and owner.provenance == _origin.provenance
		and _clock.active_at(at) and (not already_active or _ignition.order_against(at) == RealmCircleTime.Order.BEFORE))


func refresh(hit: CombatKernel.Hit, now: CombatInstant, duration: int) -> bool:
	return (_accepted(hit, now) and hit.target == _target and hit.target_life == _life
		and active_for(hit.origin, now) and _clock.refresh(now, duration))


func bounded_transfer(now: CombatInstant, share_basis_points: int) -> Transfer:
	var remaining := _clock.remaining_ticks_at(now)
	var basis := RunPreparation.BASIS_POINTS
	# Divide the whole part first so maximum-length schedules cannot overflow.
	@warning_ignore("integer_division")
	var duration := remaining / basis * share_basis_points + (remaining % basis) * share_basis_points / basis
	if duration <= 0:
		return null
	var result := Transfer.new()
	result.duration = duration
	result.period = _clock.interval_ticks
	result.growth = _growth
	result.cap = _maximum
	var current := _tick_amount(_intensity_at(now))
	if current != null:
		result.potency = current.multiply(Quantity.from_count(share_basis_points, 4))
	return result


## The amount is the donor's bounded, already intensity-adjusted tick.
## Anchor it to the receiver's next cadence instant and retain later growth.
func transfer(cause: CombatOrigin, now: CombatInstant, duration: int, next_unmitigated: Quantity) -> bool:
	if not active_for(cause, now) or not cause.valid_for(now) or next_unmitigated == null:
		return false
	var intensity := _intensity_at(_clock.next_tick)
	var current := _tick_amount(intensity)
	if current == null or next_unmitigated.compare(current) <= 0:
		return false
	if not _clock.replace_remaining(now, duration):
		return false
	_potency = next_unmitigated
	_potency_intensity = intensity
	_revision += 1
	return true


func due_through(through: CombatInstant) -> Tick:
	var event := _clock.due_through(through)
	if event == null:
		return null
	var result := Tick.new()
	result._burn = self
	result._revision = _revision
	result.due = event
	result.origin = _origin.copy()
	result.source = _source
	result.source_life = _source_life
	if event.kind == CombatDeliverySchedule.Kind.TICK:
		result.unmitigated = _tick_amount(_intensity_at(event.instant))
		if result.unmitigated == null:
			return null
	return result


func settle(tick: Tick) -> bool:
	return tick != null and tick._burn == self and tick._revision == _revision and _clock.settle(tick.due)


func _intensity_at(instant: CombatInstant) -> Quantity:
	if instant == null:
		return null
	var age := instant.completed_ticks_since(_ignition)
	if age < 0:
		return null
	var growth := _growth.multiply(Quantity.from_count(age))
	var intensity := Quantity.from_count(1).add(growth) if growth != null else null
	if intensity != null and intensity.compare(_maximum) > 0:
		return _maximum
	return intensity


func _tick_amount(intensity: Quantity) -> Quantity:
	if intensity == null:
		return null
	if _potency_intensity == null:
		return _potency.multiply(intensity)
	if intensity.compare(_potency_intensity) == 0:
		return _potency
	return Quantity.quantize_ratio(_potency.multiply(intensity), _potency_intensity)


static func _accepted(hit: CombatKernel.Hit, now: CombatInstant) -> bool:
	return (hit != null and hit.accepted and not hit.eliminated and not hit.target.is_empty() and hit.target_life > 0
		and hit.origin != null and hit.origin.valid_for(now))
