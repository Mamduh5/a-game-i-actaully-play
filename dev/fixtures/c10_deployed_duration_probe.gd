extends "res://dev/fixtures/c10_lingering_essence_probe.gd"
## Exercise the original mine at its exact deadline and the first two paid links.

var _family: StringName
var _late: bool
var _chrono := false
var _queue: RunRewardQueue
var _geometry: RealmGeometry
var _hits: Array[int] = []
var _samples: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	var parts := args[0].split("-")
	if parts.size() != 3 or parts[0] not in ["mine", "link", "chrono"] or parts[1] not in ["0", "1", "2"] or parts[2] not in ["at", "after"]:
		_finish(false, "scenario")
		return
	_chrono = parts[0] == "chrono"
	_family = ArcaneTether.FAMILY if parts[0] == "link" else RunicMines.FAMILY
	_rank = parts[1].to_int()
	_late = parts[2] == "after"
	var name_text := "Runic Mine" if _family == RunicMines.FAMILY else "Arcane Tether"
	_start_display(args[1], "%s / Lingering Essence %d" % [name_text, _rank])


func _prepare(catalog: DefinitionCatalog, slots: Array[StringName]) -> RunPreparation:
	slots[1] = _family
	var hero: StringName = &"H04" if _chrono else &"H01"
	return RunPreparation.select(catalog, hero, &"W01", [&"", &""], slots, {POWER: true, _family: true, hero: true})


func _select_rank(queue: RunRewardQueue) -> bool:
	_queue = queue
	return (_chrono or _learn_source(0)) and super._select_rank(queue)


func _learn_source(tick: int) -> bool:
	for attempt: int in range(20):
		var offer := _queue.read_offer(_queue.earn(tick))
		if offer.options.has(_family):
			return _queue.select(offer.ordinal, _family) == RunRewardQueue.Selection.APPLIED
	return false


func _populate(floor: WorldExploration) -> bool:
	_geometry = floor.geometry()
	return _place_target(RealmSweep.Point.new(170, 128))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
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
	print("C10_DEPLOYED_DURATION ", JSON.stringify({"passed": passed, "stage": stage, "family": _family,
		"rank": _rank, "late": _late, "hits": _hits, "samples": _samples}))
	get_tree().quit(0 if passed else 1)
