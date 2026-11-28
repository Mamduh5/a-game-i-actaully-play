class_name NativeGuestAdmission
extends RefCounted
## One admission on a DTLS link paired to the expected host. The connection
## owner decides when to acknowledge the proposal and fences play until READY.

enum State { CREATED, WAIT_CHALLENGE, PROOF_AVAILABLE, WAIT_ACCEPT, ACCEPTED, WAIT_READY, READY, CLOSED }

var state: State:
	get: return _state

var _state := State.CREATED
var _generation: int
var _seat: int
var _purpose: NativeJoinChallenge.Purpose
var _host: PackedByteArray
var _run: PackedByteArray
var _guest: CryptoKey
var _opening: PackedByteArray
var _proof: PackedByteArray
var _reclaim: PackedByteArray


static func create(generation: int, seat: int, purpose: NativeJoinChallenge.Purpose, host: PackedByteArray,
		run: PackedByteArray, credential: PackedByteArray, guest: CryptoKey) -> NativeGuestAdmission:
	var open := NativeAdmissionMessage.open_for(seat, purpose, credential)
	if (open.is_empty() or generation < 1 or host.size() != NativeJoinChallenge.DIGEST_SIZE
			or run.size() != NativeJoinChallenge.DIGEST_SIZE or guest == null or guest.is_public_only()
			or NativeJoinChallenge.key_fingerprint(guest).is_empty()):
		return null
	var admission := NativeGuestAdmission.new()
	admission._generation = generation
	admission._seat = seat
	admission._purpose = purpose
	admission._host = host.duplicate()
	admission._run = run.duplicate()
	admission._guest = guest
	admission._opening = open
	return admission


func open() -> PackedByteArray:
	if _state != State.CREATED or _opening.is_empty():
		return PackedByteArray()
	_state = State.WAIT_CHALLENGE
	var payload := _opening
	_opening = PackedByteArray()
	return payload


func receive(frame: NativeSessionFrame) -> bool:
	if frame == null or frame.kind != NativeSessionFrame.Kind.ADMISSION or frame.generation != _generation:
		return false
	var message := NativeAdmissionMessage.decode(frame.payload)
	if message == null:
		return false
	match _state:
		State.WAIT_CHALLENGE:
			if frame.sequence != 1 or message.operation != NativeAdmissionMessage.Operation.CHALLENGE:
				return false
			var attempt := message.bytes.decode_s64(NativeJoinChallenge.ATTEMPT_OFFSET)
			var signed := NativeJoinChallenge.sign_challenge(message.bytes, _purpose, _generation, attempt, _host, _run, _guest)
			_proof = NativeAdmissionMessage.proof(signed)
			if _proof.is_empty():
				return false
			_guest = null
			_state = State.PROOF_AVAILABLE
		State.WAIT_ACCEPT:
			if frame.sequence != 2 or message.operation != NativeAdmissionMessage.Operation.ACCEPT or message.seat != _seat:
				return false
			_reclaim = message.bytes
			_state = State.ACCEPTED
		State.WAIT_READY:
			if frame.sequence != 3 or message.operation != NativeAdmissionMessage.Operation.READY:
				return false
			_state = State.READY
		_:
			return false
	return true


func prove() -> PackedByteArray:
	if _state != State.PROOF_AVAILABLE:
		return PackedByteArray()
	_state = State.WAIT_ACCEPT
	var payload := _proof
	_proof = PackedByteArray()
	return payload


## A proposed credential is available before the connection owner acknowledges.
func proposed_credential() -> PackedByteArray:
	return _reclaim.duplicate()


func acknowledge() -> PackedByteArray:
	if _state != State.ACCEPTED:
		return PackedByteArray()
	_state = State.WAIT_READY
	return NativeAdmissionMessage.acknowledge()


func leave() -> PackedByteArray:
	if _state != State.READY:
		return PackedByteArray()
	close()
	return NativeAdmissionMessage.leave()


func close() -> void:
	_state = State.CLOSED
	_guest = null
	_opening.clear()
	_proof.clear()
	_reclaim.clear()
