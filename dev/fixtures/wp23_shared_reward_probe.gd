extends "res://dev/fixtures/wp23_private_room_probe.gd"
## Keep room admission and profile custody on the normal application path.

const ROSTER := preload("res://src/catalog/starter_roster.tres")
const HOST := SharedStarterOpening.HOST
const GUEST := SharedStarterOpening.GUEST
const APPLIED := RunRewardQueue.Selection.APPLIED
const QUEUED := RunAuthority.Admission.QUEUED

var _rewards: SharedRunRewards
var _choices: RunProgressionPanel
var _epoch: int
var _rejected := 0
var _queued := 0
var _offer: RunRewardQueue.Offer
var _result: Dictionary
var _expected_sequence: int
var _selected: StringName
var _last_press := false


func _exercise_shared_host() -> bool:
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("guest-preparation-ready")), 6000):
		return false
	var guest := RunPreparation.reopen(_app._catalog,
		bytes_to_var(FileAccess.get_file_as_bytes(_folder.path_join("guest-preparation"))))
	var binding := _panel.ready_binding()
	var opening := binding.prepare_shared_starter(_fixture_preparation(&"H01", &"W01"), guest)
	if opening == null:
		return false
	var encounter := opening.open()
	_rewards = SharedRunRewards.host(binding, encounter)
	if _rewards == null or SharedRunRewards.guest(binding) != null:
		return false
	while encounter.next_tick() <= 90 and _rewards.host_ordinals().is_empty():
		if not encounter.close_tick():
			return false
	var host_offer := _rewards.host_offer(1)
	var guest_offer := encounter.reward_offer(GUEST, 1)
	if host_offer == null or guest_offer == null or _rewards.guest_ordinals() != [1]:
		return false
	_panel.set_process(false)
	_choices = _reward_panel()
	_choices.choice_requested.connect(func(ordinal: int, id: StringName) -> void:
		_selected = id
		_last_press = _rewards.request_host_choice(1, ordinal, id) == QUEUED)
	_choices.show_offer(host_offer, ROSTER.display_names, _rewards.host_ordinals())
	if not await _capture("host-reward.png"):
		return false
	var guest_options := guest_offer.options.keys()
	var expected := {"ordinal": guest_offer.ordinal, "earned": guest_offer.earned_at, "ids": guest_options}
	print("WP23_REWARD_HOST_OFFER ", JSON.stringify(expected))
	var connection := _panel._entry.guest_connection
	if _panel._send_host_reliable(connection, _rewards.packet_for_guest(1)) != OK:
		return false
	if not await _until(_host_has_choice, 6500):
		return false
	if (_rejected != 2 or encounter.reward_offer(GUEST, 1).options != guest_offer.options
			or _rewards.host_offer(1).options != host_offer.options or not _rewards.closed_guest_results().is_empty()):
		return false
	if not encounter.close_tick() or not _send_guest_result(connection):
		return false
	if encounter.reward_offer(GUEST, 1) != null or _rewards.host_offer(1).options != host_offer.options:
		return false
	if not await _until(_host_has_choice, 6500):
		return false
	_press(get_viewport().gui_get_focus_owner() as Button)
	if not _last_press or not encounter.close_tick() or not _send_guest_result(connection):
		return false
	var picked := _rank_of(encounter, HOST, _selected)
	var guest_rank := _rank_of(encounter, GUEST, guest_options[0])
	var detached := encounter.closed_input_frame()
	var settled := encounter.settle_orderly_quit()
	_choices.queue_free()
	_panel.set_process(true)
	print("WP23_REWARD_HOST ", JSON.stringify({"invalid_scope": _rejected, "choices": detached["accepted"].size(),
		"host_rank": picked, "guest_rank": guest_rank, "settled": settled}))
	return picked == 1 and guest_rank == 1 and detached["accepted"].size() == 2 and settled


func _guest() -> bool:
	_panel.get_node("%RoomInvitation").text = FileAccess.get_file_as_string(_folder.path_join("invitation"))
	_press(_panel.get_node("%JoinPrivate"))
	if not await _until(_is_connected, 14000):
		return false
	var binding := _panel.ready_binding()
	_rewards = SharedRunRewards.guest(binding)
	if _rewards == null:
		return false
	_epoch = 1
	var preparation := _fixture_preparation(&"H03", &"W02")
	if preparation == null:
		return false
	var file := FileAccess.open(_folder.path_join("guest-preparation"), FileAccess.WRITE)
	if file == null or not file.store_buffer(var_to_bytes(preparation.checkpoint())):
		return false
	file.close()
	_panel.set_process(false)
	if not _write("guest-preparation-ready", "ready") or not await _until(_guest_has_offer, 6500):
		return false
	_choices = _reward_panel()
	_choices.choice_requested.connect(func(ordinal: int, id: StringName) -> void:
		_selected = id
		_last_press = _send_choice(ordinal, id))
	_choices.show_offer(_offer, ROSTER.display_names)
	if not await _capture("guest-reward.png"):
		return false
	var id: StringName = _offer.options.keys()[0]
	print("WP23_REWARD_GUEST_OFFER ", JSON.stringify({"ordinal": _offer.ordinal,
		"earned": _offer.earned_at, "ids": _offer.options.keys()}))
	if (_panel._send_guest_reliable(SharedRewardWire.choice(&"wrong-run", _epoch, _offer.ordinal, id)) != OK
			or _panel._send_guest_reliable(SharedRewardWire.choice(binding.run_id, _epoch + 1, _offer.ordinal, id)) != OK):
		return false
	_press(get_viewport().gui_get_focus_owner() as Button)
	if not _last_press or _selected != id or not await _until(_guest_has_result, 6500):
		return false
	if _result["selection"] != APPLIED or _result["choice"] != id or _result["reward"] != _offer.ordinal:
		return false
	_result.clear()
	if not _send_choice(_offer.ordinal, id) or not await _until(_guest_has_result, 6500):
		return false
	if (_result["selection"] != RunRewardQueue.Selection.UNKNOWN_REWARD or _result["choice"] != id
			or _result["reward"] != _offer.ordinal):
		return false
	print("WP23_REWARD_GUEST ", JSON.stringify({"applied": true, "spent": true, "next_sequence": _expected_sequence}))
	_choices.queue_free()
	_panel.set_process(true)
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("connected")), 6500):
		return false
	_press(_panel.get_node("%LeaveRoom"))
	return await _until(_back_at_preparation, 6000)


func _reward_panel() -> RunProgressionPanel:
	var panel := RunProgressionPanel.new()
	panel.position = Vector2(560, 245)
	panel.z_index = 1
	_panel.add_child(panel)
	return panel


func _host_has_choice() -> bool:
	for command: NativeSessionHost.Command in _panel._entry.poll_host().commands:
		var admission := _rewards.admit_guest(command)
		if admission == QUEUED:
			_queued += 1
		elif admission == RunAuthority.Admission.UNSUPPORTED_ACTION:
			_rejected += 1
	if _queued == 0:
		return false
	var exactly_one := _queued == 1
	_queued = 0
	return exactly_one


func _send_guest_result(connection: int) -> bool:
	var results := _rewards.closed_guest_results()
	return results.size() == 1 and _panel._send_host_reliable(connection, results[0]) == OK


func _guest_has_offer() -> bool:
	for frame: NativeSessionFrame in _panel._entry.poll_guest().frames:
		var decoded := _rewards.read_guest_offer(frame, _epoch, _app._catalog)
		if decoded != null:
			_offer = decoded
	return _offer != null


func _send_choice(ordinal: int, id: StringName) -> bool:
	if _panel._send_guest_reliable(_rewards.guest_choice(_epoch, ordinal, id)) != OK:
		return false
	_expected_sequence = _panel._reliable_sequence
	return true


func _guest_has_result() -> bool:
	for frame: NativeSessionFrame in _panel._entry.poll_guest().frames:
		var result := _rewards.read_guest_result(frame, _epoch)
		if result.get("request_sequence") == _expected_sequence:
			_result = result
	return not _result.is_empty()


static func _rank_of(encounter: StarterEncounter, seat: StringName, id: StringName) -> int:
	return encounter._progression.reward_queue(seat).rank(id)



func _fixture_preparation(hero: StringName, weapon: StringName) -> RunPreparation:
	var shop: ProfileShop = _app._shop
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	return shop.prepare(hero, weapon, [&"", &""], slots)
