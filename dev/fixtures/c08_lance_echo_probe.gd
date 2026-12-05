extends "res://dev/fixtures/c10_lingering_essence_probe.gd"
## Observe settled original and copied lances through the same recipient stream.

const LANCE := SpectralLance.FAMILY
const ECHO := StarterCombat.ECHO_STRIKE
const SECOND := &"second"

var _arm: String
var _floor: WorldExploration
var _launch: Array = []
var _hits: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["pierce", "adaptive", "screen"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_start_display(args[1], "Spectral Lance Echo / " + _arm)


func _prepare(catalog: DefinitionCatalog, slots: Array[StringName]) -> RunPreparation:
	slots[0] = LANCE
	slots[1] = ECHO
	return RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {LANCE: true, ECHO: true})


func _select_rank(queue: RunRewardQueue) -> bool:
	var lance_rank := 5 if _arm == "pierce" else 1
	var echo_rank := 5 if _arm == "adaptive" else (3 if _arm == "pierce" else 1)
	for _attempt: int in 64:
		if queue.rank(LANCE) == lance_rank and queue.rank(ECHO) == echo_rank:
			return true
		var offer := queue.read_offer(queue.earn(0))
		if offer == null:
			return false
		var pick: StringName
		if queue.rank(LANCE) < lance_rank and offer.options.has(LANCE):
			pick = LANCE
		elif queue.rank(ECHO) < echo_rank and offer.options.has(ECHO):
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
	enemy.radius = 2.0
	enemy.sight = 3.0
	enemy.attack_range = 3.0
	enemy.attack_radius = 2.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	var second := RealmSweep.Point.new(62, 238) if _arm == "adaptive" else RealmSweep.Point.new(220, 135)
	return (_encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(170, 128))
		and _encounter.place_enemy(SECOND, enemy, second))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 22:
		if _arm == "adaptive":
			if (not _floor.geometry().commit_circle_pose(TARGET, 0, RealmSweep.Point.new(190, 128))
					or not _floor.geometry().commit_circle_pose(SECOND, 0, RealmSweep.Point.new(62, 228))):
				_finish(false, "adaptive targets")
				return
		if _arm == "screen":
			var wall := RealmOutline.Edge.new()
			wall.first = RealmSweep.Point.new(126, 102)
			wall.last = RealmSweep.Point.new(126, 161)
			if not _floor.geometry().add_segment(&"late-screen", 0, wall, WorldExploration.SEALED_BLOCKER, true):
				_finish(false, "late screen")
				return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "advance")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == LANCE:
			_hits.append([outcome.at, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == SpectralLance.ECHO_CUE and _launch.is_empty():
			_launch = [tick, cue.heading.x, cue.heading.y, cue.radius]
	if not _launch.is_empty() and tick == _launch[0] + 1 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 60:
		_finish(_verdict() and (_capture.is_empty() or _captured == 1), "complete")


func _verdict() -> bool:
	if _hits.is_empty() or _launch.is_empty() or _launch[0] != _hits[0][0] + 24:
		return false
	var at: int = _launch[0]
	match _arm:
		"pierce":
			return _launch == [at, 1.0, 0.0, 6.0] and _hits.size() == 4 and _hp(TARGET) == 16800 and _hp(SECOND) == 16000
		"adaptive":
			return _launch == [at, 0.0, 1.0, 2.0] and _hits.size() == 2 and _hp(TARGET) == 18800 and _hp(SECOND) == 19220
		"screen":
			return _launch == [at, 1.0, 0.0, 2.0] and _hits.size() == 1 and _hp(TARGET) == 18800 and _hp(SECOND) == 20000
	return false


func _hp(id: StringName) -> int:
	return _encounter._kernel.actor_vitals(id).hp.native_at_scale(2)


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var health: Array[int] = []
	if _encounter != null and _encounter._kernel.actor_vitals(SECOND) != null:
		health = [_hp(TARGET), _hp(SECOND)]
	print("C08_LANCE_ECHO ", JSON.stringify({"passed": passed, "stage": stage, "arm": _arm,
		"launch": _launch, "hits": _hits, "hp": health}))
	get_tree().quit(0 if passed else 1)
