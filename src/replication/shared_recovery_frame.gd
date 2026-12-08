class_name SharedRecoveryFrame
extends RefCounted
## Each stage identifies the exact filtered publication observed by the recipient.

enum Stage { REQUEST = 1, READY = 2, RESUME = 3 }

const DIGEST_BYTES := 32
const CUT_BYTES := 24
const BODY_SIZE := 1 + DIGEST_BYTES + CUT_BYTES + DIGEST_BYTES
const HISTORY_SIZE := 8_192

class History:
	var _index: int
	var _ring: Array[String] = []
	var _sent: Dictionary[String, bool] = {}

	func remember(frontier: SharedRecoveryFrame) -> void:
		var key := frontier.publication_key()
		if key.is_empty() or _sent.has(key):
			return
		if _ring.size() < HISTORY_SIZE:
			_ring.append(key)
		else:
			_sent.erase(_ring[_index])
			_ring[_index] = key
			_index = (_index + 1) % HISTORY_SIZE
		_sent[key] = true

	func contains(frontier: SharedRecoveryFrame) -> bool:
		return frontier != null and _sent.has(frontier.publication_key())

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
	if run.is_empty() or not valid() or step < Stage.REQUEST or step > Stage.RESUME:
		return PackedByteArray()
	var ids := PackedByteArray()
	ids.resize(CUT_BYTES)
	ids.encode_s64(0, epoch)
	ids.encode_s64(8, tick)
	ids.encode_s64(16, baseline)
	var body := PackedByteArray([step]) + String(run).sha256_buffer() + ids + digest
	return ReplicationMessage.pack(ReplicationMessage.Kind.RUN_RECOVERY, body)


static func read(bytes: PackedByteArray, run: StringName) -> SharedRecoveryFrame:
	const CUT_START := 1 + DIGEST_BYTES
	const DIGEST_START := CUT_START + CUT_BYTES
	if (run.is_empty() or bytes.size() != BODY_SIZE or bytes[0] < Stage.REQUEST or bytes[0] > Stage.RESUME
			or bytes.slice(1, CUT_START) != String(run).sha256_buffer()):
		return null
	var result := SharedRecoveryFrame.new()
	result.stage = bytes[0] as Stage
	result.epoch = bytes.decode_s64(CUT_START)
	result.tick = bytes.decode_s64(CUT_START + 8)
	result.baseline = bytes.decode_s64(CUT_START + 16)
	result.digest = bytes.slice(DIGEST_START)
	return result if result.valid() else null
