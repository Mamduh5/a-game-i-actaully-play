extends "res://dev/fixtures/wp23_windows_custody_probe.gd"
## Exercise the application owner with the disposable Windows pipe provider.

const Commit := ProfileStore.CommitResult
const ARMS := ["refused-commit", "lost-ack", "resume", "reopen", "unavailable"]

class FaultStore extends ProfileStore:
	var arm: String
	var hide_receipt := false

	func _commit_io() -> bool:
		match arm:
			"refused-commit": return false
			"lost-ack":
				super._commit_io()
				hide_receipt = true
				return false
		return super._commit_io()

	func lookup(operation: String) -> ProfileStore.Receipt:
		if hide_receipt and operation == ProfileIdentityFile.SELECTION_OPERATION:
			var held := ProfileStore.Receipt.new()
			held.status = Commit.UNKNOWN
			held.id = operation
			return held
		return super.lookup(operation)


func _exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ARMS or not DirAccess.dir_exists_absolute(args[1]):
		get_tree().quit(2)
		return
	var arm: String = args[0]
	var profile := FaultStore.new()
	profile.arm = arm
	if profile.open(PROFILE, args[1]) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(2)
		return
	var protector := _unavailable if arm == "unavailable" else _bind_provider.bind("protect")
	var custody := ProfileIdentityCustody.bind(profile, protector, _bind_provider.bind("unprotect"))
	var now := int(Time.get_unix_time_from_system())
	var identity := await custody.open_identity(now - 60, now + 86400, arm != "reopen")
	var ticket := profile.open_directory().path_join(ProfileIdentityCustody.TICKET_FILE)
	var bytes := FileAccess.get_file_as_bytes(ticket) if FileAccess.file_exists(ticket) else PackedByteArray()
	var selected := profile.lookup(ProfileIdentityFile.SELECTION_OPERATION)
	var result := {"ready": identity != null, "selection": Commit.keys()[selected.status],
		"generation": profile.checkpoint().get("generation", -1), "ticket": ProfileMutation.sha256(bytes) if not bytes.is_empty() else ""}
	var signed := false
	if identity != null:
		var pair := identity.signing_key()
		var message := "WP23 local signer custody probe v1".sha256_buffer()
		var crypto := Crypto.new()
		var signature := crypto.sign(HashingContext.HASH_SHA256, message, pair)
		signed = not signature.is_empty() and crypto.verify(HashingContext.HASH_SHA256, message, signature, pair)
		result["signer"] = identity.signing_fingerprint()
		result["certificate"] = identity.certificate_fingerprint().hex_encode()
	result["signed"] = signed
	var closed := profile.close()
	print("WP23_APPLICATION_CUSTODY ", JSON.stringify({"arm": arm, "closed": closed, "facts": result}))
	get_tree().quit(0 if closed else 1)


func _bind_provider(bytes: PackedByteArray, context: PackedByteArray, mode: String) -> PackedByteArray:
	var reply := await _provider_with_context(mode, context, bytes)
	return reply.get("bytes", PackedByteArray())


static func _unavailable(_bytes: PackedByteArray, _context: PackedByteArray) -> PackedByteArray:
	return PackedByteArray()
