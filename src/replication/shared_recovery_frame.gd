class_name SharedRecoveryFrame
extends RefCounted
## Each stage identifies the exact filtered publication observed by the recipient.

enum Stage { REQUEST = 1, READY = 2, RESUME = 3, GENERATION = 4 }

const DIGEST_BYTES := 32
const CUT_BYTES := 24
const PUBLICATION_BYTES := CUT_BYTES + DIGEST_BYTES
const BODY_SIZE := 1 + DIGEST_BYTES + PUBLICATION_BYTES
const HISTORY_SIZE := 8_192

class History:
	var _index: int
	var _ring: Array[String] = []
	var _sent: Dictionary[String, PackedByteArray] = {}
	var _opening_intact := true

	func remember(frontier: SharedRecoveryFrame) -> void:
		var key := frontier.publication_key() if frontier != null else ""
		if key.is_empty():
			_opening_intact = false
			return
		if _sent.has(key):
			return
		if _ring.size() < HISTORY_SIZE:
			_ring.append(key)
		else:
			_opening_intact = false
			_sent.erase(_ring[_index])
			_ring[_index] = key
			_index = (_index + 1) % HISTORY_SIZE
		_sent[key] = frontier._publication_bytes()

	func contains(frontier: SharedRecoveryFrame) -> bool:
		return frontier != null and _sent.has(frontier.publication_key())

	func opening_image(epoch: int, through: int) -> PackedByteArray:
		if not _opening_intact:
			return PackedByteArray()
		var bytes := PackedByteArray()
		for key: String in _ring:
			bytes.append_array(_sent[key])
		return bytes if not SharedRecoveryFrame.read_opening_image(bytes, epoch, through).is_empty() else PackedByteArray()

var stage: Stage
var epoch: int
var tick: int
var baseline: int
var digest: PackedByteArray


static func publication(view_epoch: int, view_tick: int, view_baseline: int,
		bytes: PackedByteArray) -> SharedRecoveryFrame:
	if bytes.is_empty():
		return null
	var hash_value := HashingContext.new()
	if hash_value.start(HashingContext.HASH_SHA256) != OK or hash_value.update(bytes) != OK:
		return null
	var frame := SharedRecoveryFrame.new()
	frame.epoch = view_epoch
	frame.tick = view_tick
	frame.baseline = view_baseline
	frame.digest = hash_value.finish()
	return frame if frame.valid() else null


func valid() -> bool:
	return epoch > 0 and tick >= 0 and tick <= RunAuthority.MAX_TICK and baseline > 0 and digest.size() == DIGEST_BYTES


func publication_key() -> String:
	return "%d/%d/%d/%s" % [epoch, tick, baseline, digest.hex_encode()] if valid() else ""


func matches(other: SharedRecoveryFrame) -> bool:
	return (other != null and epoch == other.epoch and tick == other.tick
		and baseline == other.baseline and digest == other.digest)


func packet(step: Stage, run: StringName) -> PackedByteArray:
	if run.is_empty() or not valid() or step < Stage.REQUEST or step > Stage.GENERATION:
		return PackedByteArray()
	var body := PackedByteArray([step]) + String(run).sha256_buffer() + _publication_bytes()
	return ReplicationMessage.pack(ReplicationMessage.Kind.RUN_RECOVERY, body)


func _publication_bytes() -> PackedByteArray:
	var ids := PackedByteArray()
	ids.resize(CUT_BYTES)
	ids.encode_s64(0, epoch)
	ids.encode_s64(8, tick)
	ids.encode_s64(16, baseline)
	return ids + digest


static func read(bytes: PackedByteArray, run: StringName) -> SharedRecoveryFrame:
	const CUT_START := 1 + DIGEST_BYTES
	if (run.is_empty() or bytes.size() != BODY_SIZE or bytes[0] < Stage.REQUEST or bytes[0] > Stage.GENERATION
			or bytes.slice(1, CUT_START) != String(run).sha256_buffer()):
		return null
	var result := _read_publication(bytes, CUT_START)
	result.stage = bytes[0] as Stage
	return result if result.valid() else null


## A parked opening retains the first baseline and every distinct view up to the cut.
static func read_opening_image(bytes: PackedByteArray, epoch: int, through: int) -> Array[SharedRecoveryFrame]:
	if bytes.size() > HISTORY_SIZE * PUBLICATION_BYTES or bytes.size() % PUBLICATION_BYTES != 0:
		return []
	var publications: Array[SharedRecoveryFrame] = []
	var previous: SharedRecoveryFrame
	for offset: int in range(0, bytes.size(), PUBLICATION_BYTES):
		var current := _read_publication(bytes, offset)
		if not current.valid() or current.epoch != epoch or current.tick > through:
			return []
		if previous == null:
			if current.tick != 0 or current.baseline != 1:
				return []
		elif (current.tick < previous.tick or current.baseline < previous.baseline
				or current.baseline - previous.baseline > 1
				or (current.tick == previous.tick and current.baseline == previous.baseline)):
			return []
		publications.append(current)
		previous = current
	return publications


static func _read_publication(bytes: PackedByteArray, offset: int) -> SharedRecoveryFrame:
	var result := SharedRecoveryFrame.new()
	result.epoch = bytes.decode_s64(offset)
	result.tick = bytes.decode_s64(offset + 8)
	result.baseline = bytes.decode_s64(offset + 16)
	result.digest = bytes.slice(offset + CUT_BYTES, offset + PUBLICATION_BYTES)
	return result
