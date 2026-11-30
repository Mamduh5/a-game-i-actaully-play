extends "res://dev/fixtures/wp18_split_native_probe.gd"
## A guest enters an optional realm, walks to the host's body and revives it.

enum Phase { ENTER_HOST, DOWN_HOST, WAIT_BODY, ENTER_GUEST, FAR_CLICK, WALK, CHANNEL, LEAVE_BODY, RESUME_CHANNEL, REVIVED }

const STRIKER := &"rescue-guardian"
const APPROACH := 20.0
const EARNED_STEPS := 30
const PAUSED_STEPS := 12
const RETREAT := 24.0
const REALM_LABELS := {GARDEN: "Silent Garden", ARCHIVE: "Inverted Archive",
	&"fractured_beyond": "Fractured Beyond", &"hall_of_echoes": "Hall of Echoes"}

class RescueAuthority extends PassageAuthority:
	var body_click := false
	var tried_body := false
	var began_channel := false

	func _resolve_tick(tick: int, accepted: Array[RunIntent], _streams: RunRandom) -> Array[Dictionary]:
		clicks.clear()
		tried_body = false
		began_channel = false
		for intent: RunIntent in accepted:
			if intent.action == PlayerCommand.MOVE_TO:
				valid = valid and party.apply_input(intent.seat_id, intent.command)
			elif body_click:
				tried_body = true
				began_channel = party.apply_input(intent.seat_id, intent.command)
			else:
				clicks.append(intent)
		for seat: StringName in party.initialized_seats():
			valid = valid and party.step_movement(seat, SPEED, 1.0 / 60.0) != null
		if valid:
			world_frame = activity.advance(tick, self, Callable(), party.observe_combat)
			valid = world_frame != null and party.close_tick(tick)
		return []

var _rescue := RescueAuthority.new()
var _phase := Phase.ENTER_HOST
var _queued := false
var _guest_step := 0
var _body: RealmSweep.Point
var _death_tick: int
var _ready_tick: int
var _channel_tick: int
var _interrupt_arm := false
var _resume_tick: int
var _saved_progress: int
var _initial_gap: float
var _native_sequence := 2
var _measured: Dictionary = {}
var _down_capture_ok := false


func _ready() -> void:
	_interrupt_arm = OS.get_environment("AGIP_WP18_INTERRUPT_RESCUE") == "1"
	var requested := StringName(OS.get_environment("AGIP_WP18_RESCUE_REALM"))
	if not requested.is_empty():
		if not REALM_LABELS.has(requested):
			_finish(false)
			return
		_visit_realm = requested
		_visit_label = REALM_LABELS[requested]
		if _visit_realm == ARCHIVE:
			_battle_realm = GARDEN
			_legion = &"garden/legion"
			_wild = &"garden/wildborn"
	_authority = _rescue
	_bridge = HostMovementBridge.new(_authority)
	super._ready()
	if is_processing():
		_deadline = Time.get_ticks_msec() + 25_000


func _start_run() -> bool:
	if not super._start_run():
		return false
	var entry := _rooms[_visit_realm].module_center(WorldTopology.ENTRY)
	var rules := _foe(&"guardian", [WorldEnemy.PARTY], 26, 50)
	rules.attack_range = 24.0
	rules.windup_ticks = 1
	rules.recovery_ticks = 1_000
	return _authority.activity.introduce_enemy(STRIKER, _visit_realm, rules, _offset(entry, 92))


func _advance_host() -> bool:
	return true


func _queue_command(command: NativeSessionHost.Command) -> bool:
	var wire := ReplicationMessage.read(command.frame)
	if wire == null or _queued:
		return false
	if _phase in [Phase.WALK, Phase.LEAVE_BODY] and wire.kind == Kinds.MOVEMENT:
		_queued = _bridge.submit(_authority, command) == Queued
	elif _phase in [Phase.ENTER_GUEST, Phase.FAR_CLICK, Phase.CHANNEL, Phase.RESUME_CHANNEL] and wire.kind == Kinds.INTERACTION:
		_queued = _bridge.submit_interaction(command) == Queued
	return _queued


func _physics_process(_delta: float) -> void:
	if _role == "host" and _admitted == 1 and not _closing and not _host_step():
		_finish(false)


func _host_step() -> bool:
	var tick := _authority.next_tick()
	if _phase == Phase.ENTER_HOST:
		var handle := _rooms[OUTSIDE].module_center(WorldTopology.ANCHORS[0])
		if not _submit_host(PlayerCommand.INTERACT, handle, OUTSIDE, 1) or not _cross():
			return false
		var entry := _rooms[_visit_realm].module_center(WorldTopology.ENTRY)
		_phase = Phase.DOWN_HOST
		return _submit_host(PlayerCommand.MOVE_TO, _offset(entry, 80), _visit_realm, 2)
	if (not _queued and _phase in [Phase.ENTER_GUEST, Phase.FAR_CLICK, Phase.WALK, Phase.CHANNEL,
			Phase.LEAVE_BODY, Phase.RESUME_CHANNEL]):
		return true
	if _phase == Phase.REVIVED:
		return true
	if _phase == Phase.ENTER_GUEST:
		if not _cross():
			return false
		_phase = Phase.FAR_CLICK
		_rescue.body_click = true
		_baseline += 1
		_queued = false
		return _publish_scope()
	if not _authority.close_tick() or not _authority.valid:
		return false
	var now := CombatInstant.at_tick(tick)
	var host := _party.view(HOST, now)
	var guest := _party.view(GUEST, now)
	match _phase:
		Phase.DOWN_HOST:
			if not host.alive:
				for wave: CombatKernel.WaveResult in _authority.world_frame.combat:
					for hit: CombatKernel.Hit in wave.eliminations:
						if hit.target == HOST and hit.source == STRIKER and hit.dealt_hostile_damage():
							_measured["lethal_source"] = STRIKER
				if not _measured.has("lethal_source"):
					return false
				_body = host.position
				_death_tick = tick
				_ready_tick = host.wait_until.tick
				_phase = Phase.WAIT_BODY
		Phase.WAIT_BODY:
			if tick == _ready_tick:
				_measured["split"] = host.realm == _visit_realm and guest.realm == OUTSIDE and not host.alive
				_phase = Phase.ENTER_GUEST
				return _measured["split"] and _publish_rescue_view(tick)
		Phase.FAR_CLICK:
			_initial_gap = _distance(guest.position, _body)
			if not _rescue.tried_body or _rescue.began_channel or host.rescue_progress != 0 or _initial_gap <= RunParty.RESCUE_REACH:
				return false
			_measured["far_refused"] = true
			_queued = false
			_phase = Phase.WALK
			return _publish_rescue_view(tick)
		Phase.WALK:
			if _distance(guest.position, _approach(_body)) < 0.00001:
				_measured["approach_gap"] = snappedf(_distance(guest.position, _body), 0.000001)
				_queued = false
				_phase = Phase.CHANNEL
				return _publish_rescue_view(tick)
		Phase.LEAVE_BODY:
			if (host.alive or host.rescue_progress != _saved_progress
					or guest.rescue_interruption != RunParty.RescueInterruption.MOVED_AWAY):
				return false
			if tick == _channel_tick + EARNED_STEPS:
				_measured["interrupted_tick"] = tick
			if tick == _channel_tick + EARNED_STEPS + PAUSED_STEPS - 1:
				if _distance(guest.position, _body) != RETREAT:
					return false
				_measured["paused_progress"] = host.rescue_progress
				_queued = false
				_phase = Phase.RESUME_CHANNEL
				return _publish_rescue_view(tick)
		Phase.RESUME_CHANNEL:
			if (not _rescue.tried_body or not _rescue.began_channel
					or host.rescue_progress != _saved_progress + RunParty.HELPER_RATE[1]):
				return false
			_resume_tick = tick
			_measured["resumed_tick"] = tick
			_phase = Phase.CHANNEL
		Phase.CHANNEL:
			if _channel_tick == 0:
				if not _rescue.tried_body or not _rescue.began_channel or host.rescue_progress != 4:
					return false
				_channel_tick = tick
			if _interrupt_arm and tick == _channel_tick + EARNED_STEPS - 1:
				_saved_progress = host.rescue_progress
				if _saved_progress != EARNED_STEPS * RunParty.HELPER_RATE[1]:
					return false
				_measured["earned_progress"] = _saved_progress
				_phase = Phase.LEAVE_BODY
				_queued = false
				return _publish_rescue_view(tick)
			if host.alive:
				_phase = Phase.REVIVED
				var life := _kernel.actor_vitals(HOST)
				_record_rescue_scope(host.realm, HOST, GUEST)
				_measured.merge({"death_tick": _death_tick, "ready_tick": _ready_tick, "channel_tick": _channel_tick,
					"revived_tick": tick, "body": [_body.x, _body.y], "hp": life.hp.native_at_scale(0),
					"life": life.life, "initial_gap": snappedf(_initial_gap, 0.000001),
					"same_pose": _distance(host.position, _body) == 0.0})
				return _host_verdict() and _publish_rescue_view(tick)
	return true


func _submit_host(action: StringName, point: RealmSweep.Point, realm: StringName, sequence: int) -> bool:
	var command := PlayerCommand.new(action, point.x, point.y)
	var intent := RunIntent.new(RUN, EPOCH, realm, HOST, _authority.next_tick(), sequence, action, command)
	return _authority.submit(HOST, intent) == Queued


func _cross() -> bool:
	return (_authority.close_tick() and _authority.valid and _authority.clicks.size() == 1
		and _passages.interact(_authority.clicks[0]))


func _arrival_fighters(scope: RecipientView.Scope, _actors: Array[RecipientView.Actor], tick: int) -> StarterEncounter.View:
	var view := _living_view(GUEST, scope.realm, tick)
	var host := _party.view(HOST, CombatInstant.at_tick(tick))
	if host.realm == scope.realm:
		var room := _rooms[scope.realm]
		var path := room.geometry().certify_frozen_path(scope.realm, view.player.at, host.position, 0.0, WorldExploration.BLOCKER)
		if path != null and path.contacts.is_empty() and path.unresolved.is_empty():
			view.others.append(_fighter(HOST, scope.realm, false))
			return view
	scope.actors.erase(HOST)
	return view


func _publish_rescue_view(tick: int) -> bool:
	var now := CombatInstant.at_tick(tick)
	var scope := RecipientView.Scope.new()
	scope.seat = GUEST
	scope.realm = _party.view(GUEST, now).realm
	scope.actors = {HOST: true, GUEST: true}
	var actors := _seat_actors(now)
	var encounter := _arrival_fighters(scope, actors, tick)
	return _send(Kinds.VIEW, RecipientView.pack(scope, EPOCH, _baseline, tick, 1, "0",
		_party.status_ids(), actors, [], _rooms[scope.realm], ReplicationMessage.MAX_BODY, &"", {}, encounter))


func _receive_view(peer: ENetPacketPeer, frame: NativeSessionFrame, body: PackedByteArray) -> bool:
	if _replica.receive_frame(frame) != GuestReplica.Acceptance.APPLIED:
		return false
	var state := RecipientView.read(body)
	if state == null:
		return false
	var room := StringName(state.realm)
	var host_status: String = state.party.get("host", "")
	if state.tick == 0:
		return room == OUTSIDE and host_status == "living" and _replica.actor_ids() == ["guest", "host"]
	if room == OUTSIDE and _guest_step == 0:
		_measured["hidden_while_split"] = host_status == "down" and _replica.actor_ids() == ["guest"]
		_guest_step = 1
		return _measured["hidden_while_split"] and _act(peer, PlayerCommand.INTERACT, state.actors["guest"])
	if room != _visit_realm or not state.actors.has("host"):
		return false
	var at := state.actors["host"]
	var view := _replica.encounter_view(GUEST, state.tick)
	if view == null or view.others.size() != 1:
		return false
	match _guest_step:
		1:
			_guest_step = 2
			_body = at
			_measured["arrived_tick"] = state.tick
			_capture_down(view)
			return host_status == "down" and _act(peer, PlayerCommand.INTERACT, at)
		2:
			_guest_step = 3
			return host_status == "down" and _distance(at, _body) == 0.0 and _act(peer, PlayerCommand.MOVE_TO, _approach(at))
		3:
			_guest_step = 4
			_measured["channel_tick"] = state.tick + 1
			return (host_status == "down" and _distance(at, _body) == 0.0
				and _distance(state.actors["guest"], at) <= RunParty.RESCUE_REACH
				and _act(peer, PlayerCommand.INTERACT, at))
		4:
			if _interrupt_arm:
				_guest_step = 5
				_measured["interrupted_tick"] = state.tick + 1
				return (host_status == "down" and _distance(at, _body) == 0.0
					and _act(peer, PlayerCommand.MOVE_TO, _offset(at, -RETREAT)))
		5:
			_guest_step = 6
			_measured["retreat_gap"] = _distance(state.actors["guest"], at)
			_measured["resumed_tick"] = state.tick + 1
			return (host_status == "down" and _distance(at, _body) == 0.0
				and _measured["retreat_gap"] == RETREAT and _act(peer, PlayerCommand.INTERACT, at))
	if _guest_step == (6 if _interrupt_arm else 4):
		var hp: Variant = view.others[0].hp.native_at_scale(0)
		if host_status != "living" or hp != 6 or _distance(at, _body) != 0.0:
			return false
		_record_rescue_scope(room, HOST, GUEST)
		_measured.merge({"revived_tick": state.tick, "body": [at.x, at.y], "hp": hp})
		_finish_guest(peer, view)
		return true
	return false


func _act(peer: ENetPacketPeer, action: StringName, at: RealmSweep.Point) -> bool:
	var command := PlayerCommand.new(action, at.x, at.y)
	var interaction := action == PlayerCommand.INTERACT
	var body := _movement.interaction_packet(command) if interaction else _movement.issue(command)
	_native_sequence += 1
	return not body.is_empty() and _link.send(peer, RELIABLE if interaction else SEQUENCED, EPOCH, _native_sequence, body) == OK


func _finish_guest(peer: ENetPacketPeer, view: StarterEncounter.View) -> void:
	if not _capture.is_empty() and DisplayServer.get_name() != "headless":
		_present(view, _visit_realm, _visit_label + " / Teammate revived")
		await RenderingServer.frame_post_draw
		if not _down_capture_ok or get_viewport().get_texture().get_image().save_png(_capture.path_join("revived.png")) != OK:
			_finish(false)
			return
	_frames[RELIABLE] = true
	_frames[SEQUENCED] = true
	if _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) != OK:
		_finish(false)


func _capture_down(view: StarterEncounter.View) -> void:
	if _capture.is_empty() or DisplayServer.get_name() == "headless":
		return
	_present(view, _visit_realm, _visit_label + " / Teammate downed")
	await RenderingServer.frame_post_draw
	_down_capture_ok = get_viewport().get_texture().get_image().save_png(_capture.path_join("downed.png")) == OK


func _record_rescue_scope(realm: StringName, target: StringName, rescuer: StringName) -> void:
	# The Garden's earlier receipts already have an independent disposition.
	if _visit_realm != GARDEN:
		_measured.merge({"realm": realm, "target": target, "rescuer": rescuer})


func _host_verdict() -> bool:
	return (_phase == Phase.REVIVED and _ready_tick == _death_tick + RunParty.INITIAL_WAIT
		and _measured.get("revived_tick", 0) == _channel_tick + 119 + (PAUSED_STEPS if _interrupt_arm else 0)
		and (not _interrupt_arm or _resume_tick == _channel_tick + EARNED_STEPS + PAUSED_STEPS)
		and _measured.get("same_pose", false) and _measured.get("life", 0) == 2 and _measured.get("hp", 0) == 6)


func _finish(passed: bool) -> void:
	if not passed:
		print("WP18_RESCUE_DIAGNOSTIC ", JSON.stringify({"phase": _phase, "guest_step": _guest_step,
			"tick": _authority.next_tick(), "queued": _queued, "death": _death_tick, "ready": _ready_tick}))
	print("WP18_RESCUE ", JSON.stringify(_measured))
	super._finish(passed)


static func _approach(at: RealmSweep.Point) -> RealmSweep.Point:
	return RealmSweep.Point.new(at.x - APPROACH, at.y)


static func _distance(first: RealmSweep.Point, second: RealmSweep.Point) -> float:
	return sqrt((first.x - second.x) ** 2 + (first.y - second.y) ** 2)
