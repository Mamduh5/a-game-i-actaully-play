class_name ProfileGrant
extends RefCounted
## A versioned award authorized by the original issuer. The caller supplies
## the retained pairing for the original run, independent of transport roles.

enum Kind { CURRENCY, DISCOVERY, RECIPE, VICTORY_CONTEXT }

const VERSION := 1
const MAX_BYTES := 3600
const MAX_BODY := 3072
const MAX_SIGNATURE := 512
const HEADER := 3
const GRANT_DOMAIN := "AGIP/profile-grant/v1"
const ACK_DOMAIN := "AGIP/profile-grant-ack/v1"
const BINDING_PREFIX := "grant-binding/"
const MAX_PUBLIC_KEY_BYTES := 1024
const VICTORY_CONTEXT_ID := "creator-final-build"

class Binding:
	var run: String
	var rules: String
	var catalog: String
	var recipient: String
	var issuer: CryptoKey
	var recipient_key: CryptoKey

	func fields() -> Array[String]:
		return [run, rules, catalog, recipient, ProfileGrant.fingerprint(issuer),
			ProfileGrant.fingerprint(recipient_key)]

	func is_valid() -> bool:
		return (ProfileGrant.valid_field(run) and ProfileGrant.valid_field(rules)
			and ProfileGrant.valid_field(catalog) and ProfileStore.valid_identity(recipient)
			and not ProfileGrant.fingerprint(issuer).is_empty()
			and not ProfileGrant.fingerprint(recipient_key).is_empty())

	func record() -> Array[String]:
		if not is_valid():
			return []
		var issuer_public := issuer.save_to_string(true)
		var recipient_public := recipient_key.save_to_string(true)
		if not _public_pem(issuer_public) or not _public_pem(recipient_public):
			return []
		return [run, rules, catalog, recipient, issuer_public, recipient_public]

	static func restore(saved: Variant) -> Binding:
		if not saved is Array or saved.size() != 6:
			return null
		for field: Variant in saved:
			if not field is String:
				return null
		if not _public_pem(saved[4]) or not _public_pem(saved[5]):
			return null
		var binding := Binding.new()
		binding.run = saved[0]
		binding.rules = saved[1]
		binding.catalog = saved[2]
		binding.recipient = saved[3]
		binding.issuer = CryptoKey.new()
		binding.recipient_key = CryptoKey.new()
		if (binding.issuer.load_from_string(saved[4], true) != OK
				or binding.recipient_key.load_from_string(saved[5], true) != OK
				or binding.record() != saved):
			return null
		return binding

	static func _public_pem(pem: String) -> bool:
		return (pem.length() <= MAX_PUBLIC_KEY_BYTES
			and pem.begins_with("-----BEGIN PUBLIC KEY-----\n")
			and pem.ends_with("-----END PUBLIC KEY-----\n"))

var occurrence: String
var kind: Kind
var award: String
var amount: Quantity
var key: String
var digest: String
var _victory_context: ProfileMutation.Frontier
var _authorization: PackedByteArray
var _binding: Array[String]


static func sign_authorization(binding: Binding, signer: CryptoKey, source: String, award_kind: Kind,
		award_id: String, value: Quantity) -> PackedByteArray:
	if (award_kind == Kind.VICTORY_CONTEXT or binding == null or not binding.is_valid()
			or fingerprint(signer) != fingerprint(binding.issuer)
			or not valid_field(source) or not _valid_award(award_kind, award_id, value)):
		return PackedByteArray()
	var body: Array = binding.fields()
	body.append_array([source, str(award_kind), award_id, QuantityCodec.encode(value).hex_encode()])
	return _sign(GRANT_DOMAIN, body, signer)


static func sign_victory_context(binding: Binding, signer: CryptoKey, source: String, record: PackedByteArray) -> PackedByteArray:
	if (binding == null or not binding.is_valid() or fingerprint(signer) != fingerprint(binding.issuer)
			or source != RunVictoryPayout.receipt_id(binding.run)
			or RunVictoryPayout.shared_context_frontier(binding.run, record) == null):
		return PackedByteArray()
	var body: Array = binding.fields()
	var count := QuantityCodec.encode(Quantity.from_count(1)).hex_encode()
	body.append_array([source, str(Kind.VICTORY_CONTEXT), VICTORY_CONTEXT_ID, count, Marshalls.raw_to_base64(record)])
	return _sign(GRANT_DOMAIN, body, signer)


static func open_authorization(bytes: PackedByteArray, binding: Binding) -> ProfileGrant:
	if binding == null or not binding.is_valid():
		return null
	var contents := _open(GRANT_DOMAIN, bytes, binding.issuer)
	var expected := binding.fields()
	if not _authorization_fields(contents) or contents.slice(0, 6) != expected:
		return null
	var source: String = contents[6]
	var encoded_kind: String = contents[7]
	var award_id: String = contents[8]
	var encoded_amount: String = contents[9]
	if encoded_kind not in ["0", "1", "2", str(Kind.VICTORY_CONTEXT)] or not valid_field(source):
		return null
	var award_kind := encoded_kind.to_int() as Kind
	var amount_bytes := encoded_amount.hex_decode()
	if amount_bytes.hex_encode() != encoded_amount:
		return null
	var value := QuantityCodec.decode(amount_bytes)
	if not _valid_award(award_kind, award_id, value) or QuantityCodec.encode(value) != amount_bytes:
		return null
	var opened := ProfileGrant.new()
	opened._binding = expected
	opened.occurrence = source
	opened.kind = award_kind
	opened.award = award_id
	opened.amount = value
	if award_kind == Kind.VICTORY_CONTEXT:
		if source != RunVictoryPayout.receipt_id(binding.run):
			return null
		var image := Marshalls.base64_to_raw(contents[10])
		if Marshalls.raw_to_base64(image) != contents[10]:
			return null
		opened._victory_context = RunVictoryPayout.shared_context_frontier(binding.run, image)
		if opened._victory_context == null:
			return null
		opened._authorization = bytes
	opened.key = _award_key(expected, source, encoded_kind, award_id)
	opened.digest = ProfileMutation.sha256(bytes)
	return opened


## Locate the immutable original binding of a queued envelope within one
## authenticated peer route. The delivery still checks the retained binding.
static func signed_route(bytes: PackedByteArray, signer: CryptoKey, issuer_fingerprint: String,
		recipient: String, recipient_fingerprint: String) -> String:
	var contents := _open(GRANT_DOMAIN, bytes, signer)
	if (not _authorization_fields(contents) or contents[3] != recipient or contents[4] != issuer_fingerprint
			or contents[5] != recipient_fingerprint or not valid_field(contents[0])):
		return ""
	return contents[0]


## Locate a candidate binding for an already stored record. Readback still verifies its signature.
static func victory_context_run_hint(bytes: PackedByteArray, recipient: String) -> String:
	var length := _payload_length(bytes)
	if length == 0:
		return ""
	var fields := _read_fields(bytes.slice(HEADER, HEADER + length))
	if (fields.size() != 11 or fields[7] != str(Kind.VICTORY_CONTEXT) or fields[3] != recipient
			or not valid_field(fields[0])):
		return ""
	return fields[0]


static func _authorization_fields(fields: Array[String]) -> bool:
	return (fields.size() in [10, 11]
		and (fields.size() == 11) == (fields[7] == str(Kind.VICTORY_CONTEXT)))


func issue_id() -> String:
	return "issue/" + _identity([_binding[4], _binding[0], occurrence, str(kind), award])


func application(already_recorded: bool = false) -> ProfileMutation:
	var mutation := ProfileMutation.new()
	mutation.id = "apply/" + key
	mutation.rules = _binding[1]
	mutation.catalog = _binding[2]
	mutation.claims.append("grant-body/" + digest)
	match kind:
		Kind.CURRENCY:
			mutation.deltas[award] = amount
		Kind.DISCOVERY:
			if not already_recorded:
				mutation.claims.append("discovery/" + award)
				mutation.deltas["discovery/" + award] = amount
		Kind.RECIPE:
			if not already_recorded:
				mutation.claims.append(verified_recipe_claim())
		Kind.VICTORY_CONTEXT:
			mutation.claims.append(_victory_context.run)
			mutation.frontier = _victory_context
			mutation.durable_occurrence = _authorization
	return mutation


func verified_recipe_claim() -> String:
	return ProfileProgression.verified_recipe_claim(StringName(award))


func matches_application(receipt_digest: String) -> bool:
	return (receipt_digest == application().record().sha256_text()
		or (kind != Kind.CURRENCY and receipt_digest == application(true).record().sha256_text()))


func sign_acknowledgement(receipt: ProfileStore.Receipt, signer: CryptoKey) -> PackedByteArray:
	if (receipt == null or receipt.status not in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]
			or receipt.id != "apply/" + key or not matches_application(receipt.digest)
			or fingerprint(signer) != _binding[5]):
		return PackedByteArray()
	var body: Array = _binding.duplicate()
	body.append_array([key, digest, receipt.digest])
	return _sign(ACK_DOMAIN, body, signer)


static func open_acknowledgement(bytes: PackedByteArray, binding: Binding) -> Array[String]:
	if binding == null or not binding.is_valid():
		return []
	var contents := _open(ACK_DOMAIN, bytes, binding.recipient_key)
	if contents.size() != 9 or contents.slice(0, 6) != binding.fields():
		return []
	var facts := contents.slice(6)
	for value: String in facts:
		if not ProfileMutation.valid_digest(value):
			return []
	return facts


static func fingerprint(key_value: CryptoKey) -> String:
	return NativeJoinChallenge.key_fingerprint(key_value).hex_encode()


static func binding_id(run: String, recipient: String) -> String:
	return BINDING_PREFIX + _identity([run, recipient])


static func application_id(binding: Binding, source: String, award_kind: Kind, award_id: String) -> String:
	if binding == null or not binding.is_valid() or not valid_field(source) or not valid_field(award_id):
		return ""
	return "apply/" + _award_key(binding.fields(), source, str(award_kind), award_id)


static func _award_key(fields: Array[String], source: String, kind: String, award: String) -> String:
	return _identity([fields[4], fields[0], source, kind, award, fields[3], fields[5]])


static func valid_field(value: String) -> bool:
	return value.length() <= 96 and ProfileMutation.valid_id(value)


static func _valid_award(award_kind: Kind, award_id: String, value: Quantity) -> bool:
	if award_kind not in Kind.values() or not valid_field(award_id) or value == null or value.sign_value <= 0:
		return false
	if award_kind == Kind.CURRENCY:
		return award_id.begins_with("currency/")
	if award_kind == Kind.VICTORY_CONTEXT and award_id != VICTORY_CONTEXT_ID:
		return false
	return value.compare(Quantity.from_count(1)) == 0 and (award_kind != Kind.RECIPE or not award_id.contains("/"))


static func _identity(fields: Array) -> String:
	return JSON.stringify([VERSION, fields]).sha256_text()


static func _sign(domain: String, fields: Array, key_value: CryptoKey) -> PackedByteArray:
	if key_value == null or key_value.is_public_only():
		return PackedByteArray()
	var payload := JSON.stringify(fields).to_utf8_buffer()
	if payload.is_empty() or payload.size() > MAX_BODY:
		return PackedByteArray()
	var signed := Crypto.new().sign(HashingContext.HASH_SHA256, _hash(domain, payload), key_value)
	if signed.is_empty() or signed.size() > MAX_SIGNATURE:
		return PackedByteArray()
	var bytes := PackedByteArray([VERSION, 0, 0])
	bytes.encode_u16(1, payload.size())
	bytes.append_array(payload)
	bytes.append_array(signed)
	return bytes


static func _open(domain: String, bytes: PackedByteArray, key_value: CryptoKey) -> Array[String]:
	var length := _payload_length(bytes)
	if key_value == null or length == 0:
		return []
	var payload := bytes.slice(HEADER, HEADER + length)
	var signature := bytes.slice(HEADER + length)
	if not Crypto.new().verify(HashingContext.HASH_SHA256, _hash(domain, payload), signature, key_value):
		return []
	return _read_fields(payload)


static func _payload_length(bytes: PackedByteArray) -> int:
	if bytes.size() <= HEADER or bytes.size() > MAX_BYTES or bytes[0] != VERSION:
		return 0
	var length := bytes.decode_u16(1)
	var signature_length := bytes.size() - HEADER - length
	return length if 0 < length and length <= MAX_BODY and 0 < signature_length and signature_length <= MAX_SIGNATURE else 0


static func _read_fields(payload: PackedByteArray) -> Array[String]:
	var serialized := payload.get_string_from_utf8()
	var fields: Variant = JSON.parse_string(serialized)
	if not fields is Array or JSON.stringify(fields).to_utf8_buffer() != payload:
		return []
	var checked: Array[String] = []
	for entry: Variant in fields:
		if not entry is String:
			return []
		checked.append(entry)
	return checked


static func _hash(domain: String, bytes: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update((domain + "\n").to_utf8_buffer())
	context.update(bytes)
	return context.finish()
