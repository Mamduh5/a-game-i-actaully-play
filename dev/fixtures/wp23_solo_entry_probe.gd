extends Node
## Exercise the real application entry and ordinary viewport input.

const SHELL := preload("res://src/app/main.tscn")
const PROFILE_ID := "wp23-solo"
var _capture_dir: String
var _captures_ok := true


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "read-solo" in args:
		_read_back()
		return
	for arg: String in args:
		if arg.begins_with("--capture="):
			_capture_dir = arg.trim_prefix("--capture=")
	_exercise.call_deferred()


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var input := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	var start := shell.get_node("%StartSolo") as Button
	if not input.is_visible_in_tree() or not open.is_visible_in_tree():
		_fail("profile entry")
		return
	input.text = PROFILE_ID
	await _capture("profile.png")
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	if not start.is_visible_in_tree() or shell._profile == null:
		_fail("opened profile")
		return
	await _capture("preparation.png")
	_click(start.get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null:
		_fail("start control")
		return
	var authority := run.authority
	var first_id: StringName = authority.checkpoint().identity.run
	var view := authority.view_for(SoloStarterRun.SEAT)
	var from := view.player.at
	var target: RealmSweep.Point
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == SoloStarterRun.OPENING_ENEMIES[1]:
			target = fighter.at
			break
	if target == null:
		_fail("start view")
		return
	_click(run._stage.to_global(Vector2(target.x, target.y)), MOUSE_BUTTON_RIGHT)
	var maximum_tick := authority.next_tick() + 225
	var warned := false
	while view != null and not run.opening_encounter_cleared() and not view.defeated and authority.next_tick() < maximum_tick:
		await get_tree().physics_frame
		view = authority.view_for(SoloStarterRun.SEAT)
		if view != null and not warned and not view.threats.is_empty():
			warned = true
			await _capture("combat.png")
	var ack := authority.movement_acknowledgement(SoloStarterRun.SEAT)
	if (view == null or not run.opening_encounter_cleared() or not warned or ack < 1 or view.player.at.x <= from.x
			or not _has_opening_earnings(run)):
		print("WP23_SOLO_DIAGNOSTIC ", JSON.stringify({"tick": authority.next_tick(),
			"cleared": run.opening_encounter_cleared(), "warned": warned, "ack": ack,
			"moved": view != null and view.player.at.x > from.x,
			"pending": run._earnings.pending_amount().native_at_scale(0)}))
		_fail("live encounter and earnings")
		return
	await _capture("cleared.png")
	if "advanced-owner" in OS.get_cmdline_user_args() and not await _exercise_advanced_owner(run):
		_fail("frontier advancement and original owner")
		return
	var expected := _expected_return_balance(run)
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var saved: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	if shell._solo != null or not start.is_visible_in_tree() or saved != expected:
		_fail("return and flush")
		return
	await _capture("saved.png")
	var weapon := shell.get_node("%WeaponChoice") as OptionButton
	weapon.select(1)
	_click(start.get_global_rect().get_center())
	var second := shell._solo as SoloStarterRun
	if second == null or second.authority.belongs_to(first_id, 1):
		_fail("next run")
		return
	await _end_second_run(second)
	if shell._solo != null or ProfileOrdinarySession.reopen_status(shell._profile) != ProfileOrdinarySession.ReopenStatus.CLEAR:
		_fail("second run close")
		return
	print("WP23_SOLO_ENTRY ", JSON.stringify({"passed": _captures_ok, "moved": true, "cleared": true,
		"earnings": saved, "separate_run": true, "generation": shell._profile.checkpoint().generation}))
	get_tree().quit(0 if _captures_ok else 1)


func _end_second_run(second: SoloStarterRun) -> void:
	await get_tree().process_frame
	_click(second._end.get_global_rect().get_center())


func _expected_return_balance(_run: SoloStarterRun) -> int:
	return 6


func _has_opening_earnings(run: SoloStarterRun) -> bool:
	return (run._earnings.pending_amount().native_at_scale(0) == 6
		and run._profile.balance(StarterEncounter.COMMON_CURRENCY).sign_value == 0)


func _exercise_advanced_owner(run: SoloStarterRun) -> bool:
	if not DirAccess.dir_exists_absolute(_capture_dir):
		return false
	var store := run._profile
	var setup := run._setup
	var first := store.frontier(String(setup.run_id))
	if first.get("tick") != 0 or store.latest_ordinary_session().id != first.get("operation"):
		return false
	var advanced := ProfileMutation.new()
	advanced.id = "fixture-advanced-owner-frontier"
	advanced.rules = String(setup.rules_revision)
	advanced.catalog = String(setup.catalog_revision)
	advanced.frontier = ProfileMutation.Frontier.new()
	advanced.frontier.run = String(setup.run_id)
	advanced.frontier.epoch = setup.epoch
	advanced.frontier.tick = run.authority.next_tick() - 1
	advanced.frontier.image = PackedByteArray([1, 2, 3])
	if advanced.frontier.tick < 1 or store.commit(advanced).status != ProfileStore.CommitResult.COMMITTED:
		return false
	var checkpoint := store.checkpoint()
	var other := RunAuthority.new()
	if (not other.start(setup, SoloStarterRun.SEAT) or other.begin_ordinary_session(store)
			or not other.settle_orderly_quit() or store.checkpoint() != checkpoint
			or store.latest_ordinary_session().id != first["operation"]):
		return false
	var witness := {"run": advanced.frontier.run, "rules": advanced.rules, "catalog": advanced.catalog,
		"passed": true, "tick": str(advanced.frontier.tick)}
	var file := FileAccess.open(_capture_dir.path_join("advanced-owner.json"), FileAccess.WRITE)
	if file == null:
		return false
	file.store_line(JSON.stringify(witness))
	file.close()
	print("WP21_ADVANCED_OWNER ", JSON.stringify(witness))
	return true


func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


func _capture(name: String) -> void:
	if _capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_captures_ok = get_viewport().get_texture().get_image().save_png(_capture_dir.path_join(name)) == OK and _captures_ok


func _read_back() -> void:
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold reopen")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var generation: int = profile.checkpoint().generation
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var expected_generation := 5
	var owner_preserved := true
	if "advanced-owner" in OS.get_cmdline_user_args():
		expected_generation = 6
		owner_preserved = _read_advanced_owner(profile)
	var saved := profile.close()
	var passed := balance == 6 and generation == expected_generation and clear and saved and owner_preserved
	print("WP23_SOLO_READ ", JSON.stringify({"passed": passed, "balance": balance, "generation": generation, "clear": clear}))
	get_tree().quit(0 if passed else 1)


func _read_advanced_owner(profile: ProfileStore) -> bool:
	var directory := ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--capture="):
			directory = argument.trim_prefix("--capture=")
	if not DirAccess.dir_exists_absolute(directory):
		return false
	var proof: Variant = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("advanced-owner.json")))
	if not proof is Dictionary:
		return false
	var checkpoint := profile.checkpoint()
	var snapshot := profile.frontier(proof["run"])
	var passed: bool = (str(snapshot.get("tick", -1)) == proof["tick"]
		and ProfileOrdinarySession.prepare(profile, proof["run"], proof["rules"], proof["catalog"]) == null
		and profile.checkpoint() == checkpoint)
	print("WP21_ADVANCED_OWNER_READ ", JSON.stringify({"passed": passed, "tick": proof["tick"]}))
	return passed


func _fail(stage: String) -> void:
	print("WP23_SOLO_ENTRY ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
