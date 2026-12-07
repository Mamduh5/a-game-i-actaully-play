class_name SharedAdmissionSuffix
extends RefCounted
## A bounded segment of closed host admission frames. The enclosing recovery
## record must prove the publication interval and the complete simulation cut.

const FORMAT := &"shared-admission-suffix"
const VERSION := 1
const MAX_FRAMES := 600

var _source: RunAuthority
var _start_tick: int
var _start_digest: String
var _end_digest: String
var _frames: Array[Dictionary] = []
var _frame_bytes: int
var _frame_budget: int


static func begin(source: RunAuthority) -> SharedAdmissionSuffix:
	var start := _shared_checkpoint(source)
	if start.is_empty():
		return null
	var suffix := SharedAdmissionSuffix.new()
	suffix._source = source
	suffix._start_tick = start["tick"]
	suffix._start_digest = _checkpoint_digest(start)
	var header := var_to_bytes([FORMAT, VERSION, suffix._start_tick,
		suffix._start_digest, suffix._start_digest, suffix._frames])
	suffix._frame_budget = ProfileMutation.MAX_BYTES - header.size()
	return suffix


## The owner calls once after the entire causal cut closes. Keep idle frames
## because they still advance simulation and can carry retired input cursors.
func append_closed_frame() -> bool:
	if _source == null or _frames.size() >= MAX_FRAMES:
		return false
	var cut := _source.checkpoint()
	if cut.is_empty() or cut["tick"] - _start_tick != _frames.size() + 1:
		return false
	var frame := _source.closed_input_frame()
	if frame.get("tick") != cut["tick"]:
		return false
	var size := var_to_bytes(frame).size()
	if size > _frame_budget - _frame_bytes:
		return false
	_frames.append(frame)
	_frame_bytes += size
	_end_digest = _checkpoint_digest(cut)
	return true


func image() -> PackedByteArray:
	if _frames.is_empty():
		return PackedByteArray()
	return var_to_bytes([FORMAT, VERSION, _start_tick, _start_digest, _end_digest, _frames])


## Use an independently proved image digest and coverage boundary. Discard
## the detached authority on failure, even if some frames already ran.
static func replay(authority: RunAuthority, bytes: PackedByteArray, digest: String, through: int) -> bool:
	var start := _shared_checkpoint(authority)
	if (start.is_empty() or through <= start["tick"] or through > RunAuthority.MAX_TICK
			or through - start["tick"] > MAX_FRAMES or bytes.is_empty()
			or bytes.size() > ProfileMutation.MAX_BYTES or not ProfileMutation.valid_digest(digest)
			or ProfileMutation.sha256(bytes) != digest):
		return false
	var fields: Variant = bytes_to_var(bytes)
	if (not fields is Array or fields.size() != 6 or fields[0] != FORMAT or fields[1] != VERSION
			or not fields[2] is int or fields[2] != start["tick"] or fields[3] != _checkpoint_digest(start)
			or not fields[4] is String or not ProfileMutation.valid_digest(fields[4])
			or not fields[5] is Array or fields[5].size() != through - start["tick"]):
		return false
	var frames: Array = fields[5]
	for index: int in frames.size():
		var frame: Variant = frames[index]
		if (not frame is Dictionary or not frame.get("tick") is int
				or frame["tick"] != start["tick"] + index + 1 or frame.get("run") != start["identity"]["run"]):
			return false
	for frame: Dictionary in frames:
		if not authority.stage_recovered_inputs(frame) or not authority.close_tick():
			return false
	return _checkpoint_digest(authority.checkpoint()) == fields[4]


static func _shared_checkpoint(authority: RunAuthority) -> Dictionary:
	if authority == null:
		return {}
	var cut := authority.checkpoint()
	return cut if not cut.is_empty() and cut["identity"]["role"] == RunSetup.Role.HOST else {}


static func _checkpoint_digest(cut: Dictionary) -> String:
	return ProfileMutation.sha256(var_to_bytes(cut)) if not cut.is_empty() else ""
