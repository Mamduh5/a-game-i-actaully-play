class_name WeaponEchoStrike
extends RefCounted
## Capture the paid attack. A closed hostile debit qualifies its copy.

const SLOT := 8
const DELAY := 24
const FIRST_MINE_COPY_SLOT := 14
const LANCE_COPY_SLOT := 16
const FAMILIAR_COPY_SLOT := 17
const ORBIT_COPY_SLOT := 19
const RICOCHET_COPY_SLOT := 20
const TETHER_COPY_SLOT := 21

var action: CombatAction
var commitment: String
var center: RealmSweep.Point
var heading: RealmSweep.Point
var reach: float
var width: float
var edge_reference: float
var edge_reference_width: float
var impact_radius: float
var wave_radius: float
var qualify_through: int
var due: int
var rank: int


static func capture(parent: CombatAction, from: RealmSweep.Point, aim: RealmSweep.Point,
		reach_at_launch: float, power_rank: int, last_possible_contact: int) -> WeaponEchoStrike:
	var echo := WeaponEchoStrike.new()
	echo.qualify_through = last_possible_contact
	echo.rank = power_rank
	echo.center = PlayerControlState.copy_point(from)
	if aim != null:
		echo.heading = PlayerControlState.copy_point(aim)
	echo.reach = reach_at_launch
	# Keep the paid source and pre-mitigation inputs. The original owns its rune applications.
	echo.action = CombatAction.new()
	echo.action.source = parent.source
	echo.action.source_life = parent.source_life
	echo.action.family = parent.family
	echo.action.outer_edge = parent.outer_edge
	echo.action.retraction_distance = parent.retraction_distance
	echo.action.ground_only = parent.ground_only
	echo.action.ascending_pierce = parent.ascending_pierce
	echo.action.origin = parent.origin.copy()
	match parent.family:
		RunicMines.FAMILY:
			echo.action.origin.source_slot = FIRST_MINE_COPY_SLOT + parent.origin.source_slot - RunicMines.FIRST_SLOT
		SpectralLance.FAMILY:
			echo.action.origin.source_slot = LANCE_COPY_SLOT
		SketchFamiliar.FAMILY:
			echo.action.origin.source_slot = FAMILIAR_COPY_SLOT
		SpinningBlade.ID:
			echo.action.origin.source_slot = ORBIT_COPY_SLOT
		RicochetShard.FAMILY:
			echo.action.origin.source_slot = RICOCHET_COPY_SLOT
		ArcaneTether.FAMILY:
			echo.action.origin.source_slot = TETHER_COPY_SLOT
		_:
			echo.action.origin.source_slot = SLOT
	echo.action.activation_costs = parent.activation_costs.duplicate()
	for original: CombatAction.Component in parent.components:
		echo.action.components.append(original.copy())
	echo.action.ricochet_damage = parent.ricochet_damage.duplicate()
	if parent.shockwave != null:
		echo.action.shockwave = CombatAction.Shockwave.new()
		echo.action.shockwave.base = parent.shockwave.base
		echo.action.shockwave.center = PlayerControlState.copy_point(parent.shockwave.center)
		echo.action.shockwave.distance = parent.shockwave.distance - parent.radial_distance
	return echo


static func is_copy(action: CombatAction) -> bool:
	return is_copy_origin(action.family, action.origin.source_slot)


static func is_copy_origin(family: StringName, slot: int) -> bool:
	if family == RunicMines.FAMILY:
		return slot == FIRST_MINE_COPY_SLOT or slot == FIRST_MINE_COPY_SLOT + 1
	if family == SpectralLance.FAMILY:
		return slot == LANCE_COPY_SLOT
	if family == SketchFamiliar.FAMILY:
		return slot == FAMILIAR_COPY_SLOT
	if family == SpinningBlade.ID:
		return slot == ORBIT_COPY_SLOT
	if family in [RicochetShard.FAMILY, RicochetShard.SPLINTER]:
		return slot == RICOCHET_COPY_SLOT
	if family == ArcaneTether.FAMILY:
		return slot == TETHER_COPY_SLOT
	return supports(family) and slot == SLOT


static func supports(weapon: StringName) -> bool:
	return weapon in [&"W01", &"W02", &"W03", &"W04", &"W05", &"W06", &"W07", &"W08", &"W09"]


static func is_parent_hit(hit: CombatKernel.Hit, copy: CombatAction) -> bool:
	if hit == null:
		return false
	var parent_slot := 0
	var matches_family := hit.family == copy.family
	match copy.family:
		RunicMines.FAMILY: parent_slot = RunicMines.FIRST_SLOT + copy.origin.source_slot - FIRST_MINE_COPY_SLOT
		SpectralLance.FAMILY: parent_slot = SpectralLance.SLOT
		SketchFamiliar.FAMILY: parent_slot = SketchFamiliar.SLOT
		SpinningBlade.ID: parent_slot = SpinningBlade.SLOT
		RicochetShard.FAMILY:
			parent_slot = RicochetShard.SLOT
			matches_family = matches_family or hit.family == RicochetShard.SPLINTER
		ArcaneTether.FAMILY: parent_slot = ArcaneTether.SLOT
	return (matches_family and hit.source == copy.source and hit.source_life == copy.source_life
		and hit.parent == 0 and hit.origin.source_slot == parent_slot and hit.origin.activation == copy.origin.activation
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
	due = group.due.tick + DELAY
	var percent := 50 if rank == 1 else (55 if rank < 4 else 60)
	if rank >= 3:
		percent += 5 * mini(struck.size(), 3)
	var fraction := Quantity.from_count(percent, 2)
	for component: CombatAction.Component in action.components:
		component.base = component.base.multiply(fraction)
	for phase: int in action.ricochet_damage.size():
		var damage := action.ricochet_damage[phase]
		if damage != null:
			action.ricochet_damage[phase] = damage.multiply(fraction)
	if action.shockwave != null:
		action.shockwave.base = action.shockwave.base.multiply(fraction)
	return parent
