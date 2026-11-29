class_name ProfileLocalIdentity
extends RefCounted
## Locally generated original signing and DTLS material. The application owns
## the wrapping key and independently retained expected fingerprints.

const VERSION := 1
const WRAPPING_KEY_BYTES := 32
const RSA_BITS := 2048
const BLOCK_BYTES := 16
const TAG_BYTES := 32
const HEADER_BYTES := 1 + BLOCK_BYTES
const LENGTH_BYTES := 2
const MAX_PADDED_BYTES := 8192
const MAX_CERTIFICATE_TIME := 253402300799 # Last representable second in a four-digit year.
const SEAL_ENCRYPTION := "AGIP/local-profile-identity/encryption/v1"
const SEAL_AUTHENTICATION := "AGIP/local-profile-identity/authentication/v1"

var _profile: String
var _key: CryptoKey
var _certificate: X509Certificate


static func generate(profile: String, not_before_utc: int, not_after_utc: int) -> ProfileLocalIdentity:
	if (not ProfileStore.valid_identity(profile) or not_before_utc < 0 or not_before_utc >= not_after_utc
			or not_after_utc > MAX_CERTIFICATE_TIME):
		return null
	var crypto := Crypto.new()
	var key := crypto.generate_rsa(RSA_BITS)
	var fingerprint := ProfileGrant.fingerprint(key)
	if fingerprint.is_empty():
		return null
	var certificate := crypto.generate_self_signed_certificate(key, "CN=%s,O=AGIP" % _paired_name(fingerprint),
		_certificate_time(not_before_utc), _certificate_time(not_after_utc))
	if certificate == null or NativeHostPin.fingerprint(certificate.save_to_string().to_ascii_buffer()).is_empty():
		return null
	return _capture(profile, key, certificate)


func profile_id() -> String:
	return _profile


func signing_fingerprint() -> String:
	return ProfileGrant.fingerprint(_key)


func paired_name() -> String:
	var fingerprint := signing_fingerprint()
	return "" if fingerprint.is_empty() else _paired_name(fingerprint)


func certificate_fingerprint() -> PackedByteArray:
	return NativeHostPin.fingerprint(certificate_pem())


func certificate_pem() -> PackedByteArray:
	return PackedByteArray() if _certificate == null else _certificate.save_to_string().to_ascii_buffer()


func certificate() -> X509Certificate:
	if _certificate == null:
		return null
	var detached := X509Certificate.new()
	return detached if detached.load_from_string(_certificate.save_to_string()) == OK else null


## Only the local signing and host-transport owners receive private copies.
func signing_key() -> CryptoKey:
	if _key == null:
		return null
	var detached := CryptoKey.new()
	return detached if detached.load_from_string(_key.save_to_string()) == OK else null



## No paths or passwords are accepted here. The wrapping key is a secret
## held separately from the stored image by the local application.
func seal(wrapping_key: PackedByteArray) -> PackedByteArray:
	if wrapping_key.size() != WRAPPING_KEY_BYTES or _key == null or _certificate == null:
		return PackedByteArray()
	var payload := JSON.stringify([_profile, _key.save_to_string(), _certificate.save_to_string()]).to_ascii_buffer()
	var padded := _pad(payload)
	if padded.is_empty():
		return PackedByteArray()
	var crypto := Crypto.new()
	var iv := crypto.generate_random_bytes(BLOCK_BYTES)
	var encryption := _derive(crypto, wrapping_key, SEAL_ENCRYPTION)
	var ciphertext := _crypt(AESContext.MODE_CBC_ENCRYPT, encryption, iv, padded)
	if ciphertext.size() != padded.size():
		return PackedByteArray()
	var image := PackedByteArray([VERSION])
	image.append_array(iv)
	image.append_array(ciphertext)
	var tag := _tag(crypto, wrapping_key, image)
	if tag.size() != TAG_BYTES:
		return PackedByteArray()
	image.append_array(tag)
	return image


static func reopen(image: PackedByteArray, wrapping_key: PackedByteArray, expected_profile: String,
		expected_signer: String, expected_certificate: PackedByteArray) -> ProfileLocalIdentity:
	var ciphertext_size := image.size() - HEADER_BYTES - TAG_BYTES
	if (wrapping_key.size() != WRAPPING_KEY_BYTES or not ProfileStore.valid_identity(expected_profile)
			or not ProfileMutation.valid_digest(expected_signer) or expected_certificate.size() != TAG_BYTES
			or ciphertext_size < BLOCK_BYTES or ciphertext_size > MAX_PADDED_BYTES
			or ciphertext_size % BLOCK_BYTES != 0 or image[0] != VERSION):
		return null
	var end := image.size() - TAG_BYTES
	var crypto := Crypto.new()
	var tag := _tag(crypto, wrapping_key, image.slice(0, end))
	# Verify the envelope before decrypting or passing anything to a parser.
	if tag.size() != TAG_BYTES or not crypto.constant_time_compare(tag, image.slice(end)):
		return null
	var encryption := _derive(crypto, wrapping_key, SEAL_ENCRYPTION)
	var padded := _crypt(AESContext.MODE_CBC_DECRYPT, encryption, image.slice(1, HEADER_BYTES), image.slice(HEADER_BYTES, end))
	if padded.size() != ciphertext_size:
		return null
	return _restore(padded, expected_profile, expected_signer, expected_certificate)


static func _restore(padded: PackedByteArray, expected_profile: String, expected_signer: String,
		expected_certificate: PackedByteArray) -> ProfileLocalIdentity:
	var end := LENGTH_BYTES + padded.decode_u16(0)
	if end <= LENGTH_BYTES or end > padded.size():
		return null
	var payload := padded.slice(LENGTH_BYTES, end)
	if padded != _pad(payload):
		return null
	var saved: Variant = JSON.parse_string(payload.get_string_from_ascii())
	if (not saved is Array or saved.size() != 3 or saved[0] != expected_profile
			or not saved[1] is String or not saved[2] is String or JSON.stringify(saved).to_ascii_buffer() != payload):
		return null
	var key := CryptoKey.new()
	var certificate := X509Certificate.new()
	var certificate_pem: String = saved[2]
	if (key.load_from_string(saved[1]) != OK or key.is_public_only() or key.save_to_string() != saved[1]
			or ProfileGrant.fingerprint(key) != expected_signer
			or NativeHostPin.fingerprint(certificate_pem.to_ascii_buffer()) != expected_certificate
			or certificate.load_from_string(certificate_pem) != OK or certificate.save_to_string() != certificate_pem):
		return null
	return _capture(expected_profile, key, certificate)


static func _capture(profile: String, key: CryptoKey, cert: X509Certificate) -> ProfileLocalIdentity:
	var identity := ProfileLocalIdentity.new()
	identity._profile = profile
	identity._key = key
	identity._certificate = cert
	return identity


static func _pad(payload: PackedByteArray) -> PackedByteArray:
	var length := LENGTH_BYTES + payload.size()
	var extra := posmod(-length, BLOCK_BYTES)
	if payload.is_empty() or length + extra > MAX_PADDED_BYTES:
		return PackedByteArray()
	var padded := PackedByteArray([0, 0])
	padded.encode_u16(0, payload.size())
	padded.append_array(payload)
	for _byte: int in extra:
		padded.append(0)
	return padded


static func _derive(crypto: Crypto, key: PackedByteArray, label: String) -> PackedByteArray:
	return crypto.hmac_digest(HashingContext.HASH_SHA256, key, label.to_ascii_buffer())


static func _tag(crypto: Crypto, wrapping_key: PackedByteArray, content: PackedByteArray) -> PackedByteArray:
	var key := _derive(crypto, wrapping_key, SEAL_AUTHENTICATION)
	return PackedByteArray() if key.size() != TAG_BYTES else crypto.hmac_digest(HashingContext.HASH_SHA256, key, content)


static func _crypt(mode: AESContext.Mode, key: PackedByteArray, iv: PackedByteArray,
		content: PackedByteArray) -> PackedByteArray:
	if key.size() != WRAPPING_KEY_BYTES or iv.size() != BLOCK_BYTES:
		return PackedByteArray()
	var cipher := AESContext.new()
	if cipher.start(mode, key, iv) != OK:
		return PackedByteArray()
	var result := cipher.update(content)
	cipher.finish()
	return result


static func _certificate_time(unix_time: int) -> String:
	return Time.get_datetime_string_from_unix_time(unix_time).replace("-", "").replace("T", "").replace(":", "")


static func _paired_name(fingerprint: String) -> String:
	return "agip-%s.local" % fingerprint.left(32)
