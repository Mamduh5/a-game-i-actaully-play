extends Node
## Exercise the paired normal profile shell and the private application link in both roles.

const SHELL := preload("res://src/app/main.tscn")
const LINK := NativeSessionFrame.Kind.RELIABLE
const RUN_LABEL := "wp23-private-application-entry"

var _entry: PrivateCooperativeEntry
var _app: Variant
var _role: String
var _deadline: int
var _probe := PackedByteArray([9, 6])
var _sent := false
var _received := false
var _retained := false
var _departed := false
var _finished := false


func _ready() -> void:
	set_process(false)
	_open_entry.call_deferred()


func _open_entry() -> void:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 5 or args[0] not in ["host", "guest"]
			or not ProfileStore.valid_identity(args[1]) or not DirAccess.dir_exists_absolute(args[4])):
		get_tree().quit(2)
		return
	_role = args[0]
	_app = SHELL.instantiate()
	get_tree().root.add_child(_app)
	_app.get_node("%ProfileName").text = args[1]
	_app.get_node("%OpenProfile").pressed.emit()
	_app.get_node("%PrepareIdentity").pressed.emit()
	var opening_deadline := Time.get_ticks_msec() + 15000
	while _app._identity_pending and Time.get_ticks_msec() < opening_deadline:
		await get_tree().process_frame
	var local: ProfileLocalIdentity = _app._local_identity
	var profile: ProfileStore = _app._profile
	if local == null or profile == null:
		_finish(false)
		return
	var folder := args[4]
	var invitation := folder.path_join("private.invitation")
	if _role == "host":
		_entry = PrivateCooperativeEntry.host(profile, local, args[3], "127.0.0.1", args[2].to_int(),
			_run_token(args[1]), 1)
		if (_entry == null or not _write_text(invitation, _entry.invitation_text())
				or not _write_text(folder.path_join("entry.ready"), "ready")):
			_finish(false)
			return
	else:
		_entry = PrivateCooperativeEntry.join(profile, local, args[3], FileAccess.get_file_as_string(invitation), get_tree())
		if _entry == null:
			_finish(false)
			return
	_deadline = Time.get_ticks_msec() + 12000
	set_process(true)


func _run_token(_host_profile: String) -> PackedByteArray:
	return RUN_LABEL.sha256_buffer()


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() >= _deadline:
		_finish(false)
		return
	if _role == "host":
		_poll_host()
	else:
		_poll_guest()


func _poll_host() -> void:
	var batch := _entry.poll_host()
	if batch.failure or batch.rejected != 0:
		_finish(false)
		return
	for command: NativeSessionHost.Command in batch.commands:
		if command.connection != _entry.guest_connection or command.frame.payload != _probe or _received:
			_finish(false)
			return
		_received = true
		_sent = _entry.host_socket().send(command.connection, LINK, 1, _probe) == OK
	if batch.departures == 1:
		_departed = true
		print("WP23_PRIVATE_ENTRY host-draining")
		_entry.close()
	if _departed and not _entry.is_open():
		_finish(_sent and _received)


func _poll_guest() -> void:
	var batch := _entry.poll_guest()
	if batch.failure:
		_finish(false)
		return
	if batch.admitted:
		_send_after_readback()
	for frame: NativeSessionFrame in batch.frames:
		if not _sent or frame.payload != _probe or _received:
			_finish(false)
			return
		_received = true
		_entry.close()
	if batch.ended:
		_departed = true
		_finish(_retained and _sent and _received)


func _send_after_readback() -> void:
	var guest := _entry.guest_socket()
	if guest == null:
		_finish(false)
		return
	var token := await _entry._custody.reopen()
	var current := guest._admission.proposed_credential()
	_retained = token != null and token.generation == _entry.generation and token.bytes == current
	current.fill(0)
	if token != null:
		token.bytes.fill(0)
	if not _retained:
		_finish(false)
		return
	_sent = guest.send(LINK, 1, _probe) == OK


func _finish(passed: bool) -> void:
	if _finished:
		return
	_finished = true
	set_process(false)
	print("WP23_PRIVATE_ENTRY ", JSON.stringify({
		"passed": passed, "role": _role, "retained": _retained,
		"sent": _sent, "received": _received, "departed": _departed,
	}))
	if passed:
		_app.request_orderly_quit()
	else:
		if _entry != null:
			_entry.close()
		get_tree().quit(1)


static func _write_text(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null or text.is_empty():
		return false
	var stored := file.store_string(text)
	file.flush()
	return stored and file.get_error() == OK
