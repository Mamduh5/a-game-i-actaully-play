extends "res://dev/fixtures/wp21_upgrades_probe.gd"
## Exercise all authored permanent ranks through the normal upgrade menu.

const CAPPED := "wp21-stat-caps"
const UNFUNDED := "wp21-stat-zero"
const FUND_COMMON := 1314
const FUND_RARE := 6
const COMMON_PRICES := [12, 30, 60, 120]
const RARE_BRANCHES := [&"maximum_hp", &"base_damage"]


func _ready() -> void:
	if "read-stat-caps" in OS.get_cmdline_user_args():
		_read_cold()
		return
	super._ready()


func _exercise() -> void:
	if not await _play_fresh():
		_fail("fresh profile refuses purchase and earns an ordinary choice")
		return
	if not _fund_exact_wallet():
		_fail("fund the controlled profile")
		return
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	var panel := await _open_shop(shell, CAPPED)
	if panel == null or panel._branches.item_count != ProfileShop.UPGRADE_STATS.size():
		_fail("normal menu exposes all authored branches")
		return
	var store: ProfileStore = shell._profile
	var shop: ProfileShop = shell._shop
	var prior := _prepare(shop, &"H01", &"W01")
	for index: int in panel._branches.item_count:
		panel._branches.item_selected.emit(index)
		var stat: StringName = panel._branches.get_item_metadata(index)
		if not await _buy_branch(panel, shop, store, stat):
			_fail("purchase or cap for %s" % stat)
			return
		if prior == null or prior.upgrade_basis_points(stat) != 0:
			_fail("original preparation retains the frozen benefit for %s" % stat)
			return
	await _capture("all-ranks-capped.png")
	_click(panel._back.get_global_rect().get_center())
	await get_tree().process_frame
	if not await _enter_upgraded(shell):
		_fail("equipped run receives all seven confirmed bonuses")
		return
	var facts := _wallet_receipts(store, shop)
	if facts.is_empty() or not _captures_ok:
		_fail("unique rank receipts and full exact debit")
		return
	print("WP21_STAT_CAPS ", JSON.stringify({"passed": true, "stats": facts, "fresh_earned": 3,
		"common": _amount(store, ProfileShop.COMMON), "rare": _amount(store, ProfileShop.RARE)}))
	get_tree().quit()


func _play_fresh() -> bool:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	var panel := await _open_shop(shell, UNFUNDED)
	if panel == null or not panel._buy.disabled:
		return false
	var store: ProfileStore = shell._profile
	var original := store.checkpoint()
	_click(panel._buy.get_global_rect().get_center())
	if store.checkpoint() != original or not panel._status.text.contains("Insufficient"):
		return false
	_click(panel._back.get_global_rect().get_center())
	await get_tree().process_frame
	_click(shell.get_node("%StartSolo").get_global_rect().get_center())
	var run: SoloStarterRun = shell._solo
	if run == null:
		return false
	var view := run.authority.view_for(SoloStarterRun.SEAT)
	if view.player.hp.native_at_scale(0) != 100:
		return false
	for _step: int in 150:
		if run._reward_button.visible:
			break
		if not run.authority.fault().is_empty():
			return false
		await get_tree().physics_frame
	if run.authority.reward_offer(SoloStarterRun.SEAT, 1) == null:
		return false
	await _capture("zero-upgrade-choice.png")
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var paid := _amount(store, ProfileShop.COMMON) == 3 and shell._solo == null
	shell.queue_free()
	await get_tree().process_frame
	return paid


func _buy_branch(panel: ProfileUpgradePanel, shop: ProfileShop, store: ProfileStore, stat: StringName) -> bool:
	var opening := store.checkpoint()
	var skipped := shop.buy("skip-%s" % stat, stat, 3)
	if skipped.status != ProfileStore.CommitResult.MISSING or store.checkpoint() != opening:
		return false
	for rank: int in range(1, 5):
		var rare := rank == 4 and stat in RARE_BRANCHES
		var account := ProfileShop.RARE if rare else ProfileShop.COMMON
		var price: int = 3 if rare else COMMON_PRICES[rank - 1]
		if (panel._offer == null or panel._offer.id != stat or panel._offer.rank != rank or panel._buy.disabled
				or panel._offer.account != account or panel._offer.price.native_at_scale(0) != price):
			return false
		var other := ProfileShop.COMMON if rare else ProfileShop.RARE
		var expected := _amount(store, account) - price
		var unchanged := _amount(store, other)
		var generation: int = store.checkpoint().generation + 1
		_click(panel._buy.get_global_rect().get_center())
		await get_tree().process_frame
		var receipt := store.lookup_claim(ProfileShop._key(stat, rank))
		if (receipt.status != ProfileStore.CommitResult.COMMITTED or receipt.generation != generation
				or _amount(store, account) != expected or _amount(store, other) != unchanged
				or shop.upgrade_rank(stat) != rank or shop.upgrade_basis_points(stat) != rank * 500):
			return false
	var at_cap := store.checkpoint()
	_click(panel._buy.get_global_rect().get_center())
	return (panel._offer == null and panel._buy.disabled and panel._price.text == "Maximum rank"
		and store.checkpoint() == at_cap and shop.quote(stat, 5) == null)


func _enter_upgraded(shell: Node) -> bool:
	var heroes: OptionButton = shell.get_node("%HeroChoice")
	var weapons: OptionButton = shell.get_node("%WeaponChoice")
	if not await _choose(heroes, _items(heroes).find(&"H03")) or not await _choose(weapons, _items(weapons).find(&"W02")):
		return false
	_click(shell.get_node("%StartSolo").get_global_rect().get_center())
	var run: SoloStarterRun = shell._solo
	if run == null:
		return false
	var preparation: RunPreparation = run.authority._seats[SoloStarterRun.SEAT].powers._preparation
	if preparation.hero != &"H03" or preparation.weapon != &"W02":
		return false
	for stat: StringName in ProfileShop.UPGRADE_STATS:
		if preparation.upgrade_basis_points(stat) != 2000:
			return false
	var view := run.authority.view_for(SoloStarterRun.SEAT)
	var motion := run.authority.movement_state(SoloStarterRun.SEAT, 1, 1)
	if view.player.hp.native_at_scale(0) != 120 or not is_equal_approx(motion.speed, 120.0):
		return false
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	return shell._solo == null


func _read_cold() -> void:
	var store := ProfileStore.new()
	if store.open(CAPPED) != ProfileStore.OpenResult.OPENED:
		_fail("cold controlled profile")
		return
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var authored := preload("res://src/catalog/starter_upgrade_offers.tres")
	var shop := ProfileShop.open(store, catalog, "V42.6/R1", authored.build(catalog))
	var facts := _wallet_receipts(store, shop)
	if facts.is_empty() or not store.close() or store.open(UNFUNDED) != ProfileStore.OpenResult.OPENED:
		_fail("cold controlled receipts or fresh profile")
		return
	var fresh := ProfileShop.open(store, catalog, "V42.6/R1", authored.build(catalog))
	for stat: StringName in ProfileShop.UPGRADE_STATS:
		if fresh.upgrade_rank(stat) != 0:
			_fail("fresh profile is independent")
			return
	var earned := _amount(store, ProfileShop.COMMON)
	if earned != 3 or not store.close():
		_fail("cold ordinary wallet")
		return
	print("WP21_STAT_CAPS_COLD ", JSON.stringify({"passed": true, "stats": facts, "fresh_earned": earned,
		"common": 0, "rare": 0}))
	get_tree().quit()


static func _wallet_receipts(store: ProfileStore, shop: ProfileShop) -> Dictionary:
	if (shop == null or _amount(store, ProfileShop.COMMON) != 0 or _amount(store, ProfileShop.RARE) != 0
			or ProfileOrdinarySession.reopen_status(store) != ProfileOrdinarySession.ReopenStatus.CLEAR):
		return {}
	var stats := {}
	for stat: StringName in ProfileShop.UPGRADE_STATS:
		if shop.upgrade_rank(stat) != 4 or shop.upgrade_basis_points(stat) != 2000:
			return {}
		var receipts: Array[Array] = []
		for rank: int in range(1, 5):
			var receipt := store.lookup_claim(ProfileShop._key(stat, rank))
			if receipt.status != ProfileStore.CommitResult.COMMITTED:
				return {}
			receipts.append([receipt.id, receipt.digest, receipt.generation])
		stats[stat] = receipts
	return stats


static func _prepare(shop: ProfileShop, hero: StringName, weapon: StringName) -> RunPreparation:
	var runes: Array[StringName] = [&"", &""]
	var candidates: Array[StringName] = []
	candidates.resize(RunPreparation.CANDIDATE_SLOTS)
	candidates.fill(&"")
	return shop.prepare(hero, weapon, runes, candidates)


static func _fund_exact_wallet() -> bool:
	var store := ProfileStore.new()
	if store.open(CAPPED) != ProfileStore.OpenResult.OPENED:
		return false
	var seed := ProfileMutation.new()
	seed.id = "fixture/native-stat-cap-funding"
	seed.rules = "wp21-stat-cap-fixture"
	seed.catalog = "wp21-stat-cap-fixture"
	seed.deltas = {ProfileShop.COMMON: Quantity.from_count(FUND_COMMON), ProfileShop.RARE: Quantity.from_count(FUND_RARE)}
	var funded := store.commit_confirmed(seed).status == ProfileStore.CommitResult.COMMITTED
	return store.close() and funded


static func _amount(store: ProfileStore, account: String) -> int:
	return store.balance(account).native_at_scale(0)
