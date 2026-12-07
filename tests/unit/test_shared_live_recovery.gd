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
