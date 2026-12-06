extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Repeat a reflected Shard and its splinter in each authenticated caster role.

const SHARD := RicochetShard.FAMILY
const OFFSET := &"offset"
const LAUNCH := 9
const SCREEN_TICK := 32
const END_TICK := 68

var _arm: String
var _hits: Array[Array] = []


func _configure_case() -> bool:
	_caster = StringName(OS.get_environment("AGIP_SHARD_ECHO_CASTER"))
	_arm = OS.get_environment("AGIP_SHARD_ECHO_ARM")
	_capture = OS.get_environment("AGIP_SHARD_ECHO_CAPTURE")
	_capture_name = "echo-shard"
	_capture_ticks = [22, 53]
	_sample_ticks = range(END_TICK + 1)
	_rank = 1
	return _caster in [HOST, GUEST] and _arm in ["clear", "screen"]


func _case_title() -> String:
	return "Ricochet Shard Echo / %s / %s caster" % [_arm, _caster]


func _reward_power() -> StringName:
	return StarterCombat.ECHO_STRIKE


func _fill_caster_slots(slots: Array[StringName], power: StringName) -> void:
	super._fill_caster_slots(slots, power)
	slots[1] = SHARD


func _fixture_unlocks(hero: StringName, power: StringName) -> Dictionary[StringName, bool]:
	var unlocked := super._fixture_unlocks(hero, power)
	unlocked[SHARD] = true
	return unlocked


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(100)
	enemy.radius = 2
	return (_encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(170, 128))
		and _encounter.place_enemy(OFFSET, enemy, RealmSweep.Point.new(177, 118))
		and _add_wall(&"reflector", 208.0, true))


func _add_wall(id: StringName, x: float, fixed: bool) -> bool:
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(x, 86)
	wall.last = RealmSweep.Point.new(x, 164)
	return _encounter._geometry.add_segment(id, 0, wall, WorldExploration.SEALED_BLOCKER, fixed)


func _learn_shard(queue: RunRewardQueue, tick: int) -> bool:
	for _attempt: int in 20:
		if queue.rank(SHARD) == 5:
			return true
		var offer := queue.read_offer(queue.earn(tick))
		if offer == null or (offer.options.has(SHARD)
				and queue.select(offer.ordinal, SHARD) != RunRewardQueue.Selection.APPLIED):
			return false
	return queue.rank(SHARD) == 5


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion:
		var tick := _encounter.next_tick()
		if tick == LAUNCH and not _learn_shard(_encounter._seats[_caster].powers, tick):
			_finish(false)
			return
		if tick == SCREEN_TICK and _arm == "screen" and not _add_wall(&"late-screen", 126.0, false):
			_finish(false)
			return
	super._physics_process(delta)


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if (hit.owner != _caster or hit.family not in [SHARD, RicochetShard.SPLINTER]
				or hit.target not in [TARGET, OFFSET] or hit.eliminated):
			return false
		_hits.append([hit.at, hit.target, hit.family])
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var hp := {}
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id in [TARGET, OFFSET]:
			hp[String(fighter.id)] = fighter.hp.native_at_scale(2)
	var echoes: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id in [RicochetShard.ECHO_CUE, RicochetShard.ECHO_SPLINTER_CUE]:
			echoes.append([cue.id, snappedf(cue.position.x, 0.001), snappedf(cue.position.y, 0.001),
				snappedf(cue.heading.x, 0.000001), snappedf(cue.heading.y, 0.000001)])
	_observations.append([tick, hp, echoes])
	return true


func _host_verdict() -> bool:
	var clear := _arm == "clear"
	if _hits.size() != (6 if clear else 3):
		return false
	var echo_samples := _observations.filter(func(row: Array) -> bool: return not row[2].is_empty())
	return (_encounter.next_tick() == END_TICK + 1 and _observations.size() == END_TICK + 1
		and not echo_samples.is_empty() and echo_samples[0][0] == _hits[0][0] + WeaponEchoStrike.DELAY
		and _encounter._kernel.actor_vitals(TARGET).hp.native_at_scale(2) == (5200 if clear else 6800)
		and _encounter._kernel.actor_vitals(OFFSET).hp.native_at_scale(2) == (8950 if clear else 9300)
		and _observations.back()[2].is_empty())


func _print_receipt(passed: bool) -> void:
	print("C08_RICOCHET_ECHO_PEER ", JSON.stringify({"passed": passed, "arm": _arm, "caster": _caster,
		"role": _role, "hits": _hits, "acks": _acks, "observations": _observations}))
