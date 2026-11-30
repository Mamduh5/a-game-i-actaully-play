extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Two recipient views of the same certified Sword and Force impact.

const BURST := CombatCollisionBurst.ID
const WALL_X := 139.0
const WALL_TOP := 100.0
const WALL_BOTTOM := 156.0
const SAMPLE_TICKS := [0, 1, 60, 61, 62, 70, 71, 73]

var _arm: String
var _reactions: Array[Array] = []
var _host_samples: Array[Array] = []


func _ready() -> void:
	super._ready()
	if _display != null:
		var wall := Line2D.new()
		wall.width = 2.0
		wall.default_color = Color("#8da99f")
		wall.points = PackedVector2Array([Vector2(WALL_X, WALL_TOP), Vector2(WALL_X, WALL_BOTTOM)])
		_display.add_child(wall)


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_COLLISION_ARM")
	_caster = StringName(OS.get_environment("AGIP_COLLISION_CASTER"))
	_capture = OS.get_environment("AGIP_COLLISION_CAPTURE")
	_capture_name = "collision"
	_rank = 0 if _arm == "unearned" else 5
	_motion_tick = 62
	_sample_ticks = SAMPLE_TICKS
	_capture_ticks = [61]
	return _arm in ["shared", "opposed", "unearned"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Collision Burst · %s · %s caster" % [_arm, _caster]


func _prepared_power() -> StringName:
	return BURST


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster:
		runes[0] = &"R03"
	return runes


func _start_for(seat: StringName) -> RealmSweep.Point:
	if seat == _caster:
		return RealmSweep.Point.new(70, 128)
	return RealmSweep.Point.new(180, 128) if _arm == "opposed" else RealmSweep.Point.new(82, 220)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 70, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(WALL_X, WALL_TOP)
	wall.last = RealmSweep.Point.new(WALL_X, WALL_BOTTOM)
	enemy.hp = Quantity.from_count(100)
	return (_encounter._geometry.add_segment(&"fixture-wall", 0, wall, WorldExploration.SEALED_BLOCKER, true)
		and _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(100, 128)))


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster or hit.target != TARGET or hit.eliminated:
			return false
		match hit.family:
			&"W01": _strikes.append(hit.at)
			BURST: _reactions.append([hit.at, hit.owner, hit.target])
			_: return false
	return true


func _publish_sample(tick: int) -> bool:
	var host_view := _encounter.view_for(HOST)
	if host_view == null:
		return false
	_host_samples.append(_sample(host_view, tick))
	return super._publish_sample(tick)


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	_observations.append(_sample(view, tick))
	return true


static func _sample(view: StarterEncounter.View, tick: int) -> Array:
	var target: Array = []
	var rings: Array[Array] = []
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == TARGET:
			target = [fighter.at.x, fighter.at.y, fighter.hp.native_at_scale(0)]
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == BURST:
			rings.append([cue.position.x, cue.position.y, cue.reach, cue.impact, cue.ends])
	return [tick, target, rings]


func _host_verdict() -> bool:
	var last := int(_sample_ticks.back())
	var mover := _encounter.movement_state(_caster, _baseline, last + 1)
	return (_encounter.next_tick() == last + 1 and _strikes == [1, 61]
		and _reactions == ([] if _rank == 0 else [[61, _caster, TARGET]])
		and _observations.size() == _sample_ticks.size() and _host_samples.size() == _sample_ticks.size()
		and mover.position.x == 70.0 and mover.position.y == 128.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("C09_COLLISION_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"strikes": _strikes, "reactions": _reactions, "acks": _acks,
		"observations": _observations, "host_view": _host_samples}))
