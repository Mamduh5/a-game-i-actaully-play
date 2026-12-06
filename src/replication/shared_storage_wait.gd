class_name SharedStorageWait
extends RefCounted
## A reliable presentation notice for the last published run tick.

const RUN_BYTES := 32
const HEADER := RUN_BYTES + 16

var epoch: int
var tick: int
var pending: Quantity


static func pack(run: StringName, epoch_id: int, tick_id: int, amount: Quantity) -> PackedByteArray:
	if run.is_empty() or epoch_id < 1 or tick_id < 0 or tick_id > RunAuthority.MAX_TICK or not _valid(amount):
		return PackedByteArray()
	var bytes := String(run).sha256_buffer()
	bytes.resize(HEADER)
	bytes.encode_s64(RUN_BYTES, epoch_id)
	bytes.encode_s64(RUN_BYTES + 8, tick_id)
	bytes.append_array(QuantityCodec.encode(amount))
	return ReplicationMessage.pack(ReplicationMessage.Kind.RUN_STORAGE_WAIT, bytes)


static func read(bytes: PackedByteArray, run: StringName) -> SharedStorageWait:
	if run.is_empty() or bytes.size() <= HEADER or bytes.slice(0, RUN_BYTES) != String(run).sha256_buffer():
		return null
	var notice := SharedStorageWait.new()
	notice.epoch = bytes.decode_s64(RUN_BYTES)
	notice.tick = bytes.decode_s64(RUN_BYTES + 8)
	var encoded := bytes.slice(HEADER)
	notice.pending = QuantityCodec.decode(encoded)
	if (notice.epoch < 1 or notice.tick < 0 or notice.tick > RunAuthority.MAX_TICK or not _valid(notice.pending)
			or QuantityCodec.encode(notice.pending) != encoded):
		return null
	return notice


static func _valid(amount: Quantity) -> bool:
	return amount != null and amount.sign_value >= 0 and amount.scale == 0
