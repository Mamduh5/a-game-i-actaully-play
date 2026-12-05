extends "res://dev/fixtures/c08_lance_echo_probe.gd"
## Observe a paid Ink Dart volley and its separately replicated copy.


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["pierce", "adaptive", "screen"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_start_display(args[1], "Sketch Familiar Echo / " + _arm)


func _prepare(catalog: DefinitionCatalog, slots: Array[StringName]) -> RunPreparation:
	slots[0] = SketchFamiliar.FAMILY
	slots[1] = ECHO
	return RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots,
		{SketchFamiliar.FAMILY: true, ECHO: true})


func _select_rank(queue: RunRewardQueue) -> bool:
	var paid := 5 if _arm == "pierce" else 1
	var copied := 5 if _arm == "adaptive" else (3 if _arm == "pierce" else 1)
	for _attempt: int in 64:
		if queue.rank(SketchFamiliar.FAMILY) == paid and queue.rank(ECHO) == copied:
			return true
		var offer := queue.read_offer(queue.earn(0))
		if offer == null:
			return false
		var pick: StringName
		if queue.rank(SketchFamiliar.FAMILY) < paid and offer.options.has(SketchFamiliar.FAMILY):
			pick = SketchFamiliar.FAMILY
		elif queue.rank(ECHO) < copied and offer.options.has(ECHO):
			pick = ECHO
		if not pick.is_empty() and queue.select(offer.ordinal, pick) != RunRewardQueue.Selection.APPLIED:
			return false
	return false


func _populate(floor: WorldExploration) -> bool:
	_floor = floor
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/target"
	enemy.hp = Quantity.from_count(200)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 9.0
	enemy.sight = 3.0
	enemy.attack_range = 3.0
	enemy.attack_radius = 2.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	var other := RealmSweep.Point.new(59, 238) if _arm == "adaptive" else RealmSweep.Point.new(171, 128)
	return (_encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(145, 128))
		and _encounter.place_enemy(SECOND, enemy, other))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 22:
		if _arm == "adaptive":
			if (not _floor.geometry().commit_circle_pose(TARGET, 0, RealmSweep.Point.new(190, 128))
					or not _floor.geometry().commit_circle_pose(SECOND, 0, RealmSweep.Point.new(59, 228))):
				_finish(false, "adaptive targets")
				return
		if _arm == "screen":
			var wall := RealmOutline.Edge.new()
			wall.first = RealmSweep.Point.new(108, 102)
			wall.last = RealmSweep.Point.new(108, 161)
			if not _floor.geometry().add_segment(&"late-screen", 0, wall, WorldExploration.SEALED_BLOCKER, true):
				_finish(false, "late screen")
				return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "advance")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == SketchFamiliar.FAMILY:
			_hits.append([outcome.at, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient")
		return
	_display.display(view)
	var volley: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == SketchFamiliar.ECHO_CUE:
			volley.append([cue.heading.x, cue.heading.y, cue.radius])
	if _launch.is_empty() and not volley.is_empty():
		_launch = [tick, volley, view.familiars.size()]
	if not _launch.is_empty() and tick == _launch[0] + 1 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 58:
		_finish(_verdict() and (_capture.is_empty() or _captured == 1), "complete")


func _verdict() -> bool:
	if _hits.is_empty() or _launch.is_empty() or _launch[0] != _hits[0][0] + 24 or _launch[2] != 1:
		return false
	var directions: Array[Array] = _launch[1]
	match _arm:
		"pierce":
			return (directions.size() == 2 and directions[0][1] == -directions[1][1] and directions[0][1] < 0.0
				and _hits.size() == 8 and _hp(TARGET) == 16160 and _hp(SECOND) == 16160)
		"adaptive":
			return directions == [[0.0, 1.0, 1.0]] and _hits.size() == 2 and _hp(TARGET) == 19200 and _hp(SECOND) == 19480
		"screen":
			return directions == [[1.0, 0.0, 1.0]] and _hits.size() == 1 and _hp(TARGET) == 19200 and _hp(SECOND) == 20000
	return false


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var health: Array[int] = []
	if _encounter != null and _encounter._kernel.actor_vitals(SECOND) != null:
		health = [_hp(TARGET), _hp(SECOND)]
	print("C08_FAMILIAR_ECHO ", JSON.stringify({"passed": passed, "stage": stage, "arm": _arm,
		"launch": _launch, "hits": _hits, "hp": health}))
	get_tree().quit(0 if passed else 1)
