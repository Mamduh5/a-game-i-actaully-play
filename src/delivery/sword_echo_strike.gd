class_name SwordEchoStrike
extends RefCounted
## The instant Sword sweep settles all its direct contacts in a single group.

const SLOT := 8
const DELAY := 24

var action: CombatAction
var commitment: String
var center: RealmSweep.Point
var heading: RealmSweep.Point
var reach: float
var parent_tick: int
var due: int
var rank: int


static func capture(parent: CombatAction, tick: int, from: RealmSweep.Point, aim: RealmSweep.Point,
		sector_reach: float, power_rank: int) -> SwordEchoStrike:
	var echo := SwordEchoStrike.new()
	echo.parent_tick = tick
	echo.due = tick + DELAY
	echo.rank = power_rank
	echo.center = PlayerControlState.copy_point(from)
	echo.heading = PlayerControlState.copy_point(aim)
	echo.reach = sector_reach
	# Keep the physical source and pre-mitigation inputs. The original owns its rune applications.
	echo.action = CombatAction.new()
	echo.action.source = parent.source
	echo.action.source_life = parent.source_life
	echo.action.family = parent.family
	echo.action.outer_edge = parent.outer_edge
	echo.action.origin = parent.origin.copy()
	echo.action.origin.source_slot = SLOT
	echo.action.activation_costs = parent.activation_costs.duplicate()
	for original: CombatAction.Component in parent.components:
		echo.action.components.append(original.copy())
	return echo


static func is_copy(action: CombatAction) -> bool:
	return action.family == &"W01" and action.origin.source_slot == SLOT


static func is_parent_hit(hit: CombatKernel.Hit, copy: CombatAction) -> bool:
	return (hit != null and hit.family == copy.family and hit.source == copy.source and hit.source_life == copy.source_life
		and hit.parent == 0 and hit.origin.source_slot == 0 and hit.origin.activation == copy.origin.activation
		and hit.origin.owner == copy.origin.owner and hit.origin.provenance == copy.origin.provenance
		and hit.origin.committed_at.order_against(copy.origin.committed_at) == RealmCircleTime.Order.SAME
		and hit.dealt_hostile_damage())


func qualify(group: CombatKernel.WaveResult) -> CombatKernel.Hit:
	var parent: CombatKernel.Hit
	var struck: Dictionary[StringName, bool] = {}
	for hit: CombatKernel.Hit in group.hits:
		if is_parent_hit(hit, action):
			parent = hit
			struck[hit.target] = true
	if parent == null:
		return null
	var percent := 50 if rank == 1 else (55 if rank < 4 else 60)
	if rank >= 3:
		percent += 5 * mini(struck.size(), 3)
	var fraction := Quantity.from_count(percent, 2)
	for component: CombatAction.Component in action.components:
		component.base = component.base.multiply(fraction)
	return parent
