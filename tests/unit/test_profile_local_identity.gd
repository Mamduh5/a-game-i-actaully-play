extends GutTest

const VALID_FROM := 1577836800 # 2020-01-01 UTC
const VALID_UNTIL := 2051222400 # 2035-01-01 UTC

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
