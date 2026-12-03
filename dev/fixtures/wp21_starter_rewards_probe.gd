extends "res://dev/fixtures/wp23_solo_entry_probe.gd"
## Drive the native shell through the ordinary, unseeded starter encounter.

const REPLAY_ROSTER := preload("res://src/catalog/starter_roster.tres")
const PLAYER := SoloStarterRun.SEAT
const LANCE := SpectralLance.FAMILY
const FAMILIAR := SketchFamiliar.FAMILY


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var input := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	var start := shell.get_node("%StartSolo") as Button
	input.text = PROFILE_ID
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	_click(start.get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null:
		_fail("start")
		return
	var authority := run.authority
	var front := _foe_at(authority, &"starter/first")
	if front == Vector2.INF or run._reward_button.visible:
		_fail("initial controls")
		return
	_move(run, front - Vector2(43, 0))
	if not await _until(run, func() -> bool: return run._reward_button.visible, 120):
		_fail("ordinary first defeat")
		return
	var offer := authority.reward_offer(PLAYER, 1)
	var queue := authority._seats[PLAYER].powers
	if offer == null or offer.options.size() != 3 or not queue.ranks().is_empty():
		_fail("issued offer")
		return
	var initial_options := offer.options.duplicate()
	_click(run._reward_button.get_global_rect().get_center())
	await _capture("reward.png")
	var later := _button(run._reward_panel, "Choose later")
	if later == null or not later.is_visible_in_tree():
		_fail("reward panel")
		return
	var before := authority.view_for(PLAYER).player.at.y
	_move(run, Vector2(front.x - 43, before - 18))
	var moved := await _until(run, func() -> bool:
		return authority.view_for(PLAYER).player.at.y < before - 5.0, 45)
	if not moved or not run._reward_panel.visible:
		_fail("movement with the panel open")
		return
	_click(later.get_global_rect().get_center())
	if not run._reward_button.visible:
		_fail("dismiss")
		return
	_click(run._reward_button.get_global_rect().get_center())
	await get_tree().process_frame
	var reopened := authority.reward_offer(PLAYER, 1)
	var choice: StringName = initial_options.keys().front()
	for active: StringName in [LANCE, FAMILIAR]:
		if initial_options.has(active):
			choice = active
			break
	var names: Dictionary[StringName, String] = preload("res://src/catalog/starter_roster.tres").display_names
	var card := _button(run._reward_panel, "%s · Rank 1" % names[choice])
	if (reopened == null or reopened.options != initial_options or reopened.earned_at != offer.earned_at
			or card == null or not card.is_visible_in_tree()):
		_fail("reopened offer")
		return
	var selection_tick := authority.next_tick()
	_click(card.get_global_rect().get_center())
	if queue.rank(choice) != 0:
		_fail("choice escaped the tick boundary")
		return
	if not await _until(run, func() -> bool: return authority.next_tick() > selection_tick, 3):
		_fail("selection tick")
		return
	var closed := authority.closed_result()
	var accepted: Dictionary = closed.get("reward_request", {})
	if accepted != {"run": run._setup.run_id, "epoch": run._setup.epoch, "tick": selection_tick,
			"seat": PLAYER, "ordinal": offer.ordinal, "option": choice}:
		_fail("accepted reward receipt")
		return
	print("WP21_REWARD_INPUT ", JSON.stringify({"passed": true, "epoch": accepted["epoch"],
		"tick": str(accepted["tick"]), "seat": accepted["seat"], "ordinal": str(accepted["ordinal"]), "option": choice}))
	var applied := false
	for outcome: Dictionary in closed.outcomes:
		if outcome.has("manual"):
			_fail("card click leaked to the ability")
			return
		if outcome.get("choice") == choice and outcome.get("selection") == RunRewardQueue.Selection.APPLIED:
			applied = true
	if not applied or queue.rank(choice) != 1 or run._reward_panel.visible or run._reward_button.visible:
		_fail("closed selection")
		return
	var rear := _foe_at(authority, &"starter/second")
	if rear == Vector2.INF:
		_fail("remaining combat")
		return
	var used := false
	if choice == LANCE or choice == FAMILIAR:
		used = await _until(run, func() -> bool: return _hit_with(authority, choice), 100)
		if not used:
			_fail("learned power delivery")
			return
	_move(run, rear)
	if not await _until(run, run.opening_encounter_cleared, 225):
		_fail("complete opening encounter")
		return
	var carry: int = authority._progression.carried_xp().native_at_scale(0)
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var passed: bool = _captures_ok and shell._solo == null and carry == 110 and balance == 6
	print("WP21_STARTER_REWARDS ", JSON.stringify({"passed": passed, "options": initial_options,
		"earned_at": offer.earned_at, "choice": choice, "power_hit": used, "movement_with_panel": moved,
		"carry": carry, "balance": balance}))
	get_tree().quit(0 if passed else 1)


func _read_back() -> void:
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold reopen")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var closed := profile.close()
	var passed := balance == 6 and clear and closed
	print("WP21_STARTER_READ ", JSON.stringify({"passed": passed, "balance": balance, "clear": clear}))
	get_tree().quit(0 if passed else 1)


func _until(run: SoloStarterRun, reached: Callable, limit: int) -> bool:
	for attempt: int in limit:
		if reached.call():
			return true
		var view := run.authority.view_for(PLAYER)
		if view == null or view.defeated or not run.authority.fault().is_empty():
			return false
		await get_tree().physics_frame
	return false


func _move(run: SoloStarterRun, point: Vector2) -> void:
	_click(run._stage.to_global(point), MOUSE_BUTTON_RIGHT)


static func _foe_at(authority: StarterEncounter, id: StringName) -> Vector2:
	for fighter: StarterEncounter.Fighter in authority.view_for(PLAYER).others:
		if fighter.id == id:
			return Vector2(fighter.at.x, fighter.at.y)
	return Vector2.INF


static func _hit_with(authority: StarterEncounter, source: StringName) -> bool:
	for outcome: Dictionary in authority.closed_result().outcomes:
		if outcome.get("family") == source and outcome.get("damage", false):
			return true
	return false


static func _button(panel: RunProgressionPanel, label: String) -> Button:
	for child: Node in panel._content.get_children():
		if child is Button and child.text == label:
			return child
	return null


func _fail(stage: String) -> void:
	print("WP21_STARTER_REWARDS ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)


func _write_replay_proof(run: SoloStarterRun, profile: ProfileStore, piercing: int = 0) -> bool:
	var frontier := run.replay_frontier()
	if frontier == null or _capture_dir.is_empty():
		return false
	var mutation := ProfileMutation.new()
	mutation.id = "fixture/replay/" + frontier.run
	mutation.rules = String(SoloStarterRun.RULES)
	mutation.catalog = String(run._catalog.revision)
	mutation.frontier = frontier
	var receipt := profile.commit_confirmed(mutation)
	if receipt.status != ProfileStore.CommitResult.COMMITTED:
		return false
	var file := FileAccess.open(_capture_dir.path_join("replay-run.txt"), FileAccess.WRITE)
	if file == null:
		return false
	file.store_line(frontier.run)
	file.close()
	print("WP21_DISCOVERY_PREFIX ", JSON.stringify({"run": frontier.run, "through": frontier.tick,
		"epoch": frontier.epoch, "digest": ProfileMutation.sha256(frontier.image), "bytes": frontier.image.size(),
		"piercing": piercing, "generation": receipt.generation}))
	return true


func _read_replay_proof(profile: ProfileStore) -> Dictionary:
	var directory := ""
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--capture="):
			directory = option.trim_prefix("--capture=")
	if directory.is_empty():
		return {}
	var run := FileAccess.get_file_as_string(directory.path_join("replay-run.txt")).strip_edges()
	var before := profile.checkpoint()
	var proof := SoloStarterRun.replay_discoveries(profile, REPLAY_ROSTER.compile(), StringName(run))
	if proof.is_empty() or profile.checkpoint() != before:
		return {}
	var saved := profile.verified_frontier(run)
	proof["run"] = run
	proof["through"] = proof["tick"]
	proof["digest"] = ProfileMutation.sha256(saved["image"])
	proof["generation"] = before.generation
	return proof
