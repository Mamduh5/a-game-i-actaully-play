extends GutTest

const FixtureRules := preload("res://dev/fixtures/run_authority_fixture_rules.gd")
const Admission := RunAuthority.Admission

class AdmissionRules extends RunAuthority:
	var hold := false

	func _supports_action(action: StringName) -> bool:
		return action in PlayerCommand.ACTIONS

	func _finish_resolved_tick(_tick: int, _outcomes: Array[Dictionary]) -> bool:
		return not hold

class ReplayRules extends AdmissionRules:
	func _resolve_tick(_tick: int, accepted: Array[RunIntent], streams: RunRandom) -> Array[Dictionary]:
		var outcomes: Array[Dictionary] = []
		for intent: RunIntent in accepted:
			var outcome := intent.receipt()
			outcome["draw"] = streams.draw(intent.action)
			outcomes.append(outcome)
		return outcomes


func test_only_matching_local_authority_starts_with_a_valid_roster() -> void:
	var setup := _setup()
	var run := FixtureRules.new()
	assert_false(run.start(setup, &"guest"))
	assert_false(run.close_tick())
	assert_eq(run.submit(&"seat-a", _intent(1, 1)), Admission.INACTIVE)
	assert_true(run.start(setup, &"original"))
	assert_false(run.start(setup, &"original"))
	setup.initial_realms[&"seat-b"] = &"side"
	assert_eq(
		run.submit(&"seat-b", _intent(1, 1, &"sample_world", &"seat-b", &"side")),
		Admission.WRONG_SEAT
	)
	assert_false(FixtureRules.new().start(setup, &"original"), "Solo requires one seat")
	setup.role = RunSetup.Role.HOST
	assert_true(FixtureRules.new().start(setup, &"original"))


func test_wrong_envelopes_never_advance_streams_or_replace_the_closed_frontier() -> void:
	var run := _start()
	var intent := _intent(1, 1)
	intent.run_id = &"different"
	assert_eq(run.submit(&"seat-a", intent), Admission.WRONG_RUN)
	intent.run_id = &"run"
	intent.epoch = 1
	assert_eq(run.submit(&"seat-a", intent), Admission.WRONG_EPOCH)
	intent.epoch = 2
	assert_eq(run.submit(&"seat-b", intent), Admission.WRONG_SEAT)
	intent.realm_id = &"unrelated"
	assert_eq(run.submit(&"seat-a", intent), Admission.WRONG_REALM)
	intent.realm_id = &"core"
	intent.tick = 2
	assert_eq(run.submit(&"seat-a", intent), Admission.WRONG_TICK)
	intent.tick = 1
	intent.action = &"unregistered"
	assert_eq(run.submit(&"seat-a", intent), Admission.UNSUPPORTED_ACTION)
	assert_true(run.close_tick())
	assert_eq(run.closed_result()["accepted"].size(), 0)
	assert_eq(run.checkpoint()["random"], {})
	assert_eq(run.submit(&"seat-a", _intent(1, 2)), Admission.WRONG_TICK)
	assert_eq(run.next_tick(), 2)


func test_batch_is_canonical_and_conflicting_duplicates_never_take_effect() -> void:
	var setup := _setup()
	setup.role = RunSetup.Role.HOST
	setup.initial_realms[&"seat-b"] = &"side"
	var first := _start(setup)
	var second := _start(setup)
	var inputs: Array[RunIntent] = [
		_intent(1, 2, &"sample_reward", &"seat-b", &"side"),
		_intent(1, 2),
		_intent(1, 1),
		_intent(1, 2, &"sample_reward"),
	]
	for intent: RunIntent in inputs:
		first.submit(intent.seat_id, intent)
	inputs.reverse()
	for intent: RunIntent in inputs:
		second.submit(intent.seat_id, intent)
	assert_eq(first.submit(&"seat-a", _intent(1, 1)), Admission.DUPLICATE)
	assert_eq(first.closed_result()["accepted"].size(), 0, "Open commands remain unpublished")
	assert_eq(first.checkpoint()["sequences"][&"seat-a"], 0)
	assert_true(first.close_tick())
	assert_true(second.close_tick())
	assert_eq(first.closed_result(), second.closed_result())
	assert_eq(first.checkpoint(), second.checkpoint())
	assert_eq(first.closed_result()["accepted"].size(), 2)
	assert_eq(first.closed_result()["accepted"][0]["seat"], &"seat-a")
	assert_eq(first.closed_result()["accepted"][1]["seat"], &"seat-b")
	assert_eq(first.checkpoint()["identity"]["initial_realms"].keys(), [&"seat-a", &"seat-b"])
	assert_eq(first.checkpoint()["random"].keys(), [&"reward", &"world"])
	assert_eq(first.closed_result()["conflicts"], [{"seat": &"seat-a", "sequence": 2}])
	assert_eq(first.submit(&"seat-a", _intent(2, 2)), Admission.STALE_SEQUENCE)


func test_closed_command_receipts_replay_through_ordinary_admission() -> void:
	var setup := _setup()
	var source := _start(setup)
	var replay := _start(setup)
	assert_eq(source.submit(&"seat-a", _intent(1, 1)), Admission.QUEUED)
	assert_eq(source.submit(&"seat-a", _intent(1, 3, &"sample_reward")), Admission.QUEUED)
	for tick: int in range(1, 4):
		if tick == 3:
			assert_eq(source.submit(&"seat-a", _intent(tick, 5)), Admission.QUEUED)
		assert_true(source.close_tick())
		var closed := source.closed_result()
		for facts: Dictionary in closed["accepted"]:
			var intent := RunIntent.from_receipt(setup.run_id, setup.epoch, closed["tick"],
				bytes_to_var(var_to_bytes(facts)))
			assert_not_null(intent)
			assert_eq(replay.submit(&"different-seat", intent), Admission.WRONG_SEAT)
			assert_eq(replay.submit(&"seat-a", intent), Admission.QUEUED)
		assert_true(replay.close_tick())
		assert_eq(replay.closed_result(), closed)
		assert_eq(replay.checkpoint(), source.checkpoint())
	assert_eq(replay.submit(&"seat-a", _intent(4, 5)), Admission.STALE_SEQUENCE)


func test_command_receipt_preserves_exact_payload_and_rejects_malformed_fields() -> void:
	var sequence := 9007199254740993
	var point := PlayerCommand.new(PlayerCommand.MANUAL, -203.123456789, 185.987654321)
	var original := RunIntent.new(&"run", 2, &"core", &"seat-a", 11, sequence, point.action, point)
	original.reliable = true
	var encoded := var_to_bytes(original.receipt())
	var facts: Dictionary = bytes_to_var(encoded)
	var recovered := RunIntent.from_receipt(original.run_id, original.epoch, original.tick, facts)
	assert_not_null(recovered)
	if recovered == null:
		return
	assert_eq(recovered.run_id, original.run_id)
	assert_eq(recovered.epoch, 2)
	assert_eq(recovered.tick, 11)
	assert_eq(recovered.sequence, sequence)
	assert_true(recovered.reliable and recovered.matches_payload(original))
	assert_eq(var_to_bytes(recovered.receipt()), encoded)
	for corrupted: Dictionary in [
			{"realm": "core"}, {"seat": &""}, {"sequence": float(sequence)}, {"point": [INF, 0.0]},
			{"point": [1, 0.0]}, {"point": null}, {"reliable": false}, {"action": PlayerCommand.MOVE_TO}, {"extra": 1}]:
		var invalid := facts.duplicate(true)
		invalid.merge(corrupted, true)
		assert_null(RunIntent.from_receipt(&"run", 2, 11, invalid), str(corrupted))
	assert_null(RunIntent.from_receipt(&"run", 2, 0, facts))
	assert_null(RunIntent.from_receipt(&"run", 2, 11, []))


func test_overflow_discards_only_the_saturating_seats_batch() -> void:
	var setup := _setup()
	setup.role = RunSetup.Role.HOST
	setup.initial_realms[&"seat-b"] = &"side"
	var run := _start(setup)
	var limit := RunAuthority.MAX_OPEN_INTENTS_PER_SEAT
	for sequence: int in range(1, limit + 1):
		run.submit(&"seat-a", _intent(1, sequence))
	assert_eq(run.submit(&"seat-a", _intent(1, limit + 1)), Admission.QUEUE_FULL)
	assert_eq(run.submit(&"seat-a", _intent(1, 1)), Admission.QUEUE_FULL)
	assert_eq(
		run.submit(&"seat-b", _intent(1, 1, &"sample_world", &"seat-b", &"side")),
		Admission.QUEUED
	)
	assert_true(run.close_tick())
	assert_eq(run.closed_result()["overflowed"], [&"seat-a"])
	assert_eq(run.closed_result()["accepted"].size(), 1)
	assert_eq(run.checkpoint()["random"][&"world"][1], 1)
	assert_eq(run.submit(&"seat-a", _intent(2, 1)), Admission.QUEUED)


func test_intent_setup_and_observation_objects_do_not_alias_authority_state() -> void:
	var setup := _setup()
	var run := _start(setup)
	var intent := _intent(1, 1)
	assert_eq(run.submit(&"seat-a", intent), Admission.QUEUED)
	setup.initial_realms.clear()
	intent.action = &"sample_reward"
	run.close_tick()
	var copied := run.closed_result()
	assert_eq(copied["outcomes"][0]["stream"], &"world")
	copied["accepted"][0]["seat"] = &"forged"
	copied["outcomes"].clear()
	var exported := run.checkpoint()
	exported["random"][&"world"][1] = 9000
	exported["identity"]["initial_realms"].clear()
	assert_eq(run.closed_result()["accepted"][0]["seat"], &"seat-a")
	assert_eq(run.closed_result()["outcomes"].size(), 1)
	assert_eq(run.checkpoint()["random"][&"world"][1], 1)
	assert_eq(run.submit(&"seat-a", _intent(2, 2)), Admission.QUEUED)


func test_closed_checkpoint_resumes_rng_and_admission_with_pending_input_excluded() -> void:
	var setup := _setup()
	var original := _start(setup)
	original.submit(&"seat-a", _intent(1, 1))
	original.close_tick()
	original.submit(&"seat-a", _intent(2, 2))
	var saved: Dictionary = bytes_to_var(var_to_bytes(original.checkpoint()))
	var resumed := FixtureRules.new()
	assert_true(resumed.restore(setup, &"original", saved))
	assert_eq(resumed.next_tick(), 2)
	assert_eq(resumed.submit(&"seat-a", _intent(2, 1)), Admission.STALE_SEQUENCE)
	assert_eq(resumed.submit(&"seat-a", _intent(2, 2)), Admission.QUEUED)
	original.close_tick()
	resumed.close_tick()
	assert_eq(resumed.closed_result(), original.closed_result())
	assert_eq(resumed.checkpoint(), original.checkpoint())


func test_checkpoint_rejects_changed_authority_identity_and_malformed_fields() -> void:
	var setup := _setup()
	var original := _start(setup)
	original.submit(&"seat-a", _intent(1, 1))
	original.close_tick()
	var saved := original.checkpoint()
	var target := FixtureRules.new()
	assert_false(target.restore(setup, &"guest", saved))
	setup.epoch += 1
	assert_false(target.restore(setup, &"original", saved))
	setup.epoch -= 1
	var bad := saved.duplicate(true)
	bad["random"][&"world"][1] = -1
	assert_false(target.restore(setup, &"original", bad))
	bad = saved.duplicate(true)
	bad["sequences"].clear()
	assert_false(target.restore(setup, &"original", bad))
	bad = saved.duplicate(true)
	bad["engine"] = "different build"
	assert_false(target.restore(setup, &"original", bad))
	assert_true(target.restore(setup, &"original", saved))


func test_shared_checkpoint_reinstalls_closed_reliable_watermarks_per_seat() -> void:
	var setup := _setup()
	setup.role = RunSetup.Role.HOST
	setup.initial_realms[&"seat-b"] = &"side"
	var first_seat := &"seat-a"
	var second_seat := &"seat-b"
	var original := AdmissionRules.new()
	assert_true(original.start(setup, &"original"))
	var move := RunIntent.new(&"run", 2, &"core", first_seat, 1, 3, PlayerCommand.MOVE_TO,
		PlayerCommand.new(PlayerCommand.MOVE_TO, 16, 4))
	var interact := RunIntent.new(&"run", 2, &"core", first_seat, 1, 9_007_199_254_740_993, PlayerCommand.INTERACT,
		PlayerCommand.new(PlayerCommand.INTERACT, 12, 24))
	interact.reliable = true
	var remote := interact.copy()
	remote.seat_id = second_seat
	remote.realm_id = &"side"
	remote.sequence = 7
	assert_eq(original.submit(first_seat, move), Admission.QUEUED)
	assert_eq(original.submit(first_seat, interact), Admission.QUEUED)
	assert_eq(original.submit(second_seat, remote), Admission.QUEUED)
	assert_true(original.close_tick())
	interact.tick = 2
	var pending := interact.copy()
	pending.sequence += 1
	assert_eq(original.submit(first_seat, pending), Admission.QUEUED)
	var saved: Dictionary = bytes_to_var(var_to_bytes(original.checkpoint()))
	assert_eq(saved["sequences"], {first_seat: 3, second_seat: 0})
	assert_eq(saved["reliable_sequences"], {first_seat: interact.sequence, second_seat: 7})
	var resumed := AdmissionRules.new()
	var wrong_seat := saved.duplicate(true)
	wrong_seat["reliable_sequences"].erase(second_seat)
	wrong_seat["reliable_sequences"][&"unbound"] = 7
	assert_false(resumed.restore(setup, &"original", wrong_seat))
	var fractional := saved.duplicate(true)
	fractional["reliable_sequences"] = {first_seat: interact.sequence, second_seat: 7.5}
	assert_false(resumed.restore(setup, &"original", fractional))
	assert_true(resumed.restore(setup, &"original", saved))
	assert_eq(resumed.movement_acknowledgement(first_seat), 3)
	assert_eq(resumed.submit(first_seat, interact), Admission.STALE_SEQUENCE)
	remote.tick = 2
	assert_eq(resumed.submit(second_seat, remote), Admission.STALE_SEQUENCE)
	assert_eq(resumed.submit(first_seat, pending), Admission.QUEUED)
	move.tick = 2
	assert_eq(resumed.submit(first_seat, move), Admission.STALE_SEQUENCE)
	move.sequence = 4
	assert_eq(resumed.submit(first_seat, move), Admission.QUEUED)
	assert_eq(original.submit(first_seat, move), Admission.QUEUED)
	assert_true(original.close_tick())
	assert_true(resumed.close_tick())
	assert_eq(resumed.closed_result(), original.closed_result())
	assert_eq(resumed.closed_input_frame(), original.closed_input_frame())
	assert_eq(resumed.checkpoint(), original.checkpoint())
	resumed.retire_reliable_interactions(&"run", 2, first_seat, &"core")
	assert_eq(resumed.checkpoint()["reliable_sequences"], {first_seat: 0, second_seat: 7})
	assert_eq(resumed.movement_acknowledgement(first_seat), 4)
	var historical := saved.duplicate(true)
	historical.erase("reliable_sequences")
	var legacy_reader := AdmissionRules.new()
	assert_true(legacy_reader.restore(setup, &"original", historical))
	assert_eq(legacy_reader.movement_acknowledgement(first_seat), 3)
	assert_eq(legacy_reader.checkpoint()["reliable_sequences"], {first_seat: 0, second_seat: 0})


func test_detached_replay_requires_complete_canonical_shared_frames() -> void:
	var setup := _setup()
	setup.role = RunSetup.Role.HOST
	setup.initial_realms = {&"seat-c": &"core", &"seat-b": &"side", &"seat-a": &"core"}
	var source := ReplayRules.new()
	assert_true(source.start(setup, &"original"))
	var movement := RunIntent.new(&"run", 2, &"core", &"seat-a", 1, 3, PlayerCommand.MOVE_TO,
		PlayerCommand.new(PlayerCommand.MOVE_TO, 16, 4))
	assert_eq(source.submit(movement.seat_id, movement), Admission.QUEUED)
	assert_true(source.close_tick())
	var opening := source.checkpoint()
	var copy := ReplayRules.new()
	var earlier := opening.duplicate(true)
	earlier.erase("reliable_sequences")
	assert_false(copy.restore(setup, &"original", earlier, true))
	assert_true(copy.restore(setup, &"original", opening, true))
	assert_false(copy.close_tick(), "a missing replay frame cannot advance the detached run")
	movement.tick = 2
	movement.sequence = 4
	assert_eq(copy.submit(movement.seat_id, movement), Admission.INACTIVE)
	assert_eq(source.submit(movement.seat_id, movement), Admission.QUEUED)
	var interaction := RunIntent.new(&"run", 2, &"core", &"seat-a", 2, 11, PlayerCommand.INTERACT,
		PlayerCommand.new(PlayerCommand.INTERACT, 2, 7))
	interaction.reliable = true
	assert_eq(source.submit(interaction.seat_id, interaction), Admission.QUEUED)
	var conflicting := interaction.copy()
	conflicting.seat_id = &"seat-b"
	conflicting.realm_id = &"side"
	assert_eq(source.submit(conflicting.seat_id, conflicting), Admission.QUEUED)
	conflicting.command = PlayerCommand.new(PlayerCommand.INTERACT, 17, 7)
	assert_eq(source.submit(conflicting.seat_id, conflicting), Admission.CONFLICT)
	var remote_movement := movement.copy()
	remote_movement.seat_id = &"seat-b"
	remote_movement.realm_id = &"side"
	assert_eq(source.submit(remote_movement.seat_id, remote_movement), Admission.QUEUED)
	var excess := movement.copy()
	excess.seat_id = &"seat-c"
	for sequence: int in range(1, RunAuthority.MAX_OPEN_INTENTS_PER_SEAT + 1):
		excess.sequence = sequence
		assert_eq(source.submit(excess.seat_id, excess), Admission.QUEUED)
	excess.sequence += 1
	assert_eq(source.submit(excess.seat_id, excess), Admission.QUEUE_FULL)
	assert_true(source.close_tick())
	var frame: Dictionary = bytes_to_var(var_to_bytes(source.closed_input_frame()))

	var changed := frame.duplicate(true)
	changed["watermarks"][&"seat-a"][1] += 1
	assert_false(copy.stage_recovered_inputs(changed))
	changed = frame.duplicate(true)
	changed["accepted"].reverse()
	assert_false(copy.stage_recovered_inputs(changed))
	changed = frame.duplicate(true)
	changed["conflicts"][0]["seat"] = &"unbound"
	assert_false(copy.stage_recovered_inputs(changed))
	changed = frame.duplicate(true)
	changed["tick"] += 1
	assert_false(copy.stage_recovered_inputs(changed))
	assert_eq(copy.checkpoint(), opening)
	assert_false(copy.close_tick())
	assert_false(source.stage_recovered_inputs(frame), "ordinary live admission is a separate entry point")

	assert_true(copy.stage_recovered_inputs(frame))
	assert_false(copy.stage_recovered_inputs(frame))
	copy.hold = true
	assert_false(copy.close_tick())
	assert_true(copy.has_unpublished_tick())
	assert_false(copy.stage_recovered_inputs(frame))
	copy.hold = false
	assert_true(copy.close_tick())
	assert_eq(copy.closed_input_frame(), frame)
	assert_eq(copy.closed_result(), source.closed_result())
	assert_eq(copy.checkpoint(), source.checkpoint())
	assert_false(copy.close_tick())
	assert_true(source.close_tick())
	assert_true(copy.stage_recovered_inputs(source.closed_input_frame()))
	assert_true(copy.close_tick())
	assert_eq(copy.checkpoint(), source.checkpoint())


func test_shared_admission_suffix_replays_the_verified_native_profile_image() -> void:
	if not OS.has_feature("windows"):
		return
	var setup := _setup()
	setup.role = RunSetup.Role.HOST
	setup.initial_realms[&"seat-b"] = &"side"
	var source := ReplayRules.new()
	assert_true(source.start(setup, &"original"))
	var opening_suffix := SharedAdmissionSuffix.begin(source)
	var movement := RunIntent.new(&"run", 2, &"core", &"seat-a", 1, 3, PlayerCommand.MOVE_TO,
		PlayerCommand.new(PlayerCommand.MOVE_TO, 16, 4))
	assert_eq(source.submit(movement.seat_id, movement), Admission.QUEUED)
	assert_true(source.close_tick())
	assert_true(opening_suffix.append_closed_frame())
	var opening := source.checkpoint()
	var suffix := SharedAdmissionSuffix.begin(source)
	var missed := SharedAdmissionSuffix.begin(source)
	assert_false(suffix.append_closed_frame())
	assert_true(suffix.image().is_empty())

	var tap := RunIntent.new(&"run", 2, &"side", &"seat-b", 2, 9007199254740993, PlayerCommand.INTERACT,
		PlayerCommand.new(PlayerCommand.INTERACT, 2, 7))
	tap.reliable = true
	assert_eq(source.submit(tap.seat_id, tap), Admission.QUEUED)
	movement.tick = 2
	movement.sequence = 4
	assert_eq(source.submit(movement.seat_id, movement), Admission.QUEUED)
	source.hold = true
	assert_false(source.close_tick())
	assert_false(suffix.append_closed_frame())
	source.hold = false
	assert_true(source.close_tick())
	assert_true(opening_suffix.append_closed_frame())
	assert_true(suffix.append_closed_frame())
	var first_image := suffix.image()
	var first_end := source.checkpoint()
	assert_false(suffix.append_closed_frame())
	assert_true(source.close_tick())
	assert_true(opening_suffix.append_closed_frame())
	assert_true(suffix.append_closed_frame())
	assert_false(missed.append_closed_frame(), "An idle tick cannot cover a missed frame.")
	assert_true(missed.image().is_empty())
	var bytes := suffix.image()
	assert_ne(bytes, first_image)

	var scratch := DirAccess.create_temp("agip-shared-admission-suffix")
	var profile := ProfileStore.new()
	var root := scratch.get_current_dir()
	assert_eq(profile.open("alice", root), ProfileStore.OpenResult.OPENED)
	assert_null(suffix.parked_frontier(&"another-run", 1))
	var retained := suffix.parked_frontier(&"run", 1)
	assert_not_null(retained)
	if retained == null:
		profile.close()
		return
	assert_eq(retained.tick, 3)
	assert_eq(retained.image, bytes)
	assert_eq(SharedAdmissionSuffix.parked_payload({"image": retained.image}), {"inputs": bytes})
	assert_null(suffix.parked_frontier(&"run", 1, "bad-digest"))
	var world_digest := "a".repeat(64)
	var with_world := suffix.parked_frontier(&"run", 1, world_digest)
	assert_not_null(with_world)
	if with_world != null:
		assert_eq(SharedAdmissionSuffix.parked_payload({"image": with_world.image}),
			{"inputs": bytes, "world": world_digest})
	var mutation := ProfileMutation.new()
	mutation.id = retained.run
	mutation.rules = String(setup.rules_revision)
	mutation.catalog = String(setup.catalog_revision)
	mutation.frontier = retained
	mutation.claims.append(mutation.id)
	mutation.claims.append(SharedAdmissionSuffix.publication_seal_claim(mutation.id))
	assert_eq(profile.commit_confirmed(mutation).status, ProfileStore.CommitResult.COMMITTED)
	assert_true(profile.close())
	assert_eq(profile.open("alice", root), ProfileStore.OpenResult.OPENED)
	var saved := SharedAdmissionSuffix.read_parked(profile, &"run", 1, setup.epoch, retained.tick)
	assert_eq(SharedAdmissionSuffix.read_parked(profile, &"run", 2, setup.epoch, retained.tick), {})
	assert_eq(SharedAdmissionSuffix.read_parked(profile, &"run", 1, setup.epoch, retained.tick + 1), {})
	assert_eq(saved.get("image"), bytes)
	assert_true(SharedAdmissionSuffix.parked_publication_interval_closed(profile, &"run", 1, setup.epoch, retained.tick))
	var historical := suffix.parked_frontier(&"run", 2)
	var legacy := ProfileMutation.new()
	legacy.id = historical.run
	legacy.rules = mutation.rules
	legacy.catalog = mutation.catalog
	legacy.claims.append(legacy.id)
	legacy.frontier = historical
	assert_eq(profile.commit_confirmed(legacy).status, ProfileStore.CommitResult.COMMITTED)
	assert_false(SharedAdmissionSuffix.read_parked(profile, &"run", 2, setup.epoch, retained.tick).is_empty())
	assert_false(SharedAdmissionSuffix.parked_publication_interval_closed(profile, &"run", 2, setup.epoch, retained.tick))
	assert_eq(SharedAdmissionSuffix.latest_parked_listener(profile, &"run"), {})
	var history := SharedRecoveryFrame.History.new()
	history.remember(SharedRecoveryFrame.publication(setup.epoch, 0, 1, "opening".to_utf8_buffer()))
	var published := history.opening_image(setup.epoch, retained.tick)
	var rewards := SharedRewardWire.PublicationHistory.new().image()
	var retain_listener := func(generation: int, endpoint: Array, deadline: Array) -> bool:
		var verifier := var_to_bytes([NativeAdmission.PARKED_VERIFIER, NativeAdmission.PARKED_VERIFIER_VERSION,
			"host".sha256_buffer(), "run".sha256_buffer(), generation, 1, "guest".sha256_buffer(),
			"credential".sha256_buffer(), PackedByteArray()])
		var parked := opening_suffix.parked_frontier(&"run", generation, world_digest, published, rewards,
			"b".repeat(64), verifier, endpoint, deadline)
		if parked == null:
			return false
		var payload := SharedAdmissionSuffix.parked_payload({"image": parked.image, "epoch": parked.epoch, "tick": parked.tick})
		if payload.get("endpoint", []) != endpoint or payload.get("return_deadline", []) != deadline:
			return false
		var receipt := ProfileMutation.new()
		receipt.id = parked.run
		receipt.rules = mutation.rules
		receipt.catalog = mutation.catalog
		receipt.frontier = parked
		receipt.claims.assign([receipt.id, SharedAdmissionSuffix.publication_seal_claim(receipt.id)])
		return profile.commit_confirmed(receipt).status == ProfileStore.CommitResult.COMMITTED
	assert_false(retain_listener.call(3, ["8.8.8.8", 7272], []))
	assert_true(retain_listener.call(3, ["127.0.0.1", 7272], []))
	var listener := SharedAdmissionSuffix.latest_parked_listener(profile, &"run")
	assert_eq(listener, {"run": &"run", "generation": 3, "epoch": setup.epoch, "tick": retained.tick,
		"address": "127.0.0.1", "port": 7272})
	var deadline := ["a".repeat(32), 900_000_000]
	assert_false(retain_listener.call(4, ["127.0.0.1", 7273], [deadline[0], -1]))
	assert_true(retain_listener.call(4, ["127.0.0.1", 7273], deadline))
	assert_eq(SharedAdmissionSuffix.latest_parked_listener(profile, &"run").get("port"), 7273)
	var latest_operation := SharedAdmissionSuffix.parked_operation(&"run", 4, setup.epoch, retained.tick)
	assert_true(SharedAdmissionSuffix.confirm_republication(profile, latest_operation, mutation.rules, mutation.catalog))
	assert_true(SharedAdmissionSuffix.parked_publication_interval_closed(profile, &"run", 3, setup.epoch, retained.tick))
	assert_eq(SharedAdmissionSuffix.latest_parked_listener(profile, &"run"), {})
	var republished := ProfileMutation.new()
	republished.id = SharedAdmissionSuffix.republication_operation(retained.run)
	republished.rules = mutation.rules
	republished.catalog = mutation.catalog
	republished.claims.append(republished.id)
	assert_eq(profile.commit_confirmed(republished).status, ProfileStore.CommitResult.COMMITTED)
	var fenced := profile.checkpoint()
	assert_eq(profile.commit_confirmed(republished).status, ProfileStore.CommitResult.DUPLICATE)
	assert_eq(profile.checkpoint(), fenced)
	assert_false(SharedAdmissionSuffix.parked_publication_interval_closed(profile, &"run", 1, setup.epoch, retained.tick))
	assert_eq(SharedAdmissionSuffix.read_parked(profile, &"run", 1, setup.epoch, retained.tick), saved)
	if saved.is_empty():
		profile.close()
		return
	var digest := ProfileMutation.sha256(saved["image"])
	var recovered := ReplayRules.new()
	assert_true(recovered.restore(setup, &"original", opening, true))
	assert_false(SharedAdmissionSuffix.replay(recovered, first_image, ProfileMutation.sha256(first_image), saved["tick"]))
	var changed := bytes.duplicate()
	changed[changed.size() - 1] = changed[changed.size() - 1] ^ 1
	assert_false(SharedAdmissionSuffix.replay(recovered, changed, digest, saved["tick"]))
	assert_eq(recovered.checkpoint(), opening)
	var prefix := ReplayRules.new()
	assert_true(prefix.restore(setup, &"original", opening, true))
	assert_true(SharedAdmissionSuffix.replay(prefix, first_image, ProfileMutation.sha256(first_image), 2))
	assert_eq(prefix.checkpoint(), first_end)
	assert_false(SharedAdmissionSuffix.replay(prefix, bytes, digest, saved["tick"]))
	assert_eq(prefix.checkpoint(), first_end)
	var verified_ticks: Array[int] = []
	var verify_cut := func(tick: int) -> bool:
		verified_ticks.append(tick)
		return recovered.checkpoint().get("tick") == tick
	var continuation := SharedAdmissionSuffix.begin(recovered)
	assert_true(SharedAdmissionSuffix.replay(recovered, saved["image"], digest, saved["tick"], verify_cut, continuation))
	assert_eq(verified_ticks, [1, 2, 3])
	assert_eq(continuation.image(), saved["image"])
	assert_eq(recovered.checkpoint(), source.checkpoint())
	assert_eq(recovered.closed_input_frame(), source.closed_input_frame())
	assert_eq(recovered.closed_result(), source.closed_result())
	assert_eq(recovered.checkpoint()["reliable_sequences"][&"seat-b"], 9007199254740993)
	assert_false(recovered.close_tick())
	assert_true(source.close_tick())
	assert_null(suffix.parked_frontier(&"run", 1), "An older segment cannot testify to the newer parked cut.")
	assert_true(suffix.append_closed_frame())
	assert_true(recovered.stage_recovered_inputs(source.closed_input_frame()))
	assert_true(recovered.close_tick())
	assert_true(continuation.append_closed_frame())
	assert_eq(continuation.image(), suffix.image(), "The verified legacy segment continues from its original start.")
	assert_true(profile.close())


func test_shared_admission_suffix_replays_a_longer_compressed_segment() -> void:
	var setup := _setup()
	setup.role = RunSetup.Role.HOST
	var source := ReplayRules.new()
	assert_true(source.start(setup, &"original"))
	var opening := source.checkpoint()
	var suffix := SharedAdmissionSuffix.begin(source)
	var through := SharedAdmissionSuffix.LEGACY_MAX_FRAMES + 601
	for tick: int in range(1, through + 1):
		if tick in [11, through - 1]:
			var input := RunIntent.new(&"run", 2, &"core", &"seat-a", tick, 9007199254740992 + tick,
				PlayerCommand.INTERACT, PlayerCommand.new(PlayerCommand.INTERACT, 3, 9))
			input.reliable = true
			assert_eq(source.submit(&"seat-a", input), Admission.QUEUED)
		if not source.close_tick() or not suffix.append_closed_frame():
			fail_test("Consecutive closed frame missing at %d" % tick)
			return
	var filled := suffix.image()
	var fields := SharedAdmissionSuffix.read_image(filled, through)
	assert_false(fields.is_empty())
	if fields.is_empty():
		return
	assert_eq(fields[1], SharedAdmissionSuffix.COMPRESSED_VERSION)
	assert_gt(fields[5].size(), 1)
	assert_lt(filled.size(), 64_000)
	var recovered := ReplayRules.new()
	assert_true(recovered.restore(setup, &"original", opening, true))
	var continuation := SharedAdmissionSuffix.begin(recovered)
	assert_true(SharedAdmissionSuffix.replay(recovered, filled, ProfileMutation.sha256(filled), through,
		Callable(), continuation))
	assert_eq(recovered.checkpoint(), source.checkpoint())
	assert_eq(recovered.checkpoint()["reliable_sequences"][&"seat-a"], 9007199254740992 + through - 1)
	assert_eq(continuation.image(), filled)

	var missing := fields.duplicate(true)
	missing[5].pop_back()
	var truncated := var_to_bytes(missing)
	var incomplete := ReplayRules.new()
	assert_true(incomplete.restore(setup, &"original", opening, true))
	var refused := SharedAdmissionSuffix.begin(incomplete)
	assert_false(SharedAdmissionSuffix.replay(incomplete, truncated, ProfileMutation.sha256(truncated), through,
		Callable(), refused))
	assert_true(refused.image().is_empty(), "A partially replayed cut cannot seed another continuation.")
	var oversized := fields.duplicate(true)
	oversized[5][0][0] = SharedAdmissionSuffix.FRAME_BLOCK_BYTES + 1
	assert_true(SharedAdmissionSuffix.read_image(var_to_bytes(oversized), through).is_empty())
	assert_true(SharedAdmissionSuffix.read_image(filled, SharedAdmissionSuffix.MAX_FRAMES + 1).is_empty())

	assert_true(source.close_tick())
	assert_true(suffix.append_closed_frame())
	assert_true(recovered.stage_recovered_inputs(source.closed_input_frame()))
	assert_true(recovered.close_tick())
	assert_true(continuation.append_closed_frame())
	var extended := suffix.image()
	assert_eq(continuation.image(), extended, "A recovered compressed tail extends the same canonical image.")

	# An unrecorded idle frame is still a gap.
	assert_true(source.close_tick())
	assert_true(source.close_tick())
	assert_false(suffix.append_closed_frame())
	assert_eq(suffix.image(), extended)
	assert_null(suffix.parked_frontier(&"run", 1))


func test_other_stream_draws_do_not_shift_the_world_sequence() -> void:
	var with_rewards := RunRandom.new(426001)
	var world_only := RunRandom.new(426001)
	assert_eq(with_rewards.draw(&"world"), world_only.draw(&"world"))
	with_rewards.draw(&"reward")
	with_rewards.draw(&"reward")
	assert_eq(with_rewards.draw(&"world"), world_only.draw(&"world"))
	assert_eq(with_rewards.checkpoint()[&"world"], world_only.checkpoint()[&"world"])
	assert_ne(with_rewards.checkpoint()[&"world"][0], with_rewards.checkpoint()[&"reward"][0])


func test_closed_input_frame_preserves_conflicted_watermarks_before_stream_retirement() -> void:
	var setup := _setup()
	setup.role = RunSetup.Role.HOST
	setup.initial_realms[&"seat-b"] = &"side"
	var authority := AdmissionRules.new()
	assert_true(authority.start(setup, &"original"))
	assert_true(authority.closed_input_frame().is_empty())
	var seat := &"seat-a"
	var first := RunIntent.new(&"run", 2, &"core", seat, 1, 9007199254740992, PlayerCommand.INTERACT,
		PlayerCommand.new(PlayerCommand.INTERACT, 12, 24))
	var conflict := first.copy()
	conflict.sequence += 1
	for reliable: bool in [false, true]:
		first.reliable = reliable
		conflict.reliable = reliable
		assert_eq(authority.submit(seat, first), Admission.QUEUED)
		assert_eq(authority.submit(seat, conflict), Admission.QUEUED)
		var alternative := conflict.copy()
		alternative.command.x += 1
		assert_eq(authority.submit(seat, alternative), Admission.CONFLICT)
	var overflow := RunIntent.new(&"run", 2, &"side", &"seat-b", 1, 1, PlayerCommand.MOVE_AXES,
		PlayerCommand.new(PlayerCommand.MOVE_AXES, 1, 0))
	for sequence: int in range(1, RunAuthority.MAX_OPEN_INTENTS_PER_SEAT + 1):
		overflow.sequence = sequence
		assert_eq(authority.submit(overflow.seat_id, overflow), Admission.QUEUED)
	overflow.sequence += 1
	assert_eq(authority.submit(overflow.seat_id, overflow), Admission.QUEUE_FULL)
	authority.hold = true
	assert_false(authority.close_tick())
	assert_true(authority.closed_input_frame().is_empty())
	# A binding change can retire the reliable stream while a tick waits.
	authority.retire_reliable_interactions(&"run", 2, seat, &"core")
	authority.hold = false
	assert_true(authority.close_tick())
	var frame := authority.closed_input_frame()
	assert_eq(frame.get("run"), &"run")
	assert_eq(frame.get("epoch"), 2)
	assert_eq(frame.get("tick"), 1)
	assert_eq(frame.get("conflicts"), [{"seat": seat, "sequence": conflict.sequence},
		{"seat": seat, "sequence": conflict.sequence, "reliable": true}])
	assert_eq(frame.get("overflowed"), [&"seat-b"])
	assert_eq(frame.get("accepted", []).size(), 2)
	assert_eq(frame.get("watermarks", {}).get(seat), [conflict.sequence, conflict.sequence])
	assert_eq(frame.get("watermarks", {}).get(&"seat-b"), [0, 0])
	var detached := authority.closed_input_frame()
	detached["watermarks"][seat][1] = 0
	detached["accepted"].clear()
	assert_eq(authority.closed_input_frame(), frame)
	var restored := AdmissionRules.new()
	assert_true(restored.restore(setup, &"original", authority.checkpoint()))
	assert_true(restored.closed_input_frame().is_empty())
	authority.hold = true
	assert_false(authority.close_tick())
	assert_eq(authority.closed_input_frame(), frame)
	authority.hold = false
	assert_true(authority.close_tick())
	var idle := authority.closed_input_frame()
	assert_eq(idle["tick"], 2)
	assert_true(idle["accepted"].is_empty() and idle["conflicts"].is_empty() and idle["overflowed"].is_empty())
	assert_eq(idle["watermarks"][seat], [conflict.sequence, 0])


func _setup() -> RunSetup:
	var setup := RunSetup.new()
	setup.run_id = &"run"
	setup.authority_id = &"original"
	setup.epoch = 2
	setup.seed = 426001
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = &"fixture"
	setup.challenge_id = &"fixture"
	setup.initial_realms = {&"seat-a": &"core"}
	return setup


func _start(setup: RunSetup = null) -> RunAuthority:
	var run := FixtureRules.new()
	assert_true(run.start(_setup() if setup == null else setup, &"original"))
	return run


func _intent(
		tick: int, sequence: int, action: StringName = &"sample_world",
		seat: StringName = &"seat-a", realm: StringName = &"core"
) -> RunIntent:
	return RunIntent.new(&"run", 2, realm, seat, tick, sequence, action)
