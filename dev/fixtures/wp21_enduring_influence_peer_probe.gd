extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Repeat the Sustained Bleed eligibility arms with authenticated caster input.

const RETURN_TICK := 194
const BOUNDARY := 211
const SAMPLES := [0, 1, 2, 61, 121, 181, 193, RETURN_TICK, 210, BOUNDARY, 217, 222]
const ARMS := ["steady", "gap", "light", "unruned"]

var _arm: String
var _return_queued := false
var _discoveries: Array[Dictionary] = []


func _ready() -> void:
	super._ready()
	if _arm == "gap" and _caster == GUEST:
		_ack_ticks.append(RETURN_TICK - 1)
		_ack_ticks.append(RETURN_TICK)


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_ENDURING_ARM")
	_caster = StringName(OS.get_environment("AGIP_ENDURING_CASTER"))
	_capture = OS.get_environment("AGIP_ENDURING_CAPTURE")
	_capture_name = "enduring"
	_sample_ticks = SAMPLES.duplicate()
	if _arm != "light":
		_sample_ticks.append_array([241, 255])
	_capture_ticks = [BOUNDARY]
	return _arm in ARMS and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Enduring Influence · %s · %s caster" % [_arm, _caster]


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if _arm != "unruned" and seat == _caster:
		runes[0] = &"R01"
	return runes


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(149 if _arm == "light" else 500)
	return super._place_targets(enemy)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 215 if _arm == "gap" else 128)


static func _return_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 128)


func _queue_command(command: NativeSessionHost.Command) -> bool:
	if _arm == "gap" and _caster == GUEST and not _return_queued and _encounter.next_tick() == RETURN_TICK:
		_return_queued = _bridge.submit(_encounter, command) == Queued
		return _return_queued
	return super._queue_command(command)


func _physics_process(delta: float) -> void:
	if _role == "host" and _arm == "gap" and _received_motion and _encounter.next_tick() == RETURN_TICK:
		if _caster == GUEST and not _return_queued:
			return
		if _caster == HOST:
			var motion := _return_motion()
			var intent := RunIntent.new(RUN, EPOCH, OUTSIDE, HOST, RETURN_TICK, 2, motion.action, motion)
			if _encounter.submit(HOST, intent) != Queued:
				_finish(false)
				return
	super._physics_process(delta)


func _finish_guest_move(peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	if not super._finish_guest_move(peer, scope):
		return false
	if _arm == "gap" and _caster == GUEST and scope.state.tick == RETURN_TICK - 1:
		return _send_motion(peer, 3, _return_motion())
	return true


func _guest_sequence_at(tick: int) -> int:
	if _arm == "gap" and _caster == GUEST and tick >= _motion_tick:
		return 3 if tick >= RETURN_TICK else 2
	return super._guest_sequence_at(tick)


func _collect_combat() -> bool:
	for row: Dictionary in _encounter.closed_result()["outcomes"]:
		var fact: Variant = row.get("discovery")
		if fact is Dictionary and fact.get("discovery") == POWER:
			_discoveries.append(fact)
		if not row.get("damage", false):
			continue
		if row.owner != _caster or row.target != TARGET or row.eliminated:
			return false
		match row.family:
			&"W01": _strikes.append(row.at)
			&"R01.bleed": _pulses.append(row.at)
			_: return false
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	for actor: StarterEncounter.Fighter in view.others:
		if actor.id == TARGET:
			_observations.append([tick, actor.hp.native_at_scale(0)])
			return true
	return false


func _host_verdict() -> bool:
	var last := int(_sample_ticks.back())
	var gap := _arm == "gap"
	var mover := _encounter.movement_state(_caster, _baseline, last + 1)
	var sequence := (3 if gap else 2) if _caster == GUEST else (2 if gap else 1)
	return (_encounter.next_tick() == last + 1 and _observations.size() == _sample_ticks.size()
		and _encounter._seats[_caster].powers.rank(POWER) == 0
		and mover.position.x == 62.0 and mover.position.y == 128.0 and mover.acknowledged == sequence)


func _print_receipt(passed: bool) -> void:
	print("WP21_ENDURING_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"facts": _discoveries, "weapon": _strikes, "bleed": _pulses, "acks": _acks, "observations": _observations}))
