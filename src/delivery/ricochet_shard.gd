class_name RicochetShard
extends RefCounted
## One paid original P13 flight. Geometry uses the same target and blocker
## order as other deliveries. The original launch retains its source life.

const FAMILY := &"P13"
const SLOT := 11
const REACH := 260.0
const STEP := 12.0
const RADIUS := 2.0
const PERIOD := 84
const LIFETIME := 28
const REBOUNDS := 2
const HIT_LIMIT := 5
const TARGET_INTERVAL := 3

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
var _launch_tick: int
var _segment: int
var _admitted: int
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
	return PlayerControlState.copy_point(_position) if _delivery != null else null


func heading() -> RealmSweep.Point:
	return PlayerControlState.copy_point(_heading) if _delivery != null else null


func enter_arena(floor: RealmGeometry) -> void:
	_floor = floor
	_delivery = null
	_position = null
	_heading = null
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
			var aim := CombatDelivery.nearest_known_hostile(_kernel, _floor, start, REACH, candidates)
			if aim != null and not _launch(tick, owner, start, aim):
				return false
	if _delivery != null and not _fly(tick):
		return false
	_last_tick = tick
	return true


func _launch(tick: int, owner: CombatantState, start: RealmSweep.Point, aim: RealmSweep.Point) -> bool:
	var action := CombatAction.new()
	action.source = owner.id
	action.source_life = owner.life
	action.family = FAMILY
	action.cooldown = FAMILY
	action.cooldown_ticks = _attack_period
	action.origin = CombatOrigin.new()
	action.origin.owner = owner.owner
	action.origin.provenance = owner.provenance
	action.origin.source_slot = SLOT
	action.origin.activation = tick
	action.origin.committed_at = CombatInstant.at_tick(tick)
	var part := CombatAction.Component.new()
	part.base = _rewards.prepared_base_damage(10 if _rewards.rank(FAMILY) == 1 else 12)
	action.components = [part]
	_delivery = CombatDelivery.activate(_kernel, action, _floor.realm_id, 0, true)
	if _delivery == null:
		return false
	_launch_tick = tick
	_position = start
	_heading = PlayerControlState.direction(start, aim, RealmSweep.Point.new(1.0, 0.0))
	_remaining = REACH
	_segment = 0
	_admitted = 0
	_last_hits.clear()
	return true


func _fly(tick: int) -> bool:
	var step := minf(STEP, _remaining)
	var end := RealmSweep.Point.new(_position.x + _heading.x * step, _position.y + _heading.y * step)
	var sweep := _delivery.plan_sweep(_floor, _position, end, RADIUS, _targets, _blockers, true)
	if sweep == null:
		return false
	for contact: RealmGeometry.Contact in sweep.contacts:
		if not _admit(tick, contact):
			return false
		if _admitted >= HIT_LIMIT:
			return _finish()
	var stop := sweep.blocker
	_remaining -= step if stop == null else step * stop.proof.earliest
	if _remaining <= 0.0 or tick - _launch_tick + 1 >= LIFETIME:
		return _finish()
	if stop != null:
		if _segment >= REBOUNDS:
			return _finish()
		var normal := _floor.fixed_reflection_normal(_position, end, RADIUS, stop, _blockers, _owner)
		if normal == null:
			return _finish()
		var projection := _heading.x * normal.x + _heading.y * normal.y
		var reflected := RealmSweep.Point.new(_heading.x - 2.0 * projection * normal.x,
			_heading.y - 2.0 * projection * normal.y)
		_heading = PlayerControlState.direction(RealmSweep.Point.new(0.0, 0.0), reflected, _heading)
		_segment += 1
	_position = sweep.finish
	return true


func _admit(tick: int, contact: RealmGeometry.Contact) -> bool:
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
	match _delivery.admit(tick, contact, target.life, true, _segment):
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
	_last_hits.clear()
	return true
