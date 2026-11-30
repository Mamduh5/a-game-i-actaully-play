extends "res://dev/fixtures/wp25_native_passage_probe.gd"
## The host resolves Bloodfire while the admitted guest sees the scoped field.

const BLOODFIRE_SEED := 3207
const ROSTER := preload("res://src/catalog/starter_roster.tres")
const TARGET := &"target"
const WITNESS := &"witness"
const FIELD := StarterCombatRules.BLOODFIRE
const RETREAT_TICK := 62
const LAST_TICK := 156
const CHECK_TICKS := [0, 1, 61, 90, 91, 121, 151, 152, LAST_TICK]
const FIELD_CUE := [120.0, 128.0, 28.0, 61, 151]

var _encounter: StarterEncounter
var _caster: StringName
var _arm: String
var _capture: String
var _display: StarterEncounterView
var _retreat_received := false
var _acknowledged: Array[int] = []
var _samples: Array[Array] = []
var _strikes: Array[int] = []
var _kills: Array[int] = []
var _pulses: Array[int] = []
var _captures: Array[int] = []


func _ready() -> void:
	_caster = StringName(OS.get_environment("AGIP_BLOODFIRE_CASTER"))
	_arm = OS.get_environment("AGIP_BLOODFIRE_ARM")
	_capture = OS.get_environment("AGIP_BLOODFIRE_CAPTURE")
	super._ready()
	if not is_processing() or _role not in ["host", "guest"]:
		return
	if _caster not in [HOST, GUEST] or _arm not in ["pair", "flame"]:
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
		title.text = "%s · %s caster" % ["Bloodfire" if _arm == "pair" else "Flame alone", _caster]
		add_child(title)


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
		var runes: Array[StringName] = [&"R04" if casting else &"", &"R01" if casting and _arm == "pair" else &""]
		var build := StarterEncounter.Build.new()
		build.preparation = RunPreparation.select(catalog, &"H01", &"W01", runes, slots, {&"R04": true})
		build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(BLOODFIRE_SEED), seat)
		build.start = RealmSweep.Point.new(62, 128 if casting else 220)
		build.maximum_hp = Quantity.from_count(100)
		builds[seat] = build
	_encounter = StarterEncounter.assemble(setup, HOST, floor, builds)
	if _encounter == null:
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
		return false
	creature.hp = Quantity.from_count(100)
	return _encounter.place_enemy(WITNESS, creature, RealmSweep.Point.new(146, 128))


func _publish_scope() -> bool:
	var baseline := MovementBaseline.new()
	baseline.realm = OUTSIDE
	baseline.state = _encounter.movement_state(GUEST, _baseline, 1)
	return (_bridge.bind(1, _connection, EPOCH, RUN, EPOCH, OUTSIDE, GUEST, _baseline)
		and _send(Kinds.BASELINE, baseline.pack()) and _publish_sample(0))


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
	if tick > LAST_TICK:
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
	if tick in CHECK_TICKS and not _publish_sample(tick):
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
	if (view == null or _samples.size() >= CHECK_TICKS.size()
			or view.tick != CHECK_TICKS[_samples.size()] or not _sample(view, view.tick)):
		return false
	if _display != null:
		_display.display(view)
		if view.tick in [91, 152]:
			RenderingServer.frame_post_draw.connect(_save.bind(view.tick), CONNECT_ONE_SHOT)
	if view.tick == 0:
		return _send_motion(peer, 1, PlayerCommand.new(PlayerCommand.MOVE_AXES))
	if view.tick != LAST_TICK:
		return true
	_frames[RELIABLE] = true
	return (_acknowledged == ([1, 61, RETREAT_TICK] if _caster == GUEST else [1])
		and (_display == null or _captures == [91, 152])
		and _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) == OK)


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
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == FIELD:
			fields.append([cue.position.x, cue.position.y, cue.reach, cue.impact, cue.ends])
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id != WITNESS:
			continue
		var hp: int = fighter.hp.native_at_scale(0)
		_samples.append([tick, hp, fields])
		var pulses := int(tick >= 91) + int(tick >= 121) + int(tick >= 151)
		var expected_fields := [FIELD_CUE] if _arm == "pair" and tick >= 61 and tick < 151 else []
		return hp == (100 - 5 * pulses if _arm == "pair" else 100) and fields == expected_fields
	return false


func _host_verdict() -> bool:
	var mover := _encounter.movement_state(_caster, _baseline, LAST_TICK + 1)
	return (_encounter.next_tick() == LAST_TICK + 1 and _strikes == [1, 61] and _kills == [61]
		and _pulses == ([91, 121, 151] if _arm == "pair" else []) and _samples.size() == CHECK_TICKS.size()
		and mover.acknowledged == (2 if _caster == GUEST else 1) and mover.position.x == 46.0)


static func _retreat() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 46, 128)


func _save(tick: int) -> void:
	if get_viewport().get_texture().get_image().save_png(_capture.path_join("bloodfire-%d.png" % tick)) == OK:
		_captures.append(tick)


func _finish(passed: bool) -> void:
	set_physics_process(false)
	print("C07_BLOODFIRE_PEER ", JSON.stringify({"role": _role, "arm": _arm, "caster": _caster,
		"passed": passed, "samples": _samples, "strikes": _strikes, "kills": _kills,
		"pulses": _pulses, "acknowledged": _acknowledged}))
	super._finish(passed)
