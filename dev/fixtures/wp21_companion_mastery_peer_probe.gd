extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Four original Familiar volleys observed through the authenticated guest view.

const OPPONENTS: Array[StringName] = [&"first", &"second", &"third", &"fourth"]
const SAMPLE_TICKS := [0, 1, 7, 8, 60, 61, 70, 71, 120, 121, 126, 133, 134, 194, 195, 196, 205, 206, 209]
const VOLLEY_SAMPLE := 126
const MOTION_TICK := 206

var _arm: String
var _finishes: Array[Array] = []
var _discoveries: Array[Dictionary] = []


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_MASTERY_ARM")
	_caster = StringName(OS.get_environment("AGIP_MASTERY_CASTER"))
	_capture = OS.get_environment("AGIP_MASTERY_CAPTURE")
	_capture_name = "mastery"
	_rank = 1 if _arm == "learned" else 0
	_sample_ticks = SAMPLE_TICKS
	_capture_ticks = [VOLLEY_SAMPLE]
	_motion_tick = MOTION_TICK
	return _arm in ["learned", "unlearned"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Companion Mastery · %s · %s caster" % [_arm, _caster]


func _prepared_power() -> StringName:
	return SketchFamiliar.FAMILY


func _runes_for(_seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	return runes


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 134)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(8)
	enemy.sight = 3.0
	enemy.attack_range = 3.0
	for i: int in OPPONENTS.size():
		if not _encounter.place_enemy(OPPONENTS[i], enemy, RealmSweep.Point.new(150.0 + 25.0 * i, 128)):
			return false
	return true


func _collect_combat() -> bool:
	var published := _encounter.next_tick() - 1
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if (hit.family != SketchFamiliar.FAMILY or not hit.eliminated
				or hit.owner != _caster or hit.target not in OPPONENTS):
			return false
		_finishes.append([hit.target, hit.at, published])
		if hit.has("discovery"):
			_discoveries.append(hit.discovery)
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var owner: StarterEncounter.Fighter = view.player if view.player.id == _caster else null
	var remaining: Array[String] = []
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == _caster:
			owner = fighter
		if fighter.enemy:
			if fighter.id not in OPPONENTS or fighter.hp.native_at_scale(0) != 8:
				return false
			remaining.append(String(fighter.id))
	if owner == null:
		return false
	remaining.sort()
	_observations.append([tick, [owner.at.x, snappedf(owner.at.y, 0.001)], remaining, view.darts.size()])
	return true


func _host_verdict() -> bool:
	var final_tick := int(SAMPLE_TICKS.back())
	var mover := _encounter.movement_state(_caster, _baseline, final_tick + 1)
	return (_encounter.next_tick() == final_tick + 1 and _observations.size() == SAMPLE_TICKS.size()
		and _encounter.enemies_defeated(OPPONENTS) == (_rank == 1)
		and mover.position.x == 62.0 and mover.position.y == 134.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("WP21_MASTERY_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"finishes": _finishes, "facts": _discoveries, "acks": _acks, "observations": _observations}))
