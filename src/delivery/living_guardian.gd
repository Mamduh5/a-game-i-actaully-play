class_name LivingGuardian
extends RefCounted
## One paid, destructible H06 companion per Summoner. Only its forward shield
## shape participates in shield-compatible deliveries.

const MANUAL := &"H06.manifest_guardian"
const STRIKE := &"H06.guardian_strike"
const STRIKE_SLOT := 10
const BODY := 1 << 13
const SHIELD := 1 << 14
const BODY_RADIUS := 8.0
const SHIELD_RADIUS := 9.0
const SHIELD_OFFSET := 10.0
const GUARD_DISTANCE := 30.0
const ATTACK_REACH := 32.0
const SIGHT := 140.0
const STRIDE := 3.0
const DAMAGE := 14
const PUSH := 5.0
const HP := 70
const PERIOD := 45
const LIFETIME := 300
const COOLDOWN := 600

var actor_id: StringName
var _kernel: CombatKernel
var _floor: RealmGeometry
var _owner: StringName
var _powers: RunRewardQueue
var _essence: SharedEssence
var _cooldown: int
var _occupied: int
var _life: int
var _ends: int
var _heading := RealmSweep.Point.new(1.0, 0.0)
var _recovery: CombatCadenceProgress


func _init(kernel: CombatKernel, floor: RealmGeometry, owner: StringName, powers: RunRewardQueue,
		essence: SharedEssence, manual_recovery: int, occupied: int) -> void:
	_kernel = kernel
	_floor = floor
	_owner = owner
	_powers = powers
	_essence = essence
	_cooldown = RunPreparation.rate_period(COOLDOWN, manual_recovery)
	_occupied = occupied | BODY | WorldExploration.BLOCKER
	actor_id = StringName("guardian/%s" % owner)


func ready_at(tick: int) -> bool:
	return _ends < tick


func enter_arena(floor: RealmGeometry) -> void:
	_floor = floor
	_ends = 0
	_recovery = null


func summon(tick: int, aim: RealmSweep.Point) -> StarterCombat.Attempt:
	if not retire_ended(tick):
		return StarterCombat.Attempt.FAULT
	var owner := _kernel.actor_snapshot(_owner)
	var start := _floor.circle_center(_owner, 0)
	var rank := _powers.rank(StarterCombatRules.LINGERING_ESSENCE)
	var duration := StarterCombatRules.lingering_duration(LIFETIME, rank)
	if (owner == null or not owner.is_alive() or not owner.accepts_new_actions or owner.realm != _floor.realm_id
			or start == null or aim == null or tick > RunAuthority.MAX_TICK - maxi(duration, _cooldown)
			or not ready_at(tick) or not owner.cooldown_ready(MANUAL, CombatInstant.at_tick(tick))
			or _kernel.actor_vitals(actor_id) != null):
		return StarterCombat.Attempt.REJECTED
	var heading := PlayerControlState.direction(start, aim, _heading)
	var at := _offset(start, heading, GUARD_DISTANCE)
	var path := _floor.certify_frozen_path(_floor.realm_id, start, at, BODY_RADIUS, _occupied, _owner)
	if path == null or not path.unresolved.is_empty():
		return StarterCombat.Attempt.FAULT
	if not path.contacts.is_empty():
		return StarterCombat.Attempt.REJECTED
	var action := _action(owner, tick, MANUAL, 1)
	action.cooldown = MANUAL
	action.cooldown_ticks = _cooldown
	var companion := CombatantState.new()
	companion.id = actor_id
	companion.life = _life + 1
	companion.realm = owner.realm
	companion.owner = owner.owner
	companion.controller = owner.id
	companion.provenance = CombatOrigin.Provenance.SEAT
	companion.max_hp = Quantity.from_count(HP)
	companion.hp = QuantityLayerLedger.Pool.new(companion.max_hp, QuantityErrorBounds.new())
	if not _kernel.deploy_companion(action, companion, at, BODY_RADIUS, BODY):
		return StarterCombat.Attempt.FAULT
	_life = companion.life
	_ends = tick + duration
	_heading = heading
	return StarterCombat.Attempt.COMMITTED


func advance(tick: int, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	if not retire_ended(tick):
		return false
	if _ends == 0:
		return true
	var owner := _kernel.actor_snapshot(_owner)
	var bonus := _essence.bonus_at(tick, owner.life) if owner != null else 0
	if _recovery != null:
		var rate := Quantity.from_count(RunPreparation.BASIS_POINTS + _powers.prepared_frequency_basis_points() + bonus, 4)
		var cycles := _recovery.advance(1, rate)
		if cycles < 0:
			return false
		if cycles > 0:
			_recovery = null
	if owner == null or owner.realm != _floor.realm_id or not owner.is_alive() or not owner.accepts_new_actions:
		return true
	var at := _floor.circle_center(actor_id, 0)
	var anchor := _floor.circle_center(_owner, 0)
	if at == null or anchor == null:
		return false
	var target := _nearest(anchor, candidates, SIGHT)
	if target != null:
		_heading = PlayerControlState.direction(anchor, target.position, _heading)
	var desired := _offset(anchor, _heading, GUARD_DISTANCE)
	var stride := STRIDE * _kernel.voluntary_movement_multiplier(actor_id, tick)
	var travel := minf(stride, _distance(at, desired))
	var motion := _floor.displace_circle(actor_id, 0,
		_offset(at, PlayerControlState.direction(at, desired, _heading), travel), WorldExploration.BLOCKER)
	if motion == null or not _position_shield(motion.finish):
		return false
	if _recovery != null:
		return true
	target = _nearest(motion.finish, candidates, ATTACK_REACH)
	return target == null or _strike(tick, motion.finish, target, bonus)


func cues() -> Array[StarterCombat.Cue]:
	var result: Array[StarterCombat.Cue] = []
	if _ends == 0:
		return result
	var body := _floor.circle_center(actor_id, 0)
	var vitals := _kernel.actor_vitals(actor_id)
	if body == null or vitals == null or vitals.hp.sign_value <= 0:
		return result
	var cue := StarterCombat.Cue.new()
	cue.id = MANUAL
	cue.position = body
	cue.reach = BODY_RADIUS
	cue.ends = _ends
	var shield := _floor.circle_center(actor_id, 1)
	if shield != null:
		cue.heading = _heading
		cue.radius = SHIELD_RADIUS
	result.append(cue)
	return result


func retire_ended(tick: int) -> bool:
	if _ends == 0:
		return true
	var vitals := _kernel.actor_vitals(actor_id)
	if vitals == null:
		return false
	if tick <= _ends and vitals.hp.sign_value > 0:
		return true
	if not _kernel.retire_companion(actor_id, _owner, _life):
		return false
	_ends = 0
	_recovery = null
	return true


func _position_shield(at: RealmSweep.Point) -> bool:
	var center := _offset(at, _heading, SHIELD_OFFSET)
	var clear := _floor.certify_circle_snapshot(_floor.realm_id, center, SHIELD_RADIUS, WorldExploration.BLOCKER)
	if clear == null or not clear.unresolved.is_empty():
		return false
	var previous := _floor.circle_center(actor_id, 1)
	if not clear.contacts.is_empty():
		return previous == null or _floor.remove_mutable(actor_id, 1)
	if previous != null:
		return (previous.x == center.x and previous.y == center.y) or _floor.commit_circle_pose(actor_id, 1, center)
	return _floor.add_circle(actor_id, 1, center, SHIELD_RADIUS, SHIELD)


func _nearest(at: RealmSweep.Point, candidates: Array[PlayerTargeting.Candidate],
		reach: float) -> PlayerTargeting.Candidate:
	var nearest: PlayerTargeting.Candidate
	var shortest := INF
	for candidate: PlayerTargeting.Candidate in candidates:
		var distance := _distance(at, candidate.position)
		if (distance > reach or distance > shortest
				or (distance == shortest and String(candidate.id) >= String(nearest.id))):
			continue
		var path := _floor.certify_frozen_path(_floor.realm_id, at, candidate.position, 0.0, WorldExploration.BLOCKER)
		if path != null and path.unresolved.is_empty() and path.contacts.is_empty():
			nearest = candidate
			shortest = distance
	return nearest


func _strike(tick: int, at: RealmSweep.Point, target: PlayerTargeting.Candidate, bonus: int) -> bool:
	var actor := _kernel.actor_snapshot(actor_id)
	var victim := _kernel.actor_vitals(target.id)
	if actor == null or victim == null:
		return false
	var reach := _floor.certify_circle_snapshot(_floor.realm_id, at, ATTACK_REACH, WorldActivity.ACTORS, actor_id)
	if reach == null or not reach.unresolved.is_empty():
		return false
	for contact: RealmGeometry.Contact in reach.contacts:
		if contact.entity != target.id:
			continue
		var action := _action(actor, tick, STRIKE, STRIKE_SLOT)
		var part := CombatAction.Component.new()
		part.base = _powers.prepared_base_damage(DAMAGE)
		if bonus > 0:
			part.base = part.base.multiply(Quantity.from_count(RunPreparation.BASIS_POINTS + bonus, 4))
		action.components = [part]
		var direction := PlayerControlState.direction(at, target.position, _heading)
		action.displacement = RealmSweep.Point.new(direction.x * PUSH, direction.y * PUSH)
		if _kernel.commit_for_target(action, _floor.realm_id, tick, contact, victim.life, true) != CombatRootQueue.Result.ACCEPTED:
			return false
		_recovery = CombatCadenceProgress.create(PERIOD)
		return _recovery != null
	return true


static func _action(source: CombatantState, tick: int, family: StringName, slot: int) -> CombatAction:
	var action := CombatAction.new()
	action.source = source.id
	action.source_life = source.life
	action.family = family
	action.origin = CombatOrigin.new()
	action.origin.provenance = CombatOrigin.Provenance.SEAT
	action.origin.owner = source.owner
	action.origin.source_slot = slot
	action.origin.activation = tick
	action.origin.committed_at = CombatInstant.at_tick(tick)
	return action


static func _offset(from: RealmSweep.Point, direction: RealmSweep.Point, distance: float) -> RealmSweep.Point:
	return RealmSweep.Point.new(from.x + direction.x * distance, from.y + direction.y * distance)


static func _distance(from: RealmSweep.Point, to: RealmSweep.Point) -> float:
	return sqrt((from.x - to.x) ** 2 + (from.y - to.y) ** 2)
