extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Learn Echo Strike from the opening encounter through the normal solo application.

const ECHO := StarterCombat.ECHO_STRIKE
const REAR := &"starter/second"
const MAX_OPENINGS := 16


func _exercise() -> void:
	var use_echo := "defer" not in OS.get_cmdline_user_args()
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
	if shell._profile == null or not await _prepare_echo(shell):
		_fail("prepare Echo Strike")
		return
	var run: SoloStarterRun
	var offer: RunRewardQueue.Offer
	var attempts: Array[Array] = []
	for _attempt: int in MAX_OPENINGS:
		_click(start.get_global_rect().get_center())
		run = shell._solo as SoloStarterRun
		if run == null:
			_fail("start solo")
			return
		var front := _foe_at(run.authority, &"starter/first")
		if front == Vector2.INF or run._reward_button.visible:
			_fail("opening controls")
			return
		_move(run, front - Vector2(43, 0))
		if not await _until(run, func() -> bool: return run._reward_button.visible, 150):
			_fail("earn a real offer")
			return
		offer = run.authority.reward_offer(PLAYER, 1)
		if offer == null or not run.authority._seats[PLAYER].powers.ranks().is_empty():
			_fail("first reward")
			return
		attempts.append([str(run._setup.seed), offer.options.keys()])
		if offer.options.get(ECHO, 0) == 1:
			break
		if not await _finish_run(shell, run):
			_fail("settle an opening without the Echo offer")
			return
		run = null
	if run == null:
		_fail("Echo offer absent across ordinary openings")
		return
	_click(run._reward_button.get_global_rect().get_center())
	await get_tree().process_frame
	var card := _button(run._reward_panel, "Echo Strike · Rank 1")
	if card == null or not card.is_visible_in_tree():
		_fail("Echo reward card")
		return
	await _capture("earned-echo.png")
	var selection_tick := -1
	if use_echo:
		selection_tick = run.authority.next_tick()
		if not await _learn_from_card(run, card, offer, selection_tick):
			_fail("closed Echo selection")
			return
	else:
		var later := _button(run._reward_panel, "Choose later")
		if later == null:
			_fail("defer reward")
			return
		_click(later.get_global_rect().get_center())
		if run._reward_panel.visible or run.authority._seats[PLAYER].powers.rank(ECHO) != 0:
			_fail("deferred Echo rank")
			return
	var combat := await _fight_rear(run, use_echo)
	if combat.is_empty() or not await _finish_run(shell, run):
		_fail("ordinary Sword copy or settlement")
		return
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var expected := (attempts.size() - 1) * 3 + 6
	var passed := _captures_ok and balance == expected
	print("C08_ECHO_ACQUIRED ", JSON.stringify({"passed": passed, "learned": use_echo,
		"earned_at": offer.earned_at, "selection": selection_tick, "attempts": attempts,
		"combat": combat, "balance": balance}))
	get_tree().quit(0 if passed else 1)


func _prepare_echo(shell: Control) -> bool:
	var choose := shell.get_node("%ChooseCandidates") as Button
	if not choose.is_visible_in_tree():
		return false
	_click(choose.get_global_rect().get_center())
	await get_tree().process_frame
	var editor := shell.get_node("CandidateEditor") as RunProgressionPanel
	var picker := editor._candidates[0]
	for option: int in range(1, picker.item_count):
		if picker.get_item_metadata(option) == ECHO and not picker.is_item_disabled(option):
			picker.select(option)
			picker.item_selected.emit(option)
			await _capture("prepared-echo.png")
			var apply := editor.find_child("ApplyCandidates", true, false) as Button
			if apply == null or not apply.is_visible_in_tree():
				return false
			_click(apply.get_global_rect().get_center())
			await get_tree().process_frame
			return not editor.visible and shell._candidate_pool[0] == ECHO
	return false


func _learn_from_card(run: SoloStarterRun, card: Button, offer: RunRewardQueue.Offer, tick: int) -> bool:
	var authority := run.authority
	var queue := authority._seats[PLAYER].powers
	_click(card.get_global_rect().get_center())
	if queue.rank(ECHO) != 0 or not await _until(run, func() -> bool: return authority.next_tick() > tick, 3):
		return false
	var receipt: Dictionary = authority.closed_result().get("reward_request", {})
	return (queue.rank(ECHO) == 1 and receipt == {"run": run._setup.run_id, "epoch": run._setup.epoch,
		"tick": tick, "seat": PLAYER, "ordinal": offer.ordinal, "option": ECHO})


func _fight_rear(run: SoloStarterRun, use_echo: bool) -> Dictionary:
	var authority := run.authority
	var rear := _foe_at(authority, REAR)
	if rear == Vector2.INF or _hit_with(authority, ECHO):
		return {}
	_move(run, rear)
	var hits: Array[Array] = []
	var seen_copy := false
	for _attempt: int in 240:
		await get_tree().physics_frame
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			return {}
		var echo_now := false
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == StarterCombat.ECHO_SWORD and cue.impact == view.tick:
				echo_now = true
		for outcome: Dictionary in authority.closed_result().outcomes:
			if outcome.get("target") != REAR or outcome.get("family") != &"W01" or not outcome.get("damage", false):
				continue
			var after: int = authority._kernel.actor_vitals(REAR).hp.native_at_scale(0)
			hits.append([outcome.at, after, echo_now])
		if echo_now:
			if seen_copy or not use_echo or hits.size() != 2:
				return {}
			var delay: int = hits[1][0] - hits[0][0]
			if hits[1][1] != 10 or delay != StarterCombat.ECHO_DELAY:
				return {}
			seen_copy = true
			await _capture("sword-echo.png")
		if run.opening_encounter_cleared():
			var expected_hp := [20, 10, 0] if use_echo else [20, 0]
			if (seen_copy != use_echo or hits.map(func(hit: Array) -> int: return hit[1]) != expected_hp
					or hits[-1][0] - hits[0][0] != 60):
				return {}
			return {"hp": expected_hp, "copy": seen_copy,
				"relative_ticks": hits.map(func(hit: Array) -> int: return hit[0] - hits[0][0])}
	return {}


func _finish_run(shell: Control, run: SoloStarterRun) -> bool:
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	return shell._solo == null


func _read_back() -> void:
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold reopen")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := clear and profile.close()
	print("C08_ECHO_COLD ", JSON.stringify({"passed": passed, "balance": balance}))
	get_tree().quit(0 if passed else 1)


func _fail(stage: String) -> void:
	print("C08_ECHO_ACQUIRED ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
