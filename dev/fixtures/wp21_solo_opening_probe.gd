extends "res://dev/fixtures/wp23_solo_entry_probe.gd"
## Native solo entry writes the image. A different process rebuilds it.

const ROSTER := preload("res://src/catalog/starter_roster.tres")


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var profile_name := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	var start := shell.get_node("%StartSolo") as Button
	profile_name.text = PROFILE_ID
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._profile == null or not start.is_visible_in_tree() or _capture_dir.is_empty():
		_fail("ordinary profile entry")
		return
	var weapon := shell.get_node("%WeaponChoice") as OptionButton
	weapon.select(1)
	_click(start.get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null:
		_fail("ordinary start")
		return
	var frontier := run.opening_frontier()
	if frontier == null:
		_fail("original opening")
		return
	var store: ProfileStore = shell._profile
	var durable := store.frontier(frontier.run)
	if (durable.is_empty() or durable.image != frontier.image or durable.tick != 0 or durable.epoch != 1
			or store.checkpoint().generation != 1
			or ProfileOrdinarySession.reopen_status(store) != ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE):
		_fail("atomic opening")
		return
	var witness := _witness(run, frontier)
	await _capture("ordinary-opening.png")
	if "accepted-command" in OS.get_cmdline_user_args():
		var accepted := await _exercise_accepted_command(run, frontier)
		if not accepted:
			_fail("accepted movement receipt")
			return
	_click(run._end.get_global_rect().get_center())
	if shell._solo != null or not _captures_ok:
		_fail("ordinary exit")
		return
	witness["generation"] = str(store.checkpoint().generation)
	var file := FileAccess.open(_capture_dir.path_join("opening.json"), FileAccess.WRITE)
	if file == null:
		_fail("opening receipt")
		return
	file.store_line(JSON.stringify(witness))
	file.close()
	print("WP21_SOLO_OPENING ", JSON.stringify({"passed": true, "witness": witness}))
	get_tree().quit()


func _exercise_accepted_command(run: SoloStarterRun, frontier: ProfileMutation.Frontier) -> bool:
	var authority := run.authority
	var before := authority.view_for(SoloStarterRun.SEAT).player.at
	var destination := run._stage.to_global(Vector2(before.x + 48.0, before.y))
	_click(destination, MOUSE_BUTTON_RIGHT)
	for _attempt: int in range(8):
		await get_tree().physics_frame
		var closed := authority.closed_result()
		for facts: Dictionary in closed["accepted"]:
			if facts.get("action") != PlayerCommand.MOVE_TO:
				continue
			var bytes := var_to_bytes(facts)
			var intent := RunIntent.from_receipt(StringName(frontier.run), frontier.epoch, closed["tick"], bytes_to_var(bytes))
			if (intent == null or intent.seat_id != SoloStarterRun.SEAT or intent.realm_id != SoloStarterRun.REALM
					or intent.sequence != authority.movement_acknowledgement(intent.seat_id)
					or var_to_bytes(intent.receipt()) != bytes):
				return false
			await _capture("accepted-command.png")
			print("WP21_ACCEPTED_COMMAND ", JSON.stringify({"action": intent.action, "epoch": str(intent.epoch),
				"tick": str(intent.tick), "sequence": str(intent.sequence), "sha256": ProfileMutation.sha256(bytes)}))
			return true
	return false


func _read_back() -> void:
	var directory := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			directory = arg.trim_prefix("--capture=")
	var expected: Variant = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("opening.json")))
	var profile := ProfileStore.new()
	if not expected is Dictionary or profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold profile")
		return
	var before := profile.checkpoint()
	var restored := SoloStarterRun.rebuild_opening(profile, ROSTER.compile(), StringName(expected["run"]))
	if restored == null:
		_fail("cold opening")
		return
	var frontier := restored.opening_frontier()
	var actual := _witness(restored, frontier)
	actual["generation"] = str(before.generation)
	var passed: bool = (actual == expected and not restored.authority.begin_ordinary_session(profile, frontier)
		and not restored.authority.begin_ordinary_session(profile)
		and not restored.authority.close_tick() and profile.checkpoint() == before
		and ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR)
	restored.free()
	passed = profile.close() and passed
	print("WP21_SOLO_OPENING_COLD ", JSON.stringify({"passed": passed, "witness": actual}))
	get_tree().quit(0 if passed else 1)


static func _witness(run: SoloStarterRun, frontier: ProfileMutation.Frontier) -> Dictionary:
	var bodies: Array[Array] = []
	var ids := [SoloStarterRun.SEAT]
	ids.append_array(SoloStarterRun.OPENING_ENEMIES)
	ids.append_array(SoloStarterRun.FOLLOWUP_ENEMIES)
	for id: StringName in ids:
		var at := run._floor.geometry().circle_center(id, 0)
		bodies.append([id, at.x, at.y])
	var state := [run.authority.checkpoint(), bodies, run._followup_direction]
	return {"run": frontier.run, "image": ProfileMutation.sha256(frontier.image), "tick": str(frontier.tick),
		"state": ProfileMutation.sha256(var_to_bytes(state))}
