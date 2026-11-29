class_name SwordEchoStrike
extends RefCounted
## The instant Sword sweep settles all its direct contacts in a single group.

var action: CombatAction
var center: RealmSweep.Point
var heading: RealmSweep.Point
var parent_tick: int
var due: int
var rank: int


static func capture(parent: CombatAction, tick: int, from: RealmSweep.Point, aim: RealmSweep.Point,
		power_rank: int) -> SwordEchoStrike:
	var echo := SwordEchoStrike.new()
	echo.parent_tick = tick
	echo.due = tick + StarterCombat.ECHO_DELAY
	echo.rank = power_rank
	echo.center = PlayerControlState.copy_point(from)
	echo.heading = PlayerControlState.copy_point(aim)
	# Keep the physical source and pre-mitigation inputs. The original owns its rune applications.
	echo.action = CombatAction.new()
	echo.action.source = parent.source
	echo.action.source_life = parent.source_life
	echo.action.family = parent.family
	echo.action.origin = parent.origin.copy()
	echo.action.origin.source_slot = StarterCombat.ECHO_SLOT
	echo.action.activation_costs = parent.activation_costs.duplicate()
	for original: CombatAction.Component in parent.components:
		echo.action.components.append(original.copy())
	return echo


func qualify(group: CombatKernel.WaveResult) -> bool:
	var struck: Dictionary[StringName, bool] = {}
	for hit: CombatKernel.Hit in group.hits:
		if (hit.family == action.family and hit.source == action.source and hit.source_life == action.source_life
				and hit.parent == 0 and hit.origin.source_slot == 0 and hit.origin.activation == parent_tick
				and hit.origin.owner == action.origin.owner and hit.dealt_hostile_damage()):
			struck[hit.target] = true
	if struck.is_empty():
		return false
	var percent := 50 if rank == 1 else (55 if rank < 4 else 60)
	if rank >= 3:
		percent += 5 * mini(struck.size(), 3)
	var fraction := Quantity.from_count(percent, 2)
	for component: CombatAction.Component in action.components:
		component.base = component.base.multiply(fraction)
	return true
