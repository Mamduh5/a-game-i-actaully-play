extends "res://dev/fixtures/wp18_native_rescue_probe.gd"
## The guest walks into the same guardian lane. The local host rescues them.

enum Step { GUEST_ENTRY, GUEST_WALK, BODY_WAIT, HOST_ENTRY, FAR_CLICK, HOST_WALK, RESCUE, COMPLETE }

var _step := Step.GUEST_ENTRY


func _queue_command(command: NativeSessionHost.Command) -> bool:
	if _queued:
		return false
	match _step:
		Step.GUEST_ENTRY:
			_queued = _bridge.submit_interaction(command) == Queued
		Step.GUEST_WALK:
			_queued = _bridge.submit(_authority, command) == Queued
	return _queued


func _host_step() -> bool:
	var tick := _authority.next_tick()
	if _step == Step.COMPLETE:
		return true
	if _step in [Step.GUEST_ENTRY, Step.GUEST_WALK] and not _queued:
		return true
	if _step == Step.GUEST_ENTRY:
		if not _cross():
			return false
		_step = Step.GUEST_WALK
		_baseline += 1
		_queued = false
		return _publish_scope()
	if _step == Step.HOST_ENTRY:
		var handle := _rooms[OUTSIDE].module_center(WorldTopology.ANCHORS[0])
		if not _submit_host(PlayerCommand.INTERACT, handle, OUTSIDE, 1) or not _cross():
			return false
		_step = Step.FAR_CLICK
		_rescue.body_click = true
		return _publish_rescue_view(tick) and _submit_host(PlayerCommand.INTERACT, _body, _visit_realm, 2)
	if not _authority.close_tick() or not _authority.valid:
		return false
	var now := CombatInstant.at_tick(tick)
	var guest := _party.view(GUEST, now)
	var host := _party.view(HOST, now)
	match _step:
		Step.GUEST_WALK:
			if not guest.alive:
				return _record_down(guest, tick)
		Step.BODY_WAIT:
			if tick == _ready_tick:
				_measured["split"] = guest.realm == _visit_realm and host.realm == OUTSIDE and not guest.alive
				_step = Step.HOST_ENTRY
				return _measured["split"] and _publish_rescue_view(tick)
		Step.FAR_CLICK:
			_initial_gap = _distance(host.position, _body)
			if not _rescue.tried_body or _rescue.began_channel or guest.rescue_progress != 0 or _initial_gap <= RunParty.RESCUE_REACH:
				return false
			_measured["far_refused"] = true
			_step = Step.HOST_WALK
			return _submit_host(PlayerCommand.MOVE_TO, _approach(_body), _visit_realm, 3)
		Step.HOST_WALK:
			if _distance(host.position, _approach(_body)) < 0.00001:
				_measured["approach_gap"] = snappedf(_distance(host.position, _body), 0.000001)
				_step = Step.RESCUE
				return _submit_host(PlayerCommand.INTERACT, _body, _visit_realm, 4)
		Step.RESCUE:
			if _channel_tick == 0:
				if not _rescue.tried_body or not _rescue.began_channel or guest.rescue_progress != 4:
					return false
				_channel_tick = tick
				return _publish_rescue_view(tick)
			if guest.alive:
				return _record_revival(guest, tick)
	return true


func _record_down(guest: RunParty.View, tick: int) -> bool:
	for wave: CombatKernel.WaveResult in _authority.world_frame.combat:
		for hit: CombatKernel.Hit in wave.eliminations:
			if hit.target == GUEST and hit.source == STRIKER and hit.dealt_hostile_damage():
				_measured["lethal_source"] = STRIKER
	if not _measured.has("lethal_source") or _authority.movement_acknowledgement(GUEST) != 1:
		return false
	_body = guest.position
	_death_tick = tick
	_ready_tick = guest.wait_until.tick
	_step = Step.BODY_WAIT
	return true


func _record_revival(guest: RunParty.View, tick: int) -> bool:
	_step = Step.COMPLETE
	var life := _kernel.actor_vitals(GUEST)
	_record_rescue_scope(guest.realm, GUEST, HOST)
	_measured.merge({"target": GUEST, "rescuer": HOST, "guest_move_ack": _authority.movement_acknowledgement(GUEST),
		"death_tick": _death_tick, "ready_tick": _ready_tick, "channel_tick": _channel_tick,
		"revived_tick": tick, "body": [_body.x, _body.y], "hp": life.hp.native_at_scale(0),
		"life": life.life, "initial_gap": snappedf(_initial_gap, 0.000001),
		"same_pose": _distance(guest.position, _body) == 0.0})
	return _host_verdict() and _publish_rescue_view(tick)


func _receive_view(peer: ENetPacketPeer, frame: NativeSessionFrame, body: PackedByteArray) -> bool:
	if _replica.receive_frame(frame) != GuestReplica.Acceptance.APPLIED:
		return false
	var state := RecipientView.read(body)
	if state == null or state.party.get("host") != "living":
		return false
	var status: String = state.party.get("guest", "")
	if state.tick == 0:
		return (state.realm == String(OUTSIDE) and status == "living" and _replica.actor_ids() == ["guest", "host"]
			and _act(peer, PlayerCommand.INTERACT, state.actors["guest"]))
	if state.realm != String(_visit_realm):
		return false
	var view := _replica.encounter_view(GUEST, state.tick)
	if view == null:
		return false
	var at := view.player.at
	match _guest_step:
		0:
			_guest_step = 1
			_measured["guest_entry"] = state.tick
			return (status == "living" and _replica.actor_ids() == ["guest"]
				and _act(peer, PlayerCommand.MOVE_TO, _offset(at, 80)))
		1:
			_guest_step = 2
			_body = at
			_measured["hidden_while_split"] = status == "down" and _replica.actor_ids() == ["guest"]
			return _measured["hidden_while_split"] and view.player.hp.sign_value == 0
		2:
			_guest_step = 3
			_measured["arrived_tick"] = state.tick
			_capture_down(view)
			return status == "down" and _distance(at, _body) == 0.0 and state.actors.has("host")
		3:
			_guest_step = 4
			_measured["channel_tick"] = state.tick
			return (status == "down" and _distance(at, _body) == 0.0 and state.actors.has("host")
				and _distance(state.actors["host"], at) <= RunParty.RESCUE_REACH)
		4:
			var hp: Variant = view.player.hp.native_at_scale(0)
			if status != "living" or hp != 6 or _distance(at, _body) != 0.0 or not state.actors.has("host"):
				return false
			_record_rescue_scope(StringName(state.realm), GUEST, HOST)
			_measured.merge({"target": GUEST, "rescuer": HOST, "revived_tick": state.tick, "body": [at.x, at.y], "hp": hp})
			_finish_guest(peer, view)
			return true
	return false


func _capture_down(view: StarterEncounter.View) -> void:
	if _capture.is_empty() or DisplayServer.get_name() == "headless":
		return
	_present(view, _visit_realm, _visit_label + " / Guest downed")
	await RenderingServer.frame_post_draw
	_down_capture_ok = get_viewport().get_texture().get_image().save_png(_capture.path_join("downed.png")) == OK


func _finish_guest(peer: ENetPacketPeer, view: StarterEncounter.View) -> void:
	if not _capture.is_empty() and DisplayServer.get_name() != "headless":
		_present(view, _visit_realm, _visit_label + " / Guest revived")
		await RenderingServer.frame_post_draw
		if not _down_capture_ok or get_viewport().get_texture().get_image().save_png(_capture.path_join("revived.png")) != OK:
			_finish(false)
			return
	_frames[RELIABLE] = true
	_frames[SEQUENCED] = true
	if _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) != OK:
		_finish(false)


func _host_verdict() -> bool:
	return (_step == Step.COMPLETE and _ready_tick == _death_tick + RunParty.INITIAL_WAIT
		and _measured.get("revived_tick", 0) == _channel_tick + 119
		and _measured.get("same_pose", false) and _measured.get("life", 0) == 2 and _measured.get("hp", 0) == 6)


func _finish(passed: bool) -> void:
	if not passed:
		print("WP18_HOST_RESCUE_DIAGNOSTIC ", JSON.stringify({"step": _step,
			"queued": _queued, "tick": _authority.next_tick()}))
	super._finish(passed)
