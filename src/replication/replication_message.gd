class_name ReplicationMessage
extends RefCounted
## Explicit application messages over the qualified native session channels.

enum Kind {
	MOVEMENT, BASELINE, STATE, RESYNC, VIEW, SNAPSHOT_PART, INTERACTION, VIEW_STATE, RUN_BINDING,
	RUN_PREPARATION = 9, RUN_REWARD = 10, RUN_END = 11, RUN_STORAGE_WAIT = 12, ROOM_STATE = 13,
	RUN_RECOVERY = 14,
}

const VERSION := 1
const HEADER_SIZE := 2
const MAX_BODY := NativeSessionFrame.MAX_PAYLOAD - HEADER_SIZE

var kind: Kind
var body: PackedByteArray


static func pack(message_kind: Kind, bytes: PackedByteArray) -> PackedByteArray:
	if bytes.is_empty() or bytes.size() > MAX_BODY or transport_kind(message_kind) == NativeSessionFrame.Kind.ADMISSION:
		return PackedByteArray()
	return PackedByteArray([VERSION, message_kind]) + bytes


static func read(frame: NativeSessionFrame) -> ReplicationMessage:
	if frame == null or frame.payload.size() <= HEADER_SIZE or frame.payload.size() > NativeSessionFrame.MAX_PAYLOAD:
		return null
	if frame.payload[0] != VERSION or frame.payload[1] > Kind.RUN_RECOVERY:
		return null
	var message_kind := frame.payload[1] as Kind
	var channel := transport_kind(message_kind)
	if channel == NativeSessionFrame.Kind.ADMISSION or frame.kind != channel:
		return null
	var message := ReplicationMessage.new()
	message.kind = message_kind
	message.body = frame.payload.slice(HEADER_SIZE)
	return message


static func transport_kind(message_kind: Kind) -> NativeSessionFrame.Kind:
	match message_kind:
		Kind.MOVEMENT, Kind.STATE, Kind.VIEW_STATE, Kind.ROOM_STATE:
			return NativeSessionFrame.Kind.SEQUENCED
		Kind.BASELINE, Kind.RESYNC, Kind.VIEW, Kind.SNAPSHOT_PART, Kind.INTERACTION, Kind.RUN_BINDING, Kind.RUN_PREPARATION, Kind.RUN_REWARD, Kind.RUN_END, Kind.RUN_STORAGE_WAIT, Kind.RUN_RECOVERY:
			return NativeSessionFrame.Kind.RELIABLE
	return NativeSessionFrame.Kind.ADMISSION
