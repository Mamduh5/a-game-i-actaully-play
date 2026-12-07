class_name CombatConvergence
extends RefCounted
## Original P18 keeps its approved starter source families separate.

const ID := &"P18"
const SHOCK := &"P18.convergent_shock"
const WINDOW := 42
const COOLDOWN := 60
const THIRD_WINDOW := 30
const SHOCK_RADIUS := 36.0
const BURST_DAMAGE := [0, 12, 16, 16, 20, 20]

var hostiles: int
var _powers: RunRewardQueue
var _weapon: StringName


func _init(powers: RunRewardQueue, weapon: StringName, hostile_mask: int) -> void:
	_powers = powers
	_weapon = weapon
	hostiles = hostile_mask


func rank() -> int:
	return _powers.rank(ID) if _powers.active_form(ID) == ID else 0


func damage(rank_at_group_open: int, third: bool = false) -> Quantity:
	return _powers.prepared_base_damage(30 if third else BURST_DAMAGE[rank_at_group_open])


func shock_damage(rank_at_group_open: int) -> Quantity:
	return _powers.prepared_base_damage(BURST_DAMAGE[rank_at_group_open] >> 1)


func compatible(hit: CombatKernel.Hit) -> bool:
	return is_original_source(hit, _weapon)


static func is_original_source(hit: CombatKernel.Hit, weapon: StringName) -> bool:
	if (hit.origin == null or hit.parent != 0 or hit.stage != CombatAction.Stage.PRIMARY
			or not hit.dealt_hostile_damage()):
		return false
	var slot := hit.origin.source_slot
	if hit.family == weapon:
		return slot == 0
	match hit.family:
		SpinningBlade.ID: return slot == SpinningBlade.SLOT
		SketchFamiliar.FAMILY: return slot == 3
		RunicMines.FAMILY: return slot in [4, 5]
		SpectralLance.FAMILY: return slot == 6
		RicochetShard.FAMILY: return slot == RicochetShard.SLOT
		ArcaneTether.FAMILY: return slot == 7
		StarterCombatRules.SIPHON, StarterCombatRules.HARMONIC_BURST: return slot == 1
	return false
