extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Controlled one-card pool and XP pacing with normal authenticated choices.

const RECIPE := &"E04B"
const BASE := &"P04"
const RECIPE_CARD := "E04B · Evolution"
const SOURCE := preload("res://src/catalog/starter_roster.tres")

var _learner: String
var _inspect_sidebar: bool


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 4 and args[0] == "cold":
		_cold(args[1], args[2] == "verified", args[3])
		return
	_learner = OS.get_environment("AGIP_RECIPE_LEARNER")
	_inspect_sidebar = OS.get_environment("AGIP_RECIPE_INSPECTION") == "1"
	if _learner not in ["host", "guest"]:
		get_tree().quit(1)
		return
	super._ready()


func _choose_shared_preparation() -> bool:
	_app._catalog = _recipe_catalog()
	_app._progression = ProfileProgression.open(_app._profile, _app._catalog)
	_app._shop = ProfileShop.open(_app._profile, _app._catalog, String(SoloStarterRun.RULES), [])
	await get_tree().process_frame
	return (_app._progression != null and _app._shop != null
		and _select(_app.get_node("%FirstRune"), &"R03")
		and _select(_app.get_node("%WeaponChoice"), &"W02"))


func _exercise_opening_manual() -> bool:
	return false


func _opening_manual_complete() -> bool:
	return true


func _play_and_choose(label: String) -> bool:
	if label == "host":
		# Preserve the opening XP award. Pace later offers after both prior ranks close.
		var authority := _play._authority
		for enemy: StringName in authority._enemy_experience.keys():
			if enemy != SoloStarterRun.OPENING_ENEMIES[0]:
				authority._enemy_experience.erase(enemy)
	if not await super._play_and_choose(label):
		return _failed_recipe("initial ordinary reward")

	for ordinal: int in range(2, 7):
		if label == "host" and not await _supply_after_previous_choice(ordinal):
			return _failed_recipe("advance controlled XP at offer %d" % ordinal)
		if not await _until(func() -> bool: return ordinal in _play._ordinals() and _play._reward.visible, 6500):
			return _failed_recipe("visible offer %d" % ordinal)
		_press(_play._reward)
		await get_tree().process_frame
		await get_tree().process_frame
		if ordinal == 6:
			return await _choose_recipe(label)
		var card := _card("Spectral Lance · Rank %d" % ordinal)
		if card == null:
			return _failed_recipe("missing rank %d" % ordinal)
		_press(card)
		if not await _until(func() -> bool: return ordinal not in _play._ordinals(), 6500):
			return _failed_recipe("rank %d did not close" % ordinal)
	return false


func _supply_after_previous_choice(ordinal: int) -> bool:
	var authority := _play._authority
	var progression := authority._progression
	var host := SharedStarterOpening.HOST
	var guest := SharedStarterOpening.GUEST
	if not await _until(func() -> bool:
			return (progression.reward_queue(host).rank(BASE) == ordinal - 1
				and progression.reward_queue(guest).rank(BASE) == ordinal - 1), 6500):
		return false
	if progression.level() > ordinal:
		return true
	if progression.level() != ordinal:
		return false
	var needed := PartyProgression.xp_to_next(ordinal).subtract(progression.carried_xp())
	return progression.grant_xp(StringName("fixture/recipe-xp/%d" % ordinal), needed,
		authority.next_tick()) == PartyProgression.Award.APPLIED


func _choose_recipe(label: String) -> bool:
	var card := _card(RECIPE_CARD)
	var store: ProfileStore = _app._profile
	var progression: ProfileProgression = _app._progression
	var claim := progression.recipe_claim(RECIPE, ProfileProgression.Knowledge.VERIFIED)
	if card == null or progression.recipe(RECIPE) != null or not await _capture(label + "-recipe-offered.png"):
		return _failed_recipe("private unverified offer")
	if _inspect_sidebar:
		if not await _check_passive_opening(label):
			return false
		card = _card(RECIPE_CARD)
		if card == null:
			return _failed_recipe("offer unavailable after inspection")
	var chooses := label == _learner
	if chooses:
		_press(card)
		if _inspect_sidebar:
			_press(_play._recipes_button)
			if not _sidebar_shows(false):
				return _failed_recipe("sidebar exposed uncommitted choice")
		if not await _until(func() -> bool: return progression.recipe(RECIPE) != null, 6500):
			return _failed_recipe("personal recipe application")
		var receipt := store.lookup_claim(claim)
		if receipt.status != ProfileStore.CommitResult.COMMITTED or not _write("recipe-operation", receipt.id):
			return _failed_recipe("personal receipt")
	else:
		var defer := _card("Choose later")
		if defer == null:
			return _failed_recipe("defer recipe")
		_press(defer)
		if _inspect_sidebar:
			_press(_play._recipes_button)
		if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("recipe-operation")), 7000):
			return _failed_recipe("selector did not commit")
		if progression.recipe(RECIPE) != null:
			return _failed_recipe("observer acquired the recipe")
	var operation := FileAccess.get_file_as_string(_folder.path_join("recipe-operation"))
	var ack := ""
	var tick := 0
	if label == "host":
		var frontier := store.verified_frontier(String(_play._binding.run_id))
		var proof: Array = bytes_to_var(frontier["image"])
		var seat := SharedStarterOpening.HOST if chooses else SharedStarterOpening.GUEST
		tick = frontier["tick"]
		var facts: Array = proof[5]
		var owns := facts.any(func(fact: Dictionary) -> bool:
			return (fact.get("owner") == seat and fact.get("recipe") == RECIPE
				and fact.get("ordinal") == 6 and fact.get("tick") == tick))
		if not owns:
			return _failed_recipe("receipt-bound selection proof")
		if not chooses:
			ack = "ack/" + operation.trim_prefix("apply/")
			if not await _until(func() -> bool: return store.lookup(ack).status == ProfileStore.CommitResult.COMMITTED, 6500):
				return _failed_recipe("guest acknowledgement")
	if _inspect_sidebar:
		if not await _until(_sidebar_shows.bind(chooses), 2000):
			return _failed_recipe("sidebar did not project personal knowledge")
		var visible_tick := _play._view.tick
		if not await _until(func() -> bool: return _play._view.tick > visible_tick, 2000):
			return _failed_recipe("timeline stalled with sidebar open")
		if not await _capture(label + "-recipe-final.png"):
			return _failed_recipe("final sidebar capture")
		_press(_play._recipes._back)
		if _play._recipes.visible or not _play._recipes_button.visible:
			return _failed_recipe("sidebar close")
		print("WP21_RECIPE_SIDEBAR ", label, " ", "verified" if chooses else "unknown",
			" advancing from ", visible_tick, " to ", _play._view.tick)
	print("WP23_SIGNED_RECIPE ", JSON.stringify({"role": label, "verified": chooses, "tick": tick,
		"run": _play._binding.run_id, "operation": operation, "ack": ack}))
	return true


func _check_passive_opening(label: String) -> bool:
	_passive_trace("before click")
	_press(_play._recipes_button)
	_passive_trace("after click")
	if _play._panel.visible or not _play._reward.visible or not _sidebar_shows(false):
		return _failed_recipe("passive opening and unknown recipe")
	var tick := _play._view.tick
	if not await _until(func() -> bool: return _play._view.tick >= tick + 6, 4000):
		_passive_trace("view wait expired")
		return _failed_recipe("view stalled during passive inspection")
	_passive_trace("view advanced")
	if not await _capture(label + "-recipe-before.png"):
		return _failed_recipe("passive recipe capture")
	_press(_play._reward)
	await get_tree().process_frame
	_passive_trace("offer reopened")
	if not _play._panel.visible or _play._recipes.visible or not _play._recipes_button.visible:
		return _failed_recipe("return to the frozen offer")
	return true


func _passive_trace(boundary: String) -> void:
	var movement := _play._movement.confirmed_scope()
	print("WP21_RECIPE_PHASE ", JSON.stringify({"boundary": boundary, "role": _role,
		"view": _play._view.tick, "movement": movement.state.tick if movement != null else -1,
		"ending": _play._ending, "network": _play._network, "reward": _play._reward.visible,
		"offer": _play._panel.visible, "unknown": _sidebar_shows(false), "pending": _play._ordinals()}))


func _sidebar_shows(verified: bool) -> bool:
	var sidebar := _play._recipes
	if sidebar == null or not sidebar.is_visible_in_tree() or _play._recipes_button.visible:
		return false
	if verified:
		return (sidebar._entries.item_count == 1 and sidebar._entries.get_item_metadata(0) == RECIPE
			and sidebar._title.text == String(RECIPE) and sidebar._status.text == "Personally verified"
			and sidebar._requirements.text.contains("Spectral Lance")
			and sidebar._requirements.text.contains("Force"))
	return (sidebar._entries.item_count == 0 and sidebar._title.text == "No recipes discovered."
		and sidebar._status.text.is_empty() and sidebar._requirements.text.is_empty())


func _card(title: String) -> Button:
	for child: Node in _play._panel._content.get_children():
		if child is Button and child.text == title:
			return child
	return null


func _failed_recipe(reason: String) -> bool:
	print("WP23_SIGNED_RECIPE_FAILED ", _role, " ", reason)
	return false


func _cold(profile: String, expected: bool, ack: String) -> void:
	var store := ProfileStore.new()
	if store.open(profile) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var progression := ProfileProgression.open(store, _recipe_catalog())
	var claim := progression.recipe_claim(RECIPE, ProfileProgression.Knowledge.VERIFIED)
	var receipt := store.lookup_claim(claim)
	var known := progression.recipe(RECIPE) != null
	var acknowledged := ack == "none" or store.lookup(ack).status == ProfileStore.CommitResult.COMMITTED
	var passed := store.close() and known == expected and acknowledged
	print("WP23_SIGNED_RECIPE_COLD ", JSON.stringify({"profile": profile, "passed": passed,
		"verified": known, "operation": receipt.id, "digest": receipt.digest, "acknowledged": acknowledged}))
	get_tree().quit(0 if passed else 1)


static func _recipe_catalog() -> DefinitionCatalog:
	var form := CatalogEntry.new()
	form.id = RECIPE
	form.kind = CatalogEntry.Kind.EVOLUTION
	form.lifetime = CatalogEntry.Lifetime.RUN
	form.targeting = CatalogEntry.Targeting.AUTOMATIC
	form.eligibility = CatalogEntry.Eligibility.RUN_RECIPE
	form.source_family = BASE
	form.base = CatalogReference.new()
	form.base.target_id = BASE
	form.catalyst = CatalogReference.new()
	form.catalyst.target_id = &"R03"
	var entries: Array[CatalogEntry] = []
	for source: CatalogEntry in SOURCE.entries:
		var entry := source
		if source.kind == CatalogEntry.Kind.POWER and source.id != BASE:
			entry = source.duplicate()
			entry.eligibility = CatalogEntry.Eligibility.OWNERSHIP
		entries.append(entry)
	entries.append(form)
	return DefinitionCatalog.compile(&"fixture_signed_recipe", entries)
