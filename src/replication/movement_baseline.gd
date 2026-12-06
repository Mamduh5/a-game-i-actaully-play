class_name MovementBaseline
extends RefCounted
## A reliable reset containing only the collision shapes disclosed to this guest.

const SEGMENT_VERSION := 1
const SHAPE_VERSION := 2
const HEADER_SIZE := 4
const COORDINATE_SIZE := 32
const TAGGED_SIZE := COORDINATE_SIZE + 1
const MAX_REALM_BYTES := 64

enum Shape { SEGMENT, CIRCLE }

var realm: StringName
var state: MovementSnapshot
var blockers: Array[GuestMovement.Blocker] = []


func pack() -> PackedByteArray:
	return _encode(ReplicationMessage.MAX_BODY)


func envelopes(transfer: int) -> Array[PackedByteArray]:
	return ReplicationChunks.split(ReplicationMessage.Kind.BASELINE, transfer, _encode(ReplicationChunks.MAX_ASSEMBLED))


func _encode(limit: int) -> PackedByteArray:
	var name_bytes := String(realm).to_utf8_buffer()
	var state_bytes := state.pack() if state != null else PackedByteArray()
	var fixed_size := HEADER_SIZE + name_bytes.size() + state_bytes.size()
	if (not _valid_name(name_bytes) or state_bytes.is_empty()
			or fixed_size + blockers.size() * COORDINATE_SIZE > limit):
		return PackedByteArray()
	var tagged := false
	for blocker: GuestMovement.Blocker in blockers:
		if blocker == null or not blocker.valid():
			return PackedByteArray()
		tagged = tagged or blocker.center != null
	# Keep the original layout for existing segment-only publishers.
	var stride := TAGGED_SIZE if tagged else COORDINATE_SIZE
	var size := fixed_size + blockers.size() * stride
	if size > limit:
		return PackedByteArray()
	var bytes := PackedByteArray()
	bytes.resize(HEADER_SIZE)
	bytes[0] = SHAPE_VERSION if tagged else SEGMENT_VERSION
	bytes[1] = name_bytes.size()
	bytes.encode_u16(2, blockers.size())
	bytes.append_array(name_bytes)
	bytes.append_array(state_bytes)
	var offset := bytes.size()
	bytes.resize(size)
	for blocker: GuestMovement.Blocker in blockers:
		var center := blocker.center
		if tagged:
			bytes[offset] = Shape.CIRCLE if center != null else Shape.SEGMENT
			offset += 1
		if center != null:
			bytes.encode_double(offset, center.x)
			bytes.encode_double(offset + 8, center.y)
			bytes.encode_double(offset + 16, blocker.radius)
			bytes.encode_s64(offset + 24, 0)
		else:
			bytes.encode_double(offset, blocker.first.x)
			bytes.encode_double(offset + 8, blocker.first.y)
			bytes.encode_double(offset + 16, blocker.last.x)
			bytes.encode_double(offset + 24, blocker.last.y)
		offset += COORDINATE_SIZE
	return bytes


static func read(bytes: PackedByteArray) -> MovementBaseline:
	if bytes.size() < HEADER_SIZE + MovementSnapshot.SIZE or bytes.size() > ReplicationChunks.MAX_ASSEMBLED:
		return null
	var tagged := bytes[0] == SHAPE_VERSION
	if not tagged and bytes[0] != SEGMENT_VERSION:
		return null
	var stride := TAGGED_SIZE if tagged else COORDINATE_SIZE
	var state_start := HEADER_SIZE + int(bytes[1])
	var blocker_start := state_start + MovementSnapshot.SIZE
	var count := bytes.decode_u16(2)
	if blocker_start + count * stride != bytes.size():
		return null
	var name_bytes := bytes.slice(HEADER_SIZE, state_start)
	if not _valid_name(name_bytes):
		return null
	var reset := MovementBaseline.new()
	reset.realm = StringName(name_bytes.get_string_from_ascii())
	reset.state = MovementSnapshot.read(bytes.slice(state_start, blocker_start))
	if reset.state == null:
		return null
	for offset: int in range(blocker_start, bytes.size(), stride):
		var kind := int(bytes[offset]) if tagged else Shape.SEGMENT
		var blocker := _read_blocker(bytes, offset + int(tagged), kind)
		if blocker == null:
			return null
		reset.blockers.append(blocker)
	return reset


static func _read_blocker(bytes: PackedByteArray, offset: int, kind: int) -> GuestMovement.Blocker:
	var blocker := GuestMovement.Blocker.new()
	var point := RealmSweep.Point.new(bytes.decode_double(offset), bytes.decode_double(offset + 8))
	match kind:
		Shape.SEGMENT:
			blocker.first = point
			blocker.last = RealmSweep.Point.new(bytes.decode_double(offset + 16), bytes.decode_double(offset + 24))
		Shape.CIRCLE:
			if bytes.decode_s64(offset + 24) != 0:
				return null
			blocker.center = point
			blocker.radius = bytes.decode_double(offset + 16)
		_:
			return null
	return blocker if blocker.valid() else null


static func _valid_name(bytes: PackedByteArray) -> bool:
	if bytes.is_empty() or bytes.size() > MAX_REALM_BYTES:
		return false
	for character: int in bytes:
		if not (character >= 33 and character <= 126):
			return false
	return true
