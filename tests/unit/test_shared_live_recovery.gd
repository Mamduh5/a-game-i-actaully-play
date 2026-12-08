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
