class_name NativeSessionHost
extends RefCounted
## Host-side boundary between the protected link and the authority command port.
## Only acknowledged, currently controlled seats produce commands.

const MAX_CONNECTION_ID := 9223372036854775807

class Command:
	var connection: int
	var seat: int
	var frame: NativeSessionFrame

class Batch:
	var commands: Array[Command] = []
	var admitted: Array[int] = []
	var lost_seats: Array[int] = []
	var rejected := 0
	var departures := 0
	var failure := false

var _link := NativeDtlsLink.new()
var _driver: NativePeerAdmission
var _generation: int
var _admission_timeout: int
var _next_connection := 0
var _closing := false
var _before_reclaim: Callable
var _previous_generation: int
var _transition_connection: int
var _handles: Dictionary[ENetPacketPeer, int] = {}
var _peers: Dictionary[int, ENetPacketPeer] = {}


func _init(authority: NativeAdmission, generation: int, admission_timeout_ms: int) -> void:
	_driver = NativePeerAdmission.new(authority, generation)
	_generation = generation
	_admission_timeout = admission_timeout_ms


func listen(address: String, port: int, private_key: CryptoKey, certificate: X509Certificate,
		before_reclaim := Callable()) -> Error:
	if _closing or _admission_timeout <= 0 or _generation <= 0:
		return ERR_INVALID_PARAMETER
	if _link.is_open():
		return ERR_ALREADY_IN_USE
	var link := NativeDtlsLink.new()
	var opened := link.listen(address, port, private_key, certificate)
	if opened == OK:
		_link = link
		_before_reclaim = before_reclaim
	return opened


func is_open() -> bool:
	return _link.is_open()


func request_close() -> void:
	_closing = true
	park_link()


## Retain the original admission owner and connection counter across socket loss.
func park_link(reclaim_seat := 0) -> PackedByteArray:
	for connection: int in _peers.keys():
		_drop(connection)
	_link.request_close()
	_before_reclaim = Callable()
	return _driver._authority.parked_guest_verifier(reclaim_seat) if reclaim_seat > 0 else PackedByteArray()


func disconnect_peer(connection: int) -> void:
	_drop(connection)


func pump() -> Batch:
	var batch := Batch.new()
	var events := _link.pump()
	for timed_out: int in _driver.expired(_now_msec()):
		_drop(timed_out)
		batch.rejected += 1
	for event: NativeDtlsLink.Event in events:
		var connection: int = _handles.get(event.peer, 0)
		match event.kind:
			NativeDtlsLink.EventKind.CONNECT:
				if not _attach(event.peer, _now_msec()):
					batch.rejected += 1
			NativeDtlsLink.EventKind.DISCONNECT:
				_record_loss(batch, connection, _driver.controlled_seat(connection))
				_drop(connection)
			NativeDtlsLink.EventKind.FRAME:
				if connection > 0:
					_dispatch(connection, event.frame, _now_msec(), batch)
			NativeDtlsLink.EventKind.REJECTED_FRAME:
				_record_loss(batch, connection, _driver.controlled_seat(connection))
				_drop(connection)
				batch.rejected += 1
			NativeDtlsLink.EventKind.FAILURE:
				park_link()
				batch.failure = true
				batch.commands.clear()
				batch.admitted.clear()
				return batch
	for index: int in range(batch.admitted.size() - 1, -1, -1):
		if not _driver.can_send(batch.admitted[index]):
			batch.admitted.remove_at(index)
	for index: int in range(batch.commands.size() - 1, -1, -1):
		if not _driver.can_send(batch.commands[index].connection):
			batch.commands.remove_at(index)
	return batch


func _now_msec() -> int:
	return Time.get_ticks_msec()


func send(connection: int, kind: NativeSessionFrame.Kind, sequence: int, bytes: PackedByteArray) -> Error:
	if kind == NativeSessionFrame.Kind.ADMISSION or not _driver.can_send(connection):
		return ERR_UNAUTHORIZED
	return _link.send(_peers.get(connection), kind, _generation, sequence, bytes)


## The application associates this proven public identity with its local pairing.
func authenticated_public_key(connection: int) -> CryptoKey:
	return _driver.authenticated_public_key(connection)


func controls(connection: int) -> bool:
	return _driver.can_send(connection)


func controls_command(command: Command) -> bool:
	return (command != null and command.frame != null and command.frame.generation == _generation
		and command.seat > 0 and _driver.controlled_seat(command.connection) == command.seat)


func controls_admission_command(authority: NativeAdmission, command: Command) -> bool:
	return authority != null and _driver._authority == authority and controls_command(command)


func advance_recovery_generation(authority: NativeAdmission, command: Command, next: int) -> bool:
	if (not controls_admission_command(authority, command)
			or not authority.advance_recovery_generation(command.connection, command.seat, next)):
		return false
	_previous_generation = _generation
	_transition_connection = command.connection
	_generation = next
	_driver._generation = next
	for connection: int in _peers.keys():
		if connection != _transition_connection:
			_drop(connection)
	return true


func _attach(peer: ENetPacketPeer, now: int) -> bool:
	if _closing or _next_connection == MAX_CONNECTION_ID or now > MAX_CONNECTION_ID - _admission_timeout:
		_link.request_peer_close(peer)
		return false
	_next_connection += 1
	if not _driver.attach(_next_connection, now, now + _admission_timeout):
		_link.request_peer_close(peer)
		return false
	_handles[peer] = _next_connection
	_peers[_next_connection] = peer
	return true


func _drop(connection: int) -> void:
	var peer: ENetPacketPeer = _peers.get(connection)
	if peer != null:
		_peers.erase(connection)
		_handles.erase(peer)
		_driver.detach(connection)
		_link.request_peer_close(peer)


func _dispatch(connection: int, frame: NativeSessionFrame, now: int, batch: Batch) -> void:
	if connection == _transition_connection and frame != null and frame.generation == _previous_generation:
		return
	var active_seat := _driver.controlled_seat(connection)
	var action := _driver.receive(connection, frame, now, _before_reclaim)
	if action.replaced_connection > 0:
		_drop(action.replaced_connection)
	if action.disconnect:
		_drop(connection)
		if action.voluntary:
			batch.departures += 1
		else:
			_record_loss(batch, connection, active_seat)
			batch.rejected += 1
		return
	if not action.reply.is_empty():
		if _link.send(_peers[connection], NativeSessionFrame.Kind.ADMISSION,
				_generation, action.reply_sequence, action.reply) != OK:
			_drop(connection)
			batch.rejected += 1
			return
		if action.seat > 0:
			batch.admitted.append(connection)
	if action.command != null:
		var command := Command.new()
		command.connection = connection
		command.seat = action.seat
		command.frame = action.command
		batch.commands.append(command)


static func _record_loss(batch: Batch, connection: int, seat: int) -> void:
	if batch.admitted.has(connection):
		batch.admitted.erase(connection)
	elif seat > 0:
		batch.lost_seats.append(seat)
