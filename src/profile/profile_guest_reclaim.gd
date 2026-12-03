class_name ProfileGuestReclaim
extends RefCounted
## Durable local custody of a guest's accepted reclaim credential.
## The connection owner supplies the already authenticated admission context.

const VERSION := "native-guest-reclaim-v1"
const PREFIX := "guest-reclaim/"
const CREDENTIAL_BYTES := NativeJoinChallenge.DIGEST_SIZE
const Commit := ProfileStore.CommitResult

class Token:
	var generation: int
	var bytes: PackedByteArray

var _profile: ProfileStore
var _connection: int
var _profile_id: String
var _record: String
var _protect: Callable
var _unprotect: Callable
var _pending_operation: String
var _busy := false


static func bind(profile: ProfileStore, local_signer: String, host: PackedByteArray,
		run: PackedByteArray, seat: int, protect: Callable, unprotect: Callable) -> ProfileGuestReclaim:
	if (profile == null or profile.open_connection_id() == 0 or not ProfileMutation.valid_digest(local_signer)
			or host.size() != CREDENTIAL_BYTES or run.size() != CREDENTIAL_BYTES
			or seat < 1 or seat > NativeAdmission.MAX_GUESTS or not protect.is_valid() or not unprotect.is_valid()):
		return null
	var owner := ProfileGuestReclaim.new()
	owner._profile = profile
	owner._connection = profile.open_connection_id()
	owner._profile_id = profile.identity()
	owner._record = PREFIX + ProfileMutation.sha256(
		var_to_bytes([VERSION, owner._profile_id, local_signer, host, run, seat]))
	owner._protect = protect
	owner._unprotect = unprotect
	return owner


## Acknowledge the live proposal only after true and only while that proposal is still current.
func retain(generation: int, credential: PackedByteArray) -> bool:
	if generation <= 0 or credential.size() != CREDENTIAL_BYTES or not _available():
		return false
	_busy = true
	var bytes := credential.duplicate()
	var retained := await _retain(generation, bytes)
	bytes.fill(0)
	_busy = false
	return retained


func reopen() -> Token:
	if not _available():
		return null
	var saved := _profile.verified_frontier(_record)
	if saved.is_empty():
		return null
	_busy = true
	var bytes := await _read(saved)
	_busy = false
	if not _unchanged(saved) or bytes.size() != CREDENTIAL_BYTES:
		bytes.fill(0)
		return null
	var token := Token.new()
	token.generation = saved["epoch"]
	token.bytes = bytes
	return token


func _retain(generation: int, credential: PackedByteArray) -> bool:
	var prior := _profile.frontier(_record)
	if not prior.is_empty():
		if prior["epoch"] > generation or _profile.verified_frontier(_record) != prior:
			return false
		var previous := await _read(prior)
		var readable := previous.size() == CREDENTIAL_BYTES
		var identical: bool = previous == credential and prior["epoch"] == generation
		previous.fill(0)
		if not readable or not _unchanged(prior):
			return false
		if identical:
			return true
	var sequence: int = prior.get("tick", 0) + 1
	if sequence > RunAuthority.MAX_TICK:
		return false
	var context := _context(generation, sequence)
	var wrapped: Variant = await _protect.call(credential.duplicate(), context)
	if (not wrapped is PackedByteArray or not _valid_wrapped(wrapped)
			or wrapped == credential or not _unchanged(prior)):
		return false
	var readback: Variant = await _unprotect.call(wrapped.duplicate(), context)
	var verified: bool = readback is PackedByteArray and readback == credential
	if readback is PackedByteArray:
		readback.fill(0)
	if not verified or not _unchanged(prior):
		return false
	var mutation := ProfileMutation.new()
	mutation.id = "%s/%d/%d" % [_record, generation, sequence]
	mutation.rules = VERSION
	mutation.catalog = VERSION
	mutation.frontier = ProfileMutation.Frontier.new()
	mutation.frontier.run = _record
	mutation.frontier.epoch = generation
	mutation.frontier.tick = sequence
	mutation.frontier.image = wrapped
	var receipt := _profile.commit_confirmed(mutation)
	if receipt.status == Commit.UNKNOWN:
		_pending_operation = mutation.id
	if receipt.status not in [Commit.COMMITTED, Commit.DUPLICATE]:
		return false
	var saved := _profile.verified_frontier(_record)
	return (saved.get("operation") == mutation.id and saved.get("epoch") == generation
		and saved.get("tick") == sequence and saved.get("image") == wrapped)


func _read(saved: Dictionary) -> PackedByteArray:
	var wrapped: PackedByteArray = saved["image"]
	if not _valid_wrapped(wrapped):
		return PackedByteArray()
	var bytes: Variant = await _unprotect.call(wrapped.duplicate(), _context(saved["epoch"], saved["tick"]))
	if not bytes is PackedByteArray:
		return PackedByteArray()
	if bytes.size() == CREDENTIAL_BYTES:
		return bytes
	bytes.fill(0)
	return PackedByteArray()


func _available() -> bool:
	if _busy or not _owns_connection():
		return false
	if not _pending_operation.is_empty():
		var receipt := _profile.lookup(_pending_operation)
		if receipt.status not in [Commit.COMMITTED, Commit.MISSING]:
			return false
		_pending_operation = ""
	return not _profile.checkpoint().is_empty()


func _owns_connection() -> bool:
	return _profile.open_connection_id() == _connection and _profile.identity() == _profile_id


func _unchanged(previous: Dictionary) -> bool:
	return _owns_connection() and not _profile.checkpoint().is_empty() and _profile.frontier(_record) == previous


func _context(generation: int, sequence: int) -> PackedByteArray:
	return ProfileMutation.sha256(var_to_bytes([VERSION, _record, generation, sequence])).hex_decode()


static func _valid_wrapped(bytes: PackedByteArray) -> bool:
	return not bytes.is_empty() and bytes.size() <= ProfileIdentityCustody.MAX_PROTECTED_BYTES
