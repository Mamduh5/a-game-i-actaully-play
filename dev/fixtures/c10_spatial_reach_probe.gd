extends Node2D
## Compare normal Sword targeting and retained Staff geometry after a rank change.

const SEAT := &"player"
const RUN := &"c10-spatial-reach"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const P15 := StarterCombatRules.SPATIAL_REACH
const RANKS := {"sword-base": 0, "sword-one": 1, "sword-two": 2, "sword-cover": 2, "staff-snapshot": 0}

var _encounter: StarterEncounter
var _powers: RunRewardQueue
var _display := StarterEncounterView.new()
var _mode: String
var _arm_rank: int
var _staff: bool
var _capture: String
var _saved := false
var _geometry_sample: Array = []
var _hits: Array[StringName] = []
var _impact_tick: int
var _selected: StringName


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not RANKS.has(args[0]) or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_arm_rank = RANKS[_mode]
	_staff = _mode == "staff-snapshot"
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _prepare(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(184, 22)
	_display.scale = Vector2(2, 2)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _prepare(floor: WorldExploration) -> bool:
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P15
	var build := StarterEncounter.Build.new()
	var weapon := &"W03" if _staff else &"W01"
	build.preparation = RunPreparation.select(catalog, &"H01", weapon, [&"", &""], slots, {P15: true})
	_powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if _powers == null or not _learn(_arm_rank, 0):
		return false
	build.powers = _powers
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
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/spatial-reach"
	enemy.hp = Quantity.from_count(100)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 2.0
	enemy.sight = 3.0
	enemy.attack_range = 3.0
	enemy.attack_radius = 2.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	if (_encounter == null or not _encounter.place_enemy(&"center", enemy, RealmSweep.Point.new(130, 128))
			or not _encounter.place_enemy(&"inner", enemy, RealmSweep.Point.new(130, 201) if _staff else RealmSweep.Point.new(143, 128))
			or not _encounter.place_enemy(&"outer", enemy, RealmSweep.Point.new(130, 51) if _staff else RealmSweep.Point.new(150, 128))):
		return false
	if _mode != "sword-cover":
		return true
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(146, 114)
	wall.last = RealmSweep.Point.new(146, 142)
	return floor.geometry().add_segment(&"screen", 0, wall, WorldExploration.SEALED_BLOCKER, true)


func _learn(rank: int, start: int) -> bool:
	for at: int in range(start, start + 20):
		if _powers.rank(P15) == rank:
			return true
		var offer := _powers.read_offer(_powers.earn(at))
		if offer.options.has(P15) and _powers.select(offer.ordinal, P15) != RunRewardQueue.Selection.APPLIED:
			return false
	return _powers.rank(P15) == rank


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 1 and _mode == "sword-two":
		var command := PlayerCommand.new(PlayerCommand.TARGET, 150, 128)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, 1, 1, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "target")
			return
	if tick == 2 and _staff and not _learn(2, tick):
		_finish(false, "choice")
		return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "closed-tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("damage", false):
			_hits.append(outcome.target)
			_impact_tick = outcome.at
	var view := _encounter.view_for(SEAT)
	_display.display(view)
	if tick == (12 if _staff else 2):
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == (&"W03" if _staff else &"W01"):
				_geometry_sample = [cue.reach, cue.half_angle, cue.impact]
		_selected = view.selected
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 26:
		_finish(_verdict() and (_capture.is_empty() or _saved), "complete")


func _verdict() -> bool:
	_hits.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	if _staff:
		return (_hits == [&"center"] and _geometry_sample == [65.0, 0.0, 25]
			and _impact_tick == 25 and _powers.rank(P15) == 2)
	var expected: Array = [[&"center"], [&"center", &"inner"], [&"center", &"inner", &"outer"]][_arm_rank]
	if _mode == "sword-cover":
		expected = [&"center", &"inner"]
	var radius: float = [75.0, 82.5, 90.0][_arm_rank]
	return (_hits == expected and _geometry_sample == [radius, deg_to_rad(55.0), 1] and _impact_tick == 1
		and (_mode != "sword-two" or _selected == &"outer"))


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("spatial-reach.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C10_SPATIAL_REACH ", JSON.stringify({"passed": passed, "arm": _mode, "stage": stage,
		"hits": _hits, "geometry": _geometry_sample, "selected": _selected, "impact": _impact_tick}))
	get_tree().quit(0 if passed else 1)
