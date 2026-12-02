extends GutTest

const VALID_FROM := 1577836800 # 2020-01-01 UTC
const VALID_UNTIL := 2051222400 # 2035-01-01 UTC
const COMMIT := ProfileStore.CommitResult

class SelectionStore extends ProfileStore:
	var persist := false
	var withhold_receipt := false
	var hide_receipt := false

	func _commit_io() -> bool:
		if persist:
			super._commit_io()
			hide_receipt = withhold_receipt
		return false

	func lookup(operation: String) -> ProfileStore.Receipt:
		if hide_receipt and operation == ProfileIdentityFile.SELECTION_OPERATION:
			var result := ProfileStore.Receipt.new()
			result.id = operation
			result.status = ProfileStore.CommitResult.UNKNOWN
			return result
		return super.lookup(operation)

var _identity: ProfileLocalIdentity
var _replacement: ProfileLocalIdentity
var _wrap: PackedByteArray
var _image: PackedByteArray


func before_all() -> void:
	_identity = ProfileLocalIdentity.generate("original", VALID_FROM, VALID_UNTIL)
	_replacement = ProfileLocalIdentity.generate("original", VALID_FROM, VALID_UNTIL)
	_wrap = Crypto.new().generate_random_bytes(ProfileLocalIdentity.WRAPPING_KEY_BYTES)
	assert_not_null(_identity)
	assert_not_null(_replacement)
	if _identity != null:
		_image = _identity.seal(_wrap)
	assert_false(_image.is_empty())


func test_cold_image_reopens_both_original_fingerprints_and_signs() -> void:
	var reopened := _reopen(_image, _wrap)
	assert_not_null(reopened)
	if reopened == null:
		return
	assert_eq(reopened.profile_id(), "original")
	assert_eq(reopened.paired_name(), _identity.paired_name())
	var certificate := reopened.certificate_pem()
	assert_false(certificate.has(0))
	assert_true(certificate.get_string_from_ascii().ends_with(NativeHostPin.END + "\n"))
	assert_eq(certificate, _identity.certificate_pem())
	certificate[0] ^= 1
	assert_eq(reopened.certificate_pem(), _identity.certificate_pem())
	assert_eq(reopened.certificate_fingerprint(), _identity.certificate_fingerprint())
	assert_eq(reopened.signing_fingerprint(), _identity.signing_fingerprint())
	assert_ne(_image, _identity.seal(_wrap))
	assert_false(_image.hex_encode().contains("-----BEGIN".to_ascii_buffer().hex_encode()))
	var original_key := _identity.signing_key()
	var reopened_key := reopened.signing_key()
	assert_ne(original_key, reopened_key)
	var host := reopened.certificate_fingerprint()
	var run := "local-identity-cold-test".sha256_buffer()
	var purpose := NativeJoinChallenge.Purpose.INITIAL
	var transcript := NativeJoinChallenge.issue(purpose, 1, 1, host, run, original_key)
	var proof := NativeJoinChallenge.sign_challenge(transcript, purpose, 1, 1, host, run, reopened_key)
	assert_true(NativeJoinChallenge.verify_challenge(transcript, proof, transcript, original_key))
	var binding := ProfileGrant.Binding.new()
	binding.run = "local-identity-cold-test"
	binding.rules = "fixture"
	binding.catalog = "fixture"
	binding.recipient = "guest"
	binding.issuer = original_key
	binding.recipient_key = _replacement.signing_key()
	var signed_grant := ProfileGrant.sign_authorization(binding, reopened_key, "small-award",
		ProfileGrant.Kind.CURRENCY, "currency/permanent", Quantity.from_count(3))
	assert_not_null(ProfileGrant.open_authorization(signed_grant, binding))


func test_wrong_context_and_same_profile_key_replacement_fail_closed() -> void:
	if _identity == null or _replacement == null:
		return
	var signer := _identity.signing_fingerprint()
	var certificate := _identity.certificate_fingerprint()
	assert_null(ProfileLocalIdentity.reopen(_image, _wrap, "other-profile", signer, certificate))
	assert_null(ProfileLocalIdentity.reopen(_image, _wrap, "original", _replacement.signing_fingerprint(), certificate))
	assert_null(ProfileLocalIdentity.reopen(_image, _wrap, "original", signer, _replacement.certificate_fingerprint()))
	assert_null(_reopen(_replacement.seal(_wrap), _wrap))
	var wrong_key := _wrap.duplicate()
	wrong_key[0] ^= 1
	assert_null(_reopen(_image, wrong_key))
	assert_null(_reopen(_image, _wrap.slice(0, -1)))


func test_header_ciphertext_and_tag_tamper_and_bounds_are_rejected() -> void:
	if _image.is_empty():
		return
	for index: int in [0, 1, ProfileLocalIdentity.HEADER_BYTES, _image.size() - 1]:
		var corrupted := _image.duplicate()
		corrupted[index] ^= 1
		assert_null(_reopen(corrupted, _wrap))
	assert_null(_reopen(PackedByteArray(), _wrap))
	assert_null(_reopen(_image.slice(0, -1), _wrap))
	var extended := _image.duplicate()
	extended.resize(9000)
	assert_null(_reopen(extended, _wrap))


func test_invalid_identity_and_calendar_bounds_are_rejected() -> void:
	assert_null(ProfileLocalIdentity.generate("../other", VALID_FROM, VALID_UNTIL))
	assert_null(ProfileLocalIdentity.generate("", VALID_FROM, VALID_UNTIL))
	assert_null(ProfileLocalIdentity.generate("valid", VALID_UNTIL, VALID_FROM))
	assert_null(ProfileLocalIdentity.generate("valid", -1, VALID_UNTIL))
	assert_null(ProfileLocalIdentity.generate("valid", VALID_FROM, ProfileLocalIdentity.MAX_CERTIFICATE_TIME + 1))


func _reopen(image: PackedByteArray, key: PackedByteArray) -> ProfileLocalIdentity:
	if _identity == null:
		return null
	return ProfileLocalIdentity.reopen(image, key, "original", _identity.signing_fingerprint(),
		_identity.certificate_fingerprint())


func test_publication_is_retryable_and_each_selected_ciphertext_remains_reopenable() -> void:
	var scratch := DirAccess.create_temp("wp23-identity-selection")
	var root := scratch.get_current_dir()
	var signer := _identity.signing_fingerprint()
	var cert := _identity.certificate_fingerprint()
	var first := ProfileIdentityFile.publish(root, _image, _wrap, "original", signer, cert)
	assert_eq(first, ProfileMutation.sha256(_image))
	assert_eq(ProfileIdentityFile.publish(root, _image, _wrap, "original", signer, cert), first)
	var resealed := _identity.seal(_wrap)
	var second := ProfileIdentityFile.publish(root, resealed, _wrap, "original", signer, cert)
	assert_eq(second, ProfileMutation.sha256(resealed))
	assert_ne(first, second)
	for selected: String in [first, second]:
		var identity := ProfileIdentityFile.reopen(root, selected, _wrap, "original", signer, cert)
		assert_not_null(identity)
		if identity != null:
			assert_eq(identity.signing_fingerprint(), signer)
	assert_eq(DirAccess.get_files_at(root).size(), 2)
	assert_null(ProfileIdentityFile.reopen(root, first, _wrap, "other", signer, cert))
	assert_null(ProfileIdentityFile.reopen(root, "../" + first, _wrap, "original", signer, cert))


func test_corrupt_selected_file_is_preserved_and_an_abandoned_stage_cannot_supply_identity() -> void:
	var scratch := DirAccess.create_temp("wp23-identity-corrupt")
	var root := scratch.get_current_dir()
	var signer := _identity.signing_fingerprint()
	var cert := _identity.certificate_fingerprint()
	var selection := ProfileMutation.sha256(_image)
	var path := root.path_join(selection + ".sealed-identity")
	var stage := FileAccess.open(path + ".interrupted.tmp", FileAccess.WRITE)
	assert_true(stage.store_buffer(_image))
	stage.close()
	assert_null(ProfileIdentityFile.reopen(root, selection, _wrap, "original", signer, cert))
	assert_eq(ProfileIdentityFile.publish(root, _image, _wrap, "wrong", signer, cert), "")
	assert_false(FileAccess.file_exists(path))
	var damaged := _image.duplicate()
	damaged[-1] ^= 1
	var broken := FileAccess.open(path, FileAccess.WRITE)
	assert_true(broken.store_buffer(damaged))
	broken.close()
	assert_null(ProfileIdentityFile.reopen(root, selection, _wrap, "original", signer, cert))
	assert_eq(ProfileIdentityFile.publish(root, _image, _wrap, "original", signer, cert), "")
	assert_eq(FileAccess.get_file_as_bytes(path), damaged)
	assert_eq(FileAccess.get_file_as_bytes(path + ".interrupted.tmp"), _image)


func test_profile_retains_one_exact_sealed_selection_across_unknown_commit_and_cold_reopen() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("wp23-identity-ledger")
	var root := scratch.get_current_dir()
	var store := SelectionStore.new()
	assert_eq(store.open("original", root), ProfileStore.OpenResult.OPENED)
	var signer := _identity.signing_fingerprint()
	var certificate := _identity.certificate_fingerprint()
	var selection := ProfileMutation.sha256(_image)
	var path := root.path_join(selection + ".sealed-identity")
	var alternate := _identity.seal(_wrap)
	var correction := ProfileIdentityFile.publish(root, alternate, _wrap, "original", signer, certificate)
	assert_false(correction.is_empty())
	assert_ne(correction, selection)
	assert_eq(ProfileIdentityFile.select_for_profile(store, root, _image, _wrap, signer, certificate).status, COMMIT.MISSING)
	assert_eq(FileAccess.get_file_as_bytes(path), _image)
	assert_eq(store.checkpoint().generation, 0)
	assert_null(ProfileIdentityFile.reopen_selected(store, root, _wrap))
	# The published image and a separate intact candidate both exist. Only the
	# confirmation of the ledger operation permits choosing one of them.
	store.persist = true
	store.withhold_receipt = true
	assert_eq(ProfileIdentityFile.select_for_profile(store, root, _image, _wrap, signer, certificate).status, COMMIT.UNKNOWN)
	assert_null(ProfileIdentityFile.reopen_selected(store, root, _wrap))
	assert_eq(ProfileIdentityFile.select_for_profile(store, root, alternate, _wrap, signer, certificate).status, COMMIT.UNKNOWN)
	store.hide_receipt = false
	assert_eq(ProfileIdentityFile.select_for_profile(store, root, _image, _wrap, signer, certificate).status, COMMIT.DUPLICATE)
	assert_eq(store.checkpoint().generation, 1)
	assert_eq(ProfileIdentityFile.select_for_profile(store, root, alternate, _wrap, signer, certificate).status, COMMIT.CONFLICT)
	assert_eq(store.save_backup("selection"), ProfileStore.BackupResult.SAVED)
	assert_true(store.close())
	assert_eq(store.open("other", root), ProfileStore.OpenResult.OPENED)
	assert_null(ProfileIdentityFile.reopen_selected(store, root, _wrap))
	assert_true(store.close())
	var cold := ProfileStore.new()
	assert_eq(cold.open("original", root), ProfileStore.OpenResult.OPENED)
	var identity := ProfileIdentityFile.reopen_selected(cold, root, _wrap)
	assert_not_null(identity)
	if identity != null:
		assert_eq(identity.signing_fingerprint(), signer)
		assert_eq(identity.certificate_fingerprint(), certificate)
	var wrong_key := _wrap.duplicate()
	wrong_key[0] ^= 1
	assert_null(ProfileIdentityFile.reopen_selected(cold, root, wrong_key))
	var swapped := FileAccess.open(path, FileAccess.WRITE)
	assert_true(swapped.store_buffer(alternate))
	swapped.close()
	assert_null(ProfileIdentityFile.reopen_selected(cold, root, _wrap))
	assert_eq(ProfileIdentityFile.select_for_profile(cold, root, _image, _wrap, signer, certificate).status, COMMIT.INVALID)
	assert_eq(FileAccess.get_file_as_bytes(path), alternate)
	assert_eq(cold.checkpoint().generation, 1)
	assert_true(cold.close())
