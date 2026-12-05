extends "res://dev/fixtures/c10_lingering_essence_probe.gd"
## Observe ordinary mine placements and settled copies through the recipient view.

const ECHO := StarterCombat.ECHO_STRIKE
const MINE := RunicMines.FAMILY
const EDGE := StarterCombatRules.SPATIAL_REACH
const NEWCOMER := &"newcomer"

var _arm: String
var _floor: WorldExploration
var _powers: RunRewardQueue
var _blasts: Array[Array] = []
var _copies: Array[Array] = []
var _samples: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["twin", "charged", "late-rank"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_start_display(args[1], "Runic Mine Echo / " + _arm)


func _prepare(catalog: DefinitionCatalog, slots: Array[StringName]) -> RunPreparation:
	slots[0] = MINE
	slots[1] = ECHO
	if _arm == "charged":
		slots[2] = EDGE
	return RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots,
		{MINE: true, ECHO: true, EDGE: _arm == "charged"})


func _select_rank(queue: RunRewardQueue) -> bool:
	_powers = queue
	var mine_rank := 5 if _arm == "charged" else (3 if _arm == "twin" else 1)
	return (_learn_power(MINE, mine_rank, 0) and (_arm == "late-rank" or _learn_power(ECHO, 3, 0))
		and (_arm != "charged" or _learn_power(EDGE, 5, 0)))


func _learn_power(power: StringName, rank: int, tick: int) -> bool:
	for _attempt: int in 64:
		if _powers.rank(power) == rank:
			return true
		var offer := _powers.read_offer(_powers.earn(tick))
		if offer == null:
			return false
		if offer.options.has(power) and _powers.select(offer.ordinal, power) != RunRewardQueue.Selection.APPLIED:
			return false
	return _powers.rank(power) == rank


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
	return (_encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(170, 128))
		and _encounter.place_enemy(NEWCOMER, enemy, RealmSweep.Point.new(202, 128)))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	var triggered := 34 if _arm == "charged" else 13
	if tick == 2:
		if not _encounter._kernel.set_player_control(SEAT, 1, false):
			_finish(false, "control")
			return
		var rank := 5 if _arm != "twin" else 3
		if not _learn_power(ECHO, rank, tick):
			_finish(false, "late rank")
			return
	if tick == triggered:
		var trigger_x := 62 if _arm == "late-rank" else 46
		if not _move(TARGET, trigger_x, 128) or (_arm == "twin" and not _move(NEWCOMER, 78, 128)):
			_finish(false, "trigger entry")
			return
	if tick == triggered + 1 and _arm == "charged":
		if not _move(TARGET, 170, 128) or not _move(NEWCOMER, 46, 168):
			_finish(false, "replay occupants")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "advance")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == MINE:
			_blasts.append([outcome.at, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.ECHO_MINE and cue.impact == tick:
			_copies.append([tick, cue.position.x, cue.position.y, cue.reach])
	if tick in [1, triggered, triggered + 24]:
		_samples.append([tick, view.mines.size(), _hp(TARGET), _hp(NEWCOMER)])
	if not _capture.is_empty() and tick == triggered + 25:
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == triggered + 26:
		_finish(_verdict() and (_capture.is_empty() or _captured == 1), "complete")


func _verdict() -> bool:
	match _arm:
		"twin":
			return (_copies == [[37, 46.0, 128.0, 36.0], [37, 78.0, 128.0, 36.0]]
				and _samples.back() == [37, 0, 13400, 13400] and _blasts.size() == 8)
		"charged":
			return (_copies == [[58, 46.0, 128.0, 46.8]]
				and _samples.back() == [58, 1, 15500, 16625] and _blasts == [[34, "target"], [58, "newcomer"]])
		"late-rank":
			return _copies.is_empty() and _samples.back() == [37, 0, 18400, 20000] and _blasts == [[13, "target"]]
	return false


func _move(id: StringName, x: int, y: int) -> bool:
	return _floor.geometry().commit_circle_pose(id, 0, RealmSweep.Point.new(x, y))


func _hp(id: StringName) -> int:
	return _encounter._kernel.actor_vitals(id).hp.native_at_scale(2)


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C08_MINE_ECHO ", JSON.stringify({"passed": passed, "stage": stage, "arm": _arm,
		"hits": _blasts, "copies": _copies, "samples": _samples}))
	get_tree().quit(0 if passed else 1)
