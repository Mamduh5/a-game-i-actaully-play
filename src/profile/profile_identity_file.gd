class_name ProfileIdentityFile
extends RefCounted
## Immutable local sealed images. The application retains the selection and wrapping key.

const MAX_BYTES := ProfileLocalIdentity.HEADER_BYTES + ProfileLocalIdentity.MAX_PADDED_BYTES + ProfileLocalIdentity.TAG_BYTES
const SELECTION_OPERATION := "local-identity/selection"
const SELECTION_VERSION := "local-identity/v1"


## A durable profile selects one authenticated image. The caller keeps the wrapping key.
static func select_for_profile(store: ProfileStore, root: String, image: PackedByteArray,
		wrapping_key: PackedByteArray, signer: String, certificate: PackedByteArray) -> ProfileStore.Receipt:
	var refused := ProfileStore.Receipt.new()
	refused.id = SELECTION_OPERATION
	refused.status = ProfileStore.CommitResult.INVALID
	if store == null or image.is_empty() or image.size() > MAX_BYTES:
		return refused
	var selection := ProfileMutation.sha256(image)
	var mutation := _selection_mutation(store.identity(), selection, signer, certificate.hex_encode())
	if mutation == null:
		return refused
	var prior := store.lookup(SELECTION_OPERATION)
	match prior.status:
		ProfileStore.CommitResult.COMMITTED:
			if prior.digest != mutation.record().sha256_text():
				prior.status = ProfileStore.CommitResult.CONFLICT
			elif reopen(root, selection, wrapping_key, store.identity(), signer, certificate) == null:
				prior.status = ProfileStore.CommitResult.INVALID
			else:
				prior.status = ProfileStore.CommitResult.DUPLICATE
			return prior
		ProfileStore.CommitResult.MISSING:
			if publish(root, image, wrapping_key, store.identity(), signer, certificate) != selection:
				return refused
			return store.commit_confirmed(mutation)
		_:
			return prior


static func reopen_selected(store: ProfileStore, root: String, wrapping_key: PackedByteArray) -> ProfileLocalIdentity:
	var fields := _selected_fields(store)
	if fields.is_empty():
		return null
	return reopen(root, fields[3], wrapping_key, fields[2], fields[4], fields[5].hex_decode())


static func matches_selection(store: ProfileStore, identity: ProfileLocalIdentity) -> bool:
	if identity == null:
		return false
	var fields := _selected_fields(store)
	return (not fields.is_empty() and fields[2] == identity.profile_id()
		and fields[4] == identity.signing_fingerprint() and fields[5] == identity.certificate_fingerprint().hex_encode())


static func _selected_fields(store: ProfileStore) -> PackedStringArray:
	if store == null:
		return PackedStringArray()
	var receipt := store.lookup(SELECTION_OPERATION)
	var claim := store.sole_committed_claim(receipt)
	var fields := claim.split("/")
	if fields.size() != 6:
		return PackedStringArray()
	var mutation := _selection_mutation(store.identity(), fields[3], fields[4], fields[5])
	if mutation == null or mutation.claims[0] != claim or mutation.record().sha256_text() != receipt.digest:
		return PackedStringArray()
	return fields


## Resume a bootstrap using the exact image that was published before its key ticket.
static func select_published(store: ProfileStore, root: String, selection: String,
		wrapping_key: PackedByteArray, signer: String, certificate: PackedByteArray) -> ProfileStore.Receipt:
	var image := PackedByteArray()
	if root.is_absolute_path() and ProfileMutation.valid_digest(selection):
		image = _read(_path(root, selection), selection)
	return select_for_profile(store, root, image, wrapping_key, signer, certificate)


static func _selection_mutation(profile: String, selection: String, signer: String, certificate: String) -> ProfileMutation:
	if (not ProfileStore.valid_identity(profile) or not ProfileMutation.valid_digest(selection)
			or not ProfileMutation.valid_digest(signer) or not ProfileMutation.valid_digest(certificate)):
		return null
	var mutation := ProfileMutation.new()
	mutation.id = SELECTION_OPERATION
	mutation.rules = SELECTION_VERSION
	mutation.catalog = SELECTION_VERSION
	mutation.claims = ["/".join([SELECTION_VERSION, profile, selection, signer, certificate])]
	return mutation


## Retrying with the same sealed bytes returns the same selection.
static func publish(root: String, image: PackedByteArray, wrapping_key: PackedByteArray,
		profile: String, signer: String, certificate: PackedByteArray) -> String:
	if not root.is_absolute_path() or not DirAccess.dir_exists_absolute(root):
		return ""
	if ProfileLocalIdentity.reopen(image, wrapping_key, profile, signer, certificate) == null:
		return ""
	var selection := ProfileMutation.sha256(image)
	if not ProfileMutation.valid_digest(selection):
		return ""
	var path := _path(root, selection)
	if FileAccess.file_exists(path):
		return selection if _read(path, selection) == image else ""
	var nonce := Crypto.new().generate_random_bytes(16)
	if nonce.size() != 16:
		return ""
	var staging := path + "." + nonce.hex_encode() + ".tmp"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		return ""
	var stored := file.store_buffer(image)
	file.flush()
	var code := file.get_error()
	file.close()
	if stored and code == OK and _read(staging, selection) == image and not FileAccess.file_exists(path):
		# Concurrent writers for the same selection stage identical ciphertext.
		if DirAccess.rename_absolute(staging, path) == OK:
			return selection if _read(path, selection) == image else ""
	DirAccess.remove_absolute(staging)
	return selection if _read(path, selection) == image else ""


static func reopen(root: String, selection: String, wrapping_key: PackedByteArray,
		profile: String, signer: String, certificate: PackedByteArray) -> ProfileLocalIdentity:
	if not root.is_absolute_path() or not ProfileMutation.valid_digest(selection):
		return null
	var image := _read(_path(root, selection), selection)
	if image.is_empty():
		return null
	return ProfileLocalIdentity.reopen(image, wrapping_key, profile, signer, certificate)


static func _read(path: String, selection: String) -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return PackedByteArray()
	var size := file.get_length()
	if size <= 0 or size > MAX_BYTES:
		return PackedByteArray()
	var image := file.get_buffer(size)
	return image if image.size() == size and ProfileMutation.sha256(image) == selection else PackedByteArray()


static func _path(root: String, selection: String) -> String:
	return root.path_join(selection + ".sealed-identity")
