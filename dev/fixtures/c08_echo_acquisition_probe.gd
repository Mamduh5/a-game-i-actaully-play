extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Learn Echo Strike from the opening encounter through the normal solo application.

const ECHO := StarterCombat.ECHO_STRIKE
const REAR := &"starter/second"
const MAX_OPENINGS := 16


func _exercise() -> void:
	var learn := "defer" not in OS.get_cmdline_user_args()
	var power := _reward_power()
	var label: String = REPLAY_ROSTER.display_names[power]
	var marker := _reward_marker()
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
	if shell._profile == null or not await _prepare_power(shell, power):
		_fail("prepare " + label)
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
		print(marker + "_OPENING ", JSON.stringify(attempts.back()))
		if offer.options.get(power, 0) == 1:
			break
		if not await _finish_run(shell, run):
			_fail("settle an opening without the Echo offer")
			return
		run = null
	if run == null:
		_fail(label + " offer absent across ordinary openings")
		return
	_click(run._reward_button.get_global_rect().get_center())
	await get_tree().process_frame
	var card := _button(run._reward_panel, "%s · Rank 1" % label)
	if card == null or not card.is_visible_in_tree():
		_fail(label + " reward card")
		return
	await _capture("earned-%s.png" % _reward_slug())
	var selection_tick := -1
	if learn:
		selection_tick = run.authority.next_tick()
		if not await _learn_from_card(run, card, offer, selection_tick, power):
			_fail("closed selection for " + label)
			return
	else:
		var later := _button(run._reward_panel, "Choose later")
		if later == null:
			_fail("defer reward")
			return
		_click(later.get_global_rect().get_center())
		if run._reward_panel.visible or run.authority._seats[PLAYER].powers.rank(power) != 0:
			_fail("deferred rank for " + label)
			return
	var combat := await _fight_rear(run, learn)
	if combat.is_empty():
		_fail("ordinary delivery for " + label)
		return
	if not await _finish_run(shell, run):
		_fail("orderly settlement")
		return
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var expected := (attempts.size() - 1) * 3 + 6
	var passed := _captures_ok and balance == expected
	print(marker + "_ACQUIRED ", JSON.stringify({"passed": passed, "learned": learn,
		"earned_at": offer.earned_at, "selection": selection_tick, "attempts": attempts,
		"combat": combat, "balance": balance}))
	get_tree().quit(0 if passed else 1)


func _reward_power() -> StringName:
	return ECHO


func _reward_slug() -> String:
	return "echo"


func _reward_marker() -> String:
	return "C08_" + _reward_slug().to_upper()


func _prepare_power(shell: Control, power: StringName) -> bool:
	var choose := shell.get_node("%ChooseCandidates") as Button
	if not choose.is_visible_in_tree():
		return false
	_click(choose.get_global_rect().get_center())
	await get_tree().process_frame
	var editor := shell.get_node("CandidateEditor") as RunProgressionPanel
	var picker := editor._candidates[0]
	for option: int in range(1, picker.item_count):
		if picker.get_item_metadata(option) == power and not picker.is_item_disabled(option):
			picker.select(option)
			picker.item_selected.emit(option)
			await _capture("prepared-%s.png" % _reward_slug())
			var apply := editor.find_child("ApplyCandidates", true, false) as Button
			if apply == null or not apply.is_visible_in_tree():
				return false
			_click(apply.get_global_rect().get_center())
			await get_tree().process_frame
			return not editor.visible and shell._candidate_pool[0] == power
	return false


func _learn_from_card(run: SoloStarterRun, card: Button, offer: RunRewardQueue.Offer, tick: int,
		power: StringName) -> bool:
	var authority := run.authority
	var queue := authority._seats[PLAYER].powers
	_click(card.get_global_rect().get_center())
	if queue.rank(power) != 0 or not await _until(run, func() -> bool: return authority.next_tick() > tick, 3):
		return false
	var receipt: Dictionary = authority.closed_result().get("reward_request", {})
	return (queue.rank(power) == 1 and receipt == {"run": run._setup.run_id, "epoch": run._setup.epoch,
		"tick": tick, "seat": PLAYER, "ordinal": offer.ordinal, "option": power})


func _fight_rear(run: SoloStarterRun, use_echo: bool) -> Dictionary:
	var authority := run.authority
	var rear := _foe_at(authority, REAR)
	if rear == Vector2.INF:
		print("C08_ECHO_COMBAT rear outside the initial recipient view")
		return {}
	_move(run, rear)
	var hits: Array[Array] = []
	var parents: Array[int] = []
	var copy_tick := -1
	var hp := 40
	for _attempt: int in 240:
		await get_tree().physics_frame
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			print("C08_ECHO_COMBAT stopped ", authority.next_tick(), " ", authority.fault())
			return {}
		var echo_now := false
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == StarterCombat.ECHO_SWORD and cue.impact == view.tick:
				echo_now = true
		var copied_this_tick := false
		for outcome: Dictionary in authority.closed_result().outcomes:
			if outcome.get("target") != REAR or not outcome.get("damage", false):
				continue
			var contact := _rear_contact(authority, outcome)
			if contact == null or contact.components.size() != 1:
				return {}
			var component := contact.components[0]
			var incoming: int = component.incoming.native_at_scale(0)
			var removed: int = component.hp_removed.native_at_scale(0)
			var slot := contact.origin.source_slot
			if removed <= 0 or removed != mini(hp, incoming):
				return {}
			hp -= removed
			hits.append([outcome.at, outcome.family, slot, incoming, removed, hp])
			print("C08_ECHO_CONTACT ", JSON.stringify(hits.back()))
			if outcome.family == &"W01":
				if slot == 0 and incoming == 20:
					parents.append(outcome.at)
				elif (slot == StarterCombat.ECHO_SLOT and incoming == 10 and use_echo and copy_tick < 0
						and parents.size() == 1 and outcome.at == parents[0] + StarterCombat.ECHO_DELAY):
					copy_tick = outcome.at
					copied_this_tick = true
				else:
					return {}
			elif outcome.family != &"object_reaction":
				return {}
		if authority._kernel.actor_vitals(REAR).hp.native_at_scale(0) != hp or echo_now != copied_this_tick:
			return {}
		if copied_this_tick:
			await _capture("sword-echo.png")
		if run.opening_encounter_cleared():
			if (hp != 0 or parents.is_empty() or (copy_tick >= 0) != use_echo
					or (parents.size() > 1 and parents[1] - parents[0] != 60)):
				return {}
			return {"copy_tick": copy_tick, "parents": parents, "contacts": hits}
	print("C08_ECHO_COMBAT timed out ", JSON.stringify(hits))
	return {}


static func _rear_contact(authority: StarterEncounter, outcome: Dictionary) -> CombatKernel.Hit:
	var group := authority._kernel._last_published_group
	if group == null or group.due.tick != outcome.at:
		return null
	for hit: CombatKernel.Hit in group.hits:
		if hit.target == REAR and hit.family == outcome.family and hit.origin.owner == PLAYER and hit.dealt_hostile_damage():
			return hit
	return null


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
	print(_reward_marker() + "_COLD ", JSON.stringify({"passed": passed, "balance": balance}))
	get_tree().quit(0 if passed else 1)


func _fail(stage: String) -> void:
	print(_reward_marker() + "_ACQUIRED ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
