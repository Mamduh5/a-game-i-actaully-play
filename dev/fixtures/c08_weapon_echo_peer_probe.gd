extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Compare an integrated main-weapon Echo with the same paid weapon alone.

const END_TICK := 90
const FAR := &"far"
const WEAPON_CUES := {
	&"W01": [StarterCombat.ECHO_SWORD],
	&"W02": [StarterCombat.ECHO_BOW],
	&"W03": [StarterCombat.ECHO_STAFF],
	&"W04": [StarterCombat.ECHO_THRUST],
	&"W05": [StarterCombat.ECHO_HAMMER, StarterCombat.ECHO_HAMMER_FRONT],
	&"W06": [StarterCombat.ECHO_THRUST],
	&"W07": [StarterCombat.ECHO_CHAKRAM],
	&"W08": [StarterCombat.ECHO_WHIP],
	&"W09": [StarterCombat.ECHO_BEAM],
}

var _weapon: StringName
var _target_positions: Dictionary[StringName, float] = {}
var _contacts: Array[Array] = []


func _configure_case() -> bool:
	var rank := OS.get_environment("AGIP_WEAPON_ECHO_RANK")
	_rank = rank.to_int()
	_weapon = StringName(OS.get_environment("AGIP_WEAPON_ECHO_WEAPON"))
	_caster = StringName(OS.get_environment("AGIP_WEAPON_ECHO_CASTER"))
	_capture = OS.get_environment("AGIP_WEAPON_ECHO_CAPTURE")
	_sample_ticks = range(END_TICK + 1)
	_capture_ticks = []
	_capture_name = "weapon-echo"
	if not (WEAPON_CUES.has(_weapon) and rank in ["0", "1"] and _caster in [HOST, GUEST]):
		return false
	var first_x := 120.0
	match _weapon:
		&"W02": first_x = 123.0
		&"W06": first_x = 100.0
		&"W08": first_x = 150.0
	_target_positions[TARGET] = first_x
	match _weapon:
		&"W04", &"W09": _target_positions[FAR] = 156.0
		&"W05": _target_positions[FAR] = 176.0
		&"W08": _target_positions[FAR] = 184.0
	return true


func _case_title() -> String:
	return "Echo Strike / %s / %s caster / rank %d" % [_weapon, _caster, _rank]


func _reward_power() -> StringName:
	return StarterCombat.ECHO_STRIKE


func _fixture_unlocks(hero: StringName, power: StringName) -> Dictionary[StringName, bool]:
	var unlocked := super._fixture_unlocks(hero, power)
	unlocked[_weapon] = true
	return unlocked


func _weapon_for(seat: StringName) -> StringName:
	return _weapon if seat == _caster else &"W01"


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster:
		runes[0] = &"R01"
	return runes


func _start_for(seat: StringName) -> RealmSweep.Point:
	return RealmSweep.Point.new(70, 128) if seat == _caster else RealmSweep.Point.new(96, 226)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 70, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(400)
	enemy.radius = 10.0
	enemy.sight = 5.0
	enemy.attack_range = 5.0
	for target: StringName in _target_positions:
		if not _encounter.place_enemy(target, enemy, RealmSweep.Point.new(_target_positions[target], 128)):
			return false
	if _weapon == &"W07":
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(150, 100)
		wall.last = RealmSweep.Point.new(150, 165)
		return _encounter._geometry.add_segment(&"outward-turn", 0, wall, WorldExploration.SEALED_BLOCKER, true)
	return true


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if (hit.owner != _caster or not _target_positions.has(hit.target) or hit.eliminated
				or hit.family not in [_weapon, &"R01.bleed"]):
			return false
		_contacts.append([hit.at, hit.family, hit.target, hit.get("stage", ""), hit.pushed])
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var hp := {}
	var poses := {}
	for fighter: StarterEncounter.Fighter in view.others:
		if _target_positions.has(fighter.id):
			var rounded := Quantity.round_ratio(fighter.hp, Quantity.from_count(1), 2)
			hp[String(fighter.id)] = rounded.native_at_scale(2)
			poses[String(fighter.id)] = [snappedf(fighter.at.x, 0.001), snappedf(fighter.at.y, 0.001)]
	var ids: Array = WEAPON_CUES[_weapon]
	var echoes: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id not in ids:
			continue
		var heading := [] if cue.heading == null else [snappedf(cue.heading.x, 0.000001), snappedf(cue.heading.y, 0.000001)]
		echoes.append([cue.id, snappedf(cue.position.x, 0.001), snappedf(cue.position.y, 0.001),
			heading, snappedf(cue.reach, 0.001), snappedf(cue.radius, 0.001), cue.impact, cue.ends])
	if _capture_ticks.is_empty() and not echoes.is_empty():
		_capture_ticks.append(tick)
	_observations.append([tick, hp, echoes, poses])
	return hp.size() == _target_positions.size()


func _host_verdict() -> bool:
	return (_encounter.next_tick() == END_TICK + 1 and _observations.size() == END_TICK + 1
		and not _contacts.is_empty() and _capture_ticks.size() == _rank)


func _print_receipt(passed: bool) -> void:
	print("C08_WEAPON_ECHO_PEER ", JSON.stringify({"passed": passed, "role": _role, "caster": _caster,
		"weapon": _weapon, "rank": _rank, "contacts": _contacts, "acks": _acks, "observations": _observations}))
