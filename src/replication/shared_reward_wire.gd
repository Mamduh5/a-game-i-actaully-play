class_name SharedRewardWire
extends RefCounted
## Reliable messages for one original run and one published world epoch.
## The authenticated direction identifies the recipient. There is no seat field.

enum Stage { OFFER = 1, CHOICE = 2, RESULT = 3 }

const VERSION := 1
const EPOCH_OFFSET := 34
const ORDINAL_OFFSET := 42
const HEADER_SIZE := 50
const RESULT_HEADER_SIZE := 9
const MAX_OPTION_BYTES := 96
const MAX_RETAINED_PUBLICATIONS := 1_024

class Publication:
	var tick: int
	var stage: Stage
	var ordinal: int
	var digest: String

class PublicationHistory:
	var _entries: Array[Array] = []
	var _intact := true

	static func from_verified(epoch: int, publications: Array[Publication]) -> PublicationHistory:
		var history := PublicationHistory.new()
		for entry: Publication in publications:
			history._entries.append([epoch, entry.tick, entry.stage, entry.ordinal, entry.digest])
		return history

	func remember(packet: PackedByteArray, stage: Stage, run: StringName, epoch: int, tick: int) -> void:
		if not _intact:
			return
		var native := NativeSessionFrame.new()
		native.kind = NativeSessionFrame.Kind.RELIABLE
		native.payload = packet
		var reward := SharedRewardWire.read(native, stage, run, epoch)
		if reward == null or _entries.size() >= MAX_RETAINED_PUBLICATIONS:
			_intact = false
			return
		_entries.append([epoch, tick, stage, reward.ordinal, ProfileMutation.sha256(packet)])

	func image() -> PackedByteArray:
		return var_to_bytes(_entries) if _intact else PackedByteArray()

var ordinal: int
var body: PackedByteArray


static func published_through(bytes: PackedByteArray, epoch: int, tick: int) -> Variant:
	if bytes.is_empty() or bytes.size() > ProfileMutation.MAX_BYTES:
		return null
	var entries: Variant = bytes_to_var(bytes)
	if not entries is Array or entries.size() > MAX_RETAINED_PUBLICATIONS:
		return null
	var result: Array[Publication] = []
	var previous_tick := 0
	for row: Variant in entries:
		if (not row is Array or row.size() != 5 or not row[0] is int or row[0] != epoch
				or not row[1] is int or row[1] < previous_tick or row[1] > tick
				or not row[2] is int or row[2] not in [Stage.OFFER, Stage.RESULT]
				or not row[3] is int or not RunIntent.valid_reward(row[3], &"")
				or not row[4] is String or not ProfileMutation.valid_digest(row[4])):
			return null
		var entry := Publication.new()
		entry.tick = row[1]
		entry.stage = row[2] as Stage
		entry.ordinal = row[3]
		entry.digest = row[4]
		result.append(entry)
		previous_tick = entry.tick
	return result


static func offer(run: StringName, epoch: int, reward: RunRewardQueue.Offer) -> PackedByteArray:
	var options: Array = []
	for id: StringName in reward.options:
		options.append([String(id), reward.options[id]])
	var data := [str(reward.earned_at), reward.kind, String(reward.evolution), String(reward.fusion), options]
	return _pack(Stage.OFFER, run, epoch, reward.ordinal, JSON.stringify(data).to_utf8_buffer())


func read_offer(catalog: DefinitionCatalog) -> RunRewardQueue.Offer:
	var parser := JSON.new()
	if catalog == null or parser.parse(body.get_string_from_ascii()) != OK:
		return null
	var data: Variant = parser.data
	if (not data is Array or data.size() != 5 or not data[1] is float
			or data[1] < RunRewardQueue.Kind.POWER or data[1] > RunRewardQueue.Kind.UTILITY
			or data[1] != floor(data[1]) or not data[2] is String
			or not data[3] is String or not data[4] is Array
			or data[4].is_empty() or data[4].size() > RunRewardQueue.ORDINARY_OPTIONS + 2):
		return null
	var result := RunRewardQueue.Offer.new()
	result.ordinal = ordinal
	result.earned_at = RecipientView._unsigned(data[0], RunAuthority.MAX_TICK)
	if result.earned_at < 0 or not _bonus(catalog, data[2], CatalogEntry.Kind.EVOLUTION) or not _bonus(catalog, data[3], CatalogEntry.Kind.FUSION):
		return null
	result.kind = int(data[1]) as RunRewardQueue.Kind
	result.evolution = StringName(data[2])
	result.fusion = StringName(data[3])
	var ordinary := 0
	for row: Variant in data[4]:
		if (not row is Array or row.size() != 2 or not row[0] is String or not ProfileGrant.valid_field(row[0])
				or not row[1] is float or row[1] < 1 or row[1] > RunRewardQueue.MAX_RANK or row[1] != floor(row[1])):
			return null
		var id := StringName(row[0])
		var step := int(row[1])
		if result.options.has(id):
			return null
		if id == result.evolution or id == result.fusion:
			if step != 1:
				return null
		else:
			if not _ordinary_option(catalog, result.kind, id, step):
				return null
			ordinary += 1
		result.options[id] = step
	if (ordinary < 1 or ordinary > RunRewardQueue.ORDINARY_OPTIONS
			or (not result.evolution.is_empty() and not result.options.has(result.evolution))
			or (not result.fusion.is_empty() and not result.options.has(result.fusion))):
		return null
	return result


static func choice(run: StringName, epoch: int, reward_ordinal: int, option: StringName) -> PackedByteArray:
	if not RunIntent.valid_reward(reward_ordinal, option):
		return PackedByteArray()
	return _pack(Stage.CHOICE, run, epoch, reward_ordinal, String(option).to_ascii_buffer())


static func result(run: StringName, epoch: int, outcome: Dictionary) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(RESULT_HEADER_SIZE)
	bytes[0] = outcome["selection"]
	bytes.encode_s64(1, outcome["request_sequence"])
	bytes.append_array(String(outcome["choice"]).to_ascii_buffer())
	return _pack(Stage.RESULT, run, epoch, outcome["reward"], bytes)


func read_choice() -> Variant:
	return _option(body)


func read_result() -> Dictionary:
	if body.size() < RESULT_HEADER_SIZE or body[0] not in RunRewardQueue.Selection.values():
		return {}
	var option: Variant = _option(body.slice(RESULT_HEADER_SIZE))
	var sequence := body.decode_s64(1)
	if option == null or sequence <= 0:
		return {}
	return {"reward": ordinal, "choice": option, "selection": body[0], "request_sequence": sequence}


static func read(frame: NativeSessionFrame, stage: Stage, run: StringName, epoch: int) -> SharedRewardWire:
	var message := ReplicationMessage.read(frame)
	if message == null or message.kind != ReplicationMessage.Kind.RUN_REWARD or epoch <= 0 or run.is_empty():
		return null
	var bytes := message.body
	if (bytes.size() < HEADER_SIZE or bytes[0] != VERSION or bytes[1] != stage
			or bytes.slice(2, EPOCH_OFFSET) != String(run).sha256_buffer() or bytes.decode_s64(EPOCH_OFFSET) != epoch):
		return null
	var reward_ordinal := bytes.decode_s64(ORDINAL_OFFSET)
	if not RunIntent.valid_reward(reward_ordinal, &""):
		return null
	var result_packet := SharedRewardWire.new()
	result_packet.ordinal = reward_ordinal
	result_packet.body = bytes.slice(HEADER_SIZE)
	return result_packet


static func _pack(stage: Stage, run: StringName, epoch: int, reward_ordinal: int,
		payload: PackedByteArray) -> PackedByteArray:
	if run.is_empty() or epoch <= 0 or not RunIntent.valid_reward(reward_ordinal, &""):
		return PackedByteArray()
	var bytes := PackedByteArray([VERSION, stage]) + String(run).sha256_buffer()
	bytes.resize(HEADER_SIZE)
	bytes.encode_s64(EPOCH_OFFSET, epoch)
	bytes.encode_s64(ORDINAL_OFFSET, reward_ordinal)
	return ReplicationMessage.pack(ReplicationMessage.Kind.RUN_REWARD, bytes + payload)


static func _option(bytes: PackedByteArray) -> Variant:
	if bytes.size() > MAX_OPTION_BYTES:
		return null
	for byte: int in bytes:
		if byte < 33 or byte > 126:
			return null
	return StringName(bytes.get_string_from_ascii())


static func _bonus(catalog: DefinitionCatalog, id: String, kind: CatalogEntry.Kind) -> bool:
	if id.is_empty():
		return true
	if not ProfileGrant.valid_field(id):
		return false
	var definition := catalog.lookup(StringName(id))
	return definition != null and definition.kind == kind


static func _ordinary_option(catalog: DefinitionCatalog, kind: RunRewardQueue.Kind, id: StringName, step: int) -> bool:
	match kind:
		RunRewardQueue.Kind.POWER:
			var definition := catalog.lookup(id)
			return definition != null and definition.kind == CatalogEntry.Kind.POWER
		RunRewardQueue.Kind.OVERFLOW:
			return id in RunRewardQueue.OVERFLOW_STATS and step <= RunRewardQueue.OVERFLOW_STEPS.size()
		RunRewardQueue.Kind.UTILITY:
			return id == RunRewardQueue.SHARD_OPTION and step == 1
	return false
