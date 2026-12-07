class_name WildbornBites
extends RefCounted
## Authored Wildborn bite opponents and their first reward-bearing encounter.

const FANG_ZERO := &"wildborn/fangling/0"
const FANG_ONE := &"wildborn/fangling/1"
const RAZOR := &"wildborn/razorfang/0"
const PACK: Array[StringName] = [FANG_ZERO, FANG_ONE, RAZOR]
const FANG_XP := 75
const RAZOR_XP := 150


static func rules(elite: bool) -> WorldEnemy.Rules:
	var result := WorldEnemy.Rules.new()
	result.rank = WorldEnemy.Rank.ELITE if elite else WorldEnemy.Rank.ORDINARY
	result.faction = &"wildborn"
	result.foes = [WorldEnemy.PARTY, &"runebound", &"hollow_legion"]
	result.family = &"wildborn/double_bite" if elite else &"wildborn/bite"
	result.hp = Quantity.from_count(54 if elite else 22)
	result.damage = Quantity.from_count(10 if elite else 7)
	result.radius = 12.0 if elite else 9.0
	result.effective_mass = 0.95 if elite else 0.7
	result.displacement_resistance = 0.22 if elite else 0.1
	result.sight = 120.0
	result.stride = 0.9 if elite else 0.85
	result.attack_range = 31.0 if elite else 28.0
	result.attack_radius = 13.0 if elite else 11.0
	result.windup_ticks = 21 if elite else 19
	result.recovery_ticks = 55 if elite else 46
	result.bite_pursuit = true
	result.followup_windup_ticks = 16 if elite else 0
	result.ground_only = true
	return result


## The other ring exit gives the pack its own approach and avoids the existing
## opening fights and their progression alignment.
static func populate(encounter: StarterEncounter, core: RealmSweep.Point, common: int) -> bool:
	var size := WorldTopology.MODULE_SIZE
	var approach := approach_from(core)
	if approach == Vector2i.ZERO:
		return false
	var center := RealmSweep.Point.new(core.x + approach.x * size, core.y + approach.y * size)
	var flank := Vector2i(-approach.y, approach.x)
	var first := RealmSweep.Point.new(center.x - flank.x * 36.0, center.y - flank.y * 36.0)
	var second := RealmSweep.Point.new(center.x + flank.x * 36.0, center.y + flank.y * 36.0)
	var elite := RealmSweep.Point.new(center.x + approach.x * 46.0, center.y + approach.y * 46.0)
	return (encounter.place_enemy(FANG_ZERO, rules(false), first, common, FANG_XP)
		and encounter.place_enemy(FANG_ONE, rules(false), second, common, FANG_XP)
		and encounter.place_enemy(RAZOR, rules(true), elite, common, RAZOR_XP))


static func approach_from(core: RealmSweep.Point) -> Vector2i:
	var size := WorldTopology.MODULE_SIZE
	var cell := Vector2i(floori(core.x / size), floori(core.y / size))
	var index := WorldTopology.RING.find(cell)
	if index < 0:
		return Vector2i.ZERO
	return WorldTopology.RING[(index - 1 + WorldTopology.RING.size()) % WorldTopology.RING.size()] - cell
