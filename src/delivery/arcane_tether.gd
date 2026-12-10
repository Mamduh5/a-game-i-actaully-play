class_name ArcaneTether
extends RefCounted
## The expanded P14 slot retains one link, its original pulse clock and at
## most one replacement endpoint over that link's lifetime.

const FAMILY := &"P14"
const SLOT := 7
const ECHO_CUE := &"P10.tether"
const PERIOD := 15
const LIFETIME := 90
const COOLDOWN := 120
const ADAPTIVE_ALTERNATIVES := 4

class PulseEcho:
	var echo: WeaponEchoStrike
	var end: RealmSweep.Point
	var sampled_at: int

var _kernel: CombatKernel
var _geometry: RealmGeometry
var _rewards: RunRewardQueue
var _owner: StringName
var _link_period: int
var _targets: int
var _blockers: int
var _last_tick := -1
var _link: CombatTether
var _width: float
var _reach: float
var _reference_reach: float
var _reference_width: float
var _reconnected: bool
var _combat: StarterCombat
var _resonance_enabled: bool
var _possible_echo: PulseEcho
var _pending_echoes: Array[PulseEcho] = []
var _echo_cues: Array[StarterCombat.Cue] = []


static func create(owner: StringName, rewards: RunRewardQueue, kernel: CombatKernel, geometry: RealmGeometry,
		targets: int, blockers: int, combat: StarterCombat = null, resonance_enabled: bool = false) -> ArcaneTether:
	if rewards == null or rewards.bound_seat != owner or kernel == null or geometry == null or targets <= 0 or blockers <= 0:
		return null
	var actor := kernel.actor_snapshot(owner)
	if actor == null or actor.owner != owner or actor.realm != geometry.realm_id:
		return null
	var result := ArcaneTether.new()
	result._owner = owner
	result._rewards = rewards
	result._link_period = rewards.prepared_attack_period(COOLDOWN)
	result._kernel = kernel
	result._geometry = geometry
	result._targets = targets
	result._blockers = blockers
	result._combat = combat
	result._resonance_enabled = resonance_enabled
	return result


func endpoints() -> Array[RealmSweep.Point]:
	var result: Array[RealmSweep.Point] = []
	if _link != null:
		for index: int in 2:
			var point := _link.endpoint_position(index, _geometry)
			if point == null:
				return []
			result.append(PlayerControlState.copy_point(point))
	return result


func enter_arena(geometry: RealmGeometry) -> void:
	_geometry = geometry
	_link = null
	_possible_echo = null
	for pending: PulseEcho in _pending_echoes:
		_kernel.discard_weapon_echo(pending.echo.commitment)
	_pending_echoes.clear()
	_echo_cues.clear()


func advance(tick: int, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	if tick <= 0 or tick > RunAuthority.MAX_TICK - COOLDOWN or (_last_tick >= 0 and tick != _last_tick + 1):
		return false
	var now := CombatInstant.at_tick(tick)
	var source := _kernel.actor_snapshot(_owner)
	if _possible_echo != null and tick > _possible_echo.echo.qualify_through:
		_possible_echo = null
	if (_link == null and source != null and source.is_alive() and source.accepts_new_actions
			and source.realm == _geometry.realm_id and _rewards.active_form(FAMILY) == FAMILY and source.cooldown_ready(FAMILY, now)):
		if not _start(source, now, candidates, _rewards.ranks()[FAMILY]):
			return false
	if _link != null:
		_repair(now, candidates)
		var due := _link.next_due()
		while due != null and due.order_against(now) == RealmCircleTime.Order.SAME:
			var pulse := _link.due_through(_geometry, now, _width, _targets, _blockers, _reference_reach, _reference_width)
			if pulse == null:
				return false
			if _possible_echo != null and not pulse.contacts.is_empty():
				_possible_echo.echo.center = PlayerControlState.copy_point(pulse.first)
				_possible_echo.end = PlayerControlState.copy_point(pulse.last)
				_possible_echo.sampled_at = tick
			for contact: RealmGeometry.Contact in pulse.contacts:
				var target := _kernel.actor_snapshot(contact.entity)
				if target != null and target.is_alive() and target.realm == _geometry.realm_id:
					if _link.admit(pulse, contact, target.life, true) not in [CombatDelivery.Result.ADMITTED, CombatDelivery.Result.CADENCE]:
						return false
			if not _link.settle(pulse):
				return false
			due = _link.next_due()
		if due == null:
			_link = null
	if not _advance_echoes(now, source, candidates):
		return false
	_last_tick = tick
	return true


func observe_closed_group(group: CombatKernel.WaveResult) -> void:
	if _possible_echo == null or group == null or group.result != CombatKernel.Result.CLOSED:
		return
	if group.due.tick != _possible_echo.sampled_at:
		return
	var echo := _possible_echo.echo
	var parent := echo.qualify(group)
	if parent == null:
		return
	echo.commitment = _kernel.schedule_weapon_echo(echo.action, parent, _geometry.realm_id)
	if not echo.commitment.is_empty():
		_pending_echoes.append(_possible_echo)
	_possible_echo = null


func echo_cues() -> Array[StarterCombat.Cue]:
	return _echo_cues


func _advance_echoes(now: CombatInstant, source: CombatantState, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	_echo_cues.clear()
	if _pending_echoes.is_empty():
		return true
	var waiting: Array[PulseEcho] = []
	for pending: PulseEcho in _pending_echoes:
		var echo := pending.echo
		if source == null or source.life != echo.action.source_life or source.realm != _geometry.realm_id:
			_kernel.discard_weapon_echo(echo.commitment)
			continue
		if echo.due > now.tick and _combat != null and _combat.compresses_at(_owner, _geometry.realm_id, now.tick, echo.center):
			echo.due -= 1
		if echo.due > now.tick:
			waiting.append(pending)
		elif not _release_echo(pending, now, candidates):
			return false
	_pending_echoes = waiting
	return true


func _release_echo(pending: PulseEcho, now: CombatInstant, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	var echo := pending.echo
	var delivery := CombatDelivery.release_weapon_echo(_kernel, echo.commitment, _owner, _geometry.realm_id, now.tick)
	if delivery == null:
		return true
	var last := _echo_endpoint(pending, candidates)
	var pulse := CombatTether.trace_pulse(_geometry, echo.center, last, echo.reach, echo.width,
		_targets, _blockers, echo.edge_reference, echo.edge_reference_width)
	if pulse == null:
		return false
	for contact: RealmGeometry.Contact in pulse.contacts:
		var target := _kernel.actor_vitals(contact.entity)
		if target != null and target.hp.sign_value > 0 and target.realm == _geometry.realm_id:
			if CombatTether.admit_pulse(delivery, now, pulse, contact, target.life, true) not in [
					CombatDelivery.Result.ADMITTED, CombatDelivery.Result.CADENCE]:
				return false
	if pulse.first != null and pulse.blocker == null:
		var cue := StarterCombat.Cue.new()
		cue.id = ECHO_CUE
		cue.position = echo.center
		cue.heading = PlayerControlState.direction(echo.center, last, RealmSweep.Point.new(1.0, 0.0))
		cue.reach = sqrt((last.x - echo.center.x) ** 2 + (last.y - echo.center.y) ** 2)
		cue.radius = echo.width * 0.5
		cue.impact = now.tick
		cue.ends = now.tick
		_echo_cues.append(cue)
	return delivery.finish()


func _echo_endpoint(pending: PulseEcho, candidates: Array[PlayerTargeting.Candidate]) -> RealmSweep.Point:
	var echo := pending.echo
	if echo.rank < 5:
		return pending.end
	var valid: Array[PlayerTargeting.Candidate] = []
	for target: PlayerTargeting.Candidate in CombatDelivery.settled_known_hostiles(_kernel, _geometry, candidates):
		if not CombatTether._valid_link(echo.center, target.position, echo.reach):
			continue
		if _kernel.actor_snapshot(target.id).prevents_hit:
			continue
		var clear := _geometry.certify_frozen_path(_geometry.realm_id, echo.center, target.position, echo.width * 0.5, _blockers)
		if clear != null and clear.contacts.is_empty() and clear.unresolved.is_empty():
			valid.append(target)
	var target := PlayerTargeting.new().attack_target(echo.center, echo.reach, valid)
	return pending.end if target.is_empty() else _geometry.circle_center(target, 0)


func visible_segment() -> Array[RealmSweep.Point]:
	var points := endpoints()
	if points.size() != 2 or not CombatTether._valid_link(points[0], points[1], _reach):
		return []
	var clear := _geometry.certify_frozen_path(_geometry.realm_id, points[0], points[1], _width * 0.5, _blockers)
	if clear == null or not clear.unresolved.is_empty() or not clear.contacts.is_empty():
		return []
	return points


func _nearest(origin: RealmSweep.Point, reach: float, candidates: Array[PlayerTargeting.Candidate],
		distinct_position: bool, excluded: Dictionary[StringName, bool] = {}) -> CombatTether.Endpoint:
	var best: CombatTether.Endpoint
	var best_distance := reach ** 2
	for candidate: PlayerTargeting.Candidate in candidates:
		if (candidate == null or not candidate.known or not candidate.compatible
				or candidate.kind != PlayerTargeting.Kind.HOSTILE or excluded.has(candidate.id)):
			continue
		var target := _kernel.actor_snapshot(candidate.id)
		var pose := _geometry.circle_center(candidate.id, 0)
		if target == null or not target.is_alive() or target.realm != _geometry.realm_id or pose == null:
			continue
		var distance := (pose.x - origin.x) ** 2 + (pose.y - origin.y) ** 2
		if distance > best_distance or (distinct_position and distance == 0.0):
			continue
		if best != null and distance == best_distance and String(target.id) >= String(best.actor):
			continue
		best_distance = distance
		best = CombatTether.Endpoint.new()
		best.actor = target.id
		best.life = target.life
	return best


func _other(origin: RealmSweep.Point, candidates: Array[PlayerTargeting.Candidate]) -> CombatTether.Endpoint:
	var enemy := _nearest(origin, _reach, candidates, true)
	if enemy != null:
		return enemy
	for offset: Vector2 in [Vector2(-32, 0), Vector2(32, 0), Vector2(0, -32), Vector2(0, 32)]:
		var point := RealmSweep.Point.new(origin.x + offset.x, origin.y + offset.y)
		var clear := _geometry.certify_frozen_path(_geometry.realm_id, origin, point, _width * 0.5, _blockers)
		if clear != null and clear.unresolved.is_empty() and clear.contacts.is_empty():
			var anchor := CombatTether.Endpoint.new()
			anchor.anchor = point
			return anchor
	return null


func _adaptive_other(first: CombatTether.Endpoint, last: CombatTether.Endpoint,
		candidates: Array[PlayerTargeting.Candidate]) -> CombatTether.Endpoint:
	var origin := _geometry.circle_center(first.actor, first.slot)
	var known: Dictionary[StringName, bool] = {}
	for candidate: PlayerTargeting.Candidate in candidates:
		if candidate != null and candidate.known and candidate.compatible and candidate.kind == PlayerTargeting.Kind.HOSTILE:
			var live := _kernel.actor_snapshot(candidate.id)
			if live != null and live.is_alive() and live.realm == _geometry.realm_id and not live.prevents_hit:
				known[candidate.id] = true
	if not known.has(first.actor):
		return last
	var best := last
	var score := _coverage(first.actor, origin, last, known)
	var excluded: Dictionary[StringName, bool] = {last.actor: true}
	for index: int in ADAPTIVE_ALTERNATIVES:
		var endpoint := _nearest(origin, _reach, candidates, true, excluded)
		if endpoint == null:
			break
		excluded[endpoint.actor] = true
		var coverage := _coverage(first.actor, origin, endpoint, known)
		if coverage > score:
			score = coverage
			best = endpoint
	return best


func _coverage(priority: StringName, origin: RealmSweep.Point, last: CombatTether.Endpoint,
		known: Dictionary[StringName, bool]) -> int:
	var end := last.anchor if last.actor.is_empty() else _geometry.circle_center(last.actor, last.slot)
	if not CombatTether._valid_link(origin, end, _reach):
		return -1
	var sample := CombatTether.sample_segment(_geometry, origin, end, _width, _targets, _blockers)
	if sample == null:
		return -1
	var reached: Dictionary[StringName, bool] = {}
	for hit: RealmGeometry.Contact in sample.contacts:
		if known.has(hit.entity):
			reached[hit.entity] = true
	return reached.size() if reached.has(priority) else -1


func _start(source: CombatantState, now: CombatInstant, candidates: Array[PlayerTargeting.Candidate], rank: int) -> bool:
	var center := _geometry.circle_center(_owner, 0)
	if center == null:
		return false
	var spatial_rank := _rewards.rank(StarterCombatRules.SPATIAL_REACH)
	var base_reach := 150.0 if rank >= 3 else 100.0
	var base_width := 12.0 if rank >= 3 else 4.0
	_reach = StarterCombatRules.expanded_distance(base_reach, spatial_rank)
	_width = StarterCombatRules.expanded_distance(base_width, spatial_rank)
	_reference_reach = base_reach if spatial_rank == 5 else 0.0
	_reference_width = base_width if spatial_rank == 5 else 0.0
	var first := _nearest(center, 240.0, candidates, false)
	if first == null:
		return true
	var last := _other(_geometry.circle_center(first.actor, first.slot), candidates)
	if last == null:
		return true
	if spatial_rank >= 3 and not last.actor.is_empty():
		last = _adaptive_other(first, last, candidates)
	var lingering := _rewards.rank(StarterCombatRules.LINGERING_ESSENCE)
	var duration := StarterCombatRules.lingering_duration(LIFETIME, lingering)
	if now.tick > RunAuthority.MAX_TICK - duration:
		return false
	var action := CombatAction.new()
	action.source = source.id
	action.source_life = source.life
	action.family = FAMILY
	action.origin = CombatOrigin.new()
	action.origin.owner = source.owner
	action.origin.provenance = source.provenance
	action.origin.source_slot = SLOT
	action.origin.activation = now.tick
	action.origin.committed_at = now
	action.cooldown = FAMILY
	action.cooldown_ticks = _link_period
	action.resonant_interval = PERIOD if rank == 5 else 0
	action.outer_edge = spatial_rank == 5
	var part := CombatAction.Component.new()
	part.kind = CombatAction.Damage.MAGICAL
	part.base = _rewards.prepared_base_damage(8 + 4 * int(rank >= 2) + 4 * int(rank >= 4))
	action.components = [part]
	_link = CombatTether.activate(_kernel, action, _geometry, first, last, duration, PERIOD, _reach, 1,
		_resonance_enabled and lingering == 5)
	var echo_rank := _rewards.rank(StarterCombat.ECHO_STRIKE)
	if _link != null and echo_rank > 0:
		_possible_echo = PulseEcho.new()
		var echo := WeaponEchoStrike.capture(action, center, null, _reach, echo_rank, now.tick + duration)
		echo.width = _width
		echo.edge_reference = _reference_reach
		echo.edge_reference_width = _reference_width
		_possible_echo.echo = echo
	_reconnected = false
	return _link != null


func _repair(now: CombatInstant, candidates: Array[PlayerTargeting.Candidate]) -> void:
	if _reconnected:
		return
	for index: int in 2:
		if _link.endpoint_position(index, _geometry) != null:
			continue
		var other := _link.endpoint_position(1 - index, _geometry)
		if other == null:
			return
		var replacement := _nearest(other, _reach, candidates, true) if _link.anchored(1 - index) else _other(other, candidates)
		if replacement != null:
			_reconnected = _link.reconnect(index, replacement, _geometry, now)
		return
