class_name ProfileMutation
extends RefCounted
## A trusted progression request. The caller owns authorization and stable IDs.

const MAX_ID_BYTES := 512
const MAX_BYTES := 1024 * 1024
const MAX_ITEMS := 64
const MAX_OCCURRENCE_BYTES := 64 * 1024
const OCCURRENCE_REQUEST := 3

class Frontier:
	var run: String
	var epoch: int
	var tick: int
	var image: PackedByteArray

class Grant:
	var key: String
	var recipient: String
	var envelope: PackedByteArray

var id: String
var rules: String
var catalog: String
var deltas: Dictionary[String, Quantity] = {}
var claims: Array[String] = []
var grants: Array[Grant] = []
var acknowledgements: Dictionary[String, String] = {}
var frontier: Frontier
var grant_binding: ProfileGrant.Binding
## Immutable source bytes for an important award whose frontier can advance.
var durable_occurrence: PackedByteArray


static func retain_binding(binding: ProfileGrant.Binding) -> ProfileMutation:
	var mutation := ProfileMutation.new()
	mutation.id = ProfileGrant.binding_id(binding.run, binding.recipient)
	mutation.rules = binding.rules
	mutation.catalog = binding.catalog
	mutation.grant_binding = binding
	return mutation


static func restore_binding(request: Variant) -> ProfileGrant.Binding:
	if not request is Array or request.size() != 10 or request[0] != 2:
		return null
	var bound := ProfileGrant.Binding.restore(request[9])
	if bound == null or JSON.parse_string(retain_binding(bound).record()) != request:
		return null
	return bound


## Preserve exact deltas and payload digests for replay and backup validation.
func record() -> String:
	if not valid_id(id) or not valid_id(rules) or not valid_id(catalog):
		return ""
	if deltas.size() > MAX_ITEMS or claims.size() > MAX_ITEMS or grants.size() > MAX_ITEMS or acknowledgements.size() > MAX_ITEMS:
		return ""
	var amounts := {}
	for account: String in deltas:
		var delta := deltas[account]
		if not valid_id(account) or delta == null:
			return ""
		amounts[account] = QuantityCodec.encode(delta).hex_encode()
	var unique_claims := {}
	for claim: String in claims:
		if not valid_id(claim) or unique_claims.has(claim):
			return ""
		unique_claims[claim] = true
	var grant_digests := {}
	if (not durable_occurrence.is_empty() and (durable_occurrence.size() > MAX_OCCURRENCE_BYTES
			or frontier == null or unique_claims.is_empty() or grant_binding != null)):
		return ""
	var payload_size := durable_occurrence.size() * 2
	for grant: Grant in grants:
		if (grant == null or not valid_id(grant.key) or not valid_id(grant.recipient)
				or grant.envelope.is_empty() or grant_digests.has(grant.key) or acknowledgements.has(grant.key)):
			return ""
		payload_size += grant.envelope.size()
		if payload_size > MAX_BYTES:
			return ""
		grant_digests[grant.key] = [grant.recipient, sha256(grant.envelope)]
	for key: String in acknowledgements:
		if not valid_id(key) or not valid_digest(acknowledgements[key]):
			return ""
	var saved: Array = []
	if frontier != null:
		if (not valid_id(frontier.run) or frontier.epoch <= 0 or frontier.tick < 0
				or frontier.tick > RunAuthority.MAX_TICK or frontier.image.is_empty()
				or frontier.image.size() > MAX_BYTES - payload_size):
			return ""
		saved = [frontier.run, str(frontier.epoch), str(frontier.tick), sha256(frontier.image)]
	var request: Array = [1, id, rules, catalog, amounts, unique_claims, grant_digests, acknowledgements, saved]
	if grant_binding != null:
		var bound := grant_binding.record()
		if (bound.is_empty() or id != ProfileGrant.binding_id(grant_binding.run, grant_binding.recipient)
				or rules != grant_binding.rules or catalog != grant_binding.catalog
				or not (deltas.is_empty() and claims.is_empty() and grants.is_empty()
					and acknowledgements.is_empty() and frontier == null)):
			return ""
		request[0] = 2
		request.append(bound)
	elif id.begins_with(ProfileGrant.BINDING_PREFIX):
		return ""
	elif not durable_occurrence.is_empty():
		request[0] = OCCURRENCE_REQUEST
		request.append(durable_occurrence.hex_encode())
	return JSON.stringify(request, "", true)


## Decode bounded occurrence bytes from an immutable receipt request.
static func read_occurrence(request: Array) -> PackedByteArray:
	if (request.size() != 10 or request[0] != OCCURRENCE_REQUEST
			or not request[5] is Dictionary or request[5].is_empty()
			or not request[8] is Array or request[8].size() != 4):
		return PackedByteArray()
	var value: Variant = request[9]
	if (not value is String or value.is_empty() or value.length() % 2 != 0
			or value.length() > MAX_OCCURRENCE_BYTES * 2):
		return PackedByteArray()
	var bytes: PackedByteArray = value.hex_decode()
	return bytes if bytes.hex_encode() == value else PackedByteArray()


static func is_standard_request(request: Variant) -> bool:
	return (request is Array and ((request.size() == 9 and request[0] == 1)
		or not read_occurrence(request).is_empty()))


static func valid_id(value: String) -> bool:
	if value.is_empty() or value.length() > MAX_ID_BYTES:
		return false
	for byte: int in value.to_utf8_buffer():
		if byte < 33 or byte > 126:
			return false
	return true


static func valid_digest(value: String) -> bool:
	if value.length() != 64:
		return false
	for byte: int in value.to_utf8_buffer():
		if not ((byte >= 48 and byte <= 57) or (byte >= 97 and byte <= 102)):
			return false
	return true


static func sha256(bytes: PackedByteArray) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish().hex_encode()
