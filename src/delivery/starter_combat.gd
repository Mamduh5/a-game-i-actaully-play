class_name StarterCombat
extends RefCounted
## C01 loadout owner. Weapon and hero are chosen independently at preparation.

enum Attempt { COMMITTED, NO_TARGET, REJECTED, FAULT }

const WEAPON_COOLDOWN := &"main_weapon"
const GRAVITY_PULL_SLOT := 2
const ADAPTIVE_SWEEP_ANGLES := [-15.0, 15.0, -30.0, 30.0]
const ADAPTIVE_SIGIL_OFFSET := 12.0
const ADAPTIVE_HAMMER_OFFSET := 6.0

class Cue:
	var visibility_sample: RealmSweep.Point
	var radius: float
	var id: StringName
	var position: RealmSweep.Point
	var heading: RealmSweep.Point
	var reach: float
	var half_angle: float
	var impact: int
	var ends: int

const ECHO_STRIKE := &"P10"
const ECHO_SWORD := &"P10.sword"
const ECHO_BOW := &"P10.bow"
const ECHO_STAFF := &"P10.staff"
const ECHO_MINE := &"P10.mine"
const ECHO_THRUST := &"P10.thrust"
const ECHO_WHIP := &"P10.whip"
const ECHO_HAMMER := &"P10.hammer"
const ECHO_HAMMER_FRONT := &"P10.hammer_front"
const ECHO_CHAKRAM := &"P10.chakram"
const ECHO_BEAM := &"P10.beam"
const ECHO_SLOT := WeaponEchoStrike.SLOT
const ECHO_DELAY := WeaponEchoStrike.DELAY
const BLADE_BONUS_SLASH := &"P01.bonus_slash"
# Combat origins share a per-seat slot namespace across delivery families.
const BLADE_BONUS_SLOT := 18
const BLADE_BONUS_INTERVAL := 3
const BLADE_BONUS_DAMAGE_PERCENT := 50

class Arrow:
	var delivery: CombatDelivery
	var echo: bool
	var object_action: CombatAction
	var world_step: WorldObjectField.ProjectileStep
	var position: RealmSweep.Point
	var heading: RealmSweep.Point
	var remaining: float
	var outer_edge: bool
	var reference_remaining: float

class Chakram:
	var flight: CombatReturningFlight
	var object_action: CombatAction
	var is_echo: bool
	var source_life: int
	var source_visit: int
	var reach: float
	var outer_edge: bool

class Sigil:
	var placed: int
	var delivery: CombatDelivery
	var object_action: CombatAction
	var cue: Cue
	var edge_reference: float

class CleaveContacts:
	var hits: Array[RealmGeometry.Contact] = []
	var objects: Array[RealmGeometry.Contact] = []

class Beam:
	var delivery: CombatDelivery
	var object_action: CombatAction
	var is_echo: bool
	var heading: RealmSweep.Point
	var reach: float
	var width: float
	var outer_edge: bool
	var source_life: int
	var source_visit: int
	var next_pulse: int
	var last_pulse: int
	var expires: int

class Hammer:
	var delivery: CombatDelivery
	var object_action: CombatAction
	var is_echo: bool
	var source_life: int
	var source_visit: int
	var aimed_object: StringName
	var origin: CombatOrigin
	var push_distance: float
	var reached_objects: Dictionary[StringName, bool] = {}
	var source: RealmSweep.Point
	var center: RealmSweep.Point
	var impact: int
	var impact_radius: float
	var wave_radius: float
	var outer_edge: bool
	var front_radius: float

class GravityField:
	var delivery: CombatDelivery
	var action: CombatAction
	var cue: Cue

var _rules: StarterCombatRules
var _weapon: StarterWeapon
var _damage_multiplier: Quantity
var _weapon_rate: Quantity
var _boosted_weapon_rate: Quantity
var _weapon_recovery: CombatCadenceProgress
var _weapon_rate_tick: int
var _left_dagger_next := true
var _formation_cooldown: int
var _boosted_through: int
var _offering_duration: int
var _pending_offering: String
var _crimson_bonus: Quantity
var _offering_fault: bool
var _hero: StringName
var _force_equipped: bool
var _lightning_equipped: bool
var _bleed_equipped: bool
var _flame_equipped: bool
var _frost_equipped: bool
var _kernel: CombatKernel
var _geometry: RealmGeometry
var _objects: WorldObjectField
var _actor: StringName
var _targets: int
var _hostiles: int
var _blockers: int
var _last_tick := -1
var _possible_echoes: Array[WeaponEchoStrike] = []
var _weapon_echoes: Array[WeaponEchoStrike] = []
var _arrows: Array[Arrow] = []
var _chakrams: Array[Chakram] = []
var _sigils: Array[Sigil] = []
var _beams: Array[Beam] = []
var _hammers: Array[Hammer] = []
var _fracture: Cue
var _gravity: GravityField
var _effects: Array[Cue] = []
var _resonance: int
var _linked_lives: Dictionary[StringName, int] = {}
var _last_observed_group: CombatInstant
var _rewards: RunRewardQueue
var _transmutation_cooldown: int
var _transmutation_resonance: bool
var _momentum: MomentumCharge
var _blade_counter_life: int
var _blade_counter: int
var _blade_bonus_tick: int
var _blade_bonus_heading: RealmSweep.Point

var resonance: int:
	get: return _resonance


static func create(rules: StarterCombatRules, catalog: DefinitionCatalog, preparation: RunPreparation,
		kernel: CombatKernel, geometry: RealmGeometry, actor: StringName, targets: int, hostiles: int,
		blockers: int, rewards: RunRewardQueue = null, objects: WorldObjectField = null,
		transmutation_resonance: bool = true) -> StarterCombat:
	if (rules == null or not rules.is_valid_for(catalog) or preparation == null
			or preparation.catalog_revision != catalog.revision or kernel == null or geometry == null
			or hostiles <= 0 or (hostiles & targets) != hostiles or blockers <= 0 or (blockers & targets) != 0
			or (rewards != null and rewards.bound_seat != actor)
			or (objects != null and not objects.uses_geometry(geometry))):
		return null
	var weapon := rules.weapon_for(preparation.weapon)
	var source := kernel.actor_snapshot(actor)
	if weapon == null or source == null or source.realm != geometry.realm_id or geometry.circle_center(actor, 0) == null:
		return null
	var result := StarterCombat.new()
	result._rules = rules.duplicate() as StarterCombatRules
	result._weapon = weapon.duplicate() as StarterWeapon
	result._rewards = rewards
	var damage_bonus := preparation.upgrade_basis_points(&"base_damage")
	if damage_bonus != 0:
		result._damage_multiplier = Quantity.from_count(RunPreparation.BASIS_POINTS + damage_bonus, 4)
	var frequency := preparation.upgrade_basis_points(&"automatic_attack_frequency")
	if preparation.hero in [StarterCombatRules.ACROBAT, StarterCombatRules.BLOODBOUND]:
		var rate := RunPreparation.BASIS_POINTS + frequency
		result._weapon_rate = Quantity.from_count(rate, 4)
		if preparation.hero == StarterCombatRules.ACROBAT:
			result._boosted_weapon_rate = Quantity.from_count(rate + rules.close_call_basis_points, 4)
	else:
		result._weapon.cooldown_ticks = RunPreparation.rate_period(weapon.cooldown_ticks, frequency)
	var recovery := preparation.upgrade_basis_points(&"manual_cooldown_recovery")
	result._formation_cooldown = RunPreparation.rate_period(LivingFormation.COOLDOWN, recovery)
	result._rules.siphon_cooldown = RunPreparation.rate_period(rules.siphon_cooldown, recovery)
	result._rules.vault_cooldown = RunPreparation.rate_period(rules.vault_cooldown, recovery)
	result._rules.gravity_cooldown = RunPreparation.rate_period(rules.gravity_cooldown, recovery)
	result._rules.crimson_cooldown = RunPreparation.rate_period(rules.crimson_cooldown, recovery)
	result._rules.harmonic_cooldown = RunPreparation.rate_period(rules.harmonic_cooldown, recovery)
	result._rules.fracture_cooldown = RunPreparation.rate_period(rules.fracture_cooldown, recovery)
	result._transmutation_cooldown = RunPreparation.rate_period(CombatTransmutation.COOLDOWN, recovery)
	result._transmutation_resonance = transmutation_resonance
	result._hero = preparation.hero
	if result._hero == StarterCombatRules.ALCHEMIST:
		var damage := Quantity.from_count(rules.catalytic_reaction_damage)
		if result._damage_multiplier != null:
			damage = damage.multiply(result._damage_multiplier)
		if not kernel.equip_catalytic_reaction(actor, damage):
			return null
	result._force_equipped = &"R03" in preparation.runes()
	result._lightning_equipped = &"R02" in preparation.runes()
	result._bleed_equipped = &"R01" in preparation.runes()
	result._flame_equipped = &"R04" in preparation.runes()
	result._frost_equipped = &"R05" in preparation.runes()
	if result._bleed_equipped and result._flame_equipped and not kernel.equip_bloodfire(actor, rules, hostiles, rewards):
		return null
	if (result._force_equipped and (result._flame_equipped or result._frost_equipped)
			and not kernel.equip_forced_creature_contacts(actor, hostiles)):
		return null
	if result._force_equipped and result._frost_equipped and not kernel.equip_glacial_impact(actor, rules):
		return null
	if (result._force_equipped and result._flame_equipped
			and not kernel.equip_cinder_transfer(actor, rules.cinder_transfer_basis_points)):
		return null
	result._kernel = kernel
	result._geometry = geometry
	result._objects = objects
	result._actor = actor
	result._targets = targets
	result._hostiles = hostiles
	result._blockers = blockers
	return result


func weapon_target_reach() -> float:
	var rank := _spatial_reach_rank()
	if _weapon.delivery == StarterWeapon.Delivery.HAMMER:
		return _weapon.reach - _weapon.area_radius + StarterCombatRules.expanded_distance(_weapon.area_radius, rank)
	if _weapon.delivery in [StarterWeapon.Delivery.CLEAVE, StarterWeapon.Delivery.THRUST,
			StarterWeapon.Delivery.DAGGERS, StarterWeapon.Delivery.WHIP, StarterWeapon.Delivery.BEAM,
			StarterWeapon.Delivery.ARROW, StarterWeapon.Delivery.CHAKRAM]:
		return StarterCombatRules.expanded_distance(_weapon.reach, rank)
	return _weapon.reach


func tracks_ground_charge() -> bool:
	return _momentum != null or (_rewards != null and _rewards.rank(MomentumCharge.ID) > 0)


func record_ground_step(tick: int, start: RealmSweep.Point, settled: RealmSweep.Point) -> bool:
	if _momentum == null:
		if _rewards == null or _rewards.rank(MomentumCharge.ID) == 0:
			return true
		_momentum = MomentumCharge.new(_actor, _rewards, _kernel, _geometry, _hostiles, _blockers)
	return _momentum.sample_walk(tick, start, settled)


func momentum_meter(tick: int) -> Cue:
	return _momentum.meter(tick) if _momentum != null else null


func try_weapon(tick: int, targeting: PlayerTargeting, candidates: Array[PlayerTargeting.Candidate],
		bonuses: Array[QuantityFormula.BonusCategory] = [], costs: Dictionary[StringName, Quantity] = {},
		peak_damage: Quantity = null) -> Attempt:
	if not _open_tick(tick) or targeting == null:
		return Attempt.REJECTED
	var source := _kernel.actor_snapshot(_actor)
	var start := _geometry.circle_center(_actor, 0)
	if source == null or not source.is_alive() or not source.accepts_new_actions or start == null:
		return Attempt.REJECTED
	if not _advance_weapon_rate(tick):
		return Attempt.FAULT
	if _weapon_recovery != null or not source.cooldown_ready(WEAPON_COOLDOWN, CombatInstant.at_tick(tick)):
		return Attempt.REJECTED
	if _weapon.delivery == StarterWeapon.Delivery.CHAKRAM and not _chakram_slot_open():
		return Attempt.REJECTED
	var reach := weapon_target_reach()
	var settled := _settled_candidates(candidates)
	var id := targeting.attack_target(start, reach, settled)
	if id.is_empty():
		return Attempt.NO_TARGET
	var aim := _geometry.circle_center(id, 0)
	if _weapon.delivery == StarterWeapon.Delivery.ARROW and _rewards != null:
		aim = Sharpsight.aim(start, aim, id, candidates, _weapon.travel_per_tick, reach,
			_rewards.rank(Sharpsight.ID))
	var heading := PlayerControlState.direction(start, aim, RealmSweep.Point.new(1.0, 0.0))
	var spatial_rank := _spatial_reach_rank()
	var base_width := _weapon.beam_width if _weapon.delivery == StarterWeapon.Delivery.BEAM else _weapon.thrust_width
	var width := StarterCombatRules.expanded_distance(base_width, spatial_rank)
	var known: Dictionary[StringName, bool] = {}
	if spatial_rank >= 3 and _weapon.delivery in [StarterWeapon.Delivery.CLEAVE, StarterWeapon.Delivery.SIGIL,
			StarterWeapon.Delivery.THRUST, StarterWeapon.Delivery.WHIP, StarterWeapon.Delivery.HAMMER,
			StarterWeapon.Delivery.BEAM, StarterWeapon.Delivery.CHAKRAM]:
		for candidate: PlayerTargeting.Candidate in settled:
			if (candidate.kind == PlayerTargeting.Kind.HOSTILE and (_weapon.delivery not in [StarterWeapon.Delivery.BEAM, StarterWeapon.Delivery.CHAKRAM]
					or not _living_target(candidate.id).prevents_hit)):
				known[candidate.id] = true
		if known.has(id):
			if _weapon.delivery == StarterWeapon.Delivery.SIGIL:
				aim = _adaptive_sigil_center(start, aim, heading, spatial_rank, id, known)
				heading = PlayerControlState.direction(start, aim, heading)
			elif _weapon.delivery != StarterWeapon.Delivery.HAMMER:
				heading = _adaptive_weapon_heading(start, heading, reach, width, id, known)
	var action := _action(source, tick, 0, _weapon.id, _weapon.damage, _weapon.cooldown_ticks, _weapon_damage_kind())
	action.outer_edge = spatial_rank == 5 and _weapon.id in CombatAction.SPATIAL_EDGE_FAMILIES
	if _weapon_rate != null:
		action.cooldown = &""
		action.cooldown_ticks = 0
	if _hero == StarterCombatRules.BLOODBOUND:
		var blood_pact := _blood_pact_bonus(source)
		if blood_pact == null:
			return Attempt.FAULT
		bonuses = bonuses.duplicate()
		var blood := QuantityFormula.BonusCategory.new()
		blood.values.append(blood_pact)
		if _crimson_bonus != null and tick <= _boosted_through:
			blood.values.append(_crimson_bonus)
		bonuses.append(blood)
	action.components[0].categories = bonuses.duplicate()
	BattleTempo.snapshot_peak_damage(action.components[0], peak_damage)
	action.activation_costs = costs
	if _hero == StarterCombatRules.CHRONOMANCER:
		action.echo_delay = _rules.echo_delay
		action.echo_radius = _rules.echo_radius
		action.echo_targets = _hostiles
	_apply_contact_statuses(action, action.components[0].categories)
	if _weapon.delivery == StarterWeapon.Delivery.WHIP:
		action.retraction_distance = _force_strength(_weapon.retraction_distance)
	_apply_contact_lightning(action, spatial_rank)
	if _force_equipped:
		_apply_contact_force_effects(action)
		var force := _force_strength(_rules.force_distance)
		if _weapon.delivery in [StarterWeapon.Delivery.ARROW, StarterWeapon.Delivery.THRUST,
				StarterWeapon.Delivery.DAGGERS, StarterWeapon.Delivery.BEAM, StarterWeapon.Delivery.CHAKRAM]:
			action.displacement = RealmSweep.Point.new(heading.x * force, heading.y * force)
		else:
			action.push_center = aim if _weapon.delivery == StarterWeapon.Delivery.SIGIL else start
			action.radial_distance = force
	var result: Attempt
	match _weapon.delivery:
		StarterWeapon.Delivery.CLEAVE, StarterWeapon.Delivery.WHIP: result = _cleave(action, tick, start, heading, reach)
		StarterWeapon.Delivery.ARROW: result = _launch_arrow(action, tick, start, heading, reach)
		StarterWeapon.Delivery.SIGIL: result = _place_sigil(action, tick, start, aim, id)
		StarterWeapon.Delivery.THRUST, StarterWeapon.Delivery.DAGGERS: result = _thrust(action, tick, start, heading, reach, width)
		StarterWeapon.Delivery.BEAM: result = _begin_beam(action, tick, start, heading, reach, width)
		StarterWeapon.Delivery.CHAKRAM: result = _launch_chakram(action, tick, start, heading, reach)
		StarterWeapon.Delivery.HAMMER: result = _begin_hammer(action, tick, start, aim, heading, id, spatial_rank, known)
	if result == Attempt.COMMITTED:
		_record_sword_blade_activation(source, tick, heading)
		if _rewards != null and _weapon.id in [&"W01", &"W02", &"W08"]:
			var rank := _rewards.rank(ECHO_STRIKE)
			var flight := ceili(reach / _weapon.travel_per_tick) if _weapon.id == &"W02" else 0
			if rank > 0 and tick <= RunAuthority.MAX_TICK - ECHO_DELAY - 9 - 2 * flight:
				_possible_echoes.append(WeaponEchoStrike.capture(action, start, heading, reach, rank, tick + flight))
		targeting.commit_attack_target(id)
		if _weapon_rate != null:
			_weapon_recovery = CombatCadenceProgress.create(_weapon.cooldown_ticks)
			_weapon_rate_tick = tick
		if _momentum != null and not _momentum.after_weapon(tick, source, start, heading):
			return Attempt.FAULT
	return result


func note_paid_blade_revolution(source: CombatantState, tick: int) -> void:
	_record_sword_blade_activation(source, tick)


func _record_sword_blade_activation(source: CombatantState, tick: int, heading: RealmSweep.Point = null) -> void:
	if _weapon.id != &"W01" or _rewards == null or _rewards.rank(SpinningBlade.ID) == 0:
		return
	if source.life != _blade_counter_life:
		_blade_counter_life = source.life
		_blade_counter = 0
		_blade_bonus_tick = 0
		_blade_bonus_heading = null
	_blade_counter += 1
	if _blade_counter == BLADE_BONUS_INTERVAL:
		_blade_counter = 0
		_blade_bonus_tick = tick
		_blade_bonus_heading = heading


func _advance_blade_bonus(tick: int, targeting: PlayerTargeting, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	if tick != _blade_bonus_tick:
		return true
	_blade_bonus_tick = 0
	var heading := _blade_bonus_heading
	_blade_bonus_heading = null
	var source := _kernel.actor_snapshot(_actor)
	if (source == null or source.life != _blade_counter_life or source.realm != _geometry.realm_id
			or not source.is_alive() or not source.accepts_new_actions):
		return true
	var center := _geometry.circle_center(_actor, 0)
	if center == null:
		return false
	if heading == null:
		var selector := targeting if targeting != null else PlayerTargeting.new()
		var hostiles := CombatDelivery.settled_known_hostiles(_kernel, _geometry, candidates)
		var target := selector.attack_target(center, _weapon.reach, hostiles)
		if target.is_empty():
			return true
		heading = PlayerControlState.direction(center, _geometry.circle_center(target, 0), RealmSweep.Point.new(1.0, 0.0))
	var action := _action(source, tick, BLADE_BONUS_SLOT, BLADE_BONUS_SLASH, _weapon.damage, 0,
		CombatAction.Damage.PHYSICAL)
	action.cooldown = &""
	action.components[0].base = action.components[0].base.multiply(Quantity.from_count(BLADE_BONUS_DAMAGE_PERCENT, 2))
	return _cleave(action, tick, center, heading, _weapon.reach) == Attempt.COMMITTED


func spinning_blade_action(source: CombatantState, tick: int, rank: int,
		prices: Dictionary[StringName, Quantity], peak_damage: Quantity = null, outer_edge: bool = false) -> CombatAction:
	var damage := 10 + (2 if rank >= 2 else 0) + (2 if rank >= 4 else 0)
	var action := _action(source, tick, SpinningBlade.SLOT, SpinningBlade.ID, damage, 0, CombatAction.Damage.PHYSICAL)
	action.cooldown = &""
	action.activation_costs = prices
	action.outer_edge = outer_edge
	BattleTempo.snapshot_peak_damage(action.components[0], peak_damage)
	_apply_contact_statuses(action, action.components[0].categories)
	_apply_contact_lightning(action, _spatial_reach_rank())
	if _force_equipped:
		_apply_contact_force_effects(action)
		# Each certified blade contact supplies its own direction at admission.
		action.displacement = RealmSweep.Point.new(_force_strength(_rules.force_distance), 0.0)
	return action


func _apply_contact_statuses(action: CombatAction, bonuses: Array[QuantityFormula.BonusCategory]) -> void:
	var lingering := _lingering_rank()
	if _bleed_equipped:
		action.bleed = _rules.bleed_application(bonuses, _frost_equipped, lingering)
		action.bleed.final_resonance = lingering == 5 and action.origin.source_slot == 0
	if _flame_equipped:
		action.burn = _rules.burn_application(bonuses, lingering)
		action.burn.final_resonance = lingering == 5 and action.origin.source_slot == 0
	if _frost_equipped:
		action.chill = _rules.chill_application(lingering)
		if _flame_equipped:
			action.thermal_shock_damage = _rules.thermal_shock_damage
			action.thermal_shock_cooldown_ticks = _rules.thermal_shock_cooldown_ticks


func _apply_contact_lightning(action: CombatAction, spatial_rank: int) -> void:
	if not _lightning_equipped:
		return
	action.lightning_reach = StarterCombatRules.expanded_distance(_rules.lightning_reach, spatial_rank)
	action.lightning_reference_reach = _rules.lightning_reach if spatial_rank == 5 else 0.0
	action.lightning_targets = _hostiles
	action.lightning_damage = Quantity.from_count(_rules.lightning_damage)
	if _flame_equipped:
		action.flashfire_damage = Quantity.from_count(_rules.flashfire_damage)
		action.flashfire_radius = _rules.flashfire_radius
	if _frost_equipped:
		action.conductive_rime_damage = Quantity.from_count(_rules.conductive_rime_damage)
	if _bleed_equipped:
		action.rupture_per_stack = _rules.rupture_per_stack


func _apply_contact_force_effects(action: CombatAction) -> void:
	action.storm_relay = _lightning_equipped
	if not _bleed_equipped:
		return
	var lingering := _lingering_rank()
	action.wake_targets = _hostiles
	action.wake_radius = _rules.wake_radius
	action.wake_period = _rules.wake_period
	action.wake_duration = StarterCombatRules.lingering_duration(_rules.wake_duration, lingering)
	action.wake_damage = _rules.wake_damage
	action.wake_final_resonance = lingering == 5


func _advance_weapon_echoes(tick: int, candidates: Array[PlayerTargeting.Candidate]) -> bool:
	var possible: Array[WeaponEchoStrike] = []
	for echo: WeaponEchoStrike in _possible_echoes:
		if echo.qualify_through >= tick:
			possible.append(echo)
	_possible_echoes = possible
	if _weapon_echoes.is_empty():
		return true
	var actor := _kernel.actor_vitals(_actor)
	var remaining: Array[WeaponEchoStrike] = []
	for echo: WeaponEchoStrike in _weapon_echoes:
		if actor == null or actor.life != echo.action.source_life or actor.realm != _geometry.realm_id:
			_kernel.discard_weapon_echo(echo.commitment)
			continue
		if echo.due > tick and compresses_at(_actor, _geometry.realm_id, tick, echo.center):
			echo.due -= 1
		if echo.due > tick:
			remaining.append(echo)
			continue
		if echo.action.family in [&"W03", RunicMines.FAMILY]:
			if _resolve_stationary_echo(echo, tick) == Attempt.FAULT:
				return false
			continue
		var aim_origin := echo.center
		if echo.action.family == &"W09":
			aim_origin = _geometry.circle_center(_actor, 0)
			if aim_origin == null:
				_kernel.discard_weapon_echo(echo.commitment)
				continue
		var heading := echo.heading
		var aim: RealmSweep.Point
		if echo.rank == 5:
			var exposed: Array[PlayerTargeting.Candidate] = []
			for candidate: PlayerTargeting.Candidate in _settled_candidates(candidates):
				if echo.action.family != &"W01" and candidate.kind != PlayerTargeting.Kind.HOSTILE:
					continue
				var sight := _blockers_between(aim_origin, candidate.position)
				if not _certified(sight):
					return false
				if sight.contacts.is_empty():
					exposed.append(candidate)
			var target := PlayerTargeting.new().attack_target(aim_origin, echo.reach, exposed)
			if not target.is_empty():
				aim = _geometry.circle_center(target, 0)
				heading = PlayerControlState.direction(aim_origin, aim, heading)
		var result: Attempt
		match echo.action.family:
			&"W02": result = _launch_arrow(echo.action, tick, echo.center, heading, echo.reach, echo.commitment)
			&"W04", &"W06": result = _thrust(echo.action, tick, echo.center, heading, echo.reach, echo.width, echo)
			&"W05": result = _release_hammer_echo(echo, tick, aim, heading, actor.realm_visit)
			&"W07": result = _launch_chakram(echo.action, tick, echo.center, heading, echo.reach, echo.commitment)
			&"W09": result = _begin_beam(echo.action, tick, aim_origin, heading, echo.reach, echo.width, echo)
			_: result = _cleave(echo.action, tick, echo.center, heading, echo.reach, echo.commitment)
		if result == Attempt.FAULT:
			return false
	_weapon_echoes = remaining
	return true


## Account for each interval at its active rate. Each new paid activation
## starts a fresh weapon cooldown after the previous one became eligible.
func _advance_weapon_rate(tick: int) -> bool:
	if _weapon_recovery == null or tick == _weapon_rate_tick:
		return true
	if tick < _weapon_rate_tick:
		return false
	var boosted := clampi(_boosted_through - _weapon_rate_tick, 0, tick - _weapon_rate_tick)
	var normal := tick - _weapon_rate_tick - boosted
	var cycles := _weapon_recovery.advance(boosted, _boosted_weapon_rate) if boosted > 0 else 0
	if cycles == 0 and normal > 0:
		cycles = _weapon_recovery.advance(normal, _weapon_rate)
	if cycles < 0:
		return false
	if cycles > 0:
		_weapon_recovery = null
	_weapon_rate_tick = tick
	return true


## Acrobat and Bloodbound use their own exact rate clock for the main weapon.
func advance_tempo(basis_points: int) -> bool:
	if _weapon_recovery == null:
		return true
	var cycles := _weapon_recovery.advance(1, Quantity.from_count(basis_points, 4))
	if cycles > 0:
		_weapon_recovery = null
	return cycles >= 0


func record_close_call(tick: int) -> bool:
	if (_hero != StarterCombatRules.ACROBAT or tick != _last_tick
			or tick >= RunAuthority.MAX_TICK or not _advance_weapon_rate(tick)):
		return false
	_boosted_through = tick + mini(_rules.close_call_duration, RunAuthority.MAX_TICK - tick)
	return true


func movement_multiplier(tick: int) -> float:
	var multiplier := 1.0
	if _hero == StarterCombatRules.ACROBAT and _boosted_through > 0 and tick <= _boosted_through:
		multiplier += float(_rules.close_call_basis_points) / RunPreparation.BASIS_POINTS
	return multiplier + (_momentum.movement_gain(tick) if _momentum != null else 0.0)


func _force_strength(authored: float) -> float:
	return authored * _rules.gravity_force_scale if _hero == StarterCombatRules.GRAVITY_WEAVER else authored


func _blood_pact_bonus(source: CombatantState) -> Quantity:
	var missing := source.max_hp.subtract(source.hp.amount)
	return _bounded_blood_bonus(missing, source.max_hp, _rules.blood_pact_basis_points)


static func _bounded_blood_bonus(amount: Quantity, cap_hp: Quantity, basis_points: int) -> Quantity:
	if amount == null:
		return null
	var cap := Quantity.from_count(basis_points, 4)
	if amount.compare(cap_hp) >= 0:
		return cap
	if amount.sign_value <= 0:
		return Quantity.from_count(0)
	var scaled := amount.multiply(cap)
	var bounds := Quantity.outward_ratio(scaled, cap_hp, 4) if scaled != null else []
	return bounds[0] if not bounds.is_empty() else null


func object_attack_candidates() -> Array[PlayerTargeting.Candidate]:
	return _objects.attack_candidates(_weapon_damage_kind()) if _weapon_strikes_objects() else []


func _weapon_strikes_objects() -> bool:
	return (_weapon.id in [&"W01", &"W02", &"W03", &"W04", &"W05", &"W06", &"W07", &"W08", &"W09"]
		and _objects != null and _objects.has_placements())


func _weapon_damage_kind() -> CombatAction.Damage:
	return (CombatAction.Damage.MAGICAL if _weapon.delivery in [StarterWeapon.Delivery.SIGIL, StarterWeapon.Delivery.BEAM]
		else CombatAction.Damage.PHYSICAL)


func _settled_candidates(candidates: Array[PlayerTargeting.Candidate]) -> Array[PlayerTargeting.Candidate]:
	var visible: Array[PlayerTargeting.Candidate] = []
	for entry: PlayerTargeting.Candidate in candidates:
		if entry == null or not entry.known or not entry.compatible:
			continue
		var target := _living_target(entry.id)
		if target == null:
			if (entry.kind != PlayerTargeting.Kind.HOSTILE and _weapon_strikes_objects()
					and _objects.can_target(entry.id, _weapon_damage_kind())):
				visible.append(entry)
			continue
		if _weapon.delivery == StarterWeapon.Delivery.HAMMER and (not target.ground_reachable or target.prevents_hit):
			continue
		var pose := _geometry.circle_center(entry.id, 0)
		if pose == null:
			continue
		var candidate := PlayerTargeting.Candidate.new()
		candidate.id = entry.id
		candidate.kind = entry.kind
		candidate.known = true
		candidate.compatible = true
		candidate.position = pose
		candidate.precision = entry.precision
		visible.append(candidate)
	return visible


## A deliberate manual activation can validly miss. Barrier conversion uses
## only the actual damage from this pulse, summed across its simultaneous hits.
func try_manual(tick: int, selected: RealmSweep.Point = null) -> Attempt:
	if not _open_tick(tick):
		return Attempt.REJECTED
	var source := _kernel.actor_snapshot(_actor)
	var center := _geometry.circle_center(_actor, 0)
	if source == null or not source.is_alive() or not source.accepts_new_actions or center == null:
		return Attempt.REJECTED
	if _hero == StarterCombatRules.CONDUCTOR:
		return _harmonic_burst(tick, source, center)
	if _hero == StarterCombatRules.CHRONOMANCER:
		return _place_fracture(tick, source, center, selected)
	if _hero == StarterCombatRules.GRAVITY_WEAVER:
		return _place_gravity(tick, source, center, selected)
	if _hero == StarterCombatRules.BLOODBOUND:
		return _offer_blood(tick, source)
	if _hero == StarterCombatRules.ALCHEMIST:
		return _place_transmutation(tick, source, center, selected)
	if (_hero != StarterCombatRules.UNDYING or tick > RunAuthority.MAX_TICK - _rules.siphon_lifetime
			or not source.cooldown_ready(StarterCombatRules.SIPHON, CombatInstant.at_tick(tick))):
		return Attempt.REJECTED
	var contacts := _geometry.certify_circle_snapshot(_geometry.realm_id, center, _rules.siphon_radius, _hostiles, _actor)
	if not _certified(contacts):
		return Attempt.FAULT
	var action := _action(source, tick, 1, StarterCombatRules.SIPHON, _rules.siphon_damage,
		_rules.siphon_cooldown, CombatAction.Damage.MAGICAL)
	action.converted_barrier = _rules.siphon_conversion()
	var result := _instant_delivery(action, tick, contacts.contacts)
	if result == Attempt.COMMITTED:
		_effects.append(_ring(StarterCombatRules.SIPHON, center, _rules.siphon_radius, tick, tick + 10))
	return result


func _lingering_rank() -> int:
	return _rewards.rank(StarterCombatRules.LINGERING_ESSENCE) if _rewards != null else 0


func _place_transmutation(tick: int, source: CombatantState, start: RealmSweep.Point, at: RealmSweep.Point) -> Attempt:
	var id := CombatTransmutation.ID
	var lingering := _lingering_rank()
	var duration := StarterCombatRules.lingering_duration(CombatTransmutation.LIFETIME, lingering)
	if (at == null or not is_finite(at.x) or not is_finite(at.y)
			or (at.x - start.x) ** 2 + (at.y - start.y) ** 2 > CombatTransmutation.REACH ** 2
			or tick > RunAuthority.MAX_TICK - maxi(duration, _transmutation_cooldown)
			or not source.cooldown_ready(id, CombatInstant.at_tick(tick)) or _kernel.has_transmutation(source.owner)):
		return Attempt.REJECTED
	var sight := _blockers_between(start, at)
	if not _certified(sight):
		return Attempt.FAULT
	if not sight.contacts.is_empty():
		return Attempt.REJECTED
	var action := _action(source, tick, 1, id, CombatTransmutation.ISOLATED_DAMAGE,
		_transmutation_cooldown, CombatAction.Damage.MAGICAL)
	var resonant := _transmutation_resonance and lingering == 5
	return Attempt.COMMITTED if _kernel.place_transmutation(action, at, _hostiles, duration, resonant) else Attempt.FAULT


func _spatial_reach_rank() -> int:
	return _rewards.rank(StarterCombatRules.SPATIAL_REACH) if _rewards != null else 0


func _offer_blood(tick: int, source: CombatantState) -> Attempt:
	var id := StarterCombatRules.CRIMSON_OFFERING
	var duration := StarterCombatRules.lingering_duration(_rules.crimson_duration, _lingering_rank())
	if (not _pending_offering.is_empty() or tick <= _boosted_through
			or tick > RunAuthority.MAX_TICK - maxi(duration, _rules.crimson_cooldown)
			or not source.cooldown_ready(id, CombatInstant.at_tick(tick))):
		return Attempt.REJECTED
	var action := _action(source, tick, 1, id, 0, _rules.crimson_cooldown, CombatAction.Damage.PHYSICAL)
	action.components.clear()
	action.hp_cost = source.max_hp.multiply(Quantity.from_count(_rules.crimson_cost_basis_points, 4))
	if action.hp_cost == null or action.hp_cost.sign_value <= 0:
		return Attempt.FAULT
	_pending_offering = _kernel.commit(action)
	if _pending_offering.is_empty():
		return Attempt.REJECTED
	_offering_duration = duration
	return Attempt.COMMITTED if _kernel.finish_delivery(_pending_offering) else Attempt.FAULT


func _observe_offering(group: CombatKernel.WaveResult) -> void:
	if _pending_offering.is_empty():
		return
	for paid: CombatKernel.ActivationReceipt in group.activations:
		if paid.source != _actor or paid.origin.occurrence_key() != _pending_offering:
			continue
		_pending_offering = ""
		if paid.outcome != CombatKernel.ActivationOutcome.PAID:
			return
		_crimson_bonus = _bounded_blood_bonus(paid.hp_paid, Quantity.from_count(_rules.crimson_hp_for_cap),
			_rules.crimson_cap_basis_points)
		if _crimson_bonus == null:
			_offering_fault = true
		elif _crimson_bonus.sign_value > 0:
			_boosted_weapon_rate = _weapon_rate.add(_crimson_bonus)
			_boosted_through = group.due.tick + _offering_duration
		return


func commit_formation(tick: int) -> bool:
	if _hero != LivingFormation.HERO or not _open_tick(tick):
		return false
	var source := _kernel.actor_snapshot(_actor)
	if (source == null or not source.is_alive() or not source.accepts_new_actions
			or not source.cooldown_ready(LivingFormation.ID, CombatInstant.at_tick(tick))):
		return false
	var action := _action(source, tick, 1, LivingFormation.ID, 0, _formation_cooldown, CombatAction.Damage.MAGICAL)
	return _instant_delivery(action, tick, []) == Attempt.COMMITTED


## The movement owner certifies the Vault route before paying this commitment.
func commit_vault(tick: int) -> Attempt:
	if _hero != StarterCombatRules.ACROBAT or not _open_tick(tick):
		return Attempt.REJECTED
	var source := _kernel.actor_snapshot(_actor)
	if source == null or not source.is_alive() or not source.accepts_new_actions:
		return Attempt.REJECTED
	var action := _action(source, tick, 1, StarterCombatRules.VAULT, 0, _rules.vault_cooldown, CombatAction.Damage.PHYSICAL)
	return _instant_delivery(action, tick, [])


func _place_gravity(tick: int, source: CombatantState, center: RealmSweep.Point, selected: RealmSweep.Point) -> Attempt:
	if (_gravity != null or selected == null or not is_finite(selected.x) or not is_finite(selected.y)
			or tick > RunAuthority.MAX_TICK - maxi(_rules.gravity_delay + 10, _rules.gravity_cooldown)
			or (selected.x - center.x) ** 2 + (selected.y - center.y) ** 2 > _rules.gravity_reach ** 2
			or not source.cooldown_ready(StarterCombatRules.SINGULARITY, CombatInstant.at_tick(tick))):
		return Attempt.REJECTED
	var clear := _blockers_between(center, selected)
	if not _certified(clear):
		return Attempt.FAULT
	if not clear.contacts.is_empty():
		return Attempt.REJECTED
	var victims := _gravity_contacts(selected)
	if victims == null:
		return Attempt.FAULT
	var reversal := _action(source, tick, 1, StarterCombatRules.SINGULARITY, _rules.gravity_damage,
		_rules.gravity_cooldown, CombatAction.Damage.MAGICAL)
	reversal.push_center = selected
	reversal.radial_distance = _force_strength(_rules.gravity_push)
	var waiting := CombatDelivery.activate(_kernel, reversal, _geometry.realm_id, 0, true)
	if waiting == null:
		return Attempt.REJECTED
	var pull := _action(source, tick, GRAVITY_PULL_SLOT, StarterCombatRules.SINGULARITY, 0,
		0, CombatAction.Damage.MAGICAL)
	pull.cooldown = &""
	pull.components.clear()
	pull.push_center = selected
	pull.radial_distance = _force_strength(_rules.gravity_pull)
	pull.radial_pull = true
	if (_instant_delivery(pull, tick, victims.contacts) != Attempt.COMMITTED
			or not _sample_gravity_objects(selected, pull, tick)):
		waiting.finish()
		return Attempt.FAULT
	_gravity = GravityField.new()
	_gravity.delivery = waiting
	_gravity.action = reversal
	var due := tick + _rules.gravity_delay
	_gravity.cue = _ring(StarterCombatRules.SINGULARITY, PlayerControlState.copy_point(selected),
		_rules.gravity_radius, due, due + 10)
	return Attempt.COMMITTED


func _gravity_contacts(center: RealmSweep.Point) -> RealmGeometry.SweepCandidates:
	var targets := _geometry.certify_circle_snapshot(_geometry.realm_id, center, _rules.gravity_radius, _hostiles, _actor)
	if not _certified(targets):
		return null
	var clear: Array[RealmGeometry.Contact] = []
	for contact: RealmGeometry.Contact in targets.contacts:
		var body := _geometry.circle_center(contact.entity, contact.shape)
		var proof := _blockers_between(center, body)
		if not _certified(proof):
			return null
		if proof.contacts.is_empty():
			clear.append(contact)
	targets.contacts = clear
	return targets


func _sample_gravity_objects(center: RealmSweep.Point, action: CombatAction, tick: int) -> bool:
	if _objects == null or not _objects.has_movable_placements():
		return true
	var contacts := _geometry.certify_circle_snapshot(_geometry.realm_id, center, _rules.gravity_radius,
		WorldExploration.BLOCKER, _actor)
	return _objects.sample_wave(center, contacts, tick, action.radial_distance, action.origin, {}, action.radial_pull)


func _place_fracture(tick: int, source: CombatantState, center: RealmSweep.Point, selected: RealmSweep.Point) -> Attempt:
	var duration := StarterCombatRules.lingering_duration(_rules.fracture_duration, _lingering_rank())
	if (selected == null or not is_finite(selected.x) or not is_finite(selected.y)
			or tick > RunAuthority.MAX_TICK - maxi(duration, _rules.fracture_cooldown)
			or (selected.x - center.x) ** 2 + (selected.y - center.y) ** 2 > _rules.fracture_reach ** 2
			or not source.cooldown_ready(StarterCombatRules.TIME_FRACTURE, CombatInstant.at_tick(tick))):
		return Attempt.REJECTED
	var path := _blockers_between(center, selected)
	if not _certified(path):
		return Attempt.FAULT
	if not path.contacts.is_empty():
		return Attempt.REJECTED
	var action := _action(source, tick, 1, StarterCombatRules.TIME_FRACTURE, 0,
		_rules.fracture_cooldown, CombatAction.Damage.MAGICAL)
	var result := _instant_delivery(action, tick, [])
	if result == Attempt.COMMITTED:
		_fracture = _ring(StarterCombatRules.TIME_FRACTURE, PlayerControlState.copy_point(selected),
			_rules.fracture_radius, tick, tick + duration)
		_effects.append(_fracture)
	return result


func compresses_at(owner: StringName, realm: StringName, tick: int, point: RealmSweep.Point) -> bool:
	return (_fracture != null and point != null and owner == _actor and realm == _geometry.realm_id
		and tick >= _fracture.impact and tick < _fracture.ends and (point.x - _fracture.position.x) ** 2
		+ (point.y - _fracture.position.y) ** 2 <= _fracture.reach ** 2)


func _harmonic_burst(tick: int, source: CombatantState, center: RealmSweep.Point) -> Attempt:
	if not source.cooldown_ready(StarterCombatRules.HARMONIC_BURST, CombatInstant.at_tick(tick)):
		return Attempt.REJECTED
	var nearby := _geometry.certify_circle_snapshot(_geometry.realm_id, center, _rules.harmonic_reach, _hostiles, _actor)
	if not _certified(nearby):
		return Attempt.FAULT
	var links: Array[RealmGeometry.Contact] = []
	var distances: Dictionary[StringName, float] = {}
	var reached: Dictionary[StringName, RealmGeometry.Contact] = {}
	for contact: RealmGeometry.Contact in nearby.contacts:
		var at := _geometry.circle_center(contact.entity, contact.shape)
		if at == null or _living_target(contact.entity) == null:
			continue
		var distance := (at.x - center.x) ** 2 + (at.y - center.y) ** 2
		if distance >= float(distances.get(contact.entity, INF)):
			continue
		var path := _blockers_between(center, at)
		if not _certified(path):
			return Attempt.FAULT
		if path.contacts.is_empty():
			distances[contact.entity] = distance
			reached[contact.entity] = contact
	var candidates := reached.keys()
	candidates.sort_custom(func(a: StringName, b: StringName) -> bool:
		return distances[a] < distances[b] if distances[a] != distances[b] else String(a) < String(b))
	for i: int in mini(candidates.size(), _resonance + 1):
		links.append(reached[candidates[i]])
	var action := _action(source, tick, 1, StarterCombatRules.HARMONIC_BURST, _rules.harmonic_damage,
		_rules.harmonic_cooldown, CombatAction.Damage.MAGICAL)
	var result := _instant_delivery(action, tick, links)
	if result != Attempt.COMMITTED:
		return result
	_resonance = 0
	_linked_lives.clear()
	for contact: RealmGeometry.Contact in links:
		var at := _geometry.circle_center(contact.entity, contact.shape)
		var cue := _ring(StarterCombatRules.HARMONIC_BURST, center, sqrt(distances[contact.entity]), tick, tick + 10)
		cue.heading = PlayerControlState.direction(center, at, RealmSweep.Point.new(1.0, 0.0))
		_effects.append(cue)
	return result


## An owned weapon following a landed Burst link on the same life earns one
## charge. Snapshot earlier links so contacts in one group cannot self-prime.
func observe_closed_group(group: CombatKernel.WaveResult) -> void:
	if (group == null or group.result != CombatKernel.Result.CLOSED or group.due == null or (_last_observed_group != null
			and _last_observed_group.order_against(group.due) != RealmCircleTime.Order.BEFORE)):
		return
	_last_observed_group = group.due
	_observe_offering(group)
	if _momentum != null:
		_momentum.observe(group)
	for echo: WeaponEchoStrike in group.mine_echoes:
		if echo.action.source == _actor:
			_claim_echo(echo, group)
	for index: int in range(_possible_echoes.size() - 1, -1, -1):
		if _claim_echo(_possible_echoes[index], group):
			_possible_echoes.remove_at(index)
	for hit: CombatKernel.Hit in group.hits:
		if hit.source == _actor and hit.convergence_center != null:
			var through := mini(group.due.tick, RunAuthority.MAX_TICK - 10) + 10
			_effects.append(_ring(CombatConvergence.SHOCK, hit.convergence_center,
				CombatConvergence.SHOCK_RADIUS, group.due.tick, through))
		if hit.burst_radius > 0.0 and hit.origin.owner == _actor:
			var through := mini(group.due.tick, RunAuthority.MAX_TICK - 10) + 10
			var cue := _ring(CombatCollisionBurst.ID, hit.burst.at, hit.burst_radius, group.due.tick, through)
			cue.visibility_sample = hit.burst.sight_from
			_effects.append(cue)
		if hit.bloom_at != null and hit.origin.owner == _actor:
			var through := mini(group.due.tick, RunAuthority.MAX_TICK - 10) + 10
			_effects.append(_ring(CombatDeathBloom.ID, hit.bloom_at, hit.bloom_radius, group.due.tick, through))
		if (hit.reaction == CombatDeathBloom.CONVERGENCE and hit.accepted
				and hit.contact_position != null and hit.origin.owner == _actor):
			var through := mini(group.due.tick, RunAuthority.MAX_TICK - 10) + 10
			_effects.append(_ring(CombatDeathBloom.CONVERGENCE, hit.contact_position, 5.0, group.due.tick, through))
		if hit.fracture_applied and hit.origin.owner == _actor:
			var target := _geometry.circle_center(hit.target, hit.shape)
			if target != null:
				var through := mini(group.due.tick, RunAuthority.MAX_TICK - 10) + 10
				var radius := _geometry.circle_radius(hit.target, hit.shape)
				_effects.append(_ring(CombatFracture.ID, target, radius, group.due.tick, through))
		if hit.target == _actor and hit.reprisal_at != null:
			var through := mini(group.due.tick, RunAuthority.MAX_TICK - 10) + 10
			_effects.append(_ring(StarterCombatRules.REPRISAL_PULSE, hit.reprisal_at, hit.reprisal_radius, group.due.tick, through))
		if hit.source == _actor and hit.flashfire_at != null:
			var through := mini(group.due.tick, RunAuthority.MAX_TICK - 10) + 10
			_effects.append(_ring(StarterCombatRules.FLASHFIRE, hit.flashfire_at, hit.flashfire_radius, group.due.tick, through))
		if hit.source == _actor and hit.family == StarterWeapon.WHIP_RETRACTION and hit.displacement != null:
			var motion := hit.displacement
			var length := sqrt((motion.finish.x - motion.start.x) ** 2 + (motion.finish.y - motion.start.y) ** 2)
			var through := mini(group.due.tick, RunAuthority.MAX_TICK - 9) + 9
			var cue := _ring(StarterWeapon.WHIP_RETRACTION, motion.start, length, group.due.tick, through)
			cue.heading = PlayerControlState.direction(motion.start, motion.finish, RealmSweep.Point.new(1.0, 0.0))
			_effects.append(cue)
		if (hit.source == _actor and hit.dealt_hostile_damage() and hit.family in [CombatBurn.FAMILY, CombatBurn.FINAL_RESONANCE,
				StarterCombatRules.THERMAL_SHOCK, StarterCombatRules.CATALYTIC_REACTION, CombatConvergence.ID]):
			var target := _geometry.circle_center(hit.target, hit.shape)
			if target != null:
				var through := mini(group.due.tick, RunAuthority.MAX_TICK - 10) + 10
				var radius := _geometry.circle_radius(hit.target, hit.shape)
				_effects.append(_ring(hit.family, target, radius, group.due.tick, through))
		if (hit.source == _actor and hit.family == StarterCombatRules.GLACIAL_IMPACT
				and hit.contact_position != null and hit.dealt_hostile_damage()):
			var through := mini(group.due.tick, RunAuthority.MAX_TICK - 10) + 10
			var radius := _geometry.circle_radius(hit.target, hit.shape)
			if radius > 0.0:
				_effects.append(_ring(hit.family, hit.contact_position, radius, group.due.tick, through))
		if hit.source == _actor and hit.wake_duration > 0:
			var motion := hit.displacement
			var length := sqrt((motion.finish.x - motion.start.x) ** 2 + (motion.finish.y - motion.start.y) ** 2)
			var cue := _ring(&"RP02.blood_wake", PlayerControlState.copy_point(motion.start), length,
				group.due.tick, group.due.tick + hit.wake_duration + 1)
			cue.radius = hit.wake_radius
			cue.heading = PlayerControlState.direction(motion.start, motion.finish, RealmSweep.Point.new(1.0, 0.0))
			_effects.append(cue)
		if hit.source == _actor and hit.accepted and hit.arc_start != null and hit.arc_end != null:
			var distance := sqrt((hit.arc_end.x - hit.arc_start.x) ** 2 + (hit.arc_end.y - hit.arc_start.y) ** 2)
			var cue := _ring(hit.family, hit.arc_start, distance, group.due.tick, mini(group.due.tick, RunAuthority.MAX_TICK - 10) + 10)
			cue.heading = PlayerControlState.direction(hit.arc_start, hit.arc_end, RealmSweep.Point.new(1.0, 0.0))
			_effects.append(cue)
	if _hero != StarterCombatRules.CONDUCTOR:
		return
	var actor := _kernel.actor_snapshot(_actor)
	if actor == null or not actor.is_alive():
		return
	var fresh: Dictionary[StringName, int] = {}
	for hit: CombatKernel.Hit in group.hits:
		if (hit.source != _actor or hit.source_life != actor.life or not hit.accepted or not hit.hostile
				or hit.origin == null or hit.origin.owner != actor.owner or hit.parent != 0):
			continue
		if hit.family == StarterCombatRules.HARMONIC_BURST and not hit.eliminated:
			fresh[hit.target] = hit.target_life
		elif hit.family == _weapon.id and hit.origin.source_slot != ECHO_SLOT and _linked_lives.get(hit.target, 0) == hit.target_life:
			_linked_lives.erase(hit.target)
			_resonance = mini(_rules.resonance_cap, _resonance + 1)
	_linked_lives.merge(fresh, true)


## A run supplies the settled poses and planned obstacle motion at this
## boundary. An arrow can admit a hit within the following sub-tick interval.
func advance(tick: int, candidates: Array[PlayerTargeting.Candidate] = [], targeting: PlayerTargeting = null) -> bool:
	if _offering_fault or not _open_tick(tick) or not _advance_weapon_rate(tick) or not _decay(tick):
		return false
	if not _advance_blade_bonus(tick, targeting, candidates):
		return false
	if _fracture != null and _fracture.ends <= tick:
		_fracture = null
	if _fracture != null and not _kernel.compress_schedules(_actor, _geometry.realm_id, tick, _fracture.position, _fracture.reach):
		return false
	if _gravity != null and _gravity.cue.impact <= tick:
		var contacts := _gravity_contacts(_gravity.cue.position)
		if (tick != _gravity.cue.impact or contacts == null or not _admit_all(_gravity.delivery, contacts.contacts, tick)
				or not _gravity.delivery.finish() or not _sample_gravity_objects(_gravity.cue.position, _gravity.action, tick)):
			return false
		_effects.append(_gravity.cue)
		_gravity = null
	for index: int in range(_sigils.size() - 1, -1, -1):
		var sigil := _sigils[index]
		if tick > sigil.placed and sigil.cue.impact > tick and compresses_at(_actor, _geometry.realm_id, tick, sigil.cue.position):
			sigil.cue.impact -= 1
			sigil.cue.ends -= 1
		if sigil.cue.impact > tick:
			continue
		if sigil.cue.impact < tick:
			return false
		if _resolve_sigil(sigil, tick) != Attempt.COMMITTED:
			return false
		_effects.append(sigil.cue)
		_sigils.remove_at(index)
	if not _advance_weapon_echoes(tick, candidates):
		return false
	var surviving: Array[Arrow] = []
	for arrow: Arrow in _arrows:
		if arrow.world_step != null and arrow.world_step.ended:
			continue
		var step := minf(_weapon.travel_per_tick, arrow.remaining)
		var finish := _offset(arrow.position, arrow.heading, step)
		if _weapon_strikes_objects():
			if not _offer_arrow_step(arrow, tick, finish, step):
				return false
			surviving.append(arrow)
			continue
		var mask := _hostiles if arrow.echo else _targets
		var plan := arrow.delivery.plan_sweep(_geometry, arrow.position, finish, 0.0, mask, _blockers)
		if plan == null:
			return false
		var hit := false
		for contact: RealmGeometry.Contact in plan.contacts:
			var actor := _living_target(contact.entity)
			if actor == null:
				continue
			var at := _offset(arrow.position, arrow.heading, step * contact.time)
			var hostile := (contact.category & _hostiles) != 0
			var added := false
			if hostile and arrow.outer_edge:
				match CombatDelivery.travel_range_order(contact.proof, arrow.reference_remaining, step):
					RealmCircleTime.Order.UNRESOLVED: return false
					RealmCircleTime.Order.AFTER: added = true
			if arrow.delivery.admit(tick, contact, actor.life, hostile, 0, at, null,
					CombatAction.Stage.PRIMARY, added) != CombatDelivery.Result.ADMITTED:
				return false
			hit = true
			break
		arrow.remaining -= step
		arrow.reference_remaining = maxf(0.0, arrow.reference_remaining - step)
		arrow.position = finish
		if hit or plan.blocker != null or arrow.remaining <= 0.0:
			if not arrow.delivery.finish():
				return false
		else:
			surviving.append(arrow)
	_arrows = surviving
	if not _advance_beams(tick) or not _advance_chakrams(tick) or not _advance_hammers(tick):
		return false
	if _momentum != null and not _momentum.advance(tick):
		return false
	for index: int in range(_effects.size() - 1, -1, -1):
		if _effects[index].ends <= tick:
			_effects.remove_at(index)
	_last_tick = tick
	return true


## The committed arena transfer retired these spatial commitments in the kernel.
## Keep the seat's recovery, current resources and timed personal modifiers.
func enter_arena(geometry: RealmGeometry) -> void:
	_geometry = geometry
	_blade_bonus_tick = 0
	_blade_bonus_heading = null
	_objects = null
	_arrows.clear()
	_possible_echoes.clear()
	for echo: WeaponEchoStrike in _weapon_echoes:
		_kernel.discard_weapon_echo(echo.commitment)
	_weapon_echoes.clear()
	_chakrams.clear()
	_sigils.clear()
	_beams.clear()
	_hammers.clear()
	_effects.clear()
	_fracture = null
	_gravity = null
	_linked_lives.clear()
	if _momentum != null:
		_momentum.enter_arena(geometry)


func cues() -> Array[Cue]:
	var visible: Array[Cue] = []
	if _momentum != null:
		visible.append_array(_momentum.cues(_last_tick))
	if _gravity != null:
		visible.append(_copy_cue(_gravity.cue))
	if _boosted_through > 0 and _boosted_through > _last_tick:
		var at := _geometry.circle_center(_actor, 0)
		var source := _kernel.actor_vitals(_actor)
		if at != null and source != null and source.hp.sign_value > 0:
			var id := StarterCombatRules.CLOSE_CALL if _hero == StarterCombatRules.ACROBAT else StarterCombatRules.CRIMSON_OFFERING
			visible.append(_ring(id, at, 19.0, _last_tick, _boosted_through))
	if _hero == StarterCombatRules.CHRONOMANCER:
		for echo: CombatKernel.EchoCue in _kernel.echo_cues(_actor, _geometry.realm_id):
			visible.append(_ring(StarterCombatRules.TEMPORAL_ECHO, echo.center, echo.radius, echo.due, echo.due))
	if _bleed_equipped and _flame_equipped:
		for field: CombatKernel.FieldCue in _kernel.bloodfire_cues(_actor, _geometry.realm_id):
			visible.append(_ring(StarterCombatRules.BLOODFIRE, field.center, field.radius, field.began, field.ends))
	if _hero == StarterCombatRules.ALCHEMIST:
		var marks: Array[CombatKernel.FieldCue] = []
		for field: CombatKernel.FieldCue in _kernel.transmutation_cues(_actor, _geometry.realm_id, marks):
			visible.append(_ring(CombatTransmutation.ID, field.center, field.radius, field.began, field.ends))
		for mark: CombatKernel.FieldCue in marks:
			visible.append(_ring(CombatTransmutation.MARK, mark.center, mark.radius, mark.began, mark.ends))
	for effect: Cue in _effects:
		visible.append(_copy_cue(effect))
	for sigil: Sigil in _sigils:
		visible.append(_copy_cue(sigil.cue))
	for beam: Beam in _beams:
		var cue := _beam_cue(beam)
		if cue != null:
			visible.append(cue)
	for hammer: Hammer in _hammers:
		if _last_tick < hammer.impact:
			visible.append(_ring(&"W05", hammer.center, hammer.impact_radius, hammer.impact, hammer.impact + 1))
	for blade: Chakram in _chakrams:
		if blade.flight.phase == CombatReturningFlight.Phase.FINISHED:
			continue
		var cue := _ring(ECHO_CHAKRAM if blade.is_echo else &"W07", blade.flight.position(), 0.0,
			_last_tick, _last_tick + 1)
		cue.heading = blade.flight.heading()
		cue.radius = _weapon.blade_radius
		visible.append(cue)
	for arrow: Arrow in _arrows:
		if arrow.world_step != null and arrow.world_step.ended:
			continue
		var at := arrow.world_step.start if arrow.world_step != null else arrow.position
		var cue := _ring(ECHO_BOW if arrow.echo else &"W02", PlayerControlState.copy_point(at), 0.0, _last_tick, _last_tick + 1)
		cue.heading = PlayerControlState.copy_point(arrow.heading)
		visible.append(cue)
	return visible


func _cleave(action: CombatAction, tick: int, center: RealmSweep.Point, heading: RealmSweep.Point,
		reach: float, echo_commitment: String = "") -> Attempt:
	var bonus := action.family == BLADE_BONUS_SLASH
	var strikes_objects := not bonus and _weapon_strikes_objects() and echo_commitment.is_empty()
	var whip_echo := not echo_commitment.is_empty() and action.family == &"W08"
	var contacts := _sample_cleave(center, heading, reach, strikes_objects, whip_echo or bonus)
	if contacts == null:
		return Attempt.FAULT
	var edge_hits: Dictionary[StringName, bool] = {}
	if action.outer_edge:
		var reference := _sample_cleave(center, heading, _weapon.reach, false, whip_echo or bonus)
		if reference == null:
			return Attempt.FAULT
		edge_hits = _added_coverage(contacts.hits, reference.hits)
	var result := _instant_delivery(action, tick, contacts.hits, echo_commitment, contacts.objects, edge_hits)
	if result == Attempt.COMMITTED:
		var cue_id := action.family
		if not echo_commitment.is_empty():
			cue_id = ECHO_WHIP if whip_echo else ECHO_SWORD
		var cue := _ring(cue_id, center, reach, tick, tick + 9)
		cue.heading = heading
		cue.half_angle = deg_to_rad(_weapon.half_angle_degrees)
		_effects.append(cue)
	return result


func _sample_cleave(center: RealmSweep.Point, heading: RealmSweep.Point, reach: float,
		strikes_objects: bool, only_hostiles: bool = false) -> CleaveContacts:
	var targets := _hostiles if only_hostiles else _targets
	var mask := targets | WorldExploration.BLOCKER if strikes_objects else targets
	var possible := _geometry.certify_circle_snapshot(_geometry.realm_id, center, reach, mask, _actor)
	if not _certified(possible):
		return null
	var angle := deg_to_rad(_weapon.half_angle_degrees)
	var forward := cos(angle)
	var side := sin(angle)
	var right := _offset(center, RealmSweep.Point.new(heading.x * forward - heading.y * side,
		heading.x * side + heading.y * forward), reach)
	var left := _offset(center, RealmSweep.Point.new(heading.x * forward + heading.y * side,
		-heading.x * side + heading.y * forward), reach)
	var certifier := RealmCircleTime.new()
	var result := CleaveContacts.new()
	for candidate: RealmGeometry.Contact in possible.contacts:
		var object_hit := strikes_objects and _objects.accepts_strike(candidate, CombatAction.Damage.PHYSICAL)
		if not object_hit and (candidate.category & targets) == 0:
			continue
		var target := _geometry.circle_center(candidate.entity, candidate.shape)
		if target == null:
			continue
		var dx := target.x - center.x
		var dy := target.y - center.y
		var inside := dx * heading.x + dy * heading.y >= forward * sqrt(dx * dx + dy * dy)
		if not inside:
			var radius := _geometry.circle_radius(candidate.entity, candidate.shape)
			for boundary: RealmSweep.Point in [left, right]:
				var edge := certifier.measure_segment(target, target, radius, center, boundary)
				if edge.outcome == RealmCircleTime.Result.UNRESOLVED:
					return null
				inside = inside or edge.outcome == RealmCircleTime.Result.HIT
		if inside:
			var blockers := _blockers_between(center, target, candidate.entity if object_hit else &"")
			if not _certified(blockers):
				return null
			if blockers.contacts.is_empty():
				if object_hit:
					result.objects.append(candidate)
				else:
					result.hits.append(candidate)
	return result


func _adaptive_weapon_heading(center: RealmSweep.Point, heading: RealmSweep.Point, reach: float,
		width: float, priority: StringName, known: Dictionary[StringName, bool]) -> RealmSweep.Point:
	var best := heading
	var score := _directional_coverage(center, heading, reach, width, priority, known)
	for degrees: float in ADAPTIVE_SWEEP_ANGLES:
		var radians := deg_to_rad(degrees)
		var direction := RealmSweep.Point.new(heading.x * cos(radians) - heading.y * sin(radians),
			heading.x * sin(radians) + heading.y * cos(radians))
		var candidate := _directional_coverage(center, direction, reach, width, priority, known)
		if candidate > score:
			score = candidate
			best = direction
	return best


func _directional_coverage(center: RealmSweep.Point, heading: RealmSweep.Point, reach: float, width: float,
		priority: StringName, known: Dictionary[StringName, bool]) -> int:
	if _weapon.delivery == StarterWeapon.Delivery.CHAKRAM:
		var tip := _offset(center, heading, reach)
		var outbound := _geometry.certify_capsule_snapshot(_geometry.realm_id, center, tip,
			_weapon.blade_radius, _hostiles, _blockers, _actor)
		return _coverage_score(outbound.contacts, priority, known) if _certified(outbound) else -1
	if _weapon.delivery in [StarterWeapon.Delivery.THRUST, StarterWeapon.Delivery.BEAM]:
		var capsule := _weapon_capsule(center, heading, reach, width)
		return _coverage_score(capsule.contacts, priority, known) if capsule != null else -1
	var sweep := _sample_cleave(center, heading, reach, false)
	return _coverage_score(sweep.hits, priority, known) if sweep != null else -1


func _adaptive_sigil_center(source: RealmSweep.Point, aim: RealmSweep.Point, heading: RealmSweep.Point,
		rank: int, priority: StringName, known: Dictionary[StringName, bool]) -> RealmSweep.Point:
	var radius := StarterCombatRules.expanded_distance(_weapon.area_radius, rank)
	var sight := _blockers_between(source, aim)
	var original := _geometry.certify_circle_snapshot(_geometry.realm_id, aim, radius, _hostiles, _actor)
	if not _certified(original) or not _certified(sight) or not sight.contacts.is_empty():
		return aim
	var score := _coverage_score(original.contacts, priority, known)
	var best := aim
	for axis: RealmSweep.Point in [heading, RealmSweep.Point.new(-heading.x, -heading.y),
			RealmSweep.Point.new(-heading.y, heading.x), RealmSweep.Point.new(heading.y, -heading.x)]:
		var center := _offset(aim, axis, ADAPTIVE_SIGIL_OFFSET)
		if (source.x - center.x) ** 2 + (source.y - center.y) ** 2 > _weapon.reach ** 2:
			continue
		var path := _blockers_between(source, center)
		if not _certified(path) or not path.contacts.is_empty():
			continue
		var sample := _geometry.certify_circle_snapshot(_geometry.realm_id, center, radius, _hostiles, _actor)
		if not _certified(sample):
			continue
		var candidate := _coverage_score(sample.contacts, priority, known)
		if candidate > score:
			score = candidate
			best = center
	return best


static func _coverage_score(contacts: Array[RealmGeometry.Contact], priority: StringName,
		known: Dictionary[StringName, bool]) -> int:
	var seen: Dictionary[StringName, bool] = {}
	for contact: RealmGeometry.Contact in contacts:
		if known.has(contact.entity):
			seen[contact.entity] = true
	return seen.size() if seen.has(priority) else -1


func _added_coverage(expanded: Array[RealmGeometry.Contact], reference: Array[RealmGeometry.Contact]) -> Dictionary[StringName, bool]:
	var interior: Dictionary[StringName, bool] = {}
	var outer: Dictionary[StringName, bool] = {}
	for contact: RealmGeometry.Contact in reference:
		if (contact.category & _hostiles) != 0:
			interior[contact.entity] = true
	for contact: RealmGeometry.Contact in expanded:
		if (contact.category & _hostiles) != 0 and not interior.has(contact.entity):
			outer[contact.entity] = true
	return outer


func _launch_arrow(action: CombatAction, tick: int, center: RealmSweep.Point, heading: RealmSweep.Point,
		reach: float, echo_commitment: String = "") -> Attempt:
	var delivery := (CombatDelivery.activate(_kernel, action, _geometry.realm_id) if echo_commitment.is_empty()
		else CombatDelivery.release_weapon_echo(_kernel, echo_commitment, action.source, _geometry.realm_id, tick))
	if delivery == null:
		return Attempt.REJECTED
	var arrow := Arrow.new()
	arrow.delivery = delivery
	arrow.echo = not echo_commitment.is_empty()
	if _objects != null:
		arrow.object_action = action.copy()
	arrow.position = center
	arrow.heading = heading
	arrow.remaining = reach
	arrow.outer_edge = action.outer_edge
	arrow.reference_remaining = _weapon.reach if arrow.outer_edge else 0.0
	_arrows.append(arrow)
	return Attempt.COMMITTED


func _offer_arrow_step(arrow: Arrow, tick: int, finish: RealmSweep.Point, distance: float) -> bool:
	var step := WorldObjectField.ProjectileStep.new()
	step.tick = tick
	step.start = arrow.position
	step.finish = finish
	step.action = arrow.object_action
	step.delivery = arrow.delivery
	step.targets = _hostiles if arrow.echo else _targets
	step.hostiles = _hostiles
	step.blockers = _blockers
	step.advance_distance = distance
	step.reference_remaining = arrow.reference_remaining
	step.exhausts = arrow.remaining <= distance
	if not _objects.offer_projectile(step):
		return false
	arrow.world_step = step
	arrow.position = finish
	arrow.remaining -= distance
	arrow.reference_remaining = maxf(0.0, arrow.reference_remaining - distance)
	return true


func _chakram_slot_open() -> bool:
	return _chakrams.filter(func(blade: Chakram) -> bool:
		return blade.flight.phase != CombatReturningFlight.Phase.FINISHED).size() < _weapon.blade_limit


func _launch_chakram(action: CombatAction, tick: int, center: RealmSweep.Point, heading: RealmSweep.Point,
		reach: float, echo_commitment: String = "") -> Attempt:
	var copied := not echo_commitment.is_empty()
	if copied and not _chakram_slot_open():
		_kernel.discard_weapon_echo(echo_commitment)
		return Attempt.REJECTED
	var end := _offset(center, heading, reach)
	var flight := CombatReturningFlight.create(_kernel, action, _geometry.realm_id, center, end,
		_weapon.blade_steps, deg_to_rad(_weapon.return_turn_degrees), echo_commitment, tick)
	if flight == null:
		return Attempt.REJECTED
	var blade := Chakram.new()
	blade.flight = flight
	blade.is_echo = copied
	blade.source_life = action.source_life
	if copied:
		blade.source_visit = _kernel.actor_vitals(_actor).realm_visit
	blade.reach = reach
	blade.outer_edge = action.outer_edge
	if _objects != null:
		blade.object_action = action.copy()
	_chakrams.append(blade)
	if not copied and _rewards != null:
		var rank := _rewards.rank(ECHO_STRIKE)
		if rank > 0 and tick <= RunAuthority.MAX_TICK - ECHO_DELAY - 2 * _weapon.blade_steps:
			_possible_echoes.append(WeaponEchoStrike.capture(action, center, heading, reach, rank,
				tick + _weapon.blade_steps - 1))
	return Attempt.COMMITTED


func _advance_chakrams(tick: int) -> bool:
	if _chakrams.is_empty():
		return true
	var source := _kernel.actor_vitals(_actor)
	var local := _geometry.circle_center(_actor, 0)
	var surviving: Array[Chakram] = []
	for blade: Chakram in _chakrams:
		var flight := blade.flight
		if flight.phase == CombatReturningFlight.Phase.FINISHED:
			continue
		var anchor := local if source != null and source.realm == _geometry.realm_id and source.life == blade.source_life else null
		if ((anchor == null and flight.phase == CombatReturningFlight.Phase.RETURNING)
				or (blade.is_echo and (anchor == null or source.realm_visit != blade.source_visit))):
			if not flight.cancel():
				return false
			continue
		var catch_radius := _geometry.circle_radius(_actor, 0) if anchor != null else 0.0
		if blade.object_action != null and _weapon_strikes_objects():
			if not _offer_chakram_step(blade, tick, anchor, catch_radius):
				return false
			surviving.append(blade)
			continue
		var targets := _hostiles if blade.is_echo else _targets
		var step := flight.plan(_geometry, anchor, _weapon.travel_per_tick, _weapon.blade_radius, targets, _blockers, catch_radius)
		if step == null:
			return false
		for contact: RealmGeometry.Contact in step.sweep.contacts:
			var target := _living_target(contact.entity)
			if target == null:
				continue
			var hostile := (contact.category & _hostiles) != 0
			var added_coverage := false
			if hostile and blade.outer_edge and step.phase == CombatReturningFlight.Phase.OUTWARD:
				var traveled := flight.completed_steps * _weapon.travel_per_tick
				match CombatDelivery.travel_range_order(contact.proof, _weapon.reach - traveled,
						minf(_weapon.travel_per_tick, blade.reach - traveled)):
					RealmCircleTime.Order.UNRESOLVED: return false
					RealmCircleTime.Order.AFTER: added_coverage = true
			var admitted := flight.admit(step, tick, contact, target.life, hostile, added_coverage)
			if admitted not in [CombatDelivery.Result.ADMITTED, CombatDelivery.Result.CADENCE]:
				return false
		if not flight.settle(step):
			return false
		if flight.phase != CombatReturningFlight.Phase.FINISHED:
			surviving.append(blade)
	_chakrams = surviving
	return true


func _offer_chakram_step(blade: Chakram, tick: int, anchor: RealmSweep.Point, catch_radius: float) -> bool:
	var leg := blade.flight.propose(anchor, _weapon.travel_per_tick, catch_radius)
	if leg == null:
		return false
	var step := WorldObjectField.ProjectileStep.new()
	step.tick = tick
	step.start = leg.start
	step.finish = leg.desired
	step.action = blade.object_action
	step.flight = blade.flight
	step.flight_step = leg
	step.radius = _weapon.blade_radius
	if blade.outer_edge and leg.phase == CombatReturningFlight.Phase.OUTWARD:
		var traveled := blade.flight.completed_steps * _weapon.travel_per_tick
		step.reference_remaining = _weapon.reach - traveled
		step.advance_distance = minf(_weapon.travel_per_tick, blade.reach - traveled)
	step.targets = _hostiles if blade.is_echo else _targets
	step.hostiles = _hostiles
	step.blockers = _blockers
	return _objects.offer_projectile(step)


func _begin_beam(action: CombatAction, tick: int, center: RealmSweep.Point, heading: RealmSweep.Point,
		reach: float, width: float, echo: WeaponEchoStrike = null) -> Attempt:
	if tick > RunAuthority.MAX_TICK - _weapon.beam_duration:
		return Attempt.REJECTED
	var delivery: CombatDelivery
	if echo == null:
		delivery = CombatDelivery.activate(_kernel, action, _geometry.realm_id, _weapon.beam_period)
	else:
		delivery = CombatDelivery.release_weapon_echo(_kernel, echo.commitment, _actor, _geometry.realm_id, tick,
			_weapon.beam_period)
	if delivery == null:
		return Attempt.REJECTED
	var beam := Beam.new()
	beam.delivery = delivery
	beam.is_echo = echo != null
	if not beam.is_echo and _objects != null:
		beam.object_action = action.copy()
	beam.heading = heading
	beam.reach = reach
	beam.width = width
	beam.outer_edge = action.outer_edge
	beam.source_life = action.source_life
	beam.source_visit = _kernel.actor_vitals(_actor).realm_visit
	beam.next_pulse = tick
	beam.expires = tick + _weapon.beam_duration
	_beams.append(beam)
	if echo == null and _rewards != null:
		var rank := _rewards.rank(ECHO_STRIKE)
		if rank > 0 and tick <= RunAuthority.MAX_TICK - ECHO_DELAY - 2 * _weapon.beam_duration:
			var pending := WeaponEchoStrike.capture(action, center, heading, reach, rank, beam.expires - 1)
			pending.width = width
			_possible_echoes.append(pending)
	return Attempt.COMMITTED


func _advance_beams(tick: int) -> bool:
	if _beams.is_empty():
		return true
	var source := _kernel.actor_vitals(_actor)
	var center := _geometry.circle_center(_actor, 0)
	var surviving: Array[Beam] = []
	for beam: Beam in _beams:
		if (tick >= beam.expires or source == null or source.realm != _geometry.realm_id
				or source.life != beam.source_life or center == null
				or source.realm_visit != beam.source_visit):
			if not beam.delivery.finish():
				return false
			continue
		if tick == beam.next_pulse:
			if not _pulse_beam(beam, center, tick):
				return false
			beam.last_pulse = tick
			beam.next_pulse = tick + mini(_weapon.beam_period, beam.expires - tick)
		surviving.append(beam)
	_beams = surviving
	return true


func _pulse_beam(beam: Beam, center: RealmSweep.Point, tick: int) -> bool:
	var path := _weapon_capsule(center, beam.heading, beam.reach, beam.width, Callable(), beam.is_echo)
	if path == null:
		return false
	var edge_hits: Dictionary[StringName, bool] = {}
	if beam.outer_edge and not path.contacts.is_empty():
		var reference := _weapon_capsule(center, beam.heading, _weapon.reach, _weapon.beam_width, Callable(), beam.is_echo)
		if reference == null:
			return false
		edge_hits = _added_coverage(path.contacts, reference.contacts)
	if not _admit_all(beam.delivery, path.contacts, tick, edge_hits):
		return false
	if beam.object_action == null:
		return true
	var object_hit := _capsule_object_contact(path, CombatAction.Damage.MAGICAL)
	if object_hit == null:
		return true
	# Each pulse is a distinct contact of the original paid activation.
	beam.object_action.origin.delivery_part = tick - beam.object_action.origin.committed_at.tick
	return _objects.stage_paid_strike(beam.object_action, [object_hit], tick)


## Between pulses the visible ray still follows the settled owner and walls.
func _beam_cue(beam: Beam) -> Cue:
	var center := _geometry.circle_center(_actor, 0)
	if center == null:
		return null
	var radius := beam.width * 0.5
	var first := _offset(center, beam.heading, radius)
	var last := _offset(center, beam.heading, beam.reach - radius)
	var path := _geometry.certify_frozen_path(_geometry.realm_id, first, last, radius, _blockers, _actor)
	if not _certified(path):
		return null
	var fraction := 1.0
	for blocker: RealmGeometry.Contact in path.contacts:
		fraction = minf(fraction, blocker.proof.earliest)
	if fraction <= 0.0:
		return null
	var reach := lerpf(beam.width, beam.reach, fraction)
	var cue := _ring(ECHO_BEAM if beam.is_echo else _weapon.id, center, reach, beam.last_pulse, beam.expires)
	cue.heading = PlayerControlState.copy_point(beam.heading)
	cue.radius = radius
	return cue


func _thrust(action: CombatAction, tick: int, center: RealmSweep.Point, heading: RealmSweep.Point,
		reach: float, width: float, echo: WeaponEchoStrike = null) -> Attempt:
	var single := _weapon.delivery == StarterWeapon.Delivery.DAGGERS
	var first_eligible := Callable()
	if single:
		if echo == null:
			var side := RealmSweep.Point.new(heading.y, -heading.x)
			center = _offset(center, side, _weapon.hand_offset if _left_dagger_next else -_weapon.hand_offset)
		first_eligible = func(id: StringName) -> bool: return _living_target(id) != null
	var path := _weapon_capsule(center, heading, reach, width, first_eligible, echo != null)
	if path == null:
		return Attempt.FAULT
	var object_hits: Array[RealmGeometry.Contact] = []
	if echo == null and (not single or path.contacts.is_empty()):
		var object_hit := _capsule_object_contact(path, CombatAction.Damage.PHYSICAL)
		if object_hit != null:
			object_hits.append(object_hit)
	var edge_hits: Dictionary[StringName, bool] = {}
	if action.outer_edge:
		var base_reach := _weapon.reach if echo == null else echo.edge_reference
		var base_width := _weapon.thrust_width if echo == null else echo.edge_reference_width
		var reference := _weapon_capsule(center, heading, base_reach, base_width, first_eligible, echo != null)
		if reference == null:
			return Attempt.FAULT
		edge_hits = _added_coverage(path.contacts, reference.contacts)
	var commitment := "" if echo == null else echo.commitment
	var result := _instant_delivery(action, tick, path.contacts, commitment, object_hits, edge_hits)
	if result == Attempt.COMMITTED:
		var shown_reach := reach
		if path.blocker != null:
			shown_reach = lerpf(width, reach, path.blocker.proof.earliest)
		var cue := _ring(_weapon.id if echo == null else ECHO_THRUST, center, shown_reach, tick, tick + 9)
		cue.heading = heading
		cue.radius = width * 0.5
		_effects.append(cue)
		if echo == null and single:
			_left_dagger_next = not _left_dagger_next
		if echo == null and _rewards != null and tick <= RunAuthority.MAX_TICK - ECHO_DELAY - 9:
			var rank := _rewards.rank(ECHO_STRIKE)
			if rank > 0:
				var copy := WeaponEchoStrike.capture(action, center, heading, reach, rank, tick)
				copy.width = width
				copy.edge_reference = _weapon.reach
				copy.edge_reference_width = _weapon.thrust_width
				_possible_echoes.append(copy)
	return result


func _weapon_capsule(center: RealmSweep.Point, heading: RealmSweep.Point, reach: float, width: float,
		first_eligible: Callable = Callable(), only_hostiles: bool = false) -> RealmGeometry.SweepCandidates:
	var radius := width * 0.5
	var first := _offset(center, heading, radius)
	var tip := _offset(center, heading, reach - radius)
	return _geometry.certify_capsule_snapshot(_geometry.realm_id, first, tip, radius,
		_hostiles if only_hostiles else _targets, _blockers, _actor, first_eligible)


func _capsule_object_contact(path: RealmGeometry.SweepCandidates, kind: CombatAction.Damage) -> RealmGeometry.Contact:
	if not _weapon_strikes_objects() or path.blocker == null:
		return null
	for blocker: RealmGeometry.Contact in path.blocker_ties:
		if not _objects.accepts_strike(blocker, kind):
			return null
	# The proof orders shapes along the capsule. The whole delivery is
	# sampled at the opening instant of this tick.
	var contact := path.blocker.copy()
	contact.proof = RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT)
	contact.time = 0.0
	return contact


func _place_sigil(action: CombatAction, tick: int, source: RealmSweep.Point, center: RealmSweep.Point,
		target: StringName) -> Attempt:
	var placed_on_object := _weapon_strikes_objects() and _objects.can_target(target, CombatAction.Damage.MAGICAL)
	var blockers := _blockers_between(source, center, target if placed_on_object else &"")
	if not _certified(blockers):
		return Attempt.FAULT
	if not blockers.contacts.is_empty() or tick > RunAuthority.MAX_TICK - _weapon.delay_ticks - 12:
		return Attempt.REJECTED
	var delivery := CombatDelivery.activate(_kernel, action, _geometry.realm_id, 0, true)
	if delivery == null:
		return Attempt.REJECTED
	var sigil := Sigil.new()
	sigil.placed = tick
	sigil.delivery = delivery
	if _objects != null:
		sigil.object_action = action.copy()
	var impact := tick + _weapon.delay_ticks
	var radius := StarterCombatRules.expanded_distance(_weapon.area_radius, _spatial_reach_rank())
	sigil.cue = _ring(&"W03", center, radius, impact, impact + 12)
	if action.outer_edge:
		sigil.edge_reference = _weapon.area_radius
	_sigils.append(sigil)
	if _rewards != null and impact <= RunAuthority.MAX_TICK - ECHO_DELAY - 12:
		var rank := _rewards.rank(ECHO_STRIKE)
		if rank > 0:
			var echo := WeaponEchoStrike.capture(action, center, null, radius, rank, impact)
			echo.edge_reference = sigil.edge_reference
			_possible_echoes.append(echo)
	return Attempt.COMMITTED


func _claim_echo(echo: WeaponEchoStrike, group: CombatKernel.WaveResult) -> bool:
	var parent := echo.qualify(group)
	if parent == null:
		return false
	var key := _kernel.schedule_weapon_echo(echo.action, parent, _geometry.realm_id)
	if not key.is_empty():
		echo.commitment = key
		_weapon_echoes.append(echo)
	return true


func _resolve_stationary_echo(echo: WeaponEchoStrike, tick: int) -> Attempt:
	var area := Sigil.new()
	var cue_id := ECHO_MINE if echo.action.family == RunicMines.FAMILY else ECHO_STAFF
	area.cue = _ring(cue_id, echo.center, echo.reach, tick, tick + 12)
	area.edge_reference = echo.edge_reference
	var result := _resolve_sigil(area, tick, echo)
	if result == Attempt.COMMITTED:
		_effects.append(area.cue)
	return result


func _resolve_sigil(sigil: Sigil, tick: int, echo: WeaponEchoStrike = null) -> Attempt:
	var strikes_objects := echo == null and _weapon_strikes_objects()
	var targets := _targets if echo == null else _hostiles
	var mask := targets | WorldExploration.BLOCKER if strikes_objects else targets
	var sample := _geometry.certify_circle_snapshot(_geometry.realm_id, sigil.cue.position, sigil.cue.reach, mask, _actor)
	if not _certified(sample):
		return Attempt.FAULT
	var hits: Array[RealmGeometry.Contact] = []
	var object_hits: Array[RealmGeometry.Contact] = []
	for contact: RealmGeometry.Contact in sample.contacts:
		if strikes_objects and _objects.accepts_strike(contact, CombatAction.Damage.MAGICAL):
			object_hits.append(contact)
		elif (contact.category & targets) != 0:
			hits.append(contact)
	var edge_hits: Dictionary[StringName, bool] = {}
	if sigil.edge_reference > 0.0:
		var reference := _geometry.certify_circle_snapshot(_geometry.realm_id, sigil.cue.position,
			sigil.edge_reference, _hostiles, _actor)
		if not _certified(reference):
			return Attempt.FAULT
		edge_hits = _added_coverage(hits, reference.contacts)
	if echo != null:
		return _instant_delivery(echo.action, tick, hits, echo.commitment, [], edge_hits)
	if not _admit_all(sigil.delivery, hits, tick, edge_hits) or not sigil.delivery.finish():
		return Attempt.FAULT
	if not object_hits.is_empty() and not _objects.stage_paid_strike(sigil.object_action, object_hits, tick):
		return Attempt.FAULT
	return Attempt.COMMITTED


func _begin_hammer(action: CombatAction, tick: int, start: RealmSweep.Point, aim: RealmSweep.Point,
		heading: RealmSweep.Point, target: StringName, rank: int, known: Dictionary[StringName, bool]) -> Attempt:
	var hammer := Hammer.new()
	hammer.impact_radius = StarterCombatRules.expanded_distance(_weapon.area_radius, rank)
	hammer.wave_radius = StarterCombatRules.expanded_distance(_weapon.wave_radius, rank)
	hammer.outer_edge = action.outer_edge
	var travel_ticks := ceili(hammer.wave_radius / _weapon.travel_per_tick)
	if tick > RunAuthority.MAX_TICK - _weapon.delay_ticks - maxi(travel_ticks + 2, 10):
		return Attempt.REJECTED
	hammer.source = start
	hammer.center = _hammer_placement(start, aim, heading)
	if known.has(target):
		hammer.center = _adaptive_hammer_center(hammer, heading, target, known)
	hammer.impact = tick + _weapon.delay_ticks
	action.ground_only = true
	action.shockwave = CombatAction.Shockwave.new()
	action.shockwave.base = Quantity.from_count(_weapon.wave_damage)
	if _damage_multiplier != null:
		action.shockwave.base = action.shockwave.base.multiply(_damage_multiplier)
	action.shockwave.center = hammer.center
	action.shockwave.distance = _force_strength(_weapon.wave_push) + action.radial_distance
	hammer.delivery = CombatDelivery.activate(_kernel, action, _geometry.realm_id, 0, true)
	if hammer.delivery == null:
		return Attempt.REJECTED
	if _objects != null:
		hammer.object_action = action.copy()
		if _objects.can_target(target, CombatAction.Damage.PHYSICAL):
			hammer.aimed_object = target
	hammer.origin = action.origin.copy()
	hammer.push_distance = action.shockwave.distance
	_hammers.append(hammer)
	if _rewards != null:
		var echo_rank := _rewards.rank(ECHO_STRIKE)
		var last_contact := hammer.impact + travel_ticks
		if echo_rank > 0 and last_contact <= RunAuthority.MAX_TICK - ECHO_DELAY - maxi(travel_ticks + 2, 10):
			var target_reach := _weapon.reach - _weapon.area_radius + hammer.impact_radius
			var echo := WeaponEchoStrike.capture(action, start, heading, target_reach, echo_rank, last_contact)
			echo.impact_radius = hammer.impact_radius
			echo.wave_radius = hammer.wave_radius
			_possible_echoes.append(echo)
	return Attempt.COMMITTED


func _hammer_placement(start: RealmSweep.Point, aim: RealmSweep.Point, heading: RealmSweep.Point) -> RealmSweep.Point:
	var distance := sqrt((aim.x - start.x) ** 2 + (aim.y - start.y) ** 2)
	var lead := clampf(distance - _weapon.area_radius * 0.5, 0.0, _weapon.reach - _weapon.area_radius)
	return _offset(start, heading, lead)


func _release_hammer_echo(echo: WeaponEchoStrike, tick: int, aim: RealmSweep.Point, heading: RealmSweep.Point,
		visit: int) -> Attempt:
	var center := echo.action.shockwave.center if aim == null else _hammer_placement(echo.center, aim, heading)
	var delivery := CombatDelivery.release_weapon_echo(_kernel, echo.commitment, _actor, _geometry.realm_id,
		tick, 0, center)
	if delivery == null:
		return Attempt.REJECTED
	var hammer := Hammer.new()
	hammer.delivery = delivery
	hammer.is_echo = true
	hammer.source = echo.center
	hammer.center = center
	hammer.source_life = echo.action.source_life
	hammer.source_visit = visit
	hammer.impact = tick
	hammer.impact_radius = echo.impact_radius
	hammer.wave_radius = echo.wave_radius
	hammer.outer_edge = echo.action.outer_edge
	_hammers.append(hammer)
	return Attempt.COMMITTED


func _adaptive_hammer_center(hammer: Hammer, heading: RealmSweep.Point, priority: StringName,
		known: Dictionary[StringName, bool]) -> RealmSweep.Point:
	var best := hammer.center
	var score := _hammer_coverage(hammer.source, best, hammer.impact_radius, priority, known)
	var travel := _weapon.reach - _weapon.area_radius
	for axis: RealmSweep.Point in [heading, RealmSweep.Point.new(-heading.x, -heading.y),
			RealmSweep.Point.new(-heading.y, heading.x), RealmSweep.Point.new(heading.y, -heading.x)]:
		var center := _offset(hammer.center, axis, ADAPTIVE_HAMMER_OFFSET)
		if (hammer.source.x - center.x) ** 2 + (hammer.source.y - center.y) ** 2 > travel ** 2:
			continue
		var candidate := _hammer_coverage(hammer.source, center, hammer.impact_radius, priority, known)
		if candidate > score:
			score = candidate
			best = center
	return best


func _hammer_coverage(source: RealmSweep.Point, center: RealmSweep.Point, radius: float,
		priority: StringName, known: Dictionary[StringName, bool]) -> int:
	var path := _blockers_between(source, center)
	if not _certified(path) or not path.contacts.is_empty():
		return -1
	var contacts := _geometry.certify_circle_snapshot(_geometry.realm_id, center, radius, _hostiles, _actor)
	var hits: Array[RealmGeometry.Contact] = []
	return _coverage_score(hits, priority, known) if _sample_hammer_hits(center, contacts, hits) else -1


func _advance_hammers(tick: int) -> bool:
	for index: int in range(_hammers.size() - 1, -1, -1):
		var hammer := _hammers[index]
		if tick < hammer.impact:
			continue
		if hammer.is_echo:
			var source := _kernel.actor_vitals(_actor)
			if (source == null or source.life != hammer.source_life or source.realm != _geometry.realm_id
					or source.realm_visit != hammer.source_visit):
				if not hammer.delivery.finish():
					return false
				_hammers.remove_at(index)
				continue
		if tick == hammer.impact:
			var strikes_objects := not hammer.is_echo and _weapon_strikes_objects()
			var mask := _hostiles | WorldExploration.BLOCKER if strikes_objects else _hostiles
			var contacts := _geometry.certify_circle_snapshot(_geometry.realm_id, hammer.center,
				hammer.impact_radius, mask, _actor)
			if not _certified(contacts):
				return false
			var object_hits: Array[RealmGeometry.Contact] = []
			var impact_object: StringName
			if strikes_objects:
				for contact: RealmGeometry.Contact in contacts.contacts:
					if not _objects.accepts_strike(contact, CombatAction.Damage.PHYSICAL):
						continue
					var member := _geometry.circle_center(contact.entity, contact.shape)
					var cover := _blockers_between(hammer.center, member, contact.entity)
					if not _certified(cover):
						return false
					if cover.contacts.is_empty():
						object_hits.append(contact)
						if contact.entity == hammer.aimed_object:
							impact_object = contact.entity
			# The selected footprint can receive the impact even when its
			# surface covers the committed center. Other cover still applies.
			var path := _blockers_between(hammer.source, hammer.center, impact_object)
			if not _certified(path):
				return false
			if not path.contacts.is_empty():
				if not hammer.delivery.finish():
					return false
				_hammers.remove_at(index)
				continue
			var reference := _weapon.area_radius if hammer.outer_edge else 0.0
			if not _admit_hammer(hammer, contacts, tick, CombatAction.Stage.PRIMARY, reference):
				return false
			if not object_hits.is_empty() and not _objects.stage_paid_strike(hammer.object_action, object_hits, tick):
				return false
			var cue_id := ECHO_HAMMER if hammer.is_echo else &"W05"
			_effects.append(_ring(cue_id, hammer.center, hammer.impact_radius, tick, tick + 9))
			continue
		var radius := minf(hammer.wave_radius, hammer.front_radius + _weapon.travel_per_tick)
		var mask := _hostiles
		if not hammer.is_echo and _objects != null and _objects.has_movable_placements():
			mask |= WorldExploration.BLOCKER
		var contacts := _geometry.certify_expanding_front(_geometry.realm_id, hammer.center,
			hammer.front_radius, radius, mask, _actor)
		var reference := _weapon.wave_radius if hammer.outer_edge and radius > _weapon.wave_radius else 0.0
		if not _admit_hammer(hammer, contacts, tick, CombatAction.Stage.SHOCKWAVE, reference):
			return false
		if mask != _hostiles and not _objects.sample_wave(hammer.center, contacts, tick,
				hammer.push_distance, hammer.origin, hammer.reached_objects):
			return false
		hammer.front_radius = radius
		var cue_id := ECHO_HAMMER_FRONT if hammer.is_echo else StarterWeapon.HAMMER_FRONT
		_effects.append(_ring(cue_id, hammer.center, radius, tick, tick + 1))
		if radius == hammer.wave_radius:
			if not hammer.delivery.finish():
				return false
			_hammers.remove_at(index)
	return true


func _admit_hammer(hammer: Hammer, contacts: RealmGeometry.SweepCandidates, tick: int,
		stage: CombatAction.Stage, reference_radius: float) -> bool:
	var hits: Array[RealmGeometry.Contact] = []
	if not _sample_hammer_hits(hammer.center, contacts, hits):
		return false
	var edge_hits: Dictionary[StringName, bool] = {}
	if reference_radius > 0.0 and not hits.is_empty():
		var reference := _geometry.certify_circle_snapshot(_geometry.realm_id,
			hammer.center, reference_radius, _hostiles, _actor)
		var interior: Array[RealmGeometry.Contact] = []
		if not _sample_hammer_hits(hammer.center, reference, interior):
			return false
		edge_hits = _added_coverage(hits, interior)
	for contact: RealmGeometry.Contact in hits:
		var target := _living_target(contact.entity)
		var at := _geometry.circle_center(contact.entity, contact.shape)
		var result := hammer.delivery.admit(tick, contact, target.life, true, 0, at, null, stage,
			edge_hits.has(contact.entity))
		if result not in [CombatDelivery.Result.ADMITTED, CombatDelivery.Result.CADENCE]:
			return false
	return true


func _sample_hammer_hits(center: RealmSweep.Point, contacts: RealmGeometry.SweepCandidates,
		hits: Array[RealmGeometry.Contact]) -> bool:
	if not _certified(contacts):
		return false
	for contact: RealmGeometry.Contact in contacts.contacts:
		var target := _living_target(contact.entity)
		if target == null or not target.ground_reachable or target.prevents_hit:
			continue
		var at := _geometry.circle_center(contact.entity, contact.shape)
		var cover := _blockers_between(center, at)
		if not _certified(cover):
			return false
		if cover.contacts.is_empty():
			hits.append(contact)
	return true


func _instant_delivery(action: CombatAction, tick: int, contacts: Array[RealmGeometry.Contact],
		echo_commitment: String = "", object_hits: Array[RealmGeometry.Contact] = [],
		edge_hits: Dictionary[StringName, bool] = {}) -> Attempt:
	var delivery := (CombatDelivery.activate(_kernel, action, _geometry.realm_id, 0, true) if echo_commitment.is_empty()
		else CombatDelivery.release_weapon_echo(_kernel, echo_commitment, action.source, _geometry.realm_id, tick))
	if delivery == null:
		return Attempt.REJECTED
	if not _admit_all(delivery, contacts, tick, edge_hits) or not delivery.finish():
		return Attempt.FAULT
	if not object_hits.is_empty() and not _objects.stage_paid_strike(action, object_hits):
		return Attempt.FAULT
	return Attempt.COMMITTED


func _admit_all(delivery: CombatDelivery, contacts: Array[RealmGeometry.Contact], tick: int,
		edge_hits: Dictionary[StringName, bool] = {}) -> bool:
	for contact: RealmGeometry.Contact in contacts:
		var target := _living_target(contact.entity)
		if target == null:
			continue
		var hostile := (contact.category & _hostiles) != 0
		var result := delivery.admit(tick, contact, target.life, hostile, 0, null, null,
			CombatAction.Stage.PRIMARY, hostile and edge_hits.has(contact.entity))
		if result not in [CombatDelivery.Result.ADMITTED, CombatDelivery.Result.CADENCE]:
			return false
	return true


func _living_target(id: StringName) -> CombatantState:
	var actor := _kernel.actor_snapshot(id)
	return actor if actor != null and actor.realm == _geometry.realm_id and actor.is_alive() else null


func _decay(tick: int) -> bool:
	if _hero != StarterCombatRules.UNDYING:
		return true
	var actor := _kernel.actor_snapshot(_actor)
	if actor == null:
		return false
	for layer: CombatantState.Barrier in actor.barriers:
		if layer.id == StarterCombatRules.SIPHON and layer.expires != null and tick < layer.expires.tick:
			var elapsed := tick - (layer.expires.tick - _rules.siphon_lifetime)
			if elapsed > 0 and elapsed % _rules.siphon_decay_interval == 0:
				return _kernel.adjust_barrier(_actor, actor.life, layer.id, layer.generation,
					CombatKernel.BarrierAdjustment.DECAY, Quantity.from_count(1)) != null
	return true


func _blockers_between(start: RealmSweep.Point, finish: RealmSweep.Point,
		except_entity: StringName = &"") -> RealmGeometry.SweepCandidates:
	return _geometry.certify_frozen_path(_geometry.realm_id, start, finish, 0.0, _blockers,
		_actor if except_entity.is_empty() else except_entity)


func _open_tick(tick: int) -> bool:
	return tick > 0 and tick < RunAuthority.MAX_TICK - 12 and (_last_tick < 0 or tick == _last_tick + 1)


func _action(source: CombatantState, tick: int, slot: int, family: StringName, damage: int, cooldown: int,
		kind: CombatAction.Damage) -> CombatAction:
	var result := CombatAction.new()
	result.source = source.id
	result.source_life = source.life
	result.family = family
	result.cooldown = WEAPON_COOLDOWN if slot == 0 else family
	result.cooldown_ticks = cooldown
	result.origin = CombatOrigin.new()
	result.origin.owner = source.owner
	result.origin.owner_life = source.life
	result.origin.provenance = source.provenance
	result.origin.source_slot = slot
	result.origin.activation = tick
	result.origin.committed_at = CombatInstant.at_tick(tick)
	var component := CombatAction.Component.new()
	component.kind = kind
	component.base = Quantity.from_count(damage)
	if _damage_multiplier != null:
		component.base = component.base.multiply(_damage_multiplier)
	result.components.append(component)
	return result


static func _certified(contacts: RealmGeometry.SweepCandidates) -> bool:
	return contacts != null and contacts.unresolved.is_empty()


static func _offset(point: RealmSweep.Point, direction: RealmSweep.Point, units: float) -> RealmSweep.Point:
	return RealmSweep.Point.new(point.x + direction.x * units, point.y + direction.y * units)


static func _ring(id: StringName, at: RealmSweep.Point, radius: float, impact: int, ends: int) -> Cue:
	var result := Cue.new()
	result.id = id
	result.position = at
	result.reach = radius
	result.impact = impact
	result.ends = ends
	return result


static func _copy_cue(cue: Cue) -> Cue:
	var result := _ring(cue.id, PlayerControlState.copy_point(cue.position), cue.reach, cue.impact, cue.ends)
	if cue.visibility_sample != null:
		result.visibility_sample = PlayerControlState.copy_point(cue.visibility_sample)
	result.half_angle = cue.half_angle
	result.radius = cue.radius
	result.heading = PlayerControlState.copy_point(cue.heading) if cue.heading != null else null
	return result
