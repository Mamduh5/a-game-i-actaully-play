extends "res://dev/fixtures/c10_lingering_essence_probe.gd"
## Exercise continuous Bleed, a gap, a weaker target and an unruned weapon.

var _arm: String
var _facts: Array[Dictionary] = []
var _bleed_ticks: Array[int] = []
var _hp_at_boundary: int


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 2 or args[0] not in ["steady", "gap", "light", "unruned"]
			or not DirAccess.dir_exists_absolute(args[1])):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_start_display(args[1], "Enduring Influence · " + _arm)


func _prepare(catalog: DefinitionCatalog, slots: Array[StringName]) -> RunPreparation:
	slots[0] = &""
	var runes: Array[StringName] = [&"", &""]
	if _arm != "unruned":
		runes[0] = &"R01"
	return RunPreparation.select(catalog, &"H01", &"W01", runes, slots, {})


func _populate(_floor: WorldExploration) -> bool:
	var target := WorldEnemy.Rules.new()
	target.faction = &"fixture"
	target.family = &"fixture/target"
	target.hp = Quantity.from_count(149 if _arm == "light" else 500)
	target.damage = Quantity.from_count(1)
	target.radius = 8.0
	target.sight = 10.0
	target.attack_range = 10.0
	target.attack_radius = 8.0
	target.windup_ticks = 1
	target.recovery_ticks = 1
	return _encounter.place_enemy(TARGET, target, RealmSweep.Point.new(120, 128))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if _arm == "gap" and tick in [2, 194]:
		var command := PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 215 if tick == 2 else 128)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1 if tick == 2 else 2, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "movement")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for row: Dictionary in _encounter.closed_result()["outcomes"]:
		var discovery: Variant = row.get("discovery")
		if discovery is Dictionary and discovery.get("discovery") == POWER:
			_facts.append(discovery)
		if row.get("target") == TARGET and row.get("owner") == SEAT and row.get("damage", false):
			match row.get("family"):
				&"W01": _strikes.append(row.at)
				&"R01.bleed": _bleed_ticks.append(row.at)
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient view")
		return
	_display.display(view)
	if tick == 211:
		var target := _encounter._kernel.actor_vitals(TARGET)
		_hp_at_boundary = target.hp.native_at_scale(0)
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save_witness, CONNECT_ONE_SHOT)
	if tick == (222 if _arm == "light" else LAST_TICK):
		var expected: Array[Dictionary] = []
		if _arm == "steady":
			expected.append({"discovery": POWER, "owner": SEAT, "target": TARGET, "target_life": 1, "source_life": 1,
				"began": 1, "verified_at": 211, "elapsed": 210})
		_finish(_facts == expected and _hp_at_boundary > 0 and _valid_strikes()
			and (_capture.is_empty() or _captured == 1), "complete")


func _valid_strikes() -> bool:
	if _arm == "gap":
		return (_strikes.size() >= 2 and _strikes[0] == 1 and _strikes[1] > 181 and 181 in _bleed_ticks)
	if _arm == "light":
		return _strikes == [1, 61, 121, 181] and not _bleed_ticks.is_empty()
	return _strikes == [1, 61, 121, 181, 241] and (_bleed_ticks.is_empty() == (_arm == "unruned"))


func _save_witness() -> void:
	_captured = int(get_viewport().get_texture().get_image().save_png(_capture.path_join("enduring-211.png")) == OK)


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("WP21_ENDURING_INFLUENCE ", JSON.stringify({"passed": passed, "stage": stage,
		"arm": _arm, "facts": _facts, "weapon": _strikes, "bleed": _bleed_ticks, "hp_at_boundary": _hp_at_boundary}))
	get_tree().quit(0 if passed else 1)
