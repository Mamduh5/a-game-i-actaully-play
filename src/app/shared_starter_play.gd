class_name SharedStarterPlay
extends Node2D
## Normal private play. The room keeps the authenticated link and its lane
## counters. Only the host closes simulation ticks.

signal began
signal end_requested

const HOST := SharedStarterOpening.HOST
const GUEST := SharedStarterOpening.GUEST
const Message := ReplicationMessage.Kind
const SNAPSHOT_PERIOD := 3
const MOVEMENT_VIEW_GAP := SNAPSHOT_PERIOD * 4
const RETRY_MSEC := 250
const NAMES := preload("res://src/catalog/starter_roster.tres")

var _room: PrivateRoomPanel
var _binding: PrivateRunBinding
var _catalog: DefinitionCatalog
var _authority: StarterEncounter
var _rewards: SharedRunRewards
var _bridge: HostMovementBridge
var _host_scope: StarterRecipientMovement
var _guest_scope: StarterRecipientMovement
var _movement := GuestMovement.new()
var _replica := GuestReplica.new()
var _stage := StarterEncounterView.new()
var _router := PlayerInputRouter.new()
var _panel := RunProgressionPanel.new()
var _status := Label.new()
var _run_clock: RunClockDisplay
var _reward := Button.new()
var _recipes_button := Button.new()
var _recipes: ProfileCodexPanel
var _end := Button.new()
var _view: StarterEncounter.View
var _guest_offers: Dictionary[int, RunRewardQueue.Offer] = {}
var _sent_offers: Dictionary[int, bool] = {}
var _cells: Array[Vector2i] = []
var _terrain_epoch: int
var _terrain_baseline: int
var _shown_reward: int
var _shown_ordinals: Array[int] = []
var _local_sequence: int
var _serial: int
var _guest_epoch: int
var _retry_at: int
var _resync_at: int
var _resend := false
var _network := true
var _guest_removed := false
var _ending := false
var _interruption_pending := false
var _admission_suffix: SharedAdmissionSuffix
var _parked_admission_saved := false
var _recovery_publication_fenced := false
var _parked_publications: PackedByteArray
var _parked_reward_publications: PackedByteArray
var _admission_retry_at: int
var _host_finished := false
var _host_recipe_choice_pending := false
var _suspended := false
var _recovery_link := false
var _published_frontiers: SharedRecoveryFrame.History
var _published_rewards: SharedRewardWire.PublicationHistory
var _observed_frontier: SharedRecoveryFrame
var _recovery_request: SharedRecoveryFrame
var _recovery_baseline: SharedRecoveryFrame
var _recovery_acknowledged := false
var _generation_offered := false
var _generation_acknowledged := false
var _sent_storage_wait := PackedByteArray()
var _storage_wait: SharedStorageWait


func configure(room: PrivateRoomPanel, binding: PrivateRunBinding, catalog: DefinitionCatalog,
		authority: StarterEncounter = null) -> bool:
	_room = room
	_binding = binding
	_catalog = catalog
	_authority = authority
	if authority == null:
		_rewards = SharedRunRewards.guest(binding)
	else:
		_rewards = SharedRunRewards.host(binding, authority)
		_bridge = HostMovementBridge.new(authority, true)
		_host_scope = StarterRecipientMovement.new(authority, HOST)
		_guest_scope = StarterRecipientMovement.new(authority, GUEST)
		_published_frontiers = SharedRecoveryFrame.History.new()
		_published_rewards = SharedRewardWire.PublicationHistory.new()
	return _rewards != null


func _ready() -> void:
	hide()
	_stage.scale = Vector2.ONE * 1.9
	add_child(_stage)
	_router.world_from_viewport = _stage.world_from_viewport
	add_child(_router)
	_router.set_process_input(false)
	_router.set_process_unhandled_input(false)
	var hud := CanvasLayer.new()
	add_child(hud)
	_status.position = Vector2(38, 30)
	_status.size.x = 784.0
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 21)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_status)
	_run_clock = RunClockDisplay.new()
	hud.add_child(_run_clock)
	_end.name = &"EndSharedRun"
	_end.text = "End run" if _authority != null else "Leave run"
	_end.position = Vector2(1030, 30)
	_end.size = Vector2(210, 44)
	_end.pressed.connect(end_requested.emit)
	hud.add_child(_end)
	_reward.name = &"SharedPowerReward"
	_reward.text = "Power reward"
	_reward.position = Vector2(840, 30)
	_reward.size = Vector2(168, 44)
	_reward.hide()
	_reward.pressed.connect(_show_first_reward)
	hud.add_child(_reward)
	_recipes_button.name = &"InspectSharedRecipes"
	_recipes_button.text = "Recipes"
	_recipes_button.position = Vector2(680, 30)
	_recipes_button.size = Vector2(142, 44)
	_recipes_button.pressed.connect(_inspect_recipes.bind(hud))
	hud.add_child(_recipes_button)
	_panel.position = Vector2(840, 84)
	_panel.hide()
	_panel.offer_requested.connect(_show_reward)
	_panel.choice_requested.connect(_choose)
	_panel.compensation_requested.connect(_choose.bind(&""))
	_panel.dismissed.connect(_dismiss_reward)
	hud.add_child(_panel)
	hud.hide()
	began.connect(hud.show)


func _draw() -> void:
	draw_rect(get_viewport_rect(), Color("#202b29"))


func start_host() -> void:
	_admission_suffix = SharedAdmissionSuffix.begin(_authority)
	_publish_host(true)


func start_restored(room: SharedStarterOpening.ParkedRoom) -> bool:
	var recovered := room._baseline
	var frontier := recovered.frontier
	var view := _authority.view_for(HOST)
	if view == null or not _bridge.bind(PrivateCooperativeEntry.GUEST_SEAT, _room.game_connection(),
			_room.game_generation(), _binding.run_id, frontier.epoch, _authority.world_scope(GUEST), GUEST, frontier.baseline):
		return false
	var cut := _authority.checkpoint()
	var reliable: Dictionary = cut.get("reliable_sequences", {})
	_local_sequence = maxi(cut["sequences"].get(HOST, 0), reliable.get(HOST, 0))
	_serial = 1
	_guest_scope = recovered.movement
	_guest_epoch = frontier.epoch
	for published: SharedRecoveryFrame in room._published:
		_published_frontiers.remember(published)
	_published_frontiers.remember(frontier)
	_published_rewards = SharedRewardWire.PublicationHistory.from_verified(frontier.epoch, room._published_rewards)
	_admission_suffix = room._admission_suffix
	var local := _host_scope.sample(view, _serial)
	if (local == null or not _room.has_recovery_time()
			or not _room.send_game(frontier.packet(SharedRecoveryFrame.Stage.RESUME, _binding.run_id), true)):
		return false
	_present(view, _authority.recipient_terrain_cells(HOST), _host_scope.disclosed_edges, local.snapshot.baseline)
	_resend = true
	return true


func disconnect_peer() -> void:
	_network = false
	if _authority == null:
		freeze()
		if not _host_finished and not _terminal_visible():
			_show_run_notice("Connection to the host ended.")
		_end.text = "Return to preparation"
		_end.disabled = false


func begin_link_recovery(park_authority: bool) -> bool:
	if _ending or _host_finished or _view == null or (_authority == null and _observed_frontier == null):
		return false
	_network = false
	_recovery_link = false
	_recovery_request = null
	_recovery_baseline = null
	_recovery_acknowledged = false
	_generation_offered = false
	_generation_acknowledged = false
	if _authority != null and not park_authority and not _suspended:
		return true
	if not _suspended:
		_parked_admission_saved = false
		_recovery_publication_fenced = false
		_admission_retry_at = 0
		if _authority != null and _view.tick <= SharedAdmissionSuffix.MAX_FRAMES:
			_parked_publications = _published_frontiers.opening_image(_view.epoch, _view.tick)
			_parked_reward_publications = _published_rewards.image()
	_suspended = true
	_suspend_controls()
	if _authority == null:
		_movement.discard_speculation()
		_replica.discard_partial_view()
		_show_run_notice("Waiting for the original host.")
	else:
		_show_run_notice("Run suspended. Restoring the private connection.")
	return true


func confirm_recovery_link() -> void:
	if not _room.has_recovery_time():
		return
	_recovery_link = true
	if _authority == null:
		_show_run_notice("Synchronizing with the original host.")
		_room.send_game(_observed_frontier.packet(SharedRecoveryFrame.Stage.REQUEST, _binding.run_id), true)


## The original listener calls this after proof of identity, before rotating a credential.
func confirm_parked_recovery_interval() -> bool:
	if _ending or _authority == null:
		return false
	if not _suspended or _recovery_publication_fenced:
		return true
	if _authority.has_unpublished_tick() or not _authority.fault().is_empty():
		return false
	var recipient := _authority.view_for(GUEST)
	if recipient == null:
		return false
	_recovery_publication_fenced = _binding.confirm_recovery_publication(recipient.epoch, recipient.tick)
	if not _recovery_publication_fenced:
		_show_run_notice("Run suspended. Saving recovery state.")
	return _recovery_publication_fenced


func receive_recovery(frame: SharedRecoveryFrame) -> void:
	# The room can receive this frame before its periodic expiry check.
	if _ending or not _recovery_link or frame == null or not _room.has_recovery_time():
		return
	if _authority == null:
		if frame.stage == SharedRecoveryFrame.Stage.GENERATION and frame.matches(_recovery_baseline):
			_adopt_recovery_generation(frame)
		elif (frame.stage == SharedRecoveryFrame.Stage.RESUME and frame.matches(_recovery_baseline)
				and (not _generation_offered or _generation_acknowledged)):
			_guest_offers.clear()
			_shown_ordinals.clear()
			_shown_reward = 0
			_storage_wait = null
			_observed_frontier = _recovery_baseline
			_finish_link_recovery()
			_present_guest()
			_room.complete_link_recovery()
		return
	if frame.stage == SharedRecoveryFrame.Stage.REQUEST and _published_frontiers.contains(frame):
		if _recovery_request == null:
			_recovery_request = frame
	elif frame.stage == SharedRecoveryFrame.Stage.READY and frame.matches(_recovery_baseline):
		_recovery_acknowledged = true


func _adopt_recovery_generation(frontier: SharedRecoveryFrame) -> void:
	if _generation_offered or not _suspended:
		return
	_generation_offered = true
	var changed := await _room.adopt_recovery_generation()
	if changed and _suspended and _recovery_link and frontier.matches(_recovery_baseline):
		_generation_acknowledged = _room.send_game(frontier.packet(SharedRecoveryFrame.Stage.GENERATION, _binding.run_id), true)


func expire_link_recovery() -> void:
	if _suspended:
		freeze()
		if not _terminal_visible():
			_interruption_pending = _authority != null
			_show_run_notice("Run interrupted. The original connection could not be restored.")
		_end.text = "Return to preparation"
		_end.disabled = false
	_recovery_link = false


func _suspend_controls() -> void:
	_router.clear_focus()
	_router.set_process_input(false)
	_router.set_process_unhandled_input(false)
	_recipes_button.disabled = true
	_reward.hide()
	_panel.hide()
	if _recipes != null:
		_recipes.hide()


func _finish_link_recovery() -> void:
	var restore_controls := _suspended and not _terminal_visible()
	_suspended = false
	_recovery_link = false
	_recovery_request = null
	_recovery_baseline = null
	_parked_publications.clear()
	_parked_reward_publications.clear()
	_network = true
	if restore_controls:
		_router.set_process_input(true)
		_router.set_process_unhandled_input(true)
		_recipes_button.disabled = false
	_refresh_rewards()


func host_ended() -> void:
	_host_finished = true
	_network = false
	freeze()
	if not _terminal_visible():
		_show_run_notice("The host ended the run.")
	_end.text = "Return to preparation"
	_end.disabled = false


func freeze() -> void:
	_ending = true
	_run_clock.end_escalation()
	_suspend_controls()
	_end.disabled = true


func settle() -> bool:
	if _authority == null:
		return true
	if _authority.settle_orderly_quit():
		if _interruption_pending:
			match _authority._party.terminal:
				CombatKernel.Terminal.ACTIVE:
					if not _binding.confirm_interruption(_view.epoch, _view.tick):
						_show_run_notice("Run interrupted. Saving the interruption record.")
						return false
					_show_run_notice("Run interrupted. The original connection could not be restored.")
				CombatKernel.Terminal.VICTORY:
					_show_run_notice("Victory")
				CombatKernel.Terminal.DEFEAT:
					_show_run_notice("Defeated")
			_interruption_pending = false
		return true
	_show_run_notice("Saving earned currency. Retrying before leaving.")
	return false


func host_input(command: NativeSessionHost.Command, wire: ReplicationMessage) -> void:
	if (_ending or not _network or not _binding.owns_reward_command(command)
			or (_terminal_visible() and wire.kind != Message.RESYNC)):
		return
	match wire.kind:
		Message.MOVEMENT:
			_bridge.submit(_authority, command)
		Message.INTERACTION:
			_bridge.submit_interaction(command)
		Message.RUN_REWARD:
			_rewards.admit_guest(command)
		Message.RESYNC:
			if wire.body.size() == 16 and Time.get_ticks_msec() >= _resync_at:
				_resync_at = Time.get_ticks_msec() + RETRY_MSEC
				_resend = true


func receive(frame: NativeSessionFrame, wire: ReplicationMessage) -> void:
	if _ending or not _binding.owns_reward_frame(frame):
		return
	if not _network and (not _recovery_link or wire.kind not in [Message.BASELINE, Message.VIEW, Message.SNAPSHOT_PART]):
		return
	match wire.kind:
		Message.BASELINE, Message.STATE, Message.SNAPSHOT_PART:
			if wire.kind == Message.SNAPSHOT_PART and ReplicationChunks.payload_kind(wire) != Message.BASELINE:
				_receive_view(frame)
				return
			var read := _movement.receive_frame(frame)
			if read == GuestMovement.Acceptance.APPLIED and wire.kind != Message.STATE:
				var scope := _movement.confirmed_scope()
				if _replica.install_scope(scope.realm, scope.state):
					if _guest_epoch != scope.state.epoch:
						_guest_epoch = scope.state.epoch
						_router.clear_focus()
		Message.VIEW, Message.VIEW_STATE:
			_receive_view(frame)
		Message.ROOM_STATE:
			_receive_room_state(wire.body)
		Message.RUN_REWARD:
			_receive_reward(frame)
		Message.RUN_STORAGE_WAIT:
			_receive_storage_wait(wire.body)


func _receive_view(frame: NativeSessionFrame) -> void:
	_apply_view(_replica.receive_frame(frame))


func _receive_room_state(bytes: PackedByteArray) -> void:
	var sample := RecipientView.read_room_state(bytes)
	if sample == null or sample.view.encounter.player.id != GUEST:
		return
	var scope := _movement.confirmed_scope()
	if (scope != null and scope.state.epoch == sample.movement.epoch
			and scope.state.baseline == sample.movement.baseline and String(scope.realm) != sample.view.realm):
		return
	match _movement.receive(sample.movement):
		GuestMovement.Acceptance.APPLIED:
			_apply_view(_replica.receive_snapshot(sample.view, bytes.slice(MovementSnapshot.SIZE)))
		GuestMovement.Acceptance.NEED_BASELINE:
			_request_current_baseline()


func _apply_view(read: GuestReplica.Acceptance) -> void:
	if read == GuestReplica.Acceptance.APPLIED:
		if _recovery_link:
			_ready_recovery_view()
		else:
			_observed_frontier = _replica.latest_publication()
			_present_guest()
	elif read == GuestReplica.Acceptance.NEED_BASELINE and _network:
		_request_current_baseline()


func _ready_recovery_view() -> void:
	var publication := _replica.latest_publication()
	var scope := _movement.confirmed_scope()
	if (_recovery_baseline != null or publication == null or scope == null
			or publication.epoch != scope.state.epoch or publication.baseline != scope.state.baseline
			or publication.tick != scope.state.tick or publication.tick < _observed_frontier.tick):
		return
	var view := _replica.encounter_view(GUEST, publication.tick)
	if view == null or not _room.has_recovery_time():
		return
	_recovery_baseline = publication
	_room.send_game(publication.packet(SharedRecoveryFrame.Stage.READY, _binding.run_id), true)


func _request_current_baseline() -> void:
	var now := Time.get_ticks_msec()
	if now < _resync_at:
		return
	var request := PackedByteArray()
	request.resize(16)
	_resync_at = now + RETRY_MSEC
	_room.send_game(ReplicationMessage.pack(Message.RESYNC, request), true)


func _physics_process(_delta: float) -> void:
	if _ending:
		if _interruption_pending and Time.get_ticks_msec() >= _retry_at:
			_retry_at = Time.get_ticks_msec() + RETRY_MSEC
			settle()
		return
	if _authority != null:
		_advance_host()
	else:
		_advance_guest()


func _advance_host() -> void:
	var now := Time.get_ticks_msec()
	if now < _retry_at:
		return
	_authority.service_ordinary_currency()
	if _suspended:
		if _authority.has_unpublished_tick():
			if not _authority.close_tick():
				_retry_at = now + RETRY_MSEC
				return
			_capture_closed_admission()
		var return_deadline: Variant = _room.parked_return_deadline()
		if (return_deadline is Array and not _parked_admission_saved and not _recovery_publication_fenced
				and _admission_suffix != null
				and _authority.fault().is_empty() and now >= _admission_retry_at):
			_admission_retry_at = now + RETRY_MSEC
			if _authority.flush_ordinary_currency():
				_parked_admission_saved = _binding.retain_parked_admission(_admission_suffix,
					_authority.closed_shared_replay_witness(), _parked_publications, _parked_reward_publications,
					_authority.closed_shared_combatant_ledgers(), return_deadline)
			else:
				_show_run_notice("Run suspended. Saving earned currency.")
		_advance_host_recovery()
		return
	_advance_host_recovery()
	if _view == null:
		_publish_host(true)
		return
	if _terminal_visible():
		if _network and _resend:
			_publish_host(false)
		return
	if not _authority.fault().is_empty():
		return
	if not _authority.has_unpublished_tick():
		if not _network and not _guest_removed:
			_guest_removed = _authority.set_shared_guest_connected(false)
		if _authority.can_open_earning_group():
			for command: PlayerCommand in _router.drain():
				_local_sequence += 1
				_authority.submit(HOST, RunIntent.new(_binding.run_id, _view.epoch, _view.realm,
					HOST, _authority.next_tick(), _local_sequence, command.action, command))
	if not _authority.close_tick():
		_router.clear_focus()
		_show_storage_wait(_authority.pending_seat_currency(HOST))
		_retry_at = now + RETRY_MSEC
		if _network:
			var notice := SharedStorageWait.pack(_binding.run_id, _view.epoch, _view.tick,
				_authority.pending_seat_currency(GUEST))
			if not notice.is_empty() and notice != _sent_storage_wait and _room.send_game(notice, true):
				_sent_storage_wait = notice
		return
	_capture_closed_admission()
	_sent_storage_wait.clear()
	if _host_recipe_choice_pending:
		_host_recipe_choice_pending = false
		refresh_recipe_inspection()
	if _network:
		for packet: PackedByteArray in _rewards.closed_guest_results():
			if not _room.send_game(packet, true):
				return
			_remember_guest_reward(packet, SharedRewardWire.Stage.RESULT, _authority.shared_reward_epoch())
	_refresh_rewards()
	_publish_host(false)


func _capture_closed_admission() -> void:
	if _admission_suffix == null or not _admission_suffix.append_closed_frame():
		_admission_suffix = SharedAdmissionSuffix.begin(_authority)


func _advance_host_recovery() -> void:
	if (not _recovery_link or _recovery_request == null or _authority.has_unpublished_tick()
			or not _authority.fault().is_empty() or not _room.has_recovery_time()):
		return
	if _recovery_baseline == null:
		var recipient := _authority.view_for(GUEST)
		if recipient == null:
			_room.game_transport_failed()
			return
		if _suspended and not confirm_parked_recovery_interval():
			_retry_at = Time.get_ticks_msec() + RETRY_MSEC
			return
		_serial += 1
		var remote := _guest_scope.sample(recipient, _serial, true)
		if remote == null or remote.baseline == null:
			_room.game_transport_failed()
			return
		_recovery_baseline = _send_recipient_view(recipient, remote)
	elif _recovery_acknowledged:
		_finish_host_recovery()


func _finish_host_recovery() -> void:
	var recipient := _authority.view_for(GUEST)
	if recipient == null or not _room.has_recovery_time():
		return
	if _guest_removed and recipient.terminal == CombatKernel.Terminal.ACTIVE:
		if not _authority.set_shared_guest_connected(true):
			return
		_guest_removed = false
	if not _room.send_game(_recovery_baseline.packet(SharedRecoveryFrame.Stage.RESUME, _binding.run_id), true):
		return
	_sent_offers.clear()
	_finish_link_recovery()
	_room.complete_link_recovery()
	_resend = true


func _publish_host(first: bool) -> void:
	var view := _authority.view_for(HOST)
	if view == null:
		return
	_serial += 1
	var local_terrain := _host_scope.sample(view, _serial)
	if local_terrain != null:
		_present(view, _authority.recipient_terrain_cells(HOST), _host_scope.disclosed_edges,
			local_terrain.snapshot.baseline)
	var terminal := view.terminal != CombatKernel.Terminal.ACTIVE
	if not _network or (not terminal and not first and not _resend
			and view.tick % SNAPSHOT_PERIOD != 0 and view.epoch == _guest_epoch):
		return
	# A settled result stops the tick loop. Send its final scope and view reliably.
	var recipient := _authority.view_for(GUEST)
	var remote := _guest_scope.sample(recipient, _serial, _resend or terminal)
	if remote == null:
		_room.game_transport_failed()
		return
	_resend = false
	if _send_recipient_view(recipient, remote) == null or terminal:
		return
	for ordinal: int in _rewards.guest_ordinals():
		if not _sent_offers.has(ordinal):
			var packet := _rewards.packet_for_guest(ordinal)
			if not _room.send_game(packet, true):
				return
			_remember_guest_reward(packet, SharedRewardWire.Stage.OFFER, recipient.epoch)
			_sent_offers[ordinal] = true


func _remember_guest_reward(packet: PackedByteArray, stage: SharedRewardWire.Stage, epoch: int) -> void:
	var tick := _authority.next_tick() - 1
	if tick <= SharedAdmissionSuffix.MAX_FRAMES:
		_published_rewards.remember(packet, stage, _binding.run_id, epoch, tick)


func _send_recipient_view(recipient: StarterEncounter.View,
		remote: StarterRecipientMovement.Sample) -> SharedRecoveryFrame:
	if remote.baseline != null:
		var realm := remote.baseline.realm
		if not _bridge.bind(PrivateCooperativeEntry.GUEST_SEAT, _room.game_connection(), _room.game_generation(),
				_binding.run_id, remote.snapshot.epoch, realm, GUEST, remote.snapshot.baseline):
			_room.game_transport_failed()
			return null
		if not _send_reliable_batch(remote.baseline.envelopes(_serial)):
			return null
		if _guest_epoch != remote.snapshot.epoch:
			_guest_epoch = remote.snapshot.epoch
			_sent_offers.clear()
	var packed := RecipientView.pack_encounter(recipient, remote.snapshot, recipient.realm,
		_authority.party_statuses(), _authority.recipient_exploration(GUEST))
	if remote.baseline != null:
		if not _send_reliable_batch(ReplicationChunks.split(Message.VIEW, _serial, packed)):
			return null
	elif not _send_live_sample(remote.snapshot, packed):
		return null
	var frontier := SharedRecoveryFrame.publication(recipient.epoch, recipient.tick, remote.snapshot.baseline, packed)
	_published_frontiers.remember(frontier)
	return frontier


func _send_live_sample(state: MovementSnapshot, view: PackedByteArray) -> bool:
	var paired := RecipientView.pack_room_state(state, view)
	if not paired.is_empty():
		return _room.send_game(paired)
	# Preserve a full view at the existing packet limit.
	return (_room.send_game(ReplicationMessage.pack(Message.STATE, state.pack()))
		and _room.send_game(ReplicationMessage.pack(Message.VIEW_STATE, view)))


func _send_reliable_batch(packets: Array[PackedByteArray]) -> bool:
	if packets.is_empty():
		_room.game_transport_failed()
		return false
	for packet: PackedByteArray in packets:
		if not _room.send_game(packet, true):
			return false
	return true


func _advance_guest() -> void:
	if not _network or _terminal_visible():
		return
	if _storage_wait != null:
		_router.clear_focus()
		return
	# A view can arrive while movement states on the same scope are delayed.
	# Recover the confirmed pose without sending a stop for an accepted destination.
	if _view != null and _movement.view_ahead(_view.tick, MOVEMENT_VIEW_GAP):
		_request_current_baseline()
		_router.discard_pending_actions()
		return
	var now := Time.get_ticks_msec()
	if _movement.needs_baseline():
		if _guest_epoch > 0 and now >= _resync_at:
			_resync_at = now + RETRY_MSEC
			_room.send_game(_movement.resync_request(), true)
		_router.clear_focus()
		return
	for command: PlayerCommand in _router.drain():
		if MovementFrame.is_voluntary(command):
			_movement.issue(command)
		elif command.action in PlayerCommand.RELIABLE_ACTIONS:
			var packet := _movement.interaction_packet(command)
			if not packet.is_empty() and not _room.send_game(packet, true):
				return
	var movement := _movement.latest_packet()
	if not movement.is_empty() and not _room.send_game(movement):
		return
	_movement.advance()
	_present_guest()


func _terminal_visible() -> bool:
	return _view != null and _view.terminal != CombatKernel.Terminal.ACTIVE


func _present_guest() -> void:
	var scope := _movement.confirmed_scope()
	if scope == null:
		return
	var render_tick := maxi(0, scope.state.tick - SNAPSHOT_PERIOD)
	var view := _replica.encounter_view(GUEST, render_tick)
	if view == null:
		return
	var terminal := view.terminal != CombatKernel.Terminal.ACTIVE
	if _storage_wait != null and (terminal or view.epoch != _storage_wait.epoch or view.tick > _storage_wait.tick):
		_storage_wait = null
	if (_storage_wait == null and not _movement.needs_baseline() and not terminal
			and not _movement.view_ahead(view.tick, MOVEMENT_VIEW_GAP)):
		var predicted := _movement.draw_position(0.35)
		if predicted != null:
			view.player = view.player.at_pose(predicted)
	_present(view, _replica.explored_cells(), _movement.disclosed_edges, scope.state.baseline)
	if _storage_wait != null:
		_show_storage_wait(_storage_wait.pending)


func _receive_storage_wait(bytes: PackedByteArray) -> void:
	var notice := SharedStorageWait.read(bytes, _binding.run_id)
	if (notice == null or _view == null or _terminal_visible() or notice.epoch != _view.epoch
			or notice.tick < _view.tick):
		return
	_storage_wait = notice
	_router.clear_focus()
	_present_guest()
	_show_storage_wait(notice.pending)


func _show_storage_wait(pending: Quantity) -> void:
	var notice := "Saving run progress. Play will resume after storage recovers."
	if pending != null and pending.sign_value > 0:
		notice += "\nCommon currency pending: %s" % SoloStarterRun._amount(pending)
	_show_run_notice(notice)


func _show_run_notice(message: String) -> void:
	_status.position.y = 84.0
	_status.text = message


func _present(view: StarterEncounter.View, cells: Array[Vector2i], read_edges: Callable,
		baseline: int) -> void:
	if baseline != _terrain_baseline or view.epoch != _terrain_epoch or cells != _cells:
		_terrain_baseline = baseline
		_terrain_epoch = view.epoch
		_cells = cells
		var offscreen := Vector2(-16384, -16384)
		_stage.prepare_floor(cells, read_edges.call(), offscreen, offscreen, WorldExploration.EXPLORATION_CELL)
	_view = view
	var pose := Vector2(view.player.at.x, view.player.at.y)
	_stage.position = get_viewport_rect().size * 0.5 - pose * _stage.scale
	_stage.display(view)
	_status.position.y = 30.0
	_status.text = "HP %s / %s    Barrier %s" % [SoloStarterRun._amount(view.player.hp),
		SoloStarterRun._amount(view.player.maximum), SoloStarterRun._amount(view.barrier)]
	if _authority != null and not _network:
		_status.text += "\nGuest disconnected"
	var terminal := _terminal_visible()
	var interrupted := _authority != null and not _authority.fault().is_empty()
	_run_clock.present(view.tick, view.realm, not terminal and not interrupted and not _ending)
	if terminal:
		_status.text += "\nVictory" if view.terminal == CombatKernel.Terminal.VICTORY else "\nDefeated"
		_end.text = "Return to preparation"
		_router.clear_focus()
		_router.set_process_input(false)
		_router.set_process_unhandled_input(false)
		_reward.hide()
		_panel.hide()
	elif interrupted:
		_status.text += "\nRun interrupted"
		_end.text = "Return to preparation"
	elif view.cleared:
		_status.text += "\nEncounter cleared"
	if not visible:
		show()
		_router.set_process_input(not terminal)
		_router.set_process_unhandled_input(not terminal)
		began.emit()


func _receive_reward(frame: NativeSessionFrame) -> void:
	var offer := _rewards.read_guest_offer(frame, _guest_epoch, _catalog)
	if offer != null:
		_guest_offers[offer.ordinal] = offer
	else:
		var result := _rewards.read_guest_result(frame, _guest_epoch)
		if result.is_empty():
			return
		var ordinal: int = result["reward"]
		if result["selection"] in [RunRewardQueue.Selection.APPLIED, RunRewardQueue.Selection.COMPENSATED,
				RunRewardQueue.Selection.UNKNOWN_REWARD]:
			_guest_offers.erase(ordinal)
		elif _shown_reward == ordinal:
			_panel.show_feedback("Choose an available option.")
	_refresh_rewards()


func _ordinals() -> Array[int]:
	if _terminal_visible():
		return []
	return _authority.reward_ordinals(HOST) if _authority != null else _guest_offers.keys()


func _show_first_reward() -> void:
	var pending := _ordinals()
	if not pending.is_empty():
		_show_reward(pending.front())


func _show_reward(ordinal: int) -> void:
	var offer: RunRewardQueue.Offer = (_authority.reward_offer(HOST, ordinal) if _authority != null
		else _guest_offers.get(ordinal))
	if offer == null:
		return
	if _recipes != null and _recipes.visible:
		_recipes.hide()
		_recipes_button.show()
	_shown_reward = ordinal
	_shown_ordinals = _ordinals()
	_panel.show_offer(offer, NAMES.display_names, _shown_ordinals)
	_reward.hide()


func _dismiss_reward() -> void:
	_panel.hide()
	_shown_reward = 0
	_refresh_rewards()


func _inspect_recipes(hud: CanvasLayer) -> void:
	var progression := _room.local_recipe_progression()
	if progression == null:
		return
	if _recipes == null:
		_recipes = preload("res://src/presentation/profile_codex_panel.tscn").instantiate()
		_recipes.hide()
		hud.add_child(_recipes)
		_recipes.configure_recipe_sidebar()
		_recipes.back_requested.connect(_close_recipes)
	if _recipes.show_profile(progression, _catalog, NAMES.display_names):
		if _panel.visible:
			_dismiss_reward()
		_recipes_button.hide()


func refresh_recipe_inspection() -> void:
	if _recipes != null and _recipes.visible:
		_recipes.refresh_recipe_sidebar()


func _close_recipes() -> void:
	_recipes.hide()
	_recipes_button.show()
	_recipes_button.grab_focus()


func _choose(ordinal: int, option: StringName) -> void:
	if _storage_wait != null or not _sent_storage_wait.is_empty():
		_panel.show_feedback("Play will resume after storage recovers.")
		return
	if _authority == null:
		var payload := _rewards.guest_choice(_guest_epoch, ordinal, option)
		if not payload.is_empty() and _room.send_game(payload, true):
			return
	else:
		_local_sequence += 1
		if _authority.stage_shared_reward(HOST, _view.epoch, _local_sequence, ordinal, option) == RunAuthority.Admission.QUEUED:
			var chosen := _catalog.lookup(option)
			if chosen != null and chosen.kind in [CatalogEntry.Kind.EVOLUTION, CatalogEntry.Kind.FUSION]:
				_host_recipe_choice_pending = true
			return
	_panel.show_feedback("This reward cannot be selected right now.")


func _refresh_rewards() -> void:
	var pending := _ordinals()
	if _shown_reward != 0:
		if _shown_reward not in pending:
			_panel.hide()
			_shown_reward = 0
		elif pending != _shown_ordinals:
			_show_reward(_shown_reward)
	_reward.visible = not pending.is_empty() and not _panel.visible
