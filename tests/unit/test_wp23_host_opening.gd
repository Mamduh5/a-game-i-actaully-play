extends GutTest

const ROSTER := preload("res://src/catalog/starter_roster.tres")
const HOST := &"host"
const GUEST := &"guest"
const RUN := &"wp23-durable-host-opening"
const REALM := WorldTopology.OVERWORLD
const Commit := ProfileStore.CommitResult


class InterruptedStore extends ProfileStore:
	var refuse := false
	var hide_opening_receipt := false
	var hide_interruption_receipt := false
	var _interruption_written := false

	func _commit_io() -> bool:
		if refuse:
			return false
		var committed := super._commit_io()
		if committed and hide_interruption_receipt:
			_interruption_written = true
		return committed and not hide_opening_receipt and not hide_interruption_receipt

	func lookup(operation: String) -> ProfileStore.Receipt:
		if ((hide_opening_receipt and operation.begins_with(ProfileStore.ORDINARY_SESSION_PREFIX)
				and operation.ends_with("/open")) or (hide_interruption_receipt and _interruption_written
				and operation.begins_with(SharedRunInterruption.PREFIX))):
			var receipt := ProfileStore.Receipt.new()
			receipt.id = operation
			receipt.status = Commit.UNKNOWN
			return receipt
		return super.lookup(operation)


class ReplayDeadline extends RunRecoveryWindow:
	var checks := 0

	func check(_now: int) -> bool:
		checks += 1
		return super.check(checks)


func test_original_room_opens_before_exposing_the_encounter() -> void:
	if not OS.has_feature("windows"):
		return
	var directory := DirAccess.create_temp("agip-room-opening")
	var store := InterruptedStore.new()
	assert_eq(store.open("alice", directory.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var setup := _setup(catalog.revision)
	var issuer := Crypto.new().generate_rsa(2048)
	var guest_key := Crypto.new().generate_rsa(2048)
	var local := _binding(setup, "alice", issuer, issuer)
	var remote := _binding(setup, "bob", issuer, guest_key)
	assert_eq(ProfileGrantSettlement.retain_original_binding(store, local, issuer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(store, remote, issuer).status, Commit.COMMITTED)
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {
		HOST: OrdinaryCurrency.begin(store, local, issuer, StarterEncounter.COMMON_CURRENCY),
		GUEST: OrdinaryCurrency.begin(store, remote, issuer, StarterEncounter.COMMON_CURRENCY),
	}
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var host := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	var guest := RunPreparation.select(catalog, &"H03", &"W02", [&"", &""], slots, {})
	var room := {"current": true}
	var opening := SharedStarterOpening.assemble(store, setup, host, guest, accounts,
		func() -> bool: return room.current)
	assert_not_null(opening)
	if opening == null:
		store.close()
		return
	var before: int = store.checkpoint().generation
	var run := String(RUN)
	var opening_claim := "ordinary-opening/" + run.sha256_text()
	room.current = false
	assert_null(opening.get("encounter"), "assembly must not expose the authority through the old entry")
	assert_null(opening.open(), "the original room expired before the first write")
	assert_true(store.frontier(run).is_empty())
	assert_eq(store.lookup_claim(opening_claim).status, Commit.MISSING)
	assert_eq(store.checkpoint().generation, before)
	room.current = true
	store.refuse = true
	assert_null(opening.open(), "a refused write cannot expose the authority")
	store.refuse = false
	room.current = false
	assert_null(opening.open(), "an expired room cannot retry a staged opening")
	assert_true(store.frontier(run).is_empty())
	assert_true(ProfileOrdinarySession.original_opening(store, run, String(setup.rules_revision),
		String(setup.catalog_revision), setup.epoch).is_empty())
	assert_eq(store.checkpoint().generation, before)
	room.current = true
	store.hide_opening_receipt = true
	assert_null(opening.open(), "a committed but unobserved receipt cannot expose the authority")
	assert_null(opening.get("encounter"))
	room.current = false
	store.hide_opening_receipt = false
	assert_null(opening.open(), "confirmation still requires the original room")
	room.current = true
	var encounter: StarterEncounter = opening.open()
	assert_not_null(encounter)
	if encounter == null:
		store.close()
		return
	var saved := store.verified_frontier(run)
	assert_eq(saved.get("tick"), 0)
	assert_eq(saved.get("epoch"), setup.epoch)
	var envelope: Array = bytes_to_var(saved["image"])
	assert_eq(bytes_to_var(envelope[2]), [SharedStarterOpening.RECIPE, SharedStarterOpening.RECIPE_VERSION,
		SoloStarterRun.WILDBORN_FULL_VERSION])
	assert_null(encounter._seats[HOST].unified_offensive)
	assert_null(encounter._seats[GUEST].unified_offensive)
	assert_eq(store.lookup_claim(opening_claim).status, Commit.COMMITTED)
	var original := ProfileOrdinarySession.original_opening(store, run, String(setup.rules_revision),
		String(setup.catalog_revision), setup.epoch)
	assert_eq(original, saved)
	assert_eq(store.checkpoint().generation, before + 1)
	assert_same(opening.open(), encounter)
	assert_eq(store.verified_frontier(run), saved, "exact retry keeps the original tick-zero receipt")
	assert_not_null(encounter.view_for(HOST))
	assert_not_null(encounter.view_for(GUEST))
	var initial := encounter.checkpoint()
	var guest_view := encounter.view_for(GUEST)
	var guest_scope := StarterRecipientMovement.new(encounter, GUEST).sample(guest_view, 1)
	var bytes := RecipientView.pack_encounter(guest_view, guest_scope.snapshot, guest_view.realm,
		encounter.party_statuses(), encounter.recipient_exploration(GUEST))
	var publication := SharedRecoveryFrame.publication(1, 0, 1, bytes)
	assert_not_null(publication)
	var published_views := SharedRecoveryFrame.History.new()
	published_views.remember(publication)
	var reward_prefix := SharedAdmissionSuffix.begin(encounter)
	var published_rewards := SharedRewardWire.PublicationHistory.new()
	while encounter.next_tick() <= 90 and encounter.reward_ordinals(GUEST).is_empty():
		if not encounter.close_tick():
			break
		assert_true(reward_prefix.append_closed_frame())
	var offer := encounter.reward_offer(GUEST, 1)
	assert_not_null(offer)
	if offer != null:
		published_rewards.remember(SharedRewardWire.offer(RUN, setup.epoch, offer), SharedRewardWire.Stage.OFFER,
			RUN, setup.epoch, encounter.next_tick() - 1)
		var option: StringName = offer.options.keys()[0]
		var requested := RunIntent.choose_reward(RUN, setup.epoch, REALM, GUEST,
			encounter.next_tick(), 1, 1, option)
		assert_eq(encounter.submit(HOST, requested), RunAuthority.Admission.WRONG_SEAT)
		assert_eq(encounter.stage_shared_reward(GUEST, setup.epoch + 1, 1, 1, option),
			RunAuthority.Admission.WRONG_EPOCH)
		assert_eq(encounter.stage_shared_reward(GUEST, setup.epoch, 1, 1, option), RunAuthority.Admission.QUEUED)
		assert_eq(encounter.stage_shared_reward(GUEST, setup.epoch, 1, 1, option), RunAuthority.Admission.DUPLICATE)
		assert_eq(encounter.stage_shared_reward(GUEST, setup.epoch, 1, 1, &"another-option"), RunAuthority.Admission.CONFLICT)
		assert_true(encounter.close_tick())
		assert_true(reward_prefix.append_closed_frame())
		assert_eq(encounter.reward_offer(GUEST, 1).options, offer.options)
		assert_eq(encounter.stage_shared_reward(GUEST, setup.epoch, 1, 1, option), RunAuthority.Admission.STALE_SEQUENCE)
		assert_eq(encounter.stage_shared_reward(GUEST, setup.epoch, 2, 1, option), RunAuthority.Admission.QUEUED)
		assert_not_null(encounter.reward_offer(GUEST, 1))
		assert_true(encounter.close_tick())
		assert_true(reward_prefix.append_closed_frame())
		for outcome: Dictionary in encounter.closed_result()["outcomes"]:
			if outcome.get("seat") == GUEST and outcome.get("request_sequence") == 2:
				published_rewards.remember(SharedRewardWire.result(RUN, setup.epoch, outcome),
					SharedRewardWire.Stage.RESULT, RUN, setup.epoch, encounter.next_tick() - 1)
		assert_null(encounter.reward_offer(GUEST, 1))
		assert_not_null(encounter.reward_offer(HOST, 1))
	var reward_cut := encounter.next_tick() - 1
	var world_witness := encounter.closed_shared_replay_witness()
	var combat_witness := encounter.closed_shared_combatant_ledgers()
	assert_true(ProfileMutation.valid_digest(world_witness))
	assert_true(ProfileMutation.valid_digest(combat_witness))
	var view_image := published_views.opening_image(setup.epoch, reward_cut)
	var combat_variants: Array[String] = [combat_witness, "0".repeat(64), ""]
	for index: int in combat_variants.size():
		var parked := reward_prefix.parked_frontier(RUN, index + 1, world_witness, view_image,
			published_rewards.image(), combat_variants[index])
		assert_not_null(parked)
		if parked == null:
			continue
		var retained := ProfileMutation.new()
		retained.id = parked.run
		retained.rules = String(setup.rules_revision)
		retained.catalog = String(setup.catalog_revision)
		retained.claims.append(parked.run)
		retained.frontier = parked
		assert_eq(store.commit_confirmed(retained).status, Commit.COMMITTED)
	assert_true(encounter.set_shared_guest_connected(false))
	assert_true(encounter.closed_shared_replay_witness().is_empty())
	var disconnected_at := encounter.next_tick()
	assert_true(encounter.close_tick())
	assert_eq(encounter.closed_input_frame().get("guest_links"), [false])
	assert_eq(encounter.closed_input_frame()["watermarks"][GUEST][1], 0)
	assert_true(reward_prefix.append_closed_frame())
	assert_true(encounter.close_tick())
	assert_false(encounter.closed_input_frame().has("guest_links"))
	assert_true(reward_prefix.append_closed_frame())
	assert_true(encounter._party.view(GUEST, CombatInstant.at_tick(disconnected_at + 1)).within_grace)
	assert_true(encounter.set_shared_guest_connected(true))
	assert_true(encounter.close_tick())
	assert_eq(encounter.closed_input_frame().get("guest_links"), [true])
	assert_true(reward_prefix.append_closed_frame())
	var returned_at := encounter.next_tick() - 1
	var continued := reward_prefix.parked_frontier(RUN, 1, encounter.closed_shared_replay_witness(),
		view_image, published_rewards.image(), encounter.closed_shared_combatant_ledgers())
	assert_not_null(continued)
	if continued == null:
		store.close()
		return
	var connection_history := ProfileMutation.new()
	connection_history.id = continued.run
	connection_history.rules = String(setup.rules_revision)
	connection_history.catalog = String(setup.catalog_revision)
	connection_history.claims.append(continued.run)
	connection_history.frontier = continued
	assert_eq(store.commit_confirmed(connection_history).status, Commit.COMMITTED)
	var returned_world := encounter.closed_shared_replay_witness()
	assert_true(encounter.settle_orderly_quit())
	assert_eq(encounter.stage_shared_reward(GUEST, setup.epoch, 3, 1, &""), RunAuthority.Admission.INACTIVE)
	var advance := ProfileMutation.new()
	advance.id = "advanced-shared-opening"
	advance.rules = String(setup.rules_revision)
	advance.catalog = String(setup.catalog_revision)
	advance.frontier = encounter._progression.frontier(encounter.next_tick() - 1)
	assert_eq(store.commit_confirmed(advance).status, Commit.COMMITTED)
	var unrelated := _binding(setup, "carol", issuer, guest_key)
	assert_eq(ProfileGrantSettlement.retain_original_binding(store, unrelated, issuer).status, Commit.COMMITTED)
	assert_true(store.close())
	assert_eq(store.open("alice", directory.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(store.verified_frontier(run).get("operation"), advance.id)
	assert_eq(ProfileOrdinarySession.original_opening(store, run, String(setup.rules_revision),
		String(setup.catalog_revision), setup.epoch), original)
	var generation: int = store.checkpoint().generation
	assert_eq(SharedStarterOpening.verify_parked_replay(store, catalog, RUN, "bob", issuer, 1,
		setup.epoch, returned_at), returned_world)
	var replay_deadline := ReplayDeadline.new()
	replay_deadline._return_due = 2
	assert_null(SharedStarterOpening._verify_parked_replay(store, catalog, RUN, "bob", issuer, 1,
		setup.epoch, returned_at, null, PackedByteArray(), replay_deadline))
	assert_eq(replay_deadline.checks, 3, "Replay checks the deadline at the opening and every closed tick.")
	assert_true(replay_deadline._expired)
	assert_eq(store.checkpoint().generation, generation)
	var after_links := SharedStarterOpening.rebuild_for_replay(store, catalog, RUN, "bob", issuer)
	assert_not_null(after_links)
	if after_links != null:
		assert_true(after_links._begin_detached_shared_opening_replay())
		var link_prefix := reward_prefix.image()
		var traced: Array[bool] = []
		var verify_link := func(closed_tick: int) -> bool:
			if closed_tick in [disconnected_at, disconnected_at + 1, returned_at]:
				var member := after_links._party.view(GUEST, CombatInstant.at_tick(closed_tick))
				traced.append(member.connected)
				return member.within_grace == (closed_tick < returned_at)
			return true
		assert_true(SharedAdmissionSuffix.replay(after_links, link_prefix,
			ProfileMutation.sha256(link_prefix), returned_at, verify_link))
		assert_eq(traced, [false, false, true])
		var changed := SharedAdmissionSuffix.read_image(link_prefix, returned_at)
		assert_eq(changed[1], SharedAdmissionSuffix.VERSION)
		changed[5][disconnected_at - 1].erase("guest_links")
		var missing := var_to_bytes(changed)
		var unproved := SharedStarterOpening.rebuild_for_replay(store, catalog, RUN, "bob", issuer)
		assert_not_null(unproved)
		if unproved != null:
			assert_true(unproved._begin_detached_shared_opening_replay())
			assert_false(SharedAdmissionSuffix.replay(unproved, missing, ProfileMutation.sha256(missing), returned_at))
	for index: int in combat_variants.size():
		var cold := SharedAdmissionSuffix.read_parked(store, RUN, index + 1, setup.epoch, reward_cut)
		var payload := SharedAdmissionSuffix.parked_payload(cold)
		assert_eq(payload.get("combatants", ""), combat_variants[index])
		var expected := "" if index == 1 else world_witness
		assert_eq(SharedStarterOpening.verify_parked_replay(store, catalog, RUN, "bob", issuer, index + 1,
			setup.epoch, reward_cut), expected)
	var rebuilt := SharedStarterOpening.rebuild_for_replay(store, catalog, RUN, "bob", issuer)
	assert_not_null(rebuilt)
	if rebuilt != null:
		assert_true(rebuilt.matches_shared_opening(original.image))
		assert_eq(rebuilt.checkpoint(), initial)
		assert_null(rebuilt.view_for(HOST))
		assert_false(rebuilt.begin_ordinary_session(store), "the original opening claim still owns live admission")
		assert_false(rebuilt.close_tick())
		assert_false(rebuilt._matches_replayed_guest_view(publication))
		assert_true(rebuilt._begin_detached_shared_opening_replay())
		assert_true(rebuilt._matches_replayed_guest_view(publication))
		assert_false(rebuilt._matches_replayed_guest_view(
			SharedRecoveryFrame.publication(1, 0, 1, "changed opening view".to_utf8_buffer())))
		assert_null(rebuilt.view_for(GUEST), "Detached projection cannot publish an unopened guest view.")
		var published: Variant = SharedRewardWire.published_through(published_rewards.image(), 1, reward_cut)
		assert_not_null(published)
		if published != null and published.size() == 2:
			var matches := func(tick: int) -> bool:
				for entry: SharedRewardWire.Publication in published:
					if entry.tick == tick and not rebuilt._matches_replayed_guest_reward(entry):
						return false
				return true
			var original_cut := SharedAdmissionSuffix.parked_payload(
				SharedAdmissionSuffix.read_parked(store, RUN, 1, setup.epoch, reward_cut))
			var closed_inputs: PackedByteArray = original_cut["inputs"]
			assert_true(SharedAdmissionSuffix.replay(rebuilt, closed_inputs, ProfileMutation.sha256(closed_inputs),
				reward_cut, matches))
			var result: SharedRewardWire.Publication = published.back()
			assert_eq(result.stage, SharedRewardWire.Stage.RESULT)
			result.digest = "0".repeat(64)
			assert_false(rebuilt._matches_replayed_guest_reward(result))
		else:
			assert_eq(published.size() if published != null else 0, 2)
	assert_null(SharedStarterOpening.rebuild_for_replay(store, catalog, RUN, "carol", issuer))
	assert_null(SharedStarterOpening.rebuild_for_replay(store, catalog, RUN, "bob", guest_key))
	assert_eq(store.checkpoint().generation, generation)
	assert_true(store.close())


func test_legacy_receipt_requires_the_original_projection() -> void:
	if not OS.has_feature("windows"):
		return
	var directory := DirAccess.create_temp("agip-legacy-room-opening")
	var store := ProfileStore.new()
	assert_eq(store.open("alice", directory.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var opening := ProfileMutation.Frontier.new()
	opening.run = "legacy-room-opening"
	opening.epoch = 1
	opening.image = PackedByteArray([1, 2, 3])
	var rules := String(SoloStarterRun.RULES)
	var catalog := String(ROSTER.compile().revision)
	var session := ProfileOrdinarySession.prepare(store, opening.run, rules, catalog, opening)
	assert_not_null(session)
	if session == null:
		store.close()
		return
	assert_true(session.open())
	assert_eq(ProfileOrdinarySession.original_opening(store, opening.run, rules, catalog, 1),
		store.verified_frontier(opening.run))
	assert_true(ProfileOrdinarySession.original_opening(store, opening.run, rules, catalog, 2).is_empty())
	assert_true(ProfileOrdinarySession.original_opening(store, opening.run, "other-rules", catalog, 1).is_empty())
	assert_true(session.settle())
	var successor := ProfileMutation.new()
	successor.id = "legacy-room-successor"
	successor.rules = rules
	successor.catalog = catalog
	successor.frontier = opening
	opening.tick = 1
	assert_eq(store.commit_confirmed(successor).status, Commit.COMMITTED)
	assert_eq(store.verified_frontier(opening.run).get("operation"), successor.id)
	assert_true(ProfileOrdinarySession.original_opening(store, opening.run, rules, catalog, 1).is_empty(),
		"having identical bytes at a later tick cannot replace the provenance of the opening")
	assert_true(store.close())


func test_shared_opening_holds_publication_and_owns_one_durable_activity() -> void:
	if not OS.has_feature("windows"):
		return
	var directory := DirAccess.create_temp("agip-shared-opening")
	var store := InterruptedStore.new()
	assert_eq(store.open("alice", directory.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var setup := _setup(catalog.revision)
	var issuer := Crypto.new().generate_rsa(2048)
	var guest := Crypto.new().generate_rsa(2048)
	var local := _binding(setup, "alice", issuer, issuer)
	var remote := _binding(setup, "bob", issuer, guest)
	assert_eq(ProfileGrantSettlement.retain_original_binding(store, remote, issuer).status, Commit.COMMITTED)
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {
		HOST: OrdinaryCurrency.begin(store, local, issuer, StarterEncounter.COMMON_CURRENCY),
		GUEST: OrdinaryCurrency.begin(store, remote, issuer, StarterEncounter.COMMON_CURRENCY),
	}
	var first := _encounter(setup, catalog, accounts)
	assert_not_null(first)
	if first == null:
		store.close()
		return
	var recipe := var_to_bytes(["starter", setup.seed])
	assert_false(first.require_shared_opening(recipe), "the host's original binding must also be retained")
	assert_eq(ProfileGrantSettlement.retain_original_binding(store, local, issuer).status, Commit.COMMITTED)
	var competitor := _encounter(setup, catalog, accounts)
	var legacy := _encounter(setup, catalog, accounts)
	assert_not_null(competitor)
	assert_not_null(legacy)
	if competitor == null or legacy == null:
		store.close()
		return
	assert_true(first.require_shared_opening(recipe))
	assert_true(competitor.require_shared_opening(recipe))
	assert_false(first.require_shared_opening(PackedByteArray([2])))
	var different_account := OrdinaryCurrency.begin(store, local, issuer, "currency/rare")
	assert_not_null(different_account)
	assert_false(first.attach_ordinary_currency(different_account))
	assert_false(first.place_object(&"late-stock", &"supply_container", RealmSweep.Point.new(175, 140)))
	var command := PlayerCommand.new(PlayerCommand.MANUAL, 130, 128)
	var input := RunIntent.new(RUN, setup.epoch, REALM, GUEST, 1, 1, command.action, command)
	store.refuse = true
	assert_false(legacy.begin_ordinary_session(store))
	assert_false(competitor.begin_ordinary_session(store))
	assert_false(first.begin_ordinary_session(store))
	assert_false(first.close_tick())
	assert_eq(first.submit(GUEST, input), RunAuthority.Admission.INACTIVE)
	assert_null(first.movement_state(GUEST, 1, 1))
	assert_null(first.view_for(HOST))
	assert_true(first.party_statuses().is_empty())
	assert_true(store.frontier(String(RUN)).is_empty())
	store.refuse = false
	store.hide_opening_receipt = true
	assert_false(first.begin_ordinary_session(store))
	assert_null(first.view_for(GUEST))
	store.hide_opening_receipt = false
	assert_true(first.begin_ordinary_session(store))
	var saved := store.verified_frontier(String(RUN))
	assert_eq(saved.get("tick"), 0)
	assert_eq(saved.get("epoch"), setup.epoch)
	var image: Variant = bytes_to_var(saved.image)
	assert_eq(image[2], recipe)
	assert_eq(image[4], [[GUEST, accounts[GUEST].original_binding_digest()], [HOST, accounts[HOST].original_binding_digest()]])
	assert_not_null(PartyProgression.reopen(setup, catalog, {"tick": 0, "epoch": setup.epoch, "image": image[3]}))
	assert_false(competitor.begin_ordinary_session(store))
	assert_false(competitor.close_tick())
	assert_false(legacy.begin_ordinary_session(store))
	assert_false(legacy.close_tick())
	assert_not_null(first.movement_state(GUEST, 1, 1))
	assert_eq(first.submit(GUEST, input), RunAuthority.Admission.QUEUED)
	assert_true(first.close_tick())
	assert_not_null(first.view_for(GUEST))
	assert_true(first.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("alice", directory.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_false(competitor.begin_ordinary_session(store))
	assert_eq(store.verified_frontier(String(RUN)).get("image"), saved.image)
	assert_true(store.close())


func test_original_host_interruption_reopens_once_and_preserves_an_earlier_victory() -> void:
	if not OS.has_feature("windows"):
		return
	var directory := DirAccess.create_temp("agip-room-interruption")
	var root := directory.get_current_dir()
	var store := InterruptedStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var issuer := Crypto.new().generate_rsa(2048)
	var guest_key := Crypto.new().generate_rsa(2048)
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var preparation := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	var interrupted := String(RUN) + "-interrupted"
	var victorious := String(RUN) + "-victorious"
	var crashed := String(RUN) + "-crashed"
	var original := {}
	var crashed_cut := {}
	var expected_common := 0
	var expected_pending := 0
	for run: String in [interrupted, victorious, crashed]:
		var setup := _setup(catalog.revision)
		setup.run_id = StringName(run)
		var local := _binding(setup, "alice", issuer, issuer)
		var remote := _binding(setup, "bob", issuer, guest_key)
		assert_eq(ProfileGrantSettlement.retain_original_binding(store, local, issuer).status, Commit.COMMITTED)
		assert_eq(ProfileGrantSettlement.retain_original_binding(store, remote, issuer).status, Commit.COMMITTED)
		var accounts: Dictionary[StringName, OrdinaryCurrency] = {
			HOST: OrdinaryCurrency.begin(store, local, issuer, StarterEncounter.COMMON_CURRENCY),
			GUEST: OrdinaryCurrency.begin(store, remote, issuer, StarterEncounter.COMMON_CURRENCY),
		}
		assert_false(SharedRunInterruption.confirm(store, run, issuer, 1, 1, 1))
		var opening := SharedStarterOpening.assemble(store, setup, preparation, preparation, accounts,
			func() -> bool: return true)
		var encounter := opening.open()
		assert_not_null(encounter)
		if encounter == null:
			store.close()
			return
		assert_true(encounter.close_tick())
		if run == interrupted:
			assert_true(encounter.settle_orderly_quit())
			assert_eq(SharedRunInterruption.unfinished_original_run(store), "")
			original = store.verified_frontier(run)
			var before := store.checkpoint()
			var ordinary_common: int = store.balance(ProfileShop.COMMON).native_at_scale(0)
			var ordinary_grants := store.pending_grants()
			assert_false(SharedRunInterruption.confirm(store, run, guest_key, 1, 1, 1))
			store.refuse = true
			assert_false(SharedRunInterruption.confirm(store, run, issuer, 1, 1, 1))
			store.refuse = false
			assert_eq(store.checkpoint(), before)
			store.hide_interruption_receipt = true
			assert_false(SharedRunInterruption.confirm(store, run, issuer, 1, 1, 1))
			assert_eq(SharedRunInterruption.confirmed_cut(store, run), {})
			store.hide_interruption_receipt = false
			assert_true(SharedRunInterruption.confirm(store, run, issuer, 1, 1, 1))
			var saved := store.checkpoint()
			assert_eq(saved["generation"], before["generation"] + 1)
			assert_false(SharedRunInterruption.confirm(store, run, issuer, 1, 1, 2))
			assert_false(SharedRunInterruption.confirm(store, run, issuer, 2, 1, 1))
			assert_true(SharedRunInterruption.confirm(store, run, issuer, 1, 1, 1))
			assert_eq(store.checkpoint(), saved)
			assert_eq(store.balance(ProfileShop.COMMON).native_at_scale(0), ordinary_common)
			assert_eq(store.pending_grants(), ordinary_grants)
			assert_eq(store.lookup_claim(RunVictoryPayout.receipt_id(run)).status, Commit.MISSING)
		elif run == victorious:
			assert_true(encounter.flush_ordinary_currency())
			expected_common = int(store.balance(ProfileShop.COMMON).native_at_scale(0)) + 6
			expected_pending = store.pending_grants().size() + 2
			var payout := RunVictoryPayout.prepare(store, setup.identity(), HOST, accounts,
				Quantity.from_count(5), Quantity.from_count(2), ProfileShop.COMMON, Quantity.from_count(1))
			assert_not_null(payout)
			if payout == null:
				store.close()
				return
			assert_true(payout.confirm(payout.draft(&"final-creator", 1, 2, 90_601)))
			var terminal := store.checkpoint()
			assert_true(SharedRunInterruption.confirm(store, run, issuer, 1, 2, 90_601))
			assert_eq(store.checkpoint(), terminal)
			assert_eq(SharedRunInterruption.confirmed_cut(store, run), {})
			assert_eq(SharedRunInterruption.unfinished_original_run(store), run)
			assert_eq(SharedRunInterruption.confirm_unproved_restart(store, run, issuer), SharedRunInterruption.ColdOutcome.TERMINAL)
			assert_eq(store.checkpoint(), terminal)
			assert_true(encounter.settle_orderly_quit())
		else:
			var opening_cut := store.verified_frontier(run)
			assert_true(store.close())
			assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
			assert_eq(SharedRunInterruption.unfinished_original_run(store), run)
			var before := store.checkpoint()
			assert_eq(SharedRunInterruption.confirm_unproved_restart(store, run, guest_key), SharedRunInterruption.ColdOutcome.SKIPPED)
			store.refuse = true
			assert_eq(SharedRunInterruption.confirm_unproved_restart(store, run, issuer), SharedRunInterruption.ColdOutcome.WAITING)
			store.refuse = false
			assert_eq(store.checkpoint(), before)
			store._interruption_written = false
			store.hide_interruption_receipt = true
			assert_eq(SharedRunInterruption.confirm_unproved_restart(store, run, issuer), SharedRunInterruption.ColdOutcome.WAITING)
			assert_eq(SharedRunInterruption.confirmed_cut(store, run), {})
			store.hide_interruption_receipt = false
			assert_eq(SharedRunInterruption.confirm_unproved_restart(store, run, issuer), SharedRunInterruption.ColdOutcome.INTERRUPTED)
			assert_eq(store.checkpoint()["generation"], before["generation"] + 1)
			crashed_cut = {"reason": SharedRunInterruption.UNPROVED_RESTART, "epoch": 1, "tick": 0,
				"issuer": ProfileGrant.fingerprint(issuer), "opening": opening_cut["operation"]}
			assert_eq(SharedRunInterruption.confirmed_cut(store, run), crashed_cut)
			assert_eq(store.verified_frontier(run), opening_cut)
			assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE)
	assert_true(store.close())
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	assert_eq(store.verified_frontier(interrupted), original)
	assert_eq(SharedRunInterruption.confirmed_cut(store, interrupted), {"generation": 1, "epoch": 1,
		"tick": 1, "issuer": ProfileGrant.fingerprint(issuer), "opening": original["operation"]})
	assert_eq(SharedRunInterruption.confirmed_cut(store, victorious), {})
	assert_eq(SharedRunInterruption.confirmed_cut(store, crashed), crashed_cut)
	var retained := store.checkpoint()
	assert_eq(SharedRunInterruption.confirm_unproved_restart(store, crashed, issuer), SharedRunInterruption.ColdOutcome.INTERRUPTED)
	assert_eq(store.checkpoint(), retained)
	assert_eq(store.balance(ProfileShop.RARE).native_at_scale(0), 2)
	assert_eq(store.balance(ProfileShop.COMMON).native_at_scale(0), expected_common)
	assert_eq(store.pending_grants().size(), expected_pending)
	assert_true(store.close())


static func _setup(revision: StringName) -> RunSetup:
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = RUN
	setup.authority_id = HOST
	setup.epoch = 1
	setup.seed = 3207
	setup.rules_revision = SoloStarterRun.RULES
	setup.catalog_revision = revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: REALM, GUEST: REALM}
	return setup


static func _binding(setup: RunSetup, recipient: String, issuer: CryptoKey, key: CryptoKey) -> ProfileGrant.Binding:
	var binding := ProfileGrant.Binding.new()
	binding.run = String(setup.run_id)
	binding.rules = String(setup.rules_revision)
	binding.catalog = String(setup.catalog_revision)
	binding.recipient = recipient
	binding.issuer = issuer
	binding.recipient_key = key
	return binding


static func _encounter(setup: RunSetup, catalog: DefinitionCatalog,
		accounts: Dictionary[StringName, OrdinaryCurrency]) -> StarterEncounter:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var host := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	var guest := RunPreparation.select(catalog, &"H03", &"W02", [&"", &""], slots, {})
	var progression := PartyProgression.begin(setup, {HOST: host, GUEST: guest})
	var floor := WorldExploration.create(WorldTopology.generate(setup.seed), [HOST, GUEST])
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	for seat: StringName in [HOST, GUEST]:
		var build := StarterEncounter.Build.new()
		build.preparation = host if seat == HOST else guest
		build.powers = progression.reward_queue(seat)
		build.start = RealmSweep.Point.new(90, 128 if seat == HOST else 176)
		build.maximum_hp = Quantity.from_count(100)
		builds[seat] = build
	var encounter := StarterEncounter.assemble(setup, HOST, floor, builds, progression)
	return encounter if encounter != null and encounter.bind_enemy_currency(accounts) else null
