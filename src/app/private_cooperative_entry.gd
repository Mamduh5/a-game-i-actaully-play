class_name PrivateCooperativeEntry
extends RefCounted
## Owns one entry attempt for an exclusive local profile and an explicitly paired peer.

const GUEST_SEAT := 1
const INVITATION_MSEC := 120000
const ADMISSION_MSEC := 7000
const RETENTION_RETRY_MSEC := 250

var run: PackedByteArray:
	get: return _run.duplicate()
var generation: int:
	get: return _generation
var guest_connection: int:
	get: return _guest_connection if ready() else 0

var _profile: ProfileStore
var _profile_connection: int
var _local_signer: String
var _peer_fingerprint: String
var _host: NativeSessionHost
var _guest: NativeSessionGuest
var _run: PackedByteArray
var _generation: int
var _address: String
var _port: int
var _invitation: NativeSessionInvitation
var _invitation_expires: int
var _guest_connection: int
var _parked_guest_verifier: PackedByteArray
var _protection: ProfileWindowsProtection
var _custody: ProfileGuestReclaim
var _retaining := false
var _redialing := false
var _retry_at: int
var _closing := false


static func host(profile: ProfileStore, local: ProfileLocalIdentity, fingerprint: String,
		address: String, port: int, run_value: PackedByteArray, generation_value: int) -> PrivateCooperativeEntry:
	var pair := ProfilePeerPairing.reopen(profile, local, fingerprint)
	if pair == null:
		return null
	var issuer := local.certificate_fingerprint()
	var admission := NativeAdmission.new(issuer, run_value, generation_value)
	var now := Time.get_ticks_msec()
	var expiry := now + INVITATION_MSEC
	var secret := admission.offer(GUEST_SEAT, pair.public_key, now, expiry)
	var offer := NativeSessionInvitation.create(address, port, generation_value, GUEST_SEAT, run_value,
		issuer, NativeJoinChallenge.key_fingerprint(pair.public_key), secret)
	secret.fill(0)
	if offer == null:
		return null
	var socket := NativeSessionHost.new(admission, generation_value, ADMISSION_MSEC)
	if socket.listen(offer.address, offer.port, local.signing_key(), local.certificate()) != OK:
		offer.clear_credential()
		return null
	var entry := _bound(profile, local, pair, offer)
	entry._host = socket
	entry._invitation = offer
	entry._invitation_expires = expiry
	return entry


static func reopen_host(profile: ProfileStore, local: ProfileLocalIdentity,
		room: SharedStarterOpening.ParkedRoom) -> PrivateCooperativeEntry:
	if (room == null or room.pairing == null or room._profile != profile or local == null
			or local.certificate_fingerprint() != room.admission._host or not room._current()):
		return null
	var run_value := String(room._run).trim_prefix(SharedStarterOpening.RUN_PREFIX).hex_decode()
	var socket := NativeSessionHost.new(room.admission, room._generation, ADMISSION_MSEC)
	if socket.listen(room.address, room.port, local.signing_key(), local.certificate(), room.confirm_reclaim) != OK:
		return null
	var entry := _bound_endpoint(profile, local, room.pairing, room.address, room.port, run_value, room._generation)
	entry._host = socket
	return entry


static func join(profile: ProfileStore, local: ProfileLocalIdentity, fingerprint: String,
		invitation: String, tree: SceneTree) -> PrivateCooperativeEntry:
	var pair := ProfilePeerPairing.reopen(profile, local, fingerprint)
	if pair == null or tree == null or not ProfileWindowsProtection.available():
		return null
	var pin := pair.host_pin
	var offer := NativeSessionInvitation.read_text(invitation, pin.issuer, local.signing_fingerprint().hex_decode())
	if offer == null:
		return null
	if offer.seat != GUEST_SEAT:
		offer.clear_credential()
		return null
	var entry := _bound(profile, local, pair, offer)
	entry._protection = ProfileWindowsProtection.new(tree)
	entry._custody = ProfileGuestReclaim.bind(profile, local.signing_fingerprint(), pin.issuer, offer.run,
		offer.seat, entry._protection.protect, entry._protection.unprotect)
	if entry._custody == null:
		offer.clear_credential()
		return null
	var socket := NativeSessionGuest.new()
	var credential := offer.credential_bytes()
	var opened := socket.dial(offer.address, offer.port, pin, offer.generation, offer.run, offer.seat,
		NativeJoinChallenge.Purpose.INITIAL, credential, local.signing_key(), ADMISSION_MSEC)
	credential.fill(0)
	offer.clear_credential()
	if opened != OK:
		return null
	entry._guest = socket
	return entry


func invitation_text() -> String:
	if (_closing or not _owns_profile() or _invitation == null or Time.get_ticks_msec() >= _invitation_expires):
		return ""
	return _invitation.to_text()


func poll_host() -> NativeSessionHost.Batch:
	if _host == null:
		return null
	if not _owns_profile():
		close()
	var batch := _host.pump()
	if not batch.admitted.is_empty() and not _closing:
		_guest_connection = batch.admitted[0]
		if _invitation != null:
			_invitation.clear_credential()
	return batch


func poll_guest() -> NativeSessionGuest.Batch:
	if _guest == null:
		return null
	if not _owns_profile():
		close()
	var batch := _guest.pump()
	if not _closing and not _retaining and not batch.ended and Time.get_ticks_msec() >= _retry_at:
		var proposed := _guest.proposed_credential()
		if not proposed.is_empty():
			proposed.fill(0)
			_acknowledge_proposal()
	return batch


func ready() -> bool:
	if _closing or not _owns_profile():
		return false
	return (_host.controls(_guest_connection) if _host != null else _guest != null and _guest.ready())


func advance_guest_recovery_generation(next: int) -> bool:
	var socket := _guest
	if socket == null or not ready() or not await socket.advance_recovery_generation(next, _retain):
		return false
	if socket != _guest or not ready():
		return false
	_generation = next
	return true


func follow_host_recovery_generation(next: int) -> bool:
	if (_host == null or not ready() or _generation == Quantity.INT_MAX
			or next != _generation + 1 or _host._generation != next):
		return false
	_generation = next
	return true


func owns_profile(profile: ProfileStore) -> bool:
	return profile == _profile and _owns_profile()


func owns_pairing(profile: ProfileStore, local: ProfileLocalIdentity, fingerprint: String) -> bool:
	return (owns_profile(profile) and local != null and local.signing_fingerprint() == _local_signer
		and fingerprint == _peer_fingerprint)


func host_socket() -> NativeSessionHost:
	return _host if ready() else null


func guest_socket() -> NativeSessionGuest:
	return _guest if ready() else null


func drop_guest_link() -> void:
	if _host != null:
		_host.disconnect_peer(_guest_connection)
		_guest_connection = 0


func park_host_link() -> void:
	if _host != null:
		_parked_guest_verifier = _host.park_link(GUEST_SEAT)
		_guest_connection = 0


func parked_guest_verifier() -> PackedByteArray:
	return _parked_guest_verifier.duplicate() if _owns_profile() and not _closing else PackedByteArray()


func parked_host_endpoint() -> Array:
	return [_address, _port] if _owns_profile() and not _closing and not _parked_guest_verifier.is_empty() else []


func retry_host_link(local: ProfileLocalIdentity, before_reclaim: Callable) -> bool:
	if (_closing or _host == null or _host.is_open() or local == null
			or not before_reclaim.is_valid() or not owns_pairing(_profile, local, _peer_fingerprint)):
		return false
	return _host.listen(_address, _port, local.signing_key(), local.certificate(), before_reclaim) == OK


func retry_guest_link(local: ProfileLocalIdentity) -> bool:
	if (_closing or _host != null or _guest == null or _guest.is_open() or _redialing or _retaining
			or not owns_pairing(_profile, local, _peer_fingerprint)):
		return false
	var pair := ProfilePeerPairing.reopen(_profile, local, _peer_fingerprint)
	if pair == null:
		return false
	_redialing = true
	var token := await _custody.reopen()
	_redialing = false
	if token == null:
		return false
	var opened := false
	if not _closing and _owns_profile() and token.generation == _generation:
		var socket := NativeSessionGuest.new()
		opened = socket.dial(_address, _port, pair.host_pin, _generation, _run, GUEST_SEAT,
			NativeJoinChallenge.Purpose.RECLAIM, token.bytes, local.signing_key(), ADMISSION_MSEC) == OK
		if opened:
			_guest = socket
			_retry_at = 0
	token.bytes.fill(0)
	return opened


func is_open() -> bool:
	return _host.is_open() if _host != null else _guest != null and _guest.is_open()


func close() -> void:
	if _closing:
		return
	_closing = true
	if _invitation != null:
		_invitation.clear_credential()
	if _protection != null:
		_protection.cancel()
	if _host != null:
		_host.request_close()
	elif _guest != null:
		if _guest.ready():
			_guest.leave()
		else:
			_guest.cancel_admission()


func _acknowledge_proposal() -> void:
	_retaining = true
	var result := await _guest.acknowledge_after_retention(_retain)
	_retaining = false
	if result != OK:
		_retry_at = Time.get_ticks_msec() + RETENTION_RETRY_MSEC


func _retain(native_generation: int, credential: PackedByteArray) -> bool:
	if _closing or not _owns_profile():
		return false
	var stored := await _custody.retain(native_generation, credential)
	credential.fill(0)
	return stored and not _closing and _owns_profile()


func _owns_profile() -> bool:
	return _profile.open_connection_id() == _profile_connection


static func _bound(profile: ProfileStore, local: ProfileLocalIdentity, pair: ProfilePeerPairing,
		offer: NativeSessionInvitation) -> PrivateCooperativeEntry:
	return _bound_endpoint(profile, local, pair, offer.address, offer.port, offer.run, offer.generation)


static func _bound_endpoint(profile: ProfileStore, local: ProfileLocalIdentity, pair: ProfilePeerPairing,
		address: String, port: int, run_value: PackedByteArray, generation_value: int) -> PrivateCooperativeEntry:
	var entry := PrivateCooperativeEntry.new()
	entry._profile = profile
	entry._profile_connection = profile.open_connection_id()
	entry._local_signer = local.signing_fingerprint()
	entry._peer_fingerprint = pair.card_fingerprint
	entry._run = run_value
	entry._generation = generation_value
	entry._address = address
	entry._port = port
	return entry
