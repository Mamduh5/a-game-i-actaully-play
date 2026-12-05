extends "res://dev/fixtures/c10_lingering_essence_probe.gd"
## Exercise the original mine at its exact deadline and the first two paid links.

const SPATIAL := StarterCombatRules.SPATIAL_REACH

var _family: StringName
var _late: bool
var _chrono := false
var _blast := false
var _span := false
var _span_arm: String
var _queue: RunRewardQueue
var _geometry: RealmGeometry
var _hits: Array[int] = []
var _samples: Array[Array] = []
var _blast_hp: Array[int] = []
var _tether_hits: Array[StringName] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	var parts := args[0].split("-")
	if parts.size() != 3 or parts[0] not in ["mine", "link", "chrono", "blast", "span"]:
		_finish(false, "scenario")
		return
	_blast = parts[0] == "blast"
	_span = parts[0] == "span"
	if (_span and args[0] not in ["span-0-at", "span-2-at", "span-5-after", "span-3-adaptive", "span-5-edge"]
			or not _span and (parts[2] not in ["at", "after"]
			or parts[1] not in (["0", "2", "5"] if _blast else ["0", "1", "2"]))):
		_finish(false, "rank")
		return
	_chrono = parts[0] == "chrono"
	_span_arm = parts[2] if _span else ""
	_family = ArcaneTether.FAMILY if parts[0] == "link" or _span else RunicMines.FAMILY
	_rank = parts[1].to_int()
	_late = parts[2] == "after"
	var name_text := "Runic Mine" if _family == RunicMines.FAMILY else "Arcane Tether"
	var power := "Spatial Reach" if _blast or _span else "Lingering Essence"
	_start_display(args[1], "%s / %s %d" % [name_text, power, _rank])


func _prepare(catalog: DefinitionCatalog, slots: Array[StringName]) -> RunPreparation:
	slots[1] = _family
	if _blast or _span:
		slots[0] = SPATIAL
		return RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {SPATIAL: true, _family: true})
	var hero: StringName = &"H04" if _chrono else &"H01"
	return RunPreparation.select(catalog, hero, &"W01", [&"", &""], slots, {POWER: true, _family: true, hero: true})


func _select_rank(queue: RunRewardQueue) -> bool:
	_queue = queue
	if _blast or _span:
		return _learn_source(0) and (_late or _learn_spatial_rank(0))
	return (_chrono or _learn_source(0)) and super._select_rank(queue)


func _learn_source(tick: int) -> bool:
	for attempt: int in range(20):
		var offer := _queue.read_offer(_queue.earn(tick))
		if offer.options.has(_family):
			return _queue.select(offer.ordinal, _family) == RunRewardQueue.Selection.APPLIED
	return false


func _populate(floor: WorldExploration) -> bool:
	_geometry = floor.geometry()
	if _blast or _span:
		var enemy := WorldEnemy.Rules.new()
		enemy.faction = &"fixture"
		enemy.family = &"fixture/target"
		enemy.hp = Quantity.from_count(100)
		enemy.damage = Quantity.from_count(1)
		enemy.radius = 2.0
		enemy.sight = 3.0
		enemy.attack_range = 3.0
		enemy.attack_radius = 2.0
		enemy.windup_ticks = 1
		enemy.recovery_ticks = 1
		if _span:
			if not _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(120, 128)):
				return false
			if _span_arm == "adaptive":
				return (_encounter.place_enemy(&"near", enemy, RealmSweep.Point.new(147, 111))
					and _encounter.place_enemy(&"middle", enemy, RealmSweep.Point.new(178, 128))
					and _encounter.place_enemy(&"end", enemy, RealmSweep.Point.new(207, 128)))
			if _span_arm == "edge":
				return (_encounter.place_enemy(&"end", enemy, RealmSweep.Point.new(216, 128))
					and _encounter.place_enemy(&"side", enemy, RealmSweep.Point.new(182, 132.5)))
			return _encounter.place_enemy(&"end", enemy, RealmSweep.Point.new(237, 128))
		return (_encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(170, 128))
			and _encounter.place_enemy(&"inner", enemy, RealmSweep.Point.new(180, 102))
			and _encounter.place_enemy(&"edge", enemy, RealmSweep.Point.new(190, 113))
			and _encounter.place_enemy(&"far", enemy, RealmSweep.Point.new(200, 148)))
	return _place_target(RealmSweep.Point.new(170, 128))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if _blast:
		_check_mine_blast(tick)
		return
	if _span:
		_check_tether_span(tick)
		return
	if _chrono:
		_check_chronomancer(tick)
		return
	var mine := _family == RunicMines.FAMILY
	var end: int = 1 + ([150, 184, 219][_rank] if mine else [90, 112, 135][_rank])
	var arrival := end + int(_late)
	if mine and tick == 2:
		var move := PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 219)
		if _encounter.submit(SEAT, RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, move.action, move)) != RunAuthority.Admission.QUEUED:
			_finish(false, "move")
			return
	if mine and tick == arrival:
		var motion := _geometry.displace_circle(TARGET, 0, RealmSweep.Point.new(62, 128), WorldExploration.BLOCKER)
		if motion == null or motion.finish.x != 62 or motion.finish.y != 128:
			_finish(false, "entry")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "closure")
		return
	var view := _read_view(tick)
	if view == null or view.others.size() != 1:
		_finish(false, "scope")
		return
	_display.display(view)
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("target") == TARGET and outcome.get("family") == _family and outcome.get("damage"):
			_hits.append(tick)
	if mine:
		var original := false
		for at: RealmSweep.Point in view.mines:
			original = original or (at.x == 62 and at.y == 128)
		if original != (tick < end or (tick == end and _late)):
			_finish(false, "original mine")
			return
	else:
		var restart := maxi(121, end + 1)
		if view.tethers.size() != (1 if tick < end or tick >= restart else 0):
			_finish(false, "link interval")
			return
	if tick in [1, 13, 91, end - 1, end, end + 1]:
		_samples.append([tick, view.mines.size(), view.tethers.size(), view.others[0].hp.native_at_scale(0)])
	if not _capture.is_empty() and tick == end - 1:
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == (end + 2 if mine else 155):
		var expected: Array = []
		if mine and not _late:
			expected.append(end)
		elif not mine:
			expected = range(16, end + 1, 15)
			expected.append_array(range(maxi(121, end + 1) + 15, tick + 1, 15))
		var hp: int = view.others[0].hp.native_at_scale(0)
		var damage := 16 if mine else 8
		_finish(_hits == expected and hp == 200 - expected.size() * damage and (_capture.is_empty() or _captured == 1), "complete")


func _learn_spatial_rank(tick: int) -> bool:
	for attempt: int in range(48):
		if _queue.rank(SPATIAL) == _rank:
			return true
		var offer := _queue.read_offer(_queue.earn(tick))
		if offer == null or (offer.options.has(SPATIAL)
				and _queue.select(offer.ordinal, SPATIAL) != RunRewardQueue.Selection.APPLIED):
			return false
	return _queue.rank(SPATIAL) == _rank


func _move_blast_target(id: StringName, x: float) -> bool:
	var motion := _geometry.displace_circle(id, 0, RealmSweep.Point.new(x, 128), WorldExploration.BLOCKER)
	return motion != null and motion.finish.x == x and motion.finish.y == 128


func _check_mine_blast(tick: int) -> void:
	if tick == 2:
		var move := PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 227)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, move.action, move)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED or (_late and not _learn_spatial_rank(tick)):
			_finish(false, "move or choice")
			return
	if tick == 64 and not (_move_blast_target(TARGET, 79) and _move_blast_target(&"inner", 90)
			and _move_blast_target(&"edge", 105) and _move_blast_target(&"far", 110)):
		_finish(false, "approach")
		return
	if tick == 65 and not _move_blast_target(TARGET, 70):
		_finish(false, "entry")
		return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "closure")
		return
	var view := _read_view(tick)
	if view == null:
		_finish(false, "scope")
		return
	_display.display(view)
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("family") == RunicMines.FAMILY and outcome.get("damage") and outcome.get("target") == TARGET:
			_hits.append(tick)
	if tick in [64, 65]:
		_samples.append([tick, view.mines.size()])
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 67:
		for id: StringName in [TARGET, &"inner", &"edge", &"far"]:
			_blast_hp.append(_encounter._kernel.actor_vitals(id).hp.native_at_scale(0))
		var rank := 0 if _late else _rank
		var expected := [84, 84, 80, 80] if rank == 5 else [84, 84, 84 if rank == 2 else 100, 100]
		_finish((_hits == [65] and _samples == [[64, 1], [65, 0]] and _blast_hp == expected
			and (_capture.is_empty() or _captured == 2)), "complete")


func _check_tether_span(tick: int) -> void:
	if tick == 2 and _late and not _learn_spatial_rank(tick):
		_finish(false, "choice")
		return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "closure")
		return
	var view := _read_view(tick)
	if view == null:
		_finish(false, "scope")
		return
	_display.display(view)
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("family") == ArcaneTether.FAMILY and outcome.get("damage"):
			_tether_hits.append(outcome.target)
			_hits.append(tick)
	if tick in [1, 16] and view.tethers.size() == 1:
		var first: RealmSweep.Point = view.tethers[0][0]
		var last: RealmSweep.Point = view.tethers[0][1]
		_samples.append([tick, first.x, first.y, last.x, last.y])
	if tick == 16 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 17:
		var last_x := 88.0 if _rank == 0 or _late else 237.0
		var expected_hits: Array[StringName] = [TARGET]
		if last_x != 88.0:
			expected_hits.push_front(&"end")
		if _span_arm == "adaptive":
			last_x = 207.0
			expected_hits.assign([&"end", &"middle", TARGET])
		if _span_arm == "edge":
			last_x = 216.0
			expected_hits.assign([&"end", &"side", TARGET])
		var expected_ticks: Array[int] = []
		expected_ticks.resize(expected_hits.size())
		expected_ticks.fill(16)
		var side_ok := true
		if _span_arm == "edge":
			_blast_hp.append(_encounter._kernel.actor_vitals(&"side").hp.native_at_scale(0))
			side_ok = _blast_hp == [90]
		_tether_hits.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
		_finish((_tether_hits == expected_hits and _hits == expected_ticks and side_ok
			and _samples == [[1, 120.0, 128.0, last_x, 128.0], [16, 120.0, 128.0, last_x, 128.0]]
			and (_capture.is_empty() or _captured == 1)), "complete")


func _check_chronomancer(tick: int) -> void:
	const PLACED := 117
	var deadline: int = PLACED + [150, 184, 219][_rank]
	var target_tick := deadline if _late else PLACED
	var hit_tick := deadline if _late else PLACED + (6 if _rank == 2 else 12)
	if tick == 1 or (tick == PLACED + 1 and _late):
		var command := PlayerCommand.new(PlayerCommand.MANUAL, 62, 128) if tick == 1 else PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 219)
		if _encounter.submit(SEAT, RunIntent.new(RUN, 1, REALM, SEAT, tick, 1 if tick == 1 else 2, command.action, command)) != RunAuthority.Admission.QUEUED:
			_finish(false, "command")
			return
	if tick == PLACED and not _learn_source(tick):
		_finish(false, "mine acquisition")
		return
	if tick == target_tick:
		var motion := _geometry.displace_circle(TARGET, 0, RealmSweep.Point.new(78, 128), WorldExploration.BLOCKER)
		if motion == null or motion.finish.x != 78 or motion.finish.y != 128:
			_finish(false, "target entry")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "closure")
		return
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient")
		return
	_display.display(view)
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("target") == TARGET and outcome.get("family") == RunicMines.FAMILY and outcome.get("damage"):
			_hits.append(tick)
	var has_original := false
	for at: RealmSweep.Point in view.mines:
		has_original = has_original or (at.x == 62 and at.y == 128)
	if has_original != (tick >= PLACED and tick < hit_tick):
		_finish(false, "first mine lifetime")
		return
	if tick == PLACED or tick == hit_tick:
		var field := false
		for cue: StarterCombat.Cue in view.cues:
			field = field or cue.id == StarterCombatRules.TIME_FRACTURE
		_samples.append([tick, field, has_original])
		if field != (_rank == 2 and tick < 136):
			_finish(false, "Time Fracture")
			return
	if tick == PLACED + 1 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == hit_tick + 1:
		_finish(_hits == [hit_tick] and (_capture.is_empty() or _captured == 1), "complete")


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var result := {"passed": passed, "stage": stage, "family": _family,
		"rank": _rank, "late": _late, "hits": _hits, "samples": _samples}
	if _blast or _span:
		result["hp"] = _blast_hp
	if _span:
		result["targets"] = _tether_hits
	print("C10_DEPLOYED_DURATION ", JSON.stringify(result))
	get_tree().quit(0 if passed else 1)
