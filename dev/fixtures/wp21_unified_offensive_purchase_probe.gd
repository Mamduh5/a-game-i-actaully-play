extends "res://dev/fixtures/wp21_unified_offensive_probe.gd"
## Continue a native profile from personal discovery to paid access and live rank one.

const COMMON := ProfileShop.COMMON
const PRICE := 30
const SWORD := &"W01"

var _power: StringName


func _exercise() -> void:
	_power = MomentumCharge.ID if "momentum" in OS.get_cmdline_user_args() else DISCOVERY
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE_ID
	_click(shell.get_node("%OpenProfile").get_global_rect().get_center())
	await get_tree().process_frame
	if shell._profile == null:
		_fail("open the discovered profile")
		return
	if "purchase" in OS.get_cmdline_user_args():
		await _purchase_power(shell)
	else:
		await _learn_power(shell)


func _purchase_power(shell: Node) -> void:
	var profile: ProfileStore = shell._profile
	var shop: ProfileShop = shell._shop
	var progression: ProfileProgression = shell._progression
	if not progression.has_discovery(_power) or shop.equipment_access(_power) != ProfileProgression.Access.DISCOVERED:
		_fail("cold discovery before purchase")
		return
	var opening_generation: int = profile.checkpoint().generation
	var opening := _balance(profile)
	if not await _candidate_option(shell, false):
		_fail("mere discovery leaked into the candidate pool")
		return
	var shop_panel := await _equipment(shell)
	if shop_panel == null or shop_panel._offer == null or shop_panel._offer.account != COMMON:
		_fail("ordinary Equipment offer")
		return
	if shop_panel._offer.price.native_at_scale(0) != PRICE:
		_fail("authored 30 common price")
		return
	var shortfall := opening < PRICE
	if shortfall:
		if not _purchase_refused(shop_panel, profile) or not shop_panel._status.text.begins_with("Insufficient"):
			_fail("disabled purchase changed the short wallet")
			return
		await _capture("insufficient.png")
	_click(shop_panel._back.get_global_rect().get_center())
	var funded := opening
	while funded < PRICE:
		_click(shell.get_node("%StartSolo").get_global_rect().get_center())
		var earning := shell._solo as SoloStarterRun
		if earning == null or not await _until(earning, func() -> bool: return earning._reward_button.visible, 140):
			_fail("earn three common by ordinary combat")
			return
		if not await _settle(shell, earning) or _balance(profile) != funded + 3:
			_fail("settle earned funding")
			return
		funded = _balance(profile)
	shop_panel = await _equipment(shell)
	if shop_panel == null or shop_panel._offer == null or shop_panel._buy.disabled:
		_fail("unlock purchase with earned currency")
		return
	var before: int = profile.checkpoint().generation
	_click(shop_panel._buy.get_global_rect().get_center())
	await get_tree().process_frame
	var paid: int = profile.checkpoint().generation
	if (shop.equipment_access(_power) != ProfileProgression.Access.OWNED
			or shop_panel._rank.text != "Owned" or _balance(profile) != funded - PRICE or paid != before + 1
			or not _purchase_refused(shop_panel, profile)):
		_fail("exactly one debit and permanent ownership")
		return
	await _capture("owned.png")
	var result := {"opening": opening, "opening_generation": opening_generation, "shortfall": shortfall,
		"before": funded, "paid_balance": _balance(profile), "price": PRICE, "generation": paid,
		"discovery": progression.has_discovery(_power), "owned": true, "duplicate_disabled": true}
	var marker := "WP21_P17_PURCHASE " if _power == MomentumCharge.ID else "WP21_P18_PURCHASE "
	_finish(marker, result, profile)


func _learn_power(shell: Node) -> void:
	var profile: ProfileStore = shell._profile
	var shop: ProfileShop = shell._shop
	var progression: ProfileProgression = shell._progression
	if shop.equipment_access(_power) != ProfileProgression.Access.OWNED or not progression.has_discovery(_power):
		_fail("ownership and discovery in a new native process")
		return
	var generation: int = profile.checkpoint().generation
	var cash := _balance(profile)
	if not await _candidate_option(shell, true):
		_fail("save the purchased power through Candidate powers")
		return
	for attempt: int in 20:
		_click(shell.get_node("%StartSolo").get_global_rect().get_center())
		_run = shell._solo as SoloStarterRun
		if _run == null:
			_fail("start with the purchased candidate")
			return
		var queue: RunRewardQueue = _run.authority._seats[PLAYER].powers
		if queue._preparation.candidates()[0] != _power or queue.rank(_power) != 0:
			_fail("run preparation preserved the power nomination at rank zero")
			return
		if not await _until(_run, func() -> bool: return _run._reward_button.visible, 140):
			_fail("earn the first ordinary reward")
			return
		var offer := _run.authority.reward_offer(PLAYER, 1)
		if offer == null:
			_fail("earned reward missing")
			return
		if offer.options.get(_power) == 1:
			if not await _choose_rank_one(queue):
				_fail("choose the power from the ordinary reward cards")
				return
			var burst := {}
			if _power == MomentumCharge.ID:
				burst = await _play_with_momentum()
			else:
				burst = await _play_with_converging_strikes()
			if not burst.is_empty():
				var run_id := String(_run._setup.run_id)
				if not await _settle(shell, _run):
					_fail("settle the acquired-power run")
					return
				var marker := "WP21_P17_LEARN " if _power == MomentumCharge.ID else "WP21_P18_LEARN "
				_finish(marker, {"run": run_id, "attempts": attempt + 1,
					"cold_balance": cash, "cold_generation": generation, "nominated": _power,
					"earned_at": offer.earned_at, "rank": queue.rank(_power), "burst": burst}, profile)
				return
		if not await _settle(shell, _run):
			_fail("settle an ordinary attempt")
			return
	_fail("no live rank-one power hit within 20 ordinary attempts")


func _purchase_refused(panel: ProfileUpgradePanel, profile: ProfileStore) -> bool:
	var before := profile.checkpoint()
	_click(panel._buy.get_global_rect().get_center())
	return panel._buy.disabled and profile.checkpoint() == before


func _equipment(shell: Node) -> ProfileUpgradePanel:
	_click(shell.get_node("%OpenEquipment").get_global_rect().get_center())
	await get_tree().process_frame
	var panel: ProfileUpgradePanel = shell._upgrade_panel
	for index: int in panel._branches.item_count:
		if panel._branches.get_item_metadata(index) == _power:
			panel._branches.select(index)
			panel._branches.item_selected.emit(index)
			return panel if panel.visible else null
	return null


func _candidate_option(shell: Node, nominate: bool) -> bool:
	_click(shell.get_node("%ChooseCandidates").get_global_rect().get_center())
	await get_tree().process_frame
	var editor: RunProgressionPanel = shell._candidate_editor
	if not editor.visible or editor._candidates.is_empty():
		return false
	var slot: OptionButton = editor._candidates[0]
	var option := -1
	for index: int in slot.item_count:
		if slot.get_item_metadata(index) == _power and not slot.is_item_disabled(index):
			option = index
			break
	if nominate and option >= 0:
		slot.select(option)
		slot.item_selected.emit(option)
		await _capture("candidate.png")
		var save := editor.find_child("ApplyCandidates", true, false) as Button
		_click(save.get_global_rect().get_center())
		return not editor.visible
	var cancel := editor.find_child("CancelCandidates", true, false) as Button
	_click(cancel.get_global_rect().get_center())
	return not nominate and option < 0 and not editor.visible


func _choose_rank_one(queue: RunRewardQueue) -> bool:
	_click(_run._reward_button.get_global_rect().get_center())
	await get_tree().process_frame
	var card := _button(_run._reward_panel, "%s · Rank 1" % REPLAY_ROSTER.display_names[_power])
	if card == null or not card.is_visible_in_tree():
		return false
	await _capture("reward.png")
	_click(card.get_global_rect().get_center())
	return await _until(_run, func() -> bool: return queue.rank(_power) == 1, 15)


func _play_with_converging_strikes() -> Dictionary:
	var rear := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[1])
	if rear.is_finite():
		_move(_run, rear)
	if not await _until(_run, _run.opening_encounter_cleared, 280):
		return {}
	var anchor := _run._floor.module_center(WorldTopology.ANCHORS[0])
	var center := Vector2(anchor.x, anchor.y)
	var axis := Vector2(_run._wildborn_direction)
	if not await _walk_near(center, 170) or not await _walk_near(center + axis * 182.0, 210):
		return {}
	var contacts := {}
	var observed := _run.authority.next_tick() - 1
	for step: int in 600:
		var view := _run.authority.view_for(PLAYER)
		if view == null or view.defeated or not _run.authority.fault().is_empty():
			return {}
		var closed := _run.authority.next_tick() - 1
		if closed > observed:
			observed = closed
			for outcome: Dictionary in _run.authority.closed_result().outcomes:
				var target: StringName = outcome.get("target", &"")
				if target not in ELITES or outcome.get("owner") != PLAYER or not outcome.get("damage"):
					continue
				var family: StringName = outcome["family"]
				if family == _power:
					var sources: Dictionary = contacts.get(target, {})
					var weapon: int = sources.get(SWORD, -200)
					var manual: int = sources.get(StarterCombatRules.SIPHON, -200)
					if absi(weapon - manual) <= CombatConvergence.WINDOW and maxi(weapon, manual) == closed:
						await _capture("convergence.png")
						return {"target": target, "tick": closed, "sword": weapon, "siphon": manual}
				else:
					var evidence: Dictionary = contacts.get_or_add(target, {})
					evidence[family] = closed
		var actor := Vector2(view.player.at.x, view.player.at.y)
		var elite := _target_elite(view, actor)
		var goal := center + axis * 267.0
		if elite != null:
			goal = Vector2(elite.at.x, elite.at.y)
			var evidence: Dictionary = contacts.get(elite.id, {})
			if (view.manual_ready and actor.distance_to(goal) < 78.0
					and view.tick - int(evidence.get(SWORD, -200)) <= 24):
				_click(_run._stage.to_global(goal))
		if step % 5 == 0:
			var horizon := Pilot._threat_horizon(view, actor)
			_move(_run, Pilot._escape(_run, view, actor, goal) if horizon > view.tick else goal)
		await get_tree().physics_frame
	return {}


func _play_with_momentum() -> Dictionary:
	var anchor := _run._floor.module_center(WorldTopology.ANCHORS[0])
	var center := Vector2(anchor.x, anchor.y)
	if not await _walk_near(center + Vector2(-78.0, -82.0), 100):
		return {}
	var view := _run.authority.view_for(PLAYER)
	var full := _charge(view)
	if full < 1.0:
		if not await _walk_near(center + Vector2(-78.0, 76.0), 125):
			return {}
		view = _run.authority.view_for(PLAYER)
		full = _charge(view)
	if full != 1.0:
		return {}
	var charged := view.tick
	await _capture("meter.png")
	var paid := -1
	var released := -1
	var observed := charged - 1
	var heading := Vector2.ZERO
	for attempt: int in 170:
		view = _run.authority.view_for(PLAYER)
		if view == null or view.defeated or not _run.authority.fault().is_empty():
			return {}
		var closed := _run.authority.next_tick() - 1
		if closed > observed:
			observed = closed
			var outcomes: Array = _run.authority.closed_result().outcomes
			for cue: StarterCombat.Cue in view.cues:
				if cue.id == MomentumCharge.ID and released < 0 and cue.heading != null:
					released = view.tick
					heading = Vector2(cue.heading.x, cue.heading.y)
					break
			for outcome: Dictionary in outcomes:
				if outcome.get("seat") == PLAYER and outcome.get("weapon") == SWORD and paid < 0:
					paid = closed
				if (outcome.get("family") == MomentumCharge.ID and outcome.get("owner") == PLAYER
						and outcome.get("damage") and paid >= charged and released >= paid and _charge(view) < 1.0):
					var contact := {"target": outcome["target"], "tick": closed, "full": charged,
						"sword": paid, "release": released, "heading": [heading.x, heading.y], "spent": _charge(view)}
					await _capture("wave.png")
					return contact
		if attempt % 4 == 0:
			var rear := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[1])
			if not rear.is_finite():
				break
			_move(_run, rear)
		await get_tree().physics_frame
	print("WP21_P17_WAVE_CONTROL ", JSON.stringify({"full": charged, "sword": paid, "release": released, "tick": observed}))
	return {}


static func _charge(view: StarterEncounter.View) -> float:
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == MomentumCharge.METER:
			return cue.radius
	return 0.0


func _settle(shell: Node, run: SoloStarterRun) -> bool:
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	return shell._solo == null and ProfileOrdinarySession.reopen_status(shell._profile) == ProfileOrdinarySession.ReopenStatus.CLEAR


func _finish(marker: String, body: Dictionary, profile: ProfileStore) -> void:
	body["passed"] = _captures_ok and profile.close()
	print(marker, JSON.stringify(body))
	get_tree().quit(0 if body["passed"] else 1)


static func _balance(profile: ProfileStore) -> int:
	return profile.balance(COMMON).native_at_scale(0)
