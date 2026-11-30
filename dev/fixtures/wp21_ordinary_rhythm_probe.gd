extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Follow the actual solo opening to an earned Familiar and a closed W06 fact.

const SWORD := &"W01"
const DISCOVERY := &"W06"
const MAX_ATTEMPTS := 24
var _run: SoloStarterRun
var _observed: int
var _facts: Array[Dictionary] = []
var _contacts: Array[Array] = []


func _exercise() -> void:
	var unlearned := "unlearned" in OS.get_cmdline_user_args()
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var name_input := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	var start := shell.get_node("%StartSolo") as Button
	name_input.text = PROFILE_ID
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._profile == null or shell._profile.balance(StarterEncounter.COMMON_CURRENCY).sign_value != 0:
		_fail("fresh profile")
		return
	get_tree().physics_frame.connect(_sample_closed)
	var offer: RunRewardQueue.Offer
	var attempts := 0
	for attempt: int in range(1, MAX_ATTEMPTS + 1):
		attempts = attempt
		_click(start.get_global_rect().get_center())
		_run = shell._solo as SoloStarterRun
		_observed = 0
		_facts.clear()
		_contacts.clear()
		if _run == null or not await _until(_run, func() -> bool: return _run._reward_button.visible, 120):
			_fail("ordinary first offer")
			return
		offer = _run.authority.reward_offer(PLAYER, 1)
		if offer == null or offer.earned_at <= 0:
			_fail("earned offer")
			return
		if unlearned or offer.options.has(FAMILIAR):
			break
		_click(_run._end.get_global_rect().get_center())
		_run = null
		await get_tree().process_frame
		if shell._solo != null:
			_fail("exit after unrelated offer")
			return
	if _run == null:
		_fail("Familiar not offered in the sampled starts")
		return
	var rear := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[1])
	if rear == Vector2.INF:
		_fail("opening target")
		return
	_move(_run, rear)
	if not unlearned:
		_click(_run._reward_button.get_global_rect().get_center())
		await get_tree().process_frame
		var card := _button(_run._reward_panel, "Sketch Familiar · Rank 1")
		if card == null or not card.is_visible_in_tree():
			_fail("Familiar card")
			return
		await _capture("familiar-offer.png")
		_click(card.get_global_rect().get_center())
		if not await _until(_run, func() -> bool: return _learned_rank() == 1, 8):
			_fail("Familiar selection")
			return
	if not await _until(_run, _run.opening_encounter_cleared, 300):
		_fail("opening clear")
		return
	await _capture("opening-cleared.png")
	var attained := _qualified()
	var rank := _learned_rank()
	var expected_balance := 6 + 3 * (attempts - 1)
	var options := offer.options.keys()
	options.sort()
	_click(_run._end.get_global_rect().get_center())
	_run = null
	await get_tree().process_frame
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var passed: bool = (_captures_ok and shell._solo == null and balance == expected_balance
		and shell._profile.balance("discovery/W06").sign_value == 0
		and (_facts.is_empty() and rank == 0 if unlearned else attained and rank == 1))
	print("WP21_ORDINARY_RHYTHM ", JSON.stringify({"passed": passed, "unlearned": unlearned, "rank": rank,
		"earned_at": offer.earned_at, "attempts": attempts, "offer": options, "balance": balance,
		"contacts": _contacts, "eligibility": _facts}))
	get_tree().quit(0 if passed else 1)


func _sample_closed() -> void:
	if not is_instance_valid(_run):
		return
	var encounter := _run.authority
	var tick := encounter.next_tick() - 1
	if tick <= _observed:
		return
	_observed = tick
	for outcome: Dictionary in encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("owner") == PLAYER and outcome.get("family") in [SWORD, FAMILIAR]:
			_contacts.append([outcome.family, outcome.target, outcome.at])
		var fact: Variant = outcome.get("discovery")
		if fact is Dictionary and fact.get("discovery") == DISCOVERY:
			_facts.append(fact)
			_capture("qualifying-contact.png")


func _learned_rank() -> int:
	return _run.authority._seats[PLAYER].powers.rank(FAMILIAR)


func _qualified() -> bool:
	if _facts.size() != 1:
		return false
	var fact := _facts[0]
	if fact.owner != PLAYER or fact.source_life != 1 or fact.attacks.size() != 4:
		return false
	var keys := {}
	var families := {}
	var first: int = fact.attacks[0].committed
	var last := first
	for row: Dictionary in fact.attacks:
		var key := "%s/%d" % [row.family, row.activation]
		if keys.has(key) or [row.family, row.target, row.contact_tick] not in _contacts or row.target_life != 1:
			return false
		keys[key] = true
		families[row.family] = true
		first = mini(first, row.committed)
		last = maxi(last, row.contact_tick)
	return families.has(SWORD) and families.has(FAMILIAR) and last - first <= RelentlessRhythm.WINDOW_TICKS


func _read_back() -> void:
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold profile")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var locked := profile.balance("discovery/W06").sign_value == 0
	var closed := profile.close()
	var passed := balance >= 6 and clear and locked and closed
	print("WP21_RHYTHM_READ ", JSON.stringify({"passed": passed, "balance": balance, "clear": clear, "locked": locked}))
	get_tree().quit(0 if passed else 1)


func _fail(stage: String) -> void:
	print("WP21_ORDINARY_RHYTHM ", JSON.stringify({"passed": false, "stage": stage,
		"contacts": _contacts, "eligibility": _facts}))
	get_tree().quit(1)
