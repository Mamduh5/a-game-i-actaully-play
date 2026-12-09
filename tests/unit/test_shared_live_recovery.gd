extends GutTest

const RUN := &"original-shared-run"


func test_last_millisecond_return_gets_its_own_inclusive_sync_deadline() -> void:
	var recovery := RunRecoveryWindow.begin(10_000)
	assert_eq(recovery.deadline(), 190_000)
	assert_true(recovery.check(189_999))
	assert_true(recovery.authenticated_return(190_000))
	assert_eq(recovery.deadline(), 220_000)
	assert_true(recovery.authenticated_return(200_000), "Reconnect can continue synchronization.")
	assert_eq(recovery.deadline(), 220_000, "Another connection cannot buy time.")
	assert_true(recovery.check(220_000))
	assert_false(recovery.check(220_001))


func test_first_return_fixes_sync_window_and_elapsed_time_never_rolls_back() -> void:
	var recovery := RunRecoveryWindow.begin(10_000)
	assert_true(recovery.authenticated_return(189_000))
	assert_eq(recovery.deadline(), 219_000)
	assert_false(recovery.check(188_999))
	assert_false(recovery.check(190_000))
	var late := RunRecoveryWindow.begin(10_000)
	assert_false(late.authenticated_return(190_001))
	assert_false(late.authenticated_return(190_000))
	assert_null(RunRecoveryWindow.begin(-1))
	assert_null(RunRecoveryWindow.begin(Quantity.INT_MAX))


func test_retained_deadline_uses_conservative_bounds_across_processes() -> void:
	const EPOCH := "11000000000000000000000000000022"
	var original := RecoveryElapsedClock.from_sample(EPOCH, 50_006_000, 1_000_000, 5_999, 6_001)
	var retained := original.retain_deadline(10_000)
	assert_eq(retained, [EPOCH, 239_999_998])
	var fresh := RecoveryElapsedClock.from_sample(EPOCH, 238_004_000, 1_000_000, 3_999, 4_001)
	var window := fresh.reopen_window(retained, 1_000)
	assert_not_null(window)
	assert_eq(window.deadline(), 1_998)
	assert_true(window.authenticated_return(1_998))
	assert_eq(window.deadline(), 31_998)
	assert_true(window.authenticated_return(1_999))
	assert_true(window.check(31_998))
	assert_false(window.check(31_999))
	assert_null(fresh.reopen_window(retained, 1_999))


func test_retained_deadline_refuses_stale_epochs_and_invalid_samples() -> void:
	const EPOCH := "11000000000000000000000000000022"
	const OTHER_EPOCH := "22000000000000000000000000000011"
	var clock := RecoveryElapsedClock.from_sample(EPOCH, 50_006_000, 1_000_000, 5_999, 6_001)
	assert_null(clock.reopen_window([OTHER_EPOCH, 239_999_998], 10_000))
	assert_null(clock.reopen_window([EPOCH, 240_010_000], 10_000), "An interval cannot buy extra time.")
	assert_null(clock.reopen_window([EPOCH, 900_000_000_000], 10_000))
	assert_false(RecoveryElapsedClock.valid_deadline([EPOCH, "239999998"]))
	assert_null(RecoveryElapsedClock.from_sample(EPOCH, 50_006_000, 1_000_000, 6_001, 5_999))
	assert_null(RecoveryElapsedClock.from_sample(EPOCH, 50_006_000, 1_000_000, 5_999, 5_006_001))
	assert_null(RecoveryElapsedClock.from_sample(EPOCH, Quantity.INT_MAX, 1, 5_999, 6_001))
	assert_null(RecoveryElapsedClock.from_sample(EPOCH, 5_000, 1_000_000, 5_999, 6_001))


func test_healthy_host_waits_for_the_guest_and_bounds_each_admitted_sync() -> void:
	var loss := 10_000
	var guest_wait := RunRecoveryWindow.begin(loss, true)
	assert_true(guest_wait.is_guest_link())
	var late := loss + RunRecoveryWindow.RETURN_MSEC + 1
	assert_true(guest_wait.check(late))
	assert_true(guest_wait.authenticated_return(late))
	var sync_deadline := late + RunRecoveryWindow.SYNC_MSEC
	assert_eq(guest_wait.deadline(), sync_deadline)
	assert_true(guest_wait.authenticated_return(sync_deadline))
	assert_eq(guest_wait.deadline(), sync_deadline)
	assert_false(guest_wait.check(sync_deadline + 1))
	var host_loss := RunRecoveryWindow.begin(late)
	assert_false(host_loss.is_guest_link())
	assert_eq(host_loss.deadline(), late + RunRecoveryWindow.RETURN_MSEC)
	assert_false(host_loss.authenticated_return(late + RunRecoveryWindow.RETURN_MSEC + 1))


func test_guest_applies_the_exact_resume_only_while_synchronization_is_open() -> void:
	var baseline := SharedRecoveryFrame.publication(1, 87, 2, "disclosed view".to_utf8_buffer())
	var packet := baseline.packet(SharedRecoveryFrame.Stage.RESUME, RUN)
	var resume := SharedRecoveryFrame.read(packet.slice(ReplicationMessage.HEADER_SIZE), RUN)
	for expired: bool in [true, false]:
		var room := PrivateRoomPanel.new()
		autofree(room)
		var play := SharedStarterPlay.new()
		add_child_autofree(play)
		play.set_physics_process(false)
		play._room = room
		play._suspended = true
		play._network = false
		play._recovery_link = true
		play._recovery_baseline = baseline
		var returned := Time.get_ticks_msec()
		var window := RunRecoveryWindow.begin(returned)
		assert_true(window.authenticated_return(returned))
		room._link_recovery = window
		if expired:
			# Advance beyond a controlled cutoff while the room poll is paused.
			window._sync_due = returned
			await get_tree().create_timer(0.01).timeout
			assert_gt(Time.get_ticks_msec(), window.deadline())
			assert_false(window._expired, "The periodic room check has not yet observed expiry.")
		play.receive_recovery(resume)
		assert_eq(play._network, not expired)
		assert_eq(play._suspended, expired)
		assert_eq(room._link_recovery, window if expired else null)
		assert_eq(window._expired, expired)
		assert_eq(play._observed_frontier, null if expired else baseline)


func test_only_the_original_exact_publication_matches_a_recovery_prefix() -> void:
	var publication := SharedRecoveryFrame.publication(1, 87, 2, "disclosed view".to_utf8_buffer())
	var history := SharedRecoveryFrame.History.new()
	history.remember(publication)
	history.remember(publication)
	assert_eq(history._ring.size(), 1)
	var packet := publication.packet(SharedRecoveryFrame.Stage.REQUEST, RUN)
	var native := NativeSessionFrame.new()
	native.kind = NativeSessionFrame.Kind.RELIABLE
	native.payload = packet
	var wire := ReplicationMessage.read(native)
	assert_not_null(wire)
	if wire == null:
		return
	var decoded := SharedRecoveryFrame.read(wire.body, RUN)
	assert_true(publication.matches(decoded))
	assert_true(history.contains(decoded))
	assert_null(SharedRecoveryFrame.read(wire.body, &"different-run"))
	assert_null(SharedRecoveryFrame.read(wire.body.slice(0, -1), RUN))
	assert_false(history.contains(SharedRecoveryFrame.publication(1, 87, 2, "other view".to_utf8_buffer())))
	assert_false(history.contains(SharedRecoveryFrame.publication(1, 88, 2, "disclosed view".to_utf8_buffer())))
	native.kind = NativeSessionFrame.Kind.SEQUENCED
	assert_null(ReplicationMessage.read(native))
	var handoff := publication.packet(SharedRecoveryFrame.Stage.GENERATION, RUN).slice(ReplicationMessage.HEADER_SIZE)
	var offered := SharedRecoveryFrame.read(handoff, RUN)
	assert_true(publication.matches(offered))
	assert_eq(offered.stage, SharedRecoveryFrame.Stage.GENERATION)
	handoff[0] = SharedRecoveryFrame.Stage.GENERATION + 1
	assert_null(SharedRecoveryFrame.read(handoff, RUN))


func test_parked_opening_requires_original_contiguous_publication_scope() -> void:
	var history := SharedRecoveryFrame.History.new()
	var first := SharedRecoveryFrame.publication(1, 0, 1, "first view".to_utf8_buffer())
	var latest := SharedRecoveryFrame.publication(1, 8, 2, "replacement".to_utf8_buffer())
	history.remember(latest)
	assert_eq(history.opening_image(1, 8), PackedByteArray(), "A retained tail cannot stand for the opening.")
	history = SharedRecoveryFrame.History.new()
	history.remember(first)
	history.remember(latest)
	history.remember(latest)
	var bytes := history.opening_image(1, 8)
	var retained := SharedRecoveryFrame.read_opening_image(bytes, 1, 8)
	assert_eq(retained.size(), 2)
	if retained.size() == 2:
		assert_true(first.matches(retained[0]))
		assert_true(latest.matches(retained[1]))
	assert_true(SharedRecoveryFrame.read_opening_image(bytes.slice(0, -1), 1, 8).is_empty())
	assert_true(SharedRecoveryFrame.read_opening_image(bytes, 2, 8).is_empty())
	assert_true(SharedRecoveryFrame.read_opening_image(bytes, 1, 7).is_empty())
	var skipped := bytes.duplicate()
	skipped.encode_s64(SharedRecoveryFrame.PUBLICATION_BYTES + 16, 3)
	assert_true(SharedRecoveryFrame.read_opening_image(skipped, 1, 8).is_empty())
	history.remember(SharedRecoveryFrame.publication(1, 8, 2, "conflicting view".to_utf8_buffer()))
	assert_eq(history.opening_image(1, 8), PackedByteArray())
	assert_true(history.contains(latest), "The exact live observation remains available.")
