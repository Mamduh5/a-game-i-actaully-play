class_name CombatConvergence
extends RefCounted
## Original P18 keeps its approved starter source families separate.

const ID := &"P18"
const WINDOW := 42
const COOLDOWN := 60

var _powers: RunRewardQueue
var _weapon: StringName


func _init(powers: RunRewardQueue, weapon: StringName) -> void:
	_powers = powers
	_weapon = weapon


func rank() -> int:
	return _powers.rank(ID) if _powers.active_form(ID) == ID else 0


func damage(rank_at_group_open: int) -> Quantity:
	return _powers.prepared_base_damage(12 if rank_at_group_open == 1 else 16)


func compatible(hit: CombatKernel.Hit) -> bool:
	if hit.parent != 0 or hit.stage != CombatAction.Stage.PRIMARY or not hit.dealt_hostile_damage():
		return false
	var slot := hit.origin.source_slot
	if hit.family == _weapon:
		return slot == 0
	match hit.family:
		SpinningBlade.ID: return slot == SpinningBlade.SLOT
		SketchFamiliar.FAMILY: return slot == 3
		RunicMines.FAMILY: return slot in [4, 5]
		SpectralLance.FAMILY: return slot == 6
		ArcaneTether.FAMILY: return slot == 7
		StarterCombatRules.SIPHON, StarterCombatRules.HARMONIC_BURST: return slot == 1
	return false
