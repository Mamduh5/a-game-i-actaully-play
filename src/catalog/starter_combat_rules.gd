class_name StarterCombatRules
extends Resource

const CHRONOMANCER := &"H04"
const TIME_FRACTURE := &"H04.time_fracture"
const TEMPORAL_ECHO := &"H04.temporal_echo"
const THERMAL_SHOCK := &"RP10.thermal_shock"
const CONDUCTIVE_RIME := &"RP07.conductive_rime"
const FLASHFIRE := &"RP06.flashfire"
const BLOODFIRE := &"RP04.bloodfire"
const GLACIAL_IMPACT := &"RP09.glacial_impact"
const VITAL_EXCHANGE := &"P07"
const REPRISAL_PULSE := &"P12"
const LINGERING_ESSENCE := &"P16"
const SPATIAL_REACH := &"P15"
const OUTER_EDGE_PERCENT := 125

@export var fracture_reach: float = 180.0
@export var fracture_radius: float = 48.0
@export var fracture_duration: int = 90
@export var fracture_cooldown: int = 240
@export var echo_delay: int = 30
@export var echo_radius: float = 12.0
## Stable C01 tuning and source IDs. Running combatants keep detached values.

const UNDYING := &"H01"
const HARVEST := &"H01.life_harvest"
const SIPHON := &"H01.siphon_pulse"
const ACROBAT := &"H02"
const VAULT := &"H02.vault"
const CLOSE_CALL := &"H02.close_call"
const GRAVITY_WEAVER := &"H05"
const SINGULARITY := &"H05.singularity"
const ALCHEMIST := &"H08"
const CATALYTIC_REACTION := &"H08.catalytic_reaction"
const BLOODBOUND := &"H07"
const CRIMSON_OFFERING := &"H07.crimson_offering"
const CONDUCTOR := &"H03"
const HARMONIC_BURST := &"H03.harmonic_burst"

@export var revision: int = 1
@export var weapons: Array[StarterWeapon] = []
@export var harvest_per_kill: int = 2
@export var harvest_cap: int = 30
@export var siphon_radius: float = 90.0
@export var siphon_damage: int = 24
@export var siphon_ratio_percent: int = 75
@export var siphon_cap: int = 40
@export var siphon_lifetime: int = 240
@export var siphon_decay_interval: int = 12
@export var siphon_cooldown: int = 600
@export var vault_distance: float = 64.0
@export var vault_steps: int = 14
@export var vault_cooldown: int = 240
@export var close_call_margin: float = 8.0
@export var close_call_duration: int = 180
@export var close_call_basis_points: int = 2000
@export var gravity_force_scale: float = 1.3
@export var gravity_reach: float = 150.0
@export var gravity_radius: float = 64.0
@export var gravity_pull: float = 16.0
@export var gravity_push: float = 14.0
@export var gravity_damage: int = 22
@export var gravity_delay: int = 24
@export var gravity_cooldown: int = 420
@export var blood_pact_basis_points: int = 4000
@export var crimson_cost_basis_points: int = 2500
@export var crimson_cap_basis_points: int = 3000
@export var crimson_hp_for_cap: int = 30
@export var crimson_duration: int = 180
@export var crimson_cooldown: int = 360
@export var harmonic_reach: float = 96.0
@export var harmonic_damage: int = 18
@export var harmonic_cooldown: int = 240
@export var resonance_cap: int = 5
@export var force_distance: float = 20.0
@export var vital_exchange_rank_one_basis_points: int = 1000
@export var vital_exchange_rank_two_basis_points: int = 1500
@export var vital_exchange_hit_limit: int = 12
@export var reprisal_rank_one_damage: int = 8
@export var reprisal_rank_two_damage: int = 12
@export var reprisal_radius: float = 48.0
@export var reprisal_cooldown: int = 60
@export var glacial_max_damage: int = 12
@export var glacial_full_strength: float = 400.0
@export var glacial_min_approach_distance: float = 0.015625
@export var cinder_transfer_basis_points: int = 5000
@export var lightning_reach: float = 64.0
@export var lightning_damage: int = 10
@export var flashfire_damage: int = 8
@export var flashfire_radius: float = 24.0
@export var conductive_rime_damage: int = 6
@export var bleed_damage: int = 3
@export var bleed_capacity: int = 3
@export var bleed_duration: int = 180
@export var bleed_period: int = 60
@export var burn_damage: int = 4
@export var burn_period: int = 60
@export var burn_duration: int = 180
@export var burn_growth_basis_points_per_tick: int = 125
@export var burn_cap_basis_points: int = 20000
@export var chill_basis_points: int = 3000
@export var chill_duration: int = 120
@export var catalytic_reaction_damage: int = 15
@export var thermal_shock_damage: int = 12
@export var bloodfire_damage: int = 5
@export var bloodfire_radius: float = 28.0
@export var bloodfire_period: int = 30
@export var bloodfire_duration: int = 90
@export var thermal_shock_cooldown_ticks: int = 120
@export var frozen_wounds_cap_basis_points: int = 3000
@export var rupture_per_stack: int = 6
@export var wake_radius: float = 5.0
@export var wake_period: int = 15
@export var wake_duration: int = 45
@export var wake_damage: int = 4


func is_valid_for(catalog: DefinitionCatalog) -> bool:
	if (catalog == null or not catalog.is_valid() or revision <= 0 or weapons.size() != 9
			or not is_finite(fracture_reach) or fracture_reach <= 0.0
			or not is_finite(fracture_radius) or fracture_radius <= 0.0
			or fracture_duration <= 0 or fracture_cooldown < fracture_duration
			or echo_delay <= 0 or not is_finite(echo_radius) or echo_radius <= 0.0
			or not is_finite(harmonic_reach) or harmonic_reach <= 0.0 or harmonic_damage <= 0 or harmonic_cooldown <= 0
			or not is_finite(vault_distance) or vault_distance <= 0.0 or vault_steps <= 0 or vault_cooldown < vault_steps
			or not is_finite(close_call_margin) or close_call_margin <= 0.0 or close_call_duration <= 0
			or close_call_basis_points <= 0 or close_call_basis_points > RunPreparation.BASIS_POINTS
			or not is_finite(gravity_force_scale) or gravity_force_scale < 1.0
			or not is_finite(gravity_reach) or gravity_reach <= 0.0 or not is_finite(gravity_radius) or gravity_radius <= 0.0
			or not is_finite(gravity_pull) or gravity_pull <= 0.0 or not is_finite(gravity_push) or gravity_push <= 0.0
			or not is_finite(gravity_pull * gravity_force_scale) or not is_finite(gravity_push * gravity_force_scale)
			or gravity_damage <= 0 or gravity_delay <= 0 or gravity_delay > RunAuthority.MAX_TICK - 10
			or gravity_cooldown < gravity_delay
			or blood_pact_basis_points <= 0 or blood_pact_basis_points > RunPreparation.BASIS_POINTS
			or crimson_cost_basis_points <= 0 or crimson_cost_basis_points >= RunPreparation.BASIS_POINTS
			or crimson_cap_basis_points <= 0 or crimson_cap_basis_points > RunPreparation.BASIS_POINTS
			or crimson_hp_for_cap <= 0 or crimson_duration <= 0 or crimson_cooldown < crimson_duration
			or not is_finite(force_distance) or force_distance <= 0.0
			or vital_exchange_rank_one_basis_points <= 0
			or vital_exchange_rank_two_basis_points < vital_exchange_rank_one_basis_points
			or vital_exchange_rank_two_basis_points > RunPreparation.BASIS_POINTS or vital_exchange_hit_limit <= 0
			or reprisal_rank_one_damage <= 0 or reprisal_rank_two_damage < reprisal_rank_one_damage
			or not is_finite(reprisal_radius) or reprisal_radius <= 0.0
			or reprisal_cooldown <= 0 or reprisal_cooldown > RunAuthority.MAX_TICK
			or glacial_max_damage <= 0 or not is_finite(glacial_full_strength) or glacial_full_strength <= 0.0
			or not is_finite(glacial_min_approach_distance) or glacial_min_approach_distance <= 0.0
			or cinder_transfer_basis_points <= 0 or cinder_transfer_basis_points >= RunPreparation.BASIS_POINTS
			or not is_finite(lightning_reach) or lightning_reach <= 0.0 or lightning_damage <= 0 or conductive_rime_damage <= 0
			or flashfire_damage <= 0 or not is_finite(flashfire_radius) or flashfire_radius <= 0.0
			or bleed_damage <= 0 or bleed_capacity <= 0 or bleed_period <= 0 or bleed_duration < bleed_period or rupture_per_stack <= 0
			or burn_damage <= 0 or burn_period <= 0 or burn_duration < burn_period
			or burn_growth_basis_points_per_tick < 0 or burn_cap_basis_points < RunPreparation.BASIS_POINTS
			or chill_basis_points <= 0 or chill_basis_points > RunPreparation.BASIS_POINTS or chill_duration <= 0
			or catalytic_reaction_damage <= 0 or thermal_shock_damage <= 0 or thermal_shock_cooldown_ticks <= 0
			or bloodfire_damage <= 0 or not is_finite(bloodfire_radius) or bloodfire_radius <= 0.0
			or bloodfire_period <= 0 or bloodfire_duration < bloodfire_period or bloodfire_duration > RunAuthority.MAX_TICK
			or thermal_shock_cooldown_ticks > RunAuthority.MAX_TICK
			or frozen_wounds_cap_basis_points <= 0 or frozen_wounds_cap_basis_points > RunPreparation.BASIS_POINTS
			or not is_finite(wake_radius) or wake_radius <= 0 or wake_period <= 0 or wake_duration < wake_period or wake_damage <= 0
			or resonance_cap <= 0 or harvest_per_kill <= 0 or harvest_cap < harvest_per_kill
			or not is_finite(siphon_radius) or siphon_radius <= 0.0 or siphon_damage <= 0
			or siphon_ratio_percent <= 0 or siphon_ratio_percent > 100 or siphon_cap <= 0
			or siphon_decay_interval <= 0 or siphon_lifetime <= siphon_decay_interval or siphon_cooldown <= 0):
		return false
	var hero := catalog.lookup(UNDYING)
	if hero == null or hero.kind != CatalogEntry.Kind.HERO or hero.eligibility != CatalogEntry.Eligibility.STARTER:
		return false
	var seen: Dictionary[StringName, bool] = {}
	for weapon: StarterWeapon in weapons:
		if weapon == null or seen.has(weapon.id) or not weapon.matches(catalog):
			return false
		seen[weapon.id] = true
	return true


func weapon_for(id: StringName) -> StarterWeapon:
	for weapon: StarterWeapon in weapons:
		if weapon.id == id:
			return weapon
	return null


func bleed_application(bonuses: Array[QuantityFormula.BonusCategory], frozen_wounds: bool = false,
		lingering_rank: int = 0) -> CombatBleedLedger.Application:
	var application := CombatBleedLedger.Application.new()
	application.offense = CombatAction.Component.new()
	application.offense.base = Quantity.from_count(bleed_damage)
	application.offense.categories = bonuses
	application.capacity = bleed_capacity
	application.duration = lingering_duration(bleed_duration, lingering_rank)
	application.period = bleed_period
	application.frozen_wounds_cap_basis_points = frozen_wounds_cap_basis_points if frozen_wounds else 0
	return application


func burn_application(bonuses: Array[QuantityFormula.BonusCategory], lingering_rank: int = 0) -> CombatBurn.Application:
	var application := CombatBurn.Application.new()
	application.offense = CombatAction.Component.new()
	application.offense.kind = CombatAction.Damage.MAGICAL
	application.offense.base = Quantity.from_count(burn_damage)
	application.offense.categories = bonuses
	application.duration = lingering_duration(burn_duration, lingering_rank)
	application.period = burn_period
	application.growth = Quantity.from_count(burn_growth_basis_points_per_tick, 4)
	application.cap = Quantity.from_count(burn_cap_basis_points, 4)
	return application


func chill_application(lingering_rank: int = 0) -> CombatChillLedger.Application:
	var application := CombatChillLedger.Application.new()
	application.basis_points = chill_basis_points
	application.duration = lingering_duration(chill_duration, lingering_rank)
	return application


## Scale the authored lifetime once when the compatible effect is committed.
static func lingering_duration(authored: int, rank: int) -> int:
	if rank <= 0 or authored <= 0 or authored > RunAuthority.MAX_TICK:
		return authored
	var quarters := 3 if rank >= 4 else mini(rank, 2)
	@warning_ignore("integer_division")
	var added: int = authored / 4 * quarters + (authored % 4) * quarters / 4
	return authored + mini(added, RunAuthority.MAX_TICK - authored)


static func expanded_distance(authored: float, rank: int) -> float:
	var steps := 3 if rank >= 4 else clampi(rank, 0, 2)
	return authored * (10 + steps) / 10.0 if steps > 0 else authored


func vital_exchange(rank: int) -> CombatAction.DamageRecovery:
	var result := CombatAction.DamageRecovery.new()
	result.id = VITAL_EXCHANGE
	var basis_points := vital_exchange_rank_one_basis_points if rank == 1 else vital_exchange_rank_two_basis_points
	result.rate = QuantityFraction.from_amount(Quantity.from_count(basis_points, 4))
	result.limit = Quantity.from_count(vital_exchange_hit_limit)
	result.amplification = QuantityFraction.from_amount(Quantity.from_count(1))
	return result


func prepare_hero(actor: CombatantState, preparation: RunPreparation) -> bool:
	if actor == null or preparation == null:
		return false
	if preparation.hero == UNDYING:
		var grant := _barrier(HARVEST, harvest_per_kill, 0, CombatAction.BarrierRule.ACCUMULATE)
		grant.cap = Quantity.from_count(harvest_cap)
		actor.barrier_on_elimination = grant
	return true


func siphon_conversion() -> CombatAction.BarrierConversion:
	var rule := CombatAction.BarrierConversion.new()
	rule.grant = _barrier(SIPHON, siphon_cap, siphon_lifetime, CombatAction.BarrierRule.STRONGEST)
	rule.rate = Quantity.from_count(siphon_ratio_percent, 2)
	return rule


static func _barrier(id: StringName, capacity: int, ticks: int,
		rule: CombatAction.BarrierRule) -> CombatAction.BarrierGrant:
	var grant := CombatAction.BarrierGrant.new()
	grant.id = id
	grant.mask = CombatAction.Damage.PHYSICAL | CombatAction.Damage.MAGICAL
	grant.capacity = Quantity.from_count(capacity)
	grant.duration_ticks = ticks
	grant.rule = rule
	return grant
