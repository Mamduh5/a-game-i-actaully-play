extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Read a genuine eligibility fact after an earned offer and native movement.

const MAX_ATTEMPTS := 24

var _run: SoloStarterRun
var _sampled_tick := 0
var _facts: Array[Dictionary] = []
var _lance_contacts: Array[Array] = []
var _seeds: Array[String] = []
var _flight_frame_requested := false


func _exercise() -> void:
	var unlearned := "unlearned" in OS.get_cmdline_user_args()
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
	if _run.authority.view_for(PLAYER).cleared or not _facts.is_empty():
		_fail("follow-up and eligibility must remain ahead")
		return
	await _capture("opening-clear.png")
	var anchor := _run._floor.module_center(WorldTopology.ANCHORS[0])
	var center := Vector2(anchor.x, anchor.y)
	var axis := Vector2(_run._followup_direction)
	if not await _walk_to(center) or not await _walk_to(center + axis * 162.0):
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
	var expected_balance := 12 + 3 * (_seeds.size() - 1)
	var offer_ids: Array = offer.options.keys()
	offer_ids.sort()
	var direction := [_run._followup_direction.x, _run._followup_direction.y]
	if "replay-proof" in OS.get_cmdline_user_args() and not _write_replay_proof(_run, shell._profile, _facts.size()):
		_fail("commit discovery replay image")
		return
	_click(_run._end.get_global_rect().get_center())
	_run = null
	await get_tree().process_frame
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var passed: bool = (_captures_ok and shell._solo == null and balance == expected_balance
		and shell._profile.balance("discovery/W04").sign_value == 0
		and (rank == 0 and _facts.is_empty() and _lance_contacts.is_empty() if unlearned else rank == 1 and _aligned_fact()))
	print("WP21_ORDINARY_PIERCING ", JSON.stringify({"passed": passed, "unlearned": unlearned,
		"seeds": _seeds, "direction": direction, "earned_at": offer.earned_at, "offer": offer_ids,
		"rank": rank, "eligibility": _facts, "lance_contacts": _lance_contacts, "balance": balance}))
	get_tree().quit(0 if passed else 1)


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
	return _run.authority.view_for(PLAYER).cleared


func _position() -> Vector2:
	var at := _run.authority.view_for(PLAYER).player.at
	return Vector2(at.x, at.y)


func _record_frontier() -> void:
	if not is_instance_valid(_run) or _run.authority.next_tick() <= _sampled_tick + 1:
		return
	_sampled_tick = _run.authority.next_tick() - 1
	for outcome: Dictionary in _run.authority.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("owner") == PLAYER and outcome.get("family") == LANCE:
			_lance_contacts.append([outcome.at, outcome.target])
			if outcome.target == SoloStarterRun.FOLLOWUP_ENEMIES[0] and not _flight_frame_requested:
				_flight_frame_requested = true
				_capture("piercing-flight.png")
		var found: Variant = outcome.get("discovery")
		if found is Dictionary and found.get("discovery") == PiercingMastery.DISCOVERY:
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
	print("WP21_ORDINARY_PIERCING_FAULT ", JSON.stringify(state))
	super._fail(stage)


func _read_back() -> void:
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold reopen")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var discovery := profile.balance("discovery/W04").sign_value > 0
	var proof_ok := true
	if "replay-proof" in OS.get_cmdline_user_args():
		proof_ok = _verify_cold_proof(profile)
	var closed := profile.close()
	var passed: bool = clear and closed and not discovery and proof_ok
	print("WP21_ORDINARY_PIERCING_READ ", JSON.stringify({"passed": passed,
		"balance": balance, "clear": clear, "discovery": discovery}))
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
