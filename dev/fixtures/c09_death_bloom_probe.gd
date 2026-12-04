extends Node2D
## One Sword defeat starts a chain along a spaced lane of stationary creatures.

const SEAT := &"player"
const RUN := &"c09-death-bloom"
const REALM := WorldTopology.OVERWORLD
const P09 := CombatDeathBloom.ID
const SPATIAL := StarterCombatRules.SPATIAL_REACH
const SEED := 3207
const ARMS := {"plain": 0, "one": 1, "two": 2, "covered": 1, "fixed": 2, "expanding": 3, "four": 4,
	"reach-one": 1, "reach-edge": 1}
const CONVERGENCE_ARMS := {"overlap": 5, "screen": 5, "rank-four": 4, "triple": 5, "convergent-kill": 5,
	"reach-overlap": 5, "reach-overlap-four": 5}
const SPATIAL_RANKS := {"reach-one": 1, "reach-edge": 5, "reach-overlap": 5, "reach-overlap-four": 4}
const SCREEN_TOP := Vector2(144, 106)
const SCREEN_BOTTOM := Vector2(144, 123)
const SPATIAL_SCREEN_TOP := Vector2(140, 112)
const SPATIAL_SCREEN_BOTTOM := Vector2(140, 134)
const SPACED_POSES := [Vector2(120, 96), Vector2(155, 96), Vector2(201, 96), Vector2(201, 146),
	Vector2(201, 200), Vector2(143, 200), Vector2(85, 200)]
const POSES := [Vector2(120, 96), Vector2(155, 96), Vector2(190, 96), Vector2(225, 96),
	Vector2(225, 131), Vector2(225, 166), Vector2(225, 201)]

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _arm: String
var _rank: int
var _spatial_rank: int
var _poses: Array
var _capture: String
var _captured: bool
var _eliminations: Array[Array] = []
var _centers: Array[Array] = []
var _convergence := false
var _overlap_cues: Array[Array] = []
var _remaining: Dictionary = {}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 2 or (not ARMS.has(args[0]) and not CONVERGENCE_ARMS.has(args[0]))
			or not DirAccess.dir_exists_absolute(args[1])):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_convergence = CONVERGENCE_ARMS.has(_arm)
	_rank = CONVERGENCE_ARMS[_arm] if _convergence else ARMS[_arm]
	_spatial_rank = SPATIAL_RANKS.get(_arm, 0)
	if _convergence:
		_poses = [Vector2(130, 110), Vector2(130, 146), Vector2(157, 128), Vector2(167, 128)]
		if _arm == "triple":
			_poses.append(Vector2(130, 128))
		elif _spatial_rank > 0:
			_poses[2] = Vector2(173, 128)
			_poses[3] = Vector2(182, 128)
	elif _spatial_rank > 0:
		_poses = [Vector2(120, 96), Vector2(158, 96), Vector2(166, 106), Vector2(174, 96), Vector2(156, 128)]
	else:
		_poses = SPACED_POSES if _arm in ["fixed", "expanding", "four"] else POSES
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(244, 72)
	_display.scale = Vector2(2.0, 2.0)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	if _arm in ["screen", "reach-one", "reach-edge"]:
		var screen := Line2D.new()
		screen.width = 2.0
		screen.default_color = Color("#8da99f")
		screen.points = PackedVector2Array([SCREEN_TOP, SCREEN_BOTTOM] if _convergence else
			[SPATIAL_SCREEN_TOP, SPATIAL_SCREEN_BOTTOM])
		_display.add_child(screen)
	var title := Label.new()
	title.position = Vector2(370, 38)
	title.add_theme_font_size_override("font_size", 24)
	title.text = "Death Bloom · " + _arm.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P09
	var unlocked: Dictionary[StringName, bool] = {}
	if _spatial_rank > 0:
		slots[1] = SPATIAL
		unlocked[SPATIAL] = true
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, unlocked)
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if (build.powers == null or not _select_rank(build.powers, P09, _rank, 20 if _spatial_rank == 0 else 64)
			or not _select_rank(build.powers, SPATIAL, _spatial_rank, 64)):
		return false
	build.start = RealmSweep.Point.new(70, 128) if _convergence else RealmSweep.Point.new(56, 96)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.run_id = RUN
	setup.role = RunSetup.Role.SOLO
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	_encounter = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
	if _encounter == null:
		return false
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/death_bloom"
	enemy.hp = Quantity.from_count(10)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 4.0
	enemy.sight = 10.0
	enemy.attack_range = 10.0
	enemy.attack_radius = 4.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 60
	for index: int in _poses.size():
		var point: Vector2 = _poses[index]
		if _convergence:
			var hp := 10
			if index in [2, 3]:
				hp = 40 if index == 2 and _arm == "convergent-kill" else 100
			enemy.hp = Quantity.from_count(hp)
		elif _spatial_rank > 0 and index > 0:
			enemy.hp = Quantity.from_count(100)
		if not _encounter.place_enemy(_creature(index), enemy, RealmSweep.Point.new(point.x, point.y)):
			return false
	if _arm in ["covered", "screen", "reach-one", "reach-edge"]:
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(SCREEN_TOP.x, SCREEN_TOP.y) if _convergence else RealmSweep.Point.new(137, 66)
		wall.last = RealmSweep.Point.new(SCREEN_BOTTOM.x, SCREEN_BOTTOM.y) if _convergence else RealmSweep.Point.new(137, 134)
		if _spatial_rank > 0:
			wall.first = RealmSweep.Point.new(SPATIAL_SCREEN_TOP.x, SPATIAL_SCREEN_TOP.y)
			wall.last = RealmSweep.Point.new(SPATIAL_SCREEN_BOTTOM.x, SPATIAL_SCREEN_BOTTOM.y)
		return floor.geometry().add_segment(&"bloom_cover", 0, wall, WorldExploration.SEALED_BLOCKER, true)
	return true


func _select_rank(rewards: RunRewardQueue, power: StringName, rank: int, attempts: int) -> bool:
	for tick: int in attempts:
		if rewards.rank(power) == rank:
			return true
		var offer := rewards.read_offer(rewards.earn(tick))
		if offer == null:
			return false
		if offer.options.has(power) and rewards.select(offer.ordinal, power) != RunRewardQueue.Selection.APPLIED:
			return false
	return rewards.rank(power) == rank


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("eliminated") and outcome.get("owner") == SEAT:
			_eliminations.append([outcome.at, outcome.family, outcome.target])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient_view")
		return
	_display.display(view)
	if tick == 1:
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == P09:
				_centers.append([cue.position.x, cue.position.y, cue.reach])
			elif cue.id == CombatDeathBloom.CONVERGENCE:
				_overlap_cues.append([cue.position.x, cue.position.y, cue.reach])
		var passed := _check_convergence(view) if _convergence else (
			_check_spatial_bloom() if _spatial_rank > 0 else _check_first_group(view))
		if not passed:
			_finish(false, "cascade")
			return
	if tick == 2 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 6:
		_finish(_capture.is_empty() or _captured, "complete")


func _check_convergence(view: StarterEncounter.View) -> bool:
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.enemy:
			_remaining[fighter.id] = fighter.hp.native_at_scale(0)
	var expected := {"lane_2": 60, "lane_3": 68}
	var kills: Array[Array] = [[1, &"W01", &"lane_0"], [1, &"W01", &"lane_1"]]
	var centers: Array[Array] = [[130.0, 110.0, 40.0], [130.0, 146.0, 40.0]]
	var cues: Array[Array] = [[157.0, 128.0, 5.0]]
	match _arm:
		"screen":
			cues.clear()
			expected = {"lane_2": 84, "lane_3": 84}
		"rank-four":
			cues.clear()
			expected = {"lane_2": 68, "lane_3": 68}
		"triple":
			kills.append([1, &"W01", &"lane_4"])
			centers.append([130.0, 128.0, 40.0])
			expected = {"lane_2": 44, "lane_3": 52}
		"convergent-kill":
			kills.append([1, P09, &"lane_2"])
			centers.append([157.0, 128.0, 46.0])
			expected = {"lane_3": 48}
		"reach-overlap", "reach-overlap-four":
			centers = [[130.0, 110.0, 52.0], [130.0, 146.0, 52.0]]
			cues = [[173.0, 128.0, 5.0]]
			expected = {"lane_2": 52, "lane_3": 60} if _spatial_rank == 5 else {"lane_2": 60, "lane_3": 68}
	var health := {}
	for id: StringName in _remaining:
		if _remaining[id] > 0:
			health[String(id)] = _remaining[id]
	return health == expected and _eliminations == kills and _centers == centers and _overlap_cues == cues


func _check_spatial_bloom() -> bool:
	for index: int in range(1, _poses.size()):
		var id := _creature(index)
		_remaining[id] = _encounter._kernel.actor_vitals(id).hp.native_at_scale(0)
	var edge := _spatial_rank == 5
	return (_eliminations == [[1, &"W01", &"lane_0"]] and _centers == [[120.0, 96.0, 52.0 if edge else 44.0]]
		and _remaining == {&"lane_1": 88, &"lane_2": 85 if edge else 88, &"lane_3": 85 if edge else 100, &"lane_4": 100})


func _check_first_group(view: StarterEncounter.View) -> bool:
	var total := 1 if _arm in ["plain", "covered"] else _poses.size()
	if _arm == "fixed":
		total = 2
	var cues := 0 if _rank == 0 else total
	if (view.cleared != (total == _poses.size()) or _eliminations.size() != total or _centers.size() != cues):
		return false
	for index: int in total:
		var family := &"W01" if index == 0 else P09
		if _eliminations[index] != [1, family, _creature(index)]:
			return false
	for index: int in cues:
		var point: Vector2 = _poses[index]
		var expected_radius := 40.0
		if _rank >= 3:
			expected_radius += mini(index, 4) * (4.0 if _rank == 3 else 6.0)
		if _centers[index] != [point.x, point.y, expected_radius]:
			return false
	return true


func _read_view(tick: int) -> StarterEncounter.View:
	var state := _encounter.movement_state(SEAT, 1, tick)
	if tick == 1 and not _replica.install_scope(REALM, state):
		return null
	var view := _encounter.view_for(SEAT)
	var body := RecipientView.pack_encounter(view, state, REALM, _encounter.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var packet := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, body))
	if _replica.receive_frame(NativeSessionFrame.read(packet, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		return null
	return _replica.encounter_view(SEAT, tick)


static func _creature(index: int) -> StringName:
	return StringName("lane_%d" % index)


func _save() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("death-bloom.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "stage": stage, "rank": _rank, "arm": _arm,
		"eliminations": _eliminations, "centers": _centers}
	if _convergence:
		receipt["overlap"] = _overlap_cues
		receipt["remaining"] = _remaining
	if _spatial_rank > 0:
		receipt["spatial_rank"] = _spatial_rank
		receipt["remaining"] = _remaining
	print("C09_DEATH_BLOOM ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
