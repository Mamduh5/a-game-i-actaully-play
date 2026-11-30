extends Node2D
## Controlled enemy motion samples drive the normal launch and contact paths.

const SEAT := &"player"
const NEAR := &"near"
const FAR := &"far"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const LAUNCH := 9
const ARMS := ["split", "single", "screened", "dodge", "rank-four"]

var _arm: String
var _capture: String
var _display := StarterEncounterView.new()
var _encounter: StarterEncounter
var _geometry: RealmGeometry
var _rewards: RunRewardQueue
var _familiar: SketchFamiliar
var _headings: Array[Array] = []
var _hits: Array[Array] = []
var _visible_at_launch: Array[StringName] = []
var _captured := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ARMS or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	if DisplayServer.get_name() != "headless":
		_capture = args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(240, 30)
	_display.scale = Vector2(2, 2)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], _geometry, [], Vector2(-200, -200), Vector2(-200, -200))


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = Sharpsight.ID
	slots[1] = SketchFamiliar.FAMILY
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(roster.compile(), &"H01", &"W01", [&"", &""], slots, {})
	_rewards = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if not _learn(Sharpsight.ID, 4 if _arm == "rank-four" else 5, 0):
		return false
	build.powers = _rewards
	build.start = RealmSweep.Point.new(62, 128)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = &"c08-convergent-aim"
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = build.preparation.catalog_revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	_geometry = floor.geometry()
	_encounter = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
	if _encounter == null:
		return false
	_familiar = _encounter._seats[SEAT].familiar
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/quill-target"
	enemy.hp = Quantity.from_count(100)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.sight = 8.0
	enemy.attack_range = 8.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	return (_encounter.place_enemy(NEAR, enemy, RealmSweep.Point.new(145, 124))
		and (_arm == "single" or _encounter.place_enemy(FAR, enemy, RealmSweep.Point.new(165, 137))))


func _learn(id: StringName, rank: int, tick: int) -> bool:
	for draw: int in range(40):
		if _rewards.rank(id) == rank:
			return true
		var offer := _rewards.read_offer(_rewards.earn(tick))
		if offer.options.has(id) and _rewards.select(offer.ordinal, id) != RunRewardQueue.Selection.APPLIED:
			return false
	return _rewards.rank(id) == rank


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _stage_motion(tick) or not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	var view := _encounter.view_for(SEAT)
	_display.display(view)
	if tick == LAUNCH:
		if _familiar._volleys.size() != 1:
			_finish(false, "paid volley count")
			return
		for fighter: StarterEncounter.Fighter in view.others:
			_visible_at_launch.append(fighter.id)
		_visible_at_launch.sort_custom(func(first: StringName, second: StringName) -> bool: return String(first) < String(second))
		for dart: SketchFamiliar.Dart in _familiar._volleys[0].darts:
			_headings.append(_heading(dart))
	elif tick > LAUNCH:
		for volley: SketchFamiliar.Volley in _familiar._volleys:
			for dart: SketchFamiliar.Dart in volley.darts:
				if dart.phase >= _headings.size() or _heading(dart) != _headings[dart.phase]:
					_finish(false, "committed heading")
					return
	for row: Dictionary in _encounter.closed_result().outcomes:
		if row.get("family") == SketchFamiliar.FAMILY and row.get("damage", false):
			_hits.append([tick, row.target])
	if tick == 12 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 31:
		_finish(_verdict() and (_capture.is_empty() or _captured), "complete")


func _stage_motion(tick: int) -> bool:
	var far_y := 137.0 + tick - 1
	if _arm == "dodge" and tick > LAUNCH:
		far_y = 145.0 - 3.0 * (tick - LAUNCH)
	if (not _geometry.commit_circle_pose(NEAR, 0, RealmSweep.Point.new(145, 125 - tick))
			or (_arm != "single" and not _geometry.commit_circle_pose(FAR, 0, RealmSweep.Point.new(165, far_y)))):
		return false
	if tick != LAUNCH:
		return true
	if _arm == "screened":
		var edge := RealmOutline.Edge.new()
		edge.first = RealmSweep.Point.new(120, 141)
		edge.last = RealmSweep.Point.new(120, 146)
		if not _geometry.add_segment(&"lead-screen", 0, edge, WorldExploration.SEALED_BLOCKER, true):
			return false
	return _learn(SketchFamiliar.FAMILY, 3, tick)


func _verdict() -> bool:
	var targets: Array[StringName] = []
	for hit: Array in _hits:
		targets.append(hit[1])
	targets.sort_custom(func(first: StringName, second: StringName) -> bool: return String(first) < String(second))
	if _headings.size() != 2 or _visible_at_launch != ([NEAR] if _arm == "single" else [FAR, NEAR]):
		return false
	match _arm:
		"split": return targets == [FAR, NEAR] and _headings[0][1] < 0 and _headings[1][1] > 0
		"dodge": return targets == [NEAR] and _headings[0][1] < 0 and _headings[1][1] > 0
		"rank-four": return targets == [NEAR, NEAR] and _headings[0] != _headings[1]
	return targets == [NEAR, NEAR] and _headings[0] == _headings[1]


static func _heading(dart: SketchFamiliar.Dart) -> Array:
	return [snappedf(dart.direction.x, 0.000001), snappedf(dart.direction.y, 0.000001)]


func _save() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("quills-12.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C08_CONVERGENT_AIM ", JSON.stringify({"passed": passed, "stage": stage, "arm": _arm,
		"headings": _headings, "hits": _hits, "visible": _visible_at_launch}))
	get_tree().quit(0 if passed else 1)
