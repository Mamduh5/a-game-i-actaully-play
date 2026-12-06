class_name RicochetShard
extends RefCounted
## One paid original P13 flight and any independent Echo flights.
## Every flight uses the same certified collision and contact limits.

const FAMILY := &"P13"
const SPLINTER := &"P13.splinter"
const ECHO_CUE := &"P10.ricochet"
const ECHO_SPLINTER_CUE := &"P10.ricochet_splinter"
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

class Flight:
	var delivery: CombatDelivery
	var position: RealmSweep.Point
	var heading: RealmSweep.Point
	var remaining: float
	var reference_remaining := REACH
	var outer_edge: bool
	var launch_tick: int
	var launch_rank: int
	var life: int
	var visit: int
	var segment: int
	var admitted: int
	var splinter_position: RealmSweep.Point
	var splinter_heading: RealmSweep.Point
	var splinter_remaining: float
	var splinter_reference_remaining: float
	var last_hits: Dictionary[StringName, ContactMemory] = {}

class ShardEcho:
	var echo: WeaponEchoStrike
	var shard_rank: int
	var spatial_rank: int

var _owner: StringName
var _rewards: RunRewardQueue
var _attack_period: int
var _kernel: CombatKernel
var _floor: RealmGeometry
var _targets: int
var _blockers: int
var _last_tick := -1
var _combat: StarterCombat
var _original: Flight
var _possible_echoes: Dictionary[int, ShardEcho] = {}
var _pending_echoes: Array[ShardEcho] = []
var _echo_flights: Array[Flight] = []


static func create(owner: StringName, rewards: RunRewardQueue, kernel: CombatKernel, floor: RealmGeometry,
		targets: int, blockers: int, combat: StarterCombat = null) -> RicochetShard:
	if rewards == null or rewards.bound_seat != owner or kernel == null or floor == null or targets <= 0 or blockers <= 0:
		return null
	var actor := kernel.actor_snapshot(owner)
	if actor == null or actor.owner != owner or actor.realm != floor.realm_id:
		return null
	var shard := RicochetShard.new()
	shard._owner = owner
	shard._rewards = rewards
	shard._attack_period = rewards.prepared_attack_period(PERIOD)
	shard._kernel = kernel
	shard._floor = floor
	shard._targets = targets
	shard._blockers = blockers
	shard._combat = combat
	return shard


func position() -> RealmSweep.Point:
	if _original == null or _original.position == null:
		return null
	return PlayerControlState.copy_point(_original.position)


func heading() -> RealmSweep.Point:
	if _original == null or _original.heading == null:
		return null
	return PlayerControlState.copy_point(_original.heading)


func splinter_position() -> RealmSweep.Point:
	if _original == null or _original.splinter_position == null:
		return null
	return PlayerControlState.copy_point(_original.splinter_position)


func splinter_heading() -> RealmSweep.Point:
	if _original == null or _original.splinter_heading == null:
		return null
	return PlayerControlState.copy_point(_original.splinter_heading)


func enter_arena(floor: RealmGeometry) -> void:
	_floor = floor
	_original = null
	_possible_echoes.clear()
	for pending: ShardEcho in _pending_echoes:
		_kernel.discard_weapon_echo(pending.echo.commitment)
	_pending_echoes.clear()
	_echo_flights.clear()


func advance(tick: int, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	if tick <= 0 or tick >= RunAuthority.MAX_TICK or (_last_tick >= 0 and tick != _last_tick + 1):
		return false
	if _original == null and _rewards.active_form(FAMILY) == FAMILY:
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
				if not _launch(tick, owner, start, heading, reach, spatial_rank):
					return false
	if _original != null:
		if not _fly(_original, tick):
			return false
		if _original.delivery == null:
			_original = null
	for activation: int in _possible_echoes.keys():
		if tick > _possible_echoes[activation].echo.qualify_through:
			_possible_echoes.erase(activation)
	if not _advance_echoes(tick, candidates):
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
		reach: float, spatial_rank: int) -> bool:
	var action := CombatAction.new()
	action.source = owner.id
	action.source_life = owner.life
	action.family = FAMILY
	action.outer_edge = spatial_rank == 5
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
	var delivery := CombatDelivery.activate(_kernel, action, _floor.realm_id, 0, true)
	if delivery == null:
		return false
	_original = _start_flight(delivery, owner, tick, start, heading, reach, rank, action.outer_edge)
	var echo_rank := _rewards.rank(StarterCombat.ECHO_STRIKE)
	if echo_rank > 0:
		var pending := ShardEcho.new()
		pending.echo = WeaponEchoStrike.capture(action, start, heading, reach, echo_rank, tick + LIFETIME)
		pending.shard_rank = rank
		pending.spatial_rank = spatial_rank
		_possible_echoes[tick] = pending
	return true


func observe_closed_group(group: CombatKernel.WaveResult) -> void:
	if _possible_echoes.is_empty() or group == null or group.result != CombatKernel.Result.CLOSED:
		return
	for hit: CombatKernel.Hit in group.hits:
		if hit.source != _owner or hit.origin.source_slot != SLOT:
			continue
		var candidate: ShardEcho = _possible_echoes.get(hit.origin.activation)
		if candidate == null or not WeaponEchoStrike.is_parent_hit(hit, candidate.echo.action):
			continue
		var parent := candidate.echo.qualify(group)
		var key := _kernel.schedule_weapon_echo(candidate.echo.action, parent, _floor.realm_id)
		if not key.is_empty():
			candidate.echo.commitment = key
			_pending_echoes.append(candidate)
		_possible_echoes.erase(hit.origin.activation)


func _advance_echoes(tick: int, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	if _pending_echoes.is_empty() and _echo_flights.is_empty():
		return true
	var owner := _kernel.actor_snapshot(_owner)
	var waiting: Array[ShardEcho] = []
	for pending: ShardEcho in _pending_echoes:
		var echo := pending.echo
		if owner == null or owner.life != echo.action.source_life or owner.realm != _floor.realm_id:
			_kernel.discard_weapon_echo(echo.commitment)
			continue
		if echo.due > tick and _combat != null and _combat.compresses_at(_owner, _floor.realm_id, tick, echo.center):
			echo.due -= 1
		if echo.due > tick:
			waiting.append(pending)
			continue
		var heading := _echo_heading(pending, candidates)
		var delivery := CombatDelivery.release_weapon_echo(_kernel, echo.commitment, _owner, _floor.realm_id, tick)
		if delivery != null:
			_echo_flights.append(_start_flight(delivery, owner, tick, echo.center, heading,
				echo.reach, pending.shard_rank, echo.action.outer_edge))
	_pending_echoes = waiting
	var flying: Array[Flight] = []
	for flight: Flight in _echo_flights:
		if (owner == null or owner.realm != _floor.realm_id or owner.life != flight.life
				or owner.realm_visit != flight.visit):
			if not _finish(flight):
				return false
			continue
		if not _fly(flight, tick):
			return false
		if flight.delivery != null:
			flying.append(flight)
	_echo_flights = flying
	return true


func _echo_heading(pending: ShardEcho, candidates: Array[PlayerTargeting.Candidate]) -> RealmSweep.Point:
	var echo := pending.echo
	if echo.rank < 5:
		return echo.heading
	var visible: Array[PlayerTargeting.Candidate] = []
	for target: PlayerTargeting.Candidate in CombatDelivery.settled_known_hostiles(_kernel, _floor, candidates):
		var actor := _kernel.actor_snapshot(target.id)
		if target.position == null or actor.prevents_hit:
			continue
		var sight := _floor.certify_frozen_path(_floor.realm_id, echo.center, target.position, RADIUS, _blockers, _owner)
		if sight != null and sight.contacts.is_empty() and sight.unresolved.is_empty():
			visible.append(target)
	var target := PlayerTargeting.new().attack_target(echo.center, echo.reach, visible)
	if target.is_empty():
		return echo.heading
	var ahead := PlayerControlState.direction(echo.center, _floor.circle_center(target, 0), echo.heading)
	return _adaptive_heading(echo.center, ahead, echo.reach, target, visible) if pending.spatial_rank >= 3 else ahead


func echo_cues(tick: int) -> Array[StarterCombat.Cue]:
	var cues: Array[StarterCombat.Cue] = []
	for flight: Flight in _echo_flights:
		if flight.position != null:
			cues.append(_cue(ECHO_CUE, flight.position, flight.heading, tick))
		if flight.splinter_position != null:
			cues.append(_cue(ECHO_SPLINTER_CUE, flight.splinter_position, flight.splinter_heading, tick))
	return cues


static func _cue(id: StringName, at: RealmSweep.Point, ahead: RealmSweep.Point, tick: int) -> StarterCombat.Cue:
	var cue := StarterCombat.Cue.new()
	cue.id = id
	cue.position = PlayerControlState.copy_point(at)
	cue.heading = PlayerControlState.copy_point(ahead)
	cue.reach = RADIUS
	cue.impact = tick
	cue.ends = tick
	return cue


static func _start_flight(delivery: CombatDelivery, owner: CombatantState, tick: int, start: RealmSweep.Point,
		heading: RealmSweep.Point, reach: float, rank: int, outer_edge: bool) -> Flight:
	var flight := Flight.new()
	flight.delivery = delivery
	flight.life = owner.life
	flight.visit = owner.realm_visit
	flight.launch_tick = tick
	flight.launch_rank = rank
	flight.position = start
	flight.heading = heading
	flight.remaining = reach
	flight.outer_edge = outer_edge
	return flight


func _fly(flight: Flight, tick: int) -> bool:
	var end: RealmSweep.Point
	var main: CombatDelivery.SweepPlan
	var splinter: CombatDelivery.SweepPlan
	var contacts: Array[RealmGeometry.Contact] = []
	if flight.position != null:
		end = _end(flight.position, flight.heading, flight.remaining)
		main = flight.delivery.plan_sweep(_floor, flight.position, end, RADIUS, _targets, _blockers, true)
		if main == null:
			return false
		contacts = main.contacts.duplicate()
	if flight.splinter_position != null:
		var split_end := _end(flight.splinter_position, flight.splinter_heading, flight.splinter_remaining)
		splinter = flight.delivery.plan_sweep(_floor, flight.splinter_position, split_end, RADIUS, _targets, _blockers, true)
		if splinter == null:
			return false
		for contact: RealmGeometry.Contact in splinter.contacts:
			if not CombatDelivery.insert_ordered_contact(contacts, contact):
				return false
	for contact: RealmGeometry.Contact in contacts:
		var phase := SPLINTER_PHASE if splinter != null and contact in splinter.contacts else flight.segment
		if not _admit(flight, tick, contact, phase):
			return false
		if flight.admitted >= HIT_LIMIT:
			return _finish(flight)
	if tick - flight.launch_tick + 1 >= LIFETIME:
		return _finish(flight)
	if splinter != null:
		var traveled := minf(STEP, flight.splinter_remaining)
		flight.splinter_remaining -= traveled
		flight.splinter_reference_remaining -= traveled
		if splinter.blocker != null or flight.splinter_remaining <= 0.0:
			flight.splinter_position = null
			flight.splinter_heading = null
		else:
			flight.splinter_position = splinter.finish
	if main != null:
		_advance_main(flight, end, main)
	return flight.position != null or flight.splinter_position != null or _finish(flight)


func _advance_main(flight: Flight, end: RealmSweep.Point, sweep: CombatDelivery.SweepPlan) -> void:
	var stop := sweep.blocker
	var step := minf(STEP, flight.remaining)
	var traveled := step if stop == null else step * stop.proof.earliest
	flight.remaining -= traveled
	flight.reference_remaining -= traveled
	if flight.remaining <= 0.0 or (stop != null and flight.segment >= REBOUNDS):
		flight.position = null
		flight.heading = null
		return
	if stop != null:
		var normal := _floor.fixed_reflection_normal(flight.position, end, RADIUS, stop, _blockers, _owner)
		if normal == null:
			flight.position = null
			flight.heading = null
			return
		var projection := flight.heading.x * normal.x + flight.heading.y * normal.y
		var reflected := RealmSweep.Point.new(flight.heading.x - 2.0 * projection * normal.x,
			flight.heading.y - 2.0 * projection * normal.y)
		flight.heading = PlayerControlState.direction(RealmSweep.Point.new(0.0, 0.0), reflected, flight.heading)
		flight.segment += 1
		if flight.launch_rank == 5 and flight.segment == 1:
			_split(flight, sweep.finish, normal)
	flight.position = sweep.finish


func _split(flight: Flight, at: RealmSweep.Point, normal: RealmSweep.Point) -> void:
	# Orient the normal along the clear side before choosing the offset.
	var clear_side := signf(flight.heading.x * normal.x + flight.heading.y * normal.y)
	var side := -flight.heading.y * normal.x + flight.heading.x * normal.y
	var turn := SPLINTER_ANGLE if side * clear_side >= 0.0 else -SPLINTER_ANGLE
	flight.splinter_position = at
	flight.splinter_heading = RealmSweep.Point.new(
		flight.heading.x * cos(turn) - flight.heading.y * sin(turn),
		flight.heading.x * sin(turn) + flight.heading.y * cos(turn))
	flight.splinter_remaining = minf(SPLINTER_REACH, flight.remaining)
	flight.splinter_reference_remaining = minf(SPLINTER_REACH, flight.reference_remaining)


static func _end(from: RealmSweep.Point, along: RealmSweep.Point, remaining: float) -> RealmSweep.Point:
	var length := minf(STEP, remaining)
	return RealmSweep.Point.new(from.x + along.x * length, from.y + along.y * length)


func _admit(flight: Flight, tick: int, contact: RealmGeometry.Contact, phase: int) -> bool:
	var target := _kernel.actor_vitals(contact.entity)
	if target == null or target.hp.sign_value <= 0 or target.realm != _floor.realm_id:
		return true
	var due := CombatInstant.at_contact(tick, contact.proof)
	if due == null:
		return false
	var prior: ContactMemory = flight.last_hits.get(contact.entity)
	if prior != null and prior.life == target.life:
		var ready := prior.due.after_ticks(TARGET_INTERVAL)
		if ready == null:
			return true
		match due.order_against(ready):
			RealmCircleTime.Order.BEFORE: return true
			RealmCircleTime.Order.UNRESOLVED: return false
	var damage_phase := phase if flight.launch_rank >= 3 else 0
	var added_coverage := false
	if flight.outer_edge:
		var reference := flight.splinter_reference_remaining if phase == SPLINTER_PHASE else flight.reference_remaining
		var step := minf(STEP, flight.splinter_remaining if phase == SPLINTER_PHASE else flight.remaining)
		match CombatDelivery.travel_range_order(contact.proof, reference, step):
			RealmCircleTime.Order.UNRESOLVED: return false
			RealmCircleTime.Order.AFTER: added_coverage = true
	match flight.delivery.admit(tick, contact, target.life, true, phase, null, null, CombatAction.Stage.PRIMARY,
			added_coverage, damage_phase):
		CombatDelivery.Result.CADENCE:
			return true
		CombatDelivery.Result.ADMITTED:
			var record := ContactMemory.new()
			record.life = target.life
			record.due = due
			flight.last_hits[contact.entity] = record
			flight.admitted += 1
			return true
		_:
			return false


func _finish(flight: Flight) -> bool:
	if not flight.delivery.finish():
		return false
	flight.delivery = null
	flight.position = null
	flight.heading = null
	flight.splinter_position = null
	flight.splinter_heading = null
	flight.last_hits.clear()
	return true
