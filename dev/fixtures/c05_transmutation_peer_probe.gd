extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Exercise the paid H08 manual and its field using the authenticated recipient.

const DONOR := &"donor"
const RECEIVER := &"receiver"
const COVERED := &"covered"

var _arm: String
var _manual_queued := false
var _casts: Array[int] = []
var _burns: Array[Array] = []


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_TRANSMUTATION_ARM")
	_caster = StringName(OS.get_environment("AGIP_TRANSMUTATION_CASTER"))
	_capture = OS.get_environment("AGIP_TRANSMUTATION_CAPTURE")
	_capture_name = "transmutation-peer"
	_capture_ticks = [32, 126]
	_sample_ticks = [0, 1, 2, 31, 32, 61, 91, 92, 121, 126, 130]
	_motion_tick = 3
	return _arm in ["spread", "paired", "lone"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Transmutation · %s · %s caster" % [_arm, _caster]


func _hero_for(seat: StringName) -> StringName:
	return StarterCombatRules.ALCHEMIST if seat == _caster else super._hero_for(seat)


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster:
		runes[0] = &"R04"
		if _arm != "lone":
			runes[1] = &"R05"
	return runes


func _start_for(seat: StringName) -> RealmSweep.Point:
	return RealmSweep.Point.new(62 if seat == _caster else 228, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.family = &"fixture/transmutation"
	enemy.hp = Quantity.from_count(400)
	enemy.sight = 5.0
	enemy.attack_range = 5.0
	if not _encounter.place_enemy(DONOR, enemy, RealmSweep.Point.new(120, 128)):
		return false
	if _arm != "spread":
		return true
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(80, 147)
	wall.last = RealmSweep.Point.new(184, 147)
	return (_encounter.place_enemy(RECEIVER, enemy, RealmSweep.Point.new(151, 128))
		and _encounter.place_enemy(COVERED, enemy, RealmSweep.Point.new(140, 163))
		and _encounter._geometry.add_segment(&"screen", 0, wall, WorldExploration.SEALED_BLOCKER, true))


static func _manual() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MANUAL, 130, 128)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 28, 128)


func _queue_command(command: NativeSessionHost.Command) -> bool:
	var wire := ReplicationMessage.read(command.frame)
	if wire != null and wire.kind == Kinds.INTERACTION:
		if _caster != GUEST or _manual_queued or _encounter.next_tick() != 2:
			return false
		var click := _bridge.read_interaction(command)
		_manual_queued = (click != null and click.command.matches(_manual())
			and _bridge.submit_interaction(command) == Queued)
		return _manual_queued
	return super._queue_command(command)


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion and _encounter.next_tick() == 2:
		if _caster == GUEST and not _manual_queued:
			return
		if _caster == HOST:
			var cast := RunIntent.new(RUN, EPOCH, OUTSIDE, HOST, 2, 1, PlayerCommand.MANUAL, _manual())
			cast.reliable = true
			if _encounter.submit(HOST, cast) != Queued:
				_finish(false)
				return
	super._physics_process(delta)


func _finish_guest_move(peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	if not super._finish_guest_move(peer, scope):
		return false
	if _caster != GUEST or scope.state.tick != 1:
		return true
	var packet := _movement.interaction_packet(_manual())
	return not packet.is_empty() and _link.send(peer, RELIABLE, EPOCH, 1, packet) == OK


func _collect_combat() -> bool:
	var closed := _encounter.closed_result()
	for action: Dictionary in closed["accepted"]:
		if action.action == PlayerCommand.MANUAL and (action.seat != _caster or not action.get("reliable", false)):
			return false
	for outcome: Dictionary in closed["outcomes"]:
		if outcome.get("manual", false):
			if outcome.seat != _caster:
				return false
			_casts.append(_encounter.next_tick() - 1)
		if not outcome.get("damage", false):
			continue
		if outcome.owner != _caster or outcome.target == COVERED or outcome.eliminated:
			return false
		match outcome.family:
			CombatTransmutation.ID: _pulses.append(outcome.at)
			CombatBurn.FAMILY: _burns.append([outcome.target, outcome.at])
			&"W01": _strikes.append(outcome.at)
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var fields: Array[Array] = []
	var marks: Array[float] = []
	for cue: StarterCombat.Cue in view.cues:
		match cue.id:
			CombatTransmutation.ID: fields.append([cue.position.x, cue.position.y, cue.reach, cue.impact, cue.ends])
			CombatTransmutation.MARK: marks.append(cue.position.x)
	marks.sort()
	var receiver: StarterEncounter.Fighter
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == COVERED:
			return false
		if fighter.id == RECEIVER:
			receiver = fighter
	if (receiver != null) != (_arm == "spread"):
		return false
	var state := []
	if receiver != null:
		state = [QuantityCodec.encode(receiver.hp).hex_encode(), receiver.hp.compare(Quantity.from_count(400)), receiver.chilled]
	_observations.append([tick, fields, marks, state])
	return true


func _host_verdict() -> bool:
	var last := int(_sample_ticks.back())
	var mover := _encounter.movement_state(_caster, _baseline, last + 1)
	return (_encounter.next_tick() == last + 1 and _casts == [2] and _strikes == [1]
		and _observations.size() == _sample_ticks.size() and mover.position.x == 28.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("C05_TRANSMUTATION_PEER ", JSON.stringify({"passed": passed, "role": _role, "caster": _caster,
		"arm": _arm, "casts": _casts, "strikes": _strikes, "pulses": _pulses, "burns": _burns,
		"acks": _acks, "observations": _observations}))
