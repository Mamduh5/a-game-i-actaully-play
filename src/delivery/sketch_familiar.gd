class_name SketchFamiliar
extends RefCounted
## One personal P02 slot. Each launched quill retains its own direction and
## penetration allowance while both quills share the paid source activation.

const FAMILY := &"P02"
const SLOT := 3
const ECHO_CUE := &"P10.quill"
const REACH := 240.0
const DART_STEP := 12.0
const DART_RADIUS := 1.0
const FOLLOW_STEP := 3.0
const PERIOD := 60

class Dart:
	var position: RealmSweep.Point
	var direction: RealmSweep.Point
	var remaining := REACH
	var penetrations: int
	var phase: int

class Volley:
	var delivery: CombatDelivery
	var darts: Array[Dart] = []
	var is_echo: bool
	var life: int
	var visit: int

class EchoVolley:
	var attack: WeaponEchoStrike
	var headings: Array[RealmSweep.Point] = []
	var familiar_rank: int
	var visit: int

var _kernel: CombatKernel
var _geometry: RealmGeometry
var _owner: StringName
var _rewards: RunRewardQueue
var _attack_period: int
var _essence: SharedEssence
var _combat: StarterCombat
var _recovery: CombatCadenceProgress
var _targets: int
var _blockers: int
var _position: RealmSweep.Point
var _last_tick := -1
var _volleys: Array[Volley] = []
var _echoes: Array[EchoVolley] = []


static func create(kernel: CombatKernel, geometry: RealmGeometry, owner: StringName,
		rewards: RunRewardQueue, targets: int, blockers: int, essence: SharedEssence = null,
		combat: StarterCombat = null) -> SketchFamiliar:
	if kernel == null or geometry == null or rewards == null or rewards.bound_seat != owner or targets <= 0 or blockers <= 0:
		return null
	var actor := kernel.actor_snapshot(owner)
	if actor == null or actor.owner != owner or actor.realm != geometry.realm_id:
		return null
	var result := SketchFamiliar.new()
	result._kernel = kernel
	result._geometry = geometry
	result._owner = owner
	result._essence = essence
	result._combat = combat
	result._rewards = rewards
	result._attack_period = rewards.prepared_attack_period(PERIOD)
	result._targets = targets
	result._blockers = blockers
	return result


func position() -> RealmSweep.Point:
	return PlayerControlState.copy_point(_position) if _position != null else null


func dart_positions() -> Array[RealmSweep.Point]:
	var result: Array[RealmSweep.Point] = []
	for volley: Volley in _volleys:
		if volley.is_echo:
			continue
		for dart: Dart in volley.darts:
			result.append(PlayerControlState.copy_point(dart.position))
	return result


func echo_cues(tick: int) -> Array[StarterCombat.Cue]:
	var result: Array[StarterCombat.Cue] = []
	for volley: Volley in _volleys:
		if not volley.is_echo:
			continue
		for dart: Dart in volley.darts:
			var cue := StarterCombat.Cue.new()
			cue.id = ECHO_CUE
			cue.position = PlayerControlState.copy_point(dart.position)
			cue.heading = PlayerControlState.copy_point(dart.direction)
			cue.radius = DART_RADIUS
			cue.impact = tick
			cue.ends = tick
			result.append(cue)
	return result


func enter_arena(geometry: RealmGeometry) -> void:
	_geometry = geometry
	_position = null
	_volleys.clear()
	for entry: EchoVolley in _echoes:
		_kernel.discard_weapon_echo(entry.attack.commitment)
	_echoes.clear()


func advance(tick: int, candidates: Array[PlayerTargeting.Candidate], tempo_bonus: int = 0,
		peak_damage: Quantity = null) -> bool:
	if tick <= 0 or tick >= RunAuthority.MAX_TICK or (_last_tick >= 0 and tick != _last_tick + 1):
		return false
	var actor := _kernel.actor_snapshot(_owner)
	var bonus := 0
	if _essence != null and actor != null:
		bonus = _essence.bonus_at(tick, actor.life)
	if _recovery != null:
		var rate := Quantity.from_count(RunPreparation.BASIS_POINTS + _rewards.prepared_frequency_basis_points() + bonus + tempo_bonus, 4)
		var cycles := _recovery.advance(1, rate)
		if cycles < 0:
			return false
		if cycles > 0:
			_recovery = null
	if (actor != null and actor.realm == _geometry.realm_id and actor.is_alive() and actor.accepts_new_actions
			and _rewards.active_form(FAMILY) == FAMILY):
		var owner_pose := _geometry.circle_center(_owner, 0)
		if owner_pose == null or not _follow(owner_pose):
			return false
		if _recovery == null and actor.cooldown_ready(FAMILY, CombatInstant.at_tick(tick)):
			var rank := _rewards.rank(FAMILY)
			var headings := _aim(_position, candidates, rank)
			if not headings.is_empty() and not _launch(tick, actor, headings, rank, bonus, peak_damage):
				return false
	else:
		_position = null
	if not _release_echoes(tick, actor, candidates):
		return false
	for index: int in range(_volleys.size() - 1, -1, -1):
		var volley := _volleys[index]
		if volley.is_echo and (actor == null or actor.life != volley.life or actor.realm != _geometry.realm_id
				or actor.realm_visit != volley.visit):
			if not volley.delivery.finish():
				return false
			_volleys.remove_at(index)
			continue
		for i: int in range(volley.darts.size() - 1, -1, -1):
			var dart := volley.darts[i]
			if not _fly(tick, volley.delivery, dart):
				return false
			if dart.remaining <= 0 or dart.penetrations == 0:
				volley.darts.remove_at(i)
		if volley.darts.is_empty():
			if not volley.delivery.finish():
				return false
			_volleys.remove_at(index)
	_last_tick = tick
	return true


func _follow(owner_pose: RealmSweep.Point) -> bool:
	if _position == null:
		_position = PlayerControlState.copy_point(owner_pose)
	var desired := Vector2(owner_pose.x - 16.0 - _position.x, owner_pose.y - _position.y)
	var step := desired.limit_length(FOLLOW_STEP)
	var finish := RealmSweep.Point.new(_position.x + step.x, _position.y + step.y)
	var path := _geometry.certify_frozen_path(_geometry.realm_id, _position, finish, 2.0, _blockers, _owner)
	if path == null or not path.unresolved.is_empty():
		return false
	if path.contacts.is_empty():
		_position = finish
	return true


func _aim(origin: RealmSweep.Point, candidates: Array[PlayerTargeting.Candidate], rank: int) -> Array[RealmSweep.Point]:
	var sharpsight_rank := _rewards.rank(Sharpsight.ID)
	if rank >= 3 and sharpsight_rank >= 5:
		var independent := _convergent_aim(origin, candidates, sharpsight_rank)
		if not independent.is_empty():
			return independent
	var target := CombatDelivery.nearest_known_hostile(_kernel, _geometry, origin, REACH, candidates,
		DART_STEP, sharpsight_rank)
	var headings: Array[RealmSweep.Point] = []
	if target != null:
		var forward := PlayerControlState.direction(origin, target, RealmSweep.Point.new(1, 0))
		for angle: float in ([-3.0, 3.0] if rank >= 3 else [0.0]):
			var axis := Vector2(forward.x, forward.y).rotated(deg_to_rad(angle))
			headings.append(RealmSweep.Point.new(axis.x, axis.y))
	return headings


func _convergent_aim(origin: RealmSweep.Point, candidates: Array[PlayerTargeting.Candidate],
		rank: int) -> Array[RealmSweep.Point]:
	var targets: Array[PlayerTargeting.Candidate] = []
	var directions: Dictionary[StringName, RealmSweep.Point] = {}
	for target: PlayerTargeting.Candidate in CombatDelivery.settled_known_hostiles(_kernel, _geometry, candidates):
		if directions.has(target.id) or not _within_reach(origin, target.position):
			continue
		var predicted := Sharpsight.aim(origin, target.position, target.id, [target], DART_STEP, REACH, rank)
		if not _within_reach(origin, predicted):
			continue
		var sight := _geometry.certify_frozen_path(_geometry.realm_id, origin, predicted, DART_RADIUS, _blockers, _owner)
		if sight == null or not sight.contacts.is_empty() or not sight.unresolved.is_empty():
			continue
		directions[target.id] = PlayerControlState.direction(origin, predicted, RealmSweep.Point.new(1, 0))
		targets.append(target)
	var selector := PlayerTargeting.new()
	var first := selector.attack_target(origin, REACH, targets)
	if first.is_empty():
		return []
	for index: int in range(targets.size()):
		if targets[index].id == first:
			targets.remove_at(index)
			break
	var second := selector.attack_target(origin, REACH, targets)
	var headings: Array[RealmSweep.Point] = [directions[first], directions.get(second, directions[first])]
	return headings


func _within_reach(origin: RealmSweep.Point, point: RealmSweep.Point) -> bool:
	if point == null:
		return false
	var dx := point.x - origin.x
	var dy := point.y - origin.y
	return dx * dx + dy * dy <= REACH * REACH


func _launch(tick: int, actor: CombatantState, headings: Array[RealmSweep.Point], rank: int, bonus: int,
		peak_damage: Quantity) -> bool:
	var action := CombatAction.new()
	action.source = _owner
	action.source_life = actor.life
	action.family = FAMILY
	if _essence == null:
		action.cooldown = FAMILY
		action.cooldown_ticks = _attack_period
	action.origin = CombatOrigin.new()
	action.origin.owner = actor.owner
	action.origin.provenance = actor.provenance
	action.origin.source_slot = SLOT
	action.origin.activation = tick
	action.origin.committed_at = CombatInstant.at_tick(tick)
	var part := CombatAction.Component.new()
	part.base = _rewards.prepared_base_damage(8 + 2 * int(rank >= 2) + 2 * int(rank >= 4))
	if bonus > 0:
		part.base = part.base.multiply(Quantity.from_count(RunPreparation.BASIS_POINTS + bonus, 4))
	BattleTempo.snapshot_peak_damage(part, peak_damage)
	action.components = [part]
	var delivery := CombatDelivery.activate(_kernel, action, _geometry.realm_id, 0, true)
	if delivery == null:
		return false
	_add_volley(delivery, _position, headings, rank, actor)
	var echo_rank := _rewards.rank(StarterCombat.ECHO_STRIKE)
	var flight_ticks := ceili(REACH / DART_STEP)
	if echo_rank > 0 and tick <= RunAuthority.MAX_TICK - WeaponEchoStrike.DELAY - 2 * flight_ticks:
		var entry := EchoVolley.new()
		entry.attack = WeaponEchoStrike.capture(action, _position, null, REACH, echo_rank, tick + flight_ticks)
		entry.headings = headings.duplicate()
		entry.familiar_rank = rank
		entry.visit = actor.realm_visit
		_echoes.append(entry)
	if _essence != null:
		_recovery = CombatCadenceProgress.create(PERIOD)
	return true


func _add_volley(delivery: CombatDelivery, origin: RealmSweep.Point, headings: Array[RealmSweep.Point],
		rank: int, actor: CombatantState, is_echo: bool = false) -> void:
	var volley := Volley.new()
	volley.delivery = delivery
	volley.is_echo = is_echo
	volley.life = actor.life
	volley.visit = actor.realm_visit
	for heading: RealmSweep.Point in headings:
		var dart := Dart.new()
		dart.position = PlayerControlState.copy_point(origin)
		dart.direction = heading
		dart.phase = volley.darts.size()
		dart.penetrations = 2 if rank >= 5 else 1
		volley.darts.append(dart)
	_volleys.append(volley)


func observe_closed_group(group: CombatKernel.WaveResult) -> void:
	if _echoes.is_empty() or group == null or group.result != CombatKernel.Result.CLOSED:
		return
	var actor := _kernel.actor_vitals(_owner)
	for index: int in range(_echoes.size() - 1, -1, -1):
		var entry := _echoes[index]
		var echo := entry.attack
		if not echo.commitment.is_empty():
			continue
		if (actor == null or actor.realm != _geometry.realm_id or actor.life != echo.action.source_life
				or actor.realm_visit != entry.visit or group.due.tick > echo.qualify_through):
			_echoes.remove_at(index)
			continue
		var parent := echo.qualify(group)
		if parent == null:
			continue
		echo.commitment = _kernel.schedule_weapon_echo(echo.action, parent, _geometry.realm_id)
		if echo.commitment.is_empty():
			_echoes.remove_at(index)


func _release_echoes(tick: int, actor: CombatantState, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	for index: int in range(_echoes.size() - 1, -1, -1):
		var entry := _echoes[index]
		var echo := entry.attack
		if (actor == null or actor.realm != _geometry.realm_id or actor.life != echo.action.source_life
				or actor.realm_visit != entry.visit):
			_kernel.discard_weapon_echo(echo.commitment)
			_echoes.remove_at(index)
			continue
		if echo.commitment.is_empty():
			if tick > echo.qualify_through:
				_echoes.remove_at(index)
			continue
		if echo.due > tick and _combat != null and _combat.compresses_at(_owner, _geometry.realm_id, tick, echo.center):
			echo.due -= 1
		if echo.due > tick:
			continue
		var headings := entry.headings
		if echo.rank == 5:
			var exposed: Array[PlayerTargeting.Candidate] = []
			for candidate: PlayerTargeting.Candidate in CombatDelivery.settled_known_hostiles(_kernel, _geometry, candidates):
				if not _within_reach(echo.center, candidate.position):
					continue
				var sight := _geometry.certify_frozen_path(_geometry.realm_id, echo.center, candidate.position,
					DART_RADIUS, _blockers, _owner)
				if sight == null or not sight.unresolved.is_empty():
					return false
				if sight.contacts.is_empty():
					exposed.append(candidate)
			var selected := _aim(echo.center, exposed, entry.familiar_rank)
			if not selected.is_empty():
				headings = selected
		var delivery := CombatDelivery.release_weapon_echo(_kernel, echo.commitment, _owner, _geometry.realm_id, tick)
		if delivery != null:
			_add_volley(delivery, echo.center, headings, entry.familiar_rank, actor, true)
		_echoes.remove_at(index)
	return true


func _fly(tick: int, delivery: CombatDelivery, dart: Dart) -> bool:
	var step := minf(dart.remaining, DART_STEP)
	var finish := RealmSweep.Point.new(dart.position.x + dart.direction.x * step, dart.position.y + dart.direction.y * step)
	var sweep := delivery.plan_sweep(_geometry, dart.position, finish, DART_RADIUS, _targets, _blockers)
	if sweep == null:
		return false
	for contact: RealmGeometry.Contact in sweep.contacts:
		var target := _kernel.actor_snapshot(contact.entity)
		if target == null or not target.is_alive() or target.realm != _geometry.realm_id:
			continue
		match delivery.admit(tick, contact, target.life, true, dart.phase):
			CombatDelivery.Result.CADENCE: continue
			CombatDelivery.Result.ADMITTED: dart.penetrations -= 1
			_: return false
		if dart.penetrations == 0:
			break
	dart.remaining = 0.0 if sweep.blocker != null else dart.remaining - step
	dart.position = finish
	return true
