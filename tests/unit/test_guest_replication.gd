extends GutTest

const Acceptance := GuestMovement.Acceptance
const Admission := RunAuthority.Admission
const LARGE_ID := 9007199254740993

class MovementAuthority extends RunAuthority:
	func _supports_action(action: StringName) -> bool:
		return action == PlayerCommand.MOVE_AXES or action == PlayerCommand.MOVE_TO


func test_movement_schemas_keep_exact_frontiers_and_reject_malformed_bytes() -> void:
	var bytes := MovementFrame.pack(LARGE_ID, LARGE_ID + 1, LARGE_ID + 2, _axis(1.0))
	var cmd := MovementFrame.read(bytes)
	assert_not_null(cmd)
	assert_eq([cmd.epoch, cmd.baseline, cmd.sequence], [LARGE_ID, LARGE_ID + 1, LARGE_ID + 2])
	assert_true(cmd.command.matches(_axis(1.0)))
	assert_true(MovementFrame.pack(1, 1, 1, PlayerCommand.new(PlayerCommand.MANUAL)).is_empty())
	assert_null(MovementFrame.read(bytes + PackedByteArray([0])))
	bytes.encode_double(26, NAN)
	assert_null(MovementFrame.read(bytes))
	var packet := MovementBaseline.new()
	packet.realm = &"core"
	packet.state = _state(2, 3, LARGE_ID, LARGE_ID + 42, 0, 2.0)
	packet.blockers = [_wall(5.0)]
	var wire := packet.pack()
	var legacy := PackedByteArray([1, 4, 1, 0]) + "core".to_ascii_buffer() + packet.state.pack()
	legacy += "000000000000144000000000000034c000000000000014400000000000003440".hex_decode()
	assert_eq(wire, legacy)
	var restored := MovementBaseline.read(wire)
	assert_not_null(restored)
	assert_eq(restored.realm, &"core")
	assert_eq(restored.state.tick, LARGE_ID + 42)
	assert_eq(restored.blockers[0].last.y, 20.0)
	assert_eq(restored.pack(), wire)
	wire.encode_u16(2, 65535)
	assert_null(MovementBaseline.read(wire))
	packet.realm = &""
	assert_true(packet.pack().is_empty())


func test_mixed_movement_baseline_round_trips_exact_shapes_and_rejects_invalid_geometry() -> void:
	var packet := MovementBaseline.new()
	packet.realm = &"core"
	packet.state = _state(1, 1, 1, 0, 0, 0.0)
	var circle := _circle(5.000000000000001, -1.25, 1.500000000000001)
	packet.blockers = [_wall(20.0), circle]
	var wire := packet.pack()
	assert_eq(int(wire[0]), 2)
	var restored := MovementBaseline.read(wire)
	assert_not_null(restored)
	assert_eq(restored.blockers[0].first.x, 20.0)
	assert_eq(restored.blockers[1].center.x, circle.center.x)
	assert_eq(restored.blockers[1].center.y, circle.center.y)
	assert_eq(restored.blockers[1].radius, circle.radius)
	assert_eq(restored.pack(), wire)
	var circle_offset := wire.size() - 33
	var unknown := wire.duplicate()
	unknown[circle_offset] = 99
	assert_null(MovementBaseline.read(unknown))
	var reserved := wire.duplicate()
	reserved.encode_s64(circle_offset + 25, 1)
	assert_null(MovementBaseline.read(reserved))
	for radius: float in [0.0, -1.0, INF, NAN]:
		var invalid := wire.duplicate()
		invalid.encode_double(circle_offset + 17, radius)
		assert_null(MovementBaseline.read(invalid))
		circle.radius = radius
		assert_true(packet.pack().is_empty())
	assert_null(MovementBaseline.read(wire.slice(0, wire.size() - 1)))
	circle.radius = 1.0
	circle.first = RealmSweep.Point.new(0.0, 0.0)
	assert_true(packet.pack().is_empty())


func test_circular_baseline_replays_pending_motion_and_releases_after_removal() -> void:
	var guest := GuestMovement.new()
	var baseline := MovementBaseline.new()
	baseline.realm = &"core"
	baseline.state = _state(1, 1, 1, 0, 0, 0.0)
	baseline.blockers = [_wall(20.0)]
	var previous := baseline.envelopes(1)[0]
	assert_eq(guest.receive_frame(_reliable_frame(previous)), Acceptance.APPLIED)
	assert_false(guest.issue(_axis(1.0)).is_empty())
	for step: int in 4:
		assert_true(guest.advance())
	assert_eq(guest.position().x, 4.0)

	var changed := _state(1, 2, 2, 0, 0, 0.0)
	changed.revision = 1
	assert_eq(guest.receive(changed), Acceptance.NEED_BASELINE)
	assert_false(guest.advance())
	assert_eq(guest.receive_frame(_reliable_frame(previous)), Acceptance.STALE)
	var circle := _circle(6.25, 0.0, 1.5)
	var authority := RealmGeometry.new(baseline.realm)
	assert_true(authority.add_circle(&"avatar", 0, changed.position, changed.radius, GuestMovement.AVATAR))
	assert_true(authority.add_circle(&"obstacle", 0, circle.center, circle.radius, GuestMovement.BLOCKERS))
	baseline.state = changed
	baseline.blockers.append(circle)
	assert_eq(guest.receive_frame(_reliable_frame(baseline.envelopes(2)[0])), Acceptance.APPLIED)
	var edges := guest.disclosed_edges()
	assert_eq(edges.size(), 1, "The floor renderer receives only the disclosed wall segment.")
	if edges.size() == 1:
		assert_eq(edges[0].first.x, 20.0)
		assert_eq(edges[0].last.y, 20.0)
	assert_eq(guest.pending_count(), 1)
	assert_eq(MovementFrame.read(guest.latest_packet().slice(ReplicationMessage.HEADER_SIZE)).baseline, 2)
	var controls := PlayerControlState.new()
	controls.apply(_axis(1.0))
	var host_pose: RealmSweep.Point
	for step: int in 8:
		host_pose = controls.step(authority, &"avatar", 0, GuestMovement.BLOCKERS, 60.0, GuestMovement.SECONDS_PER_TICK)
		if step >= 4:
			assert_true(guest.advance())
		if step >= 3:
			assert_eq(guest.position().x, host_pose.x)
	assert_almost_eq(host_pose.x, 3.75, 0.000001)

	var cleared := _state(1, 3, 3, 8, 1, host_pose.x)
	cleared.revision = 2
	cleared.movement = _axis(1.0)
	assert_eq(guest.receive(cleared), Acceptance.NEED_BASELINE)
	assert_false(guest.advance())
	baseline.state = cleared
	baseline.blockers.pop_back()
	assert_eq(guest.receive_frame(_reliable_frame(baseline.envelopes(3)[0])), Acceptance.APPLIED)
	assert_eq(guest.pending_count(), 0)
	assert_true(authority.remove_mutable(&"obstacle", 0))
	assert_true(guest.advance())
	host_pose = controls.step(authority, &"avatar", 0, GuestMovement.BLOCKERS, 60.0, GuestMovement.SECONDS_PER_TICK)
	assert_eq(guest.position().x, host_pose.x)
	assert_almost_eq(host_pose.x, 4.75, 0.000001)


func test_chunked_circular_baseline_stops_at_the_curve_after_complete_install() -> void:
	var guest := GuestMovement.new()
	var baseline := MovementBaseline.new()
	baseline.realm = &"core"
	baseline.state = _state(1, 1, 1, 0, 0, 0.0)
	baseline.blockers.append(_circle(6.0, 1.5, 1.5))
	for index: int in 400:
		baseline.blockers.append(_wall(20.0 + index * 10))
	var parts := baseline.envelopes(1)
	assert_gt(parts.size(), 1)
	for index: int in parts.size() - 1:
		assert_eq(guest.receive_frame(_reliable_frame(parts[index])), Acceptance.WAITING_FOR_PARTS)
		assert_null(guest.position())
	assert_eq(guest.receive_frame(_reliable_frame(parts[-1])), Acceptance.APPLIED)
	assert_false(guest.issue(_axis(1.0)).is_empty())
	for step: int in 7:
		assert_true(guest.advance())
	# The off-axis center makes the certified stop different from its left bound.
	assert_almost_eq(guest.position().x, 4.0, 0.000001)
	assert_false(guest.issue(_axis(-1.0)).is_empty())
	assert_true(guest.advance())
	assert_almost_eq(guest.position().x, 3.0, 0.000001)


func test_host_binds_native_sender_and_uses_authoritative_admission_and_acknowledgement() -> void:
	var setup := RunSetup.new()
	setup.run_id = &"fixture"
	setup.authority_id = &"host"
	setup.epoch = 2
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = &"fixture"
	setup.challenge_id = &"fixture"
	setup.initial_realms = {&"guest": &"core"}
	var authority := MovementAuthority.new()
	assert_true(authority.start(setup, &"host"))
	var bridge := HostMovementBridge.new()
	assert_true(bridge.bind(1, 10, 7, &"fixture", 2, &"core", &"guest", 5))
	assert_false(bridge.bind(1, 11, 6, &"fixture", 2, &"core", &"guest", 6))
	var packet := _movement_wire(2, 5)
	var message := NativeSessionHost.Command.new()
	var kind := NativeSessionFrame.Kind.SEQUENCED
	message.frame = NativeSessionFrame.read(NativeSessionFrame.pack(kind, 7, 1, packet), NativeSessionFrame.channel(kind))
	message.connection = 11
	message.seat = 1
	assert_eq(bridge.submit(authority, message), Admission.WRONG_SEAT)
	message.connection = 10
	message.frame.generation = 8
	assert_eq(bridge.submit(authority, message), Admission.WRONG_SEAT)
	message.frame.generation = 7
	message.frame.payload = _movement_wire(1, 5)
	assert_eq(bridge.submit(authority, message), Admission.WRONG_EPOCH)
	message.frame.payload = _movement_wire(2, 4)
	assert_eq(bridge.submit(authority, message), Admission.WRONG_REALM)
	message.frame.payload = packet
	assert_eq(bridge.submit(authority, message), Admission.QUEUED)
	assert_eq(bridge.submit(authority, message), Admission.DUPLICATE)
	assert_true(authority.close_tick())
	assert_eq(authority.checkpoint()["sequences"][&"guest"], 3)
	assert_eq(bridge.submit(authority, message), Admission.STALE_SEQUENCE)
	bridge.unbind(1, 11, 7)
	assert_eq(bridge.submit(authority, message), Admission.STALE_SEQUENCE)
	bridge.unbind(1, 10, 7)
	assert_eq(bridge.submit(authority, message), Admission.WRONG_SEAT)


func test_bridge_preserves_watermark_through_live_reclaim_and_disconnect() -> void:
	var bridge := HostMovementBridge.new()
	assert_true(bridge.bind(1, 10, 7, &"fixture", 2, &"core", &"guest", 5))
	assert_false(bridge.bind(1, 11, 7, &"fixture", 2, &"core", &"guest", 5))
	assert_true(bridge.bind(1, 11, 7, &"fixture", 2, &"core", &"guest", 6))
	bridge.unbind(1, 10, 7)
	assert_true(bridge.bind(1, 11, 7, &"fixture", 2, &"core", &"guest", 7), "Obsolete loss cannot unbind the reclaim")
	bridge.unbind(1, 11, 7)
	assert_false(bridge.bind(1, 10, 7, &"fixture", 3, &"core", &"guest", 1))
	assert_false(bridge.bind(1, 11, 7, &"fixture", 2, &"core", &"guest", 8))
	assert_false(bridge.bind(1, 12, 6, &"fixture", 3, &"core", &"guest", 1))
	assert_false(bridge.bind(1, 12, 7, &"fixture", 1, &"core", &"guest", 20))
	assert_false(bridge.bind(1, 12, 7, &"fixture", 2, &"core", &"guest", 6))
	assert_true(bridge.bind(1, 12, 7, &"fixture", 3, &"other", &"guest", 1))
	assert_true(bridge.bind(1, 1, 8, &"fixture", 3, &"other", &"guest", 2), "New host generation restarts connection ordinals")
	bridge.unbind(1, 1, 7)
	assert_true(bridge.bind(1, 1, 8, &"fixture", 3, &"other", &"guest", 3), "Old host generation cannot deactivate a reused ordinal")


func test_motion_lock_and_forced_correction_supersede_unacknowledged_movement() -> void:
	for via_baseline: bool in [false, true]:
		for locked: bool in [false, true]:
			var guest := GuestMovement.new()
			assert_eq(guest.install_baseline(&"core", _state(1, 1, 1, 0, 0, 0.0), []), Acceptance.APPLIED)
			assert_false(guest.issue(_axis(1.0)).is_empty())
			assert_true(guest.advance())
			var baseline := 2 if via_baseline else 1
			var correction := _state(1, baseline, 2, 1, 0, 9.0)
			correction.permits_prediction = not locked
			correction.forced_correction = not locked
			if via_baseline:
				assert_eq(guest.install_baseline(&"core", correction, []), Acceptance.APPLIED)
			else:
				assert_eq(guest.receive(correction), Acceptance.APPLIED)
			assert_eq(guest.pending_count(), 0)
			assert_true(guest.latest_packet().is_empty())
			assert_eq(guest.draw_position(0.0).x, 9.0)
			if locked:
				assert_true(guest.issue(_axis(0.0)).is_empty(), "Key release during a motion lock")
				assert_false(guest.advance())
			assert_eq(guest.receive(_state(1, baseline, 3, 2, 0, 9.0)), Acceptance.APPLIED)
			assert_true(guest.latest_packet().is_empty())
			assert_true(guest.advance())
			assert_eq(guest.position().x, 9.0)
			assert_eq(MovementFrame.read(guest.issue(_axis(-1.0)).slice(ReplicationMessage.HEADER_SIZE)).sequence, 2)


func test_full_prediction_window_accepts_the_next_snapshot_on_the_same_baseline() -> void:
	var guest := GuestMovement.new()
	assert_eq(guest.install_baseline(&"core", _state(1, 1, 1, 0, 0, 0.0), []), Acceptance.APPLIED)
	assert_false(guest.issue(_axis(1.0)).is_empty())
	for step: int in GuestMovement.MAX_PREDICTION_STEPS:
		assert_true(guest.advance())
	var full := guest.position().x
	assert_false(guest.advance())
	assert_false(guest.needs_baseline())
	assert_true(guest.resync_request().is_empty())
	var next := _state(1, 1, 2, 1, 1, 1.0)
	next.movement = _axis(1.0)
	assert_eq(guest.receive(next), Acceptance.APPLIED)
	assert_eq(guest.pending_count(), 0)
	assert_eq(guest.position().x, full)
	assert_true(guest.advance())
	assert_eq(guest.position().x, full + 1.0)


func test_view_gap_detection_keeps_pending_movement_for_the_recovery_baseline() -> void:
	var guest := GuestMovement.new()
	var tolerance := SharedStarterPlay.MOVEMENT_VIEW_GAP
	assert_eq(guest.install_baseline(&"core", _state(1, 1, 1, 5, 0, 0.0), []), Acceptance.APPLIED)
	var destination := PlayerCommand.new(PlayerCommand.MOVE_TO, 24.0, 0.0)
	var pending := guest.issue(destination)
	assert_false(pending.is_empty())
	assert_false(guest.view_ahead(5 + tolerance, tolerance))
	assert_true(guest.view_ahead(6 + tolerance, tolerance))
	assert_false(guest.needs_baseline())
	assert_eq(guest.latest_packet(), pending)
	var recovered := _state(1, 2, 3, 7 + tolerance, 1, 2.0)
	recovered.movement = destination
	assert_eq(guest.install_baseline(&"core", recovered, []), Acceptance.APPLIED)
	assert_eq(guest.confirmed_scope().state.acknowledged, 1)
	assert_eq(guest.pending_count(), 0)
	assert_false(guest.view_ahead(recovered.tick, tolerance))
	assert_true(guest.advance())
	assert_gt(guest.position().x, recovered.position.x)


func test_prediction_repeats_complete_intent_and_replays_until_host_ack() -> void:
	var guest := GuestMovement.new()
	var original := _state(1, 1, 1, 0, 0, 0.0)
	assert_eq(guest.install_baseline(&"core", original, []), Acceptance.APPLIED)
	original.speed = 0.0
	var first := _axis(1.0)
	var wire := guest.issue(first)
	first.x = -1.0
	assert_eq(guest.latest_packet(), wire, "A replaceable intent can be resent after loss")
	assert_true(guest.advance())
	assert_true(guest.advance())
	assert_eq(guest.position().x, 2.0)
	assert_eq(guest.receive(_state(1, 1, 2, 1, 0, 0.0)), Acceptance.APPLIED)
	assert_eq(guest.position().x, 1.0)
	assert_eq(guest.pending_count(), 1)
	assert_eq(guest.receive(_state(1, 1, 3, 2, 1, 0.5)), Acceptance.APPLIED)
	assert_eq(guest.pending_count(), 0)
	assert_true(guest.latest_packet().is_empty())
	assert_eq(guest.draw_position(0.5).x, 0.25, "A small correction only affects the drawing")
	assert_eq(guest.position().x, 0.5)


func test_disclosed_wall_baseline_recovery_and_forced_authoritative_snap() -> void:
	var guest := GuestMovement.new()
	var wall := _wall(5.0)
	assert_eq(guest.install_baseline(&"core", _state(1, 1, 1, 0, 0, 0.0), [wall]), Acceptance.APPLIED)
	wall.first.x = 50.0
	assert_false(guest.issue(_axis(1.0)).is_empty())
	for step: int in 7:
		assert_true(guest.advance())
	assert_almost_eq(guest.position().x, 4.0, 0.000001)
	assert_eq(guest.receive(_state(1, 3, 3, 7, 1, 3.5)), Acceptance.NEED_BASELINE)
	assert_true(guest.needs_baseline())
	assert_false(guest.advance())
	assert_eq(guest.install_baseline(&"core", _state(1, 2, 2, 7, 1, 3.5), []), Acceptance.STALE)
	assert_eq(guest.receive(_state(1, 1, 1, 7, 1, 3.5)), Acceptance.STALE)
	var forced := _state(1, 3, 3, 7, 1, 9.0)
	forced.permits_prediction = false
	forced.forced_correction = true
	assert_eq(guest.install_baseline(&"core", forced, [_wall(5.0)]), Acceptance.APPLIED)
	assert_eq(guest.draw_position(0.0).x, 9.0)
	assert_true(guest.issue(_axis(-1.0)).is_empty())
	assert_false(guest.advance())
	assert_eq(guest.install_baseline(&"other", _state(2, 1, 1, 0, 0, 10.0), []), Acceptance.APPLIED)
	assert_eq(guest.receive(_state(1, 3, 10, 20, 1, 9.0)), Acceptance.STALE)
	assert_eq(guest.draw_position(0.0).x, 10.0)
	assert_eq(MovementFrame.read(guest.issue(_axis(1.0)).slice(ReplicationMessage.HEADER_SIZE)).sequence, 1)


func test_prediction_near_maximum_tick_does_not_wrap() -> void:
	var guest := GuestMovement.new()
	var last := RunAuthority.MAX_TICK
	assert_eq(guest.install_baseline(&"core", _state(1, 1, 1, last - 2, 0, 0.0), []), Acceptance.APPLIED)
	assert_false(guest.issue(_axis(1.0)).is_empty())
	assert_true(guest.advance())
	assert_true(guest.advance())
	assert_eq(guest.receive(_state(1, 1, 2, last - 1, 0, 0.0)), Acceptance.APPLIED)
	assert_eq(guest.position().x, 1.0)
	assert_false(guest.advance())


func test_ipv6_private_policy_requires_a_complete_ula_hextet() -> void:
	for address: String in ["::1", "fc00::1", "Fdab::1", "127.0.0.1", "172.16.0.1"]:
		assert_true(NativeDtlsLink.private_ip(address), address)
	for address: String in ["fc::1", "fd1::1", "fc0::1", "2001:db8::1", "172.32.0.1"]:
		assert_false(NativeDtlsLink.private_ip(address), address)


func test_guest_view_scopes_interpolation_removal_and_warning_windows_to_confirmed_baselines() -> void:
	var replica := GuestReplica.new()
	var epoch := LARGE_ID
	var tick := LARGE_ID
	var base := 2
	var view := _view_frame(epoch, base, tick, &"core", [_actor(&"seen", &"core", 2.0)])
	assert_eq(replica.receive_frame(view), GuestReplica.Acceptance.NEED_BASELINE)
	assert_true(replica.actor_ids().is_empty())
	assert_true(replica.install_scope(&"core", _state(epoch, base, 1, tick, 0, 0.0)))
	assert_eq(replica.receive_frame(view), GuestReplica.Acceptance.APPLIED)
	assert_eq(replica.actor_pose("seen", tick).x, 2.0)
	var warning := replica.warning_sample("cue")
	assert_eq(warning.impact, LARGE_ID + 25)
	warning.origin.x = 999.0
	assert_eq(replica.warning_sample("cue").origin.x, 12.0)
	assert_true(replica.active_warning_ids(tick - 6).is_empty())
	assert_eq(replica.active_warning_ids(tick - 5), ["cue"])
	assert_eq(replica.active_warning_ids(tick + 25), ["cue"])
	assert_true(replica.active_warning_ids(tick + 26).is_empty())
	var moved := _view_frame(epoch, base, tick + 4, &"core", [_actor(&"seen", &"core", 10.0)])
	assert_eq(replica.receive_frame(moved), GuestReplica.Acceptance.APPLIED)
	assert_eq(replica.actor_pose("seen", tick + 1).x, 4.0)
	assert_eq(replica.actor_pose("seen", tick + 200).x, 10.0)
	assert_eq(replica.receive_frame(view), GuestReplica.Acceptance.STALE)
	assert_eq(replica.receive_frame(_view_frame(epoch, base, tick + 5, &"core", [])), GuestReplica.Acceptance.APPLIED)
	assert_null(replica.actor_pose("seen", tick + 3))
	assert_eq(replica.receive_frame(_view_frame(epoch, base, tick + 6, &"other", [])), GuestReplica.Acceptance.INVALID)
	var next := _view_frame(epoch, base + 1, tick + 7, &"other", [_actor(&"seen", &"other", 53.0)])
	assert_eq(replica.receive_frame(next), GuestReplica.Acceptance.NEED_BASELINE)
	assert_null(replica.warning_sample("cue"))
	assert_eq(replica.receive_frame(moved), GuestReplica.Acceptance.STALE)
	assert_false(replica.install_scope(&"core", _state(epoch, base, 1, tick, 0, 0.0)))
	assert_true(replica.install_scope(&"other", _state(epoch, base + 1, 2, tick + 7, 0, 0.0)))
	assert_eq(replica.receive_frame(next), GuestReplica.Acceptance.APPLIED)
	assert_eq(replica.actor_pose("seen", tick).x, 53.0)


func test_view_reader_rejects_imprecise_out_of_range_and_malformed_rows() -> void:
	var frame := _view_frame(LARGE_ID, 2, LARGE_ID, &"core", [_actor(&"seen", &"core", 2.0)])
	var wire := ReplicationMessage.read(frame)
	var decoded: Dictionary = JSON.parse_string(wire.body.get_string_from_utf8())
	assert_eq(RecipientView.read(wire.body).epoch, LARGE_ID)
	for invalid: Variant in [float(LARGE_ID), str(Quantity.INT_MAX) + "0", "9223372036854775808", "002", "-1"]:
		var bad := decoded.duplicate(true)
		bad["epoch"] = invalid
		assert_null(RecipientView.read(JSON.stringify(bad).to_utf8_buffer()))
	for row: Array in [[0.0], [false, 0.0], ["2.0", 0.0], [0.0, 0.0, "hidden"]]:
		var bad := decoded.duplicate(true)
		bad["actors"]["seen"] = row
		assert_null(RecipientView.read(JSON.stringify(bad).to_utf8_buffer()))
	decoded["explored"] = [[2147483648, 0]]
	assert_null(RecipientView.read(JSON.stringify(decoded).to_utf8_buffer()))


func test_large_disclosures_apply_atomically_and_reject_a_gap_or_an_older_transfer() -> void:
	var guest := GuestMovement.new()
	var baseline := MovementBaseline.new()
	baseline.realm = &"core"
	baseline.state = _state(1, 1, 1, 0, 0, 0.0)
	for index: int in 400:
		baseline.blockers.append(_wall(5.0 + index * 10))
	assert_true(baseline.pack().is_empty())
	var parts := baseline.envelopes(10)
	assert_gt(parts.size(), 3)
	assert_eq(guest.receive_frame(_reliable_frame(parts[0])), Acceptance.WAITING_FOR_PARTS)
	assert_null(guest.position())
	assert_eq(guest.receive_frame(_reliable_frame(parts[2])), Acceptance.INVALID)
	assert_eq(guest.receive_frame(_reliable_frame(parts[1])), Acceptance.INVALID)
	assert_null(guest.position())
	var newer := baseline.envelopes(11)
	for index: int in newer.size():
		assert_eq(guest.receive_frame(_reliable_frame(newer[index])),
			Acceptance.APPLIED if index == newer.size() - 1 else Acceptance.WAITING_FOR_PARTS)
	assert_eq(guest.receive_frame(_reliable_frame(parts[0])), Acceptance.STALE)
	assert_eq(guest.position().x, 0.0)
	assert_false(guest.issue(_axis(1.0)).is_empty())
	for step: int in 7:
		assert_true(guest.advance())
	assert_almost_eq(guest.position().x, 4.0, 0.000001)
	var realm := RecipientView.Scope.new()
	realm.seat = &"guest"
	realm.realm = baseline.realm
	var actors: Array[RecipientView.Actor] = []
	for index: int in 400:
		var id := StringName("disclosed_actor_%04d" % index)
		realm.actors[id] = true
		actors.append(_actor(id, realm.realm, index * 11.0))
	actors.append(_actor(&"denied", realm.realm, 773451.0))
	var view := RecipientView.pack(realm, 1, 1, 2, 1, "0", {}, actors, [], null, ReplicationChunks.MAX_ASSEMBLED)
	assert_false(view.get_string_from_utf8().contains("773451"))
	assert_true(view.size() > ReplicationMessage.MAX_BODY)
	var segments := ReplicationChunks.split(ReplicationMessage.Kind.VIEW, 12, view)
	var replica := GuestReplica.new()
	var move_scope := guest.confirmed_scope()
	assert_true(replica.install_scope(move_scope.realm, move_scope.state))
	for index: int in segments.size() - 1:
		assert_eq(replica.receive_frame(_reliable_frame(segments[index])), GuestReplica.Acceptance.WAITING_FOR_PARTS)
		assert_true(replica.actor_ids().is_empty())
	assert_eq(replica.receive_frame(_reliable_frame(segments[-1])), GuestReplica.Acceptance.APPLIED)
	assert_eq(replica.actor_ids().size(), 400)
	assert_null(replica.actor_pose("denied", 2))
	assert_eq(replica.receive_frame(_reliable_frame(segments[-1])), GuestReplica.Acceptance.STALE)


func test_spectating_preserves_recipient_ownership_and_cannot_request_hidden_space() -> void:
	var corpse := RecipientView.Scope.new()
	corpse.seat = &"guest"
	corpse.realm = &"core"
	corpse.actors = {&"body_neighbor": true}
	var teammate := RecipientView.Scope.new()
	teammate.seat = &"host"
	teammate.realm = &"other"
	teammate.actors = {&"visible_neighbor": true}
	teammate.warnings = {&"teammate_cue": true}
	var living: Dictionary[StringName, RecipientView.Scope] = {&"host": teammate}
	var party: Dictionary[StringName, StringName] = {&"guest": &"down", &"host": &"living"}
	var actors: Array[RecipientView.Actor] = [_actor(&"visible_neighbor", &"other", 5),
		_actor(&"hidden_neighbor", &"other", 773451), _actor(&"body_neighbor", &"core", 8)]
	var cues: Array[RecipientView.Warning] = [_warning(&"teammate_cue", &"other", 7, LARGE_ID + 25),
		_warning(&"hidden_cue", &"other", 773451, LARGE_ID + 25)]
	var scope := RecipientView.spectator_scope(corpse, &"host", living, party)
	assert_eq(scope.seat, &"guest")
	assert_eq(scope.realm, &"other")
	var projected := RecipientView.pack(corpse, 1, 2, LARGE_ID, 1, "0", party, actors, cues, null,
		ReplicationMessage.MAX_BODY, &"host", living)
	assert_false(projected.get_string_from_utf8().contains("773451"))
	var view := RecipientView.read(projected)
	assert_eq(view.actors.keys(), ["visible_neighbor"])
	assert_eq(view.warnings.keys(), ["teammate_cue"])
	scope.actors.clear()
	assert_eq(teammate.actors.size(), 1)
	for attempted: StringName in [&"", &"other", &"guest", &"hidden_neighbor"]:
		var fallback := RecipientView.spectator_scope(corpse, attempted, living, party)
		assert_eq(fallback.realm, &"core")
		assert_eq(fallback.actors.keys(), [&"body_neighbor"])
	party[&"host"] = &"down"
	assert_eq(RecipientView.spectator_scope(corpse, &"host", living, party).realm, &"core")
	party[&"guest"] = &"living"
	assert_null(RecipientView.spectator_scope(corpse, &"host", living, party))
	assert_true(RecipientView.pack(corpse, 1, 2, LARGE_ID, 1, "0", party, actors, cues, null,
		ReplicationMessage.MAX_BODY, &"host", living).is_empty())


func test_projection_filters_before_serializing_actor_fog_and_timed_warning_rows() -> void:
	var layout := WorldTopology.generate(22)
	var world := WorldExploration.create(layout, [&"host", &"guest"])
	assert_true(world.observe_seat(&"host", layout.realm, layout.center(WorldTopology.ANCHORS[0])))
	var scope := RecipientView.Scope.new()
	scope.seat = &"guest"
	scope.realm = layout.realm
	scope.actors = {&"shown": true, &"remote_actor": true, &"explicitly_denied": false}
	scope.warnings = {&"cue": true, &"remote_cue": true, &"elapsed": true}
	var actors: Array[RecipientView.Actor] = [
		_actor(&"shown", scope.realm, 11.0), _actor(&"unseen_actor", scope.realm, 445001.0),
		_actor(&"remote_actor", &"other", 445002.0), _actor(&"explicitly_denied", scope.realm, 445003.0),
	]
	var warnings: Array[RecipientView.Warning] = [
		_warning(&"cue", scope.realm, 12.0, LARGE_ID + 25),
		_warning(&"unseen_cue", scope.realm, 445004.0, LARGE_ID + 25),
		_warning(&"remote_cue", &"other", 445005.0, LARGE_ID + 25),
		_warning(&"elapsed", scope.realm, 445006.0, LARGE_ID - 1),
	]
	var party: Dictionary[StringName, StringName] = {&"host": &"living", &"guest": &"down"}
	var bytes := RecipientView.pack(scope, 3, 5, LARGE_ID, 2, "1234", party, actors, warnings, world)
	var raw := bytes.get_string_from_utf8()
	assert_true(raw.find("44500") == -1, "Denied coordinates never enter the message")
	var decoded: Dictionary = JSON.parse_string(raw)
	assert_eq(decoded["actors"].keys(), ["shown"])
	assert_eq(decoded["warnings"].keys(), ["cue"])
	assert_eq(decoded["warnings"]["cue"].slice(5), [str(LARGE_ID - 5), str(LARGE_ID + 25)])
	assert_eq(decoded["tick"], str(LARGE_ID))
	assert_eq(decoded["party"], {"host": "living", "guest": "down"})
	assert_eq(decoded["explored"].size(), 1)
	scope.realm = &"other"
	raw = RecipientView.pack(scope, 3, 6, LARGE_ID, 2, "1234", party, actors, warnings, world).get_string_from_utf8()
	decoded = JSON.parse_string(raw)
	assert_eq(decoded["actors"].keys(), ["remote_actor"])
	assert_true(decoded["explored"].is_empty(), "A spectator realm does not inherit another realm's map")
	assert_eq(decoded["party"].size(), 2)


func test_encounter_warning_round_trip_preserves_pounce_direction_and_circular_tells() -> void:
	var view := StarterEncounter.View.new()
	view.tick = 7
	view.player = StarterEncounter.Fighter.new()
	view.player.id = &"guest"
	view.player.at = RealmSweep.Point.new(0.0, 0.0)
	view.player.radius = 8.0
	view.player.hp = Quantity.from_count(100)
	view.player.maximum = view.player.hp
	view.barrier = Quantity.from_count(0)
	var line := WorldEnemy.Threat.new()
	line.origin = RealmSweep.Point.new(-23.125, 13.5)
	line.center = RealmSweep.Point.new(44.25, 3.875)
	line.radius = 12.0
	line.start_tick = 6
	line.impact_tick = 33
	var circle := WorldEnemy.Threat.new()
	circle.center = RealmSweep.Point.new(-15.0, -25.0)
	circle.radius = 8.0
	circle.start_tick = 5
	circle.impact_tick = 11
	view.threats = [line, circle]
	var state := _state(1, 1, 8, view.tick, 0, 0.0)
	var encoded := RecipientView.pack_encounter(view, state, &"core", {&"guest": &"living"}, null)
	var replica := GuestReplica.new()
	assert_true(replica.install_scope(&"core", state))
	var frame := _reliable_frame(ReplicationMessage.pack(ReplicationMessage.Kind.VIEW, encoded))
	assert_eq(replica.receive_frame(frame), GuestReplica.Acceptance.APPLIED)
	var display := replica.encounter_view(&"guest", view.tick)
	assert_not_null(display)
	if display == null:
		return
	assert_eq(display.threats.size(), 2)
	for threat: WorldEnemy.Threat in display.threats:
		if threat.impact_tick == circle.impact_tick:
			assert_null(threat.origin)
			assert_eq([threat.center.x, threat.center.y], [-15.0, -25.0])
			continue
		assert_not_null(threat.origin)
		if threat.origin != null:
			assert_eq([threat.origin.x, threat.origin.y, threat.center.x, threat.center.y],
				[-23.125, 13.5, 44.25, 3.875])
		assert_eq([threat.radius, threat.start_tick, threat.impact_tick], [12.0, 6, 33])
		if threat.origin != null:
			threat.origin.x = 999.0
	var next_display := replica.encounter_view(&"guest", view.tick)
	for threat: WorldEnemy.Threat in next_display.threats:
		if threat.impact_tick == line.impact_tick and threat.origin != null:
			assert_eq(threat.origin.x, -23.125)


func test_private_room_applies_movement_and_view_from_the_same_sequenced_sample() -> void:
	var play := SharedStarterPlay.new()
	add_child_autofree(play)
	play.set_physics_process(false)
	var baseline := _state(1, 2, 3, 6, 0, 0.0)
	assert_eq(play._movement.install_baseline(&"core", baseline, []), Acceptance.APPLIED)
	assert_true(play._replica.install_scope(&"core", baseline))
	assert_false(play._movement.issue(_axis(1.0)).is_empty())

	var movement := _state(1, 2, 4, 9, 1, 2.0)
	var view := StarterEncounter.View.new()
	view.tick = movement.tick
	view.player = StarterEncounter.Fighter.new()
	view.player.id = SharedStarterOpening.GUEST
	view.player.at = movement.position
	view.player.radius = movement.radius
	view.player.hp = Quantity.from_count(100)
	view.player.maximum = view.player.hp
	view.barrier = Quantity.from_count(0)
	var party: Dictionary[StringName, StringName] = {SharedStarterOpening.GUEST: &"living"}
	var encoded := RecipientView.pack_encounter(view, movement, &"core", party, null)
	var payload := RecipientView.pack_room_state(movement, encoded)
	assert_false(payload.is_empty())
	assert_null(ReplicationMessage.read(_reliable_frame(payload)))
	var frame := NativeSessionFrame.new()
	frame.kind = NativeSessionFrame.Kind.SEQUENCED
	frame.payload = payload
	var wire := ReplicationMessage.read(frame)
	assert_not_null(wire)
	if wire == null:
		return
	assert_eq(wire.kind, ReplicationMessage.Kind.ROOM_STATE)
	play._receive_room_state(wire.body)
	assert_eq(play._view.tick, movement.tick)
	assert_eq(play._movement.confirmed_scope().state.tick, movement.tick)
	assert_eq(play._movement.confirmed_scope().state.acknowledged, 1)
	assert_eq(play._movement.pending_count(), 0)

	var later := _state(1, 2, 5, 12, 1, 5.0)
	assert_null(RecipientView.read_room_state(later.pack() + encoded))
	view.tick = later.tick
	view.player.at = later.position
	var other_realm := RecipientView.pack_encounter(view, later, &"wrong", party, null)
	play._receive_room_state(later.pack() + other_realm)
	assert_eq(play._movement.confirmed_scope().state.tick, movement.tick)
	assert_eq(play._view.tick, movement.tick)
	assert_true(RecipientView.pack_room_state(later, PackedByteArray()).is_empty())
	var too_large := PackedByteArray()
	too_large.resize(ReplicationMessage.MAX_BODY - MovementSnapshot.SIZE + 1)
	assert_true(RecipientView.pack_room_state(later, too_large).is_empty())


static func _state(epoch: int, baseline: int, serial: int, tick: int, ack: int, x: float) -> MovementSnapshot:
	var state := MovementSnapshot.new()
	state.epoch = epoch
	state.baseline = baseline
	state.serial = serial
	state.tick = tick
	state.acknowledged = ack
	state.position = RealmSweep.Point.new(x, 0.0)
	state.movement = _axis(0.0)
	state.speed = 60.0
	state.radius = 1.0
	return state


static func _axis(x: float) -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_AXES, x, 0.0)


static func _movement_wire(epoch: int, baseline: int) -> PackedByteArray:
	return ReplicationMessage.pack(ReplicationMessage.Kind.MOVEMENT, MovementFrame.pack(epoch, baseline, 3, _axis(1.0)))


static func _reliable_frame(payload: PackedByteArray) -> NativeSessionFrame:
	var frame := NativeSessionFrame.new()
	frame.kind = NativeSessionFrame.Kind.RELIABLE
	frame.generation = 1
	frame.payload = payload
	return frame


static func _view_frame(epoch: int, baseline: int, tick: int, realm: StringName,
		actors: Array[RecipientView.Actor]) -> NativeSessionFrame:
	var scope := RecipientView.Scope.new()
	scope.realm = realm
	scope.seat = &"guest"
	scope.actors = {&"seen": true}
	scope.warnings = {&"cue": true}
	var frame := NativeSessionFrame.new()
	frame.kind = NativeSessionFrame.Kind.RELIABLE
	frame.payload = ReplicationMessage.pack(ReplicationMessage.Kind.VIEW,
		RecipientView.pack(scope, epoch, baseline, tick, 1, "0", {&"guest": &"living"}, actors,
			[_warning(&"cue", realm, 12.0, LARGE_ID + 25)], null))
	return frame


static func _wall(x: float) -> GuestMovement.Blocker:
	var wall := GuestMovement.Blocker.new()
	wall.first = RealmSweep.Point.new(x, -20.0)
	wall.last = RealmSweep.Point.new(x, 20.0)
	return wall


static func _circle(x: float, y: float, radius: float) -> GuestMovement.Blocker:
	var circle := GuestMovement.Blocker.new()
	circle.center = RealmSweep.Point.new(x, y)
	circle.radius = radius
	return circle


static func _actor(id: StringName, realm: StringName, x: float) -> RecipientView.Actor:
	var actor := RecipientView.Actor.new()
	actor.id = id
	actor.realm = realm
	actor.position = RealmSweep.Point.new(x, 0.0)
	return actor


static func _warning(id: StringName, realm: StringName, x: float, impact: int) -> RecipientView.Warning:
	var warning := RecipientView.Warning.new()
	warning.id = id
	warning.realm = realm
	warning.origin = RealmSweep.Point.new(x, 0.0)
	warning.end = RealmSweep.Point.new(x + 1.0, 0.0)
	warning.radius = 2.0
	warning.activation = LARGE_ID - 5
	warning.impact = impact
	return warning
