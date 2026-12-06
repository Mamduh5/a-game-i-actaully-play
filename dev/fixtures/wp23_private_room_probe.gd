extends Node
## Use the actual preparation controls with two cold, already paired profiles.

const SHELL := preload("res://src/app/main.tscn")

var _app: Variant
var _panel: PrivateRoomPanel
var _role: String
var _folder: String
var _connected := false
var _saved := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 5 or args[0] not in ["host", "guest"] or not DirAccess.dir_exists_absolute(args[4]):
		_finish(false, "arguments")
		return
	_role = args[0]
	_folder = args[4]
	_app = SHELL.instantiate()
	get_tree().root.add_child(_app)
	await get_tree().process_frame
	_app.get_node("%ProfileName").text = args[1]
	_press(_app.get_node("%OpenProfile"))
	await get_tree().process_frame
	_press(_app.get_node("%PrepareIdentity"))
	if not await _until(func() -> bool: return _app._local_identity != null, 15000):
		_finish(false, "cold profile")
		return
	if OS.get_environment("AGIP_WP23_SHARED_START") == "1" and not await _choose_shared_preparation():
		_finish(false, "player preparation")
		return
	_press(_app.get_node("%OpenPrivateRoom"))
	await get_tree().process_frame
	_panel = _app.get_node("PrivateRoom")
	if not _panel.visible:
		_finish(false, "private room")
		return
	_panel.get_node("%RoomFingerprint").text = args[3]
	_panel.get_node("%RoomPort").value = args[2].to_int()
	if _role == "host":
		if not await _host():
			_finish(false, "host session")
			return
	elif not await _guest():
		_finish(false, "guest session")
		return
	_finish(true, "returned")


func _host() -> bool:
	_panel.get_node("%RoomAddress").text = "8.8.8.8"
	_press(_panel.get_node("%HostPrivate"))
	await get_tree().process_frame
	if _panel.draining() or not _panel._status.text.contains("private IP"):
		return false
	_panel.get_node("%RoomAddress").text = "127.0.0.1"
	_press(_panel.get_node("%HostPrivate"))
	await get_tree().process_frame
	if not _panel.draining() or _panel._entry.ready():
		return false
	_press(_panel.get_node("%CopyInvitation"))
	await get_tree().process_frame
	var invitation := DisplayServer.clipboard_get()
	if invitation.is_empty() or not _write("invitation", invitation):
		return false
	if not _write("ready", "ready") or not await _until(_is_connected, 17000):
		return false
	if OS.get_environment("AGIP_WP23_SHARED_START") == "1" and not await _exercise_shared_host():
		return false
	if not await _capture("host-connected.png") or not _write("connected", "ready"):
		return false
	if not await _until(func() -> bool: return _panel._closing, 12000):
		return false
	print("WP23_PRIVATE_ROOM host-draining")
	if not await _until(func() -> bool: return not _panel.draining(), 5000):
		return false
	if not _panel._status.text.contains("left the private room"):
		return false
	_press(_panel.get_node("%LeaveRoom"))
	return await _until(_back_at_preparation, 3000)


func _guest() -> bool:
	_panel.get_node("%RoomInvitation").text = "invalid invitation"
	_press(_panel.get_node("%JoinPrivate"))
	await get_tree().process_frame
	if _panel.draining() or not _panel._status.text.contains("could not be used"):
		return false
	_panel.get_node("%RoomInvitation").text = FileAccess.get_file_as_string(_folder.path_join("invitation"))
	_press(_panel.get_node("%JoinPrivate"))
	if not await _until(_is_connected, 14000):
		return false
	if OS.get_environment("AGIP_WP23_SHARED_START") == "1":
		var binding := _panel.ready_binding()
		if binding == null or binding.local_preparation_ready():
			return false
		_press(_panel.get_node("%ConfirmPreparation"))
		if not await _until(binding.local_preparation_ready, 5000) or _panel.prepare_ready_starter() != null:
			return false
		print("WP23_SHARED_PREPARED_GUEST ", JSON.stringify({"confirmed": true, "status": _panel._status.text}))
	if not await _capture("guest-connected.png"):
		return false
	if not _panel.get_node("%RoomInvitation").text.is_empty():
		return false
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("connected")), 6000):
		return false
	_press(_panel.get_node("%LeaveRoom"))
	return await _until(_back_at_preparation, 6000)


func _exercise_shared_host() -> bool:
	var binding := _panel.ready_binding()
	if binding == null or _panel.prepare_ready_starter() != null or binding.local_preparation_ready():
		return false
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(func() -> bool: return binding.local_preparation_ready() and binding.peer_preparation_ready(), 5000):
		return false
	var opening := _panel.prepare_ready_starter()
	if opening == null or _panel.prepare_ready_starter() != null:
		return false
	if not _app._profile.frontier(String(binding.run_id)).is_empty():
		return false
	var encounter := opening.open()
	if encounter == null:
		return false
	var opening_receipt: Dictionary = _app._profile.verified_frontier(String(binding.run_id))
	var guest_view := encounter.view_for(SharedStarterOpening.GUEST)
	var host_view := encounter.view_for(SharedStarterOpening.HOST)
	if (opening_receipt.get("tick") != 0 or guest_view == null or host_view == null
			or host_view.player.at.y - guest_view.player.at.y != 38.0):
		return false
	var envelope: Array = bytes_to_var(opening_receipt.image)
	var progression: Dictionary = bytes_to_var(envelope[3])
	var host_preparation: Array = progression.preparation[SharedStarterOpening.HOST]
	var guest_preparation: Array = progression.preparation[SharedStarterOpening.GUEST]
	if (host_preparation[0] != &"H01" or host_preparation[1] != &"W01" or host_preparation[3][0] != &"P02"
			or guest_preparation[0] != &"H03" or guest_preparation[1] != &"W02" or guest_preparation[3][0] != &"P04"):
		return false
	print("WP23_SHARED_PREPARED_HOST ", JSON.stringify({"both_ready": true,
		"host": [host_preparation[0], host_preparation[1], host_preparation[3][0]],
		"guest": [guest_preparation[0], guest_preparation[1], guest_preparation[3][0]]}))
	while encounter.next_tick() <= 90 and encounter.reward_ordinals(SharedStarterOpening.HOST).is_empty():
		if not encounter.close_tick():
			return false
	var host_offer := encounter.reward_offer(SharedStarterOpening.HOST, 1)
	var guest_offer := encounter.reward_offer(SharedStarterOpening.GUEST, 1)
	var tick := encounter.next_tick() - 1
	var settled := encounter.settle_orderly_quit()
	var earned := host_offer != null and guest_offer != null and host_offer.earned_at == tick and guest_offer.earned_at == tick
	print("WP23_SHARED_START ", JSON.stringify({"tick": tick, "frontier": opening_receipt.tick,
		"seats": [SharedStarterOpening.HOST, SharedStarterOpening.GUEST], "settled": settled, "earned": earned}))
	return tick > 0 and earned and settled


func _choose_shared_preparation() -> bool:
	var hosting := _role == "host"
	if (not _select(_app.get_node("%HeroChoice"), &"H01" if hosting else &"H03")
			or not _select(_app.get_node("%WeaponChoice"), &"W01" if hosting else &"W02")):
		return false
	_press(_app.get_node("%ChooseCandidates"))
	await get_tree().process_frame
	var editor := _app.get_node("CandidateEditor") as RunProgressionPanel
	if not editor.visible or not _select(editor._candidates[0], &"P02" if hosting else &"P04"):
		return false
	_press(editor.find_child("ApplyCandidates", true, false))
	await get_tree().process_frame
	return not editor.visible and _app.get_node("Layout").visible


func _select(choice: OptionButton, selected: StringName) -> bool:
	for index: int in choice.item_count:
		if choice.get_item_metadata(index) == selected and not choice.is_item_disabled(index):
			choice.select(index)
			choice.item_selected.emit(index)
			return true
	return false


func _press(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var input := InputEventMouseButton.new()
		input.position = point
		input.global_position = point
		input.pressed = pressed
		input.button_index = MOUSE_BUTTON_LEFT
		get_viewport().push_input(input, true)


func _until(test: Callable, delay_msec: int) -> bool:
	var deadline := Time.get_ticks_msec() + delay_msec
	while Time.get_ticks_msec() < deadline:
		if test.call():
			return true
		await get_tree().process_frame
	return false


func _is_connected() -> bool:
	var binding := _panel.ready_binding()
	var shared_start := OS.get_environment("AGIP_WP23_SHARED_START") == "1"
	if binding == null or (not shared_start and not _panel._status.text.begins_with("Connected to")):
		return false
	var profile: ProfileStore = _app._profile
	var is_host := _role == "host"
	var recipient: String = _panel._peer_name if is_host else profile.identity()
	var retained := profile.grant_binding(String(binding.run_id), recipient)
	if retained == null:
		return false
	if is_host:
		var local := profile.grant_binding(String(binding.run_id), profile.identity())
		if (local == null or binding.host_grants() == null
				or ProfileGrant.fingerprint(local.issuer) != ProfileGrant.fingerprint(retained.issuer)):
			return false
	elif binding.guest_grants() == null:
		return false
	if not _connected:
		var digest := ProfileMutation.retain_binding(retained).record().sha256_text()
		print("WP23_ROOM_BINDING ", JSON.stringify({"run": binding.run_id, "recipient": recipient, "digest": digest}))
	_connected = true
	return _connected


func _back_at_preparation() -> bool:
	return (not _panel.visible and not _panel.draining() and _panel.ready_binding() == null
		and _app.get_node("Layout").visible)


func _capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	_saved = get_viewport().get_texture().get_image().save_png(_folder.path_join(name)) == OK
	return _saved


func _write(name: String, value: String) -> bool:
	var file := FileAccess.open(_folder.path_join(name), FileAccess.WRITE)
	return file != null and file.store_string(value)


func _finish(passed: bool, stage: String) -> void:
	print("WP23_PRIVATE_ROOM ", JSON.stringify({"passed": passed, "stage": stage, "role": _role,
		"connected": _connected, "captured": _saved}))
	if passed:
		_app.request_orderly_quit()
	else:
		get_tree().quit(1)
