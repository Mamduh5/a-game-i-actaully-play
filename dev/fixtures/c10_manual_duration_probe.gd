extends "res://dev/fixtures/c10_lingering_essence_probe.gd"
## Stage a target after the base duration. Read the result through the guest view.

var _geometry: RealmGeometry
var _field := false
var _late := false
var _ends: int
var _first_hit: int
var _after_hit: String
var _cooldown_ready: int


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	var parts := args[0].split("-")
	if parts.size() != 3 or parts[0] not in ["field", "blood"] or parts[1] not in ["0", "1", "2"] or parts[2] not in ["early", "late"]:
		_finish(false, "scenario")
		return
	_field = parts[0] == "field"
	_rank = parts[1].to_int()
	_late = parts[2] == "late"
	var ability := "Time Fracture" if _field else "Crimson Empowerment"
	_start_display(args[1], "%s / Lingering Essence %d" % [ability, _rank])


func _prepare(catalog: DefinitionCatalog, slots: Array[StringName]) -> RunPreparation:
	var hero: StringName = &"H04" if _field else &"H07"
	var weapon: StringName = &"W03" if _field else &"W01"
	return RunPreparation.select(catalog, hero, weapon, [&"", &""], slots, {POWER: true, hero: true})


func _populate(floor: WorldExploration) -> bool:
	_geometry = floor.geometry()
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(92, 137)
	wall.last = RealmSweep.Point.new(92, 208)
	return (_geometry.add_segment(&"screen", 0, wall, WorldExploration.SEALED_BLOCKER, true)
		and _place_target(RealmSweep.Point.new(170, 197)))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 1:
		var cast := PlayerCommand.new(PlayerCommand.MANUAL, 120, 128)
		if _encounter.submit(SEAT, RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, cast.action, cast)) != RunAuthority.Admission.QUEUED:
			_finish(false, "cast")
			return
	var arrival := (117 if _late else 97) if _field else (237 if _late else 207)
	if tick == arrival:
		var motion := _geometry.displace_circle(TARGET, 0, RealmSweep.Point.new(120, 128), WorldExploration.BLOCKER)
		if motion == null or motion.finish.x != 120 or motion.finish.y != 128:
			_finish(false, "target movement")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "closure")
		return
	var view := _read_view(tick)
	if view == null:
		_finish(false, "scope")
		return
	_display.display(view)
	var duration: int = [90, 112, 135][_rank] if _field else [180, 225, 270][_rank]
	var ability := StarterCombatRules.TIME_FRACTURE if _field else StarterCombatRules.CRIMSON_OFFERING
	var seen := false
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == ability:
			_ends = cue.ends
			seen = true
	if seen != (tick < 1 + duration) or _ends != 1 + duration or view.player.hp.native_at_scale(0) != (100 if _field else 75):
		_finish(false, "duration or payment")
		return
	var weapon: StringName = &"W03" if _field else &"W01"
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if _first_hit == 0 and outcome.get("target") == TARGET and outcome.get("family") == weapon and outcome.get("damage"):
			_first_hit = tick
			_after_hit = str(view.others[0].hp.native_at_scale(0))
	if view.manual_ready and _cooldown_ready == 0:
		_cooldown_ready = tick
	if not _capture.is_empty() and tick == arrival + 1:
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == (241 if _field else 361):
		var active := _rank == 2 or (_rank == 1 and not _late)
		var impact := arrival + (12 if active else 24) if _field else arrival
		var hp := "176" if _field else ("173" if active else "178")
		var passed := _first_hit == impact and _after_hit == hp and _cooldown_ready == tick - 1
		_finish(passed and (_capture.is_empty() or _captured == 1), "complete")


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C10_MANUAL_DURATION ", JSON.stringify({"passed": passed, "stage": stage, "rank": _rank,
		"field": _field, "late": _late, "end": _ends, "first_hit": _first_hit,
		"target_hp": _after_hit, "ready_for_next_tick": _cooldown_ready}))
	get_tree().quit(0 if passed else 1)
