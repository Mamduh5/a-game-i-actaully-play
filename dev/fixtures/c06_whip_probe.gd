extends Node2D
## Observe the paid sweep and its distinct inward motion in a native encounter.

const SEAT := &"player"
const RUN := &"c06-whip"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const FRONT := &"front"
const HEAVY := &"heavy"

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _mode: String
var _capture: String
var _saved := true
var _launches: Array[int] = []
var _hits: Array[Array] = []
var _samples: Dictionary


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["plain", "force", "screen"] or not DirAccess.dir_exists_absolute(args[1]):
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
	title.text = {"plain": "Chain Whip / Inward retraction", "force": "Chain Whip / Equipped Force",
		"screen": "Chain Whip / Stone screen"}[_mode]
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	if _mode == "screen":
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(157, 96)
		wall.last = RealmSweep.Point.new(157, 182)
		if not floor.geometry().add_segment(&"screen", 0, wall, WorldExploration.BLOCKER, false):
			return false
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	var rune := &"R03" if _mode == "force" else &""
	build.preparation = RunPreparation.select(catalog, &"H01", &"W08", [rune, &""], slots, {&"W08": true})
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
	var light := WorldEnemy.Rules.new()
	light.faction = &"fixture"
	light.family = &"fixture/target"
	light.hp = Quantity.from_count(100)
	light.damage = Quantity.from_count(1)
	light.radius = 8.0
	light.sight = 10.0
	light.attack_range = 10.0
	light.attack_radius = 8.0
	light.windup_ticks = 1
	light.recovery_ticks = 1
	var heavy := light.copy()
	heavy.effective_mass = 2.0
	return (_encounter != null and _encounter.place_enemy(FRONT, light, RealmSweep.Point.new(120, 128))
		and _encounter.place_enemy(HEAVY, heavy, RealmSweep.Point.new(182, 128)))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 2:
		var move := PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 180)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, move.action, move)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "move")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("weapon") == &"W08":
			_launches.append(tick)
		if outcome.get("family") in [&"W08", StarterWeapon.WHIP_RETRACTION]:
			_hits.append([outcome.family, outcome.target, outcome.damage, outcome.pushed])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "scoped view")
		return
	_display.display(view)
	if tick == 1:
		if not _observe(view):
			_finish(false, "sweep and retraction")
			return
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 12:
		_finish(_saved and _launches == [1] and view.player.at.y > 138 and view.cues.is_empty()
			and _encounter.movement_acknowledgement(SEAT) == 1, "release")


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


func _observe(view: StarterEncounter.View) -> bool:
	var screened := _mode == "screen"
	var forced := _mode == "force"
	var expected: Array[Array] = [[&"W08", FRONT, true, forced]]
	if not screened:
		expected.append([&"W08", HEAVY, true, forced])
	expected.append([StarterWeapon.WHIP_RETRACTION, FRONT, false, true])
	if not screened:
		expected.append([StarterWeapon.WHIP_RETRACTION, HEAVY, false, true])
	var sweep_count := 0
	var pulls: Array[float] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == &"W08" and cue.reach == 150.0 and is_equal_approx(cue.half_angle, deg_to_rad(50.0)):
			sweep_count += 1
		if cue.id == StarterWeapon.WHIP_RETRACTION and cue.heading.x == -1.0:
			pulls.append(cue.reach)
	pulls.sort()
	var front := _encounter._geometry.circle_center(FRONT, 0)
	var heavy := _encounter._geometry.circle_center(HEAVY, 0)
	var front_hp: int = _encounter._kernel.actor_vitals(FRONT).hp.native_at_scale(0)
	var heavy_hp: int = _encounter._kernel.actor_vitals(HEAVY).hp.native_at_scale(0)
	_samples = {"front": [front.x, front_hp], "heavy": [heavy.x, heavy_hp],
		"visible": view.others.size(), "pulls": pulls, "sweeps": sweep_count}
	return (_hits == expected and front.x == (122.0 if forced else 102.0) and front_hp == 82
		and heavy.x == (182.0 if screened else (193.0 if forced else 173.0))
		and heavy_hp == (100 if screened else 82) and view.others.size() == (1 if screened else 2)
		and sweep_count == 1 and pulls == ([18.0] if screened else [9.0, 18.0]))


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("whip.png")) == OK and _saved


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C06_WHIP ", JSON.stringify({"passed": passed, "stage": stage, "mode": _mode, "strikes": _launches,
		"hits": _hits, "samples": _samples}))
	get_tree().quit(0 if passed else 1)
