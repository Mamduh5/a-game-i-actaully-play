extends "res://dev/fixtures/wp06_session_probe.gd"
## The original guest drops an application acknowledgement. On fresh
## processes the old guest hosts and the old host delivers both old grants.

const Original := "wp23-run-one"
const Reversed := "wp23-run-two"
const Currency := "currency/permanent"
const Commit := ProfileStore.CommitResult
const Start := [67]

var _store := ProfileStore.new()
var _exchange: ProfileGrantExchange
var _identity_key := CryptoKey.new()
var _reverse := false
var _received: Array[int] = []
var _sent := 0
var _left := false
var _original_issuer: bool
var _background: bool
var _dispatch: ProfileGrantExchange.Dispatch
var _dispatch_peer: ENetPacketPeer
var _dropped_ack: bool
var _host_grants: ProfileGrantHost
var _guest_grants: ProfileGrantGuest
var _grant_connection: int
var _scheduled_first := false
var _socket: NativeSessionGuest
var _retained := PackedByteArray()
var _fenced_leave := false
var _fenced_before_ack := false
var _paired_public: CryptoKey
var _admission_matched := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 7 and args[0] == "pair-profile":
		set_process(false)
		var key := CryptoKey.new()
		var paired := (key.load(args[6], true) == OK
			and ProfilePeerPin.enroll(args[1], args[2], args[3], args[4], args[5], key) == OK)
		print("WP23_PROFILE_ENROLL ", JSON.stringify({"paired": paired}))
		get_tree().quit(0 if paired else 1)
		return
	_reverse = OS.get_environment("AGIP_WP23_REVERSED") == "1"
	_background = _reverse and OS.get_environment("AGIP_WP23_DISPATCH") == "1"
	_run_id = (Reversed if _reverse else Original).sha256_buffer()
	if args.size() >= 8 and args[0] in ["host", "guest"]:
		_original_issuer = (args[0] == "host") != _reverse
		var pairing_root := OS.get_environment("AGIP_WP23_PROFILE_PINS")
		if not pairing_root.is_empty():
			if _identity_key.load(args[3 if args[0] == "host" else 4]) == OK:
				_paired_public = ProfilePeerPin.reopen(pairing_root, _local_profile(),
					ProfileGrant.fingerprint(_identity_key), _peer_profile(), OS.get_environment("AGIP_WP23_PEER_ID"))
			if _paired_public == null:
				_finish(false)
				return
	super._ready()
	if not is_processing():
		return
	var key_path := args[3 if _role == "host" else 4]
	if (_store.open(_local_profile(), OS.get_environment("AGIP_WP23_PROFILES")) != ProfileStore.OpenResult.OPENED
			or (_paired_public == null and _identity_key.load(key_path) != OK)):
		_finish(false)
		return
	_exchange = ProfileGrantExchange.new(_store, _identity_key)
	if _role == "host" and OS.get_environment("AGIP_WP23_HOST_BOUND") == "1":
		var paired := _load_peer_key(_host_args[4])
		_host_grants = ProfileGrantHost.create(_session, _store, _identity_key)
		if _host_grants == null or paired == null or not _host_grants.pair_profile(_peer_profile(), paired):
			_finish(false)
			return
	if _socket != null and _paired_public != null:
		_guest_grants = ProfileGrantGuest.create(_socket, _store, _identity_key, _peer_profile(), _host_id, _paired_public)
		if _guest_grants == null:
			_finish(false)
			return
	if _reverse and _store.grant_binding(Original, "bob") == null:
		_finish(false)


func _dial_guest(pin: NativeHostPin, port: int) -> Error:
	if OS.get_environment("AGIP_WP23_GUEST_OWNED") != "1":
		return super._dial_guest(pin, port)
	_socket = NativeSessionGuest.new()
	return _socket.dial(_address, port, pin, EPOCH, _run_id, 1, INITIAL, _invitation, _guest_key, TIMEOUT)


func _load_peer_key(path: String) -> CryptoKey:
	return _paired_public if _paired_public != null else super._load_peer_key(path)


func _local_profile() -> String:
	return "alice" if _original_issuer else "bob"


func _peer_profile() -> String:
	return "bob" if _original_issuer else "alice"


func _keygen(_role_name: String, output: String) -> void:
	set_process(false)
	var crypto := Crypto.new()
	var key := crypto.generate_rsa(2048)
	if key == null:
		get_tree().quit(1)
		return
	var certificate := crypto.generate_self_signed_certificate(key, "CN=%s,O=Disposable" % PAIRED_NAME,
		"20200101000000", "20350101000000")
	var ok := (certificate != null and key.save(output.path_join("peer.key")) == OK
		and key.save(output.path_join("peer.pub"), true) == OK and certificate.save(output.path_join("host.crt")) == OK)
	get_tree().quit(0 if ok else 1)


func _retain_original(remote: CryptoKey = null) -> bool:
	if remote == null:
		if _role == "host":
			return false
		remote = _load_peer_key(OS.get_environment("AGIP_WP23_ORIGINAL_PEER"))
		if remote == null:
			return false
	var binding := ProfileGrant.Binding.new()
	binding.run = Original
	binding.rules = "V42.6/R1"
	binding.catalog = _catalog_revision()
	binding.recipient = "bob"
	binding.issuer = _identity_key if _original_issuer else remote
	binding.recipient_key = remote if _original_issuer else _identity_key
	return ProfileGrantSettlement.retain_original_binding(_store, binding, _identity_key).status == Commit.COMMITTED


func _catalog_revision() -> String:
	return "wp23-fixture"


func _issue() -> bool:
	return _issue_number(1) and _issue_number(2)


func _issue_number(index: int) -> bool:
	var binding := _store.grant_binding(Original, "bob")
	if binding == null:
		return false
	var award := ProfileGrantSettlement.Entitlement.new()
	award.binding = binding
	award.occurrence = "regional-boss/%d" % index
	award.kind = ProfileGrant.Kind.CURRENCY
	award.award = Currency
	award.amount = Quantity.from_count(17 if index == 1 else 23)
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = Original
	frontier.epoch = EPOCH
	frontier.tick = index
	frontier.image = var_to_bytes(["closed", index, award.occurrence])
	return ProfileGrantSettlement.issue(_store, _identity_key, [award], frontier).status == Commit.COMMITTED


func _deliveries() -> Array[PackedByteArray]:
	var binding := _store.grant_binding(Original, "bob")
	var packets: Array[PackedByteArray] = [PackedByteArray(), PackedByteArray()]
	var queued := _store.pending_grants()
	if queued.size() != 2 or binding == null:
		return []
	for row: Dictionary in queued:
		var item := ProfileGrant.open_authorization(row.body, binding)
		var index := _delivery_index(item)
		if index < 0 or not packets[index].is_empty():
			return []
		packets[index] = _exchange.delivery(Original, "bob", row.grant_key)
	return [] if packets[0].is_empty() or packets[1].is_empty() else packets


func _delivery_index(item: ProfileGrant) -> int:
	if item == null or item.occurrence not in ["regional-boss/1", "regional-boss/2"]:
		return -1
	return item.occurrence.right(1).to_int() - 1


func _run_host() -> void:
	var batch := _session.pump()
	_admitted += batch.admitted.size()
	_rejected += batch.rejected
	_lost += batch.lost_seats.size()
	_departures += batch.departures
	if batch.failure or _admitted > 1 or _lost != 0 or _rejected != 0:
		_finish(false)
		return
	for connection: int in batch.admitted:
		if _paired_public != null:
			_admission_matched = (ProfileGrant.fingerprint(_session.authenticated_public_key(connection))
				== ProfileGrant.fingerprint(_paired_public))
			if not _admission_matched:
				_finish(false)
				return
		if _host_grants != null:
			if not _host_grants.attach(connection):
				_finish(false)
				return
			_grant_connection = connection
	for command: NativeSessionHost.Command in batch.commands:
		if command.seat != 1 or not _host_command(command):
			_finish(false)
			return
	# Send the first durable award via the live host scheduler. The second
	# becomes pending before the deliberately unacknowledged departure.
	if _scheduled_first and _sent == 0:
		if (_host_grants.poll(Time.get_ticks_msec(), _send_host_dispatch) != OK
				or (_sent == 1 and not _issue_number(2))):
			_finish(false)
			return
	if _departures == 1 and not _closing:
		_closing = true
		print("WP06_SESSION_PHASE host-draining")
		_session.request_close()
	if _closing and not _session.is_open():
		var expected_sends := 2 if _background else (3 if _reverse else 1)
		_finish(_admitted == 1 and _sent == expected_sends and (not _background or _dropped_ack))


func _send_host_dispatch(connection: int, payload: PackedByteArray) -> Error:
	var code := _session.send(connection, RELIABLE, _sent + 1, payload)
	if code == OK:
		_sent += 1
	return code


func _host_command(command: NativeSessionHost.Command) -> bool:
	if not _reverse:
		if _sent != 0 or command.frame.kind != RELIABLE or command.frame.payload != PackedByteArray(Start):
			return false
		if _host_grants != null:
			if _scheduled_first or command.connection != _grant_connection:
				return false
			var retained := _host_grants.retain_original(command.connection, Original, "V42.6/R1", _catalog_revision())
			_scheduled_first = retained.status == Commit.COMMITTED and _issue_number(1)
			return _scheduled_first
		if not _retain_original(_session.authenticated_public_key(command.connection)) or not _issue():
			return false
		var deliveries := _deliveries()
		_sent += 1
		return not deliveries.is_empty() and _session.send(command.connection, RELIABLE, _sent, deliveries[0]) == OK
	var result := _host_grants.receive(command) if _host_grants != null else _exchange.receive(command.frame)
	if result == null:
		return false
	_received.append(result.receipt.status)
	if _background:
		if result.reply.is_empty():
			return false
		if result.receipt.status == Commit.COMMITTED and not _dropped_ack:
			_dropped_ack = true
			print("WP23_DISPATCH first application acknowledgement deliberately withheld")
			return true
		_sent += 1
		return _session.send(command.connection, RELIABLE, _sent, result.reply) == OK
	if result.reply.is_empty():
		return result.receipt.status == Commit.INVALID
	_sent += 1
	if _session.send(command.connection, RELIABLE, _sent, result.reply) != OK:
		return false
	if _sent == 1:
		_sent += 1
		return _session.send(command.connection, RELIABLE, _sent, result.reply) == OK
	return true


func _guest_ready(peer: ENetPacketPeer) -> bool:
	if not _reverse:
		var retained := (_retain_original() if _guest_grants == null else
			_guest_grants.retain_original(Original, "V42.6/R1", _catalog_revision()).status == Commit.COMMITTED)
		return retained and _send_payload(peer, 1, PackedByteArray(Start)) == OK
	if _background:
		if _guest_grants != null:
			return true
		var key := _load_peer_key(OS.get_environment("AGIP_WP23_DISPATCH_PEER"))
		if key == null:
			return false
		_dispatch = _exchange.begin_dispatch("bob", key)
		_dispatch_peer = peer
		return _dispatch != null
	var deliveries := _deliveries()
	if deliveries.is_empty():
		return false
	var damaged := deliveries[0].duplicate()
	damaged[damaged.size() - 1] ^= 1
	var wrong_run := deliveries[0].duplicate()
	var route := Reversed.to_ascii_buffer()
	for index: int in route.size():
		wrong_run[ProfileGrantExchange.HEADER + index] = route[index]
	for packet: PackedByteArray in [damaged, wrong_run, deliveries[0], deliveries[1]]:
		_sent += 1
		if _send_payload(peer, _sent, packet) != OK:
			return false
	return true


func _accept(peer: ENetPacketPeer, frame: NativeSessionFrame) -> bool:
	if frame.kind == ADMISSION:
		return super._accept(peer, frame)
	if _guest_stage != 3 or frame.generation != EPOCH or frame.sequence != _received.size() + 1:
		return false
	var result := _exchange.receive(frame) if _guest_grants == null else _guest_grants.receive(frame)
	if result == null:
		return false
	_received.append(result.receipt.status)
	if not _reverse:
		if result.receipt.status != Commit.COMMITTED or result.reply.is_empty():
			return false
		# Application is durable. Intentionally leave without sending its acknowledgement.
	elif _background:
		if result.receipt.status != Commit.COMMITTED:
			return false
		if _received.size() == 1:
			return _store.pending_grants().size() == 1
		if _received.size() != 2 or not _store.pending_grants().is_empty():
			return false
	elif _received.size() < 3:
		return result.receipt.status in [Commit.COMMITTED, Commit.DUPLICATE]
	if _socket != null:
		_left = _socket.leave() == OK
		_fenced_leave = _socket.send(RELIABLE, _sent + 1, PackedByteArray(Start)) == ERR_UNAUTHORIZED
		if _guest_grants != null:
			_fenced_leave = (_fenced_leave and _guest_grants.receive(frame) == null
				and _guest_grants.poll(Time.get_ticks_msec(), _send_dispatch) == ERR_UNAUTHORIZED)
	else:
		_left = _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) == OK
	return _left


func _send_payload(peer: ENetPacketPeer, sequence: int, payload: PackedByteArray) -> Error:
	if _socket != null:
		return _socket.send(RELIABLE, sequence, payload)
	return _link.send(peer, RELIABLE, EPOCH, sequence, payload)


func _pump_socket() -> void:
	var batch := _socket.pump()
	if batch.ended:
		_finish(_left and not batch.failure)
		return
	if batch.proposal:
		_retained = _socket.proposed_credential()
		_fenced_before_ack = _socket.send(RELIABLE, 1, PackedByteArray(Start)) == ERR_UNAUTHORIZED
		if _guest_grants != null:
			_fenced_before_ack = (_fenced_before_ack
				and _guest_grants.poll(Time.get_ticks_msec(), _send_dispatch) == ERR_UNAUTHORIZED)
		if (_retained.size() != NativeJoinChallenge.DIGEST_SIZE or not _fenced_before_ack
				or _socket.acknowledge() != OK):
			_finish(false)
			return
	if batch.admitted:
		_guest_stage = 3
		if not _guest_ready(null):
			_finish(false)
			return
	for frame: NativeSessionFrame in batch.frames:
		if not _accept(null, frame):
			_finish(false)
			return


func _run_guest() -> void:
	if _socket != null:
		_pump_socket()
		if is_processing():
			_poll_dispatch()
		return
	for event: NativeDtlsLink.Event in _link.pump():
		match event.kind:
			NativeDtlsLink.EventKind.CONNECT:
				var payload := NativeAdmissionMessage.open_for(1, INITIAL, _invitation)
				if _link.send(event.peer, ADMISSION, EPOCH, 1, payload) == OK:
					continue
			NativeDtlsLink.EventKind.FRAME:
				if _accept(event.peer, event.frame):
					continue
			NativeDtlsLink.EventKind.DISCONNECT:
				_finish(_left)
				return
		_finish(false)
		return
	_poll_dispatch()


func _poll_dispatch() -> void:
	if _left:
		return
	var result := OK
	if _guest_grants != null and _background and _guest_stage == 3:
		result = _guest_grants.poll(Time.get_ticks_msec(), _send_dispatch)
	elif _dispatch != null:
		result = _dispatch.poll(Time.get_ticks_msec(), _send_dispatch)
	if result != OK:
		_finish(false)


func _send_dispatch(payload: PackedByteArray) -> Error:
	_sent += 1
	return _send_payload(_dispatch_peer, _sent, payload)


func _finish(passed: bool) -> void:
	set_process(false)
	var state := {}
	if _paired_public != null and _role == "host":
		print("WP23_PROFILE_ADMISSION ", JSON.stringify({"matched": _admission_matched}))
		passed = passed and _admission_matched
	if _socket != null:
		var orderly := _left and _fenced_leave and not _socket.ready() and not _socket.is_open()
		var admitted := _guest_stage == 3
		print("WP23_GUEST_SOCKET ", JSON.stringify({"before_ack_fenced": _fenced_before_ack,
			"after_leave_fenced": _fenced_leave, "link_closed": not _socket.is_open()}))
		print("WP23_GUEST_ADMISSION ", JSON.stringify({"admitted": admitted, "orderly": orderly}))
		passed = passed and admitted and orderly
	if _host_grants != null:
		var fenced := _grant_connection > 0 and _host_grants.paired_profile(_grant_connection).is_empty()
		print("WP23_HOST_BINDING ", JSON.stringify({"departed_fenced": fenced, "scheduled_first": _scheduled_first}))
		passed = passed and fenced and (_reverse or _scheduled_first)
	if not _store.identity().is_empty():
		var pending := _store.pending_grants().size()
		var balance: Variant = _store.balance(_currency_account()).native_at_scale(0)
		var generation: int = _store.checkpoint().get("generation", -1)
		var expected: Array
		if _background:
			_received.sort()
			expected = [Commit.COMMITTED, Commit.COMMITTED] if _original_issuer else [
				Commit.COMMITTED, Commit.DUPLICATE, Commit.DUPLICATE]
		elif _reverse:
			expected = [Commit.COMMITTED, Commit.DUPLICATE, Commit.COMMITTED] if _original_issuer else [
				Commit.INVALID, Commit.INVALID, Commit.DUPLICATE, Commit.COMMITTED]
		else:
			expected = [] if _original_issuer else [Commit.COMMITTED]
		passed = (passed and _received == expected
			and pending == (2 if _original_issuer and not _reverse else 0)
			and balance == _expected_balance())
		state = {"reversed": _reverse, "profile": _store.identity(), "balance": balance,
			"pending": pending, "generation": generation, "received": _received}
		passed = _store.close() and passed
	state["passed"] = passed
	print("WP23_EXCHANGE ", JSON.stringify(state))
	super._finish(passed)


func _currency_account() -> String:
	return Currency


func _expected_balance() -> int:
	return 0 if _original_issuer else (40 if _reverse else 17)
