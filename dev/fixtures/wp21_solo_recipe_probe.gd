extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## A controlled legal recipe with ordinary authored combat and viewport choices.

const RecipeRoom := preload("res://dev/fixtures/wp23_signed_recipe_room_probe.gd")
const RECIPE := RecipeRoom.RECIPE
const BASE := RecipeRoom.BASE
const CLAIM := ProfileStore.CommitResult.COMMITTED


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE_ID
	_click(shell.get_node("%OpenProfile").get_global_rect().get_center())
	await get_tree().process_frame
	var store: ProfileStore = shell._profile
	var catalog := RecipeRoom._recipe_catalog()
	if store == null or not _configure_preparation(shell, store, catalog):
		_fail("fixture catalog and prepared Lance slot")
		return
	_click(shell.get_node("%StartSolo").get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null or not await _until(run, func() -> bool: return run.authority.next_tick() >= 6, 90):
		_fail("open the ordinary solo shell")
		return
	var authority := run.authority
	var anchor := run._floor.module_center(WorldTopology.ANCHORS[0])
	var center := Vector2(anchor.x, anchor.y)
	if not await _fight(run, SoloStarterRun.OPENING_ENEMIES, []):
		_fail("clear starter pair")
		return
	if not await _fight(run, SoloStarterRun.FOLLOWUP_ENEMIES,
			[center, center + Vector2(run._followup_direction) * 240.0]):
		_fail("clear authored follow-up")
		return
	if not await _fight(run, run._wildborn_members, [center, center + Vector2(run._wildborn_direction) * 240.0]):
		_fail("clear authored Wildborn group")
		return
	var offer := authority.reward_offer(PLAYER, 6)
	if offer == null or offer.evolution != RECIPE or not run._reward_button.visible:
		_fail("earn the sixth, recipe-eligible reward")
		return
	_click(run._reward_button.get_global_rect().get_center())
	await get_tree().process_frame
	var later := _button(run._reward_panel, "Choose later")
	if later == null:
		_fail("defer the recipe")
		return
	_click(later.get_global_rect().get_center())
	if not await _inspect(run, false, "unknown.png"):
		_fail("offer and deferral leave the recipe hidden")
		return
	_click(run._reward_button.get_global_rect().get_center())
	await get_tree().process_frame
	var recipe := _button(run._reward_panel, RecipeRoom.RECIPE_CARD)
	if recipe == null or authority.reward_offer(PLAYER, 6).earned_at != offer.earned_at:
		_fail("reopen the original offer")
		return
	var limited := "capacity" in OS.get_cmdline_user_args()
	if limited:
		run._replay_inputs._expanded_bytes = SoloReplayInputs.MAX_EXPANDED_INPUT_BYTES
	var tick := authority.next_tick()
	var run_id := run._setup.run_id
	_click(recipe.get_global_rect().get_center())
	if run._progression.recipe(RECIPE) != null or not await _until(run, func() -> bool:
			return run._progression.recipe(RECIPE) != null, 90):
		_fail("publish the personally earned recipe after closing the tick")
		return
	var receipt := store.lookup_claim(ProfileProgression.verified_recipe_claim(RECIPE))
	if (receipt.status != CLAIM or authority._progression.active_power_form(PLAYER, BASE) != RECIPE
			or store.verified_frontier(String(run_id)).get("tick") != tick
			or run._replay_inputs.capacity_exhausted() != limited
			or not await _inspect(run, true, "verified.png")):
		_fail("verified sidebar, installed form and exact receipt")
		return
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var passed: bool = shell._solo == null and _captures_ok and (
		ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR)
	print("WP21_SOLO_RECIPE ", JSON.stringify({"passed": passed, "limited": limited, "run": run_id,
		"tick": tick, "operation": receipt.id, "digest": receipt.digest}))
	get_tree().quit(0 if passed else 1)


func _configure_preparation(shell: Node, store: ProfileStore, catalog: DefinitionCatalog) -> bool:
	var budget := ProfileMutation.new()
	budget.id = "fixture-recipe-preparation"
	budget.rules = String(SoloStarterRun.RULES)
	budget.catalog = String(catalog.revision)
	budget.deltas[ProfileShop.COMMON] = Quantity.from_count(RunPreparation.UPGRADE_STATS.size())
	if store.commit(budget).status != CLAIM:
		return false
	var offers: Array[ProfileShop.Offer] = []
	for stat: StringName in RunPreparation.UPGRADE_STATS:
		var upgrade := ProfileShop.Offer.new()
		upgrade.id = stat
		upgrade.rank = 1
		upgrade.account = ProfileShop.COMMON
		upgrade.price = Quantity.from_count(1)
		upgrade.basis_points = RunPreparation.UPGRADE_CAP_BASIS_POINTS
		offers.append(upgrade)
	shell._catalog = catalog
	shell._progression = ProfileProgression.open(store, catalog)
	shell._shop = ProfileShop.open(store, catalog, String(SoloStarterRun.RULES), offers)
	if shell._progression == null or shell._shop == null:
		return false
	for upgrade: ProfileShop.Offer in offers:
		if shell._shop.buy("fixture-" + String(upgrade.id), upgrade.id, 1).status != CLAIM:
			return false
	var candidates: Array[StringName] = [BASE, &"", &"", &"", &"", &"", &"", &"", &"", &""]
	shell._candidate_pool = candidates
	return (_select(shell.get_node("%WeaponChoice"), &"W02")
		and _select(shell.get_node("%FirstRune"), &"R01")
		and _select(shell.get_node("%SecondRune"), &"R03"))


static func _select(control: OptionButton, id: StringName) -> bool:
	for index: int in control.item_count:
		if control.get_item_metadata(index) == id:
			control.select(index)
			control.item_selected.emit(index)
			return true
	return false


func _fight(run: SoloStarterRun, foes: Array[StringName], route: Array[Vector2]) -> bool:
	var authority := run.authority
	for step: int in 950:
		if authority.enemies_defeated(foes):
			return true
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			break
		var rank := authority._seats[PLAYER].powers.rank(BASE)
		if rank < RunRewardQueue.MAX_RANK and run._reward_button.visible:
			_click(run._reward_button.get_global_rect().get_center())
			await get_tree().process_frame
			var card := _button(run._reward_panel, "Spectral Lance · Rank %d" % (rank + 1))
			if card == null:
				print("WP21_SOLO_RECIPE_REWARD missing rank ", rank + 1, " at tick ", authority.next_tick(),
					" pending ", authority.reward_ordinals(PLAYER), " shown ", run._shown_reward)
				return false
			_click(card.get_global_rect().get_center())
		if step % 8 == 0:
			var at := Vector2(view.player.at.x, view.player.at.y)
			if not route.is_empty() and at.distance_to(route.front()) < 9.0:
				route.pop_front()
			var goal := at
			if not route.is_empty():
				goal = route.front()
			else:
				for id: StringName in foes:
					var point := authority._geometry.circle_center(id, 0)
					if point != null and not authority.enemies_defeated([id]):
						goal = Vector2(point.x, point.y)
						break
			var distance := 96.0
			var nearest := Vector2.INF
			for fighter: StarterEncounter.Fighter in view.others:
				var point := Vector2(fighter.at.x, fighter.at.y)
				var separation := at.distance_to(point)
				if fighter.hp.sign_value > 0 and separation < distance:
					nearest = point
					distance = separation
			if nearest.is_finite():
				goal = nearest + (at - nearest).normalized() * 78.0
				if distance < 84.0 and view.manual_ready:
					_click(run._stage.to_global(nearest))
			_move(run, at + (goal - at).limit_length(140.0))
		await get_tree().physics_frame
	print("WP21_SOLO_RECIPE_FIGHT ", JSON.stringify({"foes": foes, "tick": authority.next_tick(),
		"level": authority._progression.level(), "fault": authority.fault(), "route_remaining": route.size()}))
	return false


func _inspect(run: SoloStarterRun, verified: bool, capture: String) -> bool:
	_click(run._recipes_button.get_global_rect().get_center())
	await get_tree().process_frame
	var panel := run._recipes
	if panel == null or not panel.is_visible_in_tree() or not _shows(panel, verified):
		return false
	await _capture(capture)
	_click(panel._back.get_global_rect().get_center())
	return not panel.visible


static func _shows(panel: ProfileCodexPanel, verified: bool) -> bool:
	if not verified:
		return (panel._entries.item_count == 0 and panel._title.text == "No recipes discovered."
			and panel._requirements.text.is_empty())
	return (panel._entries.item_count == 1 and panel._entries.get_item_metadata(0) == RECIPE
		and panel._status.text == "Personally verified" and panel._requirements.text.contains("Spectral Lance")
		and panel._requirements.text.contains("Force"))


func _read_back() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 5:
		_fail("read-solo run tick mode digest")
		return
	var run_id := StringName(args[1])
	var tick := args[2].to_int()
	var limited := args[3] == "capacity"
	var catalog := RecipeRoom._recipe_catalog()
	var store := ProfileStore.new()
	if store.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold recipe profile")
		return
	var claim := ProfileProgression.verified_recipe_claim(RECIPE)
	var receipt := store.lookup_claim(claim)
	var replay := SoloStarterRun.replay_discoveries(store, catalog, run_id)
	var settlement := SoloStarterRun.read_discovery_settlement(store, catalog, run_id, receipt.id)
	var expected := [{"owner": PLAYER, "recipe": RECIPE, "ordinal": 6, "tick": tick}]
	var passed := (receipt.status == CLAIM and receipt.digest == args[4]
		and ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR)
	passed = passed and ((replay.is_empty() and settlement.get("facts") == expected
		and settlement.get("tick") == tick) if limited else
		(settlement.is_empty() and replay.get("recipes") == expected))
	var panel := preload("res://src/presentation/profile_codex_panel.tscn").instantiate() as ProfileCodexPanel
	add_child(panel)
	panel.configure_recipe_sidebar()
	passed = passed and panel.show_profile(ProfileProgression.open(store, catalog), catalog, REPLAY_ROSTER.display_names)
	passed = passed and _shows(panel, true) and store.close()
	passed = passed and store.open("recipe-observer") == ProfileStore.OpenResult.OPENED
	passed = passed and panel.show_profile(ProfileProgression.open(store, catalog), catalog, REPLAY_ROSTER.display_names)
	passed = passed and _shows(panel, false) and store.close()
	print("WP21_SOLO_RECIPE_COLD ", JSON.stringify({"passed": passed, "limited": limited, "run": run_id,
		"tick": tick, "operation": receipt.id, "digest": receipt.digest}))
	get_tree().quit(0 if passed else 1)
