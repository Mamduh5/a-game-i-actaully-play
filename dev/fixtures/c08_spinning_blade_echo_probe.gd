extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## A revolution earns a single copy of its contributing sweep.

const ECHO := StarterCombat.ECHO_STRIKE
const BLADE := SpinningBlade.ID
const LAUNCH := 6
const END_TICK := 38

var _arm: String
var _sweeps: Array[int] = []


func _configure_case() -> bool:
	_caster = StringName(OS.get_environment("AGIP_BLADE_ECHO_CASTER"))
	_arm = OS.get_environment("AGIP_BLADE_ECHO_ARM")
	_capture = OS.get_environment("AGIP_BLADE_ECHO_CAPTURE")
	_capture_name = "echo-blade"
	_sample_ticks = range(END_TICK + 1)
	_capture_ticks = [LAUNCH, LAUNCH + WeaponEchoStrike.DELAY]
	_rank = 1
	return _caster in [HOST, GUEST] and _arm in ["clear", "screen"]


func _case_title() -> String:
	return "Spinning Blade Echo / %s / %s caster" % [_arm, _caster]


func _reward_power() -> StringName:
	return ECHO


func _fill_caster_slots(slots: Array[StringName], power: StringName) -> void:
	super._fill_caster_slots(slots, power)
	slots[1] = BLADE


func _learn_blade(queue: RunRewardQueue, tick: int) -> bool:
	for _attempt: int in 20:
		var offer := queue.read_offer(queue.earn(tick))
		if offer == null:
			return false
		if offer.options.has(BLADE):
			return queue.select(offer.ordinal, BLADE) == RunRewardQueue.Selection.APPLIED
	return false


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(400)
	enemy.radius = 3
	return _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(104, 128))


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion:
		var tick := _encounter.next_tick()
		if tick == LAUNCH and not _learn_blade(_encounter._seats[_caster].powers, tick):
			_finish(false)
			return
		if tick == 20 and _arm == "screen":
			var screen := RealmOutline.Edge.new()
			screen.first = RealmSweep.Point.new(86, 109)
			screen.last = RealmSweep.Point.new(86, 149)
			if not _encounter._geometry.add_segment(&"late-screen", 0, screen, WorldExploration.SEALED_BLOCKER, true):
				_finish(false)
				return
	super._physics_process(delta)


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false) or hit.family != BLADE:
			continue
		if hit.owner != _caster or hit.target != TARGET or hit.eliminated:
			return false
		_sweeps.append(hit.at)
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var blades := 0
	var copies: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == BLADE:
			blades += 1
		elif cue.id == SpinningBlade.ECHO_CUE:
			copies.append([snappedf(cue.position.x, 0.001), snappedf(cue.position.y, 0.001),
				snappedf(cue.heading.x, 0.000001), snappedf(cue.heading.y, 0.000001),
				snappedf(cue.reach, 0.001), cue.radius])
	_observations.append([tick, blades, copies])
	return blades <= 1 and copies.size() <= 1


func _host_verdict() -> bool:
	var clear := _arm == "clear"
	var copies := _observations.filter(func(row: Array) -> bool: return not row[2].is_empty())
	return (_encounter.next_tick() == END_TICK + 1 and _observations.size() == END_TICK + 1
		and _sweeps == ([LAUNCH, LAUNCH + WeaponEchoStrike.DELAY] if clear else [LAUNCH])
		and (not clear or (not copies.is_empty() and copies[0][0] == LAUNCH + WeaponEchoStrike.DELAY))
		and _observations.back()[2].is_empty())


func _print_receipt(passed: bool) -> void:
	print("C08_BLADE_ECHO_PEER ", JSON.stringify({"passed": passed, "arm": _arm, "caster": _caster,
		"role": _role, "sweeps": _sweeps, "acks": _acks, "observations": _observations}))
