class_name WildbornPounces
extends RefCounted
## Authored Wildborn pouncers and their reward-bearing approach.

const PROWLER := &"wildborn/prowler/0"
const DREADSTALKER := &"wildborn/dreadstalker/0"
const PAIR: Array[StringName] = [PROWLER, DREADSTALKER]
const PROWLER_XP := 110
const DREADSTALKER_XP := 170


static func rules(elite: bool) -> WorldEnemy.Rules:
	var result := WorldEnemy.Rules.new()
	result.rank = WorldEnemy.Rank.ELITE if elite else WorldEnemy.Rank.ORDINARY
	result.faction = &"wildborn"
	result.foes = [WorldEnemy.PARTY, &"runebound", &"hollow_legion"]
	result.family = &"wildborn/intercepting_pounce" if elite else &"wildborn/stalking_pounce"
	result.hp = Quantity.from_count(72 if elite else 48)
	result.damage = Quantity.from_count(13 if elite else 9)
	result.radius = 14.0 if elite else 12.0
	result.effective_mass = 1.15 if elite else 1.0
	result.displacement_resistance = 0.30 if elite else 0.22
	result.sight = 164.0 if elite else 150.0
	result.stride = 1.35 if elite else 1.25
	result.attack_range = 82.0 if elite else 76.0
	result.attack_radius = result.radius
	result.windup_ticks = 32 if elite else 27
	result.recovery_ticks = 70 if elite else 62
	result.ground_only = true
	result.pounce_reach = 106.0 if elite else 95.0
	result.pounce_stride = 12.0 if elite else 10.0
	result.prediction_ticks = 16 if elite else 0
	return result


static func populate(encounter: StarterEncounter, core: RealmSweep.Point, common: int) -> bool:
	var approach := approach_from(core)
	if approach == Vector2i.ZERO:
		return false
	var flank := Vector2i(-approach.y, approach.x)
	var first := _pocket(core, approach, flank, -42.0, 74.0)
	var elite := _pocket(core, approach, flank, 44.0, -75.0)
	return (encounter.place_enemy(PROWLER, rules(false), first, common, PROWLER_XP)
		and encounter.place_enemy(DREADSTALKER, rules(true), elite, common, DREADSTALKER_XP))


static func _pocket(core: RealmSweep.Point, approach: Vector2i, flank: Vector2i,
		depth: float, lateral: float) -> RealmSweep.Point:
	var along := WorldTopology.MODULE_SIZE + depth
	return RealmSweep.Point.new(core.x + approach.x * along + flank.x * lateral,
		core.y + approach.y * along + flank.y * lateral)


static func approach_from(core: RealmSweep.Point) -> Vector2i:
	var size := WorldTopology.MODULE_SIZE
	var cell := Vector2i(floori(core.x / size), floori(core.y / size))
	var index := WorldTopology.RING.find(cell)
	if index < 0:
		return Vector2i.ZERO
	var prior := (index - 1 + WorldTopology.RING.size()) % WorldTopology.RING.size()
	return WorldTopology.RING[prior] - cell
