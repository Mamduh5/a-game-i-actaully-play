class_name SpectralLance
extends RefCounted
## One automatically fired spear. Rank and heading are fixed at launch.

const FAMILY := &"P04"
const SLOT := 6
const ECHO_CUE := &"P10.lance"
const REACH := 270.0
const STEP := 15.0
const PERIOD := 72

class Flight:
	var delivery: CombatDelivery
	var position: RealmSweep.Point
	var heading: RealmSweep.Point
	var remaining: float
	var radius: float
	var life: int
	var visit: int

var _owner: StringName
var _rewards: RunRewardQueue
var _attack_period: int
var _kernel: CombatKernel
var _geometry: RealmGeometry
var _targets: int
var _blockers: int
var _combat: StarterCombat
var _last_tick := -1
var _flight: Flight
var _possible_echo: WeaponEchoStrike
var _pending_echoes: Array[WeaponEchoStrike] = []
var _echo_flights: Array[Flight] = []


static func create(owner: StringName, rewards: RunRewardQueue, kernel: CombatKernel, geometry: RealmGeometry,
		targets: int, blockers: int, combat: StarterCombat = null) -> SpectralLance:
	if rewards == null or rewards.bound_seat != owner or kernel == null or geometry == null or targets <= 0 or blockers <= 0:
		return null
	var actor := kernel.actor_snapshot(owner)
	if actor == null or actor.owner != owner or actor.realm != geometry.realm_id:
		return null
	var result := SpectralLance.new()
	result._owner = owner
	result._rewards = rewards
	result._attack_period = rewards.prepared_attack_period(PERIOD)
	result._kernel = kernel
	result._geometry = geometry
	result._targets = targets
	result._blockers = blockers
	result._combat = combat
	return result


func position() -> RealmSweep.Point:
	return PlayerControlState.copy_point(_flight.position) if _flight != null else null


func heading() -> RealmSweep.Point:
	return PlayerControlState.copy_point(_flight.heading) if _flight != null else null


func echo_cues(tick: int) -> Array[StarterCombat.Cue]:
	var cues: Array[StarterCombat.Cue] = []
	for flight: Flight in _echo_flights:
		var cue := StarterCombat.Cue.new()
		cue.id = ECHO_CUE
		cue.position = PlayerControlState.copy_point(flight.position)
		cue.heading = PlayerControlState.copy_point(flight.heading)
		cue.radius = flight.radius
		cue.impact = tick
		cue.ends = tick
		cues.append(cue)
	return cues


func enter_arena(geometry: RealmGeometry) -> void:
	_geometry = geometry
	_flight = null
	_possible_echo = null
	for echo: WeaponEchoStrike in _pending_echoes:
		_kernel.discard_weapon_echo(echo.commitment)
	_pending_echoes.clear()
	_echo_flights.clear()


func advance(tick: int, candidates: Array[PlayerTargeting.Candidate], peak_damage: Quantity = null) -> bool:
	if tick <= 0 or tick > RunAuthority.MAX_TICK - PERIOD or (_last_tick >= 0 and tick != _last_tick + 1):
		return false
	var source := _kernel.actor_snapshot(_owner)
	if (_flight == null and source != null and source.is_alive() and source.accepts_new_actions
			and source.realm == _geometry.realm_id and _rewards.active_form(FAMILY) == FAMILY
			and source.cooldown_ready(FAMILY, CombatInstant.at_tick(tick))):
		var start := _geometry.circle_center(_owner, 0)
		if start == null:
			return false
		var aim := CombatDelivery.nearest_known_hostile(_kernel, _geometry, start, REACH, candidates,
			STEP, _rewards.rank(Sharpsight.ID))
		if aim != null and not _launch(tick, source, start, aim, _rewards.ranks()[FAMILY], peak_damage):
			return false
	if _flight != null:
		if not _fly(_flight, tick):
			return false
		if _flight.delivery == null:
			_flight = null
	if not _advance_echoes(tick, source, candidates):
		return false
	_last_tick = tick
	return true


func _launch(tick: int, source: CombatantState, start: RealmSweep.Point, aim: RealmSweep.Point, rank: int,
		peak_damage: Quantity) -> bool:
	var action := CombatAction.new()
	action.source = source.id
	action.source_life = source.life
	action.family = FAMILY
	action.cooldown = FAMILY
	action.cooldown_ticks = _attack_period
	action.origin = CombatOrigin.new()
	action.origin.owner = source.owner
	action.origin.provenance = source.provenance
	action.origin.source_slot = SLOT
	action.origin.activation = tick
	action.origin.committed_at = CombatInstant.at_tick(tick)
	action.ascending_pierce = rank == 5
	var part := CombatAction.Component.new()
	part.kind = CombatAction.Damage.MAGICAL
	part.base = _rewards.prepared_base_damage(12 + 4 * int(rank >= 2) + 4 * int(rank >= 4))
	BattleTempo.snapshot_peak_damage(part, peak_damage)
	action.components = [part]
	var delivery := CombatDelivery.activate(_kernel, action, _geometry.realm_id, 0, true)
	if delivery == null:
		return false
	_flight = Flight.new()
	_flight.delivery = delivery
	_flight.position = start
	_flight.heading = PlayerControlState.direction(start, aim, RealmSweep.Point.new(1, 0))
	_flight.remaining = REACH
	_flight.radius = 6.0 if rank >= 3 else 2.0
	var echo_rank := _rewards.rank(StarterCombat.ECHO_STRIKE)
	if echo_rank > 0:
		_possible_echo = WeaponEchoStrike.capture(action, start, _flight.heading, REACH, echo_rank,
			tick + ceili(REACH / STEP))
		_possible_echo.width = _flight.radius
	return true


func observe_closed_group(group: CombatKernel.WaveResult) -> void:
	if _possible_echo == null or group == null or group.result != CombatKernel.Result.CLOSED:
		return
	var parent := _possible_echo.qualify(group)
	if parent == null:
		return
	var key := _kernel.schedule_weapon_echo(_possible_echo.action, parent, _geometry.realm_id)
	if not key.is_empty():
		_possible_echo.commitment = key
		_pending_echoes.append(_possible_echo)
	_possible_echo = null


func _advance_echoes(tick: int, source: CombatantState, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	if _possible_echo != null and tick > _possible_echo.qualify_through:
		_possible_echo = null
	if _pending_echoes.is_empty() and _echo_flights.is_empty():
		return true
	var queued: Array[WeaponEchoStrike] = []
	for echo: WeaponEchoStrike in _pending_echoes:
		if source == null or source.life != echo.action.source_life or source.realm != _geometry.realm_id:
			_kernel.discard_weapon_echo(echo.commitment)
			continue
		if echo.due > tick and _combat != null and _combat.compresses_at(_owner, _geometry.realm_id, tick, echo.center):
			echo.due -= 1
		if echo.due > tick:
			queued.append(echo)
			continue
		var direction := _echo_heading(echo, candidates)
		if direction == null:
			return false
		var delivery := CombatDelivery.release_weapon_echo(_kernel, echo.commitment, _owner, _geometry.realm_id, tick)
		if delivery != null:
			var flight := Flight.new()
			flight.delivery = delivery
			flight.position = echo.center
			flight.heading = direction
			flight.remaining = echo.reach
			flight.radius = echo.width
			flight.life = source.life
			flight.visit = source.realm_visit
			_echo_flights.append(flight)
	_pending_echoes = queued
	var surviving: Array[Flight] = []
	for flight: Flight in _echo_flights:
		if (source == null or source.realm != _geometry.realm_id or source.life != flight.life
				or source.realm_visit != flight.visit):
			if not flight.delivery.finish():
				return false
			continue
		if not _fly(flight, tick):
			return false
		if flight.delivery != null:
			surviving.append(flight)
	_echo_flights = surviving
	return true


func _echo_heading(echo: WeaponEchoStrike, candidates: Array[PlayerTargeting.Candidate]) -> RealmSweep.Point:
	if echo.rank != 5:
		return echo.heading
	var open: Array[PlayerTargeting.Candidate] = []
	for candidate: PlayerTargeting.Candidate in CombatDelivery.settled_known_hostiles(_kernel, _geometry, candidates):
		if candidate.position == null:
			continue
		var sight := _geometry.certify_frozen_path(_geometry.realm_id, echo.center, candidate.position, 0.0, _blockers, _owner)
		if sight == null or not sight.unresolved.is_empty():
			return null
		if sight.contacts.is_empty():
			open.append(candidate)
	var target := PlayerTargeting.new().attack_target(echo.center, echo.reach, open)
	if target.is_empty():
		return echo.heading
	var aim := Sharpsight.aim(echo.center, _geometry.circle_center(target, 0), target, candidates, STEP,
		echo.reach, _rewards.rank(Sharpsight.ID))
	return PlayerControlState.direction(echo.center, aim, echo.heading)


func _fly(flight: Flight, tick: int) -> bool:
	var step := minf(STEP, flight.remaining)
	var finish := RealmSweep.Point.new(flight.position.x + flight.heading.x * step,
		flight.position.y + flight.heading.y * step)
	var sweep := flight.delivery.plan_sweep(_geometry, flight.position, finish, flight.radius, _targets, _blockers)
	if sweep == null:
		return false
	for contact: RealmGeometry.Contact in sweep.contacts:
		var target := _kernel.actor_snapshot(contact.entity)
		if target == null or not target.is_alive() or target.realm != _geometry.realm_id:
			continue
		if flight.delivery.admit(tick, contact, target.life, true) not in [CombatDelivery.Result.ADMITTED, CombatDelivery.Result.CADENCE]:
			return false
	flight.position = finish
	flight.remaining -= step
	if flight.remaining <= 0.0 or sweep.blocker != null:
		if not flight.delivery.finish():
			return false
		flight.delivery = null
	return true
