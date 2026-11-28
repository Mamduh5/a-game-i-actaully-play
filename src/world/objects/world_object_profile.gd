class_name WorldObjectProfile
extends Resource
## C24 tuning. Placed instances keep a detached profile for the run.

enum Kind {
	SUPPLY_CONTAINER, FRAGILE_BARRICADE, BRITTLE_PILLAR, VOLATILE_CRYSTAL,
	UNSTABLE_MACHINERY, SEALED_CACHE, LOOSE_CRATE, STONE_BOULDER,
	BROKEN_CONSTRUCT, BURIAL_SARCOPHAGUS, VOLATILE_VESSEL, FALLEN_PILLAR,
}

const ALL_DAMAGE := CombatAction.Damage.PHYSICAL | CombatAction.Damage.MAGICAL

@export var id: StringName
@export var display_name: String
@export var kind: Kind
@export var region: StringName
@export var radius: float = 10.0
@export var end_offset: float = 0.0
@export var durability: int = 10
@export_flags("Physical", "Magical") var damage_mask: int = ALL_DAMAGE
@export var mass: float = 0.0
@export var resistance: float = 1.0
@export var break_impact: float = 0.0

@export_group("Contents")
@export var contents: StringName
@export var contents_amount: int = 0

@export_group("Reaction")
@export var warning_ticks: int = 0
@export var effect_radius: float = 0.0
@export var effect_damage: int = 0
@export var effect_kind: CombatAction.Damage = CombatAction.Damage.PHYSICAL
@export var effect_push: float = 0.0


func is_valid() -> bool:
	if (id.is_empty() or display_name.is_empty() or kind not in Kind.values()
			or (not region.is_empty() and region not in WorldTopology.REGIONS)
			or not is_finite(radius) or radius <= 0.0 or durability <= 0
			or not is_finite(end_offset) or end_offset < 0.0 or end_offset >= radius * 2.0
			or (end_offset > 0.0) != (kind == Kind.FALLEN_PILLAR)
			or damage_mask <= 0 or (damage_mask & ALL_DAMAGE) != damage_mask
			or not is_finite(mass) or (mass > 0.0) != movable()
			or (not movable() and mass != 0.0)
			or not is_finite(resistance) or resistance < 0.0 or resistance > 1.0
			or (resistance < 1.0) != movable()
			or not is_finite(break_impact) or break_impact < 0.0
			or (break_impact > 0.0 and not movable())
			or contents_amount < 0 or (contents_amount == 0) != contents.is_empty()
			or (kind == Kind.SEALED_CACHE and contents.is_empty())):
		return false
	if (warning_ticks < 0 or effect_damage < 0
			or not is_finite(effect_radius) or effect_radius < 0.0
			or not is_finite(effect_push) or effect_push < 0.0
			or effect_kind not in CombatAction.Damage.values()):
		return false
	var has_effect := effect_damage > 0 or effect_push > 0.0
	if has_effect != (effect_radius > 0.0) or (warning_ticks > 0 and not has_effect):
		return false
	match kind:
		Kind.BRITTLE_PILLAR:
			return warning_ticks > 0 and effect_damage > 0 and effect_kind == CombatAction.Damage.PHYSICAL
		Kind.VOLATILE_CRYSTAL:
			return warning_ticks == 0 and effect_damage > 0 and effect_kind == CombatAction.Damage.MAGICAL
		Kind.UNSTABLE_MACHINERY:
			return warning_ticks > 0 and effect_damage > 0 and effect_push > 0.0
		Kind.VOLATILE_VESSEL:
			return break_impact > 0.0 and effect_damage > 0
	return true


func movable() -> bool:
	return kind >= Kind.LOOSE_CRATE and kind <= Kind.FALLEN_PILLAR


func accepts(damage_kind: CombatAction.Damage) -> bool:
	return damage_kind in CombatAction.Damage.values() and (damage_mask & damage_kind) != 0


func target_kind() -> PlayerTargeting.Kind:
	match kind:
		Kind.SUPPLY_CONTAINER: return PlayerTargeting.Kind.CONTAINER
		Kind.FRAGILE_BARRICADE: return PlayerTargeting.Kind.BARRICADE
		Kind.BRITTLE_PILLAR, Kind.LOOSE_CRATE, Kind.STONE_BOULDER, Kind.FALLEN_PILLAR: return PlayerTargeting.Kind.PILLAR
		Kind.VOLATILE_CRYSTAL, Kind.VOLATILE_VESSEL: return PlayerTargeting.Kind.CRYSTAL
		Kind.UNSTABLE_MACHINERY, Kind.BROKEN_CONSTRUCT: return PlayerTargeting.Kind.MACHINERY
		Kind.SEALED_CACHE: return PlayerTargeting.Kind.SEALED_CACHE
		Kind.BURIAL_SARCOPHAGUS: return PlayerTargeting.Kind.PILLAR
	return PlayerTargeting.Kind.PROTECTED
