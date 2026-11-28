extends "res://dev/fixtures/wp21_rune_entry_probe.gd"
## Exercise paid stat upgrades through the native menu and reopen the profile.

const FUNDED := "wp21-shop-funded"
const FRESH := "wp21-shop-fresh"
const EQUIPMENT := "wp21-equipment-funded"
const UNDISCOVERED := "wp21-equipment-fresh"


func _ready() -> void:
	if "read-upgrades" in OS.get_cmdline_user_args():
		_read_upgraded_profile(true)
	elif "read-equipment" in OS.get_cmdline_user_args():
		_read_equipment_profile(true)
	else:
		super._ready()


func _exercise() -> void:
	if "equipment" in OS.get_cmdline_user_args():
		await _exercise_equipment()
		return
	var fresh := SHELL.instantiate()
	get_tree().root.add_child(fresh)
	await get_tree().process_frame
	var panel := await _open_shop(fresh, FRESH)
	if panel == null or panel._branches.item_count != 7 or not panel._buy.disabled:
		_fail("fresh branch availability")
		return
	var fresh_store: ProfileStore = fresh._profile
	var prior := fresh_store.checkpoint()
	_click(panel._buy.get_global_rect().get_center())
	if fresh_store.checkpoint() != prior or not panel._status.text.contains("Insufficient"):
		_fail("unfunded purchase")
		return
	await _capture("fresh.png")
	_click(panel._back.get_global_rect().get_center())
	await get_tree().process_frame
	if not (await _enter_and_return(fresh, 100, 100.0)):
		_fail("zero-upgrade run")
		return
	fresh.queue_free()
	await get_tree().process_frame
	if not _fund_profile():
		_fail("fixture funding")
		return
	var funded := SHELL.instantiate()
	get_tree().root.add_child(funded)
	await get_tree().process_frame
	panel = await _open_shop(funded, FUNDED)
	if panel == null or panel._buy.disabled or panel._offer.rank != 1:
		_fail("funded quote")
		return
	var shop: ProfileShop = funded._shop
	var profile: ProfileStore = funded._profile
	for rank: int in range(1, 5):
		var expected := ProfileShop.RARE if rank == 4 else ProfileShop.COMMON
		if panel._offer == null or panel._offer.rank != rank or panel._offer.account != expected or panel._buy.disabled:
			_fail("rank prerequisite or currency")
			return
		if rank == 4:
			await _capture("rare.png")
		_click(panel._buy.get_global_rect().get_center())
		await get_tree().process_frame
		if shop.upgrade_rank(&"maximum_hp") != rank:
			_fail("confirmed rank")
			return
	if not panel._buy.disabled or panel._price.text != "Maximum rank":
		_fail("finite ranks")
		return
	await _capture("maximum.png")
	_click(panel._branches.get_global_position() + Vector2(18, 18))
	for index: int in 4:
		_press(KEY_DOWN)
		await get_tree().process_frame
	if panel._offer == null or panel._offer.id != &"movement" or panel._offer.rank != 1:
		_fail("independent branch")
		return
	_click(panel._buy.get_global_rect().get_center())
	await get_tree().process_frame
	var common: int = profile.balance(ProfileShop.COMMON).native_at_scale(0)
	var rare: int = profile.balance(ProfileShop.RARE).native_at_scale(0)
	if common != 36 or rare != 0 or shop.upgrade_rank(&"movement") != 1:
		_fail("settlement")
		return
	_press(KEY_ESCAPE)
	await get_tree().process_frame
	if not (await _enter_and_return(funded, 120, 105.0)):
		_fail("upgraded entry")
		return
	funded.queue_free()
	await get_tree().process_frame
	_read_upgraded_profile()


func _open_shop(shell: Node, id: String, equipment: bool = false) -> ProfileUpgradePanel:
	var name_field := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	name_field.text = id
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	var menu := shell.get_node("%OpenEquipment" if equipment else "%OpenUpgrades") as Button
	if not menu.is_visible_in_tree():
		return null
	if equipment:
		var first := shell.get_node("%FirstRune") as OptionButton
		if &"R05" in _items(first) or not (await _choose(first, _items(first).find(&"R01"))):
			return null
	_click(menu.get_global_rect().get_center())
	await get_tree().process_frame
	var panel := shell.get_node("PermanentUpgrades") as ProfileUpgradePanel
	return panel if panel.is_visible_in_tree() else null


func _exercise_equipment() -> void:
	var fresh := SHELL.instantiate()
	get_tree().root.add_child(fresh)
	await get_tree().process_frame
	var panel := await _open_shop(fresh, UNDISCOVERED, true)
	if panel == null or panel._branches.item_count != 0 or not panel._buy.disabled:
		_fail("unknown equipment appeared")
		return
	await _capture("equipment-empty.png")
	fresh.queue_free()
	await get_tree().process_frame
	var store := ProfileStore.new()
	if store.open(EQUIPMENT) != ProfileStore.OpenResult.OPENED:
		_fail("equipment funding")
		return
	var seed := ProfileMutation.new()
	seed.id = "fixture/native-equipment-funding"
	seed.rules = "wp21-equipment-fixture"
	seed.catalog = "wp21-equipment-fixture"
	seed.deltas[ProfileShop.COMMON] = Quantity.from_count(25)
	seed.claims = ["progression/discovery/R05"]
	var funded := store.commit_confirmed(seed).status == ProfileStore.CommitResult.COMMITTED
	if not store.close() or not funded:
		_fail("equipment discovery")
		return
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	panel = await _open_shop(shell, EQUIPMENT, true)
	if (panel == null or panel._branches.item_count != 1 or panel._offer == null or panel._offer.id != &"R05"
			or panel._price.text != "18 common currency" or panel._buy.disabled):
		_fail("equipment quote")
		return
	await _capture("equipment-discovered.png")
	_click(panel._buy.get_global_rect().get_center())
	await get_tree().process_frame
	if panel._rank.text != "Owned" or not panel._buy.disabled:
		_fail("equipment receipt")
		return
	await _capture("equipment-owned.png")
	_click(panel._back.get_global_rect().get_center())
	await get_tree().process_frame
	var first := shell.get_node("%FirstRune") as OptionButton
	var second := shell.get_node("%SecondRune") as OptionButton
	var frost := _items(second).find(&"R05")
	if first.get_selected_metadata() != &"R01" or frost < 0 or not (await _choose(second, frost)):
		_fail("confirmed preparation")
		return
	var start := shell.get_node("%StartSolo") as Button
	_click(start.get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null:
		_fail("equipped run")
		return
	run.set_physics_process(false)
	var seat: StarterEncounter.Seat = run.authority._seats[SoloStarterRun.SEAT]
	if not seat.combat._frost_equipped or not seat.combat._bleed_equipped:
		_fail("frozen equipment")
		return
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._solo != null:
		_fail("equipment run exit")
		return
	shell.queue_free()
	await get_tree().process_frame
	_read_equipment_profile()


func _read_equipment_profile(cold: bool = false) -> void:
	var store := ProfileStore.new()
	if store.open(EQUIPMENT) != ProfileStore.OpenResult.OPENED:
		_fail("equipment cold reopen")
		return
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var authored := preload("res://src/catalog/starter_upgrade_offers.tres")
	var shop := ProfileShop.open(store, catalog, "V42.6/R1", authored.build(catalog))
	var balance: int = store.balance(ProfileShop.COMMON).native_at_scale(0)
	var ids := shop.equipment_ids()
	var owned := shop.equipment_access(&"R05") == ProfileProgression.Access.OWNED
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := store.close() and _captures_ok and ids == [&"R05"] and owned and clear and balance == 7
	var label := "WP21_EQUIPMENT_READ " if cold else "WP21_EQUIPMENT "
	print(label, JSON.stringify({"passed": passed, "equipment": ids, "owned": owned, "common": balance, "clear": clear}))
	get_tree().quit(0 if passed else 1)


func _enter_and_return(shell: Node, hp: int, speed: float) -> bool:
	var start := shell.get_node("%StartSolo") as Button
	if not start.is_visible_in_tree():
		return false
	_click(start.get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null:
		return false
	var view := run.authority.view_for(SoloStarterRun.SEAT)
	var movement := run.authority.movement_state(SoloStarterRun.SEAT, 1, 1)
	if view == null or movement == null or view.player.hp.native_at_scale(0) != hp or not is_equal_approx(movement.speed, speed):
		return false
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	return shell._solo == null


static func _fund_profile() -> bool:
	var store := ProfileStore.new()
	if store.open(FUNDED) != ProfileStore.OpenResult.OPENED:
		return false
	var mutation := ProfileMutation.new()
	mutation.id = "fixture/native-shop-funding"
	mutation.rules = "wp21-upgrades-fixture"
	mutation.catalog = "wp21-upgrades-fixture"
	mutation.deltas = {ProfileShop.COMMON: Quantity.from_count(150), ProfileShop.RARE: Quantity.from_count(3)}
	var result := store.commit_confirmed(mutation)
	return store.close() and result.status == ProfileStore.CommitResult.COMMITTED


func _read_upgraded_profile(cold: bool = false) -> void:
	var store := ProfileStore.new()
	if store.open(FUNDED) != ProfileStore.OpenResult.OPENED:
		_fail("cold reopen")
		return
	var catalog: DefinitionCatalog = preload("res://src/catalog/starter_roster.tres").compile()
	var authored: StarterUpgradeOffers = preload("res://src/catalog/starter_upgrade_offers.tres")
	var shop := ProfileShop.open(store, catalog, "V42.6/R1", authored.build())
	var common: int = store.balance(ProfileShop.COMMON).native_at_scale(0)
	var rare: int = store.balance(ProfileShop.RARE).native_at_scale(0)
	var hp := shop.upgrade_rank(&"maximum_hp")
	var speed := shop.upgrade_rank(&"movement")
	var short := shop.upgrade_rank(&"base_damage")
	var passed := (common == 36 and rare == 0 and hp == 4 and speed == 1 and short == 0
		and _captures_ok and ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR)
	passed = store.close() and passed
	var facts := {"passed": passed, "common": common, "rare": rare, "hp_rank": hp, "movement_rank": speed,
		"base_damage_rank": short}
	if cold:
		print("WP21_UPGRADES_READ ", JSON.stringify(facts))
	else:
		facts.merge({"unfunded_refused": true, "zero_upgrade_entry": [100, 100], "upgraded_entry": [120, 105]})
		print("WP21_UPGRADES ", JSON.stringify(facts))
	get_tree().quit(0 if passed else 1)


func _fail(stage: String) -> void:
	print("WP21_UPGRADES ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
