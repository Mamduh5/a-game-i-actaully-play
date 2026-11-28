extends Node2D
## Follow one moving enemy through a real Sword hit and Chill expiry.

const SEAT := &"player"
const TARGET := &"pursuer"
const RUN := &"c07-frost"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const SAMPLES := [1, 2, 45, 121, 122]
const STRIDE := 0.25

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _mode: String
var _capture: String
var _captured := true
var _prior: RealmSweep.Point
var _strikes: Array[int] = []
var _samples: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["frost", "resisted", "plain"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(320, 112)
	_display.scale = Vector2(2, 2)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(320, 38)
	title.add_theme_font_size_override("font_size", 30)
	title.text = {"frost": "Frost / Unresisted pursuit", "resisted": "Frost / Half resisted",
		"plain": "Pursuit with empty rune slots"}[_mode]
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	var rune: StringName = &"" if _mode == "plain" else &"R05"
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [rune, &""], slots, {&"R05": true})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	build.start = RealmSweep.Point.new(62, 128)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = RUN
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	_encounter = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
	var target := WorldEnemy.Rules.new()
	target.faction = &"pursuers"
	target.family = &"fixture/pursuer"
	target.foes = [WorldEnemy.PARTY]
	target.hp = Quantity.from_count(100)
	target.damage = Quantity.from_count(1)
	target.radius = 8.0
	target.sight = 240.0
	target.stride = STRIDE
	target.slow_resistance_basis_points = 5000 if _mode == "resisted" else 0
	target.attack_range = 10.0
	target.attack_radius = 8.0
	target.windup_ticks = 6
	target.recovery_ticks = 30
	_prior = RealmSweep.Point.new(130, 128)
	return _encounter != null and _encounter.place_enemy(TARGET, target, _prior)


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 2:
		var move := PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 236)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, move.action, move)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "move")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("target") == TARGET and outcome.get("family") == &"W01" and outcome.get("damage"):
			_strikes.append(outcome.at)
	var view := _read_view(tick)
	if view == null or view.others.size() != 1 or view.others[0].id != TARGET:
		_finish(false, "visible pursuit")
		return
	_display.display(view)
	var target := view.others[0]
	if tick in SAMPLES and not _observe(tick, target):
		_finish(false, "pursuit sample")
		return
	_prior = target.at
	if tick == 125:
		_finish(_captured and _strikes == [1] and view.player.at.y >= 230
			and _encounter.movement_acknowledgement(SEAT) == 1, "complete")


func _read_view(tick: int) -> StarterEncounter.View:
	var state := _encounter.movement_state(SEAT, 1, tick)
	if tick == 1 and not _replica.install_scope(REALM, state):
		return null
	var body := RecipientView.pack_encounter(_encounter.view_for(SEAT), state, REALM, _encounter.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var packet := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, body))
	if _replica.receive_frame(NativeSessionFrame.read(packet, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		return null
	return _replica.encounter_view(SEAT, tick)


func _observe(tick: int, target: StarterEncounter.Fighter) -> bool:
	var step := sqrt((target.at.x - _prior.x) ** 2 + (target.at.y - _prior.y) ** 2)
	var chilled := _mode != "plain" and tick <= 121
	var expected := STRIDE
	if chilled and tick > 1:
		expected *= 0.7 if _mode == "frost" else 0.85
	_samples.append([tick, snappedf(step, 0.000001), target.chilled, target.hp.native_at_scale(0)])
	if not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	return target.chilled == chilled and absf(step - expected) < 0.00001 and target.hp.native_at_scale(0) == 80


func _save(tick: int) -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("frost-%d.png" % tick)) == OK and _captured


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C07_FROST ", JSON.stringify({"passed": passed, "stage": stage, "mode": _mode, "strikes": _strikes,
		"samples": _samples}))
	get_tree().quit(0 if passed else 1)
