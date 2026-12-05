extends Node2D
## Compare normal Sword targeting and retained Staff geometry after a rank change.

const SEAT := &"player"
const RUN := &"c10-spatial-reach"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const P15 := StarterCombatRules.SPATIAL_REACH
const RANKS := {"sword-base": 0, "sword-one": 1, "sword-two": 2, "sword-cover": 2, "staff-snapshot": 0}
const HIGH_RANKS := {"sword-adaptive": 3, "sword-four": 4, "sword-edge": 5, "staff-adaptive": 3, "staff-edge": 5}
const WEAPON_ARMS := {"spear-adaptive": [&"W04", 3], "spear-edge": [&"W04", 5],
	"daggers-edge": [&"W06", 5], "whip-edge": [&"W08", 5],
	"hammer-adaptive": [&"W05", 3], "hammer-edge": [&"W05", 5],
	"focus-adaptive": [&"W09", 3], "focus-edge": [&"W09", 5], "focus-snapshot": [&"W09", 2],
	"arc-base": [&"W01", 0], "arc-one": [&"W01", 1], "arc-two": [&"W01", 2], "arc-edge": [&"W01", 5],
	"bow-base": [&"W02", 0], "bow-range": [&"W02", 1], "bow-edge": [&"W02", 5],
	"bow-snapshot": [&"W02", 0], "bow-short": [&"W02", 5]}

var _encounter: StarterEncounter
var _powers: RunRewardQueue
var _display := StarterEncounterView.new()
var _mode: String
var _arm_rank: int
var _staff: bool
var _weapon: StringName
var _weapon_arm: bool
var _hammer: bool
var _focus: bool
var _arc: bool
var _bow: bool
var _capture: String
var _saved := false
var _geometry_sample: Array = []
var _hits: Array[StringName] = []
var _impact_tick: int
var _selected: StringName
var _center_hp: int
var _edge_hp: int
var _aim: Array[float] = []
var _right_hp: int
var _cue_radius: float
var _edge_x: float
var _wave_hp: int
var _wave_x: float
var _front_radius: float
var _front_saved := false
var _focus_tip_hp: int
var _focus_samples: Array[Array] = []
var _focus_paid: Array[int] = []
var _arcs: Array[Array] = []
var _bow_paid: Array[int] = []
var _bow_late_visible := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 2 or (not RANKS.has(args[0]) and not HIGH_RANKS.has(args[0]) and not WEAPON_ARMS.has(args[0]))
			or not DirAccess.dir_exists_absolute(args[1])):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_arm_rank = RANKS.get(_mode, HIGH_RANKS.get(_mode, 0))
	_staff = _mode.begins_with("staff-")
	_weapon_arm = WEAPON_ARMS.has(_mode)
	_hammer = _mode.begins_with("hammer-")
	_focus = _mode.begins_with("focus-")
	_arc = _mode.begins_with("arc-")
	_bow = _mode.begins_with("bow-")
	_weapon = &"W03" if _staff else &"W01"
	if _weapon_arm:
		_weapon = WEAPON_ARMS[_mode][0]
		_arm_rank = WEAPON_ARMS[_mode][1]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _prepare(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(184, 22)
	_display.scale = Vector2(2, 2)
	add_child(_display)
	var cells: Array[Vector2i] = [Vector2i.ZERO]
	if _focus:
		_display.position = Vector2(30, 22)
		_display.scale = Vector2(1.8, 1.8)
		cells.append(Vector2i.RIGHT)
	if _bow:
		_display.position = Vector2(34, 32)
		_display.scale = Vector2(1.35, 1.35)
		cells.append(Vector2i.RIGHT)
		cells.append(Vector2i(2, 0))
	_display.prepare(cells, floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _prepare(floor: WorldExploration) -> bool:
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P15
	var build := StarterEncounter.Build.new()
	var runes: Array[StringName] = [&"R02" if _arc else &"", &""]
	build.preparation = RunPreparation.select(catalog, &"H01", _weapon, runes, slots, {P15: true, _weapon: true})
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
	if _encounter == null:
		return false
	if _mode == "arc-edge":
		var cover := RealmOutline.Edge.new()
		cover.first = RealmSweep.Point.new(154, 136)
		cover.last = RealmSweep.Point.new(154, 159)
		if not floor.geometry().add_segment(&"arc-cover", 0, cover, WorldExploration.SEALED_BLOCKER, true):
			return false
	if _weapon_arm:
		return _place_weapon_targets(enemy)
	if HIGH_RANKS.has(_mode):
		var center := RealmSweep.Point.new(114, 128) if _mode == "sword-adaptive" else RealmSweep.Point.new(130, 128)
		var edge := RealmSweep.Point.new(154, 128)
		if _staff:
			edge = RealmSweep.Point.new(130, 218)
		elif _mode == "sword-adaptive":
			edge = RealmSweep.Point.new(94, 192)
		return _encounter.place_enemy(&"center", enemy, center) and _encounter.place_enemy(&"edge", enemy, edge)
	if (not _encounter.place_enemy(&"center", enemy, RealmSweep.Point.new(130, 128))
			or not _encounter.place_enemy(&"inner", enemy, RealmSweep.Point.new(130, 201) if _staff else RealmSweep.Point.new(143, 128))
			or not _encounter.place_enemy(&"outer", enemy, RealmSweep.Point.new(130, 51) if _staff else RealmSweep.Point.new(150, 128))):
		return false
	if _mode != "sword-cover":
		return true
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(146, 114)
	wall.last = RealmSweep.Point.new(146, 142)
	return floor.geometry().add_segment(&"screen", 0, wall, WorldExploration.SEALED_BLOCKER, true)


func _place_weapon_targets(enemy: WorldEnemy.Rules) -> bool:
	if _bow:
		return _encounter.place_enemy(&"center", enemy, RealmSweep.Point.new(400, 128))
	var center := RealmSweep.Point.new(107, 128)
	var edge := RealmSweep.Point.new(213, 128)
	match _mode:
		"spear-adaptive":
			center = RealmSweep.Point.new(97, 128)
			edge = RealmSweep.Point.new(162, 157)
		"daggers-edge":
			center = RealmSweep.Point.new(104, 128)
			edge = RealmSweep.Point.new(94, 113.5)
			if not _encounter.place_enemy(&"right", enemy, RealmSweep.Point.new(94, 142.5)):
				return false
		"whip-edge":
			center = RealmSweep.Point.new(132, 128)
			edge = RealmSweep.Point.new(247, 128)
		"hammer-adaptive", "hammer-edge":
			center = RealmSweep.Point.new(112, 128)
			edge = RealmSweep.Point.new(102, 156 if _mode == "hammer-adaptive" else 154)
			if _mode == "hammer-edge" and not _encounter.place_enemy(&"wave", enemy, RealmSweep.Point.new(232, 128)):
				return false
		"focus-adaptive":
			center = RealmSweep.Point.new(102, 128)
			edge = RealmSweep.Point.new(207, 167)
		"focus-edge", "focus-snapshot":
			center = RealmSweep.Point.new(102, 128)
			edge = RealmSweep.Point.new(162, 144)
			if not _encounter.place_enemy(&"tip", enemy, RealmSweep.Point.new(437, 128)):
				return false
		"arc-base", "arc-one", "arc-two", "arc-edge":
			center = RealmSweep.Point.new(122, 128)
			var x := 204 if _mode == "arc-edge" else (198 if _mode == "arc-two" else 192)
			edge = RealmSweep.Point.new(x, 128)
			if _mode == "arc-edge" and not _encounter.place_enemy(&"screened", enemy, RealmSweep.Point.new(182, 151)):
				return false
	return _encounter.place_enemy(&"center", enemy, center) and _encounter.place_enemy(&"edge", enemy, edge)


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
	if tick == 1 and (_mode in ["sword-two", "daggers-edge"] or _hammer or _focus):
		var x := 102 if _focus else (112 if _hammer else (104 if _weapon_arm else 150))
		var command := PlayerCommand.new(PlayerCommand.TARGET, x, 128)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, 1, 1, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "target")
			return
	if _mode in ["focus-edge", "focus-snapshot"] and tick in [2, 7]:
		var motion := PlayerCommand.new(PlayerCommand.MOVE_AXES, 0, 1 if tick == 2 else 0)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, tick, motion.action, motion)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "beam-move")
			return
	if tick == 2:
		if (_mode == "staff-snapshot" and not _learn(2, tick)) or (
				_mode in ["staff-adaptive", "focus-snapshot"] and not _learn(5, tick)):
			_finish(false, "choice")
			return
		if _mode == "bow-snapshot" and not _learn(5, tick):
			_finish(false, "Bow choice")
			return
		if _bow and _mode != "bow-short":
			var target := RealmSweep.Point.new(550, 128)
			var motion := _encounter._floor.geometry().displace_circle(&"center", 0, target, WorldExploration.BLOCKER)
			if motion == null or motion.finish.x != target.x or motion.finish.y != target.y:
				_finish(false, "Bow receiver")
				return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "closed-tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if _focus and outcome.get("weapon") == &"W09":
			_focus_paid.append(tick)
		if _bow and outcome.get("weapon") == &"W02":
			_bow_paid.append(tick)
		if outcome.get("damage", false):
			_hits.append(outcome.target)
			_impact_tick = outcome.at
	var view := _encounter.view_for(SEAT)
	if HIGH_RANKS.has(_mode) or _weapon_arm:
		var motion := _encounter.movement_state(SEAT, 1, tick + 1)
		var packet := RecipientView.pack_encounter(view, motion, REALM, _encounter.party_statuses(), null)
		var scope := RecipientView.read(packet)
		if scope == null or scope.encounter == null:
			_finish(false, "recipient")
			return
		view = scope.encounter
	_display.display(view)
	if _bow and tick == 35:
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == &"W02" and cue.position.x > 380.0 and cue.heading.x == 1.0:
				_bow_late_visible = true
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save_bow, CONNECT_ONE_SHOT)
	if _focus and tick in [1, 16, 31, 46]:
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == &"W09":
				if cue.ends != 61:
					_finish(false, "beam-lifetime")
					return
				_focus_samples.append([cue.impact, snappedf(cue.position.y, 0.001), snappedf(cue.heading.y, 0.000001),
					snappedf(cue.reach, 0.001), snappedf(cue.radius, 0.001)])
		if tick == 16 and not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save_focus, CONNECT_ONE_SHOT)
	if _mode == "hammer-edge" and tick == 34:
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == StarterWeapon.HAMMER_FRONT:
				_front_radius = cue.reach
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save_front, CONNECT_ONE_SHOT)
	if tick == (12 if _staff else 2):
		for cue: StarterCombat.Cue in view.cues:
			if _arc and cue.id == &"R02.lightning":
				_arcs.append([cue.position.x, cue.position.y, cue.reach])
			if cue.id == _weapon:
				_geometry_sample = [cue.reach, cue.half_angle, cue.impact]
				if HIGH_RANKS.has(_mode) or _weapon_arm:
					_aim = [cue.position.x, cue.position.y, snappedf(cue.heading.y, 0.000001) if cue.heading != null else 0.0]
					_cue_radius = cue.radius
		_selected = view.selected
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	var final_tick := 19 if _mode == "hammer-adaptive" else (36 if _hammer else 26)
	if _focus:
		final_tick = 61
	if _bow:
		final_tick = 59
	if tick == final_tick:
		if HIGH_RANKS.has(_mode):
			_center_hp = _encounter._kernel.actor_vitals(&"center").hp.native_at_scale(0)
			_edge_hp = _encounter._kernel.actor_vitals(&"edge").hp.native_at_scale(0)
		if _weapon_arm:
			_center_hp = _encounter._kernel.actor_vitals(&"center").hp.native_at_scale(2)
			if not _bow:
				_edge_hp = _encounter._kernel.actor_vitals(&"edge").hp.native_at_scale(2)
				_edge_x = _encounter._floor.geometry().circle_center(&"edge", 0).x
			if _mode == "daggers-edge":
				_right_hp = _encounter._kernel.actor_vitals(&"right").hp.native_at_scale(2)
			if _mode == "arc-edge":
				_right_hp = _encounter._kernel.actor_vitals(&"screened").hp.native_at_scale(2)
			if _focus and _mode != "focus-adaptive":
				_focus_tip_hp = _encounter._kernel.actor_vitals(&"tip").hp.native_at_scale(2)
			if _mode == "hammer-edge":
				_wave_hp = _encounter._kernel.actor_vitals(&"wave").hp.native_at_scale(2)
				_wave_x = _encounter._floor.geometry().circle_center(&"wave", 0).x
				if not _capture.is_empty() and not _front_saved:
					_finish(false, "front-capture")
					return
		_finish(_verdict() and (_capture.is_empty() or _saved), "complete")


func _verdict() -> bool:
	_hits.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	if _weapon_arm:
		if _aim.is_empty() or _geometry_sample.is_empty():
			return false
		match _mode:
			"spear-adaptive":
				return (_hits == [&"center", &"edge"] and _center_hp == 8000 and _edge_hp == 8000
					and _aim[2] > 0.0 and _geometry_sample[0] == 150.0 and is_equal_approx(_cue_radius, 13.2))
			"spear-edge":
				return (_hits == [&"center", &"edge"] and _center_hp == 8000 and _edge_hp == 7500
					and _geometry_sample[0] == 162.5 and is_equal_approx(_cue_radius, 14.3))
			"daggers-edge":
				return (_hits == [&"edge", &"right"] and _center_hp == 10000 and _edge_hp == 8875
					and _right_hp == 8875 and _selected == &"center" and _aim[1] == 123.0
					and _geometry_sample[0] == 65.0 and is_equal_approx(_cue_radius, 7.8))
			"whip-edge":
				return (_hits == [&"center", &"edge"] and _center_hp == 8200 and _edge_hp == 7750
					and _geometry_sample[0] == 195.0 and is_equal_approx(_edge_x, 229.0))
			"hammer-adaptive":
				return (_hits == [&"center", &"edge"] and _center_hp == 7200 and _edge_hp == 7200
					and _aim == [102.0, 134.0, 0.0] and _geometry_sample == [24.0, 0.0, 19])
			"hammer-edge":
				return (_hits == [&"center", &"center", &"edge", &"edge", &"wave"] and _center_hp == 6400
					and _edge_hp == 5700 and _wave_hp == 9000 and _aim == [102.0, 128.0, 0.0]
					and _geometry_sample == [26.0, 0.0, 19] and _front_radius == 143.0 and _wave_x == 252.0)
			"focus-adaptive", "focus-edge", "focus-snapshot":
				return _focus_verdict()
			"arc-base", "arc-one", "arc-two", "arc-edge":
				return _arc_verdict()
			"bow-base", "bow-range", "bow-edge", "bow-snapshot", "bow-short":
				var expected := 7000 if _mode == "bow-edge" else (7600 if _mode in ["bow-range", "bow-short"] else 10000)
				return (_center_hp == expected and _hits == ([] if expected == 10000 else [&"center"])
					and _bow_paid == [1] and _cue_radius == 0.0 and _bow_late_visible == (_mode != "bow-short"))
	if HIGH_RANKS.has(_mode):
		if _hits != [&"center", &"edge"] or _aim.is_empty() or _geometry_sample.is_empty():
			return false
		if _staff:
			return (_impact_tick == 25 and _aim == [130.0, 140.0, 0.0] and _center_hp == 76
				and _edge_hp == (70 if _mode == "staff-edge" else 76)
				and _geometry_sample[0] == (84.5 if _mode == "staff-edge" else 78.0))
		return (_impact_tick == 1 and _center_hp == 80 and _edge_hp == (75 if _mode == "sword-edge" else 80)
			and _geometry_sample[0] == (90.0 if _mode == "sword-adaptive" else 97.5)
			and (_aim[2] > 0.0 if _mode == "sword-adaptive" else _aim[2] == 0.0))
	if _staff:
		return (_hits == [&"center"] and _geometry_sample == [65.0, 0.0, 25]
			and _impact_tick == 25 and _powers.rank(P15) == 2)
	var expected: Array = [[&"center"], [&"center", &"inner"], [&"center", &"inner", &"outer"]][_arm_rank]
	if _mode == "sword-cover":
		expected = [&"center", &"inner"]
	var radius: float = [75.0, 82.5, 90.0][_arm_rank]
	return (_hits == expected and _geometry_sample == [radius, deg_to_rad(55.0), 1] and _impact_tick == 1
		and (_mode != "sword-two" or _selected == &"outer"))


func _focus_verdict() -> bool:
	if _focus_paid != [1] or _focus_samples.size() != 4 or _center_hp != 7600 or _selected != &"center":
		return false
	for index: int in _focus_samples.size():
		if _focus_samples[index][0] != 1 + index * 15:
			return false
	if _mode == "focus-adaptive":
		return (_edge_hp == 7600 and _hits.count(&"center") == 4 and _hits.count(&"edge") == 4
			and _focus_samples.all(func(sample: Array) -> bool:
				return is_equal_approx(sample[2], 0.258819) and is_equal_approx(sample[4], 14.4)))
	var rank_five := _mode == "focus-edge"
	var radius := 15.6 if rank_five else 14.4
	var reach := 390.0 if rank_five else 360.0
	for index: int in _focus_samples.size():
		var at: Array = _focus_samples[index]
		if (at[2] != 0.0 or at[3] != reach or not is_equal_approx(at[4], radius)
				or (at[1] != 128.0 if index == 0 else at[1] <= 135.0)):
			return false
	return (_edge_hp == (7450 if rank_five else 7600) and _focus_tip_hp == (7000 if rank_five else 10000)
		and _hits.count(&"tip") == (4 if rank_five else 0))


func _arc_verdict() -> bool:
	if _center_hp != 8000:
		return false
	if _mode == "arc-base":
		return _edge_hp == 10000 and _arcs.is_empty() and _hits == [&"center"]
	var outer := _mode == "arc-edge"
	var distance := 82.0 if outer else (76.0 if _mode == "arc-two" else 70.0)
	return (_hits == [&"center", &"edge"] and _edge_hp == (8750 if outer else 9000)
		and _arcs == [[122.0, 128.0, distance]] and (not outer or _right_hp == 10000))


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("spatial-reach.png")) == OK


func _save_front() -> void:
	_front_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("hammer-front.png")) == OK


func _save_focus() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("focus-translated.png")) == OK and _saved


func _save_bow() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("bow-flight.png")) == OK and _saved


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "arm": _mode, "stage": stage,
		"hits": _hits, "geometry": _geometry_sample, "selected": _selected, "impact": _impact_tick}
	if HIGH_RANKS.has(_mode):
		receipt.merge({"aim": _aim, "center_hp": _center_hp, "edge_hp": _edge_hp})
	elif _weapon_arm:
		receipt.merge({"aim": _aim, "radius": _cue_radius, "center_hp": _center_hp,
			"edge_hp": _edge_hp, "edge_x": _edge_x, "right_hp": _right_hp})
	if _mode == "hammer-edge":
		receipt.merge({"wave_hp": _wave_hp, "wave_x": _wave_x, "front_radius": _front_radius})
	if _focus:
		receipt.merge({"beam_samples": _focus_samples, "paid": _focus_paid, "tip_hp": _focus_tip_hp})
	if _arc:
		receipt["arcs"] = _arcs
	if _bow:
		receipt.merge({"paid": _bow_paid, "late_visible": _bow_late_visible})
	print("C10_SPATIAL_REACH ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
