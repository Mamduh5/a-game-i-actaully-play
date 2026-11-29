extends Node2D
## Compare the bounded Burn tick against Force alone and a tangential pass.

const SEAT := &"player"
const DONOR := &"donor"
const RECEIVER := &"receiver"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207

var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _replica := GuestReplica.new()
var _mode: String
var _capture: String
var _saved := false
var _shown := false
var _strikes: Array[int] = []
var _donor_burns: Array[int] = []
var _receiver_burns: Array[int] = []
var _receiver_hp := 10_000


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["clear", "tangent", "force"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(270, 40)
	_display.scale = Vector2(2.5, 2.5)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(420, 48)
	title.add_theme_font_size_override("font_size", 24)
	title.text = "Cinder Transfer  /  " + _mode.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var flame := &"" if _mode == "force" else &"R04"
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"R03", flame], slots, {&"R04": true})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	build.start = RealmSweep.Point.new(70, 128)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = &"c07-cinder"
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	_encounter = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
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
	return (_encounter != null and _encounter.place_enemy(DONOR, enemy, RealmSweep.Point.new(100, 128))
		and _encounter.place_enemy(RECEIVER, enemy, RealmSweep.Point.new(155, _receiver_y())))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if not outcome.get("damage", false):
			continue
		if outcome.family == &"W01":
			if outcome.target != DONOR:
				_finish(false, "direct receiver hit")
				return
			_strikes.append(outcome.at)
		elif outcome.family == CombatBurn.FAMILY:
			if outcome.target == DONOR:
				_donor_burns.append(outcome.at)
			elif outcome.target == RECEIVER:
				_receiver_burns.append(outcome.at)
	var view := _read_view(tick)
	if view == null or view.others.size() != 2 or view.others[1].id != RECEIVER:
		_finish(false, "recipient view")
		return
	var receiver := view.others[1]
	var expected_hp := 9650 if _mode == "clear" and tick >= 121 else 10_000
	if receiver.at.x != 155.0 or receiver.at.y != _receiver_y() or receiver.hp.native_at_scale(2) != expected_hp:
		_finish(false, "receiver sample")
		return
	_receiver_hp = expected_hp
	_display.display(view)
	if tick == 121:
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == CombatBurn.FAMILY and cue.position.x == 155.0 and cue.position.y == _receiver_y():
				_shown = true
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 242:
		var expected_donor := [] if _mode == "force" else [61, 121, 181, 241]
		var expected_receiver := [121] if _mode == "clear" else []
		_finish(_strikes == [1, 61, 121] and _donor_burns == expected_donor
			and _receiver_burns == expected_receiver and _shown == (_mode == "clear")
			and (_capture.is_empty() or _saved), "complete")


func _receiver_y() -> float:
	return 144.0 if _mode == "tangent" else 128.0


func _read_view(tick: int) -> StarterEncounter.View:
	var state := _encounter.movement_state(SEAT, 1, tick)
	if tick == 1 and not _replica.install_scope(REALM, state):
		return null
	var view := RecipientView.pack_encounter(_encounter.view_for(SEAT), state, REALM, _encounter.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var packet := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, view))
	if _replica.receive_frame(NativeSessionFrame.read(packet, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		return null
	return _replica.encounter_view(SEAT, tick)


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("cinder-121.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C07_CINDER_TRANSFER ", JSON.stringify({"passed": passed, "stage": stage, "mode": _mode,
		"strikes": _strikes, "donor_burns": _donor_burns, "receiver_burns": _receiver_burns,
		"receiver_hp_hundredths": _receiver_hp, "receiver_cue_shown": _shown}))
	get_tree().quit(0 if passed else 1)
