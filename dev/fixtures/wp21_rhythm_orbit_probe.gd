extends "res://dev/fixtures/c08_orbit_probe.gd"
## Observe actual paid contacts and the closed discovery in the base orbit fixture.

var _discoveries: Array[Dictionary] = []
var _weapon_ticks: Array[int] = []
var _orbit_ticks: Array[int] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] in ["twin", "covered", "plain"]:
		super._ready()
	else:
		_finish(false, "arguments")


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not is_physics_processing():
		return
	var settled := _encounter.closed_result()
	for outcome: Dictionary in settled.outcomes:
		if outcome.get("target") == TARGET and outcome.get("damage"):
			match outcome.family:
				&"W01": _weapon_ticks.append(outcome.at)
				P01: _orbit_ticks.append(outcome.at)
		var fact: Variant = outcome.get("discovery")
		if fact is Dictionary and fact.get("discovery") == &"W06":
			_discoveries.append(fact)
			if not _capture.is_empty():
				RenderingServer.frame_post_draw.connect(_save_discovery, CONNECT_ONE_SHOT)


func _save_discovery() -> void:
	_captured = (get_viewport().get_texture().get_image().save_png(_capture.path_join("rhythm.png")) == OK
		and _captured)


func _finish(passed: bool, stage: String) -> void:
	var scope := _twin_qualifies() if _mode == "twin" else _discoveries.is_empty()
	passed = passed and scope
	print("WP21_RHYTHM_ORBIT ", JSON.stringify({"passed": passed, "arm": _mode, "stage": stage,
		"weapon": _weapon_ticks, "orbit": _orbit_ticks, "discoveries": _discoveries}))
	super._finish(passed, stage)


func _twin_qualifies() -> bool:
	if _discoveries.size() != 1:
		return false
	var fact := _discoveries[0]
	if fact.owner != SEAT or fact.source_life != 1 or fact.attacks.size() != 4:
		return false
	var weapon: Array[int] = []
	var orbit: Array[int] = []
	for row: Dictionary in fact.attacks:
		if row.target != TARGET or row.target_life != 1:
			return false
		if row.family == P01 and row.contact_tick in _orbit_ticks:
			orbit.append(row.committed)
		elif row.family == &"W01" and row.contact_tick in _weapon_ticks:
			weapon.append(row.committed)
		else:
			return false
	return weapon == [1, 61] and orbit == [1, 61]
