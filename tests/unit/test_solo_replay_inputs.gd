extends GutTest

const COMMIT := ProfileStore.CommitResult
const ROSTER := preload("res://src/catalog/starter_roster.tres")
const SEAT := SoloStarterRun.SEAT
const LARGE_SEQUENCE := 9007199254740993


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
