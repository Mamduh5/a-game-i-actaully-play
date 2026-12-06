class_name SharedPreparationFrame
extends RefCounted
## One preparation image and its exact acknowledgement for the original guest binding.

const VERSION := 1
const OFFER := 1
const ACK := 2
const DIGEST_SIZE := 32
const HEADER_SIZE := 2 + DIGEST_SIZE


static func offer(preparation: RunPreparation, binding: PackedByteArray) -> PackedByteArray:
	if preparation == null or binding.size() != DIGEST_SIZE:
		return PackedByteArray()
	var saved := preparation.checkpoint()
	var upgrades: Array[int] = []
	for stat: StringName in RunPreparation.UPGRADE_STATS:
		upgrades.append(preparation.upgrade_basis_points(stat))
	var fields := [String(preparation.hero), String(preparation.weapon), _strings(saved[2]),
		_strings(saved[3]), _strings(saved[4]), upgrades]
	var body := PackedByteArray([VERSION, OFFER]) + binding + JSON.stringify(fields).to_utf8_buffer()
	return body if body.size() <= ReplicationMessage.MAX_BODY else PackedByteArray()


static func read_offer(body: PackedByteArray, binding: PackedByteArray, catalog: DefinitionCatalog) -> RunPreparation:
	if (catalog == null or not _matches(body, OFFER, binding)
			or body.size() <= HEADER_SIZE or body.size() > ReplicationMessage.MAX_BODY):
		return null
	var parser := JSON.new()
	if parser.parse(body.slice(HEADER_SIZE).get_string_from_utf8()) != OK:
		return null
	var fields: Variant = parser.data
	if (not fields is Array or fields.size() != 6 or not fields[0] is String or not fields[1] is String
			or not ProfileGrant.valid_field(fields[0]) or not ProfileGrant.valid_field(fields[1])):
		return null
	var runes: Variant = _read_ids(fields[2], catalog, RunPreparation.RUNE_SLOTS, true)
	var candidates: Variant = _read_ids(fields[3], catalog, RunPreparation.CANDIDATE_SLOTS, true)
	var access: Variant = _read_ids(fields[4], catalog, ReplicationMessage.MAX_BODY, false)
	if (runes == null or candidates == null or access == null or runes.size() != RunPreparation.RUNE_SLOTS
			or candidates.size() != RunPreparation.CANDIDATE_SLOTS):
		return null
	var unlocked: Dictionary[StringName, bool] = {}
	for id: StringName in access:
		if unlocked.has(id) or catalog.lookup(id).kind not in ProfileProgression.PREPARATION_KINDS:
			return null
		unlocked[id] = true
	var values: Variant = fields[5]
	if not values is Array or values.size() != RunPreparation.UPGRADE_STATS.size():
		return null
	var upgrades: Dictionary[StringName, int] = {}
	for index: int in values.size():
		var amount: Variant = values[index]
		if (not (amount is float or amount is int) or not is_finite(amount)
				or amount < 0 or amount > RunPreparation.UPGRADE_CAP_BASIS_POINTS or amount != floorf(amount)):
			return null
		if amount > 0:
			upgrades[RunPreparation.UPGRADE_STATS[index]] = int(amount)
	var preparation := RunPreparation.select(catalog, StringName(fields[0]), StringName(fields[1]),
		runes, candidates, unlocked, upgrades)
	return preparation if offer(preparation, binding) == body else null


static func acknowledgement(accepted_offer: PackedByteArray, binding: PackedByteArray) -> PackedByteArray:
	if not _matches(accepted_offer, OFFER, binding):
		return PackedByteArray()
	return PackedByteArray([VERSION, ACK]) + binding + accepted_offer.hex_encode().sha256_buffer()


static func _matches(body: PackedByteArray, stage: int, binding: PackedByteArray) -> bool:
	return (body.size() >= HEADER_SIZE and binding.size() == DIGEST_SIZE
		and body[0] == VERSION and body[1] == stage and body.slice(2, HEADER_SIZE) == binding)


static func _strings(ids: Array[StringName]) -> Array[String]:
	var result: Array[String] = []
	for id: StringName in ids:
		result.append(String(id))
	return result


static func _read_ids(values: Variant, catalog: DefinitionCatalog, limit: int, allow_blank: bool) -> Variant:
	if not values is Array or values.size() > limit:
		return null
	var result: Array[StringName] = []
	for text: Variant in values:
		if not text is String:
			return null
		if allow_blank and text.is_empty():
			result.append(&"")
		elif ProfileGrant.valid_field(text) and catalog.lookup(StringName(text)) != null:
			result.append(StringName(text))
		else:
			return null
	return result
