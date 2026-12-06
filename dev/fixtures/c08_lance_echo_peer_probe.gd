extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Both authenticated caster roles repeat a paid Lance Echo with current cover.

const ECHO := StarterCombat.ECHO_STRIKE
const LANCE := SpectralLance.FAMILY
const REAR := &"rear"
const LAUNCH := 9
const END_TICK := 59

var _arm: String
var _hits: Array[Array] = []


func _configure_case() -> bool:
	_caster = StringName(OS.get_environment("AGIP_LANCE_ECHO_CASTER"))
	_arm = OS.get_environment("AGIP_LANCE_ECHO_ARM")
	_capture = OS.get_environment("AGIP_LANCE_ECHO_CAPTURE")
	_capture_name = "echo-lance"
	_sample_ticks = range(END_TICK + 1)
	_capture_ticks = [11, 40]
	_rank = 1
	return _caster in [HOST, GUEST] and _arm in ["clear", "screen"]


func _case_title() -> String:
	return "Spectral Lance Echo / %s / %s caster" % [_arm, _caster]


func _reward_power() -> StringName:
	return ECHO


func _fill_caster_slots(slots: Array[StringName], power: StringName) -> void:
	super._fill_caster_slots(slots, power)
	slots[1] = LANCE


func _learn_lance(queue: RunRewardQueue, tick: int) -> bool:
	for attempt: int in 20:
		var offer := queue.read_offer(queue.earn(tick))
		if offer == null:
			return false
		if offer.options.has(LANCE):
			return queue.select(offer.ordinal, LANCE) == RunRewardQueue.Selection.APPLIED
	return false


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(100)
	enemy.radius = 2
	return (_encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(170, 128))
		and _encounter.place_enemy(REAR, enemy, RealmSweep.Point.new(220, 128)))


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion:
		var tick := _encounter.next_tick()
		if tick == LAUNCH and not _learn_lance(_encounter._seats[_caster].powers, tick):
			_finish(false)
			return
		if tick == 27 and _arm == "screen":
			var screen := RealmOutline.Edge.new()
			screen.first = RealmSweep.Point.new(126, 102)
			screen.last = RealmSweep.Point.new(126, 161)
			if not _encounter._geometry.add_segment(&"late-screen", 0, screen, WorldExploration.SEALED_BLOCKER, true):
				_finish(false)
				return
	super._physics_process(delta)


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster or hit.family != LANCE or hit.target not in [TARGET, REAR] or hit.eliminated:
			return false
		_hits.append([hit.at, hit.target])
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var visible := {}
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id in [TARGET, REAR]:
			visible[String(fighter.id)] = fighter.hp.native_at_scale(0)
	var echo: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == SpectralLance.ECHO_CUE:
			echo.append([snappedf(cue.position.x, 0.001), snappedf(cue.position.y, 0.001),
				snappedf(cue.heading.x, 0.000001), snappedf(cue.heading.y, 0.000001)])
	_observations.append([tick, visible, view.lances.size(), echo])
	return true


func _host_verdict() -> bool:
	var clear := _arm == "clear"
	if _hits.size() != (4 if clear else 2):
		return false
	var samples := _observations.filter(func(row: Array) -> bool: return not row[3].is_empty())
	if samples.is_empty() or samples[0][0] != _hits[0][0] + WeaponEchoStrike.DELAY:
		return false
	for index: int in _hits.size():
		if _hits[index][1] != (TARGET if index % 2 == 0 else REAR):
			return false
		if index > 0 and _hits[index - 1][0] >= _hits[index][0]:
			return false
	var hp := 82 if clear else 88
	return (_encounter.next_tick() == END_TICK + 1 and _observations.size() == END_TICK + 1
		and _encounter._kernel.actor_vitals(TARGET).hp.native_at_scale(0) == hp
		and _encounter._kernel.actor_vitals(REAR).hp.native_at_scale(0) == hp
		and _observations.back()[3].is_empty())


func _print_receipt(passed: bool) -> void:
	print("C08_LANCE_ECHO_PEER ", JSON.stringify({"passed": passed, "arm": _arm, "caster": _caster,
		"role": _role, "hits": _hits, "acks": _acks, "observations": _observations}))
