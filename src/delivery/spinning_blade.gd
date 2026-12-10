class_name SpinningBlade
extends RefCounted
## P01 samples its authored orbit on fixed simulation steps and sweeps between samples.

const ID := &"P01"
const BLADE_TEMPEST := &"E01A"
const SLOT := 9
const ECHO_CUE := &"P10.orbit"
const REACH := 42.0
const TEMPEST_OUTER_REACH := 50.0
const RADIUS := 5.0
const TURN := 240
const STEP := 4
const PHASE_SCALE := RunPreparation.BASIS_POINTS
const FULL_TURN := TURN * PHASE_SCALE
const CONTACT_INTERVAL := 24
const MOMENTUM_CAP := 4
const RETENTION := 60
const DECAY_INTERVAL := 30

class ReferenceSweep:
	var start: RealmSweep.Point
	var finish: RealmSweep.Point
	var plan: CombatDelivery.SweepPlan

class Chord:
	var center: RealmSweep.Point
	var start: RealmSweep.Point
	var finish: RealmSweep.Point
	var orbital_heading: RealmSweep.Point
	var reference_start: RealmSweep.Point
	var reference_finish: RealmSweep.Point

	func rotated(angle: float) -> Chord:
		var result := Chord.new()
		result.center = center
		result.start = _rotate(start, angle)
		result.finish = _rotate(finish, angle)
		result.reference_start = _rotate(reference_start, angle)
		result.reference_finish = _rotate(reference_finish, angle)
		return result

	func _rotate(at: RealmSweep.Point, angle: float) -> RealmSweep.Point:
		var dx := at.x - center.x
		var dy := at.y - center.y
		return RealmSweep.Point.new(center.x + dx * cos(angle) - dy * sin(angle),
			center.y + dx * sin(angle) + dy * cos(angle))

class TurnEcho:
	var echo: WeaponEchoStrike
	var contacts: Dictionary[StringName, Chord] = {}
	var last_sample: int
	var chord: Chord

var _owner: StringName
var _kernel: CombatKernel
var _geometry: RealmGeometry
var _rewards: RunRewardQueue
var _combat: StarterCombat
var _hostiles: int
var _blockers: int
var _delivery: CombatDelivery
var _life := 0
var _phase := 0
var _start_cycle := true
var _previous_center: RealmSweep.Point
var _previous_count: int
var _reach := REACH
var _tempest_outer_reach: float
var _radius := RADIUS
var _outer_edge: bool
var _visible: Array[RealmSweep.Point] = []
var _ready_at: Dictionary[StringName, CombatInstant] = {}
var _target_lives: Dictionary[StringName, int] = {}
var _stacks := 0
var _last_hit := -1
var _decay_at := 0
var _last_tick := 0
var _open_echo: TurnEcho
var _echo_turns: Dictionary[int, TurnEcho] = {}
var _pending_echoes: Array[TurnEcho] = []
var _echo_cues: Array[StarterCombat.Cue] = []


func _init(owner: StringName, kernel: CombatKernel, geometry: RealmGeometry, rewards: RunRewardQueue,
		combat: StarterCombat, hostiles: int, blockers: int) -> void:
	_owner = owner
	_kernel = kernel
	_geometry = geometry
	_rewards = rewards
	_combat = combat
	_hostiles = hostiles
	_blockers = blockers


func positions() -> Array[RealmSweep.Point]:
	var result: Array[RealmSweep.Point] = []
	for point: RealmSweep.Point in _visible:
		result.append(PlayerControlState.copy_point(point))
	return result


func blade_radius() -> float:
	return _radius


func echo_cues() -> Array[StarterCombat.Cue]:
	return _echo_cues.duplicate()


func enter_arena(geometry: RealmGeometry) -> void:
	_geometry = geometry
	_delivery = null
	_previous_center = null
	_previous_count = 0
	_visible.clear()
	_ready_at.clear()
	_target_lives.clear()
	_open_echo = null
	_echo_turns.clear()
	for pending: TurnEcho in _pending_echoes:
		_kernel.discard_weapon_echo(pending.echo.commitment)
	_pending_echoes.clear()
	_echo_cues.clear()


func observe(group: CombatKernel.WaveResult) -> void:
	if group == null or group.due == null or group.result != CombatKernel.Result.CLOSED:
		return
	_reserve_echo(group)
	if _rewards.rank(ID) < 5 or group.due.tick <= _last_hit:
		return
	for hit: CombatKernel.Hit in group.hits:
		if (hit.source == _owner and hit.family == ID and hit.source_life == _life and hit.parent == 0
				and hit.origin.source_slot == SLOT and hit.dealt_hostile_damage()):
			_stacks = mini(_stacks + 1, MOMENTUM_CAP)
			_last_hit = group.due.tick
			_decay_at = _last_hit + RETENTION + 1
			return


func advance(tick: int, prices: Dictionary[StringName, Quantity] = {}, tempo_bonus: int = 0,
		peak_damage: Quantity = null, candidates: Array[PlayerTargeting.Candidate] = []) -> bool:
	if tick <= 0 or tick != _last_tick + 1 or tempo_bonus < 0:
		return false
	_last_tick = tick
	_echo_cues = _echo_cues.filter(func(cue: StarterCombat.Cue) -> bool: return cue.ends >= tick)
	var rank := _rewards.rank(ID)
	if rank == 0 and _life == 0 and _pending_echoes.is_empty():
		return true
	var actor := _kernel.actor_snapshot(_owner)
	if actor == null or not _release_echoes(tick, actor, candidates):
		return false
	for activation: int in _echo_turns.keys():
		var sampled := _echo_turns[activation]
		if sampled != _open_echo and sampled.last_sample < tick - 1:
			_echo_turns.erase(activation)
	if rank == 0 or not actor.is_alive() or actor.life != _life:
		if not _restart_life():
			return false
		if rank == 0 or not actor.is_alive():
			return true
		_life = actor.life
	var center := _geometry.circle_center(_owner, 0)
	if center == null:
		return false
	if _start_cycle:
		if _delivery != null and not _delivery.finish():
			return false
		_delivery = null
		_open_echo = null
		if actor.accepts_new_actions:
			var spatial_rank := _rewards.rank(StarterCombatRules.SPATIAL_REACH)
			_reach = StarterCombatRules.expanded_distance(REACH, spatial_rank)
			_tempest_outer_reach = StarterCombatRules.expanded_distance(TEMPEST_OUTER_REACH, spatial_rank) \
				if _rewards.active_form(ID) == BLADE_TEMPEST else 0.0
			_radius = StarterCombatRules.expanded_distance(RADIUS, spatial_rank)
			_outer_edge = spatial_rank == 5
			var action := _combat.spinning_blade_action(actor, tick, rank, prices, peak_damage, _outer_edge)
			_delivery = CombatDelivery.activate(_kernel, action, _geometry.realm_id)
			if _delivery != null:
				_combat.note_paid_blade_revolution(actor, tick)
				var echo_rank := _rewards.rank(StarterCombat.ECHO_STRIKE)
				if echo_rank > 0:
					_open_echo = TurnEcho.new()
					_open_echo.echo = WeaponEchoStrike.capture(action, center, null, _reach, echo_rank, 0)
					_open_echo.echo.width = _radius
					_echo_turns[tick] = _open_echo
		_start_cycle = false
		_prune(CombatInstant.at_tick(tick))
	if _stacks > 0 and tick >= _decay_at:
		_stacks -= 1
		_decay_at += DECAY_INTERVAL
	var momentum := _stacks if rank == 5 else 0
	var next_phase := _phase + (STEP + momentum) * PHASE_SCALE + STEP * tempo_bonus
	var count := 4 if _tempest_outer_reach > 0.0 else (2 if rank >= 3 else 1)
	var ordered: Array[RealmGeometry.Contact] = []
	var chords: Dictionary[RealmGeometry.Contact, Chord] = {}
	_visible.clear()
	for blade: int in count:
		if _delivery == null:
			continue
		var from := _previous_center if blade < _previous_count else center
		var reach := _reach if blade < 2 else _tempest_outer_reach
		var start_phase := _blade_phase(_phase, blade)
		var finish_phase := _blade_phase(next_phase, blade)
		var start := _point(from, start_phase, reach)
		var finish := _point(center, finish_phase, reach)
		var radial := _geometry.certify_frozen_path(_geometry.realm_id, center, finish, _radius, _blockers, _owner)
		if radial == null or not radial.unresolved.is_empty():
			return false
		if radial.contacts.is_empty():
			_visible.append(finish)
		var plan := _delivery.plan_sweep(_geometry, start, finish, _radius, _hostiles, _blockers)
		if plan == null:
			return false
		var sampled: Chord
		if not plan.contacts.is_empty():
			sampled = Chord.new()
			sampled.center = center
			sampled.start = start
			sampled.finish = finish
			# Compare offsets within the ring so owner translation cannot reverse a blade's push.
			sampled.orbital_heading = RealmSweep.Point.new((finish.x - center.x) - (start.x - from.x),
				(finish.y - center.y) - (start.y - from.y))
			if _open_echo != null:
				var authored_reach := REACH if blade < 2 else TEMPEST_OUTER_REACH
				sampled.reference_start = _point(from, start_phase, authored_reach)
				sampled.reference_finish = _point(center, finish_phase, authored_reach)
		for contact: RealmGeometry.Contact in plan.contacts:
			if not CombatDelivery.insert_ordered_contact(ordered, contact):
				return false
			chords[contact] = sampled
	var reference: Array[ReferenceSweep] = []
	if _outer_edge and not ordered.is_empty():
		for blade: int in count:
			var from := _previous_center if blade < _previous_count else center
			var authored_reach := REACH if blade < 2 else TEMPEST_OUTER_REACH
			var chord := ReferenceSweep.new()
			chord.start = _point(from, _blade_phase(_phase, blade), authored_reach)
			chord.finish = _point(center, _blade_phase(next_phase, blade), authored_reach)
			chord.plan = _delivery.plan_sweep(_geometry, chord.start, chord.finish, RADIUS, _hostiles, _blockers)
			if chord.plan == null:
				return false
			reference.append(chord)
	for contact: RealmGeometry.Contact in ordered:
		if not _admit(tick, center, contact, reference, chords.get(contact)):
			return false
	_previous_center = center
	_previous_count = count
	_start_cycle = next_phase >= FULL_TURN
	_phase = next_phase % FULL_TURN
	return true


func _admit(tick: int, center: RealmSweep.Point, contact: RealmGeometry.Contact, reference: Array[ReferenceSweep],
		chord: Chord) -> bool:
	var target := _kernel.actor_vitals(contact.entity)
	if target == null or target.realm != _geometry.realm_id or target.hp.sign_value <= 0:
		return true
	var due := CombatInstant.at_contact(tick, contact.proof)
	if due == null:
		return false
	if _target_lives.get(contact.entity, 0) == target.life:
		var order := due.order_against(_ready_at[contact.entity])
		if order == RealmCircleTime.Order.UNRESOLVED:
			return false
		if order == RealmCircleTime.Order.BEFORE:
			return true
	var sight := _sight(center, contact)
	if sight == RealmCircleTime.Result.UNRESOLVED:
		return false
	if sight != RealmCircleTime.Result.HIT:
		return true
	var added := false
	if not reference.is_empty():
		match _reference_contact(center, contact, reference):
			RealmCircleTime.Result.UNRESOLVED: return false
			RealmCircleTime.Result.MISS: added = true
	var next := due.after_ticks(CONTACT_INTERVAL)
	if (next == null or _delivery.admit(tick, contact, target.life, true, 0, null, chord.orbital_heading,
			CombatAction.Stage.PRIMARY, added) != CombatDelivery.Result.ADMITTED):
		return false
	_ready_at[contact.entity] = next
	_target_lives[contact.entity] = target.life
	if _open_echo != null:
		_open_echo.last_sample = tick
		_open_echo.contacts[contact.entity] = chord
	return true


func _reference_contact(center: RealmSweep.Point, actual: RealmGeometry.Contact,
		reference: Array[ReferenceSweep]) -> RealmCircleTime.Result:
	for chord: ReferenceSweep in reference:
		if chord.plan.blocker != null:
			match actual.proof.order_against(chord.plan.blocker.proof):
				RealmCircleTime.Order.SAME, RealmCircleTime.Order.AFTER: continue
				RealmCircleTime.Order.UNRESOLVED: return RealmCircleTime.Result.UNRESOLVED
		for prior: RealmGeometry.Contact in chord.plan.contacts:
			if prior.entity != actual.entity:
				continue
			var start := _geometry.circle_center(prior.entity, prior.shape)
			var finish := _geometry.circle_motion_end(prior.entity, prior.shape)
			var overlap := actual.proof.disk_overlap(chord.start, RADIUS, start, finish if finish != null else start,
				_geometry.circle_radius(prior.entity, prior.shape), chord.finish)
			if overlap == RealmCircleTime.Result.MISS:
				continue
			if overlap == RealmCircleTime.Result.UNRESOLVED:
				return overlap
			var sight := _geometry.certify_frozen_path(_geometry.realm_id, center, start, 0, _blockers, _owner)
			if sight == null or not sight.unresolved.is_empty():
				return RealmCircleTime.Result.UNRESOLVED
			if sight.contacts.is_empty():
				return RealmCircleTime.Result.HIT
	return RealmCircleTime.Result.MISS


func _prune(now: CombatInstant) -> void:
	for target: StringName in _ready_at.keys():
		if _ready_at[target].order_against(now) in [RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]:
			_ready_at.erase(target)
			_target_lives.erase(target)


func _restart_life() -> bool:
	if _delivery != null and not _delivery.finish():
		return false
	_delivery = null
	_open_echo = null
	_life = 0
	_phase = 0
	_start_cycle = true
	_stacks = 0
	_last_hit = -1
	_previous_center = null
	_previous_count = 0
	_visible.clear()
	# A new owner life cannot bypass a surviving target life's contact interval.
	return true


func _reserve_echo(group: CombatKernel.WaveResult) -> void:
	for hit: CombatKernel.Hit in group.hits:
		if hit.source != _owner or hit.family != ID or hit.origin.source_slot != SLOT:
			continue
		var sampled: TurnEcho = _echo_turns.get(hit.origin.activation)
		if sampled == null or not WeaponEchoStrike.is_parent_hit(hit, sampled.echo.action):
			continue
		var parent := sampled.echo.qualify(group)
		var chord: Chord = sampled.contacts.get(parent.target)
		if chord != null:
			var key := _kernel.schedule_weapon_echo(sampled.echo.action, parent, _geometry.realm_id)
			if not key.is_empty():
				sampled.echo.commitment = key
				sampled.chord = chord
				_pending_echoes.append(sampled)
		_echo_turns.erase(hit.origin.activation)
		if _open_echo == sampled:
			_open_echo = null


func _release_echoes(tick: int, source: CombatantState, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	var waiting: Array[TurnEcho] = []
	for pending: TurnEcho in _pending_echoes:
		var echo := pending.echo
		if source.life != echo.action.source_life or source.realm != _geometry.realm_id:
			_kernel.discard_weapon_echo(echo.commitment)
			continue
		if echo.due > tick and _combat.compresses_at(_owner, _geometry.realm_id, tick, pending.chord.center):
			echo.due -= 1
		if echo.due > tick:
			waiting.append(pending)
			continue
		var delivery := CombatDelivery.release_weapon_echo(_kernel, echo.commitment, _owner, _geometry.realm_id, tick)
		if delivery != null and not _sweep_echo(delivery, pending, tick, candidates):
			return false
	_pending_echoes = waiting
	return true


func _sweep_echo(delivery: CombatDelivery, pending: TurnEcho, tick: int, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	var chord := pending.chord
	var echo := pending.echo
	if echo.rank == 5:
		chord = _adaptive_chord(delivery, pending, candidates)
		if chord == null:
			return false
	var plan := delivery.plan_sweep(_geometry, chord.start, chord.finish, echo.width, _hostiles, _blockers, true)
	if plan == null:
		return false
	var reference: Array[ReferenceSweep] = []
	if echo.action.outer_edge and not plan.contacts.is_empty():
		var base := ReferenceSweep.new()
		base.start = chord.reference_start
		base.finish = chord.reference_finish
		base.plan = delivery.plan_sweep(_geometry, base.start, base.finish, RADIUS, _hostiles, _blockers)
		if base.plan == null:
			return false
		reference.append(base)
	for contact: RealmGeometry.Contact in plan.contacts:
		var actor := _kernel.actor_vitals(contact.entity)
		if actor == null or actor.realm != _geometry.realm_id or actor.hp.sign_value <= 0:
			continue
		var sight := _sight(chord.center, contact)
		if sight == RealmCircleTime.Result.UNRESOLVED:
			return false
		if sight != RealmCircleTime.Result.HIT:
			continue
		var edge := _reference_contact(chord.center, contact, reference)
		if edge == RealmCircleTime.Result.UNRESOLVED:
			return false
		var added := echo.action.outer_edge and edge == RealmCircleTime.Result.MISS
		if delivery.admit(tick, contact, actor.life, true, 0, null, null,
				CombatAction.Stage.PRIMARY, added) not in [CombatDelivery.Result.ADMITTED, CombatDelivery.Result.CADENCE]:
			return false
	if not delivery.finish():
		return false
	var cue := StarterCombat.Cue.new()
	cue.id = ECHO_CUE
	cue.position = chord.start
	cue.heading = PlayerControlState.direction(chord.start, plan.finish, RealmSweep.Point.new(1, 0))
	cue.reach = sqrt((plan.finish.x - chord.start.x) ** 2 + (plan.finish.y - chord.start.y) ** 2)
	cue.radius = echo.width
	cue.impact = tick
	cue.ends = mini(tick + 2, RunAuthority.MAX_TICK)
	_echo_cues.append(cue)
	return true


func _adaptive_chord(delivery: CombatDelivery, pending: TurnEcho, candidates: Array[PlayerTargeting.Candidate]) -> Chord:
	var chord := pending.chord
	var echo := pending.echo
	var ranked := CombatDelivery.settled_known_hostiles(_kernel, _geometry, candidates)
	ranked.sort_custom(func(left: PlayerTargeting.Candidate, right: PlayerTargeting.Candidate) -> bool:
		return PlayerTargeting._nearer(chord.center, left, right))
	var midpoint := Vector2((chord.start.x + chord.finish.x) * 0.5 - chord.center.x,
		(chord.start.y + chord.finish.y) * 0.5 - chord.center.y)
	if midpoint.is_zero_approx():
		return chord
	for target: PlayerTargeting.Candidate in ranked:
		var radial := Vector2(target.position.x - chord.center.x, target.position.y - chord.center.y)
		if radial.is_zero_approx():
			continue
		var aimed := chord.rotated(midpoint.angle_to(radial))
		var plan := delivery.plan_sweep(_geometry, aimed.start, aimed.finish, echo.width, _hostiles, _blockers)
		if plan == null:
			return null
		for contact: RealmGeometry.Contact in plan.contacts:
			if contact.entity != target.id:
				continue
			match _sight(chord.center, contact):
				RealmCircleTime.Result.HIT: return aimed
				RealmCircleTime.Result.UNRESOLVED: return null
	return chord


func _sight(center: RealmSweep.Point, contact: RealmGeometry.Contact) -> RealmCircleTime.Result:
	var at := _geometry.circle_center(contact.entity, contact.shape)
	if at == null:
		return RealmCircleTime.Result.UNRESOLVED
	var clear := _geometry.certify_frozen_path(_geometry.realm_id, center, at, 0, _blockers, _owner)
	if clear == null or not clear.unresolved.is_empty():
		return RealmCircleTime.Result.UNRESOLVED
	return RealmCircleTime.Result.HIT if clear.contacts.is_empty() else RealmCircleTime.Result.MISS


static func _blade_phase(phase: int, blade: int) -> int:
	var shift := (blade % 2) * (FULL_TURN >> 1)
	return phase + shift if blade < 2 else (FULL_TURN >> 2) + shift - phase


static func _point(center: RealmSweep.Point, phase: int, reach: float) -> RealmSweep.Point:
	var angle := TAU * (float(phase % FULL_TURN) / PHASE_SCALE) / TURN
	return RealmSweep.Point.new(center.x + reach * cos(angle), center.y + reach * sin(angle))
