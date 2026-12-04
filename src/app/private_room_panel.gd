class_name PrivateRoomPanel
extends PanelContainer
## Owns one normal preparation connection, including its transport drain.

signal returned

const BINDING_RETRY_MSEC := 250

@onready var _fingerprint: LineEdit = %RoomFingerprint
@onready var _address: LineEdit = %RoomAddress
@onready var _port: SpinBox = %RoomPort
@onready var _invitation: LineEdit = %RoomInvitation
@onready var _host_button: Button = %HostPrivate
@onready var _join_button: Button = %JoinPrivate
@onready var _copy: Button = %CopyInvitation
@onready var _leave: Button = %LeaveRoom
@onready var _status: Label = %RoomStatus

var _profile: ProfileStore
var _identity: ProfileLocalIdentity
var _profile_connection: int
var _entry: PrivateCooperativeEntry
var _binding: PrivateRunBinding
var _rules: StringName
var _catalog: StringName
var _paired_fingerprint: String
var _offer_sent := false
var _pending_offer: NativeSessionFrame
var _retry_at: int
var _reliable_sequence: int
var _peer_name: String
var _host := false
var _ready_link := false
var _closing := false
var _returning := false


func _ready() -> void:
	_fingerprint.max_length = 64
	_address.max_length = 45
	_invitation.max_length = NativeSessionInvitation.MAX_TEXT_CHARS
	_host_button.pressed.connect(_start.bind(true))
	_join_button.pressed.connect(_start.bind(false))
	_copy.pressed.connect(_copy_invitation)
	_leave.pressed.connect(close_room)
	set_process(false)


func open_room(profile: ProfileStore, local: ProfileLocalIdentity, fingerprint: String,
		rules: StringName, catalog: StringName) -> bool:
	if (_entry != null or profile == null or local == null or profile.open_connection_id() == 0
			or not ProfileGrant.valid_field(String(rules)) or not ProfileGrant.valid_field(String(catalog))):
		return false
	_profile = profile
	_identity = local
	_profile_connection = profile.open_connection_id()
	_rules = rules
	_catalog = catalog
	_fingerprint.text = fingerprint
	_status.text = ""
	_reset_controls()
	show()
	_fingerprint.grab_focus()
	return true


func close_room() -> void:
	if not visible:
		return
	_returning = true
	if _entry == null:
		_return_to_preparation()
	else:
		_begin_close("Closing the private connection…")


func draining() -> bool:
	return _entry != null


func ready_binding() -> PrivateRunBinding:
	return _binding if _entry != null and _ready_link and not _closing and _entry.ready() else null


func _start(hosting: bool) -> void:
	if not visible or _entry != null or not _owns_profile():
		return
	var fingerprint := _fingerprint.text.strip_edges().to_lower()
	var peer := ProfilePeerPairing.reopen(_profile, _identity, fingerprint)
	if peer == null:
		_status.text = "Enter the verified fingerprint of a paired peer."
		return
	_host = hosting
	if hosting:
		var address := _address.text.strip_edges()
		var port := int(_port.value)
		if not NativeDtlsLink.private_ip(address) or port < 1 or port > 65535:
			_status.text = "Enter a private IP address and port."
			return
		var run := Crypto.new().generate_random_bytes(NativeSessionInvitation.DIGEST_BYTES)
		_entry = PrivateCooperativeEntry.host(_profile, _identity, fingerprint, address, port, run, 1)
	else:
		var text := _invitation.text.strip_edges()
		if text.is_empty():
			_status.text = "Paste the invitation shared by the paired host."
			return
		_entry = PrivateCooperativeEntry.join(_profile, _identity, fingerprint, text, get_tree())
	if _entry == null:
		_status.text = ("The selected private address could not be opened." if hosting
			else "The invitation could not be used. Check the paired host or ask for a new invitation.")
		return
	_invitation.clear()
	_peer_name = peer.peer_profile
	_paired_fingerprint = fingerprint
	_ready_link = false
	_host_button.disabled = true
	_join_button.disabled = true
	_fingerprint.editable = false
	_address.editable = false
	_port.editable = false
	_invitation.editable = false
	_copy.disabled = not hosting
	_status.text = ("Copy the invitation and share it privately with %s." if hosting else "Connecting to %s…") % _peer_name
	set_process(true)


func _process(_delta: float) -> void:
	if _entry == null:
		return
	if not _owns_profile():
		_begin_close("The original profile is no longer open.")
	if _host:
		var host_events := _entry.poll_host()
		if not _closing:
			if host_events.failure or not host_events.lost_seats.is_empty():
				_begin_close("The private connection ended.")
			elif host_events.departures > 0:
				_begin_close("%s left the private room." % _peer_name)
			elif not _ready_link and _entry.invitation_text().is_empty() and not _entry.ready():
				_begin_close("The invitation expired. Start hosting again to issue a new one.")
		if _prepare_binding():
			_advance_host_binding(host_events.commands)
	else:
		var guest_events := _entry.poll_guest()
		if not _closing and (guest_events.ended or guest_events.failure):
			_begin_close("The private connection ended." if _ready_link else "The host did not admit this profile.")
		if _prepare_binding():
			_advance_guest_binding(guest_events.frames)
	if not _entry.is_open():
		_entry = null
		set_process(false)
		if _returning:
			_return_to_preparation()
		else:
			_reset_controls()


func _prepare_binding() -> bool:
	if _closing or not _entry.ready():
		return false
	if _binding == null:
		_binding = (PrivateRunBinding.host(_entry, _profile, _identity, _paired_fingerprint, _rules, _catalog)
			if _host else PrivateRunBinding.guest(_entry, _profile, _identity, _paired_fingerprint, _rules, _catalog))
		if _binding == null:
			_begin_close("The shared profile binding could not be opened.")
			return false
		_copy.disabled = true
		_status.text = "Saving the shared profile binding…"
	return true


func _advance_host_binding(commands: Array[NativeSessionHost.Command]) -> void:
	var now := Time.get_ticks_msec()
	if not _offer_sent and now >= _retry_at:
		_retry_at = now + BINDING_RETRY_MSEC
		var offer := _binding.host_offer()
		if not offer.is_empty():
			if _send_host_reliable(_entry.guest_connection, offer) != OK:
				_begin_close("The shared profile binding could not be sent.")
				return
			_offer_sent = true
	for command: NativeSessionHost.Command in commands:
		var grants := _binding.host_grants()
		if grants != null:
			var result := grants.receive(command)
			if result != null and not result.reply.is_empty():
				_send_host_reliable(command.connection, result.reply)
		elif not _offer_sent or not _binding.receive_acknowledgement(command):
			_begin_close("The peer could not confirm the shared profile binding.")
			return
	var grants := _binding.host_grants()
	if grants != null:
		if not _ready_link:
			_show_connected()
		grants.poll(now, _send_host_reliable)


func _advance_guest_binding(frames: Array[NativeSessionFrame]) -> void:
	if _ready_link:
		var grants := _binding.guest_grants()
		if grants == null:
			return
		for frame: NativeSessionFrame in frames:
			var result := grants.receive(frame)
			if result != null and not result.reply.is_empty():
				_send_guest_reliable(result.reply)
		grants.poll(Time.get_ticks_msec(), _send_guest_reliable)
		return
	for frame: NativeSessionFrame in frames:
		if not _binding.matches_offer(frame):
			_begin_close("The host's shared profile binding does not match this room.")
			return
		_pending_offer = frame
	var now := Time.get_ticks_msec()
	if _pending_offer == null or now < _retry_at:
		return
	_retry_at = now + BINDING_RETRY_MSEC
	var acknowledgement := _binding.receive_offer(_pending_offer)
	if acknowledgement.is_empty():
		return
	if _send_guest_reliable(acknowledgement) != OK:
		_begin_close("The shared profile binding could not be confirmed.")
		return
	_pending_offer = null
	_show_connected()


func _send_host_reliable(connection: int, payload: PackedByteArray) -> Error:
	if _reliable_sequence == Quantity.INT_MAX:
		return ERR_UNAVAILABLE
	var result := _entry.host_socket().send(connection, NativeSessionFrame.Kind.RELIABLE,
		_reliable_sequence + 1, payload)
	if result == OK:
		_reliable_sequence += 1
	return result


func _send_guest_reliable(payload: PackedByteArray) -> Error:
	if _reliable_sequence == Quantity.INT_MAX:
		return ERR_UNAVAILABLE
	var result := _entry.guest_socket().send(NativeSessionFrame.Kind.RELIABLE, _reliable_sequence + 1, payload)
	if result == OK:
		_reliable_sequence += 1
	return result


func _show_connected() -> void:
	_ready_link = true
	_status.text = "Connected to %s." % _peer_name


func _copy_invitation() -> void:
	if _entry == null or not _host or _closing or not _owns_profile():
		return
	var invitation := _entry.invitation_text()
	if not invitation.is_empty():
		DisplayServer.clipboard_set(invitation)
		_status.text = "Invitation copied. Share it privately with %s." % _peer_name


func _begin_close(message: String) -> void:
	if _closing:
		return
	_closing = true
	_binding = null
	_pending_offer = null
	_copy.disabled = true
	_leave.disabled = true
	_status.text = message
	_entry.close()


func _reset_controls() -> void:
	_closing = false
	_ready_link = false
	_returning = false
	_binding = null
	_offer_sent = false
	_pending_offer = null
	_retry_at = 0
	_reliable_sequence = 0
	_host_button.disabled = false
	_join_button.disabled = false
	_fingerprint.editable = true
	_address.editable = true
	_port.editable = true
	_invitation.editable = true
	_invitation.clear()
	_copy.disabled = true
	_leave.disabled = false


func _return_to_preparation() -> void:
	hide()
	_profile = null
	_identity = null
	returned.emit()


func _owns_profile() -> bool:
	return _profile != null and _profile.open_connection_id() == _profile_connection


func _exit_tree() -> void:
	if _entry != null:
		_entry.close()
