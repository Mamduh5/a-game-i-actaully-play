extends GutTest

const COMMIT := ProfileStore.CommitResult
const ROSTER := preload("res://src/catalog/starter_roster.tres")

class OpeningStore extends ProfileStore:
	var commit_opening := false
	var hide_receipt := false

	func _commit_io() -> bool:
		if commit_opening:
			super._commit_io()
		return false

	func lookup(operation: String) -> ProfileStore.Receipt:
		if hide_receipt and operation.begins_with(ProfileStore.ORDINARY_SESSION_PREFIX) and operation.ends_with("/open"):
			var hidden := ProfileStore.Receipt.new()
			hidden.status = COMMIT.UNKNOWN
			hidden.id = operation
			return hidden
		return super.lookup(operation)


func test_solo_opening_commits_with_the_activity_marker_and_retries_the_original_image() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-solo-opening-transaction")
	var store := OpeningStore.new()
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var run := _run(store, catalog)
	if run == null:
		store.close()
		return
	var authority := run.authority
	var opening := run.opening_frontier()
	var first_move := _first_move(run)
	assert_eq(authority.submit(SoloStarterRun.SEAT, first_move), RunAuthority.Admission.INACTIVE)
	var wrong := run.opening_frontier()
	wrong.epoch += 1
	assert_false(authority.begin_ordinary_session(store, wrong))
	assert_eq(store.checkpoint().generation, 0)
	assert_false(authority.begin_ordinary_session(store, opening))
	assert_false(authority.close_tick())
	assert_eq(authority.submit(SoloStarterRun.SEAT, first_move), RunAuthority.Admission.INACTIVE)
	assert_eq(authority.next_tick(), 1)
	assert_true(store.frontier(opening.run).is_empty())
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)

	store.commit_opening = true
	store.hide_receipt = true
	assert_false(authority.begin_ordinary_session(store, opening))
	assert_false(authority.close_tick())
	store.hide_receipt = false
	var changed := run.opening_frontier()
	changed.image[0] ^= 1
	assert_false(authority.begin_ordinary_session(store, changed))
	assert_false(authority.close_tick())
	assert_true(authority.begin_ordinary_session(store, opening))
	var durable := store.frontier(opening.run)
	assert_eq(durable.image, opening.image)
	assert_eq(durable.tick, 0)
	assert_eq(durable.epoch, 1)
	assert_eq(store.checkpoint().generation, 1)
	assert_eq(store.lookup(durable.operation).status, COMMIT.COMMITTED)
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE)
	assert_eq(authority.submit(SoloStarterRun.SEAT, first_move), RunAuthority.Admission.QUEUED)
	assert_true(authority.close_tick())
	assert_null(run.opening_frontier())
	assert_false(authority.begin_ordinary_session(store, opening))
	assert_true(authority.settle_orderly_quit())
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)
	assert_eq(store.checkpoint().generation, 2)
	assert_true(store.close())


func test_competing_solo_opening_cannot_adopt_the_winner_or_settle_its_marker() -> void:
	if not OS.has_feature("windows"):
		return
	for intervening_commit: bool in [false, true]:
		var scratch := DirAccess.create_temp("agip-solo-opening-contest")
		var root := scratch.get_current_dir()
		var store := OpeningStore.new()
		assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
		var catalog := ROSTER.compile()
		var original := _run(store, catalog)
		if original == null:
			store.close()
			return
		var opening := original.opening_frontier()
		var preparation := RunPreparation.reopen(catalog, bytes_to_var(opening.image)[7])
		var winner := SoloStarterRun._assemble_opening(store, preparation, original._setup)
		assert_not_null(winner)
		if winner == null:
			store.close()
			return
		autofree(winner)
		assert_eq(winner.opening_frontier().image, opening.image)
		assert_false(original.authority.begin_ordinary_session(store))
		assert_false(original.authority.begin_ordinary_session(store, opening))
		assert_eq(store.checkpoint().generation, 0)
		store.commit_opening = true
		if intervening_commit:
			var other := ProfileMutation.new()
			other.id = "fixture/intervening"
			other.rules = String(SoloStarterRun.RULES)
			other.catalog = String(catalog.revision)
			assert_eq(store.commit_confirmed(other).status, COMMIT.COMMITTED)
		assert_true(winner.authority.begin_ordinary_session(store, winner.opening_frontier()))
		var committed_generation := 1 + int(intervening_commit)
		var saved := store.frontier(opening.run)
		assert_false(original.authority.begin_ordinary_session(store, opening))
		assert_eq(original.authority.submit(SoloStarterRun.SEAT, _first_move(original)), RunAuthority.Admission.INACTIVE)
		assert_false(original.authority.close_tick())
		assert_eq(original.authority.next_tick(), 1)
		assert_true(original.authority.settle_orderly_quit())
		assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE)
		assert_eq(store.checkpoint().generation, committed_generation)
		assert_eq(store.frontier(opening.run), saved)
		assert_eq(winner.authority.submit(SoloStarterRun.SEAT, _first_move(winner)), RunAuthority.Admission.QUEUED)
		assert_true(winner.authority.close_tick())
		assert_true(winner.authority.settle_orderly_quit())
		assert_true(store.close())
		var cold := ProfileStore.new()
		assert_eq(cold.open("alice", root), ProfileStore.OpenResult.OPENED)
		assert_eq(cold.checkpoint().generation, committed_generation + 1)
		assert_eq(cold.frontier(opening.run), saved)
		assert_eq(ProfileOrdinarySession.reopen_status(cold), ProfileOrdinarySession.ReopenStatus.CLEAR)
		assert_true(cold.close())


func test_solo_opening_cold_rebuilds_the_stored_preparation_without_reopening_activity() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-solo-opening-cold")
	var store := ProfileStore.new()
	var root := scratch.get_current_dir()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var run := _run(store, catalog)
	if run == null:
		store.close()
		return
	var opening := run.opening_frontier()
	assert_true(run.authority.begin_ordinary_session(store, opening))
	var original_checkpoint := run.authority.checkpoint()
	var original_view := _view(run)
	assert_true(run.authority.settle_orderly_quit())
	assert_true(store.close())
	var cold := ProfileStore.new()
	assert_eq(cold.open("alice", root), ProfileStore.OpenResult.OPENED)
	var restored := SoloStarterRun.rebuild_opening(cold, ROSTER.compile(), StringName(opening.run))
	assert_not_null(restored)
	if restored != null:
		autofree(restored)
		assert_eq(restored.opening_frontier().image, opening.image)
		assert_eq(restored.authority.checkpoint(), original_checkpoint)
		assert_eq(_view(restored), original_view)
		assert_eq(restored.authority.view_for(SoloStarterRun.SEAT).player.maximum.native_at_scale(0), 105)
		assert_false(restored.authority.begin_ordinary_session(cold, restored.opening_frontier()))
		assert_false(restored.authority.begin_ordinary_session(cold))
		assert_eq(restored.authority.submit(SoloStarterRun.SEAT, _first_move(restored)), RunAuthority.Admission.INACTIVE)
		assert_false(restored.authority.close_tick())
	assert_null(SoloStarterRun.rebuild_opening(cold, catalog, &"different-run"))
	var changed_catalog := ROSTER.duplicate() as CatalogBundle
	changed_catalog.revision = &"incompatible-roster"
	assert_null(SoloStarterRun.rebuild_opening(cold, changed_catalog.compile(), StringName(opening.run)))
	assert_eq(cold.checkpoint().generation, 2)
	assert_eq(ProfileOrdinarySession.reopen_status(cold), ProfileOrdinarySession.ReopenStatus.CLEAR)
	assert_true(cold.close())
	assert_eq(cold.open("bob", root), ProfileStore.OpenResult.OPENED)
	assert_null(SoloStarterRun.rebuild_opening(cold, catalog, StringName(opening.run)))
	assert_true(cold.close())


func test_legacy_entry_cannot_adopt_an_original_opening_after_frontier_advances() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-solo-opening-advance")
	var root := scratch.get_current_dir()
	var store := ProfileStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var original := _run(store, catalog)
	if original == null:
		store.close()
		return
	var opening := original.opening_frontier()
	assert_true(original.authority.begin_ordinary_session(store, opening))
	var owner := store.frontier(opening.run)["operation"] as String
	assert_true(original.authority.close_tick())
	var later := ProfileMutation.new()
	later.id = "test-advanced-frontier"
	later.rules = String(original._setup.rules_revision)
	later.catalog = String(original._setup.catalog_revision)
	later.frontier = ProfileMutation.Frontier.new()
	later.frontier.run = opening.run
	later.frontier.epoch = opening.epoch
	later.frontier.tick = 1
	# A controlled advancement of the SQLite projection. Recovery image
	# sufficiency belongs to the separate replay owner.
	later.frontier.image = PackedByteArray([1, 2, 3])
	assert_eq(store.commit(later).status, COMMIT.COMMITTED)
	assert_eq(store.frontier(opening.run)["operation"], later.id)
	var prior := store.checkpoint()
	var legacy := RunAuthority.new()
	assert_true(legacy.start(original._setup, SoloStarterRun.SEAT))
	assert_false(legacy.begin_ordinary_session(store))
	assert_true(legacy.settle_orderly_quit())
	assert_eq(store.checkpoint(), prior)
	assert_eq(store.latest_ordinary_session().id, owner)
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE)
	assert_true(original.authority.settle_orderly_quit())
	assert_true(store.close())
	var cold := ProfileStore.new()
	assert_eq(cold.open("alice", root), ProfileStore.OpenResult.OPENED)
	var settled := cold.checkpoint()
	assert_eq(ProfileOrdinarySession.reopen_status(cold), ProfileOrdinarySession.ReopenStatus.CLEAR)
	legacy = RunAuthority.new()
	assert_true(legacy.start(original._setup, SoloStarterRun.SEAT))
	assert_false(legacy.begin_ordinary_session(cold))
	assert_true(legacy.settle_orderly_quit())
	assert_eq(cold.checkpoint(), settled)
	assert_eq(cold.frontier(opening.run)["image"], later.frontier.image)
	assert_true(cold.close())


func test_independent_pending_legacy_attempt_remains_fenced_after_original_opening() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("independent-wp21-legacy-retry")
	var root := scratch.get_current_dir()
	var store := OpeningStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var original := _run(store, ROSTER.compile())
	assert_not_null(original)
	if original == null:
		store.close()
		return
	var opening := original.opening_frontier()
	var legacy := RunAuthority.new()
	assert_true(legacy.start(original._setup, SoloStarterRun.SEAT))
	assert_false(legacy.begin_ordinary_session(store), "the first legacy COMMIT was refused")
	assert_eq(store.checkpoint().generation, 0)
	store.commit_opening = true
	assert_true(original.authority.begin_ordinary_session(store, opening))
	assert_true(original.authority.close_tick())
	var later := ProfileMutation.new()
	later.id = "review/later-frontier"
	later.rules = String(original._setup.rules_revision)
	later.catalog = String(original._setup.catalog_revision)
	later.frontier = ProfileMutation.Frontier.new()
	later.frontier.run = opening.run
	later.frontier.epoch = opening.epoch
	later.frontier.tick = 1
	later.frontier.image = PackedByteArray([4, 9, 1])
	assert_eq(store.commit_confirmed(later).status, COMMIT.COMMITTED)
	var owner := store.lookup_claim("ordinary-opening/" + opening.run.sha256_text())
	assert_eq(owner.status, COMMIT.COMMITTED)
	assert_eq(store.frontier(opening.run).operation, later.id)
	var before := store.checkpoint()
	var fresh := RunAuthority.new()
	assert_true(fresh.start(original._setup, SoloStarterRun.SEAT))
	assert_false(fresh.begin_ordinary_session(store), "fresh legacy attempts see the original claim")
	assert_false(legacy.begin_ordinary_session(store), "retry of an uncommitted legacy attempt must see the same claim")
	assert_eq(store.checkpoint(), before, "the older failed legacy attempt must not create another opening")
	assert_eq(store.lookup_claim("ordinary-opening/" + opening.run.sha256_text()).id, owner.id)
	assert_true(original.authority.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	assert_eq(store.checkpoint().generation, 3)
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)
	assert_true(store.close())


func test_legacy_retry_resolves_its_receipt_when_no_opening_claim_exists() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-legacy-opening-lost-ack")
	var store := OpeningStore.new()
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var original := _run(store, ROSTER.compile())
	if original == null:
		store.close()
		return
	var legacy := RunAuthority.new()
	assert_true(legacy.start(original._setup, SoloStarterRun.SEAT))
	store.commit_opening = true
	store.hide_receipt = true
	assert_false(legacy.begin_ordinary_session(store))
	assert_true(store.checkpoint().is_empty())
	assert_false(legacy.begin_ordinary_session(store))
	store.hide_receipt = false
	assert_true(legacy.begin_ordinary_session(store))
	assert_eq(store.checkpoint().generation, 1)
	assert_true(legacy.settle_orderly_quit())
	assert_eq(store.checkpoint().generation, 2)
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)
	assert_true(store.close())


func test_legacy_opening_retains_its_original_object_layout_on_rebuild() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-legacy-opening-recipe")
	var store := ProfileStore.new()
	var root := scratch.get_current_dir()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var modern := _run(store, catalog)
	if modern == null:
		return
	var draft := modern.opening_frontier()
	var prep := RunPreparation.reopen(catalog, bytes_to_var(draft.image)[7])
	var legacy := SoloStarterRun._assemble_opening(store, prep, modern._setup, SoloStarterRun.LEGACY_OPENING_VERSION)
	assert_not_null(legacy)
	if legacy == null:
		return
	autofree(legacy)
	assert_not_null(modern._floor.geometry().circle_center(SoloStarterRun.OPENING_SUPPLY, 0))
	assert_null(legacy._floor.geometry().circle_center(SoloStarterRun.OPENING_SUPPLY, 0))
	var saved := legacy.opening_frontier()
	assert_true(legacy.authority.begin_ordinary_session(store, saved))
	assert_true(legacy.authority.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var restored := SoloStarterRun.rebuild_opening(store, catalog, StringName(saved.run))
	assert_not_null(restored)
	if restored != null:
		autofree(restored)
		assert_eq(restored.opening_frontier().image, saved.image)
		assert_null(restored._floor.geometry().circle_center(SoloStarterRun.OPENING_SUPPLY, 0))
		for id: StringName in WildbornPounces.PAIR + WildbornQuills.PAIR:
			assert_null(restored._floor.geometry().circle_center(id, 0))
	assert_true(store.close())


func test_cold_rebuild_preserves_which_rules_each_opening_recipe_enabled() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-transmutation-opening-recipe")
	var store := ProfileStore.new()
	var root := scratch.get_current_dir()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var hero := StarterCombatRules.ALCHEMIST
	var power := StarterCombatRules.LINGERING_ESSENCE
	var cards: Array[StringName] = []
	cards.resize(RunPreparation.CANDIDATE_SLOTS)
	cards.fill(&"")
	cards[0] = power
	var prep := RunPreparation.select(catalog, hero, &"W01", [&"R04", &"R05"], cards,
		{hero: true, power: true, &"R04": true, &"R05": true})
	assert_not_null(prep)
	if prep == null:
		return
	var versions := [10, 11, 12, 13, 14, 15, 16, 17]
	var images: Dictionary[int, PackedByteArray] = {}
	for version: int in versions:
		var id := StringName("transmutation-recipe-%d" % version)
		var setup := SoloStarterRun._opening_setup(id, 3207, catalog.revision)
		var run := SoloStarterRun._assemble_opening(store, prep, setup, version)
		assert_not_null(run)
		if run == null:
			return
		autofree(run)
		var opening := run.opening_frontier()
		images[version] = opening.image
		assert_true(run.authority.begin_ordinary_session(store, opening))
		assert_true(run.authority.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	for version: int in versions:
		var id := StringName("transmutation-recipe-%d" % version)
		var run := SoloStarterRun.rebuild_opening(store, catalog, id)
		assert_not_null(run)
		if run == null:
			continue
		autofree(run)
		var seat: StarterEncounter.Seat = run.authority._seats[SoloStarterRun.SEAT]
		assert_eq(run.opening_frontier().image, images[version])
		assert_eq(seat.combat._transmutation_resonance, version in [11, 13, 14, 15, 16, 17],
			"Transmutation finale for recipe %d" % version)
		assert_eq(seat.tether._resonance_enabled, version == 17, "Tether finale for recipe %d" % version)
		var activity := run.authority._activity
		assert_eq(activity._party_hp != null, version >= 12, "Scaling for recipe %d" % version)
		var schedule := activity.snapshot()
		var expected := {SoloStarterRun.PRIMEVAL_REINFORCEMENT: SoloStarterRun.PRIMEVAL_FIRST_ARRIVAL} if version >= 14 else {}
		assert_eq(schedule["opportunities"], expected, "Reinforcements for recipe %d" % version)
		assert_eq(schedule.has("foundry_flame_vent"), version >= 15, "Foundry vent for recipe %d" % version)
		if version >= 15:
			var foundry := run._floor.module_center(&"ancient_foundry")
			assert_eq(schedule["foundry_flame_vent"], [foundry.x + 72.0, foundry.y, RunParty.COLLAPSE_TICK + 90, 0])
		assert_eq(schedule.has("citadel_structural_collapse"), version >= 16, "Citadel debris for recipe %d" % version)
		if version >= 16:
			var citadel := run._floor.module_center(&"fallen_citadel")
			assert_eq(schedule["citadel_structural_collapse"], [citadel.x + 56.0, citadel.y, RunParty.COLLAPSE_TICK + 840, 0])
		if version >= 14:
			var site := activity._sites[SoloStarterRun.PRIMEVAL_REINFORCEMENT].site
			for point: RealmSweep.Point in site.positions:
				assert_true(activity._spawn_clearance(site.realm, point, site.rules.radius),
					"An authored arrival position is clear of the opening population and objects.")
		assert_not_null(run._floor.geometry().circle_center(WildbornQuills.THORNBACK, 0))
	assert_true(store.close())


func test_regional_openings_place_visible_variants_in_their_own_anchor_and_leave_routes() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-regional-openings")
	var store := ProfileStore.new()
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var cards: Array[StringName] = [&"P04", &"", &"", &"", &"", &"", &"", &"", &"", &""]
	var prep := RunPreparation.select(catalog, &"H02", &"W02", [&"R01", &"R03"], cards, {})
	for seed: int in [0, 1, -1, 19, 304, 32765]:
		var setup := SoloStarterRun._opening_setup(&"regional-layout", seed, catalog.revision)
		var run := SoloStarterRun._assemble_opening(store, prep, setup)
		assert_not_null(run, "The current opening must assemble at seed %d." % seed)
		if run == null:
			continue
		autofree(run)
		var core := run._floor.module_center(WorldTopology.ANCHORS[0])
		var approach := WildbornPounces.approach_from(core)
		assert_ne(approach, run._followup_direction)
		var pocket := RealmSweep.Point.new(core.x + approach.x * WorldTopology.MODULE_SIZE,
			core.y + approach.y * WorldTopology.MODULE_SIZE)
		for id: StringName in WildbornBites.PACK + WildbornPounces.PAIR + WildbornQuills.PAIR:
			var actor := run._floor.geometry().circle_center(id, 0)
			assert_not_null(actor)
			if actor != null:
				assert_eq(run._floor.module_at(actor), run._floor.module_at(pocket))
		var expected := {
			&"ancient_worldtree": [&"wilds_tangled_roots", &"wilds_moss_boulder", &"wilds_spore_pod"],
			&"ancient_foundry": [&"expanse_runic_crystal", &"expanse_archive_storage", &"expanse_overloaded_conduit"],
			&"fallen_citadel": [&"lands_ash_urn", &"lands_iron_sarcophagus", &"lands_bone_barricade"],
		}
		for anchor: StringName in expected:
			for variant: StringName in expected[anchor]:
				var id := StringName("regional/%s" % variant)
				var at := run._floor.geometry().circle_center(id, 0)
				assert_not_null(at, "%s at seed %d" % [id, seed])
				if at != null:
					assert_eq(run._floor.module_at(at), anchor)
			var route := run._floor.physical_route(anchor, WorldTopology.GATEWAY)
			assert_false(route.is_empty(), "Retain a walkable gateway route from %s." % anchor)
	assert_true(store.close())


func test_supply_only_opening_reopens_without_regional_placements() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-supply-only-recipe")
	var store := ProfileStore.new()
	var root := scratch.get_current_dir()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var cards: Array[StringName] = [&"P04", &"", &"", &"", &"", &"", &"", &"", &"", &""]
	var prep := RunPreparation.select(catalog, &"H02", &"W02", [&"R01", &"R03"], cards, {})
	var setup := SoloStarterRun._opening_setup(&"supply-only-layout", 1, catalog.revision)
	var old := SoloStarterRun._assemble_opening(store, prep, setup, SoloStarterRun.OPENING_SUPPLY_VERSION)
	assert_not_null(old)
	if old == null:
		return
	autofree(old)
	var saved := old.opening_frontier()
	var original := old.authority.checkpoint()
	assert_true(old.authority.begin_ordinary_session(store, saved))
	assert_true(old.authority.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var restored := SoloStarterRun.rebuild_opening(store, catalog, setup.run_id)
	assert_not_null(restored)
	if restored != null:
		autofree(restored)
		assert_eq(restored.opening_frontier().image, saved.image)
		assert_eq(restored.authority.checkpoint(), original)
		assert_not_null(restored._floor.geometry().circle_center(SoloStarterRun.OPENING_SUPPLY, 0))
		assert_null(restored._floor.geometry().circle_center(&"regional/wilds_moss_boulder", 0))
	assert_true(store.close())


func test_regional_recipe_retains_its_layout_without_the_later_cache() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-regional-recipe-before-cache")
	var store := ProfileStore.new()
	var root := scratch.get_current_dir()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var cards: Array[StringName] = [&"P04", &"", &"", &"", &"", &"", &"", &"", &"", &""]
	var prep := RunPreparation.select(catalog, &"H02", &"W02", [&"R01", &"R03"], cards, {})
	var setup := SoloStarterRun._opening_setup(&"regional-layout-before-cache", 1, catalog.revision)
	var current := SoloStarterRun._assemble_opening(store, prep, setup)
	var old := SoloStarterRun._assemble_opening(store, prep, setup, SoloStarterRun.REGIONAL_OBJECTS_VERSION)
	assert_not_null(current)
	assert_not_null(old)
	if current == null or old == null:
		return
	autofree(current)
	autofree(old)
	assert_not_null(current.authority._reliquary_clue)
	assert_null(current._floor.geometry().circle_center(StarterEncounter.RELIQUARY, 0))
	assert_null(old.authority._reliquary_clue)
	assert_null(old._floor.geometry().circle_center(StarterEncounter.RELIQUARY, 0))
	var saved := old.opening_frontier()
	assert_true(old.authority.begin_ordinary_session(store, saved))
	assert_true(old.authority.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var restored := SoloStarterRun.rebuild_opening(store, catalog, setup.run_id)
	assert_not_null(restored)
	if restored != null:
		autofree(restored)
		assert_eq(restored.opening_frontier().image, saved.image)
		assert_not_null(restored._floor.geometry().circle_center(&"regional/lands_ash_urn", 0))
		assert_null(restored._floor.geometry().circle_center(StarterEncounter.RELIQUARY, 0))
	assert_true(store.close())


func test_wildborn_opening_adds_the_pack_only_to_the_new_recipe() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-wildborn-opening-recipe")
	var store := ProfileStore.new()
	var root := scratch.get_current_dir()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var cards: Array[StringName] = [&"P04", &"", &"", &"", &"", &"", &"", &"", &"", &""]
	var prep := RunPreparation.select(catalog, &"H02", &"W02", [&"R01", &"R03"], cards, {})
	for seed: int in [0, 1, -1, 19, 304, 32765]:
		var setup := SoloStarterRun._opening_setup(&"wildborn-layout", seed, catalog.revision)
		var run := SoloStarterRun._assemble_opening(store, prep, setup)
		assert_not_null(run, "The new recipe opens at seed %d." % seed)
		if run == null:
			continue
		autofree(run)
		assert_not_null(run.authority._seats[SoloStarterRun.SEAT].unified_offensive,
			"Fresh solo openings enable their authored discovery tracker.")
		var core := run._floor.module_center(WorldTopology.ANCHORS[0])
		var approach := WildbornBites.approach_from(core)
		assert_ne(approach, run._followup_direction)
		var center := RealmSweep.Point.new(core.x + approach.x * WorldTopology.MODULE_SIZE,
			core.y + approach.y * WorldTopology.MODULE_SIZE)
		var module := run._floor.module_at(center)
		assert_false(module.is_empty())
		for id: StringName in WildbornBites.PACK:
			var at := run._floor.geometry().circle_center(id, 0)
			assert_not_null(at)
			if at != null:
				assert_eq(run._floor.module_at(at), module)
	var old_setup := SoloStarterRun._opening_setup(&"wildborn-old-recipe", 304, catalog.revision)
	var old := SoloStarterRun._assemble_opening(store, prep, old_setup, SoloStarterRun.RELIQUARY_VERSION)
	assert_not_null(old)
	if old == null:
		return
	autofree(old)
	var saved := old.opening_frontier()
	assert_true(old.authority.begin_ordinary_session(store, saved))
	assert_true(old.authority.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var restored := SoloStarterRun.rebuild_opening(store, catalog, old_setup.run_id)
	assert_not_null(restored)
	if restored != null:
		autofree(restored)
		assert_eq(restored.opening_frontier().image, saved.image)
		assert_not_null(restored.authority._reliquary_clue)
		for id: StringName in WildbornBites.PACK:
			assert_null(restored._floor.geometry().circle_center(id, 0))
	assert_true(store.close())


func test_wildborn_replay_keeps_each_recipe_population() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-wildborn-composed-recipe")
	var root := scratch.get_current_dir()
	var store := ProfileStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var cards: Array[StringName] = [&"P04", &"", &"", &"", &"", &"", &"", &"", &"", &""]
	var prep := RunPreparation.select(catalog, &"H02", &"W02", [&"R01", &"R03"], cards, {})
	for version: int in [4, 5, 6, 7, 8, 9, 10]:
		var setup := SoloStarterRun._opening_setup(StringName("wildborn-recipe-%d" % version), 304, catalog.revision)
		var run := SoloStarterRun._assemble_opening(store, prep, setup, version)
		assert_not_null(run)
		if run == null:
			store.close()
			return
		autofree(run)
		var image := run.opening_frontier()
		assert_true(run.authority.begin_ordinary_session(store, image))
		assert_true(run.authority.settle_orderly_quit())
		assert_true(store.close())
		assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
		var restored := SoloStarterRun.rebuild_opening(store, catalog, setup.run_id)
		assert_not_null(restored)
		if restored == null:
			store.close()
			return
		autofree(restored)
		assert_eq(restored.opening_frontier().image, image.image)
		assert_eq(restored.authority._seats[SoloStarterRun.SEAT].unified_offensive != null, version == 10)
		var geometry := restored._floor.geometry()
		for id: StringName in WildbornBites.PACK:
			assert_eq(geometry.circle_center(id, 0) != null, version in [5, 7, 9, 10])
		for id: StringName in WildbornPounces.PAIR:
			assert_eq(geometry.circle_center(id, 0) != null, version in [6, 7, 9, 10])
		for id: StringName in WildbornQuills.PAIR:
			assert_eq(geometry.circle_center(id, 0) != null, version in [8, 9, 10])
	assert_true(store.close())


func _run(store: ProfileStore, catalog: DefinitionCatalog) -> SoloStarterRun:
	var cards: Array[StringName] = [&"P04", &"", &"", &"", &"", &"", &"", &"", &"", &""]
	var prep := RunPreparation.select(catalog, &"H02", &"W02", [&"R01", &"R03"], cards, {}, {&"maximum_hp": 500})
	assert_not_null(prep)
	var run := SoloStarterRun.assemble(store, prep)
	assert_not_null(run)
	if run != null:
		autofree(run)
	return run


static func _first_move(run: SoloStarterRun) -> RunIntent:
	return RunIntent.new(run._setup.run_id, run._setup.epoch, SoloStarterRun.REALM, SoloStarterRun.SEAT, 1, 1,
		PlayerCommand.MOVE_AXES, PlayerCommand.new(PlayerCommand.MOVE_AXES, 1, 0))


static func _view(run: SoloStarterRun) -> Array:
	var view := run.authority.view_for(SoloStarterRun.SEAT)
	var fighters: Array = [[view.player.id, view.player.at.x, view.player.at.y]]
	for fighter: StarterEncounter.Fighter in view.others:
		fighters.append([fighter.id, fighter.at.x, fighter.at.y, QuantityCodec.encode(fighter.hp)])
	return [view.tick, run._followup_direction, fighters]
