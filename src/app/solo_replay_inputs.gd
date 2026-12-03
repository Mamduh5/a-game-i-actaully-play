class_name SoloReplayInputs
extends RefCounted
## Retains the closed prefix of the local router for detached discovery verification.
## The profile transaction that consumes the image owns durability.

const VERSION := 1
const MAX_TICKS := RunParty.COLLAPSE_TICK * 2

var _through: int
var _encoded_bytes: int
var _inputs: Array[Array] = []
var _discoveries: Array[Dictionary] = []
var _complete := true


func capture(encounter: StarterEncounter, seat: StringName) -> void:
	if not _complete:
		return
	var frame := encounter.closed_input_frame()
	var tick: int = frame.get("tick", -1)
	if (tick != _through + 1 or tick > MAX_TICKS
			or not frame["conflicts"].is_empty() or not frame["overflowed"].is_empty()
			or frame["accepted"].size() > PlayerInputRouter.MAX_PENDING
			or not encounter.fault().is_empty()):
		_invalidate()
		return
	var closed := encounter.closed_result()
	var request: Dictionary = closed.get("reward_request", {})
	for facts: Dictionary in frame["accepted"]:
		if facts.get("seat") != seat or facts.has("reliable"):
			_invalidate()
			return
	if not request.is_empty() or not frame["accepted"].is_empty():
		var row := [tick, frame["epoch"], frame["accepted"], request]
		_inputs.append(row)
		_encoded_bytes += var_to_bytes(row).size()
	for fact: Dictionary in _facts(closed, seat):
		_discoveries.append(fact)
		_encoded_bytes += var_to_bytes(fact).size()
	if _encoded_bytes > ProfileMutation.MAX_BYTES:
		_invalidate()
		return
	_through = tick


func image(opening: PackedByteArray, encounter: StarterEncounter) -> PackedByteArray:
	if not _complete or _through <= 0 or _through != encounter.next_tick() - 1:
		return PackedByteArray()
	var witness := encounter.solo_replay_witness()
	if witness.is_empty():
		return PackedByteArray()
	var bytes := var_to_bytes([VERSION, opening, _inputs, _discoveries, witness])
	return bytes if bytes.size() <= ProfileMutation.MAX_BYTES else PackedByteArray()


static func restore_image(image_bytes: PackedByteArray, through: int) -> Array:
	if through <= 0 or through > MAX_TICKS or image_bytes.is_empty() or image_bytes.size() > ProfileMutation.MAX_BYTES:
		return []
	var saved: Variant = bytes_to_var(image_bytes)
	if (not saved is Array or saved.size() != 5 or not saved[0] is int or saved[0] != VERSION
			or not saved[1] is PackedByteArray or saved[1].is_empty() or not saved[2] is Array
			or saved[2].size() > through or not saved[3] is Array
			or not saved[4] is String or not ProfileMutation.valid_digest(saved[4])):
		return []
	return saved


## The caller supplies an unpublished encounter built from the committed opening.
static func replay(encounter: StarterEncounter, run: StringName, seat: StringName,
		end_epoch: int, through: int, image_fields: Array) -> Dictionary:
	var rows: Array = image_fields[2]
	var discovered: Array[Dictionary] = []
	var index := 0
	for tick: int in range(1, through + 1):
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
		discovered.append_array(_facts(encounter.closed_result(), seat))
	if (index != rows.size() or not encounter.belongs_to(run, end_epoch) or discovered != image_fields[3]
			or encounter.solo_replay_witness() != image_fields[4]):
		return {}
	return {"tick": through, "epoch": end_epoch, "discoveries": discovered, "witness": image_fields[4]}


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


static func _facts(closed: Dictionary, seat: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for outcome: Dictionary in closed["outcomes"]:
		var fact: Variant = outcome.get("discovery")
		if fact is Dictionary and fact.get("owner") == seat:
			result.append(fact)
	return result


func _invalidate() -> void:
	_complete = false
	_inputs.clear()
	_discoveries.clear()
