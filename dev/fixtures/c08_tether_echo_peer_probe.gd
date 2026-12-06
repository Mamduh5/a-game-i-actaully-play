extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Observe one copied pulse over the original link through authenticated native views.

const TETHER := ArcaneTether.FAMILY
const ENDPOINT := &"endpoint"
const TETHER_TICK := 9
const SCREEN_TICK := 43
const END_TICK := 71

var _arm: String
var _hits: Array[Array] = []


func _configure_case() -> bool:
	_caster = StringName(OS.get_environment("AGIP_TETHER_ECHO_CASTER"))
	_arm = OS.get_environment("AGIP_TETHER_ECHO_ARM")
	_capture = OS.get_environment("AGIP_TETHER_ECHO_CAPTURE")
	_capture_name = "echo-tether"
	_capture_ticks = [24, 48]
	_sample_ticks = range(END_TICK + 1)
	_rank = 1
	return _caster in [HOST, GUEST] and _arm in ["clear", "screen"]


func _case_title() -> String:
	return "Arcane Tether Echo / %s / %s caster" % [_arm, _caster]


func _reward_power() -> StringName:
	return StarterCombat.ECHO_STRIKE


func _fill_caster_slots(slots: Array[StringName], power: StringName) -> void:
	super._fill_caster_slots(slots, power)
	slots[1] = TETHER


func _fixture_unlocks(hero: StringName, power: StringName) -> Dictionary[StringName, bool]:
	var unlocked := super._fixture_unlocks(hero, power)
	unlocked[TETHER] = true
	return unlocked


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(100)
	enemy.radius = 2
	return (_encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(170, 128))
		and _encounter.place_enemy(ENDPOINT, enemy, RealmSweep.Point.new(218, 128)))


func _learn_tether(queue: RunRewardQueue) -> bool:
	for _attempt: int in 20:
		var offer := queue.read_offer(queue.earn(TETHER_TICK))
		if offer == null:
			return false
		if offer.options.has(TETHER):
			return queue.select(offer.ordinal, TETHER) == RunRewardQueue.Selection.APPLIED
	return false


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion:
		var tick := _encounter.next_tick()
		if tick == TETHER_TICK and not _learn_tether(_encounter._seats[_caster].powers):
			_finish(false)
			return
		if tick == SCREEN_TICK and _arm == "screen":
			var wall := RealmOutline.Edge.new()
			wall.first = RealmSweep.Point.new(194, 86)
			wall.last = RealmSweep.Point.new(194, 164)
			if not _encounter._geometry.add_segment(&"late-screen", 0, wall, WorldExploration.SEALED_BLOCKER, false):
				_finish(false)
				return
	super._physics_process(delta)


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if (hit.owner != _caster or hit.family != TETHER or hit.target not in [TARGET, ENDPOINT] or hit.eliminated):
			return false
		_hits.append([hit.at, hit.target])
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var hp := {}
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id in [TARGET, ENDPOINT]:
			hp[String(fighter.id)] = fighter.hp.native_at_scale(0)
	var echoes: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == ArcaneTether.ECHO_CUE:
			echoes.append([cue.position.x, cue.position.y, cue.heading.x, cue.heading.y, cue.reach, cue.radius])
	_observations.append([tick, hp, view.tethers.size(), echoes])
	return true


func _host_verdict() -> bool:
	var clear := _arm == "clear"
	var hp := 64 if clear else 84
	return (_encounter.next_tick() == END_TICK + 1 and _observations.size() == END_TICK + 1
		and _hits.size() == (10 if clear else 4)
		and _encounter._kernel.actor_vitals(TARGET).hp.native_at_scale(0) == hp
		and _encounter._kernel.actor_vitals(ENDPOINT).hp.native_at_scale(0) == hp)


func _print_receipt(passed: bool) -> void:
	print("C08_TETHER_ECHO_PEER ", JSON.stringify({"passed": passed, "arm": _arm, "caster": _caster,
		"role": _role, "hits": _hits, "acks": _acks, "observations": _observations}))
