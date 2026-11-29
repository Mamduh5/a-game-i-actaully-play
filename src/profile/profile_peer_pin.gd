class_name ProfilePeerPin
extends RefCounted
## Local public profile association. Trusted setup supplies both expected
## identities independently of discovery and the protected connection.

const VERSION := 1
const MAX_RECORD_BYTES := 4096


static func enroll(root: String, local_profile: String, local_fingerprint: String,
		peer_profile: String, peer_fingerprint: String, public_key: CryptoKey) -> Error:
	var scope := _scope(local_profile, local_fingerprint, peer_profile, peer_fingerprint)
	if (scope.is_empty() or not root.is_absolute_path() or public_key == null or not public_key.is_public_only()
			or ProfileGrant.fingerprint(public_key) != peer_fingerprint):
		return ERR_INVALID_DATA
	var path := _path(root, scope)
	if FileAccess.file_exists(path):
		return OK if _read(path, scope) != null else ERR_FILE_CORRUPT
	var record := _record(scope, public_key.save_to_string(true))
	if record.size() > MAX_RECORD_BYTES:
		return ERR_INVALID_DATA
	var nonce := Crypto.new().generate_random_bytes(16)
	if nonce.size() != 16:
		return ERR_CANT_CREATE
	var staging := path + "." + nonce.hex_encode() + ".tmp"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := file.store_buffer(record)
	file.flush()
	var code := file.get_error()
	file.close()
	if stored and code == OK:
		# Concurrent enrollment of the same verified scope has identical bytes.
		code = DirAccess.rename_absolute(staging, path)
		if code == OK:
			return OK
		if _read(path, scope) != null:
			code = OK
	elif code == OK:
		code = ERR_FILE_CANT_WRITE
	DirAccess.remove_absolute(staging)
	return code


static func reopen(root: String, local_profile: String, local_fingerprint: String,
		peer_profile: String, peer_fingerprint: String) -> CryptoKey:
	var scope := _scope(local_profile, local_fingerprint, peer_profile, peer_fingerprint)
	return null if scope.is_empty() or not root.is_absolute_path() else _read(_path(root, scope), scope)


static func _read(path: String, scope: Array[String]) -> CryptoKey:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var size := file.get_length()
	if size == 0 or size > MAX_RECORD_BYTES:
		return null
	var bytes := file.get_buffer(size)
	var json := JSON.new()
	if bytes.size() != size or json.parse(bytes.get_string_from_ascii()) != OK:
		return null
	var saved: Variant = json.data
	if not saved is Array or saved.size() != 3 or saved[0] != VERSION or saved[1] != scope or not saved[2] is String:
		return null
	var pem: String = saved[2]
	if pem.sha256_text() != scope[3]:
		return null
	var key := CryptoKey.new()
	if key.load_from_string(pem, true) != OK or not key.is_public_only():
		return null
	if ProfileGrant.fingerprint(key) != scope[3] or bytes != _record(scope, key.save_to_string(true)):
		return null
	return key


static func _scope(local_profile: String, local_fingerprint: String, peer_profile: String,
		peer_fingerprint: String) -> Array[String]:
	if (not ProfileStore.valid_identity(local_profile) or not ProfileStore.valid_identity(peer_profile)
			or not ProfileMutation.valid_digest(local_fingerprint) or not ProfileMutation.valid_digest(peer_fingerprint)
			or local_profile == peer_profile or local_fingerprint == peer_fingerprint):
		return []
	return [local_profile, local_fingerprint, peer_profile, peer_fingerprint]


static func _path(root: String, scope: Array[String]) -> String:
	return root.path_join(JSON.stringify(scope).sha256_text() + ".peer-pin")


static func _record(scope: Array[String], pem: String) -> PackedByteArray:
	return JSON.stringify([VERSION, scope, pem]).to_utf8_buffer()
