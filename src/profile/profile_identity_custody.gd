class_name ProfileIdentityCustody
extends RefCounted
## One application owner for the original identity on an exclusive profile connection.
## The trusted local providers take bytes and a context and return bytes or empty.

const Commit := ProfileStore.CommitResult
const VERSION := 1
const TICKET_FILE := "local-identity.custody"
const MAX_PROTECTED_BYTES := 4096
const MAX_TICKET_BYTES := MAX_PROTECTED_BYTES + 512

var _profile: ProfileStore
var _profile_id: String
var _connection: int
var _root: String
var _protect: Callable
var _unprotect: Callable
var _busy := false


static func bind(profile: ProfileStore, protect: Callable, unprotect: Callable) -> ProfileIdentityCustody:
	if (profile == null or profile.open_connection_id() == 0 or not profile.open_directory().is_absolute_path()
			or not protect.is_valid() or not unprotect.is_valid()):
		return null
	var custody := ProfileIdentityCustody.new()
	custody._profile = profile
	custody._profile_id = profile.identity()
	custody._connection = profile.open_connection_id()
	custody._root = profile.open_directory()
	custody._protect = protect
	custody._unprotect = unprotect
	return custody


## Initialization is explicit. A held or previously selected identity cannot be replaced.
func open_identity(not_before: int, not_after: int, create_if_missing: bool) -> ProfileLocalIdentity:
	if _busy or not _owns_connection():
		return null
	_busy = true
	var result := await _resolve(not_before, not_after, create_if_missing)
	_busy = false
	return result


func _resolve(not_before: int, not_after: int, create_if_missing: bool) -> ProfileLocalIdentity:
	var receipt := _profile.lookup(ProfileIdentityFile.SELECTION_OPERATION)
	if (receipt.status not in [Commit.COMMITTED, Commit.MISSING]
			or (receipt.status == Commit.MISSING and not create_if_missing)):
		return null
	var directory := DirAccess.open(_root)
	if directory == null or directory.dir_exists(TICKET_FILE):
		return null
	var path := _root.path_join(TICKET_FILE)
	var ticket: Array
	if directory.file_exists(TICKET_FILE):
		ticket = _read_ticket(path)
	elif receipt.status == Commit.MISSING:
		ticket = await _publish_bootstrap(path, not_before, not_after)
	if ticket.is_empty():
		return null
	var key: Variant = await _unprotect.call(ticket[5], _context(ticket))
	if not key is PackedByteArray or key.size() != ProfileLocalIdentity.WRAPPING_KEY_BYTES:
		return null
	var identity: ProfileLocalIdentity
	if _owns_connection() and _read_ticket(path) == ticket:
		var confirmed := ProfileIdentityFile.select_published(_profile, _root, ticket[2], key, ticket[3],
			ticket[4].hex_decode())
		if confirmed.status in [Commit.COMMITTED, Commit.DUPLICATE]:
			identity = ProfileIdentityFile.reopen_selected(_profile, _root, key)
	key.fill(0)
	return identity


func _publish_bootstrap(path: String, not_before: int, not_after: int) -> Array:
	var identity := ProfileLocalIdentity.generate(_profile_id, not_before, not_after)
	if identity == null:
		return []
	var key := Crypto.new().generate_random_bytes(ProfileLocalIdentity.WRAPPING_KEY_BYTES)
	if key.size() != ProfileLocalIdentity.WRAPPING_KEY_BYTES:
		return []
	var image := identity.seal(key)
	var ticket := [VERSION, _profile_id, ProfileMutation.sha256(image),
		identity.signing_fingerprint(), identity.certificate_fingerprint().hex_encode()]
	var wrapped: Variant = await _protect.call(key.duplicate(), _context(ticket))
	if (not wrapped is PackedByteArray or wrapped.is_empty() or wrapped.size() > MAX_PROTECTED_BYTES
			or wrapped == key or not _owns_connection()):
		key.fill(0)
		return []
	var readback: Variant = await _unprotect.call(wrapped.duplicate(), _context(ticket))
	var verified: bool = readback is PackedByteArray and readback == key
	if readback is PackedByteArray:
		readback.fill(0)
	var published := ""
	if (verified and _owns_connection()
			and _profile.lookup(ProfileIdentityFile.SELECTION_OPERATION).status == Commit.MISSING
			and not FileAccess.file_exists(path) and not DirAccess.dir_exists_absolute(path)):
		published = ProfileIdentityFile.publish(_root, image, key, _profile_id, ticket[3], ticket[4].hex_decode())
	key.fill(0)
	if published != ticket[2]:
		return []
	ticket.append(wrapped)
	return ticket if _publish_ticket(path, ticket) else []


func _read_ticket(path: String) -> Array:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return []
	var length := file.get_length()
	if length <= 0 or length > MAX_TICKET_BYTES:
		return []
	var bytes := file.get_buffer(length)
	var ticket: Variant = bytes_to_var(bytes)
	if (bytes.size() != length or not ticket is Array or ticket.size() != 6
			or not ticket[0] is int or ticket[0] != VERSION or ticket[1] != _profile_id
			or not ticket[5] is PackedByteArray or ticket[5].is_empty() or ticket[5].size() > MAX_PROTECTED_BYTES):
		return []
	for index: int in range(2, 5):
		if not ticket[index] is String or not ProfileMutation.valid_digest(ticket[index]):
			return []
	return ticket if var_to_bytes(ticket) == bytes else []


func _publish_ticket(path: String, ticket: Array) -> bool:
	var nonce := Crypto.new().generate_random_bytes(16)
	if nonce.size() != 16:
		return false
	var staging := path + "." + nonce.hex_encode() + ".tmp"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_buffer(var_to_bytes(ticket))
	file.flush()
	var code := file.get_error()
	file.close()
	if (written and code == OK and _read_ticket(staging) == ticket
			and not FileAccess.file_exists(path) and not DirAccess.dir_exists_absolute(path)
			and DirAccess.rename_absolute(staging, path) == OK):
		return _read_ticket(path) == ticket
	DirAccess.remove_absolute(staging)
	return false


func _owns_connection() -> bool:
	return (_profile.open_connection_id() == _connection and _profile.identity() == _profile_id
		and _profile.open_directory() == _root)


static func _context(ticket: Array) -> PackedByteArray:
	return ProfileMutation.sha256(var_to_bytes(["AGIP/profile-custody/v1", ticket.slice(0, 5)])).hex_decode()
