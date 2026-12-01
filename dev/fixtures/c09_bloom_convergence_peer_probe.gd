extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## One paid Sword swing and its closed, recipient-scoped Bloom cascade.

const BLOOM := CombatDeathBloom.ID
const CONVERGENCE := CombatDeathBloom.CONVERGENCE
const SCREEN_TOP := Vector2(144, 106)
const SCREEN_BOTTOM := Vector2(144, 123)
const POSES := [Vector2(130, 110), Vector2(130, 146), Vector2(157, 128), Vector2(167, 128), Vector2(130, 128)]
const SAMPLE_TICKS := [0, 1, 2, 5, 10, 11, 13]
const ARMS := ["overlap", "screen", "rank-four", "triple", "convergent-kill"]

var _arm: String
var _eliminations: Array[Array] = []


func _ready() -> void:
	super._ready()
	if _display != null and _arm == "screen":
		var screen := Line2D.new()
		screen.width = 2.0
		screen.default_color = Color("#8da99f")
		screen.points = PackedVector2Array([SCREEN_TOP, SCREEN_BOTTOM])
		_display.add_child(screen)


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_BLOOM_ARM")
	_caster = StringName(OS.get_environment("AGIP_BLOOM_CASTER"))
	_capture = OS.get_environment("AGIP_BLOOM_CAPTURE")
	_capture_name = "bloom-peer"
	_rank = 4 if _arm == "rank-four" else 5
	_sample_ticks = SAMPLE_TICKS
	_capture_ticks = [5, 11]
	return _arm in ARMS and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Bloom Convergence · %s · %s caster" % [_arm, _caster]


func _prepared_power() -> StringName:
	return BLOOM


func _runes_for(_seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	return runes


func _start_for(seat: StringName) -> RealmSweep.Point:
	return RealmSweep.Point.new(70, 128) if seat == _caster else RealmSweep.Point.new(96, 226)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 70, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.radius = 4.0
	enemy.attack_radius = 4.0
	enemy.recovery_ticks = 60
	for index: int in (5 if _arm == "triple" else 4):
		var hp := 10
		if index in [2, 3]:
			hp = 40 if index == 2 and _arm == "convergent-kill" else 100
		enemy.hp = Quantity.from_count(hp)
		var at: Vector2 = POSES[index]
		if not _encounter.place_enemy(StringName("lane_%d" % index), enemy, RealmSweep.Point.new(at.x, at.y)):
			return false
	if _arm != "screen":
		return true
	var edge := RealmOutline.Edge.new()
	edge.first = RealmSweep.Point.new(SCREEN_TOP.x, SCREEN_TOP.y)
	edge.last = RealmSweep.Point.new(SCREEN_BOTTOM.x, SCREEN_BOTTOM.y)
	return _encounter._geometry.add_segment(&"bloom_cover", 0, edge, WorldExploration.SEALED_BLOCKER, true)


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster or hit.at != 1 or hit.family not in [&"W01", BLOOM]:
			return false
		if hit.eliminated:
			_eliminations.append([hit.at, hit.family, hit.target])
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var health := {}
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.enemy:
			health[String(fighter.id)] = fighter.hp.native_at_scale(0)
	var centers: Array[Array] = []
	var contacts: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		var ring := [cue.position.x, cue.position.y, cue.reach, cue.impact, cue.ends]
		if cue.id == BLOOM:
			centers.append(ring)
		elif cue.id == CONVERGENCE:
			contacts.append(ring)
	_observations.append([tick, health, centers, contacts])
	return true


func _host_verdict() -> bool:
	var last := int(SAMPLE_TICKS.back())
	var mover := _encounter.movement_state(_caster, _baseline, last + 1)
	return (_encounter.next_tick() == last + 1 and _observations.size() == SAMPLE_TICKS.size()
		and mover.position.x == 70.0 and mover.position.y == 128.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("C09_BLOOM_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"rank": _rank, "eliminations": _eliminations, "acks": _acks, "observations": _observations}))
