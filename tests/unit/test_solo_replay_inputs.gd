extends GutTest

const COMMIT := ProfileStore.CommitResult
const ROSTER := preload("res://src/catalog/starter_roster.tres")
const SEAT := SoloStarterRun.SEAT
const LARGE_SEQUENCE := 9007199254740993


func test_closed_input_through_collapse_fits_one_profile_proof() -> void:
	var recorder := SoloReplayInputs.new()
	var through := RunParty.COLLAPSE_TICK
	for tick: int in range(1, through):
		var facts := _motion_receipt(tick)
		recorder._capture(1, {"tick": tick, "accepted": [facts], "conflicts": [], "overflowed": [],
			"outcomes": []}, SEAT)
	var final := {"tick": through, "accepted": [_motion_receipt(through)], "conflicts": [],
		"overflowed": [], "outcomes": []}
	var opening := PackedByteArray([1])
	var witness := "a".repeat(64)
	var image := recorder.stage(opening, 1, final, SEAT, witness)
	assert_gt(recorder._expanded_bytes, ProfileMutation.MAX_BYTES)
	assert_gt(image.size(), 0)
	assert_lte(image.size(), ProfileMutation.MAX_BYTES)
	var fields := SoloReplayInputs.restore_image(image, through)
	assert_false(fields.is_empty())
	if fields.is_empty():
		return
	assert_eq(fields[0], SoloReplayInputs.COMPRESSED_RESOLVED_VERSION)
	assert_eq(fields[1], opening)
	assert_eq(fields[4], witness)
	var next := 1
	for block: Array in fields[2]:
		assert_lte(block[0], SoloReplayInputs.INPUT_BLOCK_BYTES)
		var rows := SoloReplayInputs._read_block(block)
		assert_false(rows.is_empty())
		if rows.is_empty():
			return
		var last := next + rows.size() - 1
		assert_eq(rows.front(), [next, 1, [_motion_receipt(next)], {}])
		assert_eq(rows.back(), [last, 1, [_motion_receipt(last)], {}])
		next += rows.size()
	assert_eq(next, through + 1)


func test_compressed_proof_rejects_oversized_and_non_input_blocks() -> void:
	var fields := [SoloReplayInputs.COMPRESSED_RESOLVED_VERSION, PackedByteArray([1]), [], [], "a".repeat(64)]
	var non_input := var_to_bytes({"unexpected": true})
	var block := [non_input.size(), non_input.compress(FileAccess.COMPRESSION_ZSTD)]
	fields[2] = [[SoloReplayInputs.INPUT_BLOCK_BYTES + 1, block[1]]]
	assert_eq(SoloReplayInputs.restore_image(var_to_bytes(fields), 1), [])
	fields[2] = [block]
	assert_eq(SoloReplayInputs._read_block(block), [])
	var too_many: Array = []
	too_many.resize(SoloReplayInputs.MAX_INPUT_BLOCKS + 1)
	too_many.fill(block)
	fields[2] = too_many
	assert_eq(SoloReplayInputs.restore_image(var_to_bytes(fields), too_many.size()), [])


static func _motion_receipt(tick: int) -> Dictionary:
	var command := PlayerCommand.new(PlayerCommand.MOVE_TO, (tick % 199) / 3.0, (tick % 181) / 7.0)
	return RunIntent.new(&"long-prefix", 1, SoloStarterRun.REALM, SEAT, tick,
		LARGE_SEQUENCE + tick, command.action, command).receipt()


func test_committed_prefix_replays_from_the_original_opening_after_cold_reopen() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-discovery-prefix")
	var root := scratch.get_current_dir()
	var store := ProfileStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var live := _begin(store, catalog)
	assert_true(_step(live, LARGE_SEQUENCE))
	assert_true(_step(live))
	assert_true(_step(live, LARGE_SEQUENCE + 2))
	var proof := live.replay_frontier()
	assert_not_null(proof)
	assert_eq(proof.tick, 3)
	var image: Array = bytes_to_var(proof.image)
	assert_eq(image[2].size(), 2, "the idle interval is implicit")
	assert_eq(image[2][0][2][0]["sequence"], LARGE_SEQUENCE)
	assert_eq(_commit(store, proof, catalog.revision), COMMIT.COMMITTED)
	assert_eq(store.verified_frontier(proof.run)["tick"], 3)
	assert_true(live.authority.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var head := store.checkpoint()
	assert_eq(head.generation, 3)
	var replay := SoloStarterRun.replay_discoveries(store, catalog, StringName(proof.run))
	assert_eq(replay.get("tick"), 3)
	assert_eq(replay.get("witness"), image[4])
	assert_true(replay.get("discoveries", [false]).is_empty())
	assert_eq(store.checkpoint(), head, "cold replay cannot post currency or reopen the run")
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)

	# Replace the disposable projection without replacing its receipt.
	image[4] = "0".repeat(64)
	assert_true(store._db.call(&"query_with_bindings", "UPDATE frontiers SET image=? WHERE run_id=?",
		[var_to_bytes(image), proof.run]))
	assert_true(store.verified_frontier(proof.run).is_empty())
	assert_true(SoloStarterRun.replay_discoveries(store, catalog, StringName(proof.run)).is_empty())
	assert_true(store.close())


func test_a_new_receipt_cannot_make_an_altered_opening_or_a_missing_input_replay() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-discovery-prefix-opposing")
	var store := ProfileStore.new()
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	for alteration: String in ["opening", "movement", "discoveries"]:
		var live := _begin(store, catalog)
		assert_true(_step(live, LARGE_SEQUENCE))
		assert_true(_step(live))
		var proof := live.replay_frontier()
		assert_not_null(proof)
		var image: Array = bytes_to_var(proof.image)
		match alteration:
			"opening":
				var opening: Array = bytes_to_var(image[1])
				opening[6] = opening[6] ^ 1
				image[1] = var_to_bytes(opening)
			"movement":
				image[2].clear()
			"discoveries":
				image[3].append({"discovery": &"W04", "owner": SEAT})
		proof.image = var_to_bytes(image)
		assert_eq(_commit(store, proof, catalog.revision), COMMIT.COMMITTED)
		assert_false(store.verified_frontier(proof.run).is_empty())
		assert_true(SoloStarterRun.replay_discoveries(store, catalog, StringName(proof.run)).is_empty(), alteration)
		assert_true(live.authority.settle_orderly_quit())
	assert_true(store.close())


func test_detached_discovery_replay_can_end_on_a_live_stock_pickup() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-replay-stock")
	var root := scratch.get_current_dir()
	var store := ProfileStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var live := _begin(store, catalog, &"W01")
	var at := live._floor.geometry().circle_center(SoloStarterRun.OPENING_SUPPLY, 0)
	assert_not_null(at)
	if at == null:
		return
	var commands: Array[StringName] = [PlayerCommand.TARGET, PlayerCommand.MOVE_TO]
	for index: int in commands.size():
		var command := PlayerCommand.new(commands[index], at.x, at.y)
		var input := RunIntent.new(live._setup.run_id, 1, SoloStarterRun.REALM, SEAT,
			live.authority.next_tick(), index + 1, command.action, command)
		assert_eq(live.authority.submit(SEAT, input), RunAuthority.Admission.QUEUED)
		assert_true(_step(live))
	var collected := false
	for attempt: int in 40:
		assert_true(_step(live))
		collected = live.authority.closed_result().outcomes.any(func(row: Dictionary) -> bool:
			return row.get("container") == SoloStarterRun.OPENING_SUPPLY and row.get("issued", false))
		if collected:
			break
	assert_true(collected, "The live opening settled the container on the proof's final tick.")
	if not collected:
		return
	var currency := StarterEncounter.COMMON_CURRENCY
	assert_eq(store.balance(currency).native_at_scale(0), 3)
	var proof := live.replay_frontier()
	assert_not_null(proof)
	if proof == null:
		return
	assert_eq(_commit(store, proof, catalog.revision), COMMIT.COMMITTED)
	assert_true(live.authority.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var original := store.checkpoint()
	var replay := SoloStarterRun.replay_discoveries(store, catalog, StringName(proof.run))
	assert_eq(replay.get("tick"), proof.tick)
	assert_true(replay.get("discoveries", [false]).is_empty())
	assert_eq(store.checkpoint(), original)
	assert_eq(store.balance(currency).native_at_scale(0), 3)
	assert_true(store.close())


func test_missing_closed_tick_disables_the_prefix_without_stopping_play() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-discovery-prefix-gap")
	var store := ProfileStore.new()
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var live := _begin(store, ROSTER.compile())
	assert_true(live.authority.close_tick())
	assert_true(_step(live))
	assert_null(live.replay_frontier())
	assert_true(_step(live))
	assert_null(live.replay_frontier())
	assert_true(live.authority.settle_orderly_quit())
	assert_true(store.close())


func _begin(store: ProfileStore, catalog: DefinitionCatalog, weapon: StringName = &"W02") -> SoloStarterRun:
	var cards: Array[StringName] = [&"P04", &"", &"", &"", &"", &"", &"", &"", &"", &""]
	var prep := RunPreparation.select(catalog, &"H02", weapon, [&"R01", &"R03"], cards, {}, {&"maximum_hp": 500})
	var live := autofree(SoloStarterRun.assemble(store, prep)) as SoloStarterRun
	assert_not_null(live)
	assert_true(live.authority.begin_ordinary_session(store, live.opening_frontier()))
	return live


func _step(live: SoloStarterRun, sequence: int = 0) -> bool:
	if sequence > 0:
		var command := PlayerCommand.new(PlayerCommand.MOVE_AXES, 1, 0)
		var input := RunIntent.new(live._setup.run_id, live._setup.epoch, SoloStarterRun.REALM, SEAT,
			live.authority.next_tick(), sequence, command.action, command)
		assert_eq(live.authority.submit(SEAT, input), RunAuthority.Admission.QUEUED)
	if not live.authority.close_tick():
		return false
	live._replay_inputs.capture(live.authority, SEAT)
	return true


static func _commit(store: ProfileStore, proof: ProfileMutation.Frontier, catalog: StringName) -> ProfileStore.CommitResult:
	var mutation := ProfileMutation.new()
	mutation.id = "test/proof/" + proof.run
	mutation.rules = String(SoloStarterRun.RULES)
	mutation.catalog = String(catalog)
	mutation.frontier = proof
	return store.commit_confirmed(mutation).status


class HeldDiscoveryStore extends ProfileStore:
	var held_claim := "progression/discovery/W04"
	var refuse_discovery := true
	var hide_discovery_receipt := false
	var discovery_requests: Array[String] = []
	var _writing_discovery := false

	func commit(mutation: ProfileMutation) -> ProfileStore.Receipt:
		_writing_discovery = held_claim in mutation.claims
		if _writing_discovery:
			discovery_requests.append(mutation.record())
		var receipt := super.commit(mutation)
		_writing_discovery = false
		return receipt

	func _commit_io() -> bool:
		if _writing_discovery and refuse_discovery:
			return false
		var committed := super._commit_io()
		return committed and not (_writing_discovery and hide_discovery_receipt)

	func lookup(operation: String) -> ProfileStore.Receipt:
		if hide_discovery_receipt and (operation.begins_with("solo-discovery/")
				or operation.begins_with(RunVictoryPayout.RECEIPT_PREFIX)):
			var receipt := ProfileStore.Receipt.new()
			receipt.id = operation
			receipt.status = COMMIT.UNKNOWN
			return receipt
		return super.lookup(operation)


func test_discovery_wait_retries_the_same_personal_award_before_publishing() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-live-discovery-wait")
	var root := scratch.get_current_dir()
	var store := HeldDiscoveryStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var live := _piercing_run(store, catalog)
	assert_not_null(live)
	if live == null:
		store.close()
		return
	var authority := live.authority
	var run := live._setup.run_id
	var tick := authority.next_tick()
	var previous := authority.closed_result()
	var inputs := authority.closed_input_frame()
	var facts := ProfileProgression.open(store, catalog)
	var claim := facts.discovery_claim(PiercingMastery.DISCOVERY)
	var prior_frontier: int = store.verified_frontier(String(run)).get("tick", -1)
	assert_true(prior_frontier >= 0 and prior_frontier < tick)
	assert_eq(store.lookup_claim(claim).status, COMMIT.MISSING)
	assert_null(authority.view_for(SEAT))
	assert_null(live.replay_frontier())
	assert_false(authority.request_local_reward(SEAT, 1, &"P04"))

	var move := PlayerCommand.new(PlayerCommand.MOVE_AXES, 1, 0)
	var intent := RunIntent.new(run, 1, SoloStarterRun.REALM, SEAT, tick, 99, move.action, move)
	assert_eq(authority.submit(SEAT, intent), RunAuthority.Admission.INACTIVE)
	assert_false(authority.settle_orderly_quit())
	assert_eq(authority.closed_result(), previous)
	assert_eq(authority.closed_input_frame(), inputs)
	assert_eq(authority.next_tick(), tick)

	store.refuse_discovery = false
	store.hide_discovery_receipt = true
	assert_false(authority.close_tick(), "An unobserved SQLite commit keeps the resolved group private.")
	assert_true(store.checkpoint().is_empty())
	assert_eq(authority.closed_result(), previous)
	assert_eq(authority.next_tick(), tick)
	store.hide_discovery_receipt = false
	assert_true(authority.close_tick())
	assert_gt(live.discovery_fault_usec(), 0)
	assert_eq(authority.next_tick(), tick + 1)
	assert_not_null(authority.view_for(SEAT))
	assert_true(store.discovery_requests.size() >= 3)
	for request: String in store.discovery_requests:
		assert_eq(request, store.discovery_requests.front(), "All retries use the original operation and image.")
	var frontier := store.verified_frontier(String(run))
	assert_eq(frontier.get("tick"), tick)
	assert_eq(store.lookup_claim(claim).id, frontier.get("operation"))
	assert_eq(facts.access_to(PiercingMastery.DISCOVERY), ProfileProgression.Access.DISCOVERED)
	assert_true(authority.settle_orderly_quit())
	assert_true(store.close())

	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var saved := store.checkpoint()
	var recovered := SoloStarterRun.replay_discoveries(store, catalog, run)
	assert_eq(recovered.get("tick"), tick)
	var discoveries: Array = recovered.get("discoveries", [])
	var published := SoloReplayInputs.facts_for(authority.closed_result(), SEAT)
	assert_eq(discoveries.slice(-published.size()), published)
	assert_eq(discoveries.filter(func(fact: Dictionary) -> bool: return fact["discovery"] == &"W04").size(), 1)
	assert_eq(store.checkpoint(), saved, "Detached replay cannot issue or settle anything.")
	assert_eq(store.verified_frontier(String(run)), frontier)
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)
	assert_true(store.close())


func test_late_discovery_and_victory_keep_the_exact_adjudication_across_retry_and_reopen() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-late-solo-discovery")
	var root := scratch.get_current_dir()
	var store := HeldDiscoveryStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := _recipe_catalog()
	var live := _begin(store, catalog)
	var run := live._setup.run_id
	var last_replay_tick := SoloReplayInputs.MAX_TICKS
	# Advance only the recorder to isolate the elapsed-time storage boundary.
	for tick: int in range(1, last_replay_tick + 1):
		live._replay_inputs._capture(1, {"tick": tick, "accepted": [], "conflicts": [],
			"overflowed": [], "outcomes": []}, SEAT)
	assert_false(live._replay_inputs.capacity_exhausted())
	assert_eq(live._replay_inputs._through, last_replay_tick)
	var tick := last_replay_tick + 1
	var fact := {"owner": SEAT, "discovery": &"W04", "source": SpectralLance.FAMILY,
		"verified_at": tick}
	var recipe := {"owner": SEAT, "recipe": TEST_RECIPE, "ordinal": 6, "tick": tick}
	var observation := {"tick": tick, "accepted": [], "conflicts": [], "overflowed": [],
		"outcomes": [{"discovery": fact}, {"seat": SEAT, "reward": 6, "choice": TEST_RECIPE,
			"selection": RunRewardQueue.Selection.APPLIED}]}
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {SEAT: live._earnings}
	var payout := RunVictoryPayout.prepare(store, live.authority._identity, SEAT, accounts,
		Quantity.from_count(9), Quantity.from_count(2), RunVictoryPayout.COMMON, Quantity.from_count(3))
	assert_not_null(payout)
	if payout == null:
		store.close()
		return
	var victory := payout.draft(&"final-creator", 1, 1, tick)
	assert_not_null(victory)
	if victory == null:
		store.close()
		return
	var digest := "a".repeat(64)
	var witness := func() -> String: return digest
	assert_false(live._confirm_discoveries(1, observation, witness, victory))
	assert_true(live._replay_inputs.capacity_exhausted())
	assert_eq(store.lookup_claim(store.held_claim).status, COMMIT.MISSING)
	assert_eq(store.lookup(victory.id).status, COMMIT.MISSING)
	store.refuse_discovery = false
	# Hide the actual COMMIT response and its lookup while the transaction is pending.
	store.hide_discovery_receipt = true
	assert_false(live._confirm_discoveries(1, observation, witness, victory))
	assert_true(store.checkpoint().is_empty())
	store.hide_discovery_receipt = false
	assert_true(live._confirm_discoveries(1, observation, witness, victory))
	assert_eq(store.discovery_requests.size(), 3)
	for request: String in store.discovery_requests:
		assert_eq(request, store.discovery_requests.front())
	assert_eq(store.lookup_claim(store.held_claim).id, victory.id)
	var recipe_claim := live._progression.recipe_claim(TEST_RECIPE, ProfileProgression.Knowledge.VERIFIED)
	assert_eq(store.lookup_claim(recipe_claim).id, victory.id)
	assert_eq(store.lookup_claim(victory.id).id, victory.id)
	assert_eq(store.balance(RunVictoryPayout.COMMON).native_at_scale(0), 12)
	assert_eq(store.balance(RunVictoryPayout.RARE).native_at_scale(0), 2)
	assert_true(live.authority.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var head := store.checkpoint()
	var saved := store.verified_frontier(String(run))
	assert_eq(saved.get("tick"), tick)
	var expected := {"tick": tick, "epoch": 1, "witness": digest, "facts": [fact, recipe]}
	assert_eq(SoloStarterRun.read_discovery_settlement(store, catalog, run, victory.id), expected)
	assert_eq(SoloStarterRun.read_discovery_settlement(store, catalog, &"different-run", victory.id), {})
	assert_eq(RunVictoryPayout.solo_victory_context(store, String(run)), {})
	assert_eq(SoloStarterRun.replay_discoveries(store, catalog, run), {})
	assert_eq(store.checkpoint(), head)
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)
	var advanced := ProfileMutation.Frontier.new()
	advanced.run = String(run)
	advanced.epoch = 1
	advanced.tick = tick + 1
	advanced.image = PackedByteArray([1])
	assert_eq(_commit(store, advanced, catalog.revision), COMMIT.COMMITTED)
	assert_eq(store.verified_frontier(String(run)).get("tick"), advanced.tick)
	assert_eq(store.save_backup("late-occurrence"), ProfileStore.BackupResult.SAVED)
	assert_eq(SoloStarterRun.read_discovery_settlement(store, catalog, run, victory.id), expected)
	assert_true(store._db.call(&"query_with_bindings", "UPDATE receipts SET request=? WHERE operation=?",
		["altered adjudication", victory.id]))
	assert_eq(SoloStarterRun.read_discovery_settlement(store, catalog, run, victory.id), {})
	assert_true(store.close())


func test_solo_victory_retains_the_applied_build_with_a_late_recipe() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-solo-victory-context")
	var root := scratch.get_current_dir()
	var store := HeldDiscoveryStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := _recipe_catalog()
	var live := _begin(store, catalog)
	var run := String(live._setup.run_id)
	var progression := live.authority._progression
	var arrival := RunParty.COLLAPSE_TICK
	var tick := arrival + 900
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {SEAT: live._earnings}
	var payout := RunVictoryPayout.prepare(store, live._setup.identity(), SEAT, accounts,
		Quantity.from_count(9), Quantity.from_count(2), RunVictoryPayout.COMMON, Quantity.from_count(3), progression)
	assert_not_null(payout)
	if payout == null:
		store.close()
		return
	assert_null(payout.draft(&"final-creator", 1, 1, arrival))
	progression.enter_gateway(arrival)
	for level: int in range(1, 9):
		assert_eq(progression.grant_xp(StringName("fixture-xp/" + str(level)),
			PartyProgression.xp_to_next(level), arrival + level), PartyProgression.Award.APPLIED)
		if level <= RunRewardQueue.MAX_RANK:
			assert_eq(progression.select(SEAT, level, TEST_BASE), RunRewardQueue.Selection.APPLIED)
		elif level == 6:
			assert_eq(progression.select(SEAT, level, &"overflow.damage"), RunRewardQueue.Selection.APPLIED)
	assert_eq(progression.select(SEAT, 7, TEST_RECIPE), RunRewardQueue.Selection.APPLIED)
	var victory := payout.draft(&"final-creator", 1, 2, tick)
	assert_not_null(victory)
	if victory == null:
		store.close()
		return
	var expected := {"role": RunSetup.Role.SOLO, "party_size": 1, "challenge": &"normal",
		"world_ticks": arrival, "arena_ticks": 900, "level": 9, "hero": &"H02", "weapon": &"W02",
		"runes": [&"R01", &"R03"], "upgrades": {&"maximum_hp": 500},
		"powers": [[TEST_BASE, 5, TEST_RECIPE]], "overflow": {&"overflow.damage": 300}}
	assert_eq(progression.reward_queue(SEAT).pending_ordinals(), [8])
	assert_eq(RunVictoryPayout.solo_victory_context(store, run), {})
	assert_eq(RunVictoryPayout.solo_victory_page(store)["records"], [])

	# Exercise the existing fallback when a new recipe shares the terminal cut.
	live._replay_inputs._through = tick - 1
	live._replay_inputs._expanded_bytes = SoloReplayInputs.MAX_EXPANDED_INPUT_BYTES
	var fact := {"owner": SEAT, "recipe": TEST_RECIPE, "ordinal": 7, "tick": tick}
	var observation := {"tick": tick, "accepted": [], "conflicts": [], "overflowed": [], "outcomes": [
		{"seat": SEAT, "reward": 7, "choice": TEST_RECIPE, "selection": RunRewardQueue.Selection.APPLIED}]}
	var witness := func() -> String: return "d".repeat(64)
	store.held_claim = live._progression.recipe_claim(TEST_RECIPE, ProfileProgression.Knowledge.VERIFIED)
	assert_false(live._confirm_discoveries(2, observation, witness, victory))
	assert_eq(RunVictoryPayout.solo_victory_context(store, run), {})
	store.refuse_discovery = false
	store.hide_discovery_receipt = true
	assert_false(live._confirm_discoveries(2, observation, witness, victory))
	assert_eq(RunVictoryPayout.solo_victory_context(store, run), {})
	store.hide_discovery_receipt = false
	assert_true(live._confirm_discoveries(2, observation, witness, victory))
	assert_eq(store.discovery_requests.size(), 3)
	for request: String in store.discovery_requests:
		assert_eq(request, store.discovery_requests.front())
	assert_eq(RunVictoryPayout.solo_victory_context(store, run), expected)
	assert_true(live.authority.settle_orderly_quit())
	assert_true(store.close())

	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var head := store.checkpoint()
	assert_eq(RunVictoryPayout.solo_victory_context(store, run), expected)
	assert_eq(RunVictoryPayout.solo_victory_page(store), {"records": [expected], "older": 0})
	assert_eq(store.balance(RunVictoryPayout.COMMON).native_at_scale(0), 12)
	assert_eq(store.balance(RunVictoryPayout.RARE).native_at_scale(0), 2)
	var discovery := SoloStarterRun.read_discovery_settlement(store, catalog, live._setup.run_id, victory.id)
	assert_eq(discovery, {"tick": tick, "epoch": 2, "witness": witness.call(), "facts": [fact]})
	assert_eq(store.checkpoint(), head)
	var other := _begin(store, catalog)
	assert_eq(RunVictoryPayout.solo_victory_context(store, String(other._setup.run_id)), {})
	assert_eq(RunVictoryPayout.solo_victory_context(store, run), expected)
	assert_true(other.authority.settle_orderly_quit())

	# Add enough completed cuts to cross a page boundary. One has the legacy
	# terminal format and one contains an unusable build row.
	for index: int in RunVictoryPayout.RECORDS_PER_PAGE:
		var id := "solo-fixture-record-%d" % index
		var receipt := ProfileMutation.new()
		receipt.id = RunVictoryPayout.receipt_id(id)
		receipt.rules = victory.rules
		receipt.catalog = victory.catalog
		receipt.claims.append(receipt.id)
		receipt.frontier = ProfileMutation.Frontier.new()
		receipt.frontier.run = id
		receipt.frontier.epoch = 2
		receipt.frontier.tick = tick + index + 1
		var context := expected.duplicate(true)
		context["arena_ticks"] += index + 1
		var terminal := [RunVictoryPayout.RECEIPT_PREFIX, 1, id, receipt.rules, receipt.catalog,
			2, receipt.frontier.tick, &"final-creator", 1]
		if index > 0:
			if index == 1:
				context["powers"] = [[TEST_BASE]]
			terminal[1] = RunVictoryPayout.SOLO_CONTEXT_FRONTIER
			terminal.append(context)
		receipt.frontier.image = var_to_bytes(terminal)
		assert_eq(store.commit_confirmed(receipt).status, COMMIT.COMMITTED)
	var profile_before_browsing := store.checkpoint()
	var newest := RunVictoryPayout.solo_victory_page(store)
	assert_eq(newest["records"].size(), RunVictoryPayout.RECORDS_PER_PAGE - 2)
	assert_eq(newest["records"].front()["arena_ticks"], 900 + RunVictoryPayout.RECORDS_PER_PAGE)
	assert_gt(newest["older"], 0)
	assert_eq(RunVictoryPayout.solo_victory_page(store, newest["older"]), {"records": [expected], "older": 0})
	var panel: ProfileCodexPanel = autofree(preload("res://src/presentation/profile_codex_panel.tscn").instantiate())
	add_child(panel)
	assert_true(panel.show_profile(ProfileProgression.open(store, catalog), catalog, ROSTER.display_names, store))
	panel._tabs.current_tab = panel._record_tab
	assert_eq(panel._entries.item_count, RunVictoryPayout.RECORDS_PER_PAGE - 2)
	assert_true(panel._newer.disabled)
	panel._older.pressed.emit()
	assert_eq(panel._entries.item_count, 1)
	assert_string_contains(panel._requirements.text, "Rank 5")
	assert_string_contains(panel._requirements.text, "Maximum HP +5.00%")
	assert_string_contains(panel._requirements.text, "Damage +3.00%")
	assert_true(panel._older.disabled)
	panel._newer.pressed.emit()
	assert_eq(panel._entries.item_count, RunVictoryPayout.RECORDS_PER_PAGE - 2)
	assert_eq(store.checkpoint(), profile_before_browsing)
	assert_true(store.close())


func test_a_reopened_profile_cannot_confirm_the_old_run_discovery() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-live-discovery-custody")
	var replacement := DirAccess.create_temp("agip-live-discovery-replacement")
	var root := scratch.get_current_dir()
	var store := HeldDiscoveryStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := ROSTER.compile()
	var live := _piercing_run(store, catalog)
	assert_not_null(live)
	if live == null:
		store.close()
		return
	var tick := live.authority.next_tick()
	var operation := live._discovery_commit.id
	assert_true(store.close())
	assert_eq(store.open("alice", replacement.get_current_dir()), ProfileStore.OpenResult.OPENED)
	store.refuse_discovery = false
	assert_false(live.authority.close_tick())
	assert_eq(live.authority.next_tick(), tick)
	assert_eq(store.lookup(operation).status, COMMIT.MISSING)
	assert_eq(store.checkpoint().get("generation"), 0)
	assert_true(store.close())

	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE)
	assert_eq(store.lookup(operation).status, COMMIT.MISSING)
	assert_false(live.authority.close_tick())
	assert_eq(live.authority.next_tick(), tick)
	assert_true(store.close())


func _piercing_run(store: ProfileStore, catalog: DefinitionCatalog) -> SoloStarterRun:
	# This seed supplies the ordinary first Lance offer and the aligned follow-up route.
	var setup := SoloStarterRun._opening_setup(&"solo-settlement-test", 6733472299287789618, catalog.revision)
	var choices: Array[StringName] = []
	choices.resize(RunPreparation.CANDIDATE_SLOTS)
	var prep := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], choices, {})
	var live := autofree(SoloStarterRun._assemble_opening(store, prep, setup)) as SoloStarterRun
	if live == null or not live.authority.begin_ordinary_session(store, live.opening_frontier()):
		return null
	if not _step(live) or not live.authority.request_local_reward(SEAT, 1, &"P04") or not _step(live):
		fail_test("The ordinary first offer did not award Lance.")
		return null
	var rear := live._floor.geometry().circle_center(SoloStarterRun.OPENING_ENEMIES[1], 0)
	if rear == null or not _move(live, rear.x, rear.y, 1):
		return null
	for count: int in 360:
		if live.opening_encounter_cleared():
			break
		if not _step(live):
			return null
	if not live.opening_encounter_cleared():
		fail_test("The opening enemies did not clear.")
		return null
	var center := live._floor.module_center(WorldTopology.ANCHORS[0])
	if not _move(live, center.x, center.y, 2):
		return null
	for count: int in 120:
		var at := live.authority.view_for(SEAT).player.at
		if Vector2(at.x, at.y).distance_to(Vector2(center.x, center.y)) < 0.2:
			break
		if not _step(live):
			return null
	var direction := live._followup_direction
	if not _move(live, center.x + direction.x * 162.0, center.y + direction.y * 162.0, 3):
		return null
	for count: int in 240:
		if not _step(live):
			return live if live._discovery_commit != null else null
	fail_test("The aligned follow-up did not stage a discovery.")
	return null


func _move(live: SoloStarterRun, x: float, y: float, sequence: int) -> bool:
	var command := PlayerCommand.new(PlayerCommand.MOVE_TO, x, y)
	var intent := RunIntent.new(live._setup.run_id, 1, SoloStarterRun.REALM, SEAT,
		live.authority.next_tick(), sequence, command.action, command)
	return live.authority.submit(SEAT, intent) == RunAuthority.Admission.QUEUED


const TEST_RECIPE := &"E04B"
const TEST_BASE := &"P04"
const CODEX := preload("res://src/presentation/profile_codex_panel.tscn")


func test_personal_recipe_is_saved_only_after_selection_and_replays_cold() -> void:
	_witness_personal_recipe(false)


func test_personal_recipe_verifies_and_exits_after_replay_byte_budget() -> void:
	_witness_personal_recipe(true)


func _witness_personal_recipe(exhaust_budget: bool) -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-personal-recipe")
	var root := scratch.get_current_dir()
	var store := HeldDiscoveryStore.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var catalog := _recipe_catalog()
	assert_true(catalog.is_valid(), str(catalog.issues()))
	var setup := SoloStarterRun._opening_setup(&"recipe-witness", 3, catalog.revision)
	var candidates: Array[StringName] = [TEST_BASE, &"", &"", &"", &"", &"", &"", &"", &"", &""]
	var upgrades: Dictionary[StringName, int] = {}
	for stat: StringName in RunPreparation.UPGRADE_STATS:
		upgrades[stat] = RunPreparation.UPGRADE_CAP_BASIS_POINTS
	var prep := RunPreparation.select(catalog, &"H01", &"W02", [&"R01", &"R03"], candidates, {}, upgrades)
	var live := autofree(SoloStarterRun._assemble_opening(store, prep, setup)) as SoloStarterRun
	assert_not_null(live)
	if live == null:
		store.close()
		return
	var authority := live.authority
	var progression := live._progression
	store.held_claim = progression.recipe_claim(TEST_RECIPE, ProfileProgression.Knowledge.VERIFIED)
	assert_true(authority.begin_ordinary_session(store, live.opening_frontier()))
	assert_null(progression.recipe(TEST_RECIPE))
	if not _earn_recipe_offer(live):
		store.close()
		return

	var offer := authority.reward_offer(SEAT, 6)
	assert_not_null(offer)
	if offer == null:
		store.close()
		return
	assert_eq(offer.evolution, TEST_RECIPE)
	if offer.evolution != TEST_RECIPE:
		store.close()
		return
	var codex := CODEX.instantiate() as ProfileCodexPanel
	add_child_autofree(codex)
	codex.configure_recipe_sidebar()
	assert_true(codex.show_profile(progression, catalog, ROSTER.display_names))
	assert_eq(codex._title.text, "No recipes discovered.")
	assert_null(progression.recipe(TEST_RECIPE), "Opening a legal offer gives no recipe knowledge.")
	assert_true(_step(live))
	assert_null(progression.recipe(TEST_RECIPE), "Leaving the choice pending gives no recipe knowledge.")
	assert_false(authority.request_local_reward(&"teammate", offer.ordinal, TEST_RECIPE))
	assert_true(authority.request_local_reward(SEAT, offer.ordinal, &"P18"))
	assert_true(_step(live))
	assert_null(progression.recipe(TEST_RECIPE), "A refused option cannot acquire a recipe.")
	var previous := authority.closed_result()
	var tick := authority.next_tick()
	if exhaust_budget:
		# Fill the accounting budget immediately before the real reward resolution.
		live._replay_inputs._expanded_bytes = SoloReplayInputs.MAX_EXPANDED_INPUT_BYTES
	assert_true(authority.request_local_reward(SEAT, offer.ordinal, TEST_RECIPE))
	assert_false(_step(live))
	assert_eq(authority.closed_result(), previous)
	assert_eq(authority.next_tick(), tick)
	assert_null(progression.recipe(TEST_RECIPE))
	store.refuse_discovery = false
	assert_true(_step(live))
	assert_eq(authority._progression.active_power_form(SEAT, TEST_BASE), TEST_RECIPE)
	assert_false(authority.request_local_reward(SEAT, offer.ordinal, TEST_RECIPE))
	assert_eq(store.discovery_requests.size(), 2)
	if store.discovery_requests.size() == 2:
		assert_eq(store.discovery_requests.front(), store.discovery_requests.back())
	var frontier := store.verified_frontier(String(setup.run_id))
	assert_eq(frontier.get("tick"), tick)
	assert_true(authority.settle_orderly_quit())
	assert_true(store.close())

	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var cold := ProfileProgression.open(store, catalog)
	var opened := cold.recipe(TEST_RECIPE)
	assert_true(codex.show_profile(cold, catalog, ROSTER.display_names))
	assert_eq(codex._entries.item_count, 1)
	assert_eq(codex._status.text, "Personally verified")
	assert_true(codex._requirements.text.contains("Spectral Lance"))
	assert_true(codex._requirements.text.contains("Force"))
	assert_not_null(opened)
	if opened != null:
		assert_eq(opened.stage, ProfileProgression.Knowledge.VERIFIED)
		assert_eq(opened.base, TEST_BASE)
		assert_eq(opened.catalyst, &"R03")
	assert_eq(store.lookup_claim(store.held_claim).id, frontier.get("operation"))
	var before := store.checkpoint()
	var replay := SoloStarterRun.replay_discoveries(store, catalog, setup.run_id)
	var settlement := SoloStarterRun.read_discovery_settlement(store, catalog, setup.run_id, frontier.operation)
	var recipe := {"owner": SEAT, "recipe": TEST_RECIPE, "ordinal": 6, "tick": tick}
	if exhaust_budget:
		assert_eq(replay, {})
		assert_eq(settlement.get("facts"), [recipe])
		assert_eq(settlement.get("tick"), tick)
		assert_true(live._replay_inputs.capacity_exhausted())
	else:
		assert_eq(replay.get("recipes"), [recipe])
		assert_eq(settlement, {})
	var proof := SoloReplayInputs.restore_image(RunVictoryPayout.discovery_image(frontier["image"]), tick)
	assert_eq(proof.is_empty(), exhaust_budget)
	if not proof.is_empty():
		assert_gt(proof[0] & SoloReplayInputs.RECIPE_WITNESS, 0)
		proof[0] &= ~SoloReplayInputs.RECIPE_WITNESS
		proof[3] = proof[3].filter(func(fact: Dictionary) -> bool: return not fact.has("recipe"))
		var detached := autofree(SoloStarterRun._rebuild_saved_opening(store, catalog, setup.run_id, proof[1], true)) as SoloStarterRun
		assert_not_null(detached)
		if detached != null:
			assert_eq(SoloReplayInputs.replay(detached.authority, setup.run_id, SEAT, 1, tick, proof, catalog), {})
	assert_eq(store.checkpoint(), before)
	assert_true(store.close())
	assert_eq(store.open("bob", root), ProfileStore.OpenResult.OPENED)
	var other := ProfileProgression.open(store, catalog)
	assert_null(other.recipe(TEST_RECIPE))
	assert_true(codex.show_profile(other, catalog, ROSTER.display_names))
	assert_eq(codex._title.text, "No recipes discovered.")
	assert_true(store.close())


func _earn_recipe_offer(live: SoloStarterRun) -> bool:
	var core := live._floor.module_center(WorldTopology.ANCHORS[0])
	var center := Vector2(core.x, core.y)
	return (_recipe_fight(live, SoloStarterRun.OPENING_ENEMIES, [])
		and _recipe_fight(live, SoloStarterRun.FOLLOWUP_ENEMIES,
			[center, center + Vector2(live._followup_direction) * 240.0])
		and _recipe_fight(live, live._wildborn_members,
			[center, center + Vector2(live._wildborn_direction) * 240.0]))


func _recipe_fight(live: SoloStarterRun, foes: Array[StringName], route: Array[Vector2]) -> bool:
	var authority := live.authority
	for step: int in 950:
		authority.service_ordinary_currency()
		var view := authority.view_for(SEAT)
		if view == null or view.defeated:
			break
		var at := Vector2(view.player.at.x, view.player.at.y)
		if step % 8 == 0:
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
					_recipe_input(live, PlayerCommand.MANUAL, nearest)
			_recipe_input(live, PlayerCommand.MOVE_TO, goal)
		var rank := authority._seats[SEAT].powers.rank(TEST_BASE)
		if rank < RunRewardQueue.MAX_RANK:
			for ordinal: int in authority.reward_ordinals(SEAT):
				var offer := authority.reward_offer(SEAT, ordinal)
				if offer.options.get(TEST_BASE) == rank + 1:
					assert_true(authority.request_local_reward(SEAT, ordinal, TEST_BASE))
					break
		if not _step(live):
			break
		if authority.enemies_defeated(foes):
			return true
	var player := authority._kernel.actor_snapshot(SEAT)
	fail_test("The recipe control did not clear %s at tick %d, level %d, HP %s, fault %s and remaining route %s." % [
		foes, authority.next_tick(), authority._progression.level(),
		QuantityCodec.encode(player.hp.amount), authority.fault(), route])
	return false


func _recipe_input(live: SoloStarterRun, action: StringName, aim: Vector2) -> void:
	live._sequence += 1
	var command := PlayerCommand.new(action, aim.x, aim.y)
	var intent := RunIntent.new(live._setup.run_id, 1, SoloStarterRun.REALM, SEAT,
		live.authority.next_tick(), live._sequence, action, command)
	assert_eq(live.authority.submit(SEAT, intent), RunAuthority.Admission.QUEUED)


static func _recipe_catalog() -> DefinitionCatalog:
	var form := CatalogEntry.new()
	form.id = TEST_RECIPE
	form.kind = CatalogEntry.Kind.EVOLUTION
	form.lifetime = CatalogEntry.Lifetime.RUN
	form.targeting = CatalogEntry.Targeting.AUTOMATIC
	form.source_family = TEST_BASE
	form.eligibility = CatalogEntry.Eligibility.RUN_RECIPE
	form.base = CatalogReference.new()
	form.base.target_id = TEST_BASE
	form.catalyst = CatalogReference.new()
	form.catalyst.target_id = &"R03"
	var entries: Array[CatalogEntry] = []
	for source: CatalogEntry in ROSTER.entries:
		var entry := source
		if source.kind == CatalogEntry.Kind.POWER and source.id != TEST_BASE:
			# Isolate one legal card pool while retaining the authored XP and combat.
			entry = source.duplicate()
			entry.eligibility = CatalogEntry.Eligibility.OWNERSHIP
		entries.append(entry)
	entries.append(form)
	return DefinitionCatalog.compile(&"fixture_recipe_witness", entries)
