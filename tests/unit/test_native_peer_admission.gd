extends GutTest

const ADMISSION := NativeSessionFrame.Kind.ADMISSION
const RELIABLE := NativeSessionFrame.Kind.RELIABLE
const SEQUENCED := NativeSessionFrame.Kind.SEQUENCED
const INITIAL := NativeJoinChallenge.Purpose.INITIAL

var _host := "fixture-host".sha256_buffer()
var _run := "fixture-run".sha256_buffer()
var _key: CryptoKey
var _public_key: CryptoKey


## Pinned socket and codec behavior are also exercised by the two-process witness.
class EventLink extends NativeDtlsLink:
	var events: Array[NativeDtlsLink.Event] = []
	var closing := false
	var on_poll: Callable

	func pump() -> Array[NativeDtlsLink.Event]:
		if on_poll.is_valid():
			on_poll.call()
		var batch := events
		events = []
		return batch

	func request_close() -> void:
		closing = true


class ClockedHost extends NativeSessionHost:
	var clock: Array[int] = [100]

	func _now_msec() -> int:
		return clock[0]


class AckLink extends EventLink:
	var acknowledgements := 0

	func send(_peer: ENetPacketPeer, kind: NativeSessionFrame.Kind, generation: int, sequence: int,
			payload: PackedByteArray) -> Error:
		if kind != ADMISSION or generation != 2 or sequence != 3 or payload != NativeAdmissionMessage.acknowledge():
			return ERR_INVALID_DATA
		acknowledgements += 1
		return OK


func before_all() -> void:
	_key = Crypto.new().generate_rsa(2048)
	_public_key = CryptoKey.new()
	assert_eq(_public_key.load_from_string(_key.save_to_string(true), true), OK)


func test_host_expires_idle_admission_at_the_clock_after_polling() -> void:
	var authority := NativeAdmission.new(_host, _run, 2)
	var session := ClockedHost.new(authority, 2, 100)
	assert_true(session._driver.attach(1, 100, 200))
	var clock := session.clock
	var link := EventLink.new()
	session._link = link
	link.on_poll = func() -> void: clock[0] = 199
	var early := session.pump()
	assert_eq(early.rejected, 0)
	link.on_poll = func() -> void: clock[0] = 200
	var elapsed := session.pump()
	assert_eq(elapsed.rejected, 1)
	assert_true(elapsed.admitted.is_empty())
	assert_true(elapsed.commands.is_empty())
	assert_true(elapsed.lost_seats.is_empty())
	assert_eq(session.pump().rejected, 0)


func test_protected_dispatch_gates_commands_on_complete_admission_and_fences_duplicates() -> void:
	var authority := NativeAdmission.new(_host, _run, 2)
	var driver := NativePeerAdmission.new(authority, 2)
	assert_true(driver.attach(10, 0, 30))
	assert_true(driver.receive(10, _wire(RELIABLE, 1, PackedByteArray([1])), 1).disconnect)
	assert_false(authority.owns(10, 2, 1))
	assert_true(driver.attach(11, 1, 5))
	assert_eq(driver.expired(5), [11])
	var offered := authority.offer(1, _public_key, 0, 34)
	assert_true(driver.attach(12, 6, 20))
	var malformed := NativeAdmissionMessage.open_for(1, INITIAL, offered)
	malformed.append(0)
	assert_true(driver.receive(12, _wire(ADMISSION, 1, malformed), 7).disconnect)
	assert_true(driver.attach(13, 8, 20))
	assert_null(driver.authenticated_public_key(13))
	var opening := _wire(ADMISSION, 1, NativeAdmissionMessage.open_for(1, INITIAL, offered))
	var challenge := NativeAdmissionMessage.decode(driver.receive(13, opening, 9).reply)
	assert_eq(challenge.operation, NativeAdmissionMessage.Operation.CHALLENGE)
	var attempt := challenge.bytes.decode_s64(NativeJoinChallenge.ATTEMPT_OFFSET)
	var proof := NativeJoinChallenge.sign_challenge(challenge.bytes, INITIAL, 2, attempt, _host, _run, _key)
	var accepted := driver.receive(13, _wire(ADMISSION, 2, NativeAdmissionMessage.proof(proof)), 10)
	assert_eq(accepted.seat, 0)
	assert_eq(NativeAdmissionMessage.decode(accepted.reply).operation, NativeAdmissionMessage.Operation.ACCEPT)
	assert_null(driver.authenticated_public_key(13))
	var acknowledged := driver.receive(13, _wire(ADMISSION, 3, NativeAdmissionMessage.acknowledge()), 11)
	assert_eq(acknowledged.seat, 1)
	assert_eq(NativeAdmissionMessage.decode(acknowledged.reply).operation, NativeAdmissionMessage.Operation.READY)
	var peer_key := driver.authenticated_public_key(13)
	assert_not_null(peer_key)
	if peer_key != null:
		assert_true(peer_key.is_public_only())
		assert_eq(NativeJoinChallenge.key_fingerprint(peer_key), NativeJoinChallenge.key_fingerprint(_public_key))
		assert_ne(peer_key, _public_key)
		assert_ne(peer_key, driver.authenticated_public_key(13))
	assert_not_null(driver.receive(13, _wire(RELIABLE, 1, PackedByteArray([7])), 12).command)
	assert_null(driver.receive(13, _wire(RELIABLE, 1, PackedByteArray([7])), 13).command)
	assert_not_null(driver.receive(13, _wire(SEQUENCED, 2, PackedByteArray([8])), 14).command)
	assert_null(driver.receive(13, _wire(SEQUENCED, 1, PackedByteArray([8])), 15).command)
	var departure := driver.receive(13, _wire(ADMISSION, 4, NativeAdmissionMessage.leave()), 16)
	assert_true(departure.disconnect and departure.voluntary)
	assert_false(authority.owns(13, 2, 1))
	assert_false(driver.can_send(13))
	assert_null(driver.authenticated_public_key(13))


func test_duplicate_frames_count_against_only_the_sending_peer_window() -> void:
	var authority := NativeAdmission.new(_host, _run, 2)
	var driver := NativePeerAdmission.new(authority, 2, 4)
	assert_true(_admit(driver, authority, 10, 1))
	assert_true(_admit(driver, authority, 11, 2))
	var command := _wire(RELIABLE, 1, PackedByteArray([1]))
	assert_not_null(driver.receive(10, command, 20).command)
	assert_true(driver.receive(10, command, 21).disconnect)
	assert_false(authority.owns(10, 2, 1))
	assert_not_null(driver.receive(11, command, 21).command)
	var next := _wire(RELIABLE, 2, PackedByteArray([2]))
	assert_not_null(driver.receive(11, next, NativePeerAdmission.FRAME_WINDOW_MS).command)
	assert_true(authority.owns(11, 2, 2))


func test_guest_admission_validates_the_paired_context_and_waits_for_ready() -> void:
	var authority := NativeAdmission.new(_host, _run, 2)
	var driver := NativePeerAdmission.new(authority, 2)
	var invitation := authority.offer(1, _public_key, 0, 100)
	assert_null(NativeGuestAdmission.create(2, 1, INITIAL, _host, _run, invitation, _public_key))
	var guest := NativeGuestAdmission.create(2, 1, INITIAL, _host, _run, invitation, _key)
	assert_not_null(guest)
	if guest == null:
		return
	assert_true(guest.acknowledge().is_empty())
	assert_true(guest.leave().is_empty())
	assert_true(guest.proposed_credential().is_empty())
	assert_true(driver.attach(21, 0, 100))
	var challenge := driver.receive(21, _wire(ADMISSION, 1, guest.open()), 1)
	assert_false(challenge.disconnect)
	assert_true(guest.open().is_empty())
	assert_false(guest.receive(_wire(RELIABLE, 1, challenge.reply)))
	var differently_paired := NativeJoinChallenge.issue(INITIAL, 2, 1, _host, "another-run".sha256_buffer(), _public_key)
	assert_false(guest.receive(_wire(ADMISSION, 1, NativeAdmissionMessage.challenge(differently_paired))))
	var other_issuer := NativeJoinChallenge.issue(INITIAL, 2, 1, "other-pin".sha256_buffer(), _run, _public_key)
	assert_false(guest.receive(_wire(ADMISSION, 1, NativeAdmissionMessage.challenge(other_issuer))))
	assert_false(guest.receive(_wire(ADMISSION, 2, challenge.reply)))
	assert_true(guest.prove().is_empty())
	assert_true(guest.receive(_wire(ADMISSION, 1, challenge.reply)))
	var accepted := driver.receive(21, _wire(ADMISSION, 2, guest.prove()), 2)
	assert_false(accepted.disconnect)
	assert_false(driver.can_send(21))
	var proposed := NativeAdmissionMessage.decode(accepted.reply)
	assert_not_null(proposed)
	if proposed == null:
		return
	assert_false(guest.receive(_wire(ADMISSION, 2, NativeAdmissionMessage.accept(2, proposed.bytes))))
	assert_true(guest.receive(_wire(ADMISSION, 2, accepted.reply)))
	assert_true(guest.proposed_credential() == proposed.bytes)
	var detached := guest.proposed_credential()
	detached[0] ^= 1
	assert_true(guest.proposed_credential() == proposed.bytes)
	assert_false(guest.receive(_wire(ADMISSION, 3, NativeAdmissionMessage.ready())))
	var ready := driver.receive(21, _wire(ADMISSION, 3, guest.acknowledge()), 3)
	assert_eq(ready.seat, 1)
	assert_eq(guest.state, NativeGuestAdmission.State.WAIT_READY)
	var other_generation := NativeSessionFrame.read(NativeSessionFrame.pack(ADMISSION, 3, 3, ready.reply), 0)
	assert_false(guest.receive(other_generation))
	assert_true(guest.receive(_wire(ADMISSION, 3, ready.reply)))
	assert_eq(guest.state, NativeGuestAdmission.State.READY)
	assert_false(guest.receive(_wire(ADMISSION, 3, ready.reply)))
	var left := driver.receive(21, _wire(ADMISSION, 4, guest.leave()), 4)
	assert_true(left.voluntary)
	assert_eq(guest.state, NativeGuestAdmission.State.CLOSED)
	assert_true(guest.proposed_credential().is_empty())
	assert_true(guest.leave().is_empty())

	var reclaim := NativeJoinChallenge.Purpose.RECLAIM
	var replacement := NativeGuestAdmission.create(2, 1, reclaim, _host, _run, proposed.bytes, _key)
	assert_not_null(replacement)
	if replacement == null:
		return
	assert_true(driver.attach(22, 5, 100))
	challenge = driver.receive(22, _wire(ADMISSION, 1, replacement.open()), 6)
	assert_true(replacement.receive(_wire(ADMISSION, 1, challenge.reply)))
	accepted = driver.receive(22, _wire(ADMISSION, 2, replacement.prove()), 7)
	assert_true(replacement.receive(_wire(ADMISSION, 2, accepted.reply)))
	assert_true(replacement.proposed_credential() != proposed.bytes)
	assert_false(driver.can_send(22))
	ready = driver.receive(22, _wire(ADMISSION, 3, replacement.acknowledge()), 8)
	assert_true(replacement.receive(_wire(ADMISSION, 3, ready.reply)))
	assert_true(driver.can_send(22))
	assert_false(driver.can_send(21))


func test_guest_socket_loss_discards_earlier_frames_from_same_pump() -> void:
	var link := EventLink.new()
	var guest := NativeSessionGuest.new()
	guest._link = link
	guest._admission = NativeGuestAdmission.new()
	guest._admission._state = NativeGuestAdmission.State.READY
	guest._generation = 2
	var data := NativeDtlsLink.Event.new()
	data.kind = NativeDtlsLink.EventKind.FRAME
	data.frame = _wire(RELIABLE, 1, PackedByteArray([9]))
	link.events.append(data)
	assert_eq(guest.pump().frames, [data.frame])
	assert_false(guest.cancel_admission())
	var loss := NativeDtlsLink.Event.new()
	loss.kind = NativeDtlsLink.EventKind.DISCONNECT
	link.events.append_array([data, loss])
	var batch := guest.pump()
	assert_true(batch.failure and batch.ended and link.closing)
	assert_true(batch.frames.is_empty())
	assert_false(batch.proposal or batch.admitted or guest.ready())
	assert_eq(guest.send(RELIABLE, 2, PackedByteArray([1])), ERR_UNAUTHORIZED)
	assert_false(guest.pump().ended)


func test_guest_socket_deadline_withholds_rotation_and_drops_late_ready() -> void:
	var guest := NativeSessionGuest.new()
	var link := EventLink.new()
	guest._link = link
	guest._admission = NativeGuestAdmission.new()
	guest._admission._state = NativeGuestAdmission.State.ACCEPTED
	guest._admission._reclaim = _run.duplicate()
	guest._deadline = Time.get_ticks_msec() + 5000
	assert_eq(guest.proposed_credential(), _run)
	guest._deadline = Time.get_ticks_msec()
	assert_true(guest.proposed_credential().is_empty())
	assert_eq(guest.acknowledge(), ERR_TIMEOUT)
	assert_true(link.closing)
	assert_true(guest._admission.proposed_credential().is_empty())

	var waiting := NativeSessionGuest.new()
	waiting._admission = NativeGuestAdmission.new()
	waiting._admission._state = NativeGuestAdmission.State.WAIT_READY
	waiting._link = EventLink.new()
	waiting._generation = 2
	waiting._deadline = Time.get_ticks_msec()
	var late := NativeDtlsLink.Event.new()
	late.kind = NativeDtlsLink.EventKind.FRAME
	late.frame = _wire(ADMISSION, 3, NativeAdmissionMessage.ready())
	(waiting._link as EventLink).events.append(late)
	var batch := waiting.pump()
	assert_true(batch.ended and batch.failure)
	assert_false(batch.admitted or waiting.ready())


func test_guest_admission_refuses_ready_when_poll_crosses_its_deadline() -> void:
	for expires: bool in [false, true]:
		var guest := NativeSessionGuest.new()
		var link := EventLink.new()
		guest._link = link
		guest._admission = NativeGuestAdmission.new()
		guest._admission._state = NativeGuestAdmission.State.WAIT_READY
		guest._admission._generation = 2
		guest._generation = 2
		guest._deadline = Time.get_ticks_msec() + 5000
		if expires:
			link.on_poll = func() -> void: guest._deadline = Time.get_ticks_msec()
		var event := NativeDtlsLink.Event.new()
		event.kind = NativeDtlsLink.EventKind.FRAME
		event.frame = _wire(ADMISSION, 3, NativeAdmissionMessage.ready())
		link.events.append(event)
		var batch := guest.pump()
		link.on_poll = Callable()
		assert_eq(batch.admitted, not expires)
		assert_eq(guest.ready(), not expires)
		assert_eq(batch.failure and batch.ended and link.closing, expires)


func test_guest_ack_waits_for_exact_retention_and_refuses_a_parallel_ack() -> void:
	var link := AckLink.new()
	var guest := _accepted_guest(link)
	var refuse := func(_generation: int, _proposal: PackedByteArray) -> bool: return false
	assert_eq(await guest.acknowledge_after_retention(refuse), ERR_CANT_CREATE)
	assert_eq(link.acknowledgements, 0)
	assert_false(guest.ready())
	var retain := func(generation: int, proposal: PackedByteArray) -> bool:
		assert_eq(generation, 2)
		assert_true(proposal == _run)
		assert_eq(guest.acknowledge(), ERR_BUSY)
		assert_eq(await guest.acknowledge_after_retention(refuse), ERR_BUSY)
		await get_tree().process_frame
		return true
	assert_eq(await guest.acknowledge_after_retention(retain), OK)
	assert_eq(link.acknowledgements, 1)
	assert_false(guest.ready())
	assert_eq(guest._admission.state, NativeGuestAdmission.State.WAIT_READY)
	assert_eq(await guest.acknowledge_after_retention(retain), ERR_UNAUTHORIZED)


func test_guest_rechecks_expiry_and_closed_link_after_retention() -> void:
	for expired: bool in [true, false]:
		var link := AckLink.new()
		var guest := _accepted_guest(link)
		var retain := func(_generation: int, _proposal: PackedByteArray) -> bool:
			await get_tree().process_frame
			if expired:
				guest._deadline = Time.get_ticks_msec()
			else:
				assert_true(guest.cancel_admission())
			return true
		var expected := ERR_TIMEOUT if expired else ERR_UNAUTHORIZED
		assert_eq(await guest.acknowledge_after_retention(retain), expected)
		assert_eq(link.acknowledgements, 0)
		assert_true(link.closing)
		assert_false(guest.ready())


func _accepted_guest(link: AckLink) -> NativeSessionGuest:
	var guest := NativeSessionGuest.new()
	guest._link = link
	guest._admission = NativeGuestAdmission.new()
	guest._admission._state = NativeGuestAdmission.State.ACCEPTED
	guest._admission._reclaim = _run.duplicate()
	guest._generation = 2
	guest._deadline = Time.get_ticks_msec() + 5000
	return guest


func _admit(driver: NativePeerAdmission, authority: NativeAdmission, connection: int, seat: int) -> bool:
	if not driver.attach(connection, 0, 100):
		return false
	var offered := authority.offer(seat, _public_key, 0, 100)
	var opening := _wire(ADMISSION, 1, NativeAdmissionMessage.open_for(seat, INITIAL, offered))
	var challenge := NativeAdmissionMessage.decode(driver.receive(connection, opening, 1).reply)
	if challenge == null:
		return false
	var attempt := challenge.bytes.decode_s64(NativeJoinChallenge.ATTEMPT_OFFSET)
	var signed := NativeJoinChallenge.sign_challenge(challenge.bytes, INITIAL, 2, attempt, _host, _run, _key)
	if driver.receive(connection, _wire(ADMISSION, 2, NativeAdmissionMessage.proof(signed)), 2).disconnect:
		return false
	return driver.receive(connection, _wire(ADMISSION, 3, NativeAdmissionMessage.acknowledge()), 3).seat == seat


func _wire(kind: NativeSessionFrame.Kind, sequence: int, payload: PackedByteArray) -> NativeSessionFrame:
	return NativeSessionFrame.read(NativeSessionFrame.pack(kind, 2, sequence, payload), NativeSessionFrame.channel(kind))
