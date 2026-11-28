class_name StarterWeapon
extends Resource
## Authored native delivery values for the available main weapons.

enum Delivery { CLEAVE, ARROW, SIGIL, THRUST, DAGGERS, BEAM, CHAKRAM, WHIP, HAMMER }

const WHIP_RETRACTION := &"W08.retraction"
const HAMMER_FRONT := &"W05.shockwave"

@export var id: StringName
@export var delivery: Delivery
@export var damage: int
@export var cooldown_ticks: int
@export var reach: float
@export var half_angle_degrees: float
@export var travel_per_tick: float
@export var delay_ticks: int
@export var area_radius: float
@export var thrust_width: float
@export var hand_offset: float
@export var beam_width: float
@export var beam_period: int
@export var beam_duration: int
@export var blade_radius: float
@export var blade_steps: int
@export var blade_limit: int
@export var return_turn_degrees: float
@export var retraction_distance: float
@export var wave_damage: int
@export var wave_radius: float
@export var wave_push: float


func matches(catalog: DefinitionCatalog) -> bool:
	var entry := catalog.lookup(id)
	if (entry == null or entry.kind != CatalogEntry.Kind.WEAPON or entry.source_family != id
			or damage <= 0 or cooldown_ticks <= 0 or not is_finite(reach) or reach <= 0.0):
		return false
	var unlocked := delivery in [Delivery.THRUST, Delivery.DAGGERS, Delivery.BEAM, Delivery.CHAKRAM, Delivery.WHIP, Delivery.HAMMER]
	var eligibility := CatalogEntry.Eligibility.OWNERSHIP if unlocked else CatalogEntry.Eligibility.STARTER
	if entry.eligibility != eligibility:
		return false
	match delivery:
		Delivery.CLEAVE: return id == &"W01" and half_angle_degrees > 0.0 and half_angle_degrees < 90.0
		Delivery.ARROW: return id == &"W02" and is_finite(travel_per_tick) and travel_per_tick > 0.0
		Delivery.SIGIL: return id == &"W03" and delay_ticks > 0 and is_finite(area_radius) and area_radius > 0.0
		Delivery.THRUST, Delivery.DAGGERS:
			if not is_finite(thrust_width) or thrust_width <= 0.0 or thrust_width >= reach:
				return false
			if delivery == Delivery.THRUST:
				return id == &"W04"
			return id == &"W06" and is_finite(hand_offset) and hand_offset > 0.0 and hand_offset < thrust_width * 0.5
		Delivery.BEAM:
			return (id == &"W09" and is_finite(beam_width) and beam_width > 0.0 and beam_width < reach
				and beam_period > 0 and beam_duration >= beam_period)
		Delivery.CHAKRAM:
			return (id == &"W07" and is_finite(travel_per_tick) and travel_per_tick > 0.0
				and is_finite(blade_radius) and blade_radius > 0.0 and blade_steps > 0 and blade_limit > 0
				and is_finite(return_turn_degrees) and return_turn_degrees > 0.0 and return_turn_degrees <= 180.0)
		Delivery.WHIP:
			return (id == &"W08" and half_angle_degrees > 0.0 and half_angle_degrees < 90.0
				and is_finite(retraction_distance) and retraction_distance > 0.0 and retraction_distance < reach)
		Delivery.HAMMER:
			return (id == &"W05" and delay_ticks > 0 and delay_ticks < cooldown_ticks
				and is_finite(area_radius) and area_radius > 0.0 and area_radius < reach
				and wave_damage > 0 and wave_damage < damage
				and is_finite(wave_radius) and wave_radius > area_radius
				and is_finite(travel_per_tick) and travel_per_tick > 0.0
				and wave_radius / travel_per_tick < cooldown_ticks - delay_ticks
				and is_finite(wave_push) and wave_push > 0.0)
	return false
