extends Node
## Disposable Windows profile proof. The child receives key bytes only over its pipe.

const PROFILE := "wp23-windows-custody"
const PROTECTED_FILE := "wrapping-key.dpapi"
@onready var _windows_provider := ProfileWindowsProtection.new(get_tree())


func _ready() -> void:
	_exercise.call_deferred()


func _exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["create", "reopen"] or not DirAccess.dir_exists_absolute(args[1]):
		get_tree().quit(2)
		return
	var folder: String = args[1]
	var profile := ProfileStore.new()
	if profile.open(PROFILE, folder) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(2)
		return
	var results: Dictionary
	if args[0] == "create":
		results = await _create(profile, folder)
	else:
		results = await _reopen(profile, folder)
	var closed := profile.close()
	var passed := not results.is_empty() and closed
	print("WP23_WINDOWS_CUSTODY ", JSON.stringify({"passed": passed, "arm": args[0], "facts": results}))
	get_tree().quit(0 if passed else 1)


func _create(profile: ProfileStore, folder: String) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var identity := ProfileLocalIdentity.generate(PROFILE, now - 60, now + 86400)
	if identity == null:
		return {}
	var key := Crypto.new().generate_random_bytes(ProfileLocalIdentity.WRAPPING_KEY_BYTES)
	var protected := await _provider("protect", PROFILE, key)
	var cipher: PackedByteArray = protected.get("bytes", PackedByteArray())
	if cipher.is_empty() or cipher == key:
		return {}
	var file := FileAccess.open(folder.path_join(PROTECTED_FILE), FileAccess.WRITE)
	if file == null or not file.store_buffer(cipher):
		return {}
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		return {}
	var receipt := ProfileIdentityFile.select_for_profile(profile, folder, identity.seal(key), key,
		identity.signing_fingerprint(), identity.certificate_fingerprint())
	key.fill(0)
	if receipt.status != ProfileStore.CommitResult.COMMITTED:
		return {}
	return _facts(identity, receipt.generation, cipher.size())


func _reopen(profile: ProfileStore, folder: String) -> Dictionary:
	var cipher := FileAccess.get_file_as_bytes(folder.path_join(PROTECTED_FILE))
	if cipher.is_empty() or cipher.size() > ProfileWindowsProtection.MAX_PROTECTED_BYTES:
		return {}
	var revealed := await _provider("unprotect", PROFILE, cipher)
	var key: PackedByteArray = revealed.get("bytes", PackedByteArray())
	if key.size() != ProfileLocalIdentity.WRAPPING_KEY_BYTES:
		return {}
	var identity := ProfileIdentityFile.reopen_selected(profile, folder, key)
	key.fill(0)
	if identity == null:
		return {}
	var wrong := await _provider("unprotect", "different-profile", cipher)
	if wrong != {"code": 5}:
		return {}
	var corrupt := cipher.duplicate()
	corrupt[corrupt.size() - 1] ^= 1
	var altered := await _provider("unprotect", PROFILE, corrupt)
	if altered != {"code": 5}:
		return {}
	var facts := _facts(identity, profile.checkpoint()["generation"], cipher.size())
	facts["wrong_profile_refused"] = true
	facts["altered_ciphertext_refused"] = true
	return facts


static func _facts(identity: ProfileLocalIdentity, generation: int, protected_bytes: int) -> Dictionary:
	return {"signer": identity.signing_fingerprint(), "certificate": identity.certificate_fingerprint().hex_encode(),
		"generation": generation, "protected_bytes": protected_bytes}


func _provider(mode: String, label: String, bytes: PackedByteArray) -> Dictionary:
	var context := ("AGIP/WP23 custody witness/v1/" + label).sha256_buffer()
	return await _provider_with_context(mode, context, bytes)


func _provider_with_context(mode: String, context: PackedByteArray, bytes: PackedByteArray) -> Dictionary:
	return await _windows_provider._request(mode, context, bytes)
