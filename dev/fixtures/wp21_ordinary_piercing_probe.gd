extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Read a genuine eligibility fact after an earned offer and native movement.

const MAX_ATTEMPTS := 24

var _run: SoloStarterRun
var _sampled_tick := 0
var _discovery_observed_tick := 0
var _facts: Array[Dictionary] = []
var _lance_contacts: Array[Array] = []
var _seeds: Array[String] = []
var _flight_frame_requested := false
var _long_prefix_bytes := 0
var _paid_kills := 0


func _exercise() -> void:
	var unlearned := "unlearned" in OS.get_cmdline_user_args()
	var live_discovery := "live-discovery" in OS.get_cmdline_user_args()
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var name_input := shell.get_node("%ProfileName") as LineEdit
	var open_button := shell.get_node("%OpenProfile") as Button
	var start_button := shell.get_node("%StartSolo") as Button
	name_input.text = PROFILE_ID
	_click(open_button.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._profile == null or shell._profile.balance(StarterEncounter.COMMON_CURRENCY).sign_value != 0:
		_fail("fresh ordinary profile")
		return
	get_tree().physics_frame.connect(_record_frontier)
	var offer: RunRewardQueue.Offer
	for _attempt: int in MAX_ATTEMPTS:
		_click(start_button.get_global_rect().get_center())
		_run = shell._solo as SoloStarterRun
		_sampled_tick = 0
		if _run == null:
			_fail("start ordinary run")
			return
		_seeds.append(str(_run.authority.checkpoint().identity.seed))
		if not await _until(_run, func() -> bool: return _run._reward_button.visible, 120):
			_fail("ordinary first defeat")
			return
		offer = _run.authority.reward_offer(PLAYER, 1)
		if offer == null or offer.earned_at <= 0 or not _run.authority._seats[PLAYER].powers.ranks().is_empty():
			_fail("first reward frontier")
			return
		if unlearned or offer.options.has(LANCE):
			break
		_click(_run._end.get_global_rect().get_center())
		_run = null
		await get_tree().process_frame
		if shell._solo != null:
			_fail("return after first ordinary offer")
			return
	if _run == null:
		_fail("no Lance in 24 ordinary offers")
		return
	if not unlearned and not await _learn_lance():
		_fail("earned Lance choice")
		return
	var rear := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[1])
	if rear != Vector2.INF:
		_move(_run, rear)
	if not await _until(_run, _run.opening_encounter_cleared, 360):
		_fail("opening encounter")
		return
	if _cleared() or not _facts.is_empty():
		_fail("follow-up and eligibility must remain ahead")
		return
	await _capture("opening-clear.png")
	var anchor := _run._floor.module_center(WorldTopology.ANCHORS[0])
	var center := Vector2(anchor.x, anchor.y)
	var axis := Vector2(_run._followup_direction)
	if not await _walk_to(center):
		_fail("approach to the open seam")
		return
	if "long-prefix" in OS.get_cmdline_user_args() and not await _record_long_prefix(center):
		_fail("long accepted input prefix")
		return
	if not await _walk_to(center + axis * 162.0):
		_fail("walk through the open seam")
		return
	if not unlearned:
		if not await _until(_run, func() -> bool: return not _facts.is_empty(), 160) or not _aligned_fact():
			_fail("one Lance activation hits both follow-up foes")
			return
		await _capture("piercing-contact.png")
	else:
		await _capture("unlearned-approach.png")
	if not await _walk_to(center + axis * 338.0, true) or not await _until(_run, _cleared, 240):
		_fail("ordinary follow-up clear")
		return
	var queue := _run.authority._seats[PLAYER].powers
	var rank: int = queue.rank(LANCE)
	var expected_balance := 3 * _paid_kills
	var opening_reward := 12 if _run._wildborn_members.is_empty() else 3
	var minimum_balance := opening_reward + 3 * (_seeds.size() - 1)
	var offer_ids: Array = offer.options.keys()
	offer_ids.sort()
	var direction := [_run._followup_direction.x, _run._followup_direction.y]
	var run_id := String(_run.authority.checkpoint().identity.run)
	if "replay-proof" in OS.get_cmdline_user_args() and not _write_replay_proof(_run, shell._profile, _facts.size()):
		_fail("commit discovery replay image")
		return
	_click(_run._end.get_global_rect().get_center())
	_run = null
	await get_tree().process_frame
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var progression: ProfileProgression = shell._progression
	var discovered := progression.has_discovery(PiercingMastery.DISCOVERY)
	var frontier: Dictionary = shell._profile.verified_frontier(run_id)
	if _long_prefix_bytes > 0:
		var proof_bytes: PackedByteArray = frontier.get("image", PackedByteArray())
		var saved: Variant = bytes_to_var(proof_bytes) if not proof_bytes.is_empty() else null
		print("WP21_LONG_DISCOVERY ", JSON.stringify({"proof_bytes": proof_bytes.size(),
			"format": saved[0] if saved is Array else 0, "prefix_bytes": _long_prefix_bytes,
			"tick": frontier.get("tick", -1)}))
	var awarded_at := _discovery_observed_tick
	var operation := shell._profile.lookup_claim(progression.discovery_claim(PiercingMastery.DISCOVERY)) as ProfileStore.Receipt
	var request: Array = shell._profile._committed_request(operation)
	var discovery_tick := 0 if request.is_empty() or request[8].is_empty() else int(request[8][2])
	var live_settlement: bool = (discovered == (not unlearned) and discovery_tick == awarded_at
		and progression.access_to(PiercingMastery.DISCOVERY) != ProfileProgression.Access.OWNED)
	if live_discovery and not _record_live_discovery(run_id):
		_fail("record run identity for cold verification")
		return
	var passed: bool = (_captures_ok and shell._solo == null and balance == expected_balance and expected_balance >= minimum_balance
		and (live_settlement if live_discovery else shell._profile.balance("discovery/W04").sign_value == 0)
		and (rank == 0 and _facts.is_empty() and _lance_contacts.is_empty() if unlearned else rank == 1 and _aligned_fact()))
	print("WP21_ORDINARY_PIERCING ", JSON.stringify({"passed": passed, "unlearned": unlearned,
		"seeds": _seeds, "direction": direction, "earned_at": offer.earned_at, "offer": offer_ids,
		"rank": rank, "eligibility": _facts, "lance_contacts": _lance_contacts, "balance": balance, "paid_kills": _paid_kills,
		"discovered": discovered, "frontier": frontier.get("tick", -1), "awarded_at": awarded_at,
		"discovery_tick": discovery_tick}))
	get_tree().quit(0 if passed else 1)


func _record_live_discovery(run_id: String) -> bool:
	if _capture_dir.is_empty():
		return false
	var file := FileAccess.open(_capture_dir.path_join("replay-run.txt"), FileAccess.WRITE)
	if file == null:
		return false
	file.store_line(run_id)
	return true


func _record_long_prefix(center: Vector2) -> bool:
	var through := _run.authority.next_tick() - 1
	var raw_budget := ProfileMutation.MAX_BYTES + 131072
	for index: int in 10000:
		var offset := Vector2((index % 23 - 11) / 4.0, (index % 19 - 9) / 3.0)
		_move(_run, center + offset)
		await get_tree().physics_frame
		var frame := _run.authority.closed_input_frame()
		if frame.get("tick") != through + 1 or frame["accepted"].size() != 1:
			return false
		through = frame["tick"]
		_long_prefix_bytes += var_to_bytes([through, frame["epoch"], frame["accepted"], {}]).size()
		if _long_prefix_bytes > raw_budget:
			print("WP21_LONG_PREFIX ", JSON.stringify({"tick": through, "bytes": _long_prefix_bytes}))
			return true
	return false


func _learn_lance() -> bool:
	_click(_run._reward_button.get_global_rect().get_center())
	await get_tree().process_frame
	var card := _button(_run._reward_panel, "Spectral Lance · Rank 1")
	if card == null or not card.is_visible_in_tree():
		return false
	await _capture("earned-lance.png")
	_click(card.get_global_rect().get_center())
	return await _until(_run, func() -> bool:
		return _run.authority._seats[PLAYER].powers.rank(LANCE) == 1, 10)


func _walk_to(destination: Vector2, finish_on_clear: bool = false) -> bool:
	for _step: int in 4:
		var here := _position()
		if here.distance_to(destination) < 0.2 or (finish_on_clear and _cleared()):
			return true
		var waypoint := here + (destination - here).limit_length(88.0)
		_move(_run, waypoint)
		var reached := func() -> bool: return _position().distance_to(waypoint) < 0.2 or (finish_on_clear and _cleared())
		if not await _until(_run, reached, 150 if finish_on_clear else 80):
			return false
	return _position().distance_to(destination) < 0.2 or (finish_on_clear and _cleared())


func _cleared() -> bool:
	return _run.authority.enemies_defeated(SoloStarterRun.FOLLOWUP_ENEMIES)


func _position() -> Vector2:
	var view := _run.authority.view_for(PLAYER)
	return Vector2(view.player.at.x, view.player.at.y) if view != null else Vector2.INF


func _record_frontier() -> void:
	if not is_instance_valid(_run) or _run.authority.next_tick() <= _sampled_tick + 1:
		return
	_sampled_tick = _run.authority.next_tick() - 1
	for outcome: Dictionary in _run.authority.closed_result().outcomes:
		var target: StringName = outcome.get("target", &"")
		if (outcome.get("eliminated") and outcome.get("owner") == PLAYER and target in _run.authority._enemies
				and not _run.authority._enemy_earnings.has(target)):
			_paid_kills += 1
		if outcome.get("damage") and outcome.get("owner") == PLAYER and outcome.get("family") == LANCE:
			_lance_contacts.append([outcome.at, outcome.target])
			if outcome.target == SoloStarterRun.FOLLOWUP_ENEMIES[0] and not _flight_frame_requested:
				_flight_frame_requested = true
				_capture("piercing-flight.png")
		var found: Variant = outcome.get("discovery")
		if found is Dictionary and found.get("discovery") == PiercingMastery.DISCOVERY:
			_discovery_observed_tick = _sampled_tick
			_facts.append(found)


func _aligned_fact() -> bool:
	if _facts.size() != 1:
		return false
	var fact := _facts[0]
	return (fact.owner == PLAYER and fact.source == LANCE and fact.source_life == 1 and fact.source_slot == 6
		and fact.first[0] == SoloStarterRun.FOLLOWUP_ENEMIES[0] and fact.second[0] == SoloStarterRun.FOLLOWUP_ENEMIES[1]
		and fact.activation <= fact.first[2] and fact.first[2] < fact.second[2]
		and [fact.first[2], fact.first[0]] in _lance_contacts and [fact.second[2], fact.second[0]] in _lance_contacts)


func _fail(stage: String) -> void:
	var state: Dictionary = {"stage": stage, "seeds": _seeds, "facts": _facts, "contacts": _lance_contacts}
	if is_instance_valid(_run):
		state["next_tick"] = _run.authority.next_tick()
		state["position"] = str(_position())
		state["direction"] = str(_run._followup_direction)
		state["fault"] = _run.authority.fault()
		state["missing_discovery_proof"] = _run._missing_discovery_proof
	print("WP21_ORDINARY_PIERCING_FAULT ", JSON.stringify(state))
	super._fail(stage)


func _read_back() -> void:
	var args := OS.get_cmdline_user_args()
	if "purchase-live-discovery" in args:
		for option: String in args:
			if option.begins_with("--capture="):
				_capture_dir = option.trim_prefix("--capture=")
		if _capture_dir.is_empty():
			_fail("capture the cold purchase screen")
			return
		await _purchase_discovery()
		return
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold reopen")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var live_discovery := "live-discovery" in OS.get_cmdline_user_args()
	var expected := live_discovery and "unlearned" not in OS.get_cmdline_user_args()
	var progression := ProfileProgression.open(profile, REPLAY_ROSTER.compile())
	var discovery := progression.has_discovery(PiercingMastery.DISCOVERY) if live_discovery else profile.balance("discovery/W04").sign_value > 0
	var proof_ok := true
	if "replay-proof" in OS.get_cmdline_user_args() or expected:
		proof_ok = _verify_cold_proof(profile)
	var owned := progression.access_to(PiercingMastery.DISCOVERY) == ProfileProgression.Access.OWNED
	var closed := profile.close()
	var passed: bool = clear and closed and discovery == expected and proof_ok and ("owned-discovery" not in OS.get_cmdline_user_args() or owned)
	print("WP21_ORDINARY_PIERCING_READ ", JSON.stringify({"passed": passed,
		"balance": balance, "clear": clear, "discovery": discovery, "owned": owned}))
	get_tree().quit(0 if passed else 1)


func _verify_cold_proof(profile: ProfileStore) -> bool:
	var proof := _read_replay_proof(profile)
	if proof.is_empty():
		return false
	var piercing: Array[Dictionary] = []
	for fact: Dictionary in proof["discoveries"]:
		if fact.get("discovery") == PiercingMastery.DISCOVERY:
			piercing.append(fact)
	var expected := 0 if "unlearned" in OS.get_cmdline_user_args() else 1
	proof["piercing"] = piercing
	proof.erase("discoveries")
	print("WP21_DISCOVERY_REPLAY ", JSON.stringify(proof))
	return piercing.size() == expected


func _purchase_discovery() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE_ID
	_click(shell.get_node("%OpenProfile").get_global_rect().get_center())
	await get_tree().process_frame
	var shop: ProfileShop = shell._shop
	var spear := PiercingMastery.DISCOVERY
	if shop == null or shop.equipment_access(spear) != ProfileProgression.Access.DISCOVERED:
		_fail("cold preparation lists the personal discovery")
		return
	var price := shop.quote(spear, 0).price
	var start: Button = shell.get_node("%StartSolo")
	var profile: ProfileStore = shell._profile
	var opening := profile.balance(ProfileShop.COMMON)
	var balance := opening
	for attempt: int in 4:
		if balance.compare(price) >= 0:
			break
		_click(start.get_global_rect().get_center())
		var earning: SoloStarterRun = shell._solo
		if earning == null:
			_fail("start a normal funding run from cold preparation")
			return
		if not await _until(earning, func() -> bool: return earning._reward_button.visible, 120):
			_fail("earn ordinary currency toward the Spear purchase")
			return
		_click(earning._end.get_global_rect().get_center())
		await get_tree().process_frame
		var earned := profile.balance(ProfileShop.COMMON)
		if shell._solo != null or earned.compare(balance.add(Quantity.from_count(3))) != 0:
			_fail("settle the ordinary purchase funds")
			return
		balance = earned
	_click(shell.get_node("%OpenEquipment").get_global_rect().get_center())
	await get_tree().process_frame
	var panel: ProfileUpgradePanel = shell._upgrade_panel
	if panel.visible:
		for index: int in panel._branches.item_count:
			if panel._branches.get_item_metadata(index) == spear:
				panel._branches.select(index)
				panel._branches.item_selected.emit(index)
				break
	if not panel.visible or panel._buy.disabled or panel._offer == null or panel._offer.id != spear:
		_fail("buy the earned Spear from the equipment panel")
		return
	await _capture("spear-equipment.png")
	if not _captures_ok:
		_fail("capture the discovered equipment")
		return
	_click(panel._buy.get_global_rect().get_center())
	if shop.equipment_access(spear) != ProfileProgression.Access.OWNED or not panel._buy.disabled:
		_fail("confirm one permanent Spear purchase")
		return
	_click(panel._back.get_global_rect().get_center())
	await get_tree().process_frame
	var weapon: OptionButton = shell.get_node("%WeaponChoice")
	var selected := false
	for index: int in weapon.item_count:
		if weapon.get_item_metadata(index) == spear and not weapon.is_item_disabled(index):
			weapon.select(index)
			weapon.item_selected.emit(index)
			selected = true
			break
	if not selected:
		_fail("select the purchased Spear")
		return
	_click(start.get_global_rect().get_center())
	var equipped: SoloStarterRun = shell._solo
	if equipped == null or equipped.authority._seats[PLAYER].weapon.id != spear:
		_fail("open a normal run with the purchased Spear")
		return
	var paid := profile.balance(ProfileShop.COMMON)
	var expected := balance.subtract(price)
	_click(equipped._end.get_global_rect().get_center())
	await get_tree().process_frame
	var passed: bool = paid.compare(expected) == 0 and shell._solo == null
	print("WP21_DISCOVERY_PURCHASE ", JSON.stringify({"passed": passed, "opening": opening.native_at_scale(0),
		"before": balance.native_at_scale(0), "price": price.native_at_scale(0), "paid_balance": paid.native_at_scale(0),
		"after": profile.balance(ProfileShop.COMMON).native_at_scale(0), "equipped": spear}))
	get_tree().quit(0 if passed else 1)
