class_name ProfileIdentityFile
extends RefCounted
## Immutable local sealed images. The application retains the selection and wrapping key.

const MAX_BYTES := ProfileLocalIdentity.HEADER_BYTES + ProfileLocalIdentity.MAX_PADDED_BYTES + ProfileLocalIdentity.TAG_BYTES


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
