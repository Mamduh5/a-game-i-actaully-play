extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Verify both authenticated caster roles and the recipient's copied quills.

const ECHO := StarterCombat.ECHO_STRIKE
const FAMILIAR := SketchFamiliar.FAMILY
const LAUNCH := 9
const END_TICK := 51

var _arm: String
var _hits: Array[int] = []


func _configure_case() -> bool:
	_caster = StringName(OS.get_environment("AGIP_FAMILIAR_ECHO_CASTER"))
	_arm = OS.get_environment("AGIP_FAMILIAR_ECHO_ARM")
	_capture = OS.get_environment("AGIP_FAMILIAR_ECHO_CAPTURE")
	_capture_name = "echo-quills"
	_sample_ticks = range(END_TICK + 1)
	_capture_ticks = [11, 40]
	return _caster in [HOST, GUEST] and _arm in ["open", "screen"]


func _case_title() -> String:
	return "Sketch Familiar Echo / %s / %s caster" % [_arm, _caster]


func _reward_power() -> StringName:
	return ECHO


func _fill_caster_slots(slots: Array[StringName], power: StringName) -> void:
	super._fill_caster_slots(slots, power)
	slots[1] = FAMILIAR


func _select_rank(queue: RunRewardQueue) -> bool:
	return _learn(queue, ECHO, 0)


static func _learn(queue: RunRewardQueue, power: StringName, tick: int) -> bool:
	for _attempt: int in 64:
		if queue.rank(power) == 3:
			return true
		var offer := queue.read_offer(queue.earn(tick))
		if offer == null:
			return false
		if offer.options.has(power) and queue.select(offer.ordinal, power) != RunRewardQueue.Selection.APPLIED:
			return false
	return queue.rank(power) == 3


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(100)
	return _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(145, 128))


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion:
		var tick := _encounter.next_tick()
		if tick == LAUNCH and not _learn(_encounter._seats[_caster].powers, FAMILIAR, tick):
			_finish(false)
			return
		if tick == 24 and _arm == "screen":
			var wall := RealmOutline.Edge.new()
			wall.first = RealmSweep.Point.new(111, 111)
			wall.last = RealmSweep.Point.new(111, 151)
			if not _encounter._geometry.add_segment(&"late-screen", 0, wall, WorldExploration.SEALED_BLOCKER, true):
				_finish(false)
				return
	super._physics_process(delta)


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster or hit.family != FAMILIAR or hit.target != TARGET or hit.eliminated:
			return false
		_hits.append(hit.at)
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var hp := -1
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == TARGET:
			hp = fighter.hp.native_at_scale(0)
	var quills: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == SketchFamiliar.ECHO_CUE:
			quills.append([snappedf(cue.position.x, 0.001), snappedf(cue.position.y, 0.001),
				snappedf(cue.heading.x, 0.000001), snappedf(cue.heading.y, 0.000001)])
	_observations.append([tick, hp, view.familiars.size(), view.darts.size(), quills])
	return hp >= 0 or (_arm == "screen" and _caster == GUEST and tick >= 24)


func _host_verdict() -> bool:
	if _hits.size() != (4 if _arm == "open" else 2):
		return false
	var last: Array = _observations.back()
	var hp: int = _encounter._kernel.actor_vitals(TARGET).hp.native_at_scale(0)
	var starts := _observations.filter(func(row: Array) -> bool: return not row[4].is_empty())
	return (_encounter.next_tick() == END_TICK + 1 and _observations.size() == END_TICK + 1
		and _hits[0] == _hits[1] and starts.size() > 0 and starts[0][0] == _hits[0] + 24
		and (_arm == "screen" or (_hits[2] == starts[0][0] + _hits[0] - LAUNCH and _hits[2] == _hits[3]))
		and hp == (68 if _arm == "open" else 80) and last[2] == 1 and last[3] == 0 and last[4].is_empty())


func _print_receipt(passed: bool) -> void:
	print("C08_FAMILIAR_ECHO_PEER ", JSON.stringify({"passed": passed, "arm": _arm, "caster": _caster,
		"role": _role, "hits": _hits, "acks": _acks, "observations": _observations}))
