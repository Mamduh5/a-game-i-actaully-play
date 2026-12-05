class_name BattleTempo
extends RefCounted
## One personal pool. A closed encounter step can earn one beat; an attack
## clock only receives credit while it is recovering from a paid activation.

const ID := &"P05"
const MAX_STACKS := 4
const DURATION := 90
const DECAY_INTERVAL := 30
const BEAT_BASIS_POINTS := [500, 750, 750, 1000, 1000]
const PEAK_DAMAGE_BASIS_POINTS := 2000
const AUTOMATIC_COOLDOWNS := [&"main_weapon", &"P02", &"P04"]

var _life: int
var _last_hit := -1
var _stacks: int
var _progressive_decay := false
var _retention := DURATION


## Remainder from rounding the prepared period up to a whole step. Keep it
## when adding a second rate category contribution to a clock in progress.
static func rounding_credit(period: int, prepared_bonus: int) -> int:
	var rate := RunPreparation.BASIS_POINTS + prepared_bonus
	return ((period % rate) * prepared_bonus) % rate


static func peak_damage(frequency_bonus: int, rank: int) -> Quantity:
	if rank < 5 or frequency_bonus != MAX_STACKS * BEAT_BASIS_POINTS[-1]:
		return null
	return Quantity.from_count(PEAK_DAMAGE_BASIS_POINTS, 4)


## Add one offense category to the newly committed component. Ongoing
## deliveries retain their held components when Tempo changes.
static func snapshot_peak_damage(component: CombatAction.Component, bonus: Quantity) -> void:
	if bonus == null:
		return
	var category := QuantityFormula.BonusCategory.new()
	category.values.append(bonus)
	component.categories.append(category)


func observe(hit: CombatKernel.Hit, owner: StringName, weapon: StringName, life: int, tick: int,
		rank: int = 1, lingering_rank: int = 0) -> void:
	if (rank < 1 or hit == null or hit.origin == null or hit.source != owner or hit.origin.owner != owner
			or hit.origin.provenance != CombatOrigin.Provenance.SEAT or hit.source_life != life
			or hit.parent != 0 or not hit.dealt_hostile_damage()
			or WeaponEchoStrike.is_copy_origin(hit.family, hit.origin.source_slot)
			or (hit.family == weapon and hit.origin.source_slot != 0)
			or (hit.family != weapon and hit.family not in [StarterWeapon.WHIP_RETRACTION, &"P01", &"P02", &"P03", &"P04"])):
		return
	if life == _life and tick <= _last_hit:
		return
	var available := _stacks_at(tick) if life == _life else 0
	_life = life
	_last_hit = tick
	_stacks = mini(available + 1, MAX_STACKS)
	_progressive_decay = rank >= 3
	_retention = StarterCombatRules.lingering_duration(DURATION, lingering_rank)


## A rank learned during the active window applies to its remaining beats.
## After ordinary expiry, only another eligible contact can start a pool.
func bonus(tick: int, life: int, rank: int) -> int:
	if rank < 1 or life != _life or tick <= _last_hit:
		return 0
	if rank >= 3 and tick - _last_hit <= _retention:
		_progressive_decay = true
	return _stacks_at(tick) * BEAT_BASIS_POINTS[mini(rank, BEAT_BASIS_POINTS.size()) - 1]


func _stacks_at(tick: int) -> int:
	var overdue := tick - _last_hit - _retention
	if overdue <= 0:
		return _stacks
	if not _progressive_decay:
		return 0
	@warning_ignore("integer_division")
	var expired := 1 + (overdue - 1) / DECAY_INTERVAL
	return maxi(0, _stacks - expired)
