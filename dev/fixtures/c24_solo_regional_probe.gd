extends "res://dev/fixtures/c24_solo_supply_probe.gd"
## Open the normal generated run and deliberately attack its nearby regional prop.

const ROOTS := &"regional/wilds_tangled_roots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "read" and args[1].is_valid_int():
		_read_back(args[1].to_int())
	elif args.size() == 1 and DirAccess.dir_exists_absolute(args[0]):
		_capture_dir = args[0]
		_exercise_regional.call_deferred()
	else:
		_fail("regional arguments")


func _exercise_regional() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE
	var open: Button = shell.get_node("%OpenProfile")
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	var start: Button = shell.get_node("%StartSolo")
	if shell._profile == null or not start.is_visible_in_tree():
		_fail("regional profile")
		return
	_click(start.get_global_rect().get_center())
	var run: SoloStarterRun = shell._solo
	if run == null:
		_fail("regional opening")
		return
	var authority := run.authority
	var geometry := run._floor.geometry()
	var view := authority.view_for(SoloStarterRun.SEAT)
	var roots := geometry.circle_center(ROOTS, 0)
	if roots == null or not _has_cue(view, WorldObjectField.OBJECT_CUE, roots):
		_fail("visible roots")
		return
	var placements := 0
	for anchor: StringName in WorldTopology.ANCHORS:
		for variant: StringName in SoloStarterRun.REGIONAL_OBJECTS[anchor]:
			var placed := geometry.circle_center(StringName("regional/%s" % variant), 0)
			if placed == null or run._floor.module_at(placed) != anchor:
				_fail("regional anchor")
				return
			placements += 1
	run.set_physics_process(false)
	await _capture("roots-intact.png")
	run.set_physics_process(true)
	var at := Vector2(roots.x, roots.y)
	var player := Vector2(view.player.at.x, view.player.at.y)
	var reach: float = authority._seats[SoloStarterRun.SEAT].combat.weapon_target_reach()
	if player.distance_to(at) > reach:
		_click(run._stage.to_global(at + (player - at).normalized() * (reach - 4.0)), MOUSE_BUTTON_RIGHT)
	_select(run._stage.to_global(at))
	var paid_tick := 0
	var broken_tick := 0
	for step: int in 180:
		await get_tree().physics_frame
		var closed := authority.closed_result()
		for outcome: Dictionary in closed.get("outcomes", []):
			if outcome.get("weapon") == &"W01":
				paid_tick = closed["tick"]
		if geometry.circle_center(ROOTS, 0) == null:
			broken_tick = closed["tick"]
			break
	view = authority.view_for(SoloStarterRun.SEAT)
	if paid_tick <= 0 or broken_tick != paid_tick or _has_cue(view, WorldObjectField.OBJECT_CUE, roots):
		_fail("regional paid contact")
		return
	await _capture("roots-broken.png")
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var passed := (_captures_ok and shell._solo == null and balance == 0
		and ProfileOrdinarySession.reopen_status(shell._profile) == ProfileOrdinarySession.ReopenStatus.CLEAR)
	print("C24_SOLO_REGIONAL ", JSON.stringify({
		"passed": passed, "placements": placements, "paid_tick": paid_tick, "broken_tick": broken_tick,
		"balance": balance,
	}))
	get_tree().quit(0 if passed else 1)
