extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Exercise solo terminal display after a controlled final-arena result.

const TerminalProbe := preload("res://dev/fixtures/wp23_terminal_victory_probe.gd")
const CREATOR := &"fixture/creator"


func _exercise() -> void:
	var shell := await _open_test_shell()
	_click(shell.get_node("%StartSolo").get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null or not await _until(run, func() -> bool: return run.authority.next_tick() >= 6, 90):
		_fail("open the ordinary solo application")
		return
	var profile: ProfileStore = shell._profile
	var authority := run.authority
	var gate := run._floor.module_center(WorldTopology.GATEWAY)
	var entry_tick := RunParty.COLLAPSE_TICK
	if (not run._floor.geometry().commit_circle_pose(PLAYER, 0, gate)
			or not TerminalProbe._stage_collapse(authority, entry_tick - 1)):
		_fail("stage the authored gateway clock and approach")
		return
	run._sequence += 1
	var command := PlayerCommand.new(PlayerCommand.INTERACT, gate.x, gate.y)
	var id := run._setup.run_id
	var intent := RunIntent.new(id, 1, WorldTopology.OVERWORLD, PLAYER, entry_tick, run._sequence,
		command.action, command)
	if (authority.submit(PLAYER, intent) != RunAuthority.Admission.QUEUED or not await _until(run,
			func() -> bool: return run._active_realm == RunSetup.FINAL_REALM, 90)):
		_fail("enter through the final gateway")
		return
	if not await _until(run, func() -> bool:
		var preparation := authority.arena_preparation(authority._progression)
		return preparation != null and preparation.remaining_ticks == 0, RunAuthority.ARENA_PREPARATION_TICKS + 40):
		_fail("play the complete preparation interval")
		return
	var defeat := "defeat" in OS.get_cmdline_user_args()
	var verdict := "Defeated" if defeat else "Victory"
	if run._finished or run._status.text.contains(verdict):
		_fail("preparation remains active before the terminal hit")
		return
	var arena := authority._geometry
	var tick := authority.next_tick()
	var ordinary: int = profile.balance(ProfileShop.COMMON).native_at_scale(0)
	if (not TerminalProbe._spawn(authority, arena, CREATOR, 155, 5)
			or not authority.configure_creator_victory(CREATOR, profile, Quantity.from_count(70),
				Quantity.from_count(5), ProfileShop.COMMON, Quantity.from_count(100))):
		_fail("arm the controlled Creator")
		return
	var reward := &""
	if not defeat:
		var progression := authority._progression
		if progression.grant_xp(&"fixture/terminal-earned-xp", PartyProgression.xp_to_next(1),
				tick) != PartyProgression.Award.APPLIED:
			_fail("earn a reward after arming the Creator")
			return
		var offer := authority.reward_offer(PLAYER, 1)
		if offer == null or offer.options.is_empty():
			_fail("offer an ordinary level reward")
			return
		var choices: Array[StringName] = offer.options.keys()
		choices.sort()
		reward = choices.front()
		if not authority.request_local_reward(PLAYER, offer.ordinal, reward):
			_fail("choose the final applied build reward")
			return
	if not TerminalProbe._strike(authority._kernel, arena, CREATOR if defeat else PLAYER,
			PLAYER if defeat else CREATOR, tick):
		_fail("arm and resolve the controlled Creator")
		return
	if not await _until(run, func() -> bool: return authority.next_tick() > tick, 60):
		_fail("publish the settled terminal tick")
		return
	var terminal := CombatKernel.Terminal.DEFEAT if defeat else CombatKernel.Terminal.VICTORY
	var view := authority.view_for(PLAYER)
	var common: int = profile.balance(ProfileShop.COMMON).native_at_scale(0)
	var rare: int = profile.balance(ProfileShop.RARE).native_at_scale(0)
	var receipt := profile.lookup(RunVictoryPayout.receipt_id(String(id)))
	var context := RunVictoryPayout.solo_victory_context(profile, String(id))
	var status := ProfileOrdinarySession.reopen_status(profile)
	if (view == null or view.terminal != terminal or view.tick != tick or view.epoch != 2
			or status != ProfileOrdinarySession.ReopenStatus.CLEAR or common != ordinary + (0 if defeat else 170)
			or rare != (0 if defeat else 5) or receipt.status != (
				ProfileStore.CommitResult.MISSING if defeat else ProfileStore.CommitResult.COMMITTED)):
		_fail("confirm exact terminal settlement before reading the display")
		return
	for step: int in 12:
		await get_tree().physics_frame
	var displayed := (run._finished and run._status.text.contains("\n" + verdict)
		and run._end.text == "Return to preparation" and not run._reward_button.visible and not run._reward_panel.visible)
	print("WP23_SOLO_TERMINAL_VIEW ", JSON.stringify({"run": id, "tick": tick, "epoch": 2, "verdict": verdict,
		"common": common, "rare": rare, "receipt": receipt.id, "displayed": displayed, "status": run._status.text,
		"reward": reward, "context": context}))
	if not displayed or authority.next_tick() != tick + 1:
		_fail("keep the match result visible on later frames")
		return
	await _capture("solo-terminal.png")
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var passed: bool = shell._solo == null and shell.get_node("Layout").visible and _captures_ok
	print("WP23_SOLO_TERMINAL_RETURN ", JSON.stringify({"passed": passed, "run": id}))
	get_tree().quit(0 if passed else 1)


func _read_back() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [5, 6]:
		_fail("cold terminal reader arguments")
		return
	if args.size() == 6:
		_capture_dir = args[5].trim_prefix("--capture=")
	await get_tree().process_frame
	var shell := await _open_test_shell()
	var store: ProfileStore = shell._profile
	if store == null:
		_fail("cold terminal profile")
		return
	var id := args[1]
	var tick := args[2].to_int()
	var victory := args[3] == "Victory"
	var common: int = store.balance(ProfileShop.COMMON).native_at_scale(0)
	var rare: int = store.balance(ProfileShop.RARE).native_at_scale(0)
	var frontier := store.verified_frontier(id)
	var receipt := store.lookup(RunVictoryPayout.receipt_id(id))
	var context := RunVictoryPayout.solo_victory_context(store, id)
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := clear and common == args[4].to_int()
	if victory:
		passed = (passed and receipt.status == ProfileStore.CommitResult.COMMITTED
			and frontier.get("operation") == receipt.id and frontier.get("tick") == tick and rare == 5)
	else:
		passed = passed and receipt.status == ProfileStore.CommitResult.MISSING and rare == 0
	var before := store.checkpoint()
	var records := await _inspect_cold_codex(shell, context)
	var unchanged := before == store.checkpoint()
	passed = passed and records["passed"] and unchanged
	print("WP23_SOLO_TERMINAL_COLD ", JSON.stringify({"passed": passed, "run": id, "common": common,
		"rare": rare, "clear": clear, "frontier": frontier.get("tick"), "context": context}))
	records["unchanged"] = unchanged
	print("WP21_SOLO_CODEX_RECORD ", JSON.stringify(records))
	shell.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if passed and _captures_ok and store.open_connection_id() == 0 else 1)


func _open_test_shell() -> Control:
	var shell := SHELL.instantiate() as Control
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE_ID
	_click(shell.get_node("%OpenProfile").get_global_rect().get_center())
	await get_tree().process_frame
	return shell


func _inspect_cold_codex(shell: Control, context: Dictionary) -> Dictionary:
	_click(shell.get_node("%OpenCodex").get_global_rect().get_center())
	await get_tree().process_frame
	var panel: ProfileCodexPanel = shell.get_node("ProfileCodex")
	if not panel.visible:
		return {"passed": false}
	var tab := panel._tabs.get_tab_rect(panel._record_tab)
	_click(panel._tabs.get_global_transform() * tab.get_center())
	await get_tree().process_frame
	var first_victory: bool = panel.get_node("Content/Header/Title").text == "Codex · First victory earned"
	var passed := panel._tabs.current_tab == panel._record_tab and first_victory == (not context.is_empty())
	if context.is_empty():
		passed = passed and panel._entries.item_count == 0 and panel._title.text == "No victory records yet."
	else:
		var names := REPLAY_ROSTER.display_names
		var power: Array = context["powers"][0]
		passed = (passed and panel._entries.item_count == 1
			and panel._title.text == "%s · %s" % [names[context["hero"]], names[context["weapon"]]]
			and panel._status.text == "Solo victory · Normal Mode · Level %d" % context["level"]
			and panel._requirements.text == "World time · 25:00\nFinal arena time · 0:10\n%s · Rank 1" % names[power[0]])
	var observed := {"count": panel._entries.item_count, "title": panel._title.text,
		"status": panel._status.text, "details": panel._requirements.text, "first_victory": first_victory}
	await _capture("solo-codex-record.png")
	_click(panel._back.get_global_rect().get_center())
	await get_tree().process_frame
	observed["passed"] = passed and not panel.visible and shell.get_node("Layout").visible
	return observed
