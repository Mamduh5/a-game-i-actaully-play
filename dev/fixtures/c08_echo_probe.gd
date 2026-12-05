extends Node2D
## Exercise paid weapon copies against live geometry and a serialized recipient.

const SEAT := &"player"
const SURVIVOR := &"survivor"
const TARGET := &"first"
const RUN := &"c08-echo-strike"
const REALM := WorldTopology.OVERWORLD
const P10 := StarterCombat.ECHO_STRIKE
const P15 := StarterCombatRules.SPATIAL_REACH
const SEED := 3207
const TEMPO_ARMS := ["duo", "tempo-only"]
const RANKS := {"plain": 0, "sword": 1, "pair": 1, "moved": 1, "newcomer": 1, "late-wall": 1, "covered": 1, "compressed": 1, "dead": 1,
	"two": 2, "fidelity": 3, "four": 4, "fixed": 4, "adaptive": 5, "hidden": 5, "duo": 1, "tempo-only": 0}
const BOW_RANKS := {"bow-one": 1, "bow-two": 2, "bow-three": 3, "bow-four": 4, "bow-adaptive": 5, "bow-covered": 1, "bow-miss": 1}
const STAFF_RANKS := {"staff-one": 1, "staff-fidelity": 3, "staff-fixed": 5, "staff-rim": 3,
	"staff-miss": 1, "staff-covered": 1}
const THRUST_RANKS := {"spear-two": 3, "spear-covered": 1, "spear-adaptive": 5, "dagger-hand": 1}
const FOCUS_RANKS := {"focus-two": 3, "focus-cover": 1, "focus-adaptive": 5}
const WHIP_RANKS := {"whip-two": 3, "whip-cover": 1, "whip-adaptive": 5}
const HAMMER_RANKS := {"hammer-two": 3, "hammer-cover": 1, "hammer-adaptive": 5}
const CHAKRAM_RANKS := {"chakram-pass": 3, "chakram-screen": 1, "chakram-adaptive": 5}

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _mode: String
var _rank: int
var _bow: bool
var _staff: bool
var _thrust: bool
var _focus: bool
var _whip: bool
var _hammer: bool
var _chakram: bool
var _flight_trace: Array[Array] = []
var _fronts: Array[Array] = []
var _pulls: Array[Array] = []
var _areas: Array = []
var _hand_poses: Array = []
var _capture: String
var _captured: bool
var _hits: Array = []
var _cue_ticks: Array[int] = []
var _headings: Array = []
var _bonuses: Array = []
var _floor: WorldExploration
var _samples: Array[Array] = []
var _recipient := SEAT
var _owner_hp_after_strike := -1


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 2 or (not RANKS.has(args[0]) and not BOW_RANKS.has(args[0]) and not STAFF_RANKS.has(args[0])
			and not THRUST_RANKS.has(args[0]) and not FOCUS_RANKS.has(args[0]) and not WHIP_RANKS.has(args[0])
			and not HAMMER_RANKS.has(args[0]) and not CHAKRAM_RANKS.has(args[0]))
			or not DirAccess.dir_exists_absolute(args[1])):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_bow = BOW_RANKS.has(_mode)
	_staff = STAFF_RANKS.has(_mode)
	_thrust = THRUST_RANKS.has(_mode)
	_focus = FOCUS_RANKS.has(_mode)
	_whip = WHIP_RANKS.has(_mode)
	_hammer = HAMMER_RANKS.has(_mode)
	_chakram = CHAKRAM_RANKS.has(_mode)
	for ranks: Dictionary in [RANKS, BOW_RANKS, STAFF_RANKS, THRUST_RANKS, FOCUS_RANKS, WHIP_RANKS, HAMMER_RANKS, CHAKRAM_RANKS]:
		if ranks.has(_mode):
			_rank = ranks[_mode]
			break
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var members: Array[StringName] = [SEAT]
	if _mode == "dead":
		_recipient = SURVIVOR
		members.append(SURVIVOR)
	_floor = WorldExploration.create(WorldTopology.generate(SEED), members)
	if _floor == null or not _assemble(_floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(233, 22)
	_display.scale = Vector2(2.0, 2.0)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], _floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(355, 36)
	title.add_theme_font_size_override("font_size", 22)
	title.text = "Echo Strike  /  " + _mode.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P10
	if _mode in TEMPO_ARMS:
		slots[1] = BattleTempo.ID
	if _mode == "staff-rim":
		slots[1] = P15
	var build := StarterEncounter.Build.new()
	var hero := &"H04" if _mode == "compressed" else &"H01"
	if _mode in TEMPO_ARMS:
		hero = SharedEssence.HERO
	var weapon := &"W02" if _bow else (&"W03" if _staff else &"W01")
	if _thrust:
		weapon = &"W06" if _mode == "dagger-hand" else &"W04"
	if _focus:
		weapon = &"W09"
	if _whip:
		weapon = &"W08"
	if _hammer:
		weapon = &"W05"
	if _chakram:
		weapon = &"W07"
	var owned: Dictionary[StringName, bool] = {hero: true}
	if _thrust or _focus or _whip or _hammer or _chakram:
		owned[weapon] = true
	if _mode == "staff-rim":
		owned[P15] = true
	build.preparation = RunPreparation.select(catalog, hero, weapon, [&"", &""], slots, owned)
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if build.powers == null:
		return false
	for tick: int in range(64 if _mode == "staff-rim" or _focus or _whip or _hammer or _chakram else 20):
		if _prepared_ranks(build.powers):
			break
		var offer := build.powers.read_offer(build.powers.earn(tick))
		var pick: StringName
		if build.powers.rank(P10) < _rank and offer.options.has(P10):
			pick = P10
		elif _mode in TEMPO_ARMS and build.powers.rank(BattleTempo.ID) == 0 and offer.options.has(BattleTempo.ID):
			pick = BattleTempo.ID
		elif _mode == "staff-rim" and build.powers.rank(P15) < 5 and offer.options.has(P15):
			pick = P15
		if not pick.is_empty() and build.powers.select(offer.ordinal, pick) != RunRewardQueue.Selection.APPLIED:
			return false
	if not _prepared_ranks(build.powers):
		return false
	build.start = RealmSweep.Point.new(70, 128)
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
	var builds: Dictionary[StringName, StarterEncounter.Build] = {SEAT: build}
	if _mode == "dead":
		var survivor := StarterEncounter.Build.new()
		survivor.preparation = build.preparation
		survivor.powers = RunRewardQueue.begin(survivor.preparation, RunRandom.new(SEED), SURVIVOR)
		survivor.start = RealmSweep.Point.new(197, 196)
		survivor.maximum_hp = Quantity.from_count(100)
		builds[SURVIVOR] = survivor
		setup.role = RunSetup.Role.HOST
		setup.initial_realms[SURVIVOR] = REALM
	_encounter = StarterEncounter.assemble(setup, SEAT, floor, builds)
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"duelists"
	enemy.family = &"fixture/armored"
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(16)
	enemy.radius = 10.0
	enemy.sight = 5.0
	enemy.attack_range = 5.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 18
	enemy.recovery_ticks = 300
	if _mode == "dead":
		enemy.foes = [WorldEnemy.PARTY]
		enemy.damage = Quantity.from_count(1000)
		enemy.sight = 65.0
		enemy.attack_range = 55.0
		enemy.windup_ticks = 1
	var x := 100 if _mode == "dagger-hand" else (123 if _bow else 120)
	if _whip:
		x = 150
	if _encounter == null or not _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(x, 128)):
		return false
	if _thrust and _mode != "dagger-hand":
		var second := RealmSweep.Point.new(70, 190) if _mode == "spear-adaptive" else RealmSweep.Point.new(156, 128)
		if not _encounter.place_enemy(&"second", enemy, second):
			return false
	if _mode in ["hammer-two", "hammer-cover"] and not _encounter.place_enemy(&"second", enemy, RealmSweep.Point.new(176, 128)):
		return false
	if _chakram:
		var screen := RealmOutline.Edge.new()
		screen.first = RealmSweep.Point.new(150, 100)
		screen.last = RealmSweep.Point.new(150, 165)
		if not _floor.geometry().add_segment(&"outward-turn", 0, screen, WorldExploration.SEALED_BLOCKER, true):
			return false
		if _mode == "chakram-adaptive":
			if not _encounter.place_enemy(&"second", enemy, RealmSweep.Point.new(70, 184)):
				return false
			var northern := RealmOutline.Edge.new()
			northern.first = RealmSweep.Point.new(42, 220)
			northern.last = RealmSweep.Point.new(100, 220)
			if not _floor.geometry().add_segment(&"adaptive-turn", 0, northern, WorldExploration.SEALED_BLOCKER, true):
				return false
	if _mode in ["focus-two", "focus-adaptive"]:
		var second := RealmSweep.Point.new(156, 128) if _mode == "focus-two" else RealmSweep.Point.new(70, 190)
		if not _encounter.place_enemy(&"second", enemy, second):
			return false
	if _whip:
		var second := RealmSweep.Point.new(70, 218) if _mode == "whip-adaptive" else RealmSweep.Point.new(184, 128)
		if not _encounter.place_enemy(&"second", enemy, second):
			return false
	if _mode == "bow-adaptive" and not _encounter.place_enemy(&"second", enemy, RealmSweep.Point.new(118, 213)):
		return false
	if _mode in ["staff-fidelity", "staff-fixed"]:
		var second := RealmSweep.Point.new(142, 143) if _mode == "staff-fidelity" else RealmSweep.Point.new(120, 213)
		if not _encounter.place_enemy(&"second", enemy, second):
			return false
	if _mode in ["pair", "fidelity", "newcomer", "fixed", "adaptive", "hidden"]:
		var y := 150 if _mode in ["pair", "fidelity"] else 213
		if not _encounter.place_enemy(&"second", enemy, RealmSweep.Point.new(118, y)):
			return false
	return _mode not in ["covered", "staff-covered"] or _add_wall()


func _prepared_ranks(powers: RunRewardQueue) -> bool:
	return (powers.rank(P10) == _rank and (_mode not in TEMPO_ARMS or powers.rank(BattleTempo.ID) == 1)
		and (_mode != "staff-rim" or powers.rank(P15) == 5))


func _add_wall(x: float = 96.0, fixed: bool = true) -> bool:
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(x, 100)
	wall.last = RealmSweep.Point.new(x, 165)
	return _floor.geometry().add_segment(&"cover", 0, wall, WorldExploration.SEALED_BLOCKER, fixed)


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if _bow:
		_observe_bow_tick(tick)
		return
	if _staff:
		_observe_staff_tick(tick)
		return
	if _thrust:
		_observe_thrust_tick(tick)
		return
	if _focus:
		_observe_focus_tick(tick)
		return
	if _whip:
		_observe_whip_tick(tick)
		return
	if _hammer:
		_observe_hammer_tick(tick)
		return
	if _chakram:
		_observe_chakram_tick(tick)
		return
	if tick == 2 and _mode == "compressed":
		var command := PlayerCommand.new(PlayerCommand.MANUAL, 70, 128)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "manual")
			return
	if tick == 10:
		if _mode == "late-wall" and not _add_wall():
			_finish(false, "wall")
			return
		if _mode in ["fixed", "adaptive", "hidden"]:
			if not _move(TARGET, 120, 210) or not _move(&"second", 33, 128):
				_finish(false, "adaptive motion")
				return
			if _mode == "hidden":
				var edge := RealmOutline.Edge.new()
				edge.first = RealmSweep.Point.new(51, 107)
				edge.last = RealmSweep.Point.new(51, 149)
				if not _floor.geometry().add_segment(&"screen", 0, edge, WorldExploration.SEALED_BLOCKER, true):
					_finish(false, "adaptive screen")
					return
		if _mode in ["moved", "newcomer"]:
			if not _move(TARGET, 120, 213) or (_mode == "newcomer" and not _move(&"second", 118, 144)):
				_finish(false, "motion")
				return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	if tick == 2 and _mode == "dead":
		_owner_hp_after_strike = _hp(SEAT)
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == &"W01":
			_hits.append([tick, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.ECHO_SWORD and cue.impact == tick:
			_cue_ticks.append(tick)
			_headings.append([cue.heading.x, cue.heading.y])
	var due := 13 if _mode == "compressed" else 25
	if tick in [1, due]:
		_samples.append([tick, _hp(TARGET), _hp(&"second") if _encounter._kernel.actor_snapshot(&"second") != null else -1])
	if tick == due + 1 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if _mode in TEMPO_ARMS:
		var seat := _encounter._seats[SEAT]
		if tick in [2, 26, 61]:
			_bonuses.append([tick, seat.tempo_bonus, seat.essence.bonus_at(tick, 1)])
		if tick == 65:
			var hits := [[1, "first"], [25, "first"], [59, "first"]] if _mode == "duo" else [[1, "first"], [59, "first"]]
			var expected_hp := 350 if _mode == "duo" else 360
			_finish(_hits == hits and _hp(TARGET) == expected_hp and _bonuses == [[2,500,500],[26,500,500],[61,1000,1000]]
				and (_capture.is_empty() or _captured), "tempo and essence")
		return
	if tick == 28:
		var expected: Array = [] if _mode == "covered" else [[1, "first"]]
		if _mode in ["pair", "fidelity"]:
			expected.append([1, "second"])
		if _mode in ["sword", "pair", "compressed", "two", "four", "fidelity", "dead"]:
			expected.append([due, "first"])
		if _mode in ["pair", "fidelity", "newcomer", "adaptive"]:
			expected.append([due, "second"])
		var cues: Array = [] if _mode in ["covered", "plain"] else [due]
		var expected_hp := {"plain": [380,-1], "sword": [370,-1], "pair": [370,370],
			"moved": [380,-1], "newcomer": [380,390], "late-wall": [380,-1], "covered": [400,-1],
			"compressed": [370,-1], "two": [369,-1], "fidelity": [367,367], "four": [367,-1], "dead": [370,-1],
			"fixed": [380,400], "adaptive": [380,387], "hidden": [380,400]}
		var expected_axis: Array = [] if cues.is_empty() else [[-1.0,0.0] if _mode == "adaptive" else [1.0,0.0]]
		var survivor_kept_run := (_mode != "dead" or (_owner_hp_after_strike == 0 and _hp(SEAT) == 0
			and _hp(SURVIVOR) == 100 and _encounter.party_statuses()[SEAT] == &"down"))
		_finish(survivor_kept_run and _hits == expected and _cue_ticks == cues and _samples[1].slice(1) == expected_hp[_mode]
			and _headings == expected_axis and (_capture.is_empty() or _captured), "complete")


func _observe_bow_tick(tick: int) -> void:
	if tick == 2 and _mode == "bow-miss" and not _move(TARGET, 123, 185):
		_finish(false, "bow miss motion")
		return
	if tick == 12:
		if _mode == "bow-covered" and not _add_wall():
			_finish(false, "bow cover")
			return
		if _mode == "bow-adaptive" and (not _move(TARGET, 120, 210) or not _move(&"second", 35, 128)):
			_finish(false, "bow adaptive motion")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "bow tick")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == &"W02":
			_hits.append([outcome.at, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "bow recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.ECHO_BOW and _cue_ticks.is_empty():
			_cue_ticks.append(cue.impact)
			_headings.append([cue.heading.x, cue.heading.y])
	if tick == 31 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 47:
		_samples.append([tick, _hp(&"first", 1), _hp(&"second", 1) if _mode == "bow-adaptive" else -1])
		_finish(_bow_verdict() and (_capture.is_empty() or _captured), "complete")


func _bow_verdict() -> bool:
	if _mode == "bow-miss":
		return _hits.is_empty() and _cue_ticks.is_empty() and _samples[0][1] == 4000
	if _hits.is_empty() or _cue_ticks != [int(_hits[0][0]) + StarterCombat.ECHO_DELAY]:
		return false
	if _hits[0][1] != "first":
		return false
	if _mode == "bow-covered":
		return _hits.size() == 1 and _headings == [[1.0, 0.0]] and _samples[0][1] == 3760
	if _hits.size() != 2 or _hits[1][0] <= _cue_ticks[0]:
		return false
	if _mode == "bow-adaptive":
		return (_hits[1][1] == "second" and _headings == [[-1.0, 0.0]]
			and _samples[0][1] == 3760 and _samples[0][2] == 3844)
	var expected: int = [3640, 3628, 3616, 3604][_rank - 1]
	return _hits[1][1] == "first" and _headings == [[1.0, 0.0]] and _samples[0][1] == expected


func _observe_staff_tick(tick: int) -> void:
	if tick == 2 and _mode == "staff-miss" and not _move(TARGET, 120, 213):
		_finish(false, "staff miss movement")
		return
	if tick == 26:
		var moved := true
		match _mode:
			"staff-fixed": moved = _move(TARGET, 120, 221) and _move(&"second", 125, 146)
			"staff-miss": moved = _move(TARGET, 120, 128)
			"staff-rim": moved = _move(TARGET, 196, 128)
		if not moved:
			_finish(false, "staff receiver movement")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "staff tick")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == &"W03":
			_hits.append([outcome.at, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "staff recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.ECHO_STAFF and cue.impact == tick:
			_cue_ticks.append(tick)
			_areas.append([cue.position.x, cue.position.y, cue.reach])
	if tick in [25, 49]:
		_samples.append([tick, _hp(TARGET, 1), _hp(&"second", 1) if _mode in ["staff-fidelity", "staff-fixed"] else -1])
	if tick == 50 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 53:
		_finish(_staff_verdict() and (_capture.is_empty() or _captured), "complete")


func _staff_verdict() -> bool:
	if _mode in ["staff-miss", "staff-covered"]:
		return _hits.is_empty() and _cue_ticks.is_empty() and _samples[1][1] == 4000
	if _cue_ticks != [49] or _areas != [[120.0, 128.0, 84.5 if _mode == "staff-rim" else 65.0]]:
		return false
	match _mode:
		"staff-fidelity":
			return (_hits == [[25, "first"], [25, "second"], [49, "first"], [49, "second"]]
				and _samples == [[25, 3760, 3760], [49, 3604, 3604]])
		"staff-fixed":
			return _hits == [[25, "first"], [49, "second"]] and _samples == [[25, 3760, 4000], [49, 3760, 3844]]
	var expected := 3580 if _mode == "staff-rim" else 3640
	return _hits == [[25, "first"], [49, "first"]] and _samples == [[25, 3760, -1], [49, expected, -1]]


func _observe_thrust_tick(tick: int) -> void:
	if tick == 7:
		if _mode == "spear-covered" and not _add_wall(137.0):
			_finish(false, "thrust wall")
			return
		if _mode == "spear-adaptive" and not _move(TARGET, 120, 221):
			_finish(false, "thrust receiver motion")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "thrust closure")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") in [&"W04", &"W06"]:
			_hits.append([outcome.at, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "thrust recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.ECHO_THRUST and cue.impact == tick:
			_cue_ticks.append(tick)
			_areas.append([cue.position.x, cue.position.y, cue.reach, cue.radius])
			_headings.append([cue.heading.x, cue.heading.y])
		elif _mode == "dagger-hand" and cue.id == &"W06" and cue.impact == tick:
			_hand_poses.append([tick, cue.position.x, cue.position.y])
	if tick in [1, 25]:
		_samples.append([tick, _hp(TARGET, 1), -1 if _mode == "dagger-hand" else _hp(&"second", 1)])
	if tick == 26 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 28:
		_finish(_thrust_verdict() and (_capture.is_empty() or _captured), "complete")


func _thrust_verdict() -> bool:
	if _cue_ticks != [25] or _areas.size() != 1:
		return false
	if _mode == "dagger-hand":
		return (_hits == [[1, "first"], [25, "first"], [25, "first"]] and _areas == [[70.0, 123.0, 50.0, 6.0]]
			and _hand_poses == [[1, 70.0, 123.0], [25, 70.0, 133.0]] and _samples[1] == [25, 3775, -1])
	if _mode == "spear-adaptive":
		return (_hits == [[1, "first"], [25, "second"]] and _headings == [[0.0, 1.0]]
			and _samples[1] == [25, 3800, 3870])
	if _mode == "spear-covered":
		return (_hits == [[1, "first"], [1, "second"], [25, "first"]] and _areas[0][2] < 125.0
			and _samples[1] == [25, 3700, 3800])
	return (_hits == [[1, "first"], [1, "second"], [25, "first"], [25, "second"]]
		and _areas == [[70.0, 128.0, 125.0, 11.0]] and _samples[1] == [25, 3670, 3670])


func _observe_focus_tick(tick: int) -> void:
	if _mode == "focus-cover":
		if tick == 33 and not _add_wall(100, false):
			_finish(false, "focus cover")
			return
		if tick == 52 and not _floor.geometry().remove_mutable(&"cover", 0):
			_finish(false, "focus cover removed")
			return
	if _mode == "focus-adaptive":
		if tick == 7 and not _move(TARGET, 120, 221):
			_finish(false, "focus original target moved")
			return
		if tick == 29:
			var command := PlayerCommand.new(PlayerCommand.MOVE_TO, 70, 146)
			var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, command.action, command)
			if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
				_finish(false, "focus caster movement")
				return
		if tick == 48 and not _move(&"second", 120, 190):
			_finish(false, "focus adaptive target moved")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "focus advance")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == &"W09":
			_hits.append([tick, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "focus recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.ECHO_BEAM and cue.impact == tick:
			_cue_ticks.append(tick)
			_headings.append([cue.heading.x, cue.heading.y])
			_areas.append([cue.position.x, cue.position.y, cue.reach, cue.radius])
	if tick in [1, 25, 40, 55, 70]:
		_samples.append([tick, _hp(TARGET, 2), _hp(&"second", 2) if _mode != "focus-cover" else -1])
	if tick == 26 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 71:
		_finish(_focus_verdict() and (_capture.is_empty() or _captured), "complete")


func _focus_verdict() -> bool:
	var expected: Array = []
	match _mode:
		"focus-two":
			for tick: int in [1, 16, 25, 31, 40, 46, 55, 70]:
				expected.append([tick, "first"])
				expected.append([tick, "second"])
			if _samples.back() != [70, 36040, 36040]:
				return false
		"focus-cover":
			for tick: int in [1, 16, 25, 31, 55, 70]:
				expected.append([tick, "first"])
			if _samples.back() != [70, 37300, -1]:
				return false
		"focus-adaptive":
			expected = [[1, "first"], [25, "second"], [40, "second"]]
			if _samples.back() != [70, 39400, 39220] or _areas.size() != 4 or _areas[1][1] <= _areas[0][1]:
				return false
	var direction := [0.0, 1.0] if _mode == "focus-adaptive" else [1.0, 0.0]
	return (_hits == expected and _cue_ticks == [25, 40, 55, 70]
		and _headings == [direction, direction, direction, direction])


func _observe_whip_tick(tick: int) -> void:
	if tick == 10:
		if _mode == "whip-cover" and not _add_wall(146):
			_finish(false, "whip cover")
			return
		if _mode == "whip-adaptive" and (not _move(TARGET, 160, 128) or not _move(&"second", 70, 206)):
			_finish(false, "whip re-aim motion")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "whip advance")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == &"W08":
			_hits.append([tick, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "whip recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.ECHO_WHIP and cue.impact == tick:
			_cue_ticks.append(tick)
			_headings.append([cue.heading.x, cue.heading.y])
			_areas.append([cue.position.x, cue.position.y, cue.reach])
	if tick in [1, 25]:
		_samples.append([tick, _hp(TARGET, 2), _hp(&"second", 2)])
		var first := _floor.geometry().circle_center(TARGET, 0)
		var second := _floor.geometry().circle_center(&"second", 0)
		_pulls.append([tick, first.x, first.y, second.x, second.y])
	if tick == 26 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 28:
		_finish(_whip_verdict() and (_capture.is_empty() or _captured), "complete")


func _whip_verdict() -> bool:
	if _cue_ticks != [25] or _areas != [[70.0, 128.0, 150.0]]:
		return false
	var direction := [0.0, 1.0] if _mode == "whip-adaptive" else [1.0, 0.0]
	if _headings != [direction]:
		return false
	match _mode:
		"whip-two":
			return (_hits == [[1, "first"], [1, "second"], [25, "first"], [25, "second"]]
				and _samples.back() == [25, 37030, 37030] and _pulls.back() == [25, 114.0, 128.0, 148.0, 128.0])
		"whip-cover":
			return (_hits == [[1, "first"], [1, "second"], [25, "first"]]
				and _samples.back() == [25, 37300, 38200] and _pulls.back() == [25, 114.0, 128.0, 166.0, 128.0])
		"whip-adaptive":
			return (_hits == [[1, "first"], [25, "second"]]
				and _samples.back() == [25, 38200, 38830] and _pulls.back() == [25, 160.0, 128.0, 70.0, 188.0])
	return false


func _observe_hammer_tick(tick: int) -> void:
	if _mode == "hammer-adaptive":
		if (tick == 2 and not _move(TARGET, 155, 128)) or (tick == 34 and not _move(TARGET, 70, 180)):
			_finish(false, "hammer adaptive motion")
			return
	elif tick == 38:
		if not _move(TARGET, 120, 128) or (_mode == "hammer-cover" and not _add_wall(95)):
			_finish(false, "hammer cover or motion")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "hammer advance")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == &"W05":
			_hits.append([outcome.at, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "hammer recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.ECHO_HAMMER and cue.impact == tick:
			_cue_ticks.append(tick)
			_areas.append([cue.position.x, cue.position.y, cue.reach])
		elif cue.id == StarterCombat.ECHO_HAMMER_FRONT:
			_fronts.append([tick, cue.position.x, cue.position.y, cue.reach])
	if tick in [31, 60]:
		_samples.append([tick, _hp(TARGET, 2), _hp(&"second", 2) if _mode != "hammer-adaptive" else -1])
	var due := 47 if _mode == "hammer-adaptive" else 43
	if tick == due + 2 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 60:
		_finish(_hammer_verdict(due) and (_capture.is_empty() or _captured), "complete")


func _hammer_verdict(due: int) -> bool:
	match _mode:
		"hammer-cover":
			return (_areas.is_empty() and _fronts.is_empty()
				and _samples.back() == [60, 36400, 39200] and _hits.size() == 3)
		"hammer-two":
			if _samples.back() != [60, 34240, 38720] or _hits.size() != 6:
				return false
		"hammer-adaptive":
			if _samples.back() != [60, 36860, -1] or _hits != [[23, "first"], [47, "first"], [48, "first"]]:
				return false
		_: return false
	var center := [70.0, 170.0] if _mode == "hammer-adaptive" else [110.0, 128.0]
	if _cue_ticks != [due] or _areas != [[center[0], center[1], 20.0]]:
		return false
	var expected: Array[Array] = []
	for step: int in range(1, 12):
		expected.append([due + step, center[0], center[1], float(10 * step)])
	return _fronts == expected


func _observe_chakram_tick(tick: int) -> void:
	if tick == 22:
		if _mode == "chakram-screen" and not _add_wall(98):
			_finish(false, "chakram late screen")
			return
		if _mode == "chakram-adaptive" and not _move(TARGET, 135, 128):
			_finish(false, "chakram original target moved")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "chakram advance")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == &"W07":
			_hits.append([outcome.at, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "chakram recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.ECHO_CHAKRAM:
			_flight_trace.append([tick, cue.position.x, cue.position.y, cue.heading.x, cue.heading.y])
	if not _flight_trace.is_empty() and tick == _flight_trace[0][0] + 1 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick in [23, 63]:
		_samples.append([tick, _hp(TARGET, 2), _hp(&"second", 2) if _mode == "chakram-adaptive" else -1])
	if tick == 63:
		_finish(_chakram_verdict() and (_capture.is_empty() or _captured), "complete")


func _chakram_verdict() -> bool:
	if _flight_trace.is_empty() or _hits.is_empty() or _flight_trace[0][0] != _hits[0][0] + 24:
		return false
	var axis := 4 if _mode == "chakram-adaptive" else 3
	if not (_flight_trace[0][axis] == 1.0 and _flight_trace.any(func(row: Array) -> bool: return row[axis] == -1.0)):
		return false
	if _flight_trace.back()[0] >= 63:
		return false
	match _mode:
		"chakram-pass": return _samples.back() == [63, 36160, -1] and _hits.size() == 4
		"chakram-screen": return _samples.back() == [63, 37600, -1] and _hits.size() == 2
		"chakram-adaptive": return _samples.back() == [63, 37600, 38440] and _hits.size() == 4
	return false


func _hp(id: StringName, scale: int = 0) -> int:
	return _encounter._kernel.actor_snapshot(id).hp.amount.native_at_scale(scale)


func _move(id: StringName, x: int, y: int) -> bool:
	var result := _floor.geometry().displace_circle(id, 0, RealmSweep.Point.new(x, y), WorldExploration.BLOCKER)
	return result != null and result.finish.x == x and result.finish.y == y


func _read_view(tick: int) -> StarterEncounter.View:
	var state := _encounter.movement_state(_recipient, 1, tick)
	if tick == 1 and not _replica.install_scope(REALM, state):
		return null
	var body := RecipientView.pack_encounter(_encounter.view_for(_recipient), state, REALM, _encounter.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var packet := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, body))
	if _replica.receive_frame(NativeSessionFrame.read(packet, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		return null
	return _replica.encounter_view(_recipient, tick)


func _save() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("echo.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "stage": stage, "arm": _mode,
		"hits": _hits, "cue_ticks": _cue_ticks, "headings": _headings, "hp": _samples}
	if _mode == "dead" and _owner_hp_after_strike >= 0:
		receipt["owner_hp_at_tick_2"] = _owner_hp_after_strike
		receipt["survivor_hp"] = _hp(SURVIVOR)
	if _mode in TEMPO_ARMS:
		receipt["bonuses"] = _bonuses
	if _staff or _thrust or _focus or _whip or _hammer:
		receipt["areas"] = _areas
	if _whip:
		receipt["pulls"] = _pulls
	if _hammer:
		receipt["fronts"] = _fronts
	if _chakram:
		receipt["flight"] = _flight_trace
	if _mode == "dagger-hand":
		receipt["ordinary_hands"] = _hand_poses
	print("C08_ECHO ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
