extends "res://dev/fixtures/wp23_private_room_probe.gd"
## Drive the normal room, viewport input router and reward controls in two processes.

const GUEST_EXIT_READY := "guest-before-exit"

var _play: SharedStarterPlay
var _start_at: RealmSweep.Point
var _order: String
var _manual: Dictionary[StringName, bool] = {}


func _ready() -> void:
	get_tree().physics_frame.connect(_observe_closed_inputs)
	super._ready()


func _observe_closed_inputs() -> void:
	if not is_instance_valid(_play) or _play._authority == null:
		return
	for event: Dictionary in _play._authority.closed_result().get("accepted", []):
		if event.get("action") == PlayerCommand.MANUAL:
			_manual[event["seat"]] = true


func _host() -> bool:
	_order = OS.get_environment("AGIP_SHARED_EXIT")
	_panel.get_node("%RoomAddress").text = "127.0.0.1"
	_press(_panel.get_node("%HostPrivate"))
	await get_tree().process_frame
	if not _panel.draining():
		return false
	_press(_panel.get_node("%CopyInvitation"))
	await get_tree().process_frame
	var invitation := DisplayServer.clipboard_get()
	if invitation.is_empty() or not _write("invitation", invitation) or not _write("ready", "ready"):
		return false
	if not await _until(_is_connected, 17000):
		return false
	var start: Button = _panel.get_node("%StartSharedRun")
	if not start.disabled:
		return false
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(func() -> bool: return not start.disabled, 8000):
		return false
	var run_id := _panel.ready_binding().run_id
	if not _app._profile.verified_frontier(String(run_id)).is_empty():
		return false
	_press(start)
	if not await _until(_visible_play, 8000):
		return false
	_play = _panel._play
	var frontier: Dictionary = _app._profile.verified_frontier(String(run_id))
	var image: Variant = bytes_to_var(frontier["image"])
	if frontier.get("tick") != 0 or not image is Array:
		return false
	if not await _play_and_choose("host"):
		return false
	var authority := _play._authority
	var guest := SharedStarterOpening.GUEST
	if not await _until(func() -> bool:
		return (authority.movement_acknowledgement(guest) > 0 and authority.reward_offer(guest, 1) == null
			and _opening_manual_complete()),
		6000):
		print("WP23_MANUAL_WAIT ", JSON.stringify({"seats": _manual.keys(),
			"guest_ack": authority.movement_acknowledgement(guest), "guest_spent": authority.reward_offer(guest, 1) == null}))
		return false
	if not _write("host-played", "ready"):
		return false
	if not await _after_host_play(authority):
		return false
	if _order == "guest-first":
		if not await _until(func() -> bool: return authority.party_statuses().get(guest) == &"disconnected", 8000):
			return false
		var last := authority.next_tick()
		if not await _until(func() -> bool: return authority.next_tick() > last + 3, 5000):
			return false
	elif _order == "host-first" and not _play._terminal_visible():
		var guest_ready := _folder.path_join(GUEST_EXIT_READY)
		if not await _until(func() -> bool:
				return FileAccess.file_exists(guest_ready) and not FileAccess.get_file_as_string(guest_ready).is_empty(), 10000):
			print("WP23_GUEST_EXIT_WAIT ", JSON.stringify({"tick": authority.next_tick() - 1,
				"guest_ack": authority.movement_acknowledgement(guest)}))
			return false
		print("WP23_GUEST_READY_BEFORE_END ", FileAccess.get_file_as_string(guest_ready))
	print("WP23_NORMAL_PLAY host-draining")
	_press(_play._end)
	if not await _until(_back_at_preparation, 8500):
		return false
	var status := ProfileOrdinarySession.reopen_status(_app._profile)
	var balance: Quantity = _app._profile.balance(StarterEncounter.COMMON_CURRENCY)
	print("WP23_NORMAL_PLAY ", JSON.stringify({"role": _role, "order": _order, "tick": authority.next_tick() - 1,
		"run": run_id, "clear": status == ProfileOrdinarySession.ReopenStatus.CLEAR,
		"balance": balance.native_at_scale(0), "guest_ack": authority.movement_acknowledgement(guest),
		"manual": _manual.size()}))
	return status == ProfileOrdinarySession.ReopenStatus.CLEAR and balance.sign_value > 0


func _guest() -> bool:
	_order = OS.get_environment("AGIP_SHARED_EXIT")
	_panel.get_node("%RoomInvitation").text = FileAccess.get_file_as_string(_folder.path_join("invitation"))
	_press(_panel.get_node("%JoinPrivate"))
	if not await _until(_is_connected, 17000):
		return false
	var run_id := _panel.ready_binding().run_id
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(_visible_play, 15000):
		return false
	_play = _panel._play
	if not await _play_and_choose("guest") or not await _until(
			func() -> bool: return FileAccess.file_exists(_folder.path_join("host-played")), 8000):
		return false
	if not await _before_guest_exit():
		return false
	var active := not _play._ending and not _play._terminal_visible()
	if active:
		if not await _until(_has_confirmed_guest_movement, 6500):
			print("WP23_GUEST_MOVEMENT_WAIT ", JSON.stringify(_guest_frontier()))
			return false
	var confirmed := _guest_frontier()
	if active:
		print("WP23_GUEST_MOVEMENT_CONFIRMED ", JSON.stringify(confirmed))
		if _order == "host-first" and not _write(GUEST_EXIT_READY, JSON.stringify(confirmed)):
			return false
	if _order == "host-first" and not await _until(func() -> bool:
			return is_instance_valid(_play) and _play._host_finished, 8500):
		return false
	var host_ended := _play._host_finished
	_press(_play._end)
	if not await _until(_back_at_preparation, 8500):
		return false
	print("WP23_NORMAL_PLAY ", JSON.stringify({"role": _role, "order": _order,
		"tick": confirmed["view"], "run": run_id, "ack": confirmed["ack"], "host_ended": host_ended}))
	return confirmed["ack"] > 0 and host_ended == (_order == "host-first")


func _has_confirmed_guest_movement() -> bool:
	if not is_instance_valid(_play) or not _play._network or _play._ending or _play._movement.needs_baseline():
		return false
	if _play._movement.view_ahead(_play._view.tick, SharedStarterPlay.MOVEMENT_VIEW_GAP):
		return false
	var scope := _play._movement.confirmed_scope()
	var recipient := _play._replica._latest
	return (scope != null and recipient != null and scope.state.acknowledged > 0
		and recipient.epoch == scope.state.epoch and recipient.baseline == scope.state.baseline
		and recipient.tick >= scope.state.tick and _play._view.tick == recipient.tick)


func _guest_frontier() -> Dictionary:
	var scope := _play._movement.confirmed_scope()
	return {"view": _play._view.tick, "movement": scope.state.tick if scope != null else -1,
		"epoch": scope.state.epoch if scope != null else -1,
		"ack": scope.state.acknowledged if scope != null else -1,
		"baseline": scope.state.baseline if scope != null else -1}


func _visible_play() -> bool:
	return _panel._play != null and _panel._play.visible and _panel._play._view != null and not _panel.visible


func _after_host_play(_authority: StarterEncounter) -> bool:
	return true


func _before_guest_exit() -> bool:
	return true


func _play_and_choose(label: String) -> bool:
	var view := _play._view
	if view == null or view.player == null or view.others.is_empty() or _play._cells.is_empty():
		return false
	_start_at = view.player.at
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = pressed
		click.position = get_viewport().get_visible_rect().size * 0.5 + Vector2(-38, 0)
		click.global_position = click.position
		get_viewport().push_input(click, true)
	if not await _until(func() -> bool: return _play._view.player.at.x < _start_at.x - 5, 5000):
		return false
	if not await _until(func() -> bool: return _play._reward.visible, 6500):
		return false
	_press(_play._reward)
	if not _play._panel.visible or not await _capture(label + "-reward.png"):
		return false
	var choice := _initial_reward_card()
	if choice == null or not _play._panel.is_ancestor_of(choice):
		return false
	if not await _confirm_initial_reward(label, choice):
		return false
	if not await _capture(label + "-play.png"):
		return false
	if not _exercise_opening_manual():
		return true
	# Device events arrive between rendered frames. Poll repeated deliberate
	# clicks while the other seat catches up with its recipient baseline.
	for _attempt: int in 5:
		if not is_instance_valid(_play) or _play._ending:
			return false
		var before := _play._router._pending.size()
		for pressed: bool in [true, false]:
			var manual := InputEventMouseButton.new()
			manual.button_index = MOUSE_BUTTON_LEFT
			manual.pressed = pressed
			manual.position = get_viewport().get_visible_rect().size * 0.5 + Vector2(64, 0)
			manual.global_position = manual.position
			get_viewport().push_input(manual, true)
		var actions: Array[StringName] = []
		for command: PlayerCommand in _play._router._pending.slice(before):
			actions.append(command.action)
		print("WP23_DEVICE_CLICK ", JSON.stringify({"role": _role, "actions": actions}))
		await get_tree().create_timer(0.10).timeout
	return true



func _initial_reward_card() -> Button:
	return get_viewport().gui_get_focus_owner() as Button


func _confirm_initial_reward(_label: String, choice: Button) -> bool:
	_press(choice)
	return await _until(func() -> bool: return not _play._panel.visible and 1 not in _play._ordinals(), 6500)


func _opening_manual_complete() -> bool:
	return _manual.size() == 2


func _exercise_opening_manual() -> bool:
	return true
