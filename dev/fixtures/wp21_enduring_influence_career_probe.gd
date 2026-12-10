extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Continue a verified Enduring Influence career through the ordinary solo shell.

const POWER := StarterCombatRules.LINGERING_ESSENCE
const PRICE := 30
const SECOND := SoloStarterRun.OPENING_ENEMIES[1]
const SWORD := &"W01"

var _name: String
var _mode: String
var _run: SoloStarterRun
var _application: Dictionary


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--owner="):
			_name = arg.trim_prefix("--owner=")
		elif arg in ["locked", "purchase", "learn"]:
			_mode = arg
	if _name not in ["alice", "bob"] or _mode.is_empty():
		_fail("career mode and profile")
		return
	super._ready()


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	var input := shell.get_node("%ProfileName") as LineEdit
	input.text = _name
	_press(shell.get_node("%OpenProfile"))
	await get_tree().process_frame
	var profile: ProfileStore = shell._profile
	if profile == null or ProfileOrdinarySession.reopen_status(profile) != ProfileOrdinarySession.ReopenStatus.CLEAR:
		_fail("original career opens cleanly")
		return
	if _mode != "locked" and not _select(shell.get_node("%WeaponChoice"), SWORD):
		_fail("ordinary Sword selection")
		return
	var access: int = shell._progression.access_to(POWER)
	var discovery := profile.lookup_claim(shell._progression.discovery_claim(POWER))
	if discovery.status == ProfileStore.CommitResult.MISSING:
		discovery = profile.lookup_claim("discovery/%s" % POWER)
	match _mode:
		"locked":
			if access != ProfileProgression.Access.LOCKED or not await _nominate(shell, false):
				_fail("the other room profile remains locked")
				return
			_finish(profile, {"access": access, "balance": _balance(profile)})
		"purchase":
			if access != ProfileProgression.Access.DISCOVERED or discovery.status != ProfileStore.CommitResult.COMMITTED:
				_fail("verified discovery before ownership (%d, %d)" % [access, discovery.status])
				return
			if not await _nominate(shell, false):
				_fail("nomination stays locked before purchase")
				return
			await _purchase(shell, profile, discovery.digest)
		"learn":
			if (access != ProfileProgression.Access.OWNED or discovery.status != ProfileStore.CommitResult.COMMITTED
					or not await _nominate(shell, true) or not _select(shell.get_node("%FirstRune"), &"R01")):
				_fail("cold purchase, P16 nomination and ordinary Bleed preparation")
				return
			await _learn(shell, profile, discovery.digest)


func _purchase(shell: Node, profile: ProfileStore, digest: String) -> void:
	var opening := _balance(profile)
	var panel := await _equipment(shell)
	if panel == null or panel._offer.price.native_at_scale(0) != PRICE:
		_fail("the Lingering Essence shop offer")
		return
	if opening < PRICE:
		var unchanged := profile.checkpoint()
		_press(panel._buy)
		if not panel._buy.disabled or profile.checkpoint() != unchanged:
			_fail("purchase refused with insufficient currency")
			return
		await _capture("insufficient.png")
	_press(panel._back)
	var funded := opening
	var funding: Array[Dictionary] = []
	while funded < PRICE:
		if not _start(shell) or not await _earn_first():
			_fail("earn funding through the ordinary starter fight")
			return
		var run := _run._setup.run_id
		if not await _leave(shell) or _balance(profile) != funded + 3:
			_fail("exact funding through ordinary settlement")
			return
		funded = _balance(profile)
		funding.append({"run": run, "balance": funded})
	panel = await _equipment(shell)
	if panel == null or panel._buy.disabled:
		_fail("funded shop offer")
		return
	var generation: int = profile.checkpoint().generation
	_press(panel._buy)
	await get_tree().process_frame
	_press(panel._buy)
	if (shell._progression.access_to(POWER) != ProfileProgression.Access.OWNED or not panel._buy.disabled
			or _balance(profile) != funded - PRICE or profile.checkpoint().generation != generation + 1):
		_fail("exactly one personal purchase")
		return
	await _capture("owned.png")
	_finish(profile, {"discovery": digest, "opening": opening, "funded": funded, "price": PRICE,
		"funding": funding, "balance": _balance(profile), "generation": generation + 1})


func _learn(shell: Node, profile: ProfileStore, digest: String) -> void:
	for attempt: int in range(1, 49):
		if not _start(shell):
			break
		var queue: RunRewardQueue = _run.authority._seats[PLAYER].powers
		if (queue.rank(POWER) != 0 or queue._preparation.candidates()[0] != POWER
				or not await _earn_first()):
			break
		var offer := _run.authority.reward_offer(PLAYER, 1)
		if offer != null and offer.options.get(POWER) == 1:
			_press(_run._reward_button)
			await get_tree().process_frame
			var card := _button(_run._reward_panel, "Lingering Essence %s Rank 1" % char(183))
			if card == null:
				break
			_press(card)
			if not await _until(_run, func() -> bool: return queue.rank(POWER) == 1, 8):
				break
			var rear := _foe_at(_run.authority, SECOND)
			if not rear.is_finite():
				break
			_move(_run, rear - Vector2(27.0, 0.0))
			if not await _until(_run, _see_extended_bleed, 150):
				break
			var run := _run._setup.run_id
			await _capture("extended-bleed.png")
			if not await _leave(shell):
				break
			_finish(profile, {"discovery": digest, "attempt": attempt, "run": run, "rank": 1,
				"earned": offer.earned_at, "application": _application, "balance": _balance(profile)})
			return
		if not await _leave(shell):
			break
	_fail("earn, apply and use Lingering Essence rank one")


func _see_extended_bleed() -> bool:
	var closed := _run.authority.closed_result()
	for outcome: Dictionary in closed.get("outcomes", []):
		if (outcome.get("family") != SWORD or outcome.get("target") != SECOND
				or outcome.get("owner") != PLAYER or not outcome.get("damage", false)
				or outcome.get("eliminated", false)):
			continue
		var at: int = outcome.at
		var ledger: CombatBleedLedger = _run.authority._kernel._bleeds.get(SECOND)
		var origin := CombatOrigin.new()
		origin.owner = PLAYER
		if (ledger != null and ledger.capture(CombatInstant.at_tick(at + 225)).has_owner(origin)
				and not ledger.capture(CombatInstant.at_tick(at + 226)).has_owner(origin)):
			_application = {"at": at, "through": at + 225, "target": SECOND}
			return true
	return false


func _earn_first() -> bool:
	var front := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[0])
	if not front.is_finite():
		return false
	_move(_run, front - Vector2(43.0, 0.0))
	return await _until(_run, func() -> bool: return _run._reward_button.visible, 160)


func _equipment(shell: Node) -> ProfileUpgradePanel:
	_press(shell.get_node("%OpenEquipment"))
	await get_tree().process_frame
	var panel: ProfileUpgradePanel = shell._upgrade_panel
	for index: int in panel._branches.item_count:
		if panel._branches.get_item_metadata(index) == POWER:
			panel._branches.select(index)
			panel._branches.item_selected.emit(index)
			return panel if panel.visible and panel._offer != null else null
	return null


func _nominate(shell: Node, owned: bool) -> bool:
	_press(shell.get_node("%ChooseCandidates"))
	await get_tree().process_frame
	var editor: RunProgressionPanel = shell._candidate_editor
	if editor._candidates.is_empty() or _select(editor._candidates[0], POWER) != owned:
		return false
	var action := "ApplyCandidates" if owned else "CancelCandidates"
	_press(editor.find_child(action, true, false))
	return not editor.visible


static func _select(control: OptionButton, id: StringName) -> bool:
	for index: int in control.item_count:
		if control.get_item_metadata(index) == id and not control.is_item_disabled(index):
			control.select(index)
			control.item_selected.emit(index)
			return true
	return false


func _start(shell: Node) -> bool:
	_press(shell.get_node("%StartSolo"))
	_run = shell._solo as SoloStarterRun
	return _run != null


func _leave(shell: Node) -> bool:
	_press(_run._end)
	await get_tree().process_frame
	_run = null
	return shell._solo == null


func _press(button: Button) -> void:
	_click(button.get_global_rect().get_center())


static func _balance(profile: ProfileStore) -> int:
	return profile.balance(ProfileShop.COMMON).native_at_scale(0)


func _finish(profile: ProfileStore, result: Dictionary) -> void:
	result["passed"] = _captures_ok and ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	result["passed"] = profile.close() and result["passed"]
	result["profile"] = _name
	result["mode"] = _mode
	print("WP21_P16_CAREER ", JSON.stringify(result))
	get_tree().quit(0 if result["passed"] else 1)



func _fail(stage: String) -> void:
	print("WP21_P16_CAREER ", JSON.stringify({"passed": false, "mode": _mode, "profile": _name, "stage": stage}))
	get_tree().quit(1)
