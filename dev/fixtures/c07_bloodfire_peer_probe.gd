extends "res://dev/fixtures/wp25_native_passage_probe.gd"
## The host resolves Bloodfire while the admitted guest sees the scoped field.

const BLOODFIRE_SEED := 3207
const ROSTER := preload("res://src/catalog/starter_roster.tres")
const TARGET := &"target"
const WITNESS := &"witness"
const FIELD := StarterCombatRules.BLOODFIRE
const LINGERING := StarterCombatRules.LINGERING_ESSENCE
const ARMS := {"pair": 0, "flame": 0, "pair-one": 1, "pair-two": 2, "flame-two": 2,
	"pair-four": 4, "pair-five": 5}
const RETREAT_TICK := 62
const FIELD_START := 61
const CAPTURE_TICKS := [91, 152]
const OBSERVE_TIMEOUT_MS := 8000
const DRAIN_TIMEOUT_MS := 4000

var _encounter: StarterEncounter
var _caster: StringName
var _arm: String
var _paired: bool
var _lingering: int
var _field_ends: int
var _last_tick: int
var _check_ticks: Array[int] = [0, 1, 61, 90, 91, 121, 151, 152, 156]
var _expected_pulses: Array[int] = []
var _capture_ticks: Array[int] = []
var _capture: String
var _display: StarterEncounterView
var _retreat_received := false
var _acknowledged: Array[int] = []
var _samples: Array[Array] = []
var _strikes: Array[int] = []
var _kills: Array[int] = []
var _pulses: Array[int] = []
var _resonance: Array[int] = []
var _captures: Array[int] = []


func _ready() -> void:
	_caster = StringName(OS.get_environment("AGIP_BLOODFIRE_CASTER"))
	_arm = OS.get_environment("AGIP_BLOODFIRE_ARM")
	_capture = OS.get_environment("AGIP_BLOODFIRE_CAPTURE")
	var valid_arm := _caster in [HOST, GUEST] and ARMS.has(_arm)
	if valid_arm:
		_prepare_arm()
	super._ready()
	if not is_processing() or _role not in ["host", "guest"]:
		return
	if not valid_arm:
		_finish(false)
		return
	if _role == "guest" and DisplayServer.get_name() != "headless":
		var floor := WorldExploration.create(WorldTopology.generate(BLOODFIRE_SEED), [GUEST])
		_display = StarterEncounterView.new()
		_display.position = Vector2(275, 66)
		_display.scale = Vector2(2, 2)
		add_child(_display)
		_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
		var title := Label.new()
		title.position = Vector2(365, 46)
		title.text = "%s · %s caster" % ["Bloodfire" if _paired else "Flame alone", _caster]
		if _lingering > 0:
			title.text += " · Lingering Essence %d" % _lingering
		add_child(title)


func _prepare_arm() -> void:
	_paired = _arm.begins_with("pair")
	_lingering = ARMS[_arm]
	_field_ends = [151, 173, 196, 196, 218, 218][_lingering]
	_capture_ticks.assign(CAPTURE_TICKS)
	if _lingering == 5:
		_capture_ticks.append(_field_ends)
	if _paired:
		_expected_pulses.assign(range(91, _field_ends + 1, 30))
	if _lingering > 0:
		_check_ticks.append_array([_field_ends - 1, _field_ends, _field_ends + 1])
		if _lingering >= 2:
			_check_ticks.append(181)
		if _lingering >= 4:
			_check_ticks.append(211)
		_check_ticks.sort()
	_last_tick = _check_ticks.back()


func _start_run() -> bool:
	var catalog := ROSTER.compile()
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = RUN
	setup.authority_id = HOST
	setup.epoch = EPOCH
	setup.seed = BLOODFIRE_SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: OUTSIDE, GUEST: OUTSIDE}
	var floor := WorldExploration.create(WorldTopology.generate(BLOODFIRE_SEED), [HOST, GUEST])
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	for seat: StringName in [HOST, GUEST]:
		var casting := seat == _caster
		var runes: Array[StringName] = [&"R04" if casting else &"", &"R01" if casting and _paired else &""]
		var learned := casting and _lingering > 0
		slots[0] = LINGERING if learned else &""
		var build := StarterEncounter.Build.new()
		build.preparation = RunPreparation.select(catalog, &"H01", &"W01", runes, slots, {&"R04": true, LINGERING: learned})
		build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(BLOODFIRE_SEED), seat)
		if build.powers == null or (learned and not _prepare_lingering(build.powers)):
			push_error("Bloodfire fixture could not prepare seat %s at rank %d" % [seat, _lingering if learned else 0])
			return false
		build.start = RealmSweep.Point.new(62, 128 if casting else 220)
		build.maximum_hp = Quantity.from_count(100)
		builds[seat] = build
	_encounter = StarterEncounter.assemble(setup, HOST, floor, builds)
	if _encounter == null:
		push_error("Bloodfire fixture could not assemble the encounter")
		return false
	_bridge = HostMovementBridge.new(_encounter)
	var creature := WorldEnemy.Rules.new()
	creature.faction = &"fixture"
	creature.family = &"fixture/target"
	creature.hp = Quantity.from_count(40)
	creature.damage = Quantity.from_count(1)
	creature.radius = 8.0
	creature.sight = 10.0
	creature.attack_range = 10.0
	creature.attack_radius = 8.0
	creature.windup_ticks = 1
	creature.recovery_ticks = 1
	if not _encounter.place_enemy(TARGET, creature, RealmSweep.Point.new(120, 128)):
		push_error("Bloodfire fixture could not place the opening target")
		return false
	creature.hp = Quantity.from_count(100)
	if not _encounter.place_enemy(WITNESS, creature, RealmSweep.Point.new(146, 128)):
		push_error("Bloodfire fixture could not place the pulse target")
		return false
	return true


func _prepare_lingering(queue: RunRewardQueue) -> bool:
	# Leave room for both seat-specific offer rotations to reach rank five.
	for step: int in range(1, 61):
		var offer := queue.read_offer(queue.earn(step))
		if not offer.options.has(LINGERING):
			continue
		if queue.select(offer.ordinal, LINGERING) != RunRewardQueue.Selection.APPLIED:
			return false
		if queue.rank(LINGERING) == _lingering:
			return true
	return false


func _publish_scope() -> bool:
	if Time.get_ticks_msec() >= _deadline:
		push_error("Bloodfire fixture reached its deadline before baseline publication")
		return false
	var baseline := MovementBaseline.new()
	baseline.realm = OUTSIDE
	baseline.state = _encounter.movement_state(GUEST, _baseline, 1)
	if (not _bridge.bind(1, _connection, EPOCH, RUN, EPOCH, OUTSIDE, GUEST, _baseline)
			or not _send(Kinds.BASELINE, baseline.pack()) or not _publish_sample(0)):
		push_error("Bloodfire fixture could not publish the initial scope")
		return false
	_deadline = Time.get_ticks_msec() + OBSERVE_TIMEOUT_MS
	return true


func _guest_ready(_peer: ENetPacketPeer) -> bool:
	if Time.get_ticks_msec() >= _deadline:
		return false
	_deadline = Time.get_ticks_msec() + OBSERVE_TIMEOUT_MS
	return true


func _process(delta: float) -> void:
	if Time.get_ticks_msec() >= _deadline:
		push_error("Bloodfire fixture reached its deadline during the %s observation" % _role)
		_finish(false)
		return
	super._process(delta)


func _run_host() -> void:
	var was_closing := _closing
	super._run_host()
	var now := Time.get_ticks_msec()
	if _closing and not was_closing and is_processing() and now < _deadline:
		_deadline = now + DRAIN_TIMEOUT_MS


func _queue_command(command: NativeSessionHost.Command) -> bool:
	var tick := _encounter.next_tick()
	if not _received_motion and tick == 1:
		_received_motion = _bridge.submit(_encounter, command) == Queued
		return _received_motion
	if _caster == GUEST and not _retreat_received and tick == RETREAT_TICK:
		_retreat_received = _bridge.submit(_encounter, command) == Queued
		return _retreat_received
	return false


func _advance_host() -> bool:
	return true


func _physics_process(_delta: float) -> void:
	if _role != "host" or not _received_motion:
		return
	var tick := _encounter.next_tick()
	if tick > _last_tick:
		return
	if tick == RETREAT_TICK:
		if _caster == GUEST and not _retreat_received:
			return
		if _caster == HOST:
			var retreat := RunIntent.new(RUN, EPOCH, OUTSIDE, HOST, tick, 1, PlayerCommand.MOVE_TO, _retreat())
			if _encounter.submit(HOST, retreat) != Queued:
				_finish(false)
				return
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect_combat():
		_finish(false)
		return
	if tick == 1 or (_caster == GUEST and tick in [RETREAT_TICK - 1, RETREAT_TICK]):
		var movement := _encounter.movement_state(GUEST, _baseline, tick + 1)
		if movement.acknowledged != (2 if tick == RETREAT_TICK else 1) or not _send(Kinds.STATE, movement.pack()):
			_finish(false)
			return
	if tick in _check_ticks and not _publish_sample(tick):
		_finish(false)


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster:
			return false
		if hit.target == TARGET and hit.family != FIELD:
			if hit.family == &"W01":
				_strikes.append(hit.at)
			elif hit.family not in [&"R01.bleed", CombatBurn.FAMILY]:
				return false
			if hit.eliminated:
				_kills.append(hit.at)
		elif hit.target == WITNESS and hit.family == FIELD and not hit.eliminated:
			_pulses.append(hit.at)
		elif hit.target == WITNESS and hit.family == CombatBurn.FINAL_RESONANCE and not hit.eliminated:
			_resonance.append(hit.at)
		else:
			return false
	return true


func _publish_sample(tick: int) -> bool:
	var view := _encounter.view_for(GUEST)
	var movement := _encounter.movement_state(GUEST, _baseline, tick + 1)
	return (_sample(view, tick)
		and _send(Kinds.VIEW, RecipientView.pack_encounter(view, movement, OUTSIDE, _encounter.party_statuses(), null)))


func _receive_view(peer: ENetPacketPeer, frame: NativeSessionFrame, _body: PackedByteArray) -> bool:
	if _replica.receive_frame(frame) != GuestReplica.Acceptance.APPLIED:
		return false
	var view := _replica.encounter_view(GUEST, RunAuthority.MAX_TICK)
	if (view == null or _samples.size() >= _check_ticks.size()
			or view.tick != _check_ticks[_samples.size()] or not _sample(view, view.tick)):
		return false
	if _display != null:
		_display.display(view)
		if view.tick in _capture_ticks:
			RenderingServer.frame_post_draw.connect(_save.bind(view.tick), CONNECT_ONE_SHOT)
	if view.tick == 0:
		return _send_motion(peer, 1, PlayerCommand.new(PlayerCommand.MOVE_AXES))
	if view.tick != _last_tick:
		return true
	if (Time.get_ticks_msec() >= _deadline
			or _acknowledged != ([1, 61, RETREAT_TICK] if _caster == GUEST else [1])
			or (_display != null and _captures != _capture_ticks)
			or _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) != OK):
		return false
	_frames[RELIABLE] = true
	_deadline = Time.get_ticks_msec() + DRAIN_TIMEOUT_MS
	return true


func _finish_guest_move(peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	var tick := scope.state.tick
	if scope.realm != OUTSIDE or scope.state.acknowledged != (2 if tick == RETREAT_TICK else 1):
		return false
	_acknowledged.append(tick)
	_frames[SEQUENCED] = true
	return tick != RETREAT_TICK - 1 or _send_motion(peer, 2, _retreat())


func _send_motion(peer: ENetPacketPeer, sequence: int, command: PlayerCommand) -> bool:
	var packet := _movement.issue(command)
	return not packet.is_empty() and _link.send(peer, SEQUENCED, EPOCH, sequence, packet) == OK


func _sample(view: StarterEncounter.View, tick: int) -> bool:
	var fields: Array[Array] = []
	var resonances: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == FIELD:
			fields.append([cue.position.x, cue.position.y, cue.reach, cue.impact, cue.ends])
		elif cue.id == CombatBurn.FINAL_RESONANCE:
			resonances.append([cue.position.x, cue.position.y, cue.reach, cue.impact, cue.ends])
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id != WITNESS:
			continue
		var pulses := _expected_pulses.filter(func(at: int) -> bool: return at <= tick).size()
		var expected_fields := [[120.0, 128.0, 28.0, FIELD_START, _field_ends]] if _paired and tick >= FIELD_START and tick < _field_ends else []
		if _lingering == 5:
			var hp_micros: int = fighter.hp.native_at_scale(6)
			_samples.append([tick, hp_micros, fields, resonances])
			var expected_cues := [[146.0, 128.0, 8.0, _field_ends, _field_ends + 10]] if tick >= _field_ends else []
			return (hp_micros == (100 - 5 * pulses) * 1000000 - (4361111 if tick >= _field_ends else 0)
				and fields == expected_fields and resonances == expected_cues)
		var hp: int = fighter.hp.native_at_scale(0)
		_samples.append([tick, hp, fields])
		if not resonances.is_empty():
			return false
		return hp == 100 - 5 * pulses and fields == expected_fields
	return false


func _host_verdict() -> bool:
	var mover := _encounter.movement_state(_caster, _baseline, _last_tick + 1)
	return (_encounter.next_tick() == _last_tick + 1 and _strikes == [1, 61] and _kills == [61]
		and _pulses == _expected_pulses and _samples.size() == _check_ticks.size()
		and _resonance == ([_field_ends] if _lingering == 5 else [])
		and mover.acknowledged == (2 if _caster == GUEST else 1) and mover.position.x == 46.0)


static func _retreat() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 46, 128)


func _save(tick: int) -> void:
	if get_viewport().get_texture().get_image().save_png(_capture.path_join("bloodfire-%d.png" % tick)) == OK:
		_captures.append(tick)


func _finish(passed: bool) -> void:
	set_physics_process(false)
	var receipt := {"role": _role, "arm": _arm, "caster": _caster,
		"passed": passed, "samples": _samples, "strikes": _strikes, "kills": _kills,
		"pulses": _pulses, "acknowledged": _acknowledged}
	if _lingering == 5:
		receipt.resonance = _resonance
	print("C07_BLOODFIRE_PEER ", JSON.stringify(receipt))
	super._finish(passed)
