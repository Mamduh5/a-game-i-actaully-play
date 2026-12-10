class_name WorldActivity
extends RefCounted
## Host-side world work. A registered realm steps on every authoritative
## tick. Observer state has no input to spawning, decisions or delivery.

const ACTORS := 2
const GROUND_DISTANCE_SCALE := 1024
const TIER_TICKS := 120 * RunParty.LOGICAL_HZ
const FOUNDRY_FLAME_VENT := &"ancient_foundry/flame_vent"
const FLAME_VENT_RADIUS := 32.0
const FLAME_VENT_WARNING := 90
const FLAME_VENT_PERIOD := 30 * RunParty.LOGICAL_HZ
const FLAME_VENT_DAMAGE := 8
const CITADEL_COLLAPSE := &"fallen_citadel/structural_collapse"
const CITADEL_COLLAPSE_RADIUS := 30.0
const CITADEL_COLLAPSE_FIRST_WARNING := RunParty.COLLAPSE_TICK + 12 * RunParty.LOGICAL_HZ
const CITADEL_COLLAPSE_WARNING := 2 * RunParty.LOGICAL_HZ
const CITADEL_COLLAPSE_PERIOD := 42 * RunParty.LOGICAL_HZ
const CITADEL_COLLAPSE_DAMAGE := 12

const HUNTER_WARNING := 3 * RunParty.LOGICAL_HZ
const UNRAVELLING_FIRST_ARRIVAL := 8 * 60 * RunParty.LOGICAL_HZ
const UNRAVELLING_GROWTH := 15 * 60 * RunParty.LOGICAL_HZ
const UNRAVELLING_LATE_CADENCE := 22 * 60 * RunParty.LOGICAL_HZ
const UNRAVELLING_PERIOD := 6 * 60 * RunParty.LOGICAL_HZ
const ERASURE_PERIOD := 210 * RunParty.LOGICAL_HZ

enum MotionResult { BOUNDARY, CONTACT, FAULT }
enum HunterKind { NONE, UNRAVELLING, ERASURE }

const HUNTER_SOURCES := {
	HunterKind.UNRAVELLING: &"hunter/unravelling",
	HunterKind.ERASURE: &"hunter/erasure",
}

class SourcePressure:
	var maximum_living: int
	var added_living_per_tier: int
	var minimum_period: int
	var frequency_basis_points_per_tier: int

	func copy() -> SourcePressure:
		var result := SourcePressure.new()
		result.maximum_living = maximum_living
		result.added_living_per_tier = added_living_per_tier
		result.minimum_period = minimum_period
		result.frequency_basis_points_per_tier = frequency_basis_points_per_tier
		return result

class PopulationLimit:
	var base_living: int
	var maximum_living: int
	var added_living_per_tier: int

	func is_valid() -> bool:
		return base_living > 0 and maximum_living >= base_living and added_living_per_tier >= 0

	func copy() -> PopulationLimit:
		var result := PopulationLimit.new()
		result.base_living = base_living
		result.maximum_living = maximum_living
		result.added_living_per_tier = added_living_per_tier
		return result

class SpawnSite:
	var id: StringName
	var realm: StringName
	var rules: WorldEnemy.Rules
	var positions: Array[RealmSweep.Point] = []
	var first_tick: int
	var period: int
	var limit: int
	## A zero duration preserves the reference fixtures' original schedule.
	var warning_ticks: int
	var pressure: SourcePressure
	var hunter_kind := HunterKind.NONE

class Schedule:
	var site: SpawnSite
	var next: int
	var members: Array[StringName] = []
	var announced: RealmSweep.Point
	var population_full := false

class GroundTravel:
	var first_tick: int
	var last_tick: int
	var position: RealmSweep.Point
	var distance: int

class CollapseStrike:
	var cause: StringName
	var state_key: StringName
	var center: RealmSweep.Point
	var radius: float
	var warning_ticks: int
	var base_period: int
	var damage: Quantity
	var kind: CombatAction.Damage
	var due: int
	var tier: int

class Frame:
	var tick: int
	var spawns: Array[Array] = []
	var combat: Array[CombatKernel.WaveResult] = []
	var terminal: CombatKernel.Terminal
	var airborne: Dictionary[StringName, bool] = {}
	var near_misses: Dictionary[StringName, bool] = {}
	var ground_evasions: Array[WorldEnemy.GroundEvasion] = []
	var object_results: Array[WorldObjectField.Resolution] = []
	var formation_pulses: Array[WorldExploration.FormationPulse] = []
	var _motion_cursor: float
	var _object_motion: Dictionary[StringName, WorldObjectField.LiveMotion] = {}
	var _tick_contacts: Dictionary[StringName, WorldObjectField.ContactClaims] = {}

var _kernel: CombatKernel
var _random: RunRandom
var _realms: Dictionary[StringName, WorldExploration] = {}
var _object_fields: Dictionary[StringName, WorldObjectField] = {}
var _enemies: Dictionary[StringName, WorldEnemy] = {}
var _players: Dictionary[StringName, float] = {}
var _ground_travel: Dictionary[StringName, GroundTravel] = {}
var _closed_airborne: Dictionary[StringName, bool] = {}
var _guardians: Dictionary[StringName, bool] = {}
var _sites: Dictionary[StringName, Schedule] = {}
var _defeated_lives: Dictionary[StringName, int] = {}
var _actor_mask := ACTORS
var _frame: Frame
var _decisions_opened := false
var _tick: int
var _fault: StringName
var _storage_wait: bool
var _terminal: CombatKernel.Terminal
var _arena_phase := false
var _party_hp: Quantity
var _party_damage: Quantity
var _party_reinforcement: Quantity
var _world_population: PopulationLimit
var _regional_population: Dictionary[StringName, PopulationLimit] = {}
var _ordinary_spawn_regions: Dictionary[StringName, StringName] = {}
var _world_hp: QuantityFraction
var _world_tier: int
var _collapse_strikes: Dictionary[StringName, CollapseStrike] = {}


func _init(kernel: CombatKernel, seed_value: int) -> void:
	_kernel = kernel
	_random = RunRandom.new(seed_value)


## The original initialized roster supplies the factors before the first spawn.
func enable_enemy_scaling(initialized_players: int) -> bool:
	if (initialized_players < 1 or _kernel == null or _kernel.arena_started() or _party_hp != null
			or _tick != 0 or _frame != null or not _enemies.is_empty() or not _fault.is_empty()):
		return false
	var extra := Quantity.from_count(initialized_players - 1)
	var one := Quantity.from_count(1)
	_party_hp = one.add(extra.multiply(Quantity.from_count(5, 1)))
	_party_damage = one.add(extra.multiply(Quantity.from_count(1, 1)))
	_party_reinforcement = one.add(extra.multiply(Quantity.from_count(25, 2)))
	_world_hp = QuantityFraction.from_amount(one)
	return true


## Install authored allowances before placing the starting population.
func configure_population_limits(world: PopulationLimit, regions: Dictionary[StringName, PopulationLimit]) -> bool:
	if (_party_reinforcement == null or _world_population != null or _tick != 0
			or _frame != null or not _enemies.is_empty() or not _sites.is_empty()
			or not _fault.is_empty() or world == null or not world.is_valid()):
		return false
	var retained: Dictionary[StringName, PopulationLimit] = {}
	for region: StringName in regions:
		var limit := regions[region]
		if region not in WorldTopology.REGIONS or limit == null or not limit.is_valid():
			return false
		retained[region] = limit.copy()
	_world_population = world.copy()
	_regional_population = retained
	return true


func register_realm(exploration: WorldExploration, objects: WorldObjectField = null) -> bool:
	if (_kernel == null or exploration == null or exploration.geometry() == null
			or _kernel.arena_started() or _frame != null or not _fault.is_empty()):
		return false
	var geometry := exploration.geometry()
	if (_realms.has(geometry.realm_id) or (objects != null and not objects.uses_geometry(geometry))
			or not _kernel.attach_geometry(geometry, WorldExploration.BLOCKER)):
		return false
	_realms[geometry.realm_id] = exploration
	if objects != null:
		_object_fields[geometry.realm_id] = objects
	return true


func schedule_foundry_vent(center: RealmSweep.Point) -> bool:
	return _schedule_collapse_strike(FOUNDRY_FLAME_VENT, &"foundry_flame_vent", center,
		FLAME_VENT_RADIUS, RunParty.COLLAPSE_TICK, FLAME_VENT_WARNING, FLAME_VENT_PERIOD,
		FLAME_VENT_DAMAGE, CombatAction.Damage.MAGICAL)


func schedule_citadel_collapse(center: RealmSweep.Point) -> bool:
	return _schedule_collapse_strike(CITADEL_COLLAPSE, &"citadel_structural_collapse", center,
		CITADEL_COLLAPSE_RADIUS, CITADEL_COLLAPSE_FIRST_WARNING, CITADEL_COLLAPSE_WARNING,
		CITADEL_COLLAPSE_PERIOD, CITADEL_COLLAPSE_DAMAGE, CombatAction.Damage.PHYSICAL)


func _schedule_collapse_strike(cause: StringName, state_key: StringName, center: RealmSweep.Point,
		radius: float, first_warning: int, warning_ticks: int, base_period: int,
		damage: int, kind: CombatAction.Damage) -> bool:
	if (_tick != 0 or _frame != null or _collapse_strikes.has(cause) or center == null
			or not is_finite(center.x) or not is_finite(center.y) or not _realms.has(WorldTopology.OVERWORLD)):
		return false
	var geometry := _realms[WorldTopology.OVERWORLD].geometry()
	var proof := geometry.certify_circle_snapshot(WorldTopology.OVERWORLD, center, radius, WorldExploration.BLOCKER)
	if proof == null or not proof.unresolved.is_empty() or not proof.contacts.is_empty():
		return false
	var strike := CollapseStrike.new()
	strike.cause = cause
	strike.state_key = state_key
	strike.center = RealmSweep.Point.new(center.x, center.y)
	strike.radius = radius
	strike.warning_ticks = warning_ticks
	strike.base_period = base_period
	strike.damage = Quantity.from_count(damage)
	strike.kind = kind
	strike.due = first_warning + warning_ticks
	_collapse_strikes[cause] = strike
	return true


## Preserve the fixed-step and storage cursors. The kernel has already
## committed the transfer and retired the old realm's deliveries.
func enter_arena() -> bool:
	if (_kernel == null or not _kernel.arena_started() or _arena_phase
			or _frame != null or _terminal != CombatKernel.Terminal.ACTIVE or not _fault.is_empty()):
		return false
	_realms.clear()
	_object_fields.clear()
	_enemies.clear()
	_sites.clear()
	_defeated_lives.clear()
	_ordinary_spawn_regions.clear()
	_collapse_strikes.clear()
	_arena_phase = true
	return true


func track_player(id: StringName, close_call_margin: float = 0.0) -> bool:
	if (_kernel == null or _kernel.arena_started() or _enemies.has(id) or _players.has(id)
			or _frame != null or not is_finite(close_call_margin) or close_call_margin < 0.0):
		return false
	var actor := _kernel.actor_snapshot(id)
	if actor == null or actor.provenance != CombatOrigin.Provenance.SEAT or not actor.controller.is_empty():
		return false
	var realm: WorldExploration = _realms.get(actor.realm)
	if realm == null:
		return false
	var category := realm.geometry().circle_category(id, 0)
	if category <= 0 or (category & WorldExploration.BLOCKER) != 0:
		return false
	_players[id] = close_call_margin
	_actor_mask |= category
	return true


func introduce_enemy(id: StringName, realm: StringName, rules: WorldEnemy.Rules, at: RealmSweep.Point) -> bool:
	return (_frame == null and _fault.is_empty() and (_tick == 0 or not _budgeted_ordinary(realm, rules))
		and _spawn(id, realm, rules, at))


func track_guardian(id: StringName) -> bool:
	if _kernel == null or _frame != null or id.is_empty() or _guardians.has(id) or _kernel.actor_vitals(id) != null:
		return false
	_guardians[id] = true
	_actor_mask |= LivingGuardian.BODY
	return true


## An authorized resurrection names the specific closed corpse. Retain
## faction, stable spawn identity and any old paid delivery.
func has_enemy(id: StringName) -> bool:
	return _enemies.has(id)


func elite_or_boss(id: StringName) -> bool:
	var enemy: WorldEnemy = _enemies.get(id)
	return enemy != null and enemy.rank() in [WorldEnemy.Rank.ELITE, WorldEnemy.Rank.BOSS]


func reanimate(id: StringName, life: int, fraction: Quantity, recovery_ticks: int) -> bool:
	if (_kernel == null or _kernel.arena_started() or _frame != null or not _fault.is_empty() or _tick == 0 or not _enemies.has(id)
			or _defeated_lives.get(id, 0) != life or recovery_ticks <= 0
			or recovery_ticks > RunAuthority.MAX_TICK - _tick):
		return false
	for plan: Schedule in _sites.values():
		if (plan.site.hunter_kind != HunterKind.NONE and id in plan.members
				and not _site_has_capacity(plan, _tick)):
			return false
	if not _kernel.reanimate_spawn(id, life, CombatInstant.at_tick(_tick), fraction):
		return false
	_enemies[id].start_reanimated_life(_tick + recovery_ticks)
	return true


static func hunter_site(kind: HunterKind, rules: WorldEnemy.Rules,
		positions: Array[RealmSweep.Point]) -> SpawnSite:
	if not HUNTER_SOURCES.has(kind):
		return null
	var site := SpawnSite.new()
	site.id = HUNTER_SOURCES[kind]
	site.realm = WorldTopology.OVERWORLD
	site.rules = rules
	site.positions = positions
	site.hunter_kind = kind
	site.warning_ticks = HUNTER_WARNING
	site.limit = 1
	if kind == HunterKind.UNRAVELLING:
		site.first_tick = UNRAVELLING_FIRST_ARRIVAL
		site.period = UNRAVELLING_PERIOD
	else:
		site.first_tick = RunParty.COLLAPSE_TICK + HUNTER_WARNING
		site.period = ERASURE_PERIOD
	return site


func schedule_spawn(site: SpawnSite) -> bool:
	if (_kernel == null or _kernel.arena_started() or site == null or site.id.is_empty()
			or _sites.has(site.id) or not _realms.has(site.realm)
			or site.first_tick <= _tick or site.first_tick > RunAuthority.MAX_TICK or site.period <= 0
			or site.warning_ticks < 0 or site.warning_ticks >= site.first_tick - _tick
			or site.warning_ticks >= site.period
			or site.limit <= 0 or site.rules == null or not site.rules.is_valid() or site.positions.is_empty()
			or _frame != null or not _fault.is_empty()):
		return false
	if site.hunter_kind != HunterKind.NONE:
		if (_tick != 0 or _world_hp == null or not site.rules.hunter or site.realm != WorldTopology.OVERWORLD
				or site.id != HUNTER_SOURCES.get(site.hunter_kind, &"") or site.warning_ticks != HUNTER_WARNING
				or (site.hunter_kind == HunterKind.ERASURE
					and site.first_tick - site.warning_ticks < RunParty.COLLAPSE_TICK)):
			return false
	elif site.id in HUNTER_SOURCES.values():
		return false
	if _budgeted_ordinary(site.realm, site.rules) and site.warning_ticks == 0:
		return false
	var saved := SpawnSite.new()
	saved.id = site.id
	saved.realm = site.realm
	saved.rules = site.rules.copy()
	saved.first_tick = site.first_tick
	saved.period = site.period
	saved.limit = site.limit
	saved.warning_ticks = site.warning_ticks
	saved.hunter_kind = site.hunter_kind
	if site.pressure != null:
		if (_party_reinforcement == null or site.rules.hunter or site.rules.rank != WorldEnemy.Rank.ORDINARY
				or site.warning_ticks == 0 or site.pressure.maximum_living < site.limit
				or site.pressure.added_living_per_tier < 0
				or site.pressure.minimum_period <= site.warning_ticks or site.pressure.minimum_period > site.period
				or site.pressure.frequency_basis_points_per_tier < 0):
			return false
		saved.pressure = site.pressure.copy()
	var floor_state := _realms[site.realm]
	for point: RealmSweep.Point in site.positions:
		var module := floor_state.module_at(point)
		if module.is_empty():
			return false
		if site.hunter_kind != HunterKind.NONE:
			# Spawn inside core modules so gateway approaches and region seams stay open.
			if module not in WorldTopology.ANCHORS:
				return false
			var clear := floor_state.geometry().certify_circle_snapshot(
				site.realm, point, site.rules.radius, WorldExploration.BLOCKER)
			if clear == null or not clear.contacts.is_empty() or not clear.unresolved.is_empty():
				return false
		saved.positions.append(RealmSweep.Point.new(point.x, point.y))
	var schedule := Schedule.new()
	schedule.site = saved
	schedule.next = saved.first_tick
	_sites[site.id] = schedule
	return true


## A caller retains its open input cursor across a storage wait. Resume with
## the same tick to avoid redoing decisions, releases and spawn opportunities.
func advance(tick: int, authority: RunAuthority = null, play: Callable = Callable(),
		settled: Callable = Callable(), admit_spawn: Callable = Callable(), after_arrivals: Callable = Callable()) -> Frame:
	_storage_wait = false
	if (_kernel == null or _kernel.arena_started() != _arena_phase or not _fault.is_empty()
			or tick != _tick + 1 or tick > RunAuthority.MAX_TICK
			or _terminal != CombatKernel.Terminal.ACTIVE):
		return null
	if authority != null and not authority.can_open_earning_group():
		_storage_wait = true
		return null
	var now := CombatInstant.at_tick(tick)
	if _frame == null:
		_frame = Frame.new()
		_frame.tick = tick
	if not _decisions_opened:
		if not _drain(now, authority, false, settled):
			return null
		if _frame.terminal != CombatKernel.Terminal.ACTIVE:
			return _finish_frame(tick)
		if not _advance_enemy_scaling(tick):
			_fault = &"world_scaling"
			return null
		for floor_state: WorldExploration in _realms.values():
			if not floor_state.expire_formations(tick):
				_fault = &"formation_expiry"
				return null
		if play.is_valid() and not play.call():
			_fault = &"player_turn"
			return null
		_spawn_due(tick, admit_spawn)
		if not _fault.is_empty():
			return null
		if after_arrivals.is_valid() and not after_arrivals.call():
			_fault = &"player_turn"
			return null
		var likeness := _subjects()
		var ids := _sorted(_enemies.keys())
		var due: Array[StringName] = []
		for id: StringName in ids:
			var place: WorldEnemy.Subject = likeness.get(id)
			if place == null or not _enemies[id].decide(_kernel, _realms[place.realm], likeness, tick):
				_fault = &"world_decision"
				return null
			if _enemies[id].release_due(tick):
				due.append(id)
		# Decisions only move bodies and commit strikes. Release reads the
		# latest poses from geometry and keeps the original life sample.
		for id: StringName in due:
			var place: WorldEnemy.Subject = likeness.get(id)
			if place == null or not _enemies[id].release(_kernel, _realms[place.realm].geometry(),
					likeness, tick, WorldExploration.BLOCKER, _actor_mask, _frame.near_misses, _frame.ground_evasions,
					_object_fields.get(place.realm)):
				_fault = &"world_delivery"
				return null
		_decisions_opened = true
		if not _settle_tick_contacts(now) or not _release_formation_pulses(now):
			_fault = &"world_object_contact"
			return null
		for strike: CollapseStrike in _collapse_strikes.values():
			if not _advance_collapse_strike(strike, now):
				_fault = strike.state_key
				return null
	if not _drain(now, authority, true, settled):
		return null
	var expiry := _kernel.advance_survival(now)
	if expiry.result == CombatKernel.Result.INTERRUPTED:
		_fault = expiry.fault
		return null
	if expiry.result == CombatKernel.Result.CLOSED and not expiry.ended_barriers.is_empty():
		_frame.combat.append(expiry)
	return _finish_frame(tick)


func _finish_frame(tick: int) -> Frame:
	_tick = tick
	var result := _frame
	_closed_airborne = result.airborne.duplicate()
	_terminal = result.terminal
	_frame = null
	_decisions_opened = false
	return result


func _drain(now: CombatInstant, authority: RunAuthority, inclusive: bool, settled: Callable) -> bool:
	var realms := _sorted(_object_fields.keys())
	while true:
		var due := _kernel.next_due()
		if due == null and _kernel.pending_count() > 0:
			_fault = &"world_combat_order"
			return false
		var impulse_realms: Array[StringName] = []
		var reaction_realms: Array[StringName] = []
		for realm: StringName in realms:
			var field := _object_fields[realm]
			if not field.has_wave_impulses():
				continue
			var arrival := field.next_wave_impulse()
			var order := arrival.order_against(due) if arrival != null and due != null else RealmCircleTime.Order.BEFORE
			if arrival == null or order == RealmCircleTime.Order.UNRESOLVED:
				_fault = &"world_object_order"
				return false
			if order == RealmCircleTime.Order.BEFORE:
				due = arrival
				impulse_realms.clear()
			if order in [RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]:
				impulse_realms.append(realm)
		for realm: StringName in realms:
			var field := _object_fields[realm]
			if field.pending_count() == 0:
				continue
			var arrival := field.next_reaction()
			var order := arrival.order_against(due) if arrival != null and due != null else RealmCircleTime.Order.BEFORE
			if arrival == null or order == RealmCircleTime.Order.UNRESOLVED:
				_fault = &"world_object_order"
				return false
			if order == RealmCircleTime.Order.BEFORE:
				due = arrival
				impulse_realms.clear()
				reaction_realms.clear()
			if order in [RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]:
				reaction_realms.append(realm)
		if not inclusive and _frame._motion_cursor < 1.0:
			match _move_to_next_boundary(now, due, realms):
				MotionResult.FAULT:
					_fault = &"world_object_motion"
					return false
				MotionResult.CONTACT:
					continue
		if due == null:
			return true
		var boundary := due.order_against(now)
		if boundary == RealmCircleTime.Order.UNRESOLVED:
			_fault = &"world_combat_order" if impulse_realms.is_empty() else &"world_object_order"
			return false
		if boundary == RealmCircleTime.Order.AFTER or (not inclusive and boundary == RealmCircleTime.Order.SAME
				and impulse_realms.is_empty()):
			return true
		# Tied, already sampled impulses change momentum before combat at this instant.
		if not impulse_realms.is_empty():
			for realm: StringName in impulse_realms:
				if not _object_fields[realm].settle_wave_impulses(due):
					_fault = &"world_object_impulse"
					return false
			continue
		if not reaction_realms.is_empty():
			for realm: StringName in reaction_realms:
				var reaction := _object_fields[realm].settle_reactions(due)
				if reaction == null:
					_fault = &"world_object_reaction"
					return false
				if not _post_environment(realm, due, reaction):
					_fault = &"world_creature_reaction"
					return false
				_frame.object_results.append(reaction)
			continue
		var closed := _kernel.resolve_next(due, 8, authority)
		match closed.result:
			CombatKernel.Result.CLOSED:
				_frame.combat.append(closed)
				_charge_owned_formation_contacts(closed)
				for hit: CombatKernel.Hit in closed.eliminations:
					if _enemies.has(hit.target):
						_defeated_lives[hit.target] = hit.target_life
				if settled.is_valid() and not settled.call(closed):
					_fault = &"combat_observer"
					return false
				if _kernel.terminal != CombatKernel.Terminal.ACTIVE:
					_frame.terminal = _kernel.terminal
					return true
			CombatKernel.Result.WAITING, CombatKernel.Result.IDLE:
				return true
			CombatKernel.Result.YIELDED:
				continue
			CombatKernel.Result.STORAGE_WAIT:
				_storage_wait = true
				return false
			_:
				_fault = closed.fault
				return false
	return false


func _charge_owned_formation_contacts(closed: CombatKernel.WaveResult) -> void:
	for hit: CombatKernel.Hit in closed.hits:
		if (hit.displacement == null or not hit.hostile or hit.origin.provenance != CombatOrigin.Provenance.SEAT
				or not _enemies.has(hit.target)):
			continue
		var target := _kernel.actor_snapshot(hit.target)
		var floor_state: WorldExploration = _realms.get(target.realm) if target != null else null
		if floor_state == null or not floor_state.has_formation_members():
			continue
		var reached: Dictionary[StringName, bool] = {}
		for contact: RealmGeometry.Contact in hit.displacement.stopped_by:
			if (not reached.has(contact.entity) and floor_state.formation_owner(contact.entity) == hit.origin.owner
					and contact.normal_approach * contact.proof.earliest >= LivingFormation.RESONANCE_MIN_APPROACH):
				floor_state.charge_formation(contact.entity, closed.due)
				reached[contact.entity] = true


## The frame owns this interval across storage waits. Select the exact
## event and publish the safe represented poses before admitting its work.
func _move_to_next_boundary(now: CombatInstant, fixed: CombatInstant, realms: Array[StringName]) -> MotionResult:
	var start_tick := now.tick - 1
	var selected := now
	if fixed != null:
		match fixed.order_against(now):
			RealmCircleTime.Order.BEFORE: selected = fixed
			RealmCircleTime.Order.UNRESOLVED: return MotionResult.FAULT
		if selected.tick < start_tick:
			return MotionResult.BOUNDARY
		if selected == fixed and selected.tick == start_tick and selected.proof_snapshot().earliest <= _frame._motion_cursor:
			return MotionResult.BOUNDARY
	var plans: Dictionary[StringName, WorldObjectField.MotionInterval] = {}
	for realm: StringName in realms:
		var field := _object_fields[realm]
		if not field.has_movable_placements() and not field.has_projectile_steps():
			continue
		if not _frame._object_motion.has(realm):
			_frame._object_motion[realm] = WorldObjectField.LiveMotion.new()
		var plan := field.plan_motion_interval(start_tick, _frame._motion_cursor, 1.0,
			_frame._object_motion[realm], _kinetic_contact, _kernel)
		if plan == null:
			return MotionResult.FAULT
		plans[realm] = plan
		for arrival: CombatInstant in [plan.due, plan.projectile_due]:
			if arrival == null:
				continue
			match arrival.order_against(selected):
				RealmCircleTime.Order.UNRESOLVED: return MotionResult.FAULT
				RealmCircleTime.Order.BEFORE: selected = arrival
	if plans.is_empty():
		_frame._motion_cursor = 1.0
		return MotionResult.BOUNDARY
	var at := selected.proof_snapshot()
	var through := 1.0 if selected.tick == now.tick else at.earliest
	var contacted := false
	for realm: StringName in plans:
		var plan := plans[realm]
		var physical := plan.due != null and plan.due.order_against(selected) == RealmCircleTime.Order.SAME
		var projectile := plan.projectile_due != null and plan.projectile_due.order_against(selected) == RealmCircleTime.Order.SAME
		if not physical and not projectile and through <= _frame._motion_cursor:
			continue
		contacted = contacted or physical or projectile
		var bodies: Dictionary[StringName, WorldMomentum] = {}
		var gathered: WorldObjectField.ContactClaims
		if physical:
			bodies = _contact_bodies(plan)
		if projectile or (physical and selected.tick == now.tick):
			gathered = WorldObjectField.ContactClaims.new()
			gathered.at = selected
		var field := _object_fields[realm]
		var result := field.settle_motion_boundary(plan, through, selected,
			physical, _frame._object_motion[realm], bodies, gathered)
		if not _record_object_result(realm, selected, result):
			return MotionResult.FAULT
		if projectile and not field.settle_projectile_contacts(plan, selected, gathered):
			return MotionResult.FAULT
		if gathered != null:
			if selected.tick == now.tick:
				_frame._tick_contacts[realm] = gathered
			elif not _record_object_result(realm, selected, field.settle_contact_boundary(selected, gathered)):
				return MotionResult.FAULT
	var upper := 1.0 if selected.tick == now.tick else at.latest
	_frame._motion_cursor = maxf(_frame._motion_cursor, upper)
	if _frame._motion_cursor == 1.0:
		for realm: StringName in _frame._object_motion:
			if not _object_fields[realm].finish_projectile_interval(start_tick):
				return MotionResult.FAULT
			_object_fields[realm].finish_live_motion(start_tick, _frame._object_motion[realm])
	return MotionResult.CONTACT if contacted else MotionResult.BOUNDARY


## Exact endpoint contacts, due reactions and paid opening strikes close once.
## Newly triggered immediate descendants still drain before combat publishes.
func _settle_tick_contacts(now: CombatInstant) -> bool:
	for realm: StringName in _sorted(_object_fields.keys()):
		var field := _object_fields[realm]
		var endpoint: WorldObjectField.ContactClaims = _frame._tick_contacts.get(realm)
		if field.has_projectile_steps():
			if endpoint == null:
				endpoint = WorldObjectField.ContactClaims.new()
				endpoint.at = now
			if not field.gather_opening_projectiles(now, _kernel, endpoint):
				return false
		if not _record_object_result(realm, now, field.settle_contact_boundary(now, endpoint)):
			return false
	return true


func _record_object_result(realm: StringName, due: CombatInstant, result: WorldObjectField.Resolution) -> bool:
	if result == null or not result.unsettled.is_empty() or not _post_environment(realm, due, result):
		return false
	if not result.damage.is_empty() or not result.creature_impacts.is_empty() or not result.creature_effects.is_empty():
		_frame.object_results.append(result)
	return true


func _release_formation_pulses(now: CombatInstant) -> bool:
	for realm: StringName in _sorted(_realms.keys()):
		var floor_state := _realms[realm]
		var pulses := floor_state.take_formation_pulses(now.tick)
		if pulses.is_empty():
			continue
		var geometry := floor_state.geometry()
		var contacts: Array[CombatKernel.EnvironmentalContact] = []
		for pulse: WorldExploration.FormationPulse in pulses:
			var proof := geometry.certify_circle_snapshot(realm, pulse.center,
				LivingFormation.RESONANCE_RADIUS, _actor_mask)
			if proof == null or not proof.unresolved.is_empty():
				return false
			var reached: Dictionary[StringName, bool] = {}
			for contact: RealmGeometry.Contact in proof.contacts:
				if reached.has(contact.entity) or _environment_target(contact.entity, realm, pulse.origin, now) == null:
					continue
				var member := geometry.circle_center(contact.entity, contact.shape)
				var sight := geometry.certify_frozen_path(realm, pulse.center, member, 0.0,
					WorldExploration.BLOCKER, pulse.member)
				if sight == null or not sight.unresolved.is_empty():
					return false
				if sight.contacts.is_empty():
					contacts.append(_environment_contact(pulse.member, contact, pulse.origin, &"",
						CombatAction.Damage.MAGICAL, Quantity.from_count(LivingFormation.RESONANCE_DAMAGE)))
					reached[contact.entity] = true
		if not contacts.is_empty() and not _kernel.admit_environment(geometry, now, contacts):
			return false
		_frame.formation_pulses.append_array(pulses)
	return true


func _advance_collapse_strike(strike: CollapseStrike, now: CombatInstant) -> bool:
	if strike.due == 0:
		return true
	if now.tick == strike.due - strike.warning_ticks:
		strike.tier = RunParty.collapse_tier_at(now.tick)
	if now.tick != strike.due:
		return true
	var realm := WorldTopology.OVERWORLD
	var geometry := _realms[realm].geometry()
	var proof := geometry.certify_circle_snapshot(realm, strike.center, strike.radius, _actor_mask)
	if strike.tier < 1 or proof == null or not proof.unresolved.is_empty():
		return false
	var reached: Dictionary[StringName, bool] = {}
	var contacts: Array[CombatKernel.EnvironmentalContact] = []
	for contact: RealmGeometry.Contact in proof.contacts:
		if reached.has(contact.entity) or _environment_target(contact.entity, realm, null, now) == null:
			continue
		reached[contact.entity] = true
		var effect := _environment_contact(strike.cause, contact, null, strike.cause, strike.kind, strike.damage)
		effect.collapse_damage_tier = strike.tier
		contacts.append(effect)
	if not contacts.is_empty() and not _kernel.admit_environment(geometry, now, contacts):
		return false
	var frequency := 10_000 + 1_250 * mini(strike.tier - 1, 8)
	@warning_ignore("integer_division")
	var period := (strike.base_period * 10_000 + frequency - 1) / frequency
	strike.due = now.tick + period if now.tick <= RunAuthority.MAX_TICK - period else 0
	strike.tier = 0
	return true


func _kinetic_contact(id: StringName) -> bool:
	var actor := _kernel.actor_snapshot(id)
	return (actor == null or not actor.is_alive()
		or (actor.ground_reachable and not actor.prevents_hit and not _closed_airborne.has(id)))


func _contact_bodies(plan: WorldObjectField.MotionInterval) -> Dictionary[StringName, WorldMomentum]:
	var bodies: Dictionary[StringName, WorldMomentum] = {}
	for member: WorldObjectField.MotionContact in plan.contacts:
		var id := member.contact.entity
		if not bodies.has(id):
			var target := _kernel.actor_snapshot(id)
			if target != null and target.is_alive():
				bodies[id] = WorldMomentum.create(target.effective_mass, target.displacement_resistance)
	return bodies


func _post_environment(realm: StringName, due: CombatInstant, result: WorldObjectField.Resolution) -> bool:
	var contacts: Array[CombatKernel.EnvironmentalContact] = []
	for kinetic: WorldObjectField.CreatureImpact in result.creature_impacts:
		var collision := kinetic.collision
		var impact := collision.impact
		var target := _environment_target(collision.contact.entity, realm, impact.primary, due)
		if target == null:
			continue
		var effect := _environment_contact(collision.mover, collision.contact, impact.primary, impact.neutral_cause,
			CombatAction.Damage.PHYSICAL, kinetic.damage)
		effect.kinetic = true
		effect.displacement = WorldObjectField.transfer_to_creature(kinetic)
		effect.resisted_displacement = effect.displacement != null
		if effect.amount.sign_value > 0 or effect.displacement != null:
			contacts.append(effect)
	for contact: WorldObjectField.EffectContact in result.creature_effects:
		var reaction := contact.reaction
		var target := _environment_target(contact.contact.entity, realm, reaction.origin, due)
		if target == null:
			continue
		var effect := _environment_contact(reaction.object, contact.contact, reaction.origin, reaction.neutral_cause,
			reaction.kind, reaction.amount)
		if contact.impulse.x != 0.0 or contact.impulse.y != 0.0:
			var seconds_per_mass := WorldObjectField.SECONDS_PER_TICK / target.effective_mass
			effect.displacement = RealmSweep.Point.new(contact.impulse.x * seconds_per_mass, contact.impulse.y * seconds_per_mass)
		if effect.amount.sign_value > 0 or effect.displacement != null:
			contacts.append(effect)
	return contacts.is_empty() or _kernel.admit_environment(_realms[realm].geometry(), due, contacts)


static func _environment_contact(placement: StringName, contact: RealmGeometry.Contact, origin: CombatOrigin,
		neutral: StringName, kind: CombatAction.Damage, amount: Quantity) -> CombatKernel.EnvironmentalContact:
	var effect := CombatKernel.EnvironmentalContact.new()
	effect.placement = placement
	effect.contact = contact
	effect.origin = origin
	effect.neutral_cause = neutral
	effect.kind = kind
	effect.amount = amount
	return effect


func _environment_target(id: StringName, realm: StringName, origin: CombatOrigin, due: CombatInstant) -> CombatantState:
	var foe: WorldEnemy = _enemies.get(id)
	if foe == null and not _players.has(id) and not _guardians.has(id):
		return null
	if origin != null:
		match origin.provenance:
			CombatOrigin.Provenance.SEAT:
				if foe == null or not _players.has(origin.owner):
					return null
			CombatOrigin.Provenance.SPAWN:
				var source: WorldEnemy = _enemies.get(origin.owner)
				if source == null or not source.hostile_to(foe.faction() if foe != null else WorldEnemy.PARTY):
					return null
			_:
				return null
	var actor := _kernel.actor_snapshot(id)
	var airborne := _frame.airborne if _decisions_opened else _closed_airborne
	if (actor == null or actor.realm != realm or not actor.is_alive() or actor.prevents_hit
			or not actor.ground_reachable or airborne.has(id)):
		return null
	if (actor.revival_protected_until != null and due.order_against(actor.revival_protected_until)
			not in [RealmCircleTime.Order.SAME, RealmCircleTime.Order.AFTER]):
		return null
	return actor


func fault() -> StringName:
	return _fault


func waiting_for_storage() -> bool:
	return _storage_wait


## The player movement owner marks height during the open movement phase.
func mark_airborne(id: StringName) -> bool:
	if _frame == null or _decisions_opened or not _players.has(id):
		return false
	_frame.airborne[id] = true
	return true


## The ground movement owner records endpoints around its one settled step.
## A gap or unexplained shift starts a new interval for any later strike.
func record_ground_step(id: StringName, before: RealmSweep.Point, after: RealmSweep.Point) -> void:
	if _frame == null or _decisions_opened or not _players.has(id) or before == null or after == null:
		return
	var track: GroundTravel = _ground_travel.get(id)
	if track == null:
		track = GroundTravel.new()
		_ground_travel[id] = track
	if track.last_tick == _frame.tick:
		return
	if (track.position == null or track.last_tick != _frame.tick - 1
			or track.position.x != before.x or track.position.y != before.y):
		track.first_tick = _frame.tick
	var dx := after.x - before.x
	var dy := after.y - before.y
	var units := sqrt(dx * dx + dy * dy) * GROUND_DISTANCE_SCALE
	if not is_finite(units) or units >= float(Quantity.INT_MAX):
		# Leave the interval broken for a later legitimate step.
		return
	track.distance += mini(Quantity.INT_MAX - track.distance, floori(units))
	track.last_tick = _frame.tick
	track.position = after


func threats(realm: StringName) -> Array[WorldEnemy.Threat]:
	var result: Array[WorldEnemy.Threat] = []
	for id: StringName in _sorted(_enemies.keys()):
		var actor := _kernel.actor_vitals(id)
		if actor != null and actor.realm == realm:
			var threat := _enemies[id].threat(actor)
			if threat != null:
				result.append(threat)
			result.append_array(_enemies[id].quill_warnings(_tick, actor))
	var field: WorldObjectField = _object_fields.get(realm)
	if field != null:
		for warning: WorldObjectField.Reaction in field.warnings():
			var threat := WorldEnemy.Threat.new()
			threat.center = warning.center
			threat.radius = warning.radius
			threat.start_tick = warning.began.tick
			threat.impact_tick = warning.due.tick + int(warning.due.proof_snapshot().latest > 0.0)
			result.append(threat)
	if _terminal == CombatKernel.Terminal.ACTIVE:
		if realm == WorldTopology.OVERWORLD:
			for strike: CollapseStrike in _collapse_strikes.values():
				if strike.tier == 0:
					continue
				var threat := WorldEnemy.Threat.new()
				threat.center = RealmSweep.Point.new(strike.center.x, strike.center.y)
				threat.radius = strike.radius
				threat.start_tick = strike.due - strike.warning_ticks
				threat.impact_tick = strike.due
				result.append(threat)
		for id: StringName in _sorted(_sites.keys()):
			var plan := _sites[id]
			if plan.site.realm != realm or plan.announced == null or _tick < plan.next - plan.site.warning_ticks:
				continue
			var threat := WorldEnemy.Threat.new()
			threat.center = RealmSweep.Point.new(plan.announced.x, plan.announced.y)
			threat.radius = plan.site.rules.radius
			threat.start_tick = plan.next - plan.site.warning_ticks
			threat.impact_tick = plan.next
			result.append(threat)
	return result


func spine_cues(realm: StringName) -> Array[StarterCombat.Cue]:
	var result: Array[StarterCombat.Cue] = []
	for id: StringName in _sorted(_enemies.keys()):
		var actor := _kernel.actor_vitals(id)
		if actor != null and actor.realm == realm:
			result.append_array(_enemies[id].visible_spines(_tick))
	return result


## Host evidence image. A peer must receive a realm-filtered projection.
func snapshot() -> Dictionary:
	if _kernel == null or _kernel.arena_started() or _frame != null or not _fault.is_empty():
		return {}
	var actors: Dictionary[StringName, Array] = {}
	for subject: WorldEnemy.Subject in _subjects().values():
		var cap: Array = [] if subject.maximum == null else [subject.maximum.magnitude_text(), subject.maximum.scale]
		actors[subject.id] = [subject.realm, subject.life, subject.hp.magnitude_text(), subject.hp.scale,
			subject.at.x, subject.at.y, _realms[subject.realm].module_at(subject.at),
			_enemies[subject.id].state() if _enemies.has(subject.id) else [], cap]
	var sites: Dictionary[StringName, int] = {}
	var announcements: Dictionary[StringName, Array] = {}
	var blocked: Array[StringName] = []
	for id: StringName in _sorted(_sites.keys()):
		var plan := _sites[id]
		sites[id] = plan.next
		if plan.population_full:
			blocked.append(id)
		if plan.announced != null:
			announcements[id] = [plan.site.realm, plan.announced.x, plan.announced.y,
				plan.site.rules.radius, plan.next - plan.site.warning_ticks, plan.next]
	var result := {"tick": _tick, "actors": actors, "opportunities": sites, "rng": _random.checkpoint(),
		"defeated_lives": _defeated_lives.duplicate()}
	if not announcements.is_empty():
		result["spawn_warnings"] = announcements
	for strike: CollapseStrike in _collapse_strikes.values():
		result[String(strike.state_key)] = [strike.center.x, strike.center.y, strike.due, strike.tier]
	if _world_population != null:
		result["ordinary_spawn_regions"] = _ordinary_spawn_regions.duplicate()
		result["population_blocked"] = blocked
	return result


func _advance_enemy_scaling(tick: int) -> bool:
	if _world_hp == null or _arena_phase:
		return true
	var tier := 0
	if tick >= RunParty.COLLAPSE_TICK:
		@warning_ignore("integer_division")
		tier = 1 + (tick - RunParty.COLLAPSE_TICK) / TIER_TICKS
		if tier == _world_tier:
			return true
	var factor := QuantityFormula.world_time_factor(Quantity.from_count(tick), true, RunParty.LOGICAL_HZ)
	if factor == null:
		return false
	# Price every cap before applying any of them. Storage retries close the
	# original tick and do not repeat new spawn opportunities.
	var changes: Dictionary[StringName, CombatKernel.ActorVitals] = {}
	for id: StringName in _enemies:
		var actor := _kernel.actor_vitals(id)
		var maximum := _enemies[id].maximum_hp(factor)
		if actor == null or maximum == null:
			return false
		if actor.maximum.compare(maximum) != 0:
			actor.maximum = maximum
			changes[id] = actor
	for id: StringName in changes:
		var actor := changes[id]
		if not _kernel.change_max_hp(id, actor.life, actor.maximum):
			return false
	_world_hp = factor
	_world_tier = tier
	return true


func _spawn_due(tick: int, admit_spawn: Callable) -> void:
	for id: StringName in _sorted(_sites.keys()):
		var plan := _sites[id]
		var site := plan.site
		if site.warning_ticks > 0 and tick == plan.next - site.warning_ticks:
			if _site_has_capacity(plan, tick):
				var location := _draw_spawn_position(site)
				plan.population_full = not _population_has_capacity(site, location)
				if not plan.population_full and _spawn_clearance(site.realm, location, site.rules.radius):
					plan.announced = location
			continue
		if plan.next != tick:
			continue
		var delay := _site_period(site, tick)
		plan.next = tick + delay if delay <= RunAuthority.MAX_TICK - tick else -1
		var point := plan.announced
		plan.announced = null
		var missed_warning := plan.population_full
		plan.population_full = false
		if missed_warning or not _site_has_capacity(plan, tick):
			_frame.spawns.append([id, &"full"])
			continue
		if site.warning_ticks == 0:
			point = _draw_spawn_position(site)
		if point != null and not _population_has_capacity(site, point):
			_frame.spawns.append([id, &"full"])
			continue
		var spawned := StringName("spawn/%d:%s/%d" % [id.length(), id, tick])
		if point != null and _spawn(spawned, site.realm, site.rules, point):
			plan.members.append(spawned)
			_frame.spawns.append([id, spawned])
			if admit_spawn.is_valid() and not admit_spawn.call(id, spawned, site.rules.radius, point, tick):
				_fault = &"reinforcement_admission"
				return
		elif not _fault.is_empty():
			return
		else:
			_frame.spawns.append([id, &"no_clearance"])


func _site_has_capacity(plan: Schedule, tick: int) -> bool:
	var limit := _site_limit(plan.site, tick)
	if limit == 0:
		return false
	var living := 0
	for member: StringName in plan.members:
		var actor := _kernel.actor_snapshot(member)
		if actor != null and actor.is_alive():
			living += 1
			if living >= limit:
				return false
	return true


func _site_limit(site: SpawnSite, tick: int = 0) -> int:
	match site.hunter_kind:
		HunterKind.UNRAVELLING:
			return 1 if tick < UNRAVELLING_GROWTH else 2
		HunterKind.ERASURE:
			var tier := RunParty.collapse_tier_at(tick)
			if tier == 0:
				return 0
			@warning_ignore("integer_division")
			return 1 + mini(2, (tier - 1) / 2)
	if site.pressure == null:
		return site.limit
	return _population_capacity(site.limit, site.pressure.maximum_living, site.pressure.added_living_per_tier)


func _budgeted_ordinary(realm: StringName, rules: WorldEnemy.Rules) -> bool:
	return (_world_population != null and realm == WorldTopology.OVERWORLD and rules != null
		and rules.rank == WorldEnemy.Rank.ORDINARY and not rules.hunter)


func _population_has_capacity(site: SpawnSite, point: RealmSweep.Point) -> bool:
	if not _budgeted_ordinary(site.realm, site.rules):
		return true
	var region := _realms[site.realm].spawn_region(point)
	var local: PopulationLimit = _regional_population.get(region)
	var regional_limit := Quantity.INT_MAX if local == null else _population_capacity(
		local.base_living, local.maximum_living, local.added_living_per_tier)
	var world_limit := _population_capacity(_world_population.base_living,
		_world_population.maximum_living, _world_population.added_living_per_tier)
	var living := 0
	var regional_living := 0
	for member: StringName in _ordinary_spawn_regions:
		var actor := _kernel.actor_vitals(member)
		if actor == null or actor.hp.sign_value <= 0:
			continue
		living += 1
		if _ordinary_spawn_regions[member] == region:
			regional_living += 1
		if living >= world_limit or regional_living >= regional_limit:
			return false
	return true


func _population_capacity(base: int, ceiling: int, added_per_tier: int) -> int:
	var growth := Quantity.from_count(added_per_tier).multiply(Quantity.from_count(_world_tier))
	var allowance := Quantity.from_count(base).add(growth).multiply(_party_reinforcement)
	if allowance.compare(Quantity.from_count(ceiling)) >= 0:
		return ceiling
	# A fractional allowance does not authorize a whole additional enemy.
	return int(Quantity.outward_ratio(allowance, Quantity.from_count(1), 0)[0].native_at_scale(0))


func _site_period(site: SpawnSite, tick: int = 0) -> int:
	match site.hunter_kind:
		HunterKind.UNRAVELLING:
			if tick < UNRAVELLING_GROWTH:
				return UNRAVELLING_PERIOD
			return (240 if tick < UNRAVELLING_LATE_CADENCE else 180) * RunParty.LOGICAL_HZ
		HunterKind.ERASURE:
			var increases := clampi(RunParty.collapse_tier_at(tick) - 1, 0, 4)
			return ERASURE_PERIOD - increases * 30 * RunParty.LOGICAL_HZ
	if site.pressure == null:
		return site.period
	var growth := Quantity.from_count(site.pressure.frequency_basis_points_per_tier, 4).multiply(Quantity.from_count(_world_tier))
	var frequency := Quantity.from_count(1).add(growth).multiply(_party_reinforcement)
	# Make an opportunity eligible at the first full tick within the rate limit.
	var delay := Quantity.outward_ratio(Quantity.from_count(site.period), frequency, 0)[1]
	return maxi(site.pressure.minimum_period, int(delay.native_at_scale(0)))


func _draw_spawn_position(site: SpawnSite) -> RealmSweep.Point:
	var draw := _random.draw(StringName("world-spawn/%s" % site.id))
	return site.positions[draw % site.positions.size()]


func _spawn_clearance(realm: StringName, at: RealmSweep.Point, radius: float) -> bool:
	if not _realms.has(realm) or _realms[realm].module_at(at).is_empty():
		return false
	var geometry := _realms[realm].geometry()
	var room := geometry.certify_circle_snapshot(realm, at, radius, WorldExploration.BLOCKER | _actor_mask)
	if room == null or not room.unresolved.is_empty():
		return false
	for contact: RealmGeometry.Contact in room.contacts:
		if contact.category & WorldExploration.BLOCKER:
			return false
		var occupant := _kernel.actor_snapshot(contact.entity)
		if occupant == null or occupant.is_alive():
			return false
	return true


func _spawn(id: StringName, realm: StringName, rules: WorldEnemy.Rules, at: RealmSweep.Point) -> bool:
	if (_kernel == null or _kernel.arena_started() or id.is_empty() or _guardians.has(id) or _kernel.actor_snapshot(id) != null or rules == null
			or not rules.is_valid() or not _spawn_clearance(realm, at, rules.radius)):
		return false
	var geometry := _realms[realm].geometry()
	var tuned := rules
	if _world_hp != null:
		tuned = _scale_spawn_rules(rules, _realms[realm].spawn_region(at) if not rules.hunter else &"")
		if tuned == null:
			_fault = &"world_scaling"
			return false
	var enemy := WorldEnemy.new(id, tuned, _world_hp != null)
	var maximum := enemy.maximum_hp(_world_hp)
	if maximum == null:
		_fault = &"world_scaling"
		return false
	if not geometry.add_circle(id, 0, at, rules.radius, ACTORS):
		return false
	var actor := CombatantState.new()
	actor.id = id
	actor.owner = id
	actor.provenance = CombatOrigin.Provenance.SPAWN
	actor.realm = realm
	actor.life = 1
	actor.max_hp = maximum
	actor.displacement_resistance = rules.displacement_resistance
	actor.effective_mass = rules.effective_mass
	actor.ground_reachable = rules.ground_reachable
	actor.slow_resistance_basis_points = rules.slow_resistance_basis_points
	actor.hp = QuantityLayerLedger.Pool.new(maximum, QuantityErrorBounds.new())
	if not _kernel.add_actor(actor):
		geometry.remove_mutable(id, 0)
		return false
	_enemies[id] = enemy
	if _budgeted_ordinary(realm, rules):
		_ordinary_spawn_regions[id] = _realms[realm].spawn_region(at)
	return true


func _scale_spawn_rules(rules: WorldEnemy.Rules, region: StringName) -> WorldEnemy.Rules:
	var tuned := rules.copy()
	var region_hp := Quantity.from_count(1)
	var region_damage := region_hp
	match region:
		&"runic_expanse":
			region_hp = Quantity.from_count(125, 2)
			region_damage = Quantity.from_count(115, 2)
		&"forgotten_lands":
			region_hp = Quantity.from_count(150, 2)
			region_damage = Quantity.from_count(130, 2)
	tuned.hp = rules.hp.multiply(_party_hp.multiply(region_hp))
	tuned.damage = rules.damage.multiply(_party_damage.multiply(region_damage))
	return tuned if tuned.hp != null and tuned.damage != null else null


func _subjects() -> Dictionary[StringName, WorldEnemy.Subject]:
	var result: Dictionary[StringName, WorldEnemy.Subject] = {}
	var ids := _enemies.keys()
	ids.append_array(_players.keys())
	ids.append_array(_guardians.keys())
	for id: StringName in _sorted(ids):
		var actor := _kernel.actor_vitals(id)
		if actor == null or not _realms.has(actor.realm):
			continue
		var at := _realms[actor.realm].geometry().circle_center(id, 0)
		if at == null:
			continue
		var subject := WorldEnemy.Subject.new()
		subject.id = id
		subject.realm = actor.realm
		subject.at = at
		subject.life = actor.life
		subject.hp = actor.hp
		subject.maximum = actor.maximum
		subject.airborne = _frame != null and _frame.airborne.has(id)
		subject.close_call_margin = _players.get(id, 0.0)
		subject.faction = _enemies[id].faction() if _enemies.has(id) else WorldEnemy.PARTY
		subject.guardian = _guardians.has(id)
		var travel: GroundTravel = _ground_travel.get(id)
		if (_frame != null and not subject.airborne and travel != null and travel.last_tick == _frame.tick
				and travel.position.x == at.x and travel.position.y == at.y):
			subject.ground_since = travel.first_tick
			subject.ground_distance = travel.distance
		result[id] = subject
	return result


static func _sorted(keys: Array[StringName]) -> Array[StringName]:
	keys.sort_custom(func(first: StringName, second: StringName) -> bool: return String(first) < String(second))
	return keys
