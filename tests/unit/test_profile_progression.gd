extends GutTest

const STARTERS := preload("res://src/catalog/starter_roster.tres")
const RECIPES := preload("res://dev/fixtures/catalog_reciprocal.tres")
const STATUS := ProfileStore.CommitResult

class RefusableStore extends ProfileStore:
	var refuse_commit: bool
	var lose_commit_reply: bool
	var hide_reply: bool

	func _commit_io() -> bool:
		if refuse_commit:
			return false
		var committed := super._commit_io()
		if committed and lose_commit_reply:
			hide_reply = true
			return false
		return committed

	func lookup(operation: String) -> ProfileStore.Receipt:
		return _receipt(STATUS.UNKNOWN, operation) if hide_reply else super.lookup(operation)

var _catalog: DefinitionCatalog
var _scratch: DirAccess
var _alice: RefusableStore


func before_each() -> void:
	if not OS.has_feature("windows"):
		return
	var entries: Array[CatalogEntry] = []
	for entry: CatalogEntry in STARTERS.entries:
		if entry.id not in [&"P07", &"P12"]:
			entries.append(entry)
	entries.append_array(RECIPES.entries)
	entries.append(_definition(&"H99", CatalogEntry.Kind.HERO, CatalogEntry.Eligibility.OWNERSHIP))
	entries.append(_definition(&"R99", CatalogEntry.Kind.RUNE, CatalogEntry.Eligibility.DISCOVERY))
	_catalog = DefinitionCatalog.compile(&"wp21-fixture-v1", entries)
	_scratch = DirAccess.create_temp("agip-profile-progression")
	_alice = RefusableStore.new()
	assert_true(_catalog.is_valid(), str(_catalog.issues()))
	assert_eq(_alice.open("alice", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)


func after_each() -> void:
	if _alice != null:
		assert_true(_alice.close())


func test_discovery_and_paid_ownership_have_different_preparation_access() -> void:
	if not OS.has_feature("windows"):
		return
	var progression := ProfileProgression.open(_alice, _catalog)
	var shop := ProfileShop.open(_alice, _catalog, "rules-v1", _offers())
	assert_not_null(progression.prepare(&"H01", &"W01", [&"", &""], _empty_candidates()))
	assert_null(progression.prepare(&"H99", &"W01", [&"", &""], _empty_candidates()))
	assert_eq(progression.access_to(&"H99"), ProfileProgression.Access.LOCKED)
	assert_eq(shop.buy("locked", &"H99").status, STATUS.MISSING)
	assert_eq(_claim(_alice, "reached-hero-condition", progression.discovery_claim(&"H99")), STATUS.COMMITTED)
	assert_eq(_claim(_alice, "reached-rune-condition", progression.discovery_claim(&"R99")), STATUS.COMMITTED)
	assert_eq(progression.access_to(&"H99"), ProfileProgression.Access.DISCOVERED)
	assert_false(progression.preparation_unlocks().has(&"H99"))
	assert_true(progression.preparation_unlocks().has(&"R99"))
	assert_eq(shop.buy("too-poor", &"H99").status, STATUS.INSUFFICIENT)
	assert_eq(_fund(_alice, "initial-earnings", ProfileShop.COMMON, 30), STATUS.COMMITTED)
	var quote := shop.quote(&"H99", 0)
	quote.price = Quantity.from_count(1)
	var purchase := shop.buy("legal-purchase", &"H99")
	assert_eq(purchase.status, STATUS.COMMITTED)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 21)
	assert_eq(progression.access_to(&"H99"), ProfileProgression.Access.OWNED)
	assert_not_null(progression.prepare(&"H99", &"W01", [&"R99", &""], _empty_candidates()))
	assert_eq(shop.buy("other-request", &"H99").status, STATUS.CONFLICT)
	assert_true(_alice.close())
	assert_eq(_alice.open("alice", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var replay := shop.buy("legal-purchase", &"H99")
	assert_eq(replay.status, STATUS.DUPLICATE)
	assert_eq(replay.anchor, purchase.anchor)
	assert_eq(shop.buy("legal-purchase", &"movement", 1).status, STATUS.CONFLICT)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 21)
	assert_eq(progression.access_to(&"H99"), ProfileProgression.Access.OWNED)


func test_shop_refuses_another_profile_directory_with_the_same_local_name() -> void:
	if not OS.has_feature("windows"):
		return
	var original_root := _scratch.get_current_dir()
	var other_root := DirAccess.create_temp("agip-same-name-profile")
	var facts := ProfileProgression.open(_alice, _catalog)
	var shop := ProfileShop.open(_alice, _catalog, "rules-v1", _offers())
	assert_eq(_fund(_alice, "ordinary-earnings", ProfileShop.COMMON, 30), STATUS.COMMITTED)
	var original := shop.buy("original-rank", &"movement", 1)
	assert_eq(original.status, STATUS.COMMITTED)
	assert_true(_alice.close())
	assert_eq(_alice.open("alice", other_root.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(_fund(_alice, "ordinary-earnings", ProfileShop.COMMON, 30), STATUS.COMMITTED)
	assert_eq(_claim(_alice, "other-hero-discovered", facts.discovery_claim(&"H99")), STATUS.COMMITTED)
	assert_eq(facts.access_to(&"H99"), ProfileProgression.Access.UNAVAILABLE)
	assert_false(facts.has_discovery(&"H99"))
	assert_null(shop.quote(&"movement", 1))
	assert_null(shop.prepare(&"H01", &"W01", [&"", &""], _empty_candidates()))
	assert_eq(shop.buy("original-rank", &"movement", 1).status, STATUS.UNAVAILABLE)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 30)
	var other_shop := ProfileShop.open(_alice, _catalog, "rules-v1", _offers())
	assert_eq(other_shop.equipment_access(&"H99"), ProfileProgression.Access.DISCOVERED)
	assert_eq(other_shop.buy("other-hero", &"H99").status, STATUS.COMMITTED)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 21)

	assert_true(_alice.close())
	assert_eq(_alice.open("alice", original_root), ProfileStore.OpenResult.OPENED)
	assert_eq(facts.access_to(&"H99"), ProfileProgression.Access.LOCKED)
	var replay := shop.buy("original-rank", &"movement", 1)
	assert_eq(replay.status, STATUS.DUPLICATE)
	assert_eq(replay.anchor, original.anchor)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 24)


func test_rank_prerequisite_and_private_balances_hold_under_contending_requests() -> void:
	if not OS.has_feature("windows"):
		return
	var shop := ProfileShop.open(_alice, _catalog, "rules-v1", _offers())
	assert_eq(shop.upgrade_basis_points(&"movement"), 0)
	assert_eq(_fund(_alice, "common-award", ProfileShop.COMMON, 30), STATUS.COMMITTED)
	assert_eq(_fund(_alice, "rare-award", ProfileShop.RARE, 2), STATUS.COMMITTED)
	assert_eq(shop.buy("early-rank", &"movement", 2).status, STATUS.MISSING)
	assert_eq(shop.buy("first-rank", &"movement", 1).status, STATUS.COMMITTED)
	assert_eq(shop.buy("competing-rank", &"movement", 1).status, STATUS.CONFLICT)
	assert_eq(shop.upgrade_basis_points(&"movement"), 500)
	assert_eq(shop.buy("later-rank", &"movement", 2).status, STATUS.COMMITTED)
	assert_eq(shop.buy("exceeds-authored-cap", &"movement", 3).status, STATUS.INVALID)
	assert_eq(shop.upgrade_basis_points(&"movement"), 1000)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 24)
	assert_eq(_alice.balance(ProfileShop.RARE).native_at_scale(0), 0)
	var bob := ProfileStore.new()
	assert_eq(bob.open("bob", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var bob_shop := ProfileShop.open(bob, _catalog, "rules-v1", _offers())
	assert_eq(bob_shop.upgrade_basis_points(&"movement"), 0)
	assert_eq(bob_shop.buy("first-rank", &"movement", 1).status, STATUS.INSUFFICIENT)
	assert_true(bob.close())


func test_preparation_freezes_confirmed_personal_upgrades_and_recovers_the_earlier_run() -> void:
	if not OS.has_feature("windows"):
		return
	var offers := _offers()
	offers.append(_offer(&"maximum_hp", 1, ProfileShop.COMMON, 3, 250))
	var shop := ProfileShop.open(_alice, _catalog, "rules-v1", offers)
	var starter := shop.prepare(&"H01", &"W01", [&"", &""], _empty_candidates())
	assert_eq(starter.checkpoint().size(), 5)
	assert_eq(RunPreparation.reopen(_catalog, starter.checkpoint()).upgrade_basis_points(&"movement"), 0)
	assert_null(shop.prepare(&"H99", &"W01", [&"", &""], _empty_candidates()))
	assert_eq(_fund(_alice, "upgrade-common", ProfileShop.COMMON, 20), STATUS.COMMITTED)
	assert_eq(_fund(_alice, "upgrade-rare", ProfileShop.RARE, 2), STATUS.COMMITTED)
	assert_eq(shop.buy("move-one", &"movement", 1).status, STATUS.COMMITTED)
	assert_eq(shop.buy("health-one", &"maximum_hp", 1).status, STATUS.COMMITTED)
	var first := shop.prepare(&"H01", &"W01", [&"", &""], _empty_candidates())
	assert_eq(first.upgrade_basis_points(&"movement"), 500)
	assert_eq(first.upgrade_basis_points(&"maximum_hp"), 250)
	assert_eq(first.upgrade_basis_points(&"magical_defense"), 0)
	var setup := RunSetup.new()
	setup.run_id = &"prepared-upgrades"
	setup.authority_id = &"seat"
	setup.epoch = 1
	setup.rules_revision = &"rules-v1"
	setup.catalog_revision = _catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {&"seat": &"overworld"}
	var party := PartyProgression.begin(setup, {&"seat": first})
	var mutation := _mutation("prepared-early")
	mutation.frontier = party.frontier(0)
	assert_eq(_alice.commit_confirmed(mutation).status, STATUS.COMMITTED)
	assert_eq(shop.buy("move-two", &"movement", 2).status, STATUS.COMMITTED)
	assert_eq(first.upgrade_basis_points(&"movement"), 500)
	assert_true(_alice.close())
	assert_eq(_alice.open("alice", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var second := shop.prepare(&"H02", &"W02", [&"", &""], _empty_candidates())
	assert_eq(second.upgrade_basis_points(&"movement"), 1000)
	assert_eq(second.upgrade_basis_points(&"maximum_hp"), 250)
	var resumed := PartyProgression.reopen(setup, _catalog, _alice.frontier(String(setup.run_id)))
	assert_not_null(resumed)
	assert_eq(resumed.frontier(0).image, mutation.frontier.image)
	var altered := first.checkpoint()
	for invalid: Dictionary in [{&"movement": 2501}, {&"movement": 5.5}, {&"power_slots": 100}]:
		altered[5] = invalid
		assert_null(RunPreparation.reopen(_catalog, altered))
	assert_true(_alice.close())
	assert_eq(_alice.open("bob", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_null(shop.prepare(&"H01", &"W01", [&"", &""], _empty_candidates()))
	var bob := ProfileShop.open(_alice, _catalog, "rules-v1", offers)
	assert_eq(bob.prepare(&"H02", &"W02", [&"", &""], _empty_candidates()).upgrade_basis_points(&"movement"), 0)


func test_encounter_uses_frozen_profile_vitals_and_the_same_speed_for_host_and_prediction() -> void:
	if not OS.has_feature("windows"):
		return
	var offers := _offers()
	offers.append(_offer(&"maximum_hp", 1, ProfileShop.COMMON, 3, 250))
	offers.append(_offer(&"physical_defense", 1, ProfileShop.COMMON, 3, 2500))
	offers.append(_offer(&"magical_defense", 1, ProfileShop.COMMON, 3, 1000))
	var shop := ProfileShop.open(_alice, _catalog, "rules-v1", offers)
	assert_eq(_fund(_alice, "stats-common", ProfileShop.COMMON, 30), STATUS.COMMITTED)
	assert_eq(_fund(_alice, "stats-rare", ProfileShop.RARE, 2), STATUS.COMMITTED)
	for stat: StringName in [&"movement", &"maximum_hp", &"physical_defense", &"magical_defense"]:
		assert_eq(shop.buy("paid/%s" % stat, stat, 1).status, STATUS.COMMITTED)
	var earlier := shop.prepare(&"H01", &"W01", [&"", &""], _empty_candidates()).checkpoint()
	assert_eq(shop.buy("faster-next-run", &"movement", 2).status, STATUS.COMMITTED)
	assert_eq(shop.prepare(&"H03", &"W01", [&"", &""], _empty_candidates()).upgrade_basis_points(&"movement"), 1000)
	var store := ProfileStore.new()
	assert_eq(store.open("bob", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var fresh := ProfileShop.open(store, _catalog, "rules-v1", offers).prepare(&"H03", &"W01", [&"", &""], _empty_candidates())
	var frozen := RunPreparation.reopen(_catalog, earlier)
	for physical: bool in [true, false]:
		var setup := RunSetup.new()
		setup.role = RunSetup.Role.HOST
		setup.run_id = &"entry-stats"
		setup.epoch = 1
		setup.seed = 3207
		setup.authority_id = &"alice"
		setup.rules_revision = &"rules-v1"
		setup.catalog_revision = _catalog.revision
		setup.challenge_id = &"normal"
		setup.initial_realms = {&"alice": WorldTopology.OVERWORLD, &"bob": WorldTopology.OVERWORLD}
		var floor := WorldExploration.create(WorldTopology.generate(setup.seed), [&"alice", &"bob"])
		var builds: Dictionary[StringName, StarterEncounter.Build] = {
			&"alice": _stat_build(frozen, &"alice", 64.0),
			&"bob": _stat_build(fresh, &"bob", 170.0),
		}
		var encounter := StarterEncounter.assemble(setup, &"alice", floor, builds)
		assert_not_null(encounter)
		if encounter == null:
			continue
		var alice_rules := _stat_foe(physical, 60 if physical else 61)
		var bob_rules := _stat_foe(not physical, 60 if physical else 70)
		assert_true(encounter.place_enemy(&"alice-target", alice_rules, RealmSweep.Point.new(110, 64)))
		assert_true(encounter.place_enemy(&"bob-target", bob_rules, RealmSweep.Point.new(110, 170)))
		assert_eq(encounter.view_for(&"alice").player.maximum.native_at_scale(1), 1025)
		assert_eq(encounter.view_for(&"alice").player.hp.native_at_scale(1), 1025)
		assert_eq(encounter.view_for(&"bob").player.maximum.native_at_scale(0), 100)
		for tick: int in 5:
			assert_true(encounter.close_tick())
		assert_eq(encounter.view_for(&"alice").player.hp.native_at_scale(1), 625 if physical else 525)
		assert_eq(encounter.view_for(&"bob").player.hp.native_at_scale(0), 50)
		assert_eq(encounter.movement_state(&"alice", 1, 6).speed, 105.0)
		assert_eq(encounter.movement_state(&"bob", 1, 6).speed, 100.0)
		var guest_prediction := GuestMovement.new()
		var prior := encounter.movement_state(&"alice", 1, 6)
		assert_eq(guest_prediction.install_baseline(WorldTopology.OVERWORLD, prior, []), GuestMovement.Acceptance.APPLIED)
		var move := PlayerCommand.new(PlayerCommand.MOVE_AXES, 1.0)
		assert_false(guest_prediction.issue(move).is_empty())
		assert_true(guest_prediction.advance())
		for seat: StringName in [&"alice", &"bob"]:
			var input := RunIntent.new(setup.run_id, 1, WorldTopology.OVERWORLD, seat, 6, 1, move.action, move)
			assert_eq(encounter.submit(seat, input), RunAuthority.Admission.QUEUED)
		assert_true(encounter.close_tick())
		var alice := encounter.movement_state(&"alice", 1, 7)
		var bob := encounter.movement_state(&"bob", 1, 7)
		assert_almost_eq(alice.position.x, 51.75, 0.00001)
		assert_almost_eq(alice.position.x, guest_prediction.position().x, 0.00001)
		assert_almost_eq(bob.position.x, 50.0 + 100.0 / 60.0, 0.00001)
		assert_eq(guest_prediction.receive(alice), GuestMovement.Acceptance.APPLIED)
	assert_true(store.close())


static func _stat_build(preparation: RunPreparation, seat: StringName, y: float) -> StarterEncounter.Build:
	var build := StarterEncounter.Build.new()
	build.preparation = preparation
	build.powers = RunRewardQueue.begin(preparation, RunRandom.new(3207), seat)
	build.start = RealmSweep.Point.new(50, y)
	build.maximum_hp = Quantity.from_count(100)
	build.physical_defense = Quantity.from_count(40)
	build.magical_defense = Quantity.from_count(20)
	return build


static func _stat_foe(physical: bool, damage: int) -> WorldEnemy.Rules:
	var rules := WorldEnemy.Rules.new()
	rules.faction = &"fixture"
	rules.foes = [WorldEnemy.PARTY]
	rules.family = &"fixture/stat-witness"
	rules.hp = Quantity.from_count(1000)
	rules.damage = Quantity.from_count(damage)
	rules.damage_kind = CombatAction.Damage.PHYSICAL if physical else CombatAction.Damage.MAGICAL
	rules.radius = 10.0
	rules.sight = 120.0
	rules.attack_range = 65.0
	rules.attack_radius = 18.0
	rules.windup_ticks = 4
	rules.recovery_ticks = 120
	return rules


func test_signed_discoveries_survive_reopen_and_unlock_only_the_original_recipient() -> void:
	if not OS.has_feature("windows"):
		return
	var issuer := Crypto.new().generate_rsa(2048)
	var recipient := Crypto.new().generate_rsa(2048)
	var binding := ProfileGrant.Binding.new()
	binding.issuer = issuer
	binding.recipient_key = recipient
	binding.recipient = "alice"
	binding.run = "discovery-run"
	binding.rules = "rules-v1"
	binding.catalog = String(_catalog.revision)
	assert_eq(ProfileGrantSettlement.retain_original_binding(_alice, binding, recipient).status, STATUS.COMMITTED)
	for id: String in ["H99", "R99"]:
		var envelope := ProfileGrant.sign_authorization(binding, issuer, "found-" + id,
			ProfileGrant.Kind.DISCOVERY, id, Quantity.from_count(1))
		assert_eq(ProfileGrantSettlement.apply(_alice, binding, recipient, envelope).receipt.status, STATUS.COMMITTED)
		assert_eq(ProfileGrantSettlement.apply(_alice, binding, recipient, envelope).receipt.status, STATUS.DUPLICATE)
	assert_true(_alice.close())
	assert_eq(_alice.open("alice", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var facts := ProfileProgression.open(_alice, _catalog)
	assert_true(facts.preparation_unlocks().has(&"R99"))
	assert_eq(facts.access_to(&"H99"), ProfileProgression.Access.DISCOVERED)
	assert_false(facts.preparation_unlocks().has(&"H99"))
	assert_eq(_fund(_alice, "earnings", ProfileShop.COMMON, 9), STATUS.COMMITTED)
	var shop := ProfileShop.open(_alice, _catalog, binding.rules, _offers())
	assert_eq(shop.buy("hero", &"H99").status, STATUS.COMMITTED)
	assert_eq(shop.buy("hero", &"H99").status, STATUS.DUPLICATE)
	assert_not_null(facts.prepare(&"H99", &"W01", [&"R99", &""], _empty_candidates()))
	assert_true(_alice.close())
	assert_eq(_alice.open("bob", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_false(facts.has_discovery(&"R99"))
	assert_eq(ProfileProgression.open(_alice, _catalog).access_to(&"H99"), ProfileProgression.Access.LOCKED)


func test_shop_rejects_invalid_rank_schedules() -> void:
	if not OS.has_feature("windows"):
		return
	assert_null(ProfileShop.open(_alice, _catalog, "rules-v1", [_offer(&"movement", 2, ProfileShop.COMMON, 10, 400)]))
	assert_null(ProfileShop.open(_alice, _catalog, "rules-v1", [
		_offer(&"movement", 1, ProfileShop.COMMON, 6, 400),
		_offer(&"movement", 2, ProfileShop.RARE, 2, 400),
		_offer(&"movement", 3, ProfileShop.COMMON, 1, 400),
	]))
	assert_not_null(ProfileShop.open(_alice, _catalog, "rules-v1", [
		_offer(&"movement", 1, ProfileShop.COMMON, 6, 400),
		_offer(&"movement", 2, ProfileShop.RARE, 2, 400),
		_offer(&"movement", 3, ProfileShop.RARE, 3, 400),
	]))
	assert_null(ProfileShop.open(_alice, _catalog, "rules-v1", [
		_offer(&"movement", 1, ProfileShop.COMMON, 9, 400),
		_offer(&"movement", 2, ProfileShop.COMMON, 9, 400),
	]))
	assert_null(ProfileShop.open(_alice, _catalog, "rules-v1", [
		_offer(&"movement", 1, ProfileShop.COMMON, 8, 1500),
		_offer(&"movement", 2, ProfileShop.COMMON, 10, 1500),
	]))


func test_live_run_purchase_waits_for_pending_earnings_and_retries_once() -> void:
	if not OS.has_feature("windows"):
		return
	var setup := RunSetup.new()
	setup.run_id = &"purchase-run"
	setup.epoch = 1
	setup.rules_revision = &"rules-v1"
	setup.catalog_revision = _catalog.revision
	setup.authority_id = &"host"
	setup.challenge_id = &"normal"
	setup.initial_realms = {&"host": &"overworld"}
	var run := RunAuthority.new()
	assert_true(run.start(setup, &"host"))
	var signer := Crypto.new().generate_rsa(2048)
	var binding := ProfileGrant.Binding.new()
	binding.run = String(setup.run_id)
	binding.rules = String(setup.rules_revision)
	binding.catalog = String(setup.catalog_revision)
	binding.issuer = signer
	binding.recipient_key = signer
	binding.recipient = "alice"
	var earned := OrdinaryCurrency.begin(_alice, binding, signer, ProfileShop.COMMON)
	assert_true(run.attach_ordinary_currency(earned))
	assert_eq(earned.accrue("defeated/wildborn", Quantity.from_count(10)), OrdinaryCurrency.Eligibility.QUEUED)
	var shop := ProfileShop.open(_alice, _catalog, "rules-v1", _offers(), run)
	_alice.refuse_commit = true
	var held := shop.buy("pending-rank", &"movement", 1)
	assert_eq(held.status, STATUS.UNAVAILABLE)
	assert_eq(_alice.lookup(held.id).status, STATUS.MISSING)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 0)
	assert_eq(earned.pending_amount().native_at_scale(0), 10)
	assert_eq(shop.upgrade_basis_points(&"movement"), 0)
	_alice.refuse_commit = false
	var settled := shop.buy("pending-rank", &"movement", 1)
	assert_eq(settled.status, STATUS.COMMITTED)
	assert_eq(settled.id, held.id)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 4)
	assert_eq(shop.upgrade_basis_points(&"movement"), 500)
	assert_eq(earned.accrue("defeated/legion", Quantity.from_count(3)), OrdinaryCurrency.Eligibility.QUEUED)
	assert_eq(shop.buy("pending-rank", &"movement", 1).status, STATUS.DUPLICATE)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 4)
	assert_eq(earned.pending_amount().native_at_scale(0), 3)


func test_personal_fusion_identification_and_evolution_verification_preserve_recipe_visibility() -> void:
	if not OS.has_feature("windows"):
		return
	var journal := ProfileProgression.open(_alice, _catalog)
	assert_null(journal.recipe(&"F06"))
	assert_null(journal.recipe(&"E12A"))
	assert_eq(journal.recipe_claim(&"E12A", ProfileProgression.Knowledge.IDENTIFIED), "")
	assert_eq(_claim(_alice, "found-fusion-rumor", journal.recipe_claim(&"F06", ProfileProgression.Knowledge.RUMORED)), STATUS.COMMITTED)
	assert_eq(journal.recipe(&"F06").stage, ProfileProgression.Knowledge.RUMORED)
	assert_true(journal.recipe(&"F06").components.is_empty())
	assert_eq(_claim(_alice, "found-fusion-clue", journal.recipe_claim(&"F06", ProfileProgression.Knowledge.PARTIAL)), STATUS.COMMITTED)
	assert_eq(journal.recipe(&"F06").stage, ProfileProgression.Knowledge.PARTIAL)
	assert_true(journal.recipe(&"F06").components.is_empty())
	assert_eq(_claim(_alice, "identified-fusion", journal.recipe_claim(&"F06", ProfileProgression.Knowledge.IDENTIFIED)), STATUS.COMMITTED)
	var identified := journal.recipe(&"F06")
	assert_eq(identified.stage, ProfileProgression.Knowledge.IDENTIFIED)
	assert_eq(identified.components, [&"E07A", &"E12A"])
	assert_false(journal.preparation_unlocks().has(&"F06"))
	assert_eq(_claim(_alice, "heard-evolution-hint", journal.recipe_claim(&"E12A", ProfileProgression.Knowledge.PARTIAL)), STATUS.COMMITTED)
	assert_true(journal.recipe(&"E12A").catalyst.is_empty())
	assert_eq(_claim(_alice, "personal-evolution-verification", journal.recipe_claim(&"E12A", ProfileProgression.Knowledge.VERIFIED)), STATUS.COMMITTED)
	assert_true(_alice.close())
	assert_eq(_alice.open("alice", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var verified := journal.recipe(&"E12A")
	assert_eq(verified.stage, ProfileProgression.Knowledge.VERIFIED)
	assert_eq(verified.base, &"P12")
	assert_eq(verified.catalyst, &"P07")
	assert_true(_alice.close())
	assert_eq(_alice.open("bob", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_null(journal.recipe(&"E12A"))
	assert_null(journal.recipe(&"F06"))
	var teammate := ProfileProgression.open(_alice, _catalog)
	assert_null(teammate.recipe(&"E12A"))
	assert_null(teammate.recipe(&"F06"))


func test_profile_upgrade_panel_retries_one_unconfirmed_purchase_without_spending_twice() -> void:
	if not OS.has_feature("windows"):
		return
	const TABLE := preload("res://src/catalog/starter_upgrade_offers.tres")
	var panel := preload("res://src/presentation/profile_upgrade_panel.tscn").instantiate() as ProfileUpgradePanel
	add_child_autofree(panel)
	assert_eq(_fund(_alice, "fund-shop", ProfileShop.COMMON, 100), STATUS.COMMITTED)
	var shop := ProfileShop.open(_alice, _catalog, "rules-v1", TABLE.build())
	assert_not_null(shop)
	assert_eq(shop.upgrade_rank(&"maximum_hp"), 0)
	panel.show_profile(_alice, shop)
	_alice.lose_commit_reply = true
	panel._purchase()
	var request := panel._request
	assert_false(request.is_empty())
	assert_eq(panel._buy.text, "Retry purchase")
	assert_true(panel._back.disabled)
	assert_null(shop.prepare(&"H01", &"W01", [&"", &""], _empty_candidates()))
	panel._select_branch(1)
	assert_eq(panel._pending_offer.id, &"maximum_hp")
	_alice.lose_commit_reply = false
	_alice.hide_reply = false
	panel._purchase()
	assert_eq(panel._request, "")
	assert_false(panel._back.disabled)
	assert_eq(_alice.lookup("progression/purchase/" + request).status, STATUS.COMMITTED)
	assert_eq(shop.upgrade_rank(&"maximum_hp"), 1)
	assert_eq(shop.upgrade_rank(&"base_damage"), 0)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 88)
	assert_eq(_alice.checkpoint().generation, 2)
	assert_eq(shop.prepare(&"H01", &"W01", [&"", &""], _empty_candidates()).upgrade_basis_points(&"maximum_hp"), 500)


func test_equipment_shop_lists_only_known_ownership_and_confirms_one_purchase() -> void:
	if not OS.has_feature("windows"):
		return
	const TABLE := preload("res://src/catalog/starter_upgrade_offers.tres")
	var panel := preload("res://src/presentation/profile_upgrade_panel.tscn").instantiate() as ProfileUpgradePanel
	add_child_autofree(panel)
	var shop := ProfileShop.open(_alice, _catalog, "rules-v1", TABLE.build(_catalog))
	var facts := ProfileProgression.open(_alice, _catalog)
	assert_not_null(shop)
	if shop == null:
		return
	assert_eq(shop.equipment_ids(), [])
	assert_eq(shop.equipment_access(&"R01"), ProfileProgression.Access.UNAVAILABLE)
	assert_eq(shop.buy("locked-frost", &"R05").status, STATUS.MISSING)
	assert_eq(_claim(_alice, "direct-rune", facts.discovery_claim(&"R99")), STATUS.COMMITTED)
	assert_eq(_claim(_alice, "discovered-frost", facts.discovery_claim(&"R05")), STATUS.COMMITTED)
	assert_eq(shop.equipment_ids(), [&"R05"])
	assert_true(shop.equipment_purchase_ready(&"R05"))
	assert_eq(_fund(_alice, "fund-equipment", ProfileShop.COMMON, 25), STATUS.COMMITTED)
	panel.show_profile(_alice, shop, {&"R05": "Frost"})
	assert_eq(panel._price.text, "18 common currency")
	_alice.lose_commit_reply = true
	panel._purchase()
	var request := panel._request
	assert_false(request.is_empty())
	assert_true(panel._back.disabled)
	assert_eq(panel._pending_offer.id, &"R05")
	_alice.lose_commit_reply = false
	_alice.hide_reply = false
	panel._purchase()
	assert_eq(panel._request, "")
	assert_eq(panel._rank.text, "Owned")
	assert_true(panel._buy.disabled)
	assert_eq(_alice.lookup("progression/purchase/" + request).status, STATUS.COMMITTED)
	assert_eq(_alice.balance(ProfileShop.COMMON).native_at_scale(0), 7)
	assert_eq(_alice.checkpoint().generation, 4)
	assert_eq(shop.equipment_ids(), [&"R05"])
	assert_false(shop.equipment_purchase_ready(&"R05"))
	assert_not_null(shop.prepare(&"H01", &"W01", [&"R05", &""], _empty_candidates()))


func test_profile_codex_discloses_only_personal_recipe_knowledge() -> void:
	if not OS.has_feature("windows"):
		return
	var panel := preload("res://src/presentation/profile_codex_panel.tscn").instantiate() as ProfileCodexPanel
	add_child_autofree(panel)
	var names: Dictionary[StringName, String] = {&"E07A": "Crimson Reservoir", &"E12A": "Mirror Guard",
		&"F06": "Sanguine Aegis", &"P07": "Vital Exchange", &"P12": "Reprisal Pulse"}
	var journal := ProfileProgression.open(_alice, _catalog)
	panel._tabs.current_tab = 4
	assert_true(panel.show_profile(journal, _catalog, names))
	assert_eq(panel._entries.item_count, 0)
	assert_eq(panel._title.text, "No recipes discovered.")
	var rumor := journal.recipe_claim(&"F06", ProfileProgression.Knowledge.RUMORED)
	assert_eq(_claim(_alice, "codex-rumor", rumor), STATUS.COMMITTED)
	assert_true(panel.show_profile(journal, _catalog, names))
	assert_eq(panel._entries.item_count, 1)
	assert_eq(panel._title.text, "Fusion research")
	assert_eq(panel._status.text, "Rumored")
	assert_eq(panel._requirements.text, "")
	var fusion := journal.recipe_claim(&"F06", ProfileProgression.Knowledge.IDENTIFIED)
	assert_eq(_claim(_alice, "codex-identified", fusion), STATUS.COMMITTED)
	assert_true(panel.show_profile(journal, _catalog, names))
	assert_eq(panel._entries.item_count, 1)
	assert_eq(panel._title.text, "Sanguine Aegis")
	assert_eq(panel._status.text, "Recipe identified")
	assert_eq(panel._requirements.text, "Components · Crimson Reservoir + Mirror Guard")
	panel.configure_recipe_sidebar()
	assert_true(panel.show_profile(journal, _catalog, names))
	assert_false(panel._tabs.visible)
	assert_true(panel._entries.visible)
	assert_eq(panel._title.text, "Sanguine Aegis")
	assert_eq(panel._requirements.text, "Components · Crimson Reservoir + Mirror Guard")
	var evolution := journal.recipe_claim(&"E12A", ProfileProgression.Knowledge.VERIFIED)
	assert_eq(_claim(_alice, "codex-verified", evolution), STATUS.COMMITTED)
	assert_true(panel.show_profile(journal, _catalog, names))
	assert_eq(panel._entries.item_count, 2)
	assert_eq(panel._status.text, "Personally verified")
	assert_eq(panel._requirements.text, "Rank 5 · Reprisal Pulse\nCatalyst · Vital Exchange")
	assert_true(_alice.close())
	assert_eq(_alice.open("bob", _scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_true(panel.show_profile(ProfileProgression.open(_alice, _catalog), _catalog, names))
	assert_eq(panel._entries.item_count, 0)
	assert_eq(panel._requirements.text, "")


func test_live_recipe_reader_uses_the_prepared_catalog_and_the_current_profile() -> void:
	if not OS.has_feature("windows"):
		return
	var journal := ProfileProgression.open(_alice, _catalog)
	var verified := journal.recipe_claim(&"E12A", ProfileProgression.Knowledge.VERIFIED)
	assert_eq(_claim(_alice, "verified-reprisal", verified), STATUS.COMMITTED)
	var prep := journal.prepare(&"H01", &"W01", [&"", &""], _empty_candidates())
	var run := SoloStarterRun.assemble(_alice, prep)
	assert_not_null(run)
	if run == null:
		return
	add_child_autofree(run)
	run._inspect_recipes()
	var panel := run._recipes
	assert_true(panel.visible)
	assert_eq(panel._entries.item_count, 1)
	assert_eq(panel._entries.get_item_metadata(0), &"E12A")
	assert_eq(panel._status.text, "Personally verified")
	assert_eq(panel._requirements.text, "Rank 5 · Reprisal Pulse\nCatalyst · Vital Exchange")
	assert_null(journal.recipe(&"F06"))
	run._close_recipes()
	assert_false(panel.visible)
	assert_true(run._recipes_button.visible)


static func _definition(id: StringName, kind: CatalogEntry.Kind, eligibility: CatalogEntry.Eligibility) -> CatalogEntry:
	var value := CatalogEntry.new()
	value.id = id
	value.kind = kind
	value.lifetime = CatalogEntry.Lifetime.PREPARATION
	value.targeting = CatalogEntry.Targeting.NONE
	value.eligibility = eligibility
	return value


static func _empty_candidates() -> Array[StringName]:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	return slots


func _claim(store: ProfileStore, id: String, claim: String) -> ProfileStore.CommitResult:
	var change := _mutation(id)
	change.claims.append(claim)
	return store.commit_confirmed(change).status


func _fund(store: ProfileStore, id: String, account: String, amount: int) -> ProfileStore.CommitResult:
	var change := _mutation(id)
	change.deltas[account] = Quantity.from_count(amount)
	return store.commit_confirmed(change).status


func _mutation(id: String) -> ProfileMutation:
	var change := ProfileMutation.new()
	change.id = id
	change.rules = "rules-v1"
	change.catalog = String(_catalog.revision)
	return change


static func _offers() -> Array[ProfileShop.Offer]:
	return [_offer(&"H99", 0, ProfileShop.COMMON, 9, 0),
		_offer(&"movement", 1, ProfileShop.COMMON, 6, 500),
		_offer(&"movement", 2, ProfileShop.RARE, 2, 500)]


static func _offer(id: StringName, rank: int, account: String, cost: int, basis_points: int) -> ProfileShop.Offer:
	var offer := ProfileShop.Offer.new()
	offer.id = id
	offer.rank = rank
	offer.account = account
	offer.price = Quantity.from_count(cost)
	offer.basis_points = basis_points
	return offer
