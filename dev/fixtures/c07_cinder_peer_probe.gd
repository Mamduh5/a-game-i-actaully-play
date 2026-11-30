extends "res://dev/fixtures/wp25_native_passage_probe.gd"
## Controlled rune ownership. The guest receives the host's real recipient view.

const CINDER_SEED := 3207
const DONOR := &"donor"
const RECEIVER := &"receiver"
const CHECK_TICKS := [0, 1, 61, 120, 121, 242]
const LAST_TICK := 242
const OBSERVATION_MS := 12000
const DRAIN_MS := 5000
const ROSTER := preload("res://src/catalog/starter_roster.tres")

var _encounter: StarterEncounter
var _caster: StringName
var _arm: String
var _capture: String
var _display: StarterEncounterView
var _shown := false
var _acknowledged := false
var _samples: Array[Array] = []
var _strikes: Array[int] = []
var _donor_burns: Array[int] = []
var _receiver_burns: Array[int] = []


func _ready() -> void:
	_arm = OS.get_environment("AGIP_C07_ARM")
	_caster = StringName(OS.get_environment("AGIP_C07_CASTER"))
	_capture = OS.get_environment("AGIP_C07_CAPTURE")
	super._ready()
	if not is_processing():
		return
	if _arm not in ["clear", "tangent", "force"] or _caster not in [HOST, GUEST]:
		_finish(false)
		return
	if DisplayServer.get_name() != "headless" and _role == "guest":
		_display = StarterEncounterView.new()
		_display.position = Vector2(280, 72)
		_display.scale = Vector2(2.0, 2.0)
		add_child(_display)
		var floor := WorldExploration.create(WorldTopology.generate(CINDER_SEED), [GUEST])
		_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
		var label := Label.new()
		label.position = Vector2(350, 42)
		label.text = "Cinder Transfer · %s caster · %s" % [String(_caster).capitalize(), _arm.capitalize()]
		add_child(label)


func _start_run() -> bool:
	var catalog := ROSTER.compile()
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = RUN
	setup.authority_id = HOST
	setup.seed = CINDER_SEED
	setup.epoch = EPOCH
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: OUTSIDE, GUEST: OUTSIDE}
	var floor := WorldExploration.create(WorldTopology.generate(CINDER_SEED), [HOST, GUEST])
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	for seat: StringName in [HOST, GUEST]:
		var cast := seat == _caster
		var runes: Array[StringName] = [&"R03" if cast else &"", &"R04" if cast and _arm != "force" else &""]
		var build := StarterEncounter.Build.new()
		build.preparation = RunPreparation.select(catalog, &"H01", &"W01", runes, slots, {&"R04": true})
		build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(CINDER_SEED), seat)
		build.start = RealmSweep.Point.new(70, 128 if cast else 220)
		build.maximum_hp = Quantity.from_count(100)
		builds[seat] = build
	_encounter = StarterEncounter.assemble(setup, HOST, floor, builds)
	if _encounter == null:
		return false
	_bridge = HostMovementBridge.new(_encounter)
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"foes"
	enemy.family = &"fixture/foe"
	enemy.hp = Quantity.from_count(100)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.sight = 240.0
	enemy.attack_range = 10.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 6
	enemy.recovery_ticks = 30
	return (_encounter.place_enemy(DONOR, enemy, RealmSweep.Point.new(100, 128))
		and _encounter.place_enemy(RECEIVER, enemy, RealmSweep.Point.new(155, _receiver_y())))


func _publish_scope() -> bool:
	_deadline = Time.get_ticks_msec() + OBSERVATION_MS
	var baseline := MovementBaseline.new()
	baseline.realm = OUTSIDE
	baseline.state = _encounter.movement_state(GUEST, _baseline, 1)
	return (_bridge.bind(1, _connection, EPOCH, RUN, EPOCH, OUTSIDE, GUEST, _baseline)
		and _send(Kinds.BASELINE, baseline.pack()) and _publish_sample(0))


func _guest_ready(_peer: ENetPacketPeer) -> bool:
	_deadline = Time.get_ticks_msec() + OBSERVATION_MS
	return true


func _run_host() -> void:
	var already_draining := _closing
	super._run_host()
	if _closing and not already_draining:
		_deadline = Time.get_ticks_msec() + DRAIN_MS


func _queue_command(command: NativeSessionHost.Command) -> bool:
	if _received_motion or _bridge.submit(_encounter, command) != Queued:
		return false
	_received_motion = true
	return true


func _advance_host() -> bool:
	return true


func _physics_process(_delta: float) -> void:
	if _role != "host" or not _received_motion or _encounter.next_tick() > LAST_TICK:
		return
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect_combat():
		_finish(false)
		return
	if tick == 1:
		var movement := _encounter.movement_state(GUEST, _baseline, tick + 1)
		if movement.acknowledged != 1 or not _send(Kinds.STATE, movement.pack()):
			_finish(false)
			return
	if tick in CHECK_TICKS and not _publish_sample(tick):
		_finish(false)


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result().outcomes:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster:
			return false
		if hit.family == &"W01" and hit.target == DONOR:
			_strikes.append(hit.at)
		elif hit.family == CombatBurn.FAMILY and hit.target == DONOR:
			_donor_burns.append(hit.at)
		elif hit.family == CombatBurn.FAMILY and hit.target == RECEIVER:
			_receiver_burns.append(hit.at)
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
		if view.tick == 121:
			RenderingServer.frame_post_draw.connect(_save_frame, CONNECT_ONE_SHOT)
	if view.tick == 0:
		var packet := _movement.issue(PlayerCommand.new(PlayerCommand.MOVE_AXES))
		return not packet.is_empty() and _link.send(peer, SEQUENCED, EPOCH, 1, packet) == OK
	if view.tick != LAST_TICK:
		return true
	_frames[RELIABLE] = true
	_deadline = Time.get_ticks_msec() + DRAIN_MS
	return (_acknowledged and (_display == null or _shown)
		and _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) == OK)


func _finish_guest_move(_peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	_acknowledged = scope.state.tick == 1 and scope.state.acknowledged == 1
	_frames[SEQUENCED] = _acknowledged
	return _acknowledged


func _sample(view: StarterEncounter.View, tick: int) -> bool:
	var burn := false
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == CombatBurn.FAMILY and cue.position.x == 155.0 and cue.position.y == _receiver_y():
			burn = true
	for actor: StarterEncounter.Fighter in view.others:
		if actor.id != RECEIVER:
			continue
		var hp: int = actor.hp.native_at_scale(2)
		_samples.append([tick, hp, burn])
		var expected := 9650 if _arm == "clear" and tick >= 121 else 10000
		return hp == expected and (tick != 121 or burn == (_arm == "clear"))
	return false


func _receiver_y() -> float:
	return 144.0 if _arm == "tangent" else 128.0


func _save_frame() -> void:
	_shown = get_viewport().get_texture().get_image().save_png(_capture.path_join("cinder-121.png")) == OK


func _host_verdict() -> bool:
	var expected_donor := [] if _arm == "force" else [61, 121, 181, 241]
	var expected_receiver := [121] if _arm == "clear" else []
	return (_encounter.next_tick() == LAST_TICK + 1 and _strikes == [1, 61, 121]
		and _donor_burns == expected_donor and _receiver_burns == expected_receiver)


func _finish(passed: bool) -> void:
	set_physics_process(false)
	print("C07_CINDER_PEER ", JSON.stringify({"role": _role, "arm": _arm, "caster": _caster,
		"passed": passed, "samples": _samples, "strikes": _strikes,
		"donor_burns": _donor_burns, "receiver_burns": _receiver_burns}))
	super._finish(passed)
