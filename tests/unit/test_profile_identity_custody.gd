extends GutTest

const FROM := 1577836800
const UNTIL := 2051222400
const COMMIT := ProfileStore.CommitResult
const TICKET := ProfileIdentityCustody.TICKET_FILE

class ControlledCommit extends ProfileStore:
	var persist := false
	var hide_receipt := false

	func _commit_io() -> bool:
		if persist:
			super._commit_io()
			hide_receipt = true
		return false

	func lookup(operation: String) -> ProfileStore.Receipt:
		if hide_receipt and operation == ProfileIdentityFile.SELECTION_OPERATION:
			var held := ProfileStore.Receipt.new()
			held.status = COMMIT.UNKNOWN
			held.id = operation
			return held
		return super.lookup(operation)


class ControlledProvider extends RefCounted:
	var protected_count := 0
	var on_protect: Callable
	var on_unprotect: Callable
	var refuse := false

	# Reversible fixture only. The native witness supplies the real OS provider.
	func protect(key: PackedByteArray, context: PackedByteArray) -> PackedByteArray:
		protected_count += 1
		if on_protect.is_valid():
			on_protect.call()
		if refuse:
			return PackedByteArray()
		var held := key.duplicate()
		held.reverse()
		return var_to_bytes([context, held])

	func unprotect(protected: PackedByteArray, context: PackedByteArray) -> PackedByteArray:
		if on_unprotect.is_valid():
			on_unprotect.call()
		var fields: Variant = bytes_to_var(protected)
		if (refuse or not fields is Array or fields.size() != 2 or fields[0] != context
				or not fields[1] is PackedByteArray):
			return PackedByteArray()
		var key: PackedByteArray = fields[1]
		key.reverse()
		return key


func test_uncommitted_bootstrap_reuses_the_same_key_and_image_after_cold_restart() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-custody-bootstrap")
	var root := scratch.get_current_dir()
	var store := ControlledCommit.new()
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var provider := ControlledProvider.new()
	var custody := _bind(store, provider)
	var path := store.open_directory().path_join(TICKET)
	assert_null(await custody.open_identity(FROM, UNTIL, false))
	assert_false(FileAccess.file_exists(path))
	assert_null(await custody.open_identity(FROM, UNTIL, true))
	var staged := FileAccess.get_file_as_bytes(path)
	assert_false(staged.is_empty())
	var original: Array = bytes_to_var(staged)
	assert_eq(store.lookup(ProfileIdentityFile.SELECTION_OPERATION).status, COMMIT.MISSING)
	assert_eq(store.checkpoint().generation, 0)
	assert_eq(provider.protected_count, 1)
	assert_true(store.close())
	var cold := ProfileStore.new()
	assert_eq(cold.open("alice", root), ProfileStore.OpenResult.OPENED)
	assert_eq(cold.open_directory(), path.get_base_dir())
	assert_null(await custody.open_identity(FROM, UNTIL, true))
	var restarted := _bind(cold, provider)
	assert_null(await restarted.open_identity(FROM, UNTIL, false))
	assert_eq(cold.checkpoint().generation, 0)
	var identity := await restarted.open_identity(FROM + 100, UNTIL + 500, true)
	assert_not_null(identity)
	if identity != null:
		assert_eq(identity.signing_fingerprint(), original[3])
		assert_eq(identity.certificate_fingerprint().hex_encode(), original[4])
	assert_eq(cold.checkpoint().generation, 1)
	assert_eq(FileAccess.get_file_as_bytes(path), staged)
	assert_eq(provider.protected_count, 1)
	assert_true(cold.close())


func test_unconfirmed_selection_never_exposes_a_signer_and_cold_read_uses_the_original() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-custody-lost-ack")
	var root := scratch.get_current_dir()
	var store := ControlledCommit.new()
	store.persist = true
	assert_eq(store.open("alice", root), ProfileStore.OpenResult.OPENED)
	var provider := ControlledProvider.new()
	var custody := _bind(store, provider)
	assert_null(await custody.open_identity(FROM, UNTIL, true))
	assert_eq(store.lookup(ProfileIdentityFile.SELECTION_OPERATION).status, COMMIT.UNKNOWN)
	assert_null(await custody.open_identity(FROM, UNTIL, true))
	var path := store.open_directory().path_join(TICKET)
	var saved := FileAccess.get_file_as_bytes(path)
	var original: Array = bytes_to_var(saved)
	assert_true(store.close())
	var cold := ProfileStore.new()
	assert_eq(cold.open("alice", root), ProfileStore.OpenResult.OPENED)
	var restarted := _bind(cold, provider)
	var identity := await restarted.open_identity(FROM, UNTIL, false)
	assert_not_null(identity)
	if identity != null:
		assert_eq(identity.signing_fingerprint(), original[3])
		assert_eq(identity.certificate_fingerprint().hex_encode(), original[4])
	assert_eq(cold.checkpoint().generation, 1)
	assert_eq(FileAccess.get_file_as_bytes(path), saved)
	assert_eq(provider.protected_count, 1)
	assert_true(cold.close())


func test_damaged_or_missing_committed_ticket_cannot_be_replaced() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-custody-ticket-damage")
	var store := ProfileStore.new()
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var provider := ControlledProvider.new()
	var custody := _bind(store, provider)
	assert_not_null(await custody.open_identity(FROM, UNTIL, true))
	var before := store.checkpoint()
	var path := store.open_directory().path_join(TICKET)
	var original := FileAccess.get_file_as_bytes(path)
	var altered: Array = bytes_to_var(original)
	altered[3] = "f".repeat(64)
	var replaced := var_to_bytes(altered)
	assert_eq(FileAccess.open(path, FileAccess.WRITE).store_buffer(replaced), true)
	assert_null(await custody.open_identity(FROM, UNTIL, true))
	assert_eq(FileAccess.get_file_as_bytes(path), replaced)
	assert_eq(DirAccess.rename_absolute(path, path + ".held"), OK)
	assert_null(await custody.open_identity(FROM, UNTIL, true))
	assert_false(FileAccess.file_exists(path))
	assert_eq(FileAccess.open(path, FileAccess.WRITE).store_buffer(original), true)
	assert_not_null(await custody.open_identity(FROM, UNTIL, false))
	assert_eq(store.checkpoint(), before)
	assert_eq(provider.protected_count, 1)
	assert_true(store.close())


func test_provider_completion_cannot_cross_a_same_label_reopen() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-custody-connection")
	var replacement := DirAccess.create_temp("agip-custody-replacement")
	var store := ProfileStore.new()
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var provider := ControlledProvider.new()
	var custody := _bind(store, provider)
	var original := store.open_directory().path_join(TICKET)
	provider.on_protect = func() -> void:
		assert_true(store.close())
		assert_eq(store.open("alice", replacement.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_null(await custody.open_identity(FROM, UNTIL, true))
	assert_false(FileAccess.file_exists(original))
	assert_false(FileAccess.file_exists(store.open_directory().path_join(TICKET)))
	assert_eq(store.checkpoint().generation, 0)
	assert_true(store.close())


static func _bind(store: ProfileStore, provider: ControlledProvider) -> ProfileIdentityCustody:
	return ProfileIdentityCustody.bind(store, provider.protect, provider.unprotect)
