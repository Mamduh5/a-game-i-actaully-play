extends "res://dev/fixtures/wp25_native_gateway_probe.gd"
## Sample both sides of the final-arena clock on a separate native guest.

const OFFSETS: Array[int] = [599, 600, 601]

var _counting := false
var _stop_queued := false
var _samples: Array[Array] = []


func _ready() -> void:
	super._ready()
	if is_processing():
		_deadline = Time.get_ticks_msec() + 19_000


func _close_and_publish() -> bool:
	if not super._close_and_publish():
		return false
	if _baseline == 2:
		_counting = super._host_verdict()
		return _counting
	return true


func _queue_command(command: NativeSessionHost.Command) -> bool:
	if not _counting:
		return super._queue_command(command)
	var wire := ReplicationMessage.read(command.frame)
	if _stop_queued or wire == null or wire.kind != Kinds.MOVEMENT:
		return false
	_stop_queued = _bridge.submit(_authority, command) == Queued
	return _stop_queued


func _physics_process(_delta: float) -> void:
	if _role != "host" or not _stop_queued or _samples.size() == OFFSETS.size():
		return
	var tick := _authority.next_tick()
	if not _authority.close_tick() or not _authority.valid:
		_finish(false)
		return
	var elapsed := tick - _entry_tick
	if elapsed == OFFSETS[_samples.size()] and not _publish_countdown_sample(tick, elapsed):
		_finish(false)


func _publish_countdown_sample(tick: int, elapsed: int) -> bool:
	var now := CombatInstant.at_tick(tick)
	var preparation := _preparation()
	var corpse := _party.view(HOST, now)
	var guest := _party.view(GUEST, now)
	if (preparation == null or preparation.entered_at != _entry_tick or preparation.ready_at != _entry_tick + 600
			or preparation.remaining_ticks != maxi(0, 600 - elapsed)
			or corpse == null or corpse.alive or corpse.realm != Arena or corpse.wait_until == null
			or corpse.wait_until.tick != _body_wait or guest == null or not guest.alive or guest.realm != Arena
			or _authority.movement_acknowledgement(GUEST) != 3):
		return false
	var scope := RecipientView.Scope.new()
	scope.seat = GUEST
	scope.realm = Arena
	scope.actors = {HOST: true, GUEST: true}
	var bodies := _seat_actors(now)
	var bytes := RecipientView.pack(scope, _world_epoch, _baseline, tick, 1, "0", _party.status_ids(), bodies, [], null)
	_samples.append([elapsed, preparation.remaining_ticks, tick >= preparation.ready_at, corpse.wait_until.tick])
	return _send(Kinds.VIEW, bytes)


func _finish_guest_move(peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	if (scope.realm != Arena or scope.state.epoch != EPOCH + 1 or scope.state.acknowledged != 2
			or scope.state.tick != _entry_tick + 1):
		return false
	_facts["arena_movement_ack"] = scope.state.acknowledged
	_frames[SEQUENCED] = true
	var stop := _movement.issue(PlayerCommand.new(PlayerCommand.MOVE_AXES))
	return _link.send(peer, SEQUENCED, EPOCH, 3, stop) == OK


func _receive_view(peer: ENetPacketPeer, frame: NativeSessionFrame, body: PackedByteArray) -> bool:
	var view := RecipientView.read(body)
	if view == null:
		return false
	if view.tick <= _entry_tick:
		return super._receive_view(peer, frame, body)
	var elapsed := view.tick - _entry_tick
	if (_samples.size() == OFFSETS.size() or elapsed != OFFSETS[_samples.size()]
			or view.epoch != EPOCH + 1 or view.baseline != 2 or view.realm != String(Arena)
			or _replica.receive_frame(frame) != GuestReplica.Acceptance.APPLIED
			or _replica.actor_ids() != ["guest", "host"] or view.party != {"host": "down", "guest": "living"}
			or not view.explored.is_empty() or not view.warnings.is_empty()):
		return false
	var corpse := _replica.actor_pose(String(HOST), view.tick)
	var guest := _replica.actor_pose(String(GUEST), view.tick)
	_samples.append([elapsed, [corpse.x, corpse.y], [guest.x, guest.y], view.party])
	if _samples.size() < OFFSETS.size():
		return true
	if not _capture.is_empty() and DisplayServer.get_name() != "headless":
		_capture_final_sample(peer, view)
		return true
	return _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) == OK


func _capture_final_sample(peer: ENetPacketPeer, view: RecipientView.Snapshot) -> void:
	_display.sample = view
	_display.queue_redraw()
	await RenderingServer.frame_post_draw
	if (get_viewport().get_texture().get_image().save_png(_capture.path_join("deadline.png")) != OK
			or _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) != OK):
		_finish(false)


func _host_verdict() -> bool:
	return _counting and _samples.size() == OFFSETS.size() and _authority.next_tick() == _entry_tick + 602


func _finish(passed: bool) -> void:
	passed = passed and _samples.size() == OFFSETS.size()
	print("WP25_COUNTDOWN ", JSON.stringify({"passed": passed, "role": _role, "entry": _entry_tick,
		"samples": _samples, "gateway": _facts}))
	super._finish(passed)
