extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Replay the duelist crossing and the caster's later eligible HP damage on two peers.

const RANKS := {"surge": 5, "above": 5, "rank-four": 4}
const VITAL := &"P07"
const DUELIST := &"duelist"
const STRIKE := &"fixture/duelist"
const BLEED := &"R01.bleed"

var _arm: String
var _wounds: Array[int] = []
var _caster_health := Label.new()


func _ready() -> void:
	super._ready()
	_caster_health.position = Vector2(330, 42)
	add_child(_caster_health)


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_RECOVERY_SURGE_ARM")
	_caster = StringName(OS.get_environment("AGIP_RECOVERY_SURGE_CASTER"))
	_capture = OS.get_environment("AGIP_RECOVERY_SURGE_CAPTURE")
	_capture_name = "recovery-surge"
	_capture_ticks = [7, 61]
	_sample_ticks = [0, 1, 7, 60, 61, 70]
	_rank = RANKS.get(_arm, 0)
	return _rank > 0 and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Recovery Surge · %s caster · rank %d" % [_caster, _rank]


func _reward_power() -> StringName:
	return VITAL


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster:
		runes[0] = &"R01"
	return runes


func _start_for(seat: StringName) -> RealmSweep.Point:
	return RealmSweep.Point.new(70, 128) if seat == _caster else RealmSweep.Point.new(96, 226)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.faction = &"duelists"
	enemy.foes = [WorldEnemy.PARTY]
	enemy.family = STRIKE
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(74 if _arm == "above" else 75)
	enemy.sight = 240.0
	enemy.attack_range = 45.0
	enemy.attack_radius = 12.0
	enemy.windup_ticks = 6
	enemy.recovery_ticks = 300
	return _encounter.place_enemy(DUELIST, enemy, RealmSweep.Point.new(100, 128))


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 71, 128)


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.eliminated:
			return false
		if hit.family == STRIKE and hit.owner == DUELIST and hit.target == _caster:
			_wounds.append(hit.at)
		elif hit.owner == _caster and hit.target == DUELIST and hit.family == &"W01":
			_strikes.append(hit.at)
		elif hit.owner == _caster and hit.target == DUELIST and hit.family == BLEED:
			_pulses.append(hit.at)
		else:
			return false
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var fighters: Dictionary[StringName, StarterEncounter.Fighter] = {view.player.id: view.player}
	for fighter: StarterEncounter.Fighter in view.others:
		fighters[fighter.id] = fighter
	if not fighters.has_all([HOST, GUEST, DUELIST]):
		return false
	var caster_hp: Variant = fighters[_caster].hp.native_at_scale(2)
	var teammate := HOST if _caster == GUEST else GUEST
	var teammate_hp: Variant = fighters[teammate].hp.native_at_scale(2)
	var enemy_hp: Variant = fighters[DUELIST].hp.native_at_scale(0)
	if not (caster_hp is int and teammate_hp is int and enemy_hp is int):
		return false
	if _display != null:
		_caster_health.text = "Caster HP %.2f · Teammate HP %.2f" % [caster_hp / 100.0, teammate_hp / 100.0]
	_observations.append([tick, caster_hp, teammate_hp, enemy_hp])
	return true


func _host_verdict() -> bool:
	var last := int(_sample_ticks.back())
	var mover := _encounter.movement_state(_caster, _baseline, last + 1)
	return (_encounter.next_tick() == last + 1 and _wounds == [7] and _strikes == [1, 61] and _pulses == [61]
		and _observations.size() == _sample_ticks.size() and mover.position.x == 71.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("C09_RECOVERY_SURGE_PEER ", JSON.stringify({"passed": passed, "role": _role, "caster": _caster,
		"arm": _arm, "rank": _rank, "wounds": _wounds, "strikes": _strikes, "bleeds": _pulses,
		"acks": _acks, "observations": _observations}))
