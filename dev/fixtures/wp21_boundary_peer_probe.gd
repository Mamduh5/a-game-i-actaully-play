extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Read the original personal area fact at the host and decode each guest view.

const REAR := &"rear"
const WALL_X := 130.0
const WALL_TOP := 70.0
const WALL_BOTTOM := 185.0

var _arm: String
var _weapon: StringName
var _body_hits: Array[Array] = []
var _discovery_facts: Array[Dictionary] = []
var _host_views: Array[Array] = []
var _rear_hp := -1


func _ready() -> void:
	super._ready()
	if _display != null and _arm.ends_with("screen"):
		var wall := Line2D.new()
		wall.width = 2.0
		wall.default_color = Color("#8da99f")
		wall.points = PackedVector2Array([Vector2(WALL_X, WALL_TOP), Vector2(WALL_X, WALL_BOTTOM)])
		_display.add_child(wall)


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_BOUNDARY_ARM")
	_caster = StringName(OS.get_environment("AGIP_BOUNDARY_CASTER"))
	_capture = OS.get_environment("AGIP_BOUNDARY_CAPTURE")
	_capture_name = "boundary"
	_motion_tick = 100
	_weapon = &"W03" if _arm == "staff-screen" else &"W01"
	_sample_ticks = [0, 1, 2, 25, 26, 61, 97, 101]
	_capture_ticks = [26] if _weapon == &"W03" else [2]
	return _arm in ["sword-open", "sword-screen", "staff-screen"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Beyond the Boundary · %s · %s caster" % [_arm, _caster]


func _weapon_for(seat: StringName) -> StringName:
	return _weapon if seat == _caster else &"W01"


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _start_for(seat: StringName) -> RealmSweep.Point:
	return RealmSweep.Point.new(70, 128) if seat == _caster else RealmSweep.Point.new(70, 225)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 70, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(100)
	if _arm.ends_with("screen"):
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(WALL_X, WALL_TOP)
		wall.last = RealmSweep.Point.new(WALL_X, WALL_BOTTOM)
		if not _encounter._geometry.add_segment(&"screen", 0, wall, WorldExploration.SEALED_BLOCKER, true):
			return false
	return (_encounter.place_enemy(&"front", enemy, RealmSweep.Point.new(105, 128))
		and _encounter.place_enemy(&"left", enemy, RealmSweep.Point.new(119, 114))
		and _encounter.place_enemy(REAR, enemy, RealmSweep.Point.new(142, 133)))


func _collect_combat() -> bool:
	for row: Dictionary in _encounter.closed_result()["outcomes"]:
		var fact: Variant = row.get("discovery")
		if fact is Dictionary and fact.get("discovery") == BeyondTheBoundary.DISCOVERY:
			_discovery_facts.append(fact)
		if row.get("damage", false):
			if row.get("owner") != _caster or row.get("family") != _weapon:
				return false
			_body_hits.append([row.at, row.target])
	return true


func _publish_sample(tick: int) -> bool:
	var host_view := _encounter.view_for(HOST)
	if host_view == null:
		return false
	_host_views.append(_sample(host_view, tick))
	return super._publish_sample(tick)


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	_observations.append(_sample(view, tick))
	return true


static func _sample(view: StarterEncounter.View, tick: int) -> Array:
	var health := {}
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.enemy:
			health[fighter.id] = fighter.hp.native_at_scale(0)
	return [tick, health]


func _host_verdict() -> bool:
	var last := int(_sample_ticks.back())
	var state := _encounter.movement_state(_caster, _baseline, last + 1)
	_rear_hp = _encounter._kernel.actor_vitals(REAR).hp.native_at_scale(0)
	var qualifies := _arm != "sword-screen"
	return (_encounter.next_tick() == last + 1 and _discovery_facts.size() == int(qualifies)
		and _body_hits.size() == (6 if qualifies else 4)
		and _observations.size() == _sample_ticks.size() and _host_views.size() == _sample_ticks.size()
		and state.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("WP21_BOUNDARY_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"hits": _body_hits, "facts": _discovery_facts, "rear_hp": _rear_hp, "acks": _acks,
		"observations": _observations, "host_view": _host_views}))
