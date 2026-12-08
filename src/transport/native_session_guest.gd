class_name NativeSessionGuest
extends RefCounted
## Owns one pinned guest socket and its admission state. Pump through teardown.

class Batch:
	var proposal := false
	var admitted := false
	var frames: Array[NativeSessionFrame] = []
	var ended := false
	var failure := false

var _link := NativeDtlsLink.new()
var _admission: NativeGuestAdmission
var _peer: ENetPacketPeer
var _host_certificate: PackedByteArray
var _generation: int
var _timeout: int
var _deadline: int
var _leaving := false
var _ended := false
var _retention_pending := false
var _previous_generation: int


func dial(address: String, port: int, pin: NativeHostPin, generation: int, run: PackedByteArray,
		seat: int, purpose: NativeJoinChallenge.Purpose, credential: PackedByteArray, key: CryptoKey,
		timeout_ms: int) -> Error:
	if _admission != null or _ended:
		return ERR_ALREADY_IN_USE
	var now := Time.get_ticks_msec()
	if pin == null or timeout_ms <= 0 or timeout_ms > NativeSessionHost.MAX_CONNECTION_ID - now:
		return ERR_INVALID_PARAMETER
	var admission := NativeGuestAdmission.create(generation, seat, purpose, pin.issuer, run, credential, key)
	if admission == null:
		return ERR_INVALID_PARAMETER
	var result := _link.dial(address, port, pin.name, pin.certificate())
	if result == OK:
		_admission = admission
		_host_certificate = pin.issuer
		_generation = generation
		_timeout = timeout_ms
		_deadline = now + timeout_ms
	return result


func ready() -> bool:
	return not _ended and not _leaving and _admission != null and _admission.state == NativeGuestAdmission.State.READY


func admitted_to(certificate: PackedByteArray) -> bool:
	return ready() and not _host_certificate.is_empty() and _host_certificate == certificate


func controls_frame(frame: NativeSessionFrame) -> bool:
	return ready() and frame != null and frame.generation == _generation


func proposed_credential() -> PackedByteArray:
	if (_ended or _admission == null or _admission.state != NativeGuestAdmission.State.ACCEPTED
			or Time.get_ticks_msec() >= _deadline):
		return PackedByteArray()
	return _admission.proposed_credential()


## The connection owner calls this after retaining the proposed reclaim credential.
func acknowledge() -> Error:
	var status := _acknowledgement_status()
	if status != OK:
		return status
	return _send_admission(3, _admission.acknowledge())


## The application supplies the retention owner for this profile, host, run and seat.
func acknowledge_after_retention(retain: Callable) -> Error:
	if not retain.is_valid():
		return ERR_INVALID_PARAMETER
	var status := _acknowledgement_status()
	if status != OK:
		return status
	var proposed := proposed_credential()
	if proposed.size() != NativeJoinChallenge.DIGEST_SIZE:
		return ERR_UNAUTHORIZED
	_retention_pending = true
	var retained: Variant = await retain.call(_generation, proposed.duplicate())
	_retention_pending = false
	status = _acknowledgement_status()
	var current := proposed_credential()
	var same := current == proposed
	current.fill(0)
	proposed.fill(0)
	if status != OK:
		return status
	if not same:
		return ERR_UNAUTHORIZED
	if not retained is bool or not retained:
		return ERR_CANT_CREATE
	return acknowledge()


func _acknowledgement_status() -> Error:
	if _retention_pending:
		return ERR_BUSY
	if _ended or _admission == null or _admission.state != NativeGuestAdmission.State.ACCEPTED:
		return ERR_UNAUTHORIZED
	if Time.get_ticks_msec() >= _deadline:
		_abort()
		return ERR_TIMEOUT
	return OK


func advance_recovery_generation(next: int, retain: Callable) -> bool:
	if (not ready() or _retention_pending or not retain.is_valid()
			or _generation == Quantity.INT_MAX or next != _generation + 1):
		return false
	var current := _generation
	var credential := _admission.proposed_credential()
	if credential.size() != NativeJoinChallenge.DIGEST_SIZE:
		return false
	_retention_pending = true
	var retained: Variant = await retain.call(next, credential)
	credential.fill(0)
	_retention_pending = false
	if not retained is bool or not retained or not ready() or _generation != current:
		return false
	_previous_generation = current
	_generation = next
	_admission._generation = next
	return true


func send(kind: NativeSessionFrame.Kind, sequence: int, payload: PackedByteArray) -> Error:
	if not ready() or kind == NativeSessionFrame.Kind.ADMISSION:
		return ERR_UNAUTHORIZED
	return _link.send(_peer, kind, _generation, sequence, payload)


func leave() -> Error:
	if not ready():
		return ERR_UNAUTHORIZED
	var result := _send_admission(4, _admission.leave())
	if result == OK:
		_leaving = true
		var now := Time.get_ticks_msec()
		_deadline = now + mini(_timeout, NativeSessionHost.MAX_CONNECTION_ID - now)
	return result


## Cancel an unfinished handshake. Admitted guests depart through leave().
func cancel_admission() -> bool:
	if _admission == null or _ended or ready() or _leaving:
		return false
	_abort()
	return true


func _abort() -> void:
	_ended = true
	_peer = null
	if _admission != null:
		_admission.close()
	_link.request_close()


func is_open() -> bool:
	return _link.is_open()


func pump() -> Batch:
	var batch := Batch.new()
	if _admission == null:
		return batch
	_expire_wait(batch)
	var events := _link.pump()
	_expire_wait(batch)
	for event: NativeDtlsLink.Event in events:
		if _ended:
			continue
		match event.kind:
			NativeDtlsLink.EventKind.CONNECT:
				_peer = event.peer
				if _send_admission(1, _admission.open()) != OK:
					_end_batch(batch, true)
			NativeDtlsLink.EventKind.FRAME:
				if _leaving:
					continue
				if event.peer != _peer or not _receive(event.frame, batch):
					_end_batch(batch, true)
			NativeDtlsLink.EventKind.DISCONNECT:
				_end_batch(batch, not _leaving)
			_:
				_end_batch(batch, true)
	return batch


func _expire_wait(batch: Batch) -> void:
	if not _ended and not ready() and Time.get_ticks_msec() >= _deadline:
		_end_batch(batch, true)


func _receive(frame: NativeSessionFrame, batch: Batch) -> bool:
	if frame != null and ready() and frame.generation == _previous_generation:
		return true
	if frame == null or frame.generation != _generation:
		return false
	if frame.kind != NativeSessionFrame.Kind.ADMISSION:
		if not ready():
			return false
		batch.frames.append(frame)
		return true
	if not _admission.receive(frame):
		return false
	match _admission.state:
		NativeGuestAdmission.State.PROOF_AVAILABLE:
			return _send_admission(2, _admission.prove()) == OK
		NativeGuestAdmission.State.ACCEPTED:
			batch.proposal = true
		NativeGuestAdmission.State.READY:
			if Time.get_ticks_msec() >= _deadline:
				return false
			batch.admitted = true
	return true


func _send_admission(sequence: int, payload: PackedByteArray) -> Error:
	var result := _link.send(_peer, NativeSessionFrame.Kind.ADMISSION, _generation, sequence, payload)
	if result != OK:
		_abort()
	return result


func _end_batch(batch: Batch, failed: bool) -> void:
	_abort()
	batch.frames.clear()
	batch.proposal = false
	batch.admitted = false
	batch.ended = true
	batch.failure = failed
