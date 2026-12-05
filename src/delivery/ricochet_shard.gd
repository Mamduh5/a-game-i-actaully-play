class_name RicochetShard
extends RefCounted
## One paid original P13 flight. Geometry uses the same target and blocker
## order as other deliveries. The original launch retains its source life.

const FAMILY := &"P13"
const SPLINTER := &"P13.splinter"
const SLOT := 11
const REACH := 260.0
const STEP := 12.0
const RADIUS := 2.0
const PERIOD := 84
const LIFETIME := 28
const REBOUNDS := 2
const SPLINTER_PHASE := REBOUNDS + 1
const SPLINTER_REACH := 110.0
const SPLINTER_ANGLE := PI / 9.0
const HIT_LIMIT := 5
const TARGET_INTERVAL := 3
const BASE_DAMAGE := [0, 10, 12, 12, 14, 14]
const REBOUND_GAIN := [0, 0, 0, 3, 4, 4]

class ContactMemory:
	var life: int
	var due: CombatInstant

var _owner: StringName
var _rewards: RunRewardQueue
var _attack_period: int
var _kernel: CombatKernel
var _floor: RealmGeometry
var _targets: int
var _blockers: int
var _last_tick := -1
var _delivery: CombatDelivery
var _position: RealmSweep.Point
var _heading: RealmSweep.Point
var _remaining: float
var _reference_remaining: float
var _outer_edge: bool
var _launch_tick: int
var _launch_rank: int
var _segment: int
var _admitted: int
var _splinter_position: RealmSweep.Point
var _splinter_heading: RealmSweep.Point
var _splinter_remaining: float
var _splinter_reference_remaining: float
var _last_hits: Dictionary[StringName, ContactMemory] = {}


static func create(owner: StringName, rewards: RunRewardQueue, kernel: CombatKernel, floor: RealmGeometry,
		targets: int, blockers: int) -> RicochetShard:
	if rewards == null or rewards.bound_seat != owner or kernel == null or floor == null or targets <= 0 or blockers <= 0:
		return null
	var actor := kernel.actor_snapshot(owner)
	if actor == null or actor.owner != owner or actor.realm != floor.realm_id:
		return null
	var flight := RicochetShard.new()
	flight._owner = owner
	flight._rewards = rewards
	flight._attack_period = rewards.prepared_attack_period(PERIOD)
	flight._kernel = kernel
	flight._floor = floor
	flight._targets = targets
	flight._blockers = blockers
	return flight


func position() -> RealmSweep.Point:
	return PlayerControlState.copy_point(_position) if _position != null else null


func heading() -> RealmSweep.Point:
	return PlayerControlState.copy_point(_heading) if _heading != null else null


func splinter_position() -> RealmSweep.Point:
	return PlayerControlState.copy_point(_splinter_position) if _splinter_position != null else null


func splinter_heading() -> RealmSweep.Point:
	return PlayerControlState.copy_point(_splinter_heading) if _splinter_heading != null else null


func enter_arena(floor: RealmGeometry) -> void:
	_floor = floor
	_delivery = null
	_position = null
	_heading = null
	_splinter_position = null
	_splinter_heading = null
	_last_hits.clear()


func advance(tick: int, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	if tick <= 0 or tick >= RunAuthority.MAX_TICK or (_last_tick >= 0 and tick != _last_tick + 1):
		return false
	if _delivery == null and _rewards.active_form(FAMILY) == FAMILY:
		var owner := _kernel.actor_snapshot(_owner)
		if (owner != null and owner.is_alive() and owner.accepts_new_actions and owner.realm == _floor.realm_id
				and owner.cooldown_ready(FAMILY, CombatInstant.at_tick(tick))
				and tick <= RunAuthority.MAX_TICK - maxi(_attack_period, LIFETIME)):
			var start := _floor.circle_center(_owner, 0)
			if start == null:
				return false
			var spatial_rank := _rewards.rank(StarterCombatRules.SPATIAL_REACH)
			var reach := minf(StarterCombatRules.expanded_distance(REACH, spatial_rank), STEP * LIFETIME)
			var known := CombatDelivery.settled_known_hostiles(_kernel, _floor, candidates)
			var target := PlayerTargeting.new().attack_target(start, reach, known)
			if not target.is_empty():
				var aim := _floor.circle_center(target, 0)
				var heading := PlayerControlState.direction(start, aim, RealmSweep.Point.new(1.0, 0.0))
				if spatial_rank >= 3:
					heading = _adaptive_heading(start, heading, reach, target, known)
				if not _launch(tick, owner, start, heading, reach, spatial_rank == 5):
					return false
	if _delivery != null and not _fly(tick):
		return false
	_last_tick = tick
	return true


func _adaptive_heading(start: RealmSweep.Point, ahead: RealmSweep.Point, reach: float, priority: StringName,
		candidates: Array[PlayerTargeting.Candidate]) -> RealmSweep.Point:
	var known: Dictionary[StringName, bool] = {}
	for candidate: PlayerTargeting.Candidate in candidates:
		if not _kernel.actor_snapshot(candidate.id).prevents_hit:
			known[candidate.id] = true
	if not known.has(priority):
		return ahead
	var heading := ahead
	var best := _coverage_score(start, ahead, reach, priority, known)
	for degrees: float in StarterCombat.ADAPTIVE_SWEEP_ANGLES:
		var radians := deg_to_rad(degrees)
		var direction := RealmSweep.Point.new(ahead.x * cos(radians) - ahead.y * sin(radians),
			ahead.x * sin(radians) + ahead.y * cos(radians))
		var score := _coverage_score(start, direction, reach, priority, known)
		if score > best:
			best = score
			heading = direction
	return heading


func _coverage_score(start: RealmSweep.Point, heading: RealmSweep.Point, reach: float, priority: StringName,
		known: Dictionary[StringName, bool]) -> int:
	var tip := RealmSweep.Point.new(start.x + reach * heading.x, start.y + reach * heading.y)
	var plan := _floor.certify_capsule_snapshot(_floor.realm_id, start, tip, RADIUS, _targets, _blockers, _owner)
	if plan == null or not plan.unresolved.is_empty():
		return -1
	return StarterCombat._coverage_score(plan.contacts, priority, known)


func _launch(tick: int, owner: CombatantState, start: RealmSweep.Point, heading: RealmSweep.Point,
		reach: float, outer_edge: bool) -> bool:
	var action := CombatAction.new()
	action.source = owner.id
	action.source_life = owner.life
	action.family = FAMILY
	action.outer_edge = outer_edge
	action.cooldown = FAMILY
	action.cooldown_ticks = _attack_period
	action.origin = CombatOrigin.new()
	action.origin.owner = owner.owner
	action.origin.provenance = owner.provenance
	action.origin.source_slot = SLOT
	action.origin.activation = tick
	action.origin.committed_at = CombatInstant.at_tick(tick)
	var rank := _rewards.rank(FAMILY)
	var base: int = BASE_DAMAGE[rank]
	var part := CombatAction.Component.new()
	part.base = _rewards.prepared_base_damage(base)
	action.components = [part]
	if rank >= 3:
		var gain: int = REBOUND_GAIN[rank]
		action.ricochet_damage = [
			_rewards.prepared_base_damage(base + gain),
			_rewards.prepared_base_damage(base + gain * REBOUNDS),
			_rewards.prepared_base_damage(base >> 1) if rank == 5 else null,
		]
	_delivery = CombatDelivery.activate(_kernel, action, _floor.realm_id, 0, true)
	if _delivery == null:
		return false
	_launch_tick = tick
	_launch_rank = rank
	_position = start
	_heading = heading
	_remaining = reach
	_reference_remaining = REACH
	_outer_edge = outer_edge
	_segment = 0
	_admitted = 0
	_last_hits.clear()
	return true


func _fly(tick: int) -> bool:
	var end: RealmSweep.Point
	var main: CombatDelivery.SweepPlan
	var splinter: CombatDelivery.SweepPlan
	var contacts: Array[RealmGeometry.Contact] = []
	if _position != null:
		end = _end(_position, _heading, _remaining)
		main = _delivery.plan_sweep(_floor, _position, end, RADIUS, _targets, _blockers, true)
		if main == null:
			return false
		contacts = main.contacts.duplicate()
	if _splinter_position != null:
		var split_end := _end(_splinter_position, _splinter_heading, _splinter_remaining)
		splinter = _delivery.plan_sweep(_floor, _splinter_position, split_end, RADIUS, _targets, _blockers, true)
		if splinter == null:
			return false
		for contact: RealmGeometry.Contact in splinter.contacts:
			if not CombatDelivery.insert_ordered_contact(contacts, contact):
				return false
	for contact: RealmGeometry.Contact in contacts:
		var phase := SPLINTER_PHASE if splinter != null and contact in splinter.contacts else _segment
		if not _admit(tick, contact, phase):
			return false
		if _admitted >= HIT_LIMIT:
			return _finish()
	if tick - _launch_tick + 1 >= LIFETIME:
		return _finish()
	if splinter != null:
		var traveled := minf(STEP, _splinter_remaining)
		_splinter_remaining -= traveled
		_splinter_reference_remaining -= traveled
		if splinter.blocker != null or _splinter_remaining <= 0.0:
			_splinter_position = null
			_splinter_heading = null
		else:
			_splinter_position = splinter.finish
	if main != null:
		_advance_main(end, main)
	return _position != null or _splinter_position != null or _finish()


func _advance_main(end: RealmSweep.Point, sweep: CombatDelivery.SweepPlan) -> void:
	var stop := sweep.blocker
	var step := minf(STEP, _remaining)
	var traveled := step if stop == null else step * stop.proof.earliest
	_remaining -= traveled
	_reference_remaining -= traveled
	if _remaining <= 0.0 or (stop != null and _segment >= REBOUNDS):
		_position = null
		_heading = null
		return
	if stop != null:
		var normal := _floor.fixed_reflection_normal(_position, end, RADIUS, stop, _blockers, _owner)
		if normal == null:
			_position = null
			_heading = null
			return
		var projection := _heading.x * normal.x + _heading.y * normal.y
		var reflected := RealmSweep.Point.new(_heading.x - 2.0 * projection * normal.x,
			_heading.y - 2.0 * projection * normal.y)
		_heading = PlayerControlState.direction(RealmSweep.Point.new(0.0, 0.0), reflected, _heading)
		_segment += 1
		if _launch_rank == 5 and _segment == 1:
			_split(sweep.finish, normal)
	_position = sweep.finish


func _split(at: RealmSweep.Point, normal: RealmSweep.Point) -> void:
	# Orient the normal along the clear side before choosing the offset.
	var clear_side := signf(_heading.x * normal.x + _heading.y * normal.y)
	var side := -_heading.y * normal.x + _heading.x * normal.y
	var turn := SPLINTER_ANGLE if side * clear_side >= 0.0 else -SPLINTER_ANGLE
	_splinter_position = at
	_splinter_heading = RealmSweep.Point.new(
		_heading.x * cos(turn) - _heading.y * sin(turn),
		_heading.x * sin(turn) + _heading.y * cos(turn))
	_splinter_remaining = minf(SPLINTER_REACH, _remaining)
	_splinter_reference_remaining = minf(SPLINTER_REACH, _reference_remaining)


static func _end(from: RealmSweep.Point, along: RealmSweep.Point, remaining: float) -> RealmSweep.Point:
	var length := minf(STEP, remaining)
	return RealmSweep.Point.new(from.x + along.x * length, from.y + along.y * length)


func _admit(tick: int, contact: RealmGeometry.Contact, phase: int) -> bool:
	var target := _kernel.actor_vitals(contact.entity)
	if target == null or target.hp.sign_value <= 0 or target.realm != _floor.realm_id:
		return true
	var due := CombatInstant.at_contact(tick, contact.proof)
	if due == null:
		return false
	var prior: ContactMemory = _last_hits.get(contact.entity)
	if prior != null and prior.life == target.life:
		var ready := prior.due.after_ticks(TARGET_INTERVAL)
		if ready == null:
			return true
		match due.order_against(ready):
			RealmCircleTime.Order.BEFORE: return true
			RealmCircleTime.Order.UNRESOLVED: return false
	var damage_phase := phase if _launch_rank >= 3 else 0
	var added_coverage := false
	if _outer_edge:
		var reference := _splinter_reference_remaining if phase == SPLINTER_PHASE else _reference_remaining
		var step := minf(STEP, _splinter_remaining if phase == SPLINTER_PHASE else _remaining)
		match CombatDelivery.travel_range_order(contact.proof, reference, step):
			RealmCircleTime.Order.UNRESOLVED: return false
			RealmCircleTime.Order.AFTER: added_coverage = true
	match _delivery.admit(tick, contact, target.life, true, phase, null, null, CombatAction.Stage.PRIMARY,
			added_coverage, damage_phase):
		CombatDelivery.Result.CADENCE:
			return true
		CombatDelivery.Result.ADMITTED:
			var record := ContactMemory.new()
			record.life = target.life
			record.due = due
			_last_hits[contact.entity] = record
			_admitted += 1
			return true
		_:
			return false


func _finish() -> bool:
	if not _delivery.finish():
		return false
	_delivery = null
	_position = null
	_heading = null
	_splinter_position = null
	_splinter_heading = null
	_last_hits.clear()
	return true
