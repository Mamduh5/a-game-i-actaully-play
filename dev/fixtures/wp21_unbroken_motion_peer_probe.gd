extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Both deliberate ground movements run through the assigned seat's command path.

const STRIKER := &"striker"
const TURN_BACK := 62
const MOTION_SAMPLES := [0, 1, 2, 18, 30, 31, 32, 60, 61, 62, 78, 90, 91, 92, 110]

var _arm: String
var _return_queued := false
var _incoming: Array[int] = []
var _discoveries: Array[Dictionary] = []


func _ready() -> void:
	super._ready()
	if is_processing() and _caster == GUEST:
		_ack_ticks.append_array([TURN_BACK - 1, TURN_BACK])


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_UNBROKEN_ARM")
	_caster = StringName(OS.get_environment("AGIP_UNBROKEN_CASTER"))
	_capture = OS.get_environment("AGIP_UNBROKEN_CAPTURE")
	_capture_name = "motion"
	_sample_ticks = MOTION_SAMPLES
	_capture_ticks = [18, 91]
	return _arm in ["undying", "stationary", "safe", "no-hit"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Unbroken Motion · %s · %s caster" % [_arm, _caster]


func _start_for(seat: StringName) -> RealmSweep.Point:
	return RealmSweep.Point.new(62, 128) if seat == _caster else RealmSweep.Point.new(16, 236)


func _runes_for(_seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	return runes


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.family = &"fixture/committed_strike"
	if _arm != "safe":
		enemy.foes = [WorldEnemy.PARTY]
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(4)
	enemy.sight = 150.0
	enemy.attack_range = 140.0
	enemy.attack_radius = 22.0
	enemy.windup_ticks = 30
	enemy.recovery_ticks = 30
	enemy.ground_only = true
	return _encounter.place_enemy(STRIKER, enemy, RealmSweep.Point.new(160 if _arm == "no-hit" else 116, 128))


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 128 if _arm == "stationary" else 174)


static func _return_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 128)


func _queue_command(command: NativeSessionHost.Command) -> bool:
	if _caster == GUEST and not _return_queued and _encounter.next_tick() == TURN_BACK:
		_return_queued = _bridge.submit(_encounter, command) == Queued
		return _return_queued
	return super._queue_command(command)


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion and _encounter.next_tick() == TURN_BACK:
		if _caster == GUEST and not _return_queued:
			return
		if _caster == HOST:
			var motion := _return_motion()
			var intent := RunIntent.new(RUN, EPOCH, OUTSIDE, HOST, TURN_BACK, 2, motion.action, motion)
			if _encounter.submit(HOST, intent) != Queued:
				_finish(false)
				return
	super._physics_process(delta)


func _finish_guest_move(peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	if not super._finish_guest_move(peer, scope):
		return false
	if _caster == GUEST and scope.state.tick == TURN_BACK - 1:
		return _send_motion(peer, 3, _return_motion())
	return true


func _guest_sequence_at(tick: int) -> int:
	if _caster == GUEST and tick >= _motion_tick:
		return 3 if tick >= TURN_BACK else 2
	return super._guest_sequence_at(tick)


func _collect_combat() -> bool:
	var tick := _encounter.next_tick() - 1
	for row: Dictionary in _encounter.closed_result()["outcomes"]:
		var fact: Variant = row.get("discovery")
		if fact is Dictionary and fact.get("discovery") == UnbrokenMotion.ID:
			_discoveries.append(fact)
		if not row.get("damage", false):
			continue
		if row.owner == _caster and row.target == STRIKER and row.family == &"W01":
			_strikes.append(tick)
		elif row.owner == STRIKER and row.target == _caster:
			_incoming.append(tick)
		else:
			return false
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var owner: StarterEncounter.Fighter = view.player if view.player.id == _caster else null
	var striker: StarterEncounter.Fighter
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == _caster:
			owner = fighter
		elif fighter.id == STRIKER:
			striker = fighter
	if owner == null or striker == null or owner.at.x != 62.0:
		return false
	_observations.append([tick, snappedf(owner.at.y, 0.001), owner.hp.native_at_scale(0),
		striker.hp.native_at_scale(0), view.threats.size()])
	return true


func _host_verdict() -> bool:
	var final_tick := int(MOTION_SAMPLES.back())
	var mover := _encounter.movement_state(_caster, _baseline, final_tick + 1)
	return (_encounter.next_tick() == final_tick + 1 and _observations.size() == MOTION_SAMPLES.size()
		and mover.position.x == 62.0 and mover.position.y == 128.0
		and mover.acknowledged == (3 if _caster == GUEST else 2))


func _print_receipt(passed: bool) -> void:
	var evasions := -1
	if _role == "host" and _encounter != null and _encounter._seats.has(_caster):
		var tracker := _encounter._seats[_caster].unbroken_motion
		if tracker != null:
			evasions = tracker._evasions.size()
		elif not _discoveries.is_empty():
			evasions = _discoveries[0].evasions.size()
	print("WP21_MOTION_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"strikes": _strikes, "incoming": _incoming, "facts": _discoveries, "evasions": evasions,
		"acks": _acks, "observations": _observations}))
