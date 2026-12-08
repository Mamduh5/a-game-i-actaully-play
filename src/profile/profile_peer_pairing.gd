class_name ProfilePeerPairing
extends RefCounted
## Reopens the explicitly verified peer and host pins under one local profile selection.

const CARD_VERSION := "AGIP native peer identity v1"
const PAIR_VERSION := "native-peer-pairing-v1"
const SELECTION_PREFIX := "peer-pairing/"
const MAX_CARD_CHARS := 24 * 1024
const Commit := ProfileStore.CommitResult

var peer_profile: String:
	get: return _peer_profile
var peer_signer: String:
	get: return _peer_signer
var public_key: CryptoKey:
	get: return _public_key
var host_pin: NativeHostPin:
	get: return _host_pin
var card_fingerprint: String:
	get: return _card_fingerprint

var _peer_profile: String
var _peer_signer: String
var _public_key: CryptoKey
var _host_pin: NativeHostPin
var _card_fingerprint: String


static func public_card(identity: ProfileLocalIdentity) -> String:
	if identity == null or identity.signing_public_pem().is_empty() or identity.certificate_pem().is_empty():
		return ""
	return JSON.stringify([CARD_VERSION, identity.profile_id(), identity.signing_public_pem(),
		identity.certificate_pem().get_string_from_ascii()])


## The expected fingerprint comes from an independent, authenticated comparison.
static func enroll(profile: ProfileStore, local: ProfileLocalIdentity, card: String,
		expected_fingerprint: String) -> ProfilePeerPairing:
	if profile == null or card.length() > MAX_CARD_CHARS or not ProfileMutation.valid_digest(expected_fingerprint):
		return null
	var body := card.strip_edges()
	if body.sha256_text() != expected_fingerprint:
		return null
	var receipt := profile.lookup(SELECTION_PREFIX + expected_fingerprint)
	if receipt.status == Commit.COMMITTED:
		return reopen(profile, local, expected_fingerprint)
	if receipt.status != Commit.MISSING or not ProfileIdentityFile.matches_selection(profile, local):
		return null
	var parsed := JSON.new()
	if parsed.parse(body) != OK:
		return null
	var fields: Variant = parsed.data
	if (not fields is Array or fields.size() != 4 or fields[0] != CARD_VERSION
			or not fields[1] is String or not fields[2] is String or not fields[3] is String
			or JSON.stringify(fields) != body or not ProfileStore.valid_identity(fields[1])
			or fields[1] == local.profile_id() or fields[2].length() > ProfilePeerPin.MAX_RECORD_BYTES
			or fields[3].length() > NativeHostPin.MAX_CERTIFICATE):
		return null
	var signer := CryptoKey.new()
	if (signer.load_from_string(fields[2], true) != OK or not signer.is_public_only()
			or signer.save_to_string(true) != fields[2]):
		return null
	var peer_signer := ProfileGrant.fingerprint(signer)
	var certificate: PackedByteArray = fields[3].to_ascii_buffer()
	var certificate_pin := NativeHostPin.fingerprint(certificate)
	if (peer_signer.is_empty() or peer_signer == local.signing_fingerprint()
			or certificate_pin == local.certificate_fingerprint()
			or certificate.get_string_from_ascii() != fields[3]
			or NativeHostPin._parse_certificate(certificate, certificate_pin) == null):
		return null
	var selection := _selection(local, expected_fingerprint, fields[1], peer_signer, certificate_pin.hex_encode())
	var directory := profile.open_directory()
	if (ProfilePeerPin.enroll(directory, local.profile_id(), local.signing_fingerprint(), fields[1], peer_signer, signer) != OK
			or NativeHostPin.enroll(directory, certificate, ProfileLocalIdentity._paired_name(peer_signer), certificate_pin) != OK):
		return null
	var committed := profile.commit_confirmed(selection)
	return reopen(profile, local, expected_fingerprint) if committed.status in [Commit.COMMITTED, Commit.DUPLICATE] else null


static func reopen(profile: ProfileStore, local: ProfileLocalIdentity, fingerprint: String) -> ProfilePeerPairing:
	if profile == null or not ProfileMutation.valid_digest(fingerprint):
		return null
	var receipt := profile.lookup(SELECTION_PREFIX + fingerprint)
	if receipt.status != Commit.COMMITTED or not ProfileIdentityFile.matches_selection(profile, local):
		return null
	var claim := profile.sole_committed_claim(receipt)
	var fields := claim.split("/")
	if (fields.size() != 6 or not ProfileStore.valid_identity(fields[3]) or not ProfileMutation.valid_digest(fields[4])
			or not ProfileMutation.valid_digest(fields[5])
			or fields[3] == local.profile_id() or fields[4] == local.signing_fingerprint()
			or _selection(local, fingerprint, fields[3], fields[4], fields[5]).record().sha256_text() != receipt.digest):
		return null
	var directory := profile.open_directory()
	var key := ProfilePeerPin.reopen(directory, local.profile_id(), local.signing_fingerprint(), fields[3], fields[4])
	var pin := NativeHostPin.reopen(directory, ProfileLocalIdentity._paired_name(fields[4]), fields[5].hex_decode())
	if key == null or pin == null:
		return null
	var pair := ProfilePeerPairing.new()
	pair._peer_profile = fields[3]
	pair._peer_signer = fields[4]
	pair._public_key = key
	pair._host_pin = pin
	pair._card_fingerprint = fingerprint
	return pair


static func reopen_original_peer(profile: ProfileStore, local: ProfileLocalIdentity, run: String,
		signer: String) -> ProfilePeerPairing:
	if profile == null or local == null or not ProfileMutation.valid_digest(signer):
		return null
	var before := 0
	while true:
		var page := profile.receipt_keys(SELECTION_PREFIX, before, 64)
		for row: Dictionary in page:
			var operation: String = row["operation"]
			var fields := profile.sole_committed_claim(profile.lookup(operation)).split("/")
			if fields.size() != 6 or fields[4] != signer:
				continue
			var original := profile.grant_binding(run, fields[3])
			if original == null or ProfileGrant.fingerprint(original.recipient_key) != signer:
				continue
			var pair := reopen(profile, local, operation.trim_prefix(SELECTION_PREFIX))
			if pair != null:
				return pair
		if page.size() < 64:
			return null
		before = page.back()["generation"]
	return null


static func _selection(local: ProfileLocalIdentity, fingerprint: String, peer: String,
		signer: String, certificate: String) -> ProfileMutation:
	var mutation := ProfileMutation.new()
	mutation.id = SELECTION_PREFIX + fingerprint
	mutation.catalog = PAIR_VERSION
	mutation.rules = PAIR_VERSION
	mutation.claims = ["/".join([PAIR_VERSION, local.profile_id(), local.signing_fingerprint(), peer, signer, certificate])]
	return mutation
