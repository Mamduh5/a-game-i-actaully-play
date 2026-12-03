extends "res://dev/fixtures/wp23_earned_exchange_probe.gd"
## Retain the actual proposed credential in an isolated fixture profile before ACK.

@onready var _protection := ProfileWindowsProtection.new(get_tree())


func _pump_socket() -> void:
	var batch := _socket.pump()
	if batch.ended:
		_finish(_left and not batch.failure)
		return
	if batch.proposal:
		_acknowledge_after_retention()
	if batch.admitted:
		_guest_stage = 3
		if not _guest_ready(null):
			_finish(false)
			return
	for frame: NativeSessionFrame in batch.frames:
		if not _accept(null, frame):
			_finish(false)
			return


func _acknowledge_after_retention() -> void:
	var refuse := func(_generation: int, _proposed: PackedByteArray) -> bool: return false
	var held := (await _socket.acknowledge_after_retention(refuse)) == ERR_CANT_CREATE
	_fenced_before_ack = held and not _socket.ready() and _socket.send(RELIABLE, 1, PackedByteArray(Start)) == ERR_UNAUTHORIZED
	if _guest_grants != null:
		_fenced_before_ack = (_fenced_before_ack
			and _guest_grants.poll(Time.get_ticks_msec(), _send_dispatch) == ERR_UNAUTHORIZED)
	if not _fenced_before_ack or (await _socket.acknowledge_after_retention(_retain_fixture)) != OK:
		_finish(false)
		return
	print("WP23_RETAINED_ACK ", JSON.stringify({"held_first": held, "retained": true, "sent_before_ready": not _socket.ready()}))


func _retain_fixture(generation: int, proposed: PackedByteArray) -> bool:
	var context := ProfileMutation.sha256(var_to_bytes([
		"WP23 retained ACK native fixture", _store.identity(), _host_id, _run_id, generation,
	])).hex_decode()
	var wrapped := await _protection.protect(proposed, context)
	if wrapped.is_empty() or wrapped == proposed:
		proposed.fill(0)
		return false
	var path := _store.open_directory().path_join("fixture-ack.dpapi")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		proposed.fill(0)
		return false
	var stored := file.store_buffer(wrapped)
	file.flush()
	var flushed := file.get_error() == OK
	file.close()
	var readback := await _protection.unprotect(FileAccess.get_file_as_bytes(path), context)
	var verified := stored and flushed and readback == proposed
	readback.fill(0)
	proposed.fill(0)
	return verified
