class_name SoloReplayInputs
extends RefCounted
## Retains the closed prefix of the local router for detached discovery verification.
## The profile transaction that consumes the image owns durability.

const VERSION := 1
const RESOLVED_VERSION := 2
const COMPRESSED_VERSION := 3
const COMPRESSED_RESOLVED_VERSION := 4
# Recipe proofs keep the base format and bind the full derived fact sequence.
const RECIPE_WITNESS := 8
const MAX_TICKS := RunParty.COLLAPSE_TICK * 2
const INPUT_BLOCK_BYTES := 256 * 1024
const MAX_EXPANDED_INPUT_BYTES := 64 * 1024 * 1024
const MAX_INPUT_BLOCKS := 512
const ARRAY_HEADER_BYTES := 8

var _catalog: DefinitionCatalog
var _through: int
var _staged_tick: int
var _inputs: Array[Array] = []
var _input_bytes := ARRAY_HEADER_BYTES
var _blocks: Array[Array] = []
var _compressed_bytes: int
var _expanded_bytes: int
var _facts: Array[Dictionary] = []
var _fact_bytes: int
var _complete := true
var _capacity_exhausted := false
var _has_recipe_facts := false


func _init(catalog: DefinitionCatalog = null) -> void:
	_catalog = catalog


func capture(encounter: StarterEncounter, seat: StringName) -> void:
	if not _complete:
		return
	var frame := encounter.closed_input_frame()
	var tick: int = frame.get("tick", -1)
	if tick == _staged_tick:
		_staged_tick = 0
		return
	if frame.is_empty() or not encounter.fault().is_empty():
		_invalidate()
		return
	_capture(frame["epoch"], frame.merged(encounter.closed_result()), seat)


func stage(opening: PackedByteArray, epoch: int, observation: Dictionary, seat: StringName, witness: String) -> PackedByteArray:
	_capture(epoch, observation, seat)
	_staged_tick = observation["tick"]
	var proof := _encode(RESOLVED_VERSION, opening, witness)
	if proof.is_empty() and _complete and ProfileMutation.valid_digest(witness):
		_invalidate(true)
	return proof


func capacity_exhausted() -> bool:
	return _capacity_exhausted


func _capture(epoch: int, observation: Dictionary, seat: StringName) -> void:
	if not _complete:
		return
	var tick: int = observation["tick"]
	if (tick != _through + 1
			or not observation["conflicts"].is_empty() or not observation["overflowed"].is_empty()
			or observation["accepted"].size() > PlayerInputRouter.MAX_PENDING):
		_invalidate()
		return
	var request: Dictionary = observation.get("reward_request", {})
	for facts: Dictionary in observation["accepted"]:
		if facts.get("seat") != seat or facts.has("reliable"):
			_invalidate()
			return
	if tick > MAX_TICKS:
		_invalidate(true)
		return
	if not request.is_empty() or not observation["accepted"].is_empty():
		var row := [tick, epoch, observation["accepted"], request]
		var row_bytes := var_to_bytes(row).size()
		if (row_bytes + ARRAY_HEADER_BYTES > INPUT_BLOCK_BYTES
				or (_input_bytes + row_bytes > INPUT_BLOCK_BYTES and not _seal_input_block())):
			_invalidate(true)
			return
		_inputs.append(row)
		_input_bytes += row_bytes
	for fact: Dictionary in facts_for(observation, seat, _catalog):
		_has_recipe_facts = _has_recipe_facts or fact.has("recipe")
		_facts.append(fact)
		_fact_bytes += var_to_bytes(fact).size()
	if (_expanded_bytes + _input_bytes > MAX_EXPANDED_INPUT_BYTES
			or _compressed_bytes + _fact_bytes > ProfileMutation.MAX_BYTES):
		_invalidate(true)
		return
	_through = tick


func image(opening: PackedByteArray, encounter: StarterEncounter) -> PackedByteArray:
	if not _complete or _through <= 0 or _through != encounter.next_tick() - 1:
		return PackedByteArray()
	return _encode(VERSION, opening, encounter.solo_replay_witness())


func _encode(version: int, opening: PackedByteArray, witness: String) -> PackedByteArray:
	if not _complete or witness.is_empty():
		return PackedByteArray()
	var input_rows := _inputs
	if not _blocks.is_empty():
		var blocks := _blocks.duplicate()
		if not _inputs.is_empty():
			var tail := _compress_inputs()
			if tail.is_empty() or blocks.size() == MAX_INPUT_BLOCKS:
				return PackedByteArray()
			blocks.append(tail)
		input_rows = blocks
		version = COMPRESSED_RESOLVED_VERSION if version == RESOLVED_VERSION else COMPRESSED_VERSION
	if _has_recipe_facts:
		version |= RECIPE_WITNESS
		witness = _recipe_witness(witness, _facts)
	var bytes := var_to_bytes([version, opening, input_rows, _facts, witness])
	return bytes if bytes.size() <= ProfileMutation.MAX_BYTES else PackedByteArray()


func _compress_inputs() -> Array:
	var raw := var_to_bytes(_inputs)
	if raw.size() > INPUT_BLOCK_BYTES:
		return []
	var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	return [raw.size(), packed] if not packed.is_empty() else []


func _seal_input_block() -> bool:
	var block := _compress_inputs()
	if block.is_empty() or _blocks.size() >= MAX_INPUT_BLOCKS - 1:
		return false
	_blocks.append(block)
	_compressed_bytes += var_to_bytes(block).size()
	_expanded_bytes += block[0]
	_inputs.clear()
	_input_bytes = ARRAY_HEADER_BYTES
	return true


static func restore_image(image_bytes: PackedByteArray, through: int) -> Array:
	if through <= 0 or through > MAX_TICKS or image_bytes.is_empty() or image_bytes.size() > ProfileMutation.MAX_BYTES:
		return []
	var saved: Variant = bytes_to_var(image_bytes)
	if (not saved is Array or saved.size() != 5 or not saved[0] is int
			or (saved[0] & ~RECIPE_WITNESS) not in [VERSION, RESOLVED_VERSION, COMPRESSED_VERSION, COMPRESSED_RESOLVED_VERSION]
			or not saved[1] is PackedByteArray or saved[1].is_empty() or not saved[2] is Array
			or saved[2].size() > through or not saved[3] is Array
			or not saved[4] is String or not ProfileMutation.valid_digest(saved[4])):
		return []
	if (saved[0] & ~RECIPE_WITNESS) in [COMPRESSED_VERSION, COMPRESSED_RESOLVED_VERSION] and not _valid_blocks(saved[2]):
		return []
	return saved


static func _valid_blocks(blocks: Array) -> bool:
	if blocks.is_empty() or blocks.size() > MAX_INPUT_BLOCKS:
		return false
	var expanded_bytes := 0
	for block: Variant in blocks:
		if (not block is Array or block.size() != 2 or not block[0] is int
				or block[0] <= ARRAY_HEADER_BYTES or block[0] > INPUT_BLOCK_BYTES
				or not block[1] is PackedByteArray or block[1].is_empty()):
			return false
		expanded_bytes += block[0]
	return expanded_bytes <= MAX_EXPANDED_INPUT_BYTES


static func _read_block(block: Array) -> Array:
	var raw: PackedByteArray = block[1].decompress(block[0], FileAccess.COMPRESSION_ZSTD)
	if raw.size() != block[0]:
		return []
	var rows: Variant = bytes_to_var(raw)
	if not rows is Array or var_to_bytes(rows) != raw:
		return []
	return rows


## The caller supplies an unpublished encounter built from the committed opening.
static func replay(encounter: StarterEncounter, run: StringName, seat: StringName,
		end_epoch: int, through: int, image_fields: Array, catalog: DefinitionCatalog = null) -> Dictionary:
	var version: int = image_fields[0] & ~RECIPE_WITNESS
	var has_recipes: bool = (image_fields[0] & RECIPE_WITNESS) != 0
	var compressed := version in [COMPRESSED_VERSION, COMPRESSED_RESOLVED_VERSION]
	var before_publication := version in [RESOLVED_VERSION, COMPRESSED_RESOLVED_VERSION]
	var blocks: Array = image_fields[2] if compressed else []
	var rows: Array = [] if compressed else image_fields[2]
	var facts: Array[Dictionary] = []
	var resolved := {}
	if before_publication:
		encounter._solo_discovery_gate = func(epoch: int, observation: Dictionary, witness: Callable,
				_victory: ProfileMutation) -> bool:
			if observation["tick"] == through:
				resolved["epoch"] = epoch
				resolved["witness"] = witness.call()
			return true
	var index := 0
	var block_index := 0
	for tick: int in range(1, through + 1):
		if index == rows.size() and block_index < blocks.size():
			rows = _read_block(blocks[block_index])
			if rows.is_empty():
				return {}
			index = 0
			block_index += 1
		if index < rows.size():
			var next: Variant = rows[index]
			if (not next is Array or next.size() != 4 or not next[0] is int
					or next[0] < tick or next[0] > through):
				return {}
			if next[0] == tick:
				if not _admit_row(encounter, run, seat, tick, next):
					return {}
				index += 1
		if not encounter.close_tick() or not encounter.fault().is_empty():
			return {}
		facts.append_array(facts_for(encounter.closed_result(), seat, catalog if has_recipes else null))
	if index != rows.size() or block_index != blocks.size() or facts != image_fields[3]:
		return {}
	if before_publication and resolved.get("epoch") != end_epoch:
		return {}
	if not before_publication and not encounter.belongs_to(run, end_epoch):
		return {}
	var witness: String = resolved.get("witness", "") if before_publication else encounter.solo_replay_witness()
	var recipes := facts.filter(func(fact: Dictionary) -> bool: return fact.has("recipe"))
	if witness.is_empty() or has_recipes != (not recipes.is_empty()):
		return {}
	if has_recipes:
		witness = _recipe_witness(witness, facts)
	if witness != image_fields[4]:
		return {}
	var result := {"tick": through, "epoch": end_epoch,
		"discoveries": facts.filter(func(fact: Dictionary) -> bool: return fact.has("discovery")),
		"witness": witness}
	if has_recipes:
		result["recipes"] = recipes
	return result


static func _admit_row(encounter: StarterEncounter, run: StringName, seat: StringName, tick: int, row: Array) -> bool:
	if (not row[1] is int or not encounter.belongs_to(run, row[1])
			or not row[2] is Array or row[2].size() > PlayerInputRouter.MAX_PENDING
			or not row[3] is Dictionary or (row[2].is_empty() and row[3].is_empty())):
		return false
	var previous := 0
	for facts: Variant in row[2]:
		var intent := RunIntent.from_receipt(run, row[1], tick, facts)
		if (intent == null or intent.reliable or intent.sequence <= previous
				or encounter.submit(seat, intent) != RunAuthority.Admission.QUEUED):
			return false
		previous = intent.sequence
	return row[3].is_empty() or encounter.replay_local_reward(seat, row[3])


static func _recipe_witness(witness: String, facts: Array[Dictionary]) -> String:
	return ProfileMutation.sha256(var_to_bytes([witness, facts]))


static func facts_for(closed: Dictionary, seat: StringName,
		catalog: DefinitionCatalog = null) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for outcome: Dictionary in closed["outcomes"]:
		var fact: Variant = outcome.get("discovery")
		if fact is Dictionary and fact.get("owner") == seat:
			result.append(fact)
		if (catalog == null or outcome.get("seat") != seat
				or outcome.get("selection") != RunRewardQueue.Selection.APPLIED):
			continue
		var form := catalog.lookup(outcome["choice"])
		if form != null and form.kind in [CatalogEntry.Kind.EVOLUTION, CatalogEntry.Kind.FUSION]:
			result.append({"owner": seat, "recipe": form.id, "ordinal": outcome["reward"], "tick": closed["tick"]})
	return result


func _invalidate(capacity := false) -> void:
	_complete = false
	_capacity_exhausted = capacity
	_inputs.clear()
	_blocks.clear()
	_facts.clear()
