extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Authenticate the caster's transition between two independent wall impacts.

const FIRST := &"first"
const SECOND := &"second"
const WALL_TOP := Vector2(140, 96)
const WALL_BOTTOM := Vector2(140, 242)
const SAMPLE_TICKS := [0, 1, 2, 45, 60, 61, 62, 120, 121, 125]
const ARMS := ["force", "no-force", "open", "resting", "braced"]

var _arm: String
var _contacts: Array[Array] = []
var _discoveries: Array[Dictionary] = []


func _ready() -> void:
	super._ready()
	if _display != null and _arm != "open":
		var wall := Line2D.new()
		wall.width = 2.0
		wall.default_color = Color("#8da99f")
		wall.points = PackedVector2Array([WALL_TOP, WALL_BOTTOM])
		_display.add_child(wall)


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_IMPACT_ARM")
	_caster = StringName(OS.get_environment("AGIP_IMPACT_CASTER"))
	_capture = OS.get_environment("AGIP_IMPACT_CAPTURE")
	_capture_name = "impact"
	_sample_ticks = SAMPLE_TICKS
	_capture_ticks = [61]
	return _arm in ARMS and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Geometry of Impact · %s · %s caster" % [_arm, _caster]


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster and _arm != "no-force":
		runes[0] = &"R03"
	return runes


func _start_for(seat: StringName) -> RealmSweep.Point:
	return RealmSweep.Point.new(62, 128 if seat == _caster else 35)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 215)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(300)
	enemy.sight = 4.0
	enemy.attack_range = 4.0
	enemy.displacement_resistance = 1.0 if _arm == "braced" else 0.0
	var x := 132.0 if _arm == "resting" else 119.0
	if (not _encounter.place_enemy(FIRST, enemy, RealmSweep.Point.new(x, 128))
			or not _encounter.place_enemy(SECOND, enemy, RealmSweep.Point.new(x, 215))):
		return false
	if _arm == "open":
		return true
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(WALL_TOP.x, WALL_TOP.y)
	wall.last = RealmSweep.Point.new(WALL_BOTTOM.x, WALL_BOTTOM.y)
	return _encounter._geometry.add_segment(&"impact-wall", 0, wall, WorldExploration.SEALED_BLOCKER, true)


func _collect_combat() -> bool:
	var tick := _encounter.next_tick() - 1
	for row: Dictionary in _encounter.closed_result()["outcomes"]:
		var fact: Variant = row.get("discovery")
		if fact is Dictionary and fact.get("discovery") == GeometryOfImpact.DISCOVERY:
			_discoveries.append(fact)
		if not row.get("damage", false):
			continue
		if row.owner != _caster or row.family != &"W01" or row.target not in [FIRST, SECOND] or row.eliminated:
			return false
		var at := _encounter._geometry.circle_center(row.target, 0)
		_contacts.append([tick, row.target, snappedf(at.x, 0.001), row.pushed])
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var targets := {}
	for actor: StarterEncounter.Fighter in view.others:
		if actor.id in [FIRST, SECOND]:
			targets[String(actor.id)] = [snappedf(actor.at.x, 0.001), actor.at.y, actor.hp.native_at_scale(0)]
	if targets.size() != 2:
		return false
	_observations.append([tick, targets])
	return true


func _host_verdict() -> bool:
	var last := int(SAMPLE_TICKS.back())
	var mover := _encounter.movement_state(_caster, _baseline, last + 1)
	return (_encounter.next_tick() == last + 1 and _observations.size() == SAMPLE_TICKS.size()
		and mover.position.x == 62.0 and mover.position.y == 215.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("WP21_IMPACT_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"contacts": _contacts, "facts": _discoveries, "acks": _acks, "observations": _observations}))
