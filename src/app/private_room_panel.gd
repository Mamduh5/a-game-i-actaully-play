class_name PrivateRoomPanel
extends PanelContainer
## Owns one normal preparation connection, including its transport drain.

signal returned

const BINDING_RETRY_MSEC := 250
const END_ACK_MSEC := 2000
const END_NOTICE := 1
const END_ACK := 2
const RECOVERY_RETRY_MSEC := 1000

@onready var _fingerprint: LineEdit = %RoomFingerprint
@onready var _address: LineEdit = %RoomAddress
@onready var _port: SpinBox = %RoomPort
@onready var _invitation: LineEdit = %RoomInvitation
@onready var _host_button: Button = %HostPrivate
@onready var _join_button: Button = %JoinPrivate
@onready var _copy: Button = %CopyInvitation
@onready var _leave: Button = %LeaveRoom
@onready var _ready_button: Button = %ConfirmPreparation
@onready var _launch: Button = %StartSharedRun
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
var _local_preparation: RunPreparation
var _opening: SharedStarterOpening
var _play: SharedStarterPlay
var _sequenced_sequence: int
var _retry_open_at: int
var _retry_exit_at: int
var _end_ack_due: int
var _leaving_play := false
var _link_recovery: RunRecoveryWindow
var _next_recovery_attempt: int
var _parked_clock_pending := false
var _parked_deadline: Array = []
var _cold_room: SharedStarterOpening.ParkedRoom
var _cold_catalog: DefinitionCatalog
var _cold_ready: NativeSessionHost.Command
var _cold_failed := false
var recovery_interrupted := false


func _ready() -> void:
	_fingerprint.max_length = 64
	_address.max_length = 45
	_invitation.max_length = NativeSessionInvitation.MAX_TEXT_CHARS
	_host_button.pressed.connect(_start.bind(true))
	_join_button.pressed.connect(_start.bind(false))
	_copy.pressed.connect(_copy_invitation)
	_leave.pressed.connect(close_room)
	_ready_button.pressed.connect(_confirm_preparation)
	_launch.pressed.connect(_open_shared_game)
	set_process(false)


func open_room(profile: ProfileStore, local: ProfileLocalIdentity, fingerprint: String,
		rules: StringName, catalog: StringName, preparation: RunPreparation = null) -> bool:
	if (_entry != null or profile == null or local == null or profile.open_connection_id() == 0
			or (preparation != null and preparation.catalog_revision != catalog)
			or not ProfileGrant.valid_field(String(rules)) or not ProfileGrant.valid_field(String(catalog))):
		return false
	_profile = profile
	_identity = local
	_profile_connection = profile.open_connection_id()
	_rules = rules
	_catalog = catalog
	_local_preparation = preparation
	_fingerprint.text = fingerprint
	_status.text = ""
	recovery_interrupted = false
	_reset_controls()
	show()
	_fingerprint.grab_focus()
	return true


func recover_original_room(profile: ProfileStore, local: ProfileLocalIdentity, catalog: DefinitionCatalog,
		run: StringName) -> bool:
	if _entry != null or profile == null or local == null or catalog == null:
		return false
	var cut := SharedAdmissionSuffix.latest_parked_listener(profile, run)
	if cut.is_empty():
		return false
	var connection := profile.open_connection_id()
	var clock := await RecoveryElapsedClock.observe(get_tree())
	if _entry != null or profile.open_connection_id() != connection:
		return false
	var room := SharedStarterOpening.prepare_original_room(profile, catalog, local, cut, clock)
	if room == null or not open_room(profile, local, room.pairing.card_fingerprint, SoloStarterRun.RULES, catalog.revision):
		return false
	var entry := PrivateCooperativeEntry.reopen_host(profile, local, room)
	if entry == null:
		hide()
		return false
	_start_entry(entry, room.pairing, true)
	_cold_room = room
	_cold_catalog = catalog
	_cold_ready = null
	_cold_failed = false
	_link_recovery = room._return_window
	_copy.disabled = true
	_status.text = "Waiting for %s to return to the original run." % _peer_name
	return true


func close_room() -> void:
	if _cold_room != null:
		_cold_failed = true
		return
	if _play != null:
		_begin_play_exit()
		return
	if not visible:
		return
	_returning = true
	if _entry == null:
		_return_to_preparation()
	else:
		_begin_close("Closing the private connection…")


func draining() -> bool:
	return _entry != null or _play != null


func ready_binding() -> PrivateRunBinding:
	return _binding if _entry != null and _ready_link and not _closing and _entry.ready() else null


func prepare_ready_starter() -> SharedStarterOpening:
	var binding := ready_binding()
	return binding.prepare_ready_starter() if binding != null else null


func local_recipe_progression() -> ProfileProgression:
	if not _owns_profile() or _local_preparation == null:
		return null
	return ProfileProgression.open(_profile, _local_preparation.catalog)


func game_connection() -> int:
	return _entry.guest_connection if _entry != null else 0


func game_generation() -> int:
	return _entry.generation if _entry != null else 0


func send_game(payload: PackedByteArray, reliable: bool = false) -> bool:
	var error := ERR_UNAVAILABLE
	if _entry != null and _entry.ready() and not payload.is_empty():
		if reliable:
			error = (_send_host_reliable(_entry.guest_connection, payload) if _host
				else _send_guest_reliable(payload))
		elif _sequenced_sequence < Quantity.INT_MAX:
			var sequence := _sequenced_sequence + 1
			error = (_entry.host_socket().send(_entry.guest_connection, NativeSessionFrame.Kind.SEQUENCED,
				sequence, payload) if _host else _entry.guest_socket().send(NativeSessionFrame.Kind.SEQUENCED,
				sequence, payload))
			if error == OK:
				_sequenced_sequence = sequence
	if error != OK:
		game_transport_failed()
	return error == OK


func game_transport_failed() -> void:
	if _play == null:
		return
	if (_entry != null and not _closing and (_host or not _entry.ready())
			and _begin_link_recovery(_host and not _entry.is_open())):
		if _host:
			_entry.drop_guest_link()
		return
	_play.disconnect_peer()
	if _entry != null and not _closing:
		_begin_close("The private connection ended.")
	if not _host and not _play.visible:
		_begin_play_exit()


func _begin_link_recovery(park_host: bool) -> bool:
	var declared_at := Time.get_ticks_msec()
	if _leaving_play or not _play.begin_link_recovery(park_host):
		return false
	if park_host:
		_entry.park_host_link()
	if _link_recovery == null or _link_recovery.is_guest_link():
		_link_recovery = RunRecoveryWindow.begin(declared_at, _host and not park_host)
		_next_recovery_attempt = 0
		_parked_clock_pending = false
		_parked_deadline.clear()
		if _host and park_host and _link_recovery != null:
			_capture_parked_deadline(_link_recovery, declared_at)
	return _link_recovery != null


func _capture_parked_deadline(window: RunRecoveryWindow, declared_at: int) -> void:
	_parked_clock_pending = true
	var clock := await RecoveryElapsedClock.observe(get_tree())
	if _link_recovery != window:
		return
	if clock != null:
		_parked_deadline = clock.retain_deadline(declared_at)
	_parked_clock_pending = false


func parked_return_deadline() -> Variant:
	return null if _parked_clock_pending else _parked_deadline


func adopt_recovery_generation() -> bool:
	var window := _link_recovery
	var entry := _entry
	if (_host or _leaving_play or window == null or entry == null or entry.generation == Quantity.INT_MAX
			or not window.check(Time.get_ticks_msec())):
		return false
	var changed := await entry.advance_guest_recovery_generation(entry.generation + 1)
	return changed and _entry == entry and _link_recovery == window and window.check(Time.get_ticks_msec())


func _admitted_recovery_link() -> void:
	if (_link_recovery == null or not _link_recovery.authenticated_return(Time.get_ticks_msec())
			or not _binding.restore_live_link(_identity, _paired_fingerprint)):
		_expire_link_recovery()
		return
	_play.confirm_recovery_link()


func _poll_live_recovery(now: int) -> void:
	if _link_recovery == null:
		return
	if not _link_recovery.check(now):
		_expire_link_recovery()
	elif not _entry.is_open() and now >= _next_recovery_attempt:
		_next_recovery_attempt = now + RECOVERY_RETRY_MSEC
		if _host:
			_entry.retry_host_link(_identity, _play.confirm_parked_recovery_interval)
		else:
			_entry.retry_guest_link(_identity)


func _expire_link_recovery() -> void:
	if _host and _link_recovery != null and _link_recovery.is_guest_link():
		_entry.drop_guest_link()
		if _begin_link_recovery(false):
			return
	_play.expire_link_recovery()
	_begin_close("The original connection could not be restored.")


func has_recovery_time() -> bool:
	return _link_recovery != null and _link_recovery.check(Time.get_ticks_msec())


func complete_link_recovery() -> void:
	_link_recovery = null
	_next_recovery_attempt = 0
	_parked_clock_pending = false
	_parked_deadline.clear()


func _open_shared_game() -> void:
	var binding := ready_binding()
	if not _host or binding == null or _play != null:
		return
	if _opening == null:
		_opening = binding.prepare_ready_starter()
	if _opening == null:
		return
	_launch.disabled = true
	_ready_button.disabled = true
	var authority := _opening.open()
	if authority == null:
		_status.text = "Saving the shared run. Waiting for storage."
		_retry_open_at = Time.get_ticks_msec() + BINDING_RETRY_MSEC
		return
	_retry_open_at = 0
	if _make_play(binding, authority):
		_play.start_host()


func _make_play(binding: PrivateRunBinding, authority: StarterEncounter = null, catalog: DefinitionCatalog = null) -> bool:
	var play := SharedStarterPlay.new()
	var definitions := catalog
	if definitions == null and _local_preparation != null:
		definitions = _local_preparation.catalog
	if definitions == null or not play.configure(self, binding, definitions, authority):
		play.free()
		if _cold_room == null:
			_begin_close("The shared run could not start.")
		return false
	_play = play
	_play.began.connect(hide)
	_play.end_requested.connect(_begin_play_exit)
	get_parent().add_child(_play)
	return true


func _begin_play_exit() -> void:
	if _play == null or _leaving_play:
		return
	_leaving_play = true
	_play.freeze()
	_finish_play_exit()


func _finish_play_exit() -> void:
	var now := Time.get_ticks_msec()
	if _end_ack_due > 0 and now < _end_ack_due and _entry != null and _entry.ready():
		return
	if not _play.settle():
		_retry_exit_at = now + BINDING_RETRY_MSEC
		return
	if _host and _end_ack_due == 0 and ready_binding() != null:
		if send_game(_end_packet(END_NOTICE), true):
			_end_ack_due = now + END_ACK_MSEC
			_retry_exit_at = now + BINDING_RETRY_MSEC
			return
	_complete_play_exit()


func _complete_play_exit() -> void:
	_play.queue_free()
	_play = null
	_leaving_play = false
	_returning = true
	if _entry == null:
		set_process(false)
		_return_to_preparation()
	elif not _closing:
		_begin_close("Closing the private connection?")


func _end_body(stage: int) -> PackedByteArray:
	return PackedByteArray([stage]) + String(_binding.run_id).sha256_buffer()


func _end_packet(stage: int) -> PackedByteArray:
	return ReplicationMessage.pack(ReplicationMessage.Kind.RUN_END, _end_body(stage))


func _receive_end(command: NativeSessionHost.Command, wire: ReplicationMessage) -> void:
	if (_leaving_play and _end_ack_due > 0 and _binding.owns_reward_command(command)
			and wire.body == _end_body(END_ACK)):
		_end_ack_due = Time.get_ticks_msec()
		_retry_exit_at = 0


func _refresh_start() -> void:
	var binding := ready_binding()
	_launch.visible = _host and binding != null and _local_preparation != null
	_launch.disabled = (not _launch.visible or _opening != null
		or not binding.local_preparation_ready() or not binding.peer_preparation_ready())


func _confirm_preparation() -> void:
	var binding := ready_binding()
	if binding == null or _local_preparation == null or _ready_button.disabled:
		return
	if _host:
		if not binding.ready_host_preparation(_local_preparation):
			return
		_status.text = "Both preparations are ready." if binding.peer_preparation_ready() else "Waiting for the guest to be ready."
	else:
		var packet := binding.guest_preparation_packet(_local_preparation)
		if packet.is_empty() or _send_guest_reliable(packet) != OK:
			_begin_close("Your preparation could not be sent.")
			return
		_status.text = "Waiting for the host to confirm your preparation."
	_ready_button.disabled = true
	_refresh_start()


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
	_start_entry(_entry, peer, hosting)


func _start_entry(entry: PrivateCooperativeEntry, peer: ProfilePeerPairing, hosting: bool) -> void:
	_entry = entry
	_host = hosting
	_invitation.clear()
	_peer_name = peer.peer_profile
	_paired_fingerprint = peer.card_fingerprint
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
	if _cold_room != null:
		_poll_cold_recovery()
		return
	var now := Time.get_ticks_msec()
	if _leaving_play and now >= _retry_exit_at:
		_finish_play_exit()
	if _retry_open_at > 0 and now >= _retry_open_at:
		_open_shared_game()
	if _entry == null:
		return
	if not _owns_profile():
		_begin_close("The original profile is no longer open.")
	if _host:
		_poll_host_session()
	else:
		_poll_guest_session()
	_poll_live_recovery(Time.get_ticks_msec())
	if not _entry.is_open() and _link_recovery == null:
		_entry = null
		if _play != null:
			return
		set_process(false)
		if _returning:
			_return_to_preparation()
		else:
			_reset_controls()


func _poll_cold_recovery() -> void:
	var events := _entry.poll_host()
	# The admission callback can advance the retained window during the pump.
	var now := Time.get_ticks_msec()
	var room := _cold_room
	if (not _owns_profile() or not _link_recovery.check(now) or not _entry.is_open() or events.failure
			or events.departures > 0 or (room._offered_generation > 0 and not events.lost_seats.is_empty())):
		_cold_failed = true
	if _cold_failed:
		_finish_cold_interruption(room, now)
		return
	var socket := _entry.host_socket()
	if socket == null:
		return
	for command: NativeSessionHost.Command in events.commands:
		if not socket.controls_command(command) or command.frame.kind != NativeSessionFrame.Kind.RELIABLE:
			continue
		var wire := ReplicationMessage.read(command.frame)
		if wire == null or wire.kind != ReplicationMessage.Kind.RUN_RECOVERY:
			continue
		var frame := SharedRecoveryFrame.read(wire.body, room._run)
		if room.matches_request(frame) and room._offered_generation == 0:
			var baseline := room.baseline_for(frame)
			if baseline == null:
				continue
			for packet: PackedByteArray in baseline.packets:
				if _send_host_reliable(command.connection, packet) != OK:
					return
		elif room.matches_ready(frame) and room._offered_generation == 0:
			_cold_ready = command
		elif room.matches_generation_ack(socket, command):
			_cold_failed = not _start_restored_game(room, socket, command)
			return
	if _cold_ready == null or now < _retry_at or not socket.controls_command(_cold_ready):
		return
	_retry_at = now + BINDING_RETRY_MSEC
	if _reliable_sequence < Quantity.INT_MAX and room.offer_next_generation(socket, _cold_ready, _reliable_sequence + 1):
		_reliable_sequence += 1
		_cold_ready = null
		_cold_failed = not _entry.follow_host_recovery_generation(room._offered_generation)


func _start_restored_game(room: SharedStarterOpening.ParkedRoom, socket: NativeSessionHost,
		command: NativeSessionHost.Command) -> bool:
	var binding := PrivateRunBinding.reopen_host(_entry, _profile, _identity, _paired_fingerprint, _rules, _catalog)
	if binding == null:
		return false
	var authority := room.activate_authority(socket, command)
	if authority == null or not binding.attach_restored_opening(room) or not _make_play(binding, authority, _cold_catalog):
		return false
	_binding = binding
	_ready_link = true
	_offer_sent = true
	if not _play.start_restored(room):
		_play.freeze()
		_play.queue_free()
		_play = null
		return false
	_cold_room = null
	_cold_catalog = null
	complete_link_recovery()
	return true


func _finish_cold_interruption(room: SharedStarterOpening.ParkedRoom, now: int) -> void:
	if now < _retry_at:
		return
	_retry_at = now + BINDING_RETRY_MSEC
	if (_owns_profile() and not SharedRunInterruption.confirm(_profile, String(room._run), _identity.signing_key(),
			maxi(room._generation, room._offered_generation), room._epoch, room._tick)):
		_status.text = "Run interrupted. Saving the interruption record."
		return
	_cold_room = null
	_cold_catalog = null
	_cold_ready = null
	recovery_interrupted = true
	_returning = true
	_begin_close("Run interrupted. The original connection could not be restored.")


func _poll_host_session() -> void:
	var events := _entry.poll_host()
	if not _closing:
		if events.departures > 0:
			if _play != null:
				_play.disconnect_peer()
			_begin_close("%s left the private room." % _peer_name)
		elif events.failure or not events.lost_seats.is_empty():
			if _play == null or not _begin_link_recovery(events.failure):
				game_transport_failed()
				if _play == null:
					_begin_close("The private connection ended.")
		elif not _ready_link and _entry.invitation_text().is_empty() and not _entry.ready():
			_begin_close("The invitation expired. Start hosting again to issue a new one.")
		if _link_recovery != null and not events.admitted.is_empty():
			_admitted_recovery_link()
	if _prepare_binding():
		_advance_host_binding(events.commands)


func _poll_guest_session() -> void:
	var events := _entry.poll_guest()
	if not _closing:
		if events.ended or events.failure:
			if _play != null:
				game_transport_failed()
			else:
				_begin_close("The private connection ended." if _ready_link else "The host did not admit this profile.")
		elif _link_recovery != null and events.admitted:
			_admitted_recovery_link()
	if _prepare_binding():
		_advance_guest_binding(events.frames)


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
			var wire := ReplicationMessage.read(command.frame)
			if wire != null and wire.kind == ReplicationMessage.Kind.RUN_PREPARATION:
				var catalog := _local_preparation.catalog if _local_preparation != null else null
				var reply := _binding.accept_guest_preparation(command, catalog)
				if reply.is_empty() or _send_host_reliable(command.connection, reply) != OK:
					_begin_close("The guest's preparation could not be confirmed.")
					return
				_status.text = ("Both preparations are ready." if _binding.local_preparation_ready()
					else "Guest preparation is ready.")
				_refresh_start()
				continue
			if _play != null and wire != null:
				if wire.kind == ReplicationMessage.Kind.RUN_END:
					_receive_end(command, wire)
					continue
				if wire.kind == ReplicationMessage.Kind.RUN_RECOVERY:
					if _link_recovery != null and _binding.owns_reward_command(command):
						_play.receive_recovery(SharedRecoveryFrame.read(wire.body, _binding.run_id))
					continue
				_play.host_input(command, wire)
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
			var wire := ReplicationMessage.read(frame)
			if wire != null and wire.kind == ReplicationMessage.Kind.RUN_PREPARATION:
				if not _binding.confirm_guest_preparation(frame):
					_begin_close("The host confirmed a different preparation.")
					return
				_status.text = "Your preparation is ready."
				continue
			if wire != null and wire.kind == ReplicationMessage.Kind.RUN_END:
				if _play != null and _binding.owns_reward_frame(frame) and wire.body == _end_body(END_NOTICE):
					_play.host_ended()
					send_game(_end_packet(END_ACK), true)
				continue
			if wire != null and wire.kind == ReplicationMessage.Kind.RUN_RECOVERY:
				if _link_recovery != null and _play != null and _binding.owns_reward_frame(frame):
					_play.receive_recovery(SharedRecoveryFrame.read(wire.body, _binding.run_id))
				continue
			if wire != null and wire.kind in [ReplicationMessage.Kind.BASELINE, ReplicationMessage.Kind.SNAPSHOT_PART,
					ReplicationMessage.Kind.STATE, ReplicationMessage.Kind.VIEW, ReplicationMessage.Kind.VIEW_STATE,
					ReplicationMessage.Kind.ROOM_STATE, ReplicationMessage.Kind.RUN_REWARD, ReplicationMessage.Kind.RUN_STORAGE_WAIT]:
				if _play == null:
					if not _binding.local_preparation_ready() or not wire.kind in [ReplicationMessage.Kind.BASELINE,
							ReplicationMessage.Kind.SNAPSHOT_PART]:
						continue
					if not _make_play(_binding):
						return
				_play.receive(frame, wire)
				continue
			var result := grants.receive(frame)
			if result != null and not result.reply.is_empty():
				if _play != null and result.receipt.id.begins_with("apply/"):
					_play.refresh_recipe_inspection()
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
	_ready_button.visible = _local_preparation != null
	_ready_button.disabled = not _ready_button.visible or _binding.local_preparation_ready()
	if _host and _binding.peer_preparation_ready():
		_status.text = "Both preparations are ready." if _binding.local_preparation_ready() else "Guest preparation is ready."
	else:
		_status.text = "Connected to %s." % _peer_name
	_refresh_start()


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
	complete_link_recovery()
	_binding = null
	_pending_offer = null
	_copy.disabled = true
	_leave.disabled = true
	_ready_button.disabled = true
	_status.text = message
	_launch.disabled = true
	_retry_open_at = 0
	_opening = null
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
	_sequenced_sequence = 0
	_retry_open_at = 0
	_retry_exit_at = 0
	_end_ack_due = 0
	_opening = null
	_launch.hide()
	_launch.disabled = true
	_host_button.disabled = false
	_join_button.disabled = false
	_fingerprint.editable = true
	_address.editable = true
	_port.editable = true
	_invitation.editable = true
	_invitation.clear()
	_copy.disabled = true
	_leave.disabled = false
	_ready_button.hide()
	_ready_button.disabled = true


func _return_to_preparation() -> void:
	hide()
	_profile = null
	_identity = null
	_local_preparation = null
	returned.emit()


func _owns_profile() -> bool:
	return _profile != null and _profile.open_connection_id() == _profile_connection


func _exit_tree() -> void:
	if _entry != null:
		_entry.close()
