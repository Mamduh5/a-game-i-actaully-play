extends GutTest

const HOSTILE := 1
const BLOCKER := 2
const FRIEND := 4
const OBJECT := 8
const REALM := &"starter-test"
const HERO := &"hero"
const MANA := &"mana"
const Committed := StarterCombat.Attempt.COMMITTED

class Arena:
	var geometry := RealmGeometry.new(REALM)
	var kernel := CombatKernel.new()
	var rules: StarterCombatRules = load("res://src/catalog/starter_combat.tres")
	var catalog: DefinitionCatalog
	var combat: StarterCombat
	var candidates: Array[PlayerTargeting.Candidate] = []
	var targeting := PlayerTargeting.new()

	func _init(weapon: StringName, hero: StringName = &"H01", short_cooldown: bool = false,
			rune: StringName = &"", second_rune: StringName = &"", unlocked: Dictionary[StringName, bool] = {},
			owner: StringName = HERO, upgrades: Dictionary[StringName, int] = {}) -> void:
		var source: CatalogBundle = load("res://src/catalog/starter_roster.tres")
		catalog = source.compile()
		if short_cooldown:
			rules = rules.duplicate() as StarterCombatRules
			rules.siphon_cooldown = 2
		var slots: Array[StringName] = []
		slots.resize(RunPreparation.CANDIDATE_SLOTS)
		slots.fill(&"")
		var prep := RunPreparation.select(catalog, hero, weapon, [rune, second_rune], slots, unlocked, upgrades)
		var actor := make_actor(HERO, 100, CombatOrigin.Provenance.SEAT)
		actor.owner = owner
		actor.physical.rating = Quantity.from_count(10)
		actor.magical.rating = Quantity.from_count(10)
		actor.resources[MANA] = Quantity.from_count(10)
		rules.prepare_hero(actor, prep)
		kernel.add_actor(actor)
		geometry.add_circle(HERO, 0, RealmSweep.Point.new(0, 0), 4.0, FRIEND)
		kernel.attach_geometry(geometry, BLOCKER)
		combat = StarterCombat.create(rules, catalog, prep, kernel, geometry, HERO, HOSTILE | OBJECT, HOSTILE, BLOCKER)

	static func make_actor(id: StringName, hp: int, side: CombatOrigin.Provenance) -> CombatantState:
		var actor := CombatantState.new()
		actor.id = id
		actor.owner = id
		actor.life = 1
		actor.realm = REALM
		actor.provenance = side
		actor.max_hp = Quantity.from_count(hp)
		actor.hp = QuantityLayerLedger.Pool.new(actor.max_hp, QuantityErrorBounds.new())
		return actor

	func add(id: StringName, x: float, y: float, hp: int, kind: int = HOSTILE,
			known: bool = true, controller: StringName = &"", resistance: float = 0.0, mass: float = 1.0,
			ground_reachable: bool = true, slow_resistance: int = 0) -> bool:
		var actor := make_actor(id, hp, CombatOrigin.Provenance.SEAT if kind == FRIEND else CombatOrigin.Provenance.SPAWN)
		actor.displacement_resistance = resistance
		actor.effective_mass = mass
		actor.ground_reachable = ground_reachable
		actor.slow_resistance_basis_points = slow_resistance
		if not controller.is_empty():
			actor.controller = controller
			actor.owner = controller
		var candidate := PlayerTargeting.Candidate.new()
		candidate.id = id
		candidate.position = RealmSweep.Point.new(x, y)
		candidate.kind = PlayerTargeting.Kind.HOSTILE if kind == HOSTILE else PlayerTargeting.Kind.CONTAINER
		candidate.known = known
		candidate.compatible = kind != FRIEND
		candidates.append(candidate)
		return kernel.add_actor(actor) and geometry.add_circle(id, 0, candidate.position, 3.0, kind)

	func move(id: StringName, x: float, y: float) -> bool:
		var point := RealmSweep.Point.new(x, y)
		for candidate: PlayerTargeting.Candidate in candidates:
			if candidate.id == id:
				candidate.position = point
				break
		return geometry.commit_circle_pose(id, 0, point)

	func wall(x: float, low_y: float, high_y: float) -> bool:
		var edge := RealmOutline.Edge.new()
		edge.first = RealmSweep.Point.new(x, low_y)
		edge.last = RealmSweep.Point.new(x, high_y)
		return geometry.add_segment(&"wall", 0, edge, BLOCKER, false)

	func attack(tick: int, prices: Dictionary[StringName, Quantity] = {}) -> StarterCombat.Attempt:
		return combat.try_weapon(tick, targeting, candidates, [], prices)

	func settle(tick: int, observe: Callable = Callable()) -> Array[CombatKernel.Hit]:
		var results: Array[CombatKernel.Hit] = []
		var now := CombatInstant.at_tick(tick)
		var next := kernel.next_due()
		while next != null and next.order_against(now) != RealmCircleTime.Order.AFTER:
			var wave := kernel.resolve_next(now)
			if wave.result == CombatKernel.Result.INTERRUPTED:
				return []
			combat.observe_closed_group(wave)
			if observe.is_valid():
				observe.call(wave)
			results.append_array(wave.hits)
			next = kernel.next_due()
		kernel.advance_survival(now)
		return results

	func swing_from(source_id: StringName, target_id: StringName, amount: int, tick: int, hostile: bool = true,
			grant: CombatAction.BarrierGrant = null, restore: Quantity = null) -> bool:
		var action := swing_action(source_id, amount, tick)
		action.barrier_for_source = grant
		action.restore_source = restore
		return admit_swing(action, target_id, tick, hostile)

	func swing_action(source_id: StringName, amount: int, tick: int) -> CombatAction:
		var actor := kernel.actor_snapshot(source_id)
		var action := CombatAction.new()
		action.source = source_id
		action.source_life = actor.life
		action.family = &"witness"
		action.origin = CombatOrigin.new()
		action.origin.owner = actor.owner
		action.origin.provenance = actor.provenance
		action.origin.activation = tick
		action.origin.committed_at = CombatInstant.at_tick(tick)
		var part := CombatAction.Component.new()
		part.base = Quantity.from_count(amount)
		action.components.append(part)
		return action

	func admit_swing(action: CombatAction, target_id: StringName, tick: int, hostile: bool = true) -> bool:
		var held := kernel.commit(action)
		if held.is_empty():
			return false
		var center := geometry.circle_center(target_id, 0)
		for contact: RealmGeometry.Contact in geometry.certify_circle_snapshot(REALM, center, 0.0,
				HOSTILE | FRIEND | OBJECT).contacts:
			if contact.entity == target_id:
				var life := kernel.actor_snapshot(target_id).life
				return kernel.admit_contact(held, 1, REALM, tick, contact, life, hostile) == (
					CombatRootQueue.Result.ACCEPTED) and kernel.finish_delivery(held)
		return false

	func hp(id: StringName) -> Quantity:
		return kernel.actor_snapshot(id).hp.amount

	func layer(id: StringName) -> CombatantState.Barrier:
		for barrier: CombatantState.Barrier in kernel.actor_snapshot(HERO).barriers:
			if barrier.id == id:
				return barrier
		return null


func test_crimson_payment_bypasses_barriers_and_lethal_payment_does_not_empower() -> void:
	var id := StarterCombatRules.CRIMSON_OFFERING
	for lethal: bool in [false, true]:
		var arena := Arena.new(&"W01", &"H07", false, &"", &"", {&"H07": true})
		assert_false(&"H07" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.HERO, {}))
		assert_true(arena.add(&"foe", 40, 0, 500))
		assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
		if lethal:
			assert_true(arena.swing_from(&"foe", HERO, 75, 1))
		assert_true(arena.combat.advance(1))
		arena.settle(1)
		var ward := CombatAction.BarrierGrant.new()
		ward.id = &"ward"
		ward.capacity = Quantity.from_count(60)
		ward.mask = CombatAction.Damage.PHYSICAL | CombatAction.Damage.MAGICAL
		assert_true(arena.swing_from(HERO, &"foe", 0, 2, true, ward))
		assert_true(arena.combat.advance(2))
		arena.settle(2)
		assert_eq(arena.combat.try_manual(3), Committed)
		assert_eq(arena.combat.try_manual(3), StarterCombat.Attempt.REJECTED)
		assert_eq(arena.hp(HERO).native_at_scale(0), 25 if lethal else 100)
		assert_true(arena.combat.advance(3))
		var closed := arena.kernel.resolve_next(CombatInstant.at_tick(3))
		assert_eq(closed.activations.size(), 1)
		assert_eq(closed.activations[0].outcome, CombatKernel.ActivationOutcome.LETHAL if lethal else CombatKernel.ActivationOutcome.PAID)
		assert_eq(closed.activations[0].hp_paid.native_at_scale(0), 25)
		assert_true(closed.hits.is_empty())
		arena.combat.observe_closed_group(closed)
		assert_eq(arena.hp(HERO).native_at_scale(0), 0 if lethal else 75)
		assert_eq(arena.layer(&"ward").pool.amount.native_at_scale(0), 60)
		assert_eq(arena.combat.cues().size(), 0 if lethal else 1)
		assert_eq(arena.combat.try_manual(4), StarterCombat.Attempt.REJECTED)
		assert_false(arena.kernel.actor_snapshot(HERO).cooldown_ready(id, CombatInstant.at_tick(362)))
		assert_true(arena.kernel.actor_snapshot(HERO).cooldown_ready(id, CombatInstant.at_tick(363)))
		if lethal:
			assert_eq(arena.attack(4), StarterCombat.Attempt.REJECTED)


func test_blood_pact_reads_healed_hp_and_crimson_cadence_keeps_accrued_progress() -> void:
	var arena := Arena.new(&"W01", &"H07", false, &"", &"", {&"H07": true})
	assert_true(arena.add(&"foe", 40, 0, 500))
	assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
	var commitments: Array[int] = []
	var damage: Array[int] = []
	for tick: int in range(1, 198):
		if tick == 2:
			assert_true(arena.swing_from(&"foe", HERO, 60, tick))
		if tick == 11:
			assert_eq(arena.combat.try_manual(tick), Committed)
		if tick == 60:
			var ward := CombatAction.BarrierGrant.new()
			ward.id = &"ward"
			ward.capacity = Quantity.from_count(60)
			ward.mask = CombatAction.Damage.PHYSICAL
			assert_true(arena.swing_from(HERO, &"foe", 0, tick, true, ward, Quantity.from_count(40)))
		if arena.attack(tick) == Committed:
			commitments.append(tick)
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == &"W01":
				damage.append(hit.components[0].hp_removed.native_at_scale(1))
		if tick == 11 or tick == 60:
			assert_eq(arena.hp(HERO).native_at_scale(0), 15 if tick == 11 else 55)
			assert_true(arena.combat.cues().any(func(cue: StarterCombat.Cue) -> bool:
				return cue.id == StarterCombatRules.CRIMSON_OFFERING))
	assert_eq(commitments, [1, 51, 99, 147, 196])
	assert_eq(damage, [200, 318, 286, 286, 236])
	assert_eq(arena.layer(&"ward").pool.amount.native_at_scale(0), 60)
	assert_eq(arena.combat.movement_multiplier(60), 1.0)


func test_spear_hits_settled_capsule_once_per_life_and_yields_to_equal_position_blocker() -> void:
	for blocked: bool in [false, true]:
		var arena := Arena.new(&"W04", &"H01", false, &"", &"", {&"W04": true})
		assert_false(&"W04" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.WEAPON, {}))
		assert_true(arena.add(&"aim", 45, 0, 100))
		assert_true(arena.geometry.add_circle(&"aim", 1, RealmSweep.Point.new(54, 1), 3.0, HOSTILE))
		assert_true(arena.add(&"tangent", 65, 14, 100, HOSTILE, false))
		assert_true(arena.add(&"wide", 60, 14.01, 100, HOSTILE, false))
		assert_true(arena.add(&"tie", 83, 0, 100, HOSTILE, false))
		assert_true(arena.add(&"rear", 118, 0, 100, HOSTILE, false))
		assert_true(arena.add(&"beyond", 129, 0, 100, HOSTILE, false))
		assert_true(arena.geometry.stage_circle_motion(&"rear", 0, RealmSweep.Point.new(118, 80)))
		assert_true(arena.wall(80, -20 if blocked else 20, 40))
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(3)}), Committed)
		var closed := arena.kernel.resolve_next(CombatInstant.at_tick(1))
		assert_eq(closed.due.order_against(CombatInstant.at_tick(1)), RealmCircleTime.Order.SAME)
		var expected := [&"aim", &"tangent"] if blocked else [&"aim", &"rear", &"tangent", &"tie"]
		var targets: Array[StringName] = []
		for hit: CombatKernel.Hit in closed.hits:
			assert_eq(hit.family, &"W04")
			assert_eq(hit.components[0].kind, CombatAction.Damage.PHYSICAL)
			assert_eq(hit.components[0].hp_removed.native_at_scale(0), 20)
			assert_true(hit.displacement == null)
			targets.append(hit.target)
		assert_eq(targets, expected)
		assert_eq(arena.hp(&"wide").native_at_scale(0), 100)
		assert_eq(arena.hp(&"beyond").native_at_scale(0), 100)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 7)
		assert_almost_eq(arena.combat.cues()[0].reach, 80.0 if blocked else 125.0, 0.00001)
		assert_eq(arena.combat.cues()[0].radius, 11.0)


func test_spear_blocked_commit_pays_once_but_rejected_action_spends_nothing() -> void:
	var arena := Arena.new(&"W04", &"H01", false, &"", &"", {&"W04": true})
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(3)}), StarterCombat.Attempt.NO_TARGET)
	assert_true(arena.add(&"foe", 100, 0, 100))
	assert_true(arena.wall(60, -25, 25))
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(11)}), StarterCombat.Attempt.REJECTED)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 10)
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(3)}), Committed)
	assert_eq(arena.kernel.pending_count(), 0)
	var actor := arena.kernel.actor_snapshot(HERO)
	assert_eq(actor.resources[MANA].native_at_scale(0), 7)
	assert_eq(arena.hp(&"foe").native_at_scale(0), 100)
	assert_false(actor.cooldown_ready(StarterCombat.WEAPON_COOLDOWN, CombatInstant.at_tick(60)))
	assert_true(actor.cooldown_ready(StarterCombat.WEAPON_COOLDOWN, CombatInstant.at_tick(61)))


func test_twin_daggers_alternate_on_paid_miss_and_strike_once_per_activation() -> void:
	var arena := Arena.new(&"W06", &"H01", false, &"", &"", {&"W06": true})
	assert_false(&"W06" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.WEAPON, {}))
	assert_eq(arena.attack(1), StarterCombat.Attempt.NO_TARGET)
	assert_true(arena.add(&"aim", 47, 0, 100))
	assert_true(arena.add(&"z_front", 24, -5, 100, HOSTILE, false))
	assert_true(arena.geometry.add_circle(&"z_front", 1, RealmSweep.Point.new(23, -6), 3.0, HOSTILE))
	assert_true(arena.add(&"a_rear", 35, -5, 100, HOSTILE, false))
	assert_true(arena.add(&"off_left_path", 16, 4.01, 100, HOSTILE, false))
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(11)}), StarterCombat.Attempt.REJECTED)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 10)
	assert_true(arena.combat.cues().is_empty())
	var price: Dictionary[StringName, Quantity] = {MANA: Quantity.from_count(3)}
	var hands: Array[float] = []
	var hit_ticks: Array[int] = []
	for tick: int in range(1, 50):
		if tick in [24, 48]:
			assert_eq(arena.attack(tick, price), StarterCombat.Attempt.REJECTED)
		if tick == 25:
			assert_true(arena.wall(12.0, 2.0, 28.0))
		if tick in [1, 25, 49]:
			assert_eq(arena.attack(tick, price), Committed)
			var cues := arena.combat.cues()
			assert_eq(cues.size(), 1)
			assert_eq(cues[0].id, &"W06")
			hands.append(cues[0].position.y)
			assert_almost_eq(cues[0].reach, 12.0 if tick == 25 else 50.0, 0.000001)
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			hit_ticks.append(tick)
			assert_eq(hit.target, &"z_front")
			assert_eq(hit.family, &"W06")
			assert_eq(hit.components[0].kind, CombatAction.Damage.PHYSICAL)
			assert_eq(hit.components[0].hp_removed.native_at_scale(0), 9)
			assert_null(hit.displacement)
	assert_eq(hands, [-5.0, 5.0, -5.0])
	assert_eq(hit_ticks, [1, 49])
	assert_eq(arena.hp(&"z_front").native_at_scale(0), 82)
	for target: StringName in [&"aim", &"a_rear", &"off_left_path"]:
		assert_eq(arena.hp(target).native_at_scale(0), 100)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 1)


func test_twin_daggers_skip_corpses_choose_stable_first_target_and_yield_to_blocker_tie() -> void:
	for blocked: bool in [false, true]:
		var arena := Arena.new(&"W06", &"H01", false, &"", &"", {&"W06": true})
		assert_true(arena.add(&"aim", 49, 0, 100))
		assert_true(arena.add(&"z_second", 31, -5, 100, HOSTILE, false))
		assert_true(arena.add(&"z_first", 31, -5, 100, HOSTILE, false))
		assert_true(arena.add(&"a_rear", 38, -5, 100, HOSTILE, false))
		assert_true(arena.add(&"corpse", 14, -5, 1, HOSTILE, false))
		assert_true(arena.swing_from(HERO, &"corpse", 1, 1))
		assert_true(arena.combat.advance(1))
		assert_eq(arena.settle(1).size(), 1)
		assert_eq(arena.hp(&"corpse").native_at_scale(0), 0)
		if blocked:
			assert_true(arena.wall(28, -20, 20))
		assert_eq(arena.attack(2), Committed)
		assert_true(arena.combat.advance(2))
		var hits := arena.settle(2)
		assert_eq(hits.size(), 0 if blocked else 1)
		if not hits.is_empty():
			assert_eq(hits[0].target, &"z_first")
		assert_eq(arena.hp(&"z_first").native_at_scale(0), 100 if blocked else 91)
		assert_eq(arena.hp(&"z_second").native_at_scale(0), 100)
		assert_eq(arena.hp(&"a_rear").native_at_scale(0), 100)


func test_fracture_compresses_only_the_owners_sigil_inside_the_selected_field() -> void:
	for inside: bool in [false, true]:
		var arena := Arena.new(&"W03", &"H04", false, &"", &"", {&"H04": true})
		assert_false(&"H04" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.HERO, {}))
		assert_true(arena.add(&"aim", 100, 0, 200))
		assert_true(arena.add(&"partner", 0, 5, 100, FRIEND))
		var slots: Array[StringName] = []
		slots.resize(RunPreparation.CANDIDATE_SLOTS)
		slots.fill(&"")
		var prep := RunPreparation.select(arena.catalog, &"H01", &"W03", [&"", &""], slots, {})
		var partner := StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
			&"partner", HOSTILE, HOSTILE, BLOCKER)
		var impacts: Dictionary[StringName, int] = {}
		for tick: int in range(1, 31):
			if tick == 1:
				assert_eq(arena.attack(tick), Committed)
				assert_eq(partner.try_weapon(tick, PlayerTargeting.new(), arena.candidates), Committed)
			if tick == 2:
				assert_eq(arena.combat.try_manual(tick, RealmSweep.Point.new(200, 0)), StarterCombat.Attempt.REJECTED)
				assert_eq(arena.combat.try_manual(tick, RealmSweep.Point.new(100 if inside else 0, 0)), Committed)
			if tick == 3:
				assert_eq(arena.combat.try_manual(tick, RealmSweep.Point.new(100, 0)), StarterCombat.Attempt.REJECTED)
			assert_true(arena.combat.advance(tick))
			assert_true(partner.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family != &"W03":
					continue
				assert_false(impacts.has(hit.origin.owner))
				impacts[hit.origin.owner] = tick
		assert_eq(impacts.get(HERO, -1), 13 if inside else 25)
		assert_eq(impacts.get(&"partner", -1), 25)


func test_temporal_echo_rechecks_the_impact_area_after_owner_death_and_mitigates_once() -> void:
	for enters: bool in [false, true]:
		var arena := Arena.new(&"W01", &"H04", false, &"", &"", {&"H04": true})
		assert_true(arena.add(&"aim", 30, 0, 100))
		assert_true(arena.add(&"arrival", 150, 0, 100, HOSTILE, false))
		var defense := CombatantState.Defense.new()
		defense.vulnerability = Quantity.from_count(2)
		assert_true(arena.kernel.set_defense(&"aim", 1, CombatAction.Damage.PHYSICAL, defense))
		assert_eq(arena.attack(1), Committed)
		arena.settle(1)
		assert_eq(arena.hp(&"aim").native_at_scale(0), 60)
		assert_true(arena.move(&"aim", 80, 0))
		assert_true(arena.swing_from(&"aim", HERO, 250, 2))
		arena.settle(2)
		if enters:
			assert_true(arena.move(&"arrival", 34, 0))
		var hits := arena.settle(31)
		assert_eq(hits.size(), 1 if enters else 0)
		if hits.size() == 1:
			assert_eq(hits[0].family, StarterCombatRules.TEMPORAL_ECHO)
			assert_eq(hits[0].origin.owner, HERO)
		assert_eq(arena.hp(&"arrival").native_at_scale(0), 95 if enters else 100)
		assert_null(arena.kernel.next_due())


func test_temporal_echo_from_arrow_preserves_contact_point_and_one_typed_damage_snapshot() -> void:
	var impact_ticks: Array[int] = []
	var echo_ticks: Array[int] = []
	for upgraded: bool in [false, true]:
		var upgrades: Dictionary[StringName, int] = {}
		if upgraded:
			upgrades = {&"base_damage": 2500, &"automatic_attack_frequency": 2000}
		var arena := Arena.new(&"W02", &"H04", false, &"", &"", {&"H04": true}, HERO, upgrades)
		assert_true(arena.add(&"aim", 34, 0, 100))
		assert_true(arena.add(&"arrival", 150, 0, 100, HOSTILE, false))
		assert_eq(arena.attack(1), Committed)
		var due := -1
		for tick: int in range(1, 41):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family == &"W02":
					impact_ticks.append(tick)
					var cues := arena.kernel.echo_cues(HERO, REALM)
					assert_eq(cues.size(), 1)
					if cues.size() == 1:
						assert_almost_eq(cues[0].center.x, 31.0, 0.000001)
						due = cues[0].due
						cues[0].center.x = 999
					assert_true(arena.move(&"aim", 100, 0))
					assert_true(arena.move(&"arrival", 20, 0))
				else:
					echo_ticks.append(tick)
					assert_eq(tick, due)
					assert_eq(hit.family, StarterCombatRules.TEMPORAL_ECHO)
					assert_eq(hit.target, &"arrival")
		assert_eq(arena.hp(&"aim").native_at_scale(1), 700 if upgraded else 760)
		assert_eq(arena.hp(&"arrival").native_at_scale(1), 925 if upgraded else 940)
		assert_null(arena.kernel.next_due())
	assert_eq(impact_ticks.size(), 2)
	assert_eq(echo_ticks.size(), 2)
	if impact_ticks.size() == 2 and echo_ticks.size() == 2:
		assert_eq(impact_ticks[0], impact_ticks[1])
		assert_eq(echo_ticks[0], echo_ticks[1])


func test_fracture_compresses_owned_echo_and_bleed_when_seat_and_actor_ids_differ() -> void:
	var seat := &"seat_a"
	var arena := Arena.new(&"W01", &"H04", false, &"R01", &"", {&"H04": true}, seat)
	assert_true(arena.add(&"target", 30, 0, 500))
	assert_true(arena.add(&"partner", 0, 4, 100, FRIEND))
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"R01", &""], slots, {})
	var partner := StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
		&"partner", HOSTILE, HOSTILE, BLOCKER)
	var mine: Array[int] = []
	var theirs: Array[int] = []
	var echoes: Array[int] = []
	for tick: int in range(1, 183):
		if tick == 1:
			assert_eq(arena.attack(tick), Committed)
			assert_eq(partner.try_weapon(tick, PlayerTargeting.new(), arena.candidates), Committed)
			assert_eq(arena.combat.try_manual(tick, RealmSweep.Point.new(30, 0)), Committed)
		if tick == 32:
			assert_true(arena.move(&"target", 100, 0))
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == &"R01.bleed":
				if hit.origin.owner == seat:
					mine.append(tick)
				else:
					theirs.append(tick)
			if hit.family == StarterCombatRules.TEMPORAL_ECHO:
				assert_eq(hit.origin.owner, seat)
				echoes.append(tick)
		if tick == 2:
			var echo_deadlines: Array[int] = []
			for cue: StarterCombat.Cue in arena.combat.cues():
				if cue.id == StarterCombatRules.TEMPORAL_ECHO:
					echo_deadlines.append(cue.impact)
			assert_eq(echo_deadlines, [30])
	assert_eq(echoes, [16])
	assert_eq(mine, [31, 91, 151])
	assert_eq(theirs, [61, 121, 181])
	assert_null(arena.kernel.next_due())


func test_zero_charge_harmonic_burst_links_one_reached_hostile_and_commits_an_empty_cast() -> void:
	var arena := Arena.new(&"W02", &"H03")
	assert_true(arena.add(&"blocked", 16, 0, 100))
	assert_true(arena.wall(8, -5, 5))
	assert_true(arena.add(&"ally", -7, 0, 100, FRIEND))
	assert_true(arena.add(&"near", -30, 0, 100))
	assert_true(arena.add(&"far", -50, 0, 100))
	assert_eq(arena.combat.try_manual(1), Committed)
	var hits := arena.settle(1)
	assert_eq(hits.size(), 1)
	if hits.size() == 1:
		assert_eq(hits[0].target, &"near")
		assert_eq(hits[0].family, StarterCombatRules.HARMONIC_BURST)
		assert_eq(hits[0].origin.owner, HERO)
		assert_eq(hits[0].components[0].kind, CombatAction.Damage.MAGICAL)
	assert_true(arena.move(&"near", -200, 0))
	assert_true(arena.move(&"far", -220, 0))
	var ready := 1 + arena.rules.harmonic_cooldown
	assert_eq(arena.combat.try_manual(ready - 1), StarterCombat.Attempt.REJECTED)
	assert_eq(arena.combat.try_manual(ready), Committed)
	assert_true(arena.settle(ready).is_empty())
	assert_eq(arena.combat.try_manual(ready + 1), StarterCombat.Attempt.REJECTED)
	assert_eq(arena.hp(&"blocked").native_at_scale(0), 100)


func test_conductor_earns_once_per_linked_life_and_spends_only_on_committed_casts() -> void:
	var arena := Arena.new(&"W01", StarterCombatRules.CONDUCTOR)
	for i: int in 7:
		assert_true(arena.add(StringName("foe%d" % i), 30 + i * 3, 0, 10000))
	var tick := 1
	for charges: int in 6:
		assert_eq(arena.combat.resonance, charges)
		assert_eq(arena.combat.try_manual(tick), Committed)
		assert_eq(arena.settle(tick).size(), charges + 1)
		assert_eq(arena.combat.resonance, 0)
		assert_eq(arena.attack(tick + 1), Committed)
		assert_eq(arena.settle(tick + 1).size(), 7)
		var earned := mini(charges + 1, 5)
		assert_eq(arena.combat.resonance, earned)
		assert_eq(arena.combat.try_manual(tick + 2), StarterCombat.Attempt.REJECTED)
		assert_eq(arena.attack(tick + 61), Committed)
		arena.settle(tick + 61)
		assert_eq(arena.combat.resonance, earned)
		tick += arena.rules.harmonic_cooldown
	for i: int in 7:
		assert_true(arena.move(StringName("foe%d" % i), 400 + i * 10, 0))
	assert_eq(arena.combat.try_manual(tick), Committed)
	assert_true(arena.settle(tick).is_empty())
	assert_eq(arena.combat.resonance, 0)


func test_authored_weapons_are_distinct_and_usable_with_a_different_starter_hero() -> void:
	for weapon: StringName in [&"W01", &"W02", &"W03"]:
		var arena := Arena.new(weapon, &"H02")
		assert_not_null(arena.combat)
		assert_null(arena.layer(StarterCombatRules.HARVEST))
		assert_eq(arena.combat.try_manual(1), StarterCombat.Attempt.REJECTED)
		assert_true(arena.add(&"target", 30, 0, 100))
		assert_eq(arena.attack(1), Committed)
	var invalid := Arena.new(&"W01")
	var duplicate := invalid.rules.duplicate() as StarterCombatRules
	duplicate.weapons = [invalid.rules.weapons[0], invalid.rules.weapons[0], invalid.rules.weapons[2]]
	assert_false(duplicate.is_valid_for(invalid.catalog))


func test_arcane_focus_translates_one_fixed_heading_on_four_magical_pulses() -> void:
	var owns: Dictionary[StringName, bool] = {&"W09": true}
	var arena := Arena.new(&"W09", &"H01", false, &"", &"", owns)
	assert_false(&"W09" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.WEAPON, {}))
	assert_true(&"W09" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.WEAPON, owns))
	assert_true(arena.add(&"aim", 60, 0, 100))
	assert_true(arena.add(&"compound", 90, 0, 100))
	assert_true(arena.geometry.add_circle(&"compound", 1, RealmSweep.Point.new(100, 1), 3.0, HOSTILE))
	assert_true(arena.add(&"edge", 120, 15, 100))
	assert_true(arena.add(&"outside", 120, 15.125, 100))
	assert_true(arena.add(&"ally", 44, 0, 100, FRIEND))
	assert_true(arena.add(&"translated", 85, 45, 100))
	assert_true(arena.add(&"behind", 200, 0, 100))
	assert_true(arena.wall(165, -20, 70))
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(11)}), StarterCombat.Attempt.REJECTED)
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(3)}), Committed)
	var pulses: Dictionary[StringName, Array] = {}
	for tick: int in range(1, 62):
		match tick:
			10:
				assert_true(arena.move(HERO, 0, 45))
			17:
				assert_true(arena.move(&"translated", 85, 80))
				assert_true(arena.kernel.set_player_control(HERO, 1, false))
				assert_eq(arena.attack(tick), StarterCombat.Attempt.REJECTED)
			18:
				assert_true(arena.move(&"translated", 85, 45))
			25:
				assert_true(arena.move(HERO, 0, 0))
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.family, &"W09")
			assert_eq(hit.origin.activation, 1)
			assert_eq(hit.components[0].kind, CombatAction.Damage.MAGICAL)
			assert_null(hit.displacement)
			var contacts: Array = pulses.get_or_add(hit.target, [])
			contacts.append(tick)
		if tick in [1, 10, 16, 60]:
			var cues := arena.combat.cues()
			assert_eq(cues.size(), 1)
			if cues.size() == 1:
				assert_eq(cues[0].heading.x, 1.0)
				assert_eq(cues[0].heading.y, 0.0)
				assert_eq(cues[0].position.y, arena.geometry.circle_center(HERO, 0).y)
				assert_eq(cues[0].radius, 12.0)
				assert_almost_eq(cues[0].reach, 165.0, 0.000001)
	assert_eq(pulses, {&"aim": [1, 31, 46], &"compound": [1, 31, 46], &"edge": [1, 31, 46], &"translated": [16]})
	assert_eq(arena.hp(&"aim").native_at_scale(0), 82)
	assert_eq(arena.hp(&"compound").native_at_scale(0), 82)
	assert_eq(arena.hp(&"translated").native_at_scale(0), 94)
	for id: StringName in [&"outside", &"ally", &"behind"]:
		assert_eq(arena.hp(id).native_at_scale(0), 100)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 7)
	assert_true(arena.combat.cues().is_empty())


func test_arcane_focus_recovery_can_overlap_beams_without_accelerating_paid_pulses() -> void:
	var arena := Arena.new(&"W09", &"H02", false, &"", &"", {&"W09": true}, HERO,
		{&"automatic_attack_frequency": 2500})
	assert_true(arena.add(&"front", 75, 0, 150))
	assert_true(arena.add(&"flank", 0, 80, 150))
	var activations: Array[int] = []
	var pulses: Array[Array] = []
	for tick: int in range(1, 108):
		if tick == 49:
			assert_true(arena.move(&"front", 110, 0))
		if activations.size() < 2 and arena.attack(tick, {MANA: Quantity.from_count(2)}) == Committed:
			activations.append(tick)
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			pulses.append([hit.origin.activation, tick, hit.target])
		if tick == 1:
			assert_true(arena.combat.record_close_call(tick))
		if tick == 51:
			var beams := arena.combat.cues().filter(func(cue: StarterCombat.Cue) -> bool: return cue.id == &"W09")
			assert_eq(beams.size(), 2)
			if beams.size() == 2:
				assert_eq([beams[0].heading.x, beams[0].heading.y], [1.0, 0.0])
				assert_eq([beams[1].heading.x, beams[1].heading.y], [0.0, 1.0])
	assert_eq(activations, [1, 51])
	assert_eq(pulses, [[1, 1, &"front"], [1, 16, &"front"], [1, 31, &"front"], [1, 46, &"front"],
		[51, 51, &"flank"], [51, 66, &"flank"], [51, 81, &"flank"], [51, 96, &"flank"]])
	assert_eq(arena.hp(&"front").native_at_scale(0), 126)
	assert_eq(arena.hp(&"flank").native_at_scale(0), 126)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 6)


func test_arcane_focus_finishes_from_the_same_body_until_the_life_changes() -> void:
	var arena := Arena.new(&"W09", &"H01", false, &"", &"", {&"W09": true})
	assert_true(arena.add(&"target", 60, 0, 100))
	assert_true(arena.add(&"teammate", 40, 50, 100, FRIEND))
	assert_true(arena.kernel.configure_terminal(&"target", [HERO, &"teammate"]))
	assert_eq(arena.attack(1), Committed)
	var pulses: Array[int] = []
	for tick: int in range(1, 47):
		if tick == 2:
			assert_true(arena.swing_from(&"target", HERO, 250, tick))
		if tick == 3:
			assert_eq(arena.hp(HERO).sign_value, 0)
			assert_eq(arena.kernel.terminal, CombatKernel.Terminal.ACTIVE)
			assert_eq(arena.attack(tick), StarterCombat.Attempt.REJECTED)
		if tick == 20:
			assert_true(arena.kernel.revive_player(HERO, 1, CombatInstant.at_tick(tick), Quantity.from_count(50, 2), 1))
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == &"W09":
				pulses.append(tick)
	assert_eq(pulses, [1, 16])
	assert_true(arena.combat.cues().is_empty())
	assert_eq(arena.hp(&"target").native_at_scale(0), 88)


func test_chakram_pierces_once_per_pass_and_turns_toward_the_moving_owner() -> void:
	var owns: Dictionary[StringName, bool] = {&"W07": true}
	var arena := Arena.new(&"W07", &"H01", false, &"", &"", owns)
	assert_false(&"W07" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.WEAPON, {}))
	assert_true(&"W07" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.WEAPON, owns))
	assert_true(arena.add(&"front", 50, 0, 100))
	assert_true(arena.geometry.add_circle(&"front", 1, RealmSweep.Point.new(60, 0), 3.0, HOSTILE))
	assert_true(arena.add(&"rear", 115, 0, 100))
	assert_true(arena.add(&"flank", 84, 20, 100))
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(3)}), Committed)
	var hits: Array[StringName] = []
	var last: RealmSweep.Point
	for tick: int in range(1, 71):
		if tick == 10:
			assert_true(arena.move(HERO, -15, 0))
		if tick == 48:
			assert_true(arena.move(HERO, -15, 38))
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.family, &"W07")
			assert_eq(hit.origin.activation, 1)
			assert_eq(hit.components[0].kind, CombatAction.Damage.PHYSICAL)
			hits.append(hit.target)
		var cues := arena.combat.cues()
		if cues.size() == 1:
			last = cues[0].position
			if tick == 26:
				assert_eq(last.x, 260.0)
				assert_eq(last.y, 0.0)
			if tick == 48:
				assert_almost_eq(cues[0].heading.x, -sqrt(3.0) * 0.5, 0.000001)
				assert_almost_eq(cues[0].heading.y, 0.5, 0.000001)
				assert_almost_eq(last.y, 5.0, 0.000001)
	assert_eq(hits, [&"front", &"rear", &"rear", &"front"])
	assert_eq(arena.hp(&"front").native_at_scale(0), 76)
	assert_eq(arena.hp(&"rear").native_at_scale(0), 76)
	assert_eq(arena.hp(&"flank").native_at_scale(0), 100)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 7)
	assert_true(arena.combat.cues().is_empty())
	assert_not_null(last)
	if last != null:
		assert_lt(Vector2(last.x + 15.0, last.y - 38.0).length(), 20.0)


func test_chakram_obstruction_starts_return_and_a_second_wall_can_end_it() -> void:
	var arena := Arena.new(&"W07", &"H01", false, &"", &"", {&"W07": true})
	assert_true(arena.add(&"near", 44, 0, 100))
	assert_true(arena.add(&"covered", 119, 0, 100))
	assert_true(arena.wall(90.0, -30.0, 30.0))
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(3)}), Committed)
	for tick: int in range(1, 74):
		if tick == 10:
			var interruption := RealmOutline.Edge.new()
			interruption.first = RealmSweep.Point.new(25, -30)
			interruption.last = RealmSweep.Point.new(25, 30)
			assert_true(arena.geometry.add_segment(&"return_wall", 0, interruption, BLOCKER, false))
		if tick == 73:
			assert_true(arena.geometry.remove_mutable(&"return_wall", 0))
			assert_eq(arena.attack(tick, {MANA: Quantity.from_count(3)}), Committed)
		assert_true(arena.combat.advance(tick))
		arena.settle(tick)
		if tick == 9:
			var tip := arena.combat.cues()
			assert_eq(tip.size(), 1)
			if tip.size() == 1:
				assert_almost_eq(tip[0].position.x, 84.0, 0.000001)
				assert_eq(tip[0].heading.x, -1.0)
		if tick == 23:
			assert_true(arena.combat.cues().is_empty())
	assert_eq(arena.hp(&"near").native_at_scale(0), 76)
	assert_eq(arena.hp(&"covered").native_at_scale(0), 100)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 4)


func test_chakram_force_follows_each_certified_pass_direction() -> void:
	var arena := Arena.new(&"W07", &"H01", false, &"R03", &"", {&"W07": true})
	assert_true(arena.add(&"target", 50, 0, 100))
	assert_eq(arena.attack(1), Committed)
	var displacements: Array[float] = []
	for tick: int in range(1, 56):
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_not_null(hit.displacement)
			if hit.displacement != null:
				displacements.append(hit.displacement.finish.x - hit.displacement.start.x)
	assert_eq(displacements, [20.0, -20.0])
	assert_eq(arena.hp(&"target").native_at_scale(0), 76)
	assert_eq(arena.geometry.circle_center(&"target", 0).x, 50.0)


func test_chakram_checks_its_active_limit_before_paying_for_a_recast() -> void:
	for limit: int in [1, 3]:
		var owns: Dictionary[StringName, bool] = {&"W07": true}
		var arena := Arena.new(&"W07", &"H01", false, &"", &"", owns)
		var rules := arena.rules.duplicate(true) as StarterCombatRules
		rules.weapon_for(&"W07").blade_limit = limit
		var slots: Array[StringName] = []
		slots.resize(RunPreparation.CANDIDATE_SLOTS)
		slots.fill(&"")
		var prep := RunPreparation.select(arena.catalog, &"H01", &"W07", [&"", &""], slots, owns,
			{&"automatic_attack_frequency": 2500})
		arena.combat = StarterCombat.create(rules, arena.catalog, prep, arena.kernel, arena.geometry,
			HERO, HOSTILE, HOSTILE, BLOCKER)
		assert_true(arena.add(&"target", 50, 0, 100))
		var launches: Array[int] = []
		for tick: int in range(1, 70):
			if tick == 2:
				assert_true(arena.move(HERO, -110, 0))
			if launches.size() < 2 and arena.attack(tick, {MANA: Quantity.from_count(3)}) == Committed:
				launches.append(tick)
			assert_true(arena.combat.advance(tick))
			arena.settle(tick)
			if tick == 59:
				assert_eq(arena.combat.cues().size(), 1 if limit == 1 else 2)
				assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 7 if limit == 1 else 4)
		assert_eq(launches, [1, 63 if limit == 1 else 59])
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 4)



func _echo_arena(rank: int = 1, weapon: StringName = &"W01") -> Arena:
	var arena := Arena.new(weapon)
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = StarterCombat.ECHO_STRIKE
	var preparation := RunPreparation.select(arena.catalog, &"H01", weapon, [&"", &""], slots, {})
	var rewards := RunRewardQueue.begin(preparation, RunRandom.new(3207), HERO)
	for tick: int in range(20):
		var offer := rewards.read_offer(rewards.earn(tick))
		if offer.options.has(StarterCombat.ECHO_STRIKE):
			assert_eq(rewards.select(offer.ordinal, StarterCombat.ECHO_STRIKE), RunRewardQueue.Selection.APPLIED)
			if rewards.rank(StarterCombat.ECHO_STRIKE) == rank:
				break
	assert_eq(rewards.rank(StarterCombat.ECHO_STRIKE), rank)
	arena.combat = StarterCombat.create(arena.rules, arena.catalog, preparation, arena.kernel, arena.geometry,
		HERO, HOSTILE | OBJECT, HOSTILE, BLOCKER, rewards)
	return arena


func test_bow_echo_waits_for_paid_contact_and_releases_once_after_owner_death() -> void:
	for cost: int in [2, 6]:
		var arena := _echo_arena(1, &"W02")
		assert_true(arena.add(&"target", 57, 0, 100))
		assert_true(arena.add(&"foe", -22, 0, 100, HOSTILE, false))
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(cost)}), Committed)
		assert_true(arena.combat._weapon_echoes.is_empty())
		var echoed: Array[CombatKernel.Hit] = []
		var contact_tick := -1
		for tick: int in range(1, 43):
			if tick == 12:
				assert_true(arena.move(HERO, 0, 25))
				assert_true(arena.swing_from(&"foe", HERO, 1000, tick))
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family != &"W02":
					continue
				if hit.origin.source_slot == 0:
					contact_tick = arena.combat._last_observed_group.tick
					assert_eq(arena.combat._weapon_echoes.size(), 1)
					if arena.combat._weapon_echoes.size() != 1:
						return
					var echo := arena.combat._weapon_echoes[0]
					assert_eq(echo.due, contact_tick + StarterCombat.ECHO_DELAY)
					assert_eq(arena.kernel.schedule_weapon_echo(echo.action, hit, REALM), "")
				else:
					echoed.append(hit)
		assert_gt(contact_tick, 1)
		assert_eq(arena.hp(HERO).sign_value, 0)
		assert_eq(arena.hp(&"target").native_at_scale(0), 64 if cost == 2 else 76)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 6 if cost == 2 else 4)
		assert_eq(echoed.size(), 1 if cost == 2 else 0)
		for hit: CombatKernel.Hit in echoed:
			assert_eq(hit.origin.source_slot, StarterCombat.ECHO_SLOT)
			assert_eq(hit.origin.committed_at.tick, contact_tick + StarterCombat.ECHO_DELAY)
			assert_eq(hit.origin.owner, HERO)
			assert_eq(hit.source_life, 1)
		assert_true(arena.combat._weapon_echoes.is_empty())


func test_bow_echo_keeps_a_fixed_heading_or_reaims_before_launch_and_respects_cover() -> void:
	for arm: String in ["fixed", "adaptive", "screened"]:
		var arena := _echo_arena(5 if arm == "adaptive" else 4, &"W02")
		assert_true(arena.add(&"target", 57, 0, 100))
		assert_true(arena.add(&"alternative", 80, 50, 100))
		assert_eq(arena.attack(1), Committed)
		for tick: int in range(1, 43):
			if tick == 12:
				if arm == "screened":
					assert_true(arena.wall(36, -10, 10))
				else:
					assert_true(arena.move(&"target", 70, 90))
					assert_true(arena.move(&"alternative", -35, 0))
			assert_true(arena.combat.advance(tick, arena.candidates))
			arena.settle(tick)
		assert_eq(arena.hp(&"target").native_at_scale(0), 76)
		assert_eq(arena.hp(&"alternative").native_at_scale(1), 844 if arm == "adaptive" else 1000)


func test_bow_echo_requires_a_hostile_debit_at_the_original_flight() -> void:
	for mask: int in [HOSTILE, OBJECT]:
		var arena := _echo_arena(1, &"W02")
		assert_true(arena.add(&"target", 57, 0, 100, mask))
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(2)}), Committed)
		for tick: int in range(1, 56):
			if tick == 2 and mask == HOSTILE:
				assert_true(arena.move(&"target", 57, 20))
			assert_true(arena.combat.advance(tick))
			arena.settle(tick)
			assert_true(arena.combat._weapon_echoes.is_empty())
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 8)
		assert_true(arena.combat._possible_echoes.is_empty())


func test_echo_sword_captures_payment_and_source_then_charges_once_for_multiple_bodies() -> void:
	var arena := _echo_arena()
	assert_true(arena.add(&"front", 30, 0, 100))
	assert_true(arena.add(&"edge", 36, 8, 100))
	var prices: Dictionary[StringName, Quantity] = {MANA: Quantity.from_count(2)}
	assert_eq(arena.attack(1, prices), Committed)
	prices[MANA] = Quantity.from_count(9)
	var echoed: Array[CombatKernel.Hit] = []
	for tick: int in range(1, 53):
		assert_true(arena.combat.advance(tick))
		var hits := arena.settle(tick)
		if tick == 1:
			assert_eq(hits.size(), 2)
		elif tick == 25:
			echoed = hits
		else:
			assert_true(hits.is_empty())
	assert_eq(echoed.size(), 2)
	for hit: CombatKernel.Hit in echoed:
		assert_eq(hit.family, &"W01")
		assert_eq(hit.origin.owner, HERO)
		assert_eq(hit.origin.source_slot, StarterCombat.ECHO_SLOT)
		assert_eq(hit.origin.committed_at.tick, 25)
		assert_true(hit.dealt_hostile_damage())
	assert_eq(arena.hp(&"front").native_at_scale(0), 70)
	assert_eq(arena.hp(&"edge").native_at_scale(0), 70)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 6)


func test_sword_echo_reservation_consumes_the_parent_even_after_release_or_refused_payment() -> void:
	for cost: int in [2, 6]:
		var arena := _echo_arena()
		assert_true(arena.add(&"front", 30, 0, 100))
		assert_true(arena.add(&"edge", 36, 8, 100))
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(cost)}), Committed)
		assert_true(arena.combat.advance(1))
		var hits := arena.settle(1)
		assert_eq(hits.size(), 2)
		assert_eq(arena.combat._weapon_echoes.size(), 1)
		if hits.size() != 2 or arena.combat._weapon_echoes.size() != 1:
			return
		var echo := arena.combat._weapon_echoes[0]
		var alternate := echo.action.copy()
		alternate.origin.delivery_part += 1
		assert_eq(arena.kernel.schedule_weapon_echo(alternate, hits[0], REALM), "")
		var released := arena.kernel.release_weapon_echo(echo.commitment, HERO, REALM, 25)
		assert_eq(released, echo.commitment if cost == 2 else "")
		for hit: CombatKernel.Hit in hits:
			assert_eq(arena.kernel.schedule_weapon_echo(echo.action, hit, REALM), "")
		assert_eq(arena.kernel.release_weapon_echo(echo.commitment, HERO, REALM, 25), "")
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 6 if cost == 2 else 4)


func test_discarded_sword_echo_cannot_reserve_its_parent_again() -> void:
	var arena := _echo_arena()
	assert_true(arena.add(&"target", 30, 0, 100))
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(2)}), Committed)
	assert_true(arena.combat.advance(1))
	var hits := arena.settle(1)
	assert_eq(hits.size(), 1)
	assert_eq(arena.combat._weapon_echoes.size(), 1)
	if hits.size() != 1 or arena.combat._weapon_echoes.size() != 1:
		return
	var echo := arena.combat._weapon_echoes[0]
	arena.kernel.discard_weapon_echo(echo.commitment)
	assert_eq(arena.kernel.schedule_weapon_echo(echo.action, hits[0], REALM), "")
	assert_eq(arena.kernel.release_weapon_echo(echo.commitment, HERO, REALM, 25), "")
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 8)


func test_resonant_fidelity_counts_creatures_once_and_caps_four_parent_hits_at_three() -> void:
	for count: int in [1, 2, 3, 4]:
		var arena := _echo_arena(3)
		for slot: int in count:
			var id := StringName("target_%d" % slot)
			assert_true(arena.add(id, 30 + slot * 5, slot - 1, 100))
		assert_true(arena.geometry.add_circle(&"target_0", 1, RealmSweep.Point.new(32, 0), 3, HOSTILE))
		assert_eq(arena.attack(1), Committed)
		for tick: int in range(1, 26):
			assert_true(arena.combat.advance(tick))
			arena.settle(tick)
		var damage := 11 + mini(3, count)
		for slot: int in count:
			assert_eq(arena.hp(StringName("target_%d" % slot)).native_at_scale(0), 80 - damage)


func test_echo_sword_requires_payment_again_and_a_solid_object_cannot_earn_a_wave() -> void:
	for target_mask: int in [HOSTILE, OBJECT]:
		var arena := _echo_arena()
		assert_true(arena.add(&"target", 26, 0, 100, target_mask))
		var cost := 6 if target_mask == HOSTILE else 2
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(cost)}), Committed)
		for tick: int in range(1, 27):
			assert_true(arena.combat.advance(tick))
			var hits := arena.settle(tick)
			if tick > 1:
				assert_true(hits.is_empty())
		assert_false(arena.combat.cues().any(func(cue: StarterCombat.Cue) -> bool: return cue.id == StarterCombat.ECHO_SWORD))
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 10 - cost)


func test_committed_sword_echo_after_death_preserves_payment_and_fences_new_actions() -> void:
	for cost: int in [0, 2, 6]:
		var arena := _echo_arena()
		assert_true(arena.add(&"target", 30, 0, 100))
		assert_true(arena.add(&"foe", 160, 0, 100))
		assert_true(arena.add(&"survivor", -160, 0, 100, FRIEND))
		assert_true(arena.kernel.configure_terminal(&"foe", [HERO, &"survivor"]))
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(cost)}), Committed)
		assert_true(arena.combat.advance(1))
		assert_eq(arena.settle(1).size(), 1)
		var commitment := arena.combat._weapon_echoes[0].commitment
		assert_eq(arena.kernel.release_weapon_echo(commitment, HERO, REALM, 2), "")
		for tick: int in range(2, 27):
			if tick == 2:
				assert_true(arena.swing_from(&"foe", HERO, 1000, tick))
			if tick == 25:
				assert_eq(arena.kernel.commit(arena.swing_action(HERO, 100, tick)), "")
				assert_eq(arena.kernel.release_weapon_echo(commitment, &"survivor", REALM, tick), "")
			assert_true(arena.combat.advance(tick))
			var hits := arena.settle(tick)
			if tick == 25 and cost <= 2:
				assert_eq(hits.size(), 1)
				assert_eq(hits[0].source_life, 1)
				assert_eq(hits[0].origin.owner, HERO)
				assert_eq(hits[0].origin.source_slot, StarterCombat.ECHO_SLOT)
				assert_eq(hits[0].origin.committed_at.tick, 25)
			elif tick != 2:
				assert_true(hits.is_empty())
			if tick == 25:
				assert_eq(arena.kernel.release_weapon_echo(commitment, HERO, REALM, tick), "")
		assert_eq(arena.hp(HERO).native_at_scale(0), 0)
		assert_eq(arena.hp(&"target").native_at_scale(0), 70 if cost <= 2 else 80)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0),
			10 - (cost * 2 if cost <= 2 else cost))


func test_replaced_sword_echo_life_drops_the_old_wave_and_preserves_new_life_resources() -> void:
	var arena := _echo_arena()
	assert_true(arena.add(&"target", 30, 0, 100))
	assert_true(arena.add(&"foe", 160, 0, 100))
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(2)}), Committed)
	assert_true(arena.combat.advance(1))
	assert_eq(arena.settle(1).size(), 1)
	assert_true(arena.swing_from(&"foe", HERO, 1000, 2))
	assert_true(arena.combat.advance(2))
	assert_eq(arena.settle(2).size(), 1)
	assert_true(arena.kernel.revive_player(HERO, 1, CombatInstant.at_tick(3), Quantity.from_count(1, 1), 12))
	for tick: int in range(3, 27):
		assert_true(arena.combat.advance(tick))
		assert_true(arena.settle(tick).is_empty())
	assert_eq(arena.hp(&"target").native_at_scale(0), 80)
	assert_eq(arena.kernel.actor_snapshot(HERO).life, 2)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 8)
	assert_true(arena.combat._weapon_echoes.is_empty())


func test_committed_sword_echo_survives_lost_control_but_terminal_cleanup_retires_it() -> void:
	for terminal: bool in [false, true]:
		var arena := _echo_arena()
		assert_true(arena.add(&"target", 30, 0, 100))
		assert_true(arena.add(&"foe", 160, 0, 100))
		assert_true(arena.kernel.configure_terminal(&"foe", [HERO]))
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(2)}), Committed)
		assert_true(arena.combat.advance(1))
		assert_eq(arena.settle(1).size(), 1)
		var key := arena.combat._weapon_echoes[0].commitment
		assert_true(arena.kernel.set_player_control(HERO, 1, false))
		if terminal:
			assert_true(arena.swing_from(&"foe", HERO, 1000, 2))
			assert_eq(arena.settle(2).size(), 1)
			assert_eq(arena.kernel.terminal, CombatKernel.Terminal.DEFEAT)
			assert_eq(arena.kernel.pending_count(), 0)
			assert_eq(arena.kernel.release_weapon_echo(key, HERO, REALM, 25), "")
		else:
			for tick: int in range(2, 26):
				assert_true(arena.combat.advance(tick))
				assert_eq(arena.settle(tick).size(), 1 if tick == 25 else 0)
		assert_eq(arena.hp(&"target").native_at_scale(0), 80 if terminal else 70)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 8 if terminal else 6)


func test_sword_cleaves_each_intersecting_enemy_while_moving_and_pays_once() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"aim", 30, 0, 100))
	assert_true(arena.add(&"edge", 42, 60, 100))
	assert_true(arena.add(&"outside", 19, 60, 100))
	assert_true(arena.add(&"rear", -60, 0, 100))
	assert_true(arena.add(&"sealed", 48, -43, 100))
	assert_true(arena.wall(24, -35, -18))
	var controls := PlayerControlState.new()
	controls.apply(PlayerCommand.new(PlayerCommand.MOVE_AXES, 0.0, 1.0))
	var position := controls.step(arena.geometry, HERO, 0, BLOCKER, 100.0, 0.01)
	assert_eq(position.y, 1.0)
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(2)}), Committed)
	assert_true(arena.combat.advance(1))
	var hits := arena.settle(1)
	assert_eq(hits.size(), 2)
	for hit: CombatKernel.Hit in hits:
		assert_eq(hit.family, &"W01")
		assert_eq(hit.origin.activation, 1)
		assert_eq(hit.components[0].kind, CombatAction.Damage.PHYSICAL)
	assert_eq(arena.hp(&"aim").native_at_scale(0), 80)
	assert_eq(arena.hp(&"edge").native_at_scale(0), 80)
	for id: StringName in [&"outside", &"rear", &"sealed"]:
		assert_eq(arena.hp(id).native_at_scale(0), 100)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 8)
	assert_eq(controls.step(arena.geometry, HERO, 0, BLOCKER, 100.0, 0.01).y, 2.0)


func test_bleed_refresh_keeps_first_tick_and_new_stack_waits_until_following_tick() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R01")
	assert_true(arena.add(&"aim", 30, 0, 200))
	for tick: int in [1, 61]:
		if tick == 61:
			for step: int in range(2, tick):
				assert_true(arena.combat.advance(step))
				arena.settle(step)
		assert_eq(arena.attack(tick), Committed)
		assert_true(arena.combat.advance(tick))
		var hits := arena.settle(tick)
		assert_eq(hits.size(), 1 if tick == 1 else 2)
	assert_eq(arena.hp(&"aim").native_at_scale(0), 157)
	for tick: int in [121, 181, 241]:
		var ticks := arena.settle(tick)
		assert_eq(ticks.size(), 2)
		for hit: CombatKernel.Hit in ticks:
			assert_eq(hit.family, &"R01.bleed")
			assert_eq(hit.origin.owner, HERO)
	assert_null(arena.kernel.next_due())
	assert_eq(arena.hp(&"aim").native_at_scale(0), 139)


func test_frozen_wounds_uses_owned_effective_chill_at_each_existing_bleed_tick() -> void:
	for arm: Dictionary in [
		{"frost": &"R05", "resistance": 0, "same_owner": false, "incoming": 390},
		{"frost": &"R05", "resistance": 5000, "same_owner": false, "incoming": 345},
		{"frost": &"R05", "resistance": 10000, "same_owner": false, "incoming": 300},
		{"frost": &"", "resistance": 0, "same_owner": false, "incoming": 300},
		{"frost": &"", "resistance": 0, "same_owner": true, "incoming": 300},
		{"frost": &"R05", "resistance": 5000, "same_owner": true, "incoming": 390},
	]:
		var arena := Arena.new(&"W01", &"H01", false, &"R01", arm.frost, {&"R05": true})
		assert_true(arena.add(&"aim", 30, 0, 500, HOSTILE, true, &"", 0.0, 1.0, true, arm.resistance))
		var controller := HERO if arm.same_owner else &""
		assert_true(arena.add(&"partner", 0, 2, 100, FRIEND, true, controller))
		var slots: Array[StringName] = []
		slots.resize(RunPreparation.CANDIDATE_SLOTS)
		slots.fill(&"")
		var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"R05", &""], slots, {&"R05": true})
		var rules := arena.rules.duplicate() as StarterCombatRules
		rules.chill_basis_points = 10_000
		rules.chill_duration = 180
		var partner := StarterCombat.create(rules, arena.catalog, prep, arena.kernel, arena.geometry,
			&"partner", HOSTILE, HOSTILE, BLOCKER)
		assert_eq(arena.attack(1), Committed)
		var first := arena.settle(1)
		assert_eq(first.size(), 1)
		assert_eq(arena.hp(&"aim").native_at_scale(0), 480)
		assert_eq(partner.try_weapon(11, PlayerTargeting.new(), arena.candidates), Committed)
		arena.settle(11)
		for tick: int in [61, 121, 181]:
			assert_true(arena.kernel.is_chilled(&"aim", tick))
			var hits := arena.settle(tick)
			assert_eq(hits.size(), 1)
			if hits.size() == 1:
				var hit := hits[0]
				assert_eq(hit.family, &"R01.bleed")
				assert_eq(hit.origin.owner, HERO)
				assert_eq(hit.components[0].kind, CombatAction.Damage.PHYSICAL)
				var expected: int = arm.incoming if tick < 181 or arm.same_owner else 300
				assert_eq(hit.components[0].incoming.native_at_scale(2), expected)
		assert_null(arena.kernel.next_due())


func test_two_sword_users_bleed_one_target_on_independent_clocks() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R01")
	assert_true(arena.add(&"aim", 30, 0, 200))
	assert_true(arena.add(&"partner", 0, 2, 100, FRIEND))
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"R01", &""], slots, {})
	var partner := StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
		&"partner", HOSTILE, HOSTILE, BLOCKER)
	assert_eq(arena.attack(1), Committed)
	arena.settle(1)
	assert_eq(partner.try_weapon(11, PlayerTargeting.new(), arena.candidates), Committed)
	arena.settle(11)
	for at: int in [61, 71, 121, 131, 181, 191]:
		var hits := arena.settle(at)
		assert_eq(hits.size(), 1)
		if hits.size() == 1:
			assert_eq(hits[0].family, &"R01.bleed")
			assert_eq(hits[0].origin.owner, HERO if at % 60 == 1 else &"partner")
	assert_null(arena.kernel.next_due())


func test_thunder_rupture_consumes_each_secondary_targets_owned_pre_arc_stack_once() -> void:
	for rune: StringName in [&"", &"R01"]:
		var arena := Arena.new(&"W01", &"H01", false, &"R02", rune)
		assert_true(arena.add(&"front", 30, 0, 200))
		assert_true(arena.add(&"flank", 40, 10, 200))
		assert_eq(arena.attack(1), Committed)
		var hits := arena.settle(1)
		var counts: Dictionary[StringName, int] = {}
		for hit: CombatKernel.Hit in hits:
			counts[hit.family] = counts.get(hit.family, 0) + 1
		assert_eq(counts.get(&"W01", 0), 2)
		assert_eq(counts.get(&"R02.lightning", 0), 2)
		assert_eq(counts.get(&"RP01.thunder_rupture", 0), 2 if rune == &"R01" else 0)
		assert_eq(arena.hp(&"front").native_at_scale(0), 164 if rune == &"R01" else 170)
		assert_null(arena.kernel.next_due())


func test_bleed_keeps_committed_offense_after_owner_death_and_uses_live_defense() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R01")
	assert_true(arena.add(&"aim", 30, 0, 200))
	var bonus := QuantityFormula.BonusCategory.new()
	bonus.values = [Quantity.from_count(1)]
	assert_eq(arena.combat.try_weapon(1, arena.targeting, arena.candidates, [bonus]), Committed)
	bonus.values.clear()
	arena.settle(1)
	assert_eq(arena.hp(&"aim").native_at_scale(0), 160)
	assert_true(arena.swing_from(&"aim", HERO, 250, 2))
	arena.settle(2)
	assert_false(arena.kernel.actor_snapshot(HERO).is_alive())
	var defense := CombatantState.Defense.new()
	defense.vulnerability = Quantity.from_count(2)
	assert_true(arena.kernel.set_defense(&"aim", 1, CombatAction.Damage.PHYSICAL, defense))
	var hits := arena.settle(61)
	assert_eq(hits.size(), 1)
	if hits.size() == 1:
		assert_eq(hits[0].origin.owner, HERO)
	assert_eq(arena.hp(&"aim").native_at_scale(0), 148)
	defense.immune = true
	assert_true(arena.kernel.set_defense(&"aim", 1, CombatAction.Damage.PHYSICAL, defense))
	arena.settle(121)
	assert_eq(arena.hp(&"aim").native_at_scale(0), 148)


func test_flame_refresh_keeps_original_potency_and_cadence_and_expiry_resets_intensity() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R04", &"", {&"R04": true}, HERO,
		{&"automatic_attack_frequency": 2500})
	assert_false(&"R04" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.RUNE, {}))
	assert_true(&"R04" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.RUNE, {&"R04": true}))
	assert_true(arena.add(&"aim", 30, 0, 500))
	assert_eq(arena.attack(1), Committed)
	assert_eq(arena.settle(1).size(), 1)
	assert_eq(arena.hp(&"aim").native_at_scale(0), 480)
	var increase := QuantityFormula.BonusCategory.new()
	increase.values = [Quantity.from_count(1)]
	assert_eq(arena.combat.try_weapon(60, arena.targeting, arena.candidates, [increase]), Committed)
	assert_eq(arena.settle(60).size(), 1)
	assert_eq(arena.hp(&"aim").native_at_scale(0), 440)
	for at: int in [61, 121, 181]:
		var hits := arena.settle(at)
		assert_eq(hits.size(), 1)
		if hits.size() == 1:
			assert_eq(hits[0].family, CombatBurn.FAMILY)
			assert_eq(hits[0].components[0].kind, CombatAction.Damage.MAGICAL)
			assert_eq(hits[0].components[0].hp_removed.native_at_scale(0), 7 if at == 61 else 8)
			assert_eq(hits[0].origin.committed_at.tick, 1)
	assert_eq(arena.settle(240).size(), 0)
	assert_null(arena.kernel.next_due())
	assert_eq(arena.hp(&"aim").native_at_scale(0), 417)
	assert_eq(arena.attack(241), Committed)
	arena.settle(241)
	assert_eq(arena.settle(301).size(), 1)
	assert_eq(arena.hp(&"aim").native_at_scale(0), 390)


func test_thermal_shock_preserves_burn_and_chill_at_the_inclusive_cooldown() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R04", &"R05", {&"R04": true, &"R05": true})
	assert_true(arena.add(&"aim", 30, 0, 500))
	var bursts: Array[int] = []
	var burns: Array[int] = []
	for tick: int in [1, 61, 121, 181]:
		assert_eq(arena.attack(tick), Committed)
		var hits := arena.settle(tick)
		assert_true(arena.kernel.is_chilled(&"aim", tick))
		for hit: CombatKernel.Hit in hits:
			match hit.family:
				CombatBurn.FAMILY:
					burns.append(tick)
					assert_eq(hit.origin.committed_at.tick, 1)
					assert_eq(hit.components[0].hp_removed.native_at_scale(0), 7 if tick == 61 else 8)
				StarterCombatRules.THERMAL_SHOCK:
					bursts.append(tick)
					assert_gt(hit.parent, 0)
					assert_eq(hit.components[0].kind, CombatAction.Damage.MAGICAL)
					assert_eq(hit.components[0].hp_removed.native_at_scale(0), 12)
	assert_eq(bursts, [61, 181])
	assert_eq(burns, [61, 121, 181])
	assert_eq(arena.hp(&"aim").native_at_scale(0), 373)


func test_thermal_shock_requires_accepted_status_and_owns_both_trigger_directions() -> void:
	for burn_first: bool in [false, true]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(&"own", 30, 0, 500))
		assert_true(arena.add(&"other", 40, 0, 500))
		assert_true(arena.add(&"partner", 0, 3, 100, FRIEND))
		assert_true(_elemental_hit(arena, HERO, &"own", 1, burn_first, 0))
		assert_true(_elemental_hit(arena, &"partner", &"other", 1, burn_first, 0))
		assert_eq(arena.settle(1).size(), 2)
		assert_true(_elemental_hit(arena, HERO, &"own", 2, not burn_first, 0, false))
		assert_eq(arena.settle(2).size(), 1)
		assert_true(_elemental_hit(arena, HERO, &"own", 3, not burn_first, 0))
		assert_true(_elemental_hit(arena, HERO, &"other", 3, not burn_first, 1))
		var hits := arena.settle(3)
		assert_eq(hits.size(), 3)
		var first := hits.filter(func(hit: CombatKernel.Hit) -> bool: return hit.family == StarterCombatRules.THERMAL_SHOCK)
		assert_eq(first.size(), 1)
		if not first.is_empty():
			assert_eq(first[0].target, &"own")
			assert_eq(first[0].origin.owner, HERO)
		assert_true(_elemental_hit(arena, HERO, &"other", 4, burn_first, 0))
		assert_true(_elemental_hit(arena, &"partner", &"own", 4, burn_first, 0))
		assert_eq(arena.settle(4).size(), 3)
		assert_true(_elemental_hit(arena, &"partner", &"own", 5, not burn_first, 0))
		hits = arena.settle(5)
		assert_eq(hits.size(), 2)
		if hits.size() == 2:
			assert_eq(hits[1].family, StarterCombatRules.THERMAL_SHOCK)
			assert_eq(hits[1].origin.owner, &"partner")


func test_alchemist_requires_personal_prior_status_and_successful_complementary_application() -> void:
	for burn_first: bool in [false, true]:
		var arena := Arena.new(&"W01", &"H08", false, &"", &"", {&"H08": true})
		assert_false(&"H08" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.HERO, {}))
		assert_true(arena.add(&"own", 30, 0, 500))
		assert_true(arena.add(&"other", 40, 0, 500))
		assert_true(arena.add(&"partner", 0, 3, 100, FRIEND))
		assert_true(_elemental_hit(arena, HERO, &"own", 1, burn_first, 0))
		assert_true(_elemental_hit(arena, HERO, &"own", 1, not burn_first, 1))
		assert_true(_elemental_hit(arena, &"partner", &"other", 1, burn_first, 0))
		assert_eq(arena.settle(1).size(), 3)
		assert_true(_elemental_hit(arena, HERO, &"own", 2, not burn_first, 0, false))
		assert_true(_elemental_hit(arena, HERO, &"other", 2, not burn_first, 1))
		assert_eq(arena.settle(2).size(), 2)
		# No rune-pair rule on this action. A real refresh still qualifies.
		var hit := arena.swing_action(HERO, 2, 3)
		if burn_first:
			hit.chill = arena.rules.chill_application()
		else:
			hit.burn = arena.rules.burn_application([])
		assert_true(arena.admit_swing(hit, &"own", 3))
		var hits := arena.settle(3)
		assert_eq(hits.size(), 2)
		if hits.size() == 2:
			assert_eq(hits[1].family, StarterCombatRules.CATALYTIC_REACTION)
			assert_eq(hits[1].origin.owner, HERO)
			assert_eq(hits[1].parent, hits[0].event)
			assert_eq(hits[1].components[0].kind, CombatAction.Damage.MAGICAL)
			assert_eq(hits[1].components[0].hp_removed.native_at_scale(0), 15)


func test_alchemist_and_thermal_shock_share_contact_but_keep_independent_cadence() -> void:
	var arena := Arena.new(&"W01", &"H08", false, &"R04", &"R05",
		{&"H08": true, &"R04": true, &"R05": true}, HERO, {&"base_damage": 1000})
	assert_true(arena.add(&"aim", 30, 0, 500))
	var catalytic: Array[int] = []
	var thermal: Array[int] = []
	for tick: int in [1, 61, 121, 181]:
		assert_eq(arena.attack(tick), Committed)
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == StarterCombatRules.CATALYTIC_REACTION:
				catalytic.append(tick)
				assert_eq(hit.components[0].hp_removed.native_at_scale(1), 165)
			elif hit.family == StarterCombatRules.THERMAL_SHOCK:
				thermal.append(tick)
	assert_eq(catalytic, [61, 121, 181])
	assert_eq(thermal, [61, 181])


func test_same_instant_elemental_siblings_cannot_prime_thermal_shock() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"aim", 30, 0, 500))
	assert_true(_elemental_hit(arena, HERO, &"aim", 1, true, 0))
	assert_true(_elemental_hit(arena, HERO, &"aim", 1, false, 1))
	assert_eq(arena.settle(1).size(), 2)
	assert_true(_elemental_hit(arena, HERO, &"aim", 2, true, 0))
	assert_true(_elemental_hit(arena, HERO, &"aim", 2, false, 1))
	var hits := arena.settle(2)
	assert_eq(hits.size(), 3)
	if hits.size() == 3:
		assert_eq(hits[2].family, StarterCombatRules.THERMAL_SHOCK)
	assert_true(_elemental_hit(arena, HERO, &"aim", 121, true, 0))
	var early := arena.settle(121)
	assert_false(early.any(func(hit: CombatKernel.Hit) -> bool: return hit.family == StarterCombatRules.THERMAL_SHOCK))
	assert_true(_elemental_hit(arena, HERO, &"aim", 122, true, 0))
	var ready := arena.settle(122)
	assert_true(ready.any(func(hit: CombatKernel.Hit) -> bool: return hit.family == StarterCombatRules.THERMAL_SHOCK))


func test_thermal_shock_skips_a_new_burn_with_zero_potency() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"aim", 30, 0, 500))
	assert_true(_elemental_hit(arena, HERO, &"aim", 1, false, 0))
	assert_eq(arena.settle(1).size(), 1)
	var hit := arena.swing_action(HERO, 2, 2)
	var suppress := QuantityFormula.BonusCategory.new()
	suppress.values.append(Quantity.from_count(-1))
	hit.burn = arena.rules.burn_application([suppress])
	hit.thermal_shock_damage = 12
	hit.thermal_shock_cooldown_ticks = 120
	assert_true(arena.admit_swing(hit, &"aim", 2))
	assert_eq(arena.settle(2).size(), 1)
	assert_null(arena.kernel.next_due())
	assert_true(_elemental_hit(arena, HERO, &"aim", 3, true, 0))
	var hits := arena.settle(3)
	assert_eq(hits.size(), 2)
	if hits.size() == 2:
		assert_eq(hits[1].family, StarterCombatRules.THERMAL_SHOCK)


func _elemental_hit(arena: Arena, source: StringName, target: StringName, tick: int, burn: bool,
		slot: int, hostile: bool = true) -> bool:
	var action := arena.swing_action(source, 2, tick)
	action.origin.source_slot = slot
	action.thermal_shock_damage = 12
	action.thermal_shock_cooldown_ticks = 120
	if burn:
		action.burn = arena.rules.burn_application([])
	else:
		action.chill = arena.rules.chill_application()
	return arena.admit_swing(action, target, tick, hostile)


func test_flame_keeps_distinct_owner_clocks_and_never_hits_a_reanimated_life() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R04", &"", {&"R04": true}, &"seat_a")
	assert_true(arena.add(&"aim", 30, 0, 500))
	assert_true(arena.add(&"partner", 0, 2, 100, FRIEND))
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"R04", &""], slots, {&"R04": true})
	var partner := StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
		&"partner", HOSTILE, HOSTILE, BLOCKER)
	assert_eq(arena.attack(1), Committed)
	arena.settle(1)
	assert_eq(partner.try_weapon(11, PlayerTargeting.new(), arena.candidates), Committed)
	arena.settle(11)
	assert_true(arena.swing_from(&"aim", HERO, 900, 14))
	arena.settle(14)
	assert_false(arena.kernel.actor_snapshot(HERO).is_alive())
	var defense := CombatantState.Defense.new()
	defense.vulnerability = Quantity.from_count(2)
	assert_true(arena.kernel.set_defense(&"aim", 1, CombatAction.Damage.MAGICAL, defense))
	for at: int in [61, 71]:
		var hits := arena.settle(at)
		assert_eq(hits.size(), 1)
		if hits.size() == 1:
			assert_eq(hits[0].origin.owner, &"seat_a" if at == 61 else &"partner")
			assert_eq(hits[0].components[0].hp_removed.native_at_scale(0), 14)
	assert_eq(arena.hp(&"aim").native_at_scale(0), 432)
	assert_true(arena.swing_from(&"partner", &"aim", 500, 120))
	arena.settle(120)
	assert_true(arena.kernel.reanimate_spawn(&"aim", 1, CombatInstant.at_tick(120), Quantity.from_count(1)))
	assert_null(arena.kernel.next_due())
	assert_eq(arena.settle(191).size(), 0)
	assert_eq(arena.hp(&"aim").native_at_scale(0), 500)


func test_flame_requires_hostile_damage_and_preserves_the_atomic_group() -> void:
	for defense_arm: bool in [false, true]:
		var arena := Arena.new(&"W01", &"H01", false, &"R04", &"", {&"R04": true})
		assert_true(arena.add(&"aim", 30, 0, 100, HOSTILE if defense_arm else OBJECT))
		if defense_arm:
			var defense := CombatantState.Defense.new()
			defense.immune = true
			assert_true(arena.kernel.set_defense(&"aim", 1, CombatAction.Damage.PHYSICAL, defense))
		assert_eq(arena.attack(1), Committed)
		assert_eq(arena.settle(1).size(), 1)
		assert_null(arena.kernel.next_due())
	var barrier_arm := Arena.new(&"W01", &"H01", false, &"R04", &"", {&"R04": true})
	assert_true(barrier_arm.add(&"aim", 30, 0, 100))
	var ward := CombatAction.BarrierGrant.new()
	ward.id = &"ward"
	ward.mask = CombatAction.Damage.PHYSICAL
	ward.capacity = Quantity.from_count(30)
	assert_true(barrier_arm.swing_from(&"aim", HERO, 0, 1, true, ward))
	barrier_arm.settle(1)
	assert_eq(barrier_arm.attack(2), Committed)
	assert_eq(barrier_arm.settle(2).size(), 1)
	assert_eq(barrier_arm.hp(&"aim").native_at_scale(0), 100)
	var due := barrier_arm.kernel.next_due()
	assert_not_null(due)
	if due != null:
		assert_eq(due.tick, 62)
	var arena := Arena.new(&"W01", &"H01", false, &"R04", &"R02", {&"R04": true})
	assert_true(arena.add(&"aim", 64, 0, 500))
	assert_true(arena.add(&"rear", 101, 0, 500))
	assert_eq(arena.attack(1), Committed)
	var now := CombatInstant.at_tick(1)
	assert_eq(arena.kernel.resolve_next(now, 1).result, CombatKernel.Result.YIELDED)
	assert_true(arena.kernel._burns.is_empty())
	assert_true(arena.move(&"rear", 103, 0))
	assert_eq(arena.kernel.resolve_next(now).result, CombatKernel.Result.INTERRUPTED)
	assert_true(arena.kernel._burns.is_empty())
	assert_eq(arena.hp(&"aim").native_at_scale(0), 500)


func test_flame_time_fracture_moves_only_its_owners_schedule() -> void:
	var seat := &"seat_a"
	var arena := Arena.new(&"W01", &"H04", false, &"R04", &"", {&"H04": true, &"R04": true}, seat)
	assert_true(arena.add(&"target", 30, 0, 500))
	assert_true(arena.add(&"partner", 0, 4, 100, FRIEND))
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"R04", &""], slots, {&"R04": true})
	var partner := StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
		&"partner", HOSTILE, HOSTILE, BLOCKER)
	var mine: Array[Array] = []
	var theirs: Array[int] = []
	for tick: int in range(1, 183):
		if tick == 1:
			assert_eq(arena.attack(tick), Committed)
			assert_eq(partner.try_weapon(tick, PlayerTargeting.new(), arena.candidates), Committed)
			assert_eq(arena.combat.try_manual(tick, RealmSweep.Point.new(30, 0)), Committed)
		if tick == 32:
			assert_true(arena.move(&"target", 100, 0))
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == CombatBurn.FAMILY:
				if hit.origin.owner == seat:
					mine.append([tick, hit.components[0].hp_removed.native_at_scale(1)])
				else:
					theirs.append(tick)
	assert_eq(mine, [[31, 55], [91, 80], [151, 80]])
	assert_eq(theirs, [61, 121, 181])
	assert_null(arena.kernel.next_due())


func test_warhammer_pays_once_and_resolves_distinct_ground_stages_from_a_fixed_anchor() -> void:
	var arena := Arena.new(&"W05", &"H01", false, &"", &"", {&"W05": true})
	assert_true(arena.add(&"center", 55, 0, 100))
	assert_true(arena.geometry.add_circle(&"center", 1, RealmSweep.Point.new(55, 1), 3, HOSTILE))
	assert_true(arena.add(&"rim", 105, 0, 100, HOSTILE, true, &"", 1.0))
	assert_true(arena.add(&"incompatible", 54, 4, 100, HOSTILE, true, &"", 0.0, 1.0, false))
	assert_true(arena.add(&"late", 220, 0, 100))
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(2)}), Committed)
	var impacts: Array[Array] = []
	for tick: int in range(1, 34):
		if tick == 2:
			assert_true(arena.move(HERO, 0, 45))
		if tick == 23:
			assert_true(arena.move(&"late", 52, 0))
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.family, &"W05")
			assert_eq(hit.origin.activation, 1)
			assert_eq(hit.origin.source_slot, 0)
			assert_eq(hit.components[0].kind, CombatAction.Damage.PHYSICAL)
			impacts.append([tick, hit.stage, hit.target, hit.displacement != null])
	assert_eq(impacts, [[19, CombatAction.Stage.PRIMARY, &"center", false],
		[21, CombatAction.Stage.SHOCKWAVE, &"center", true],
		[26, CombatAction.Stage.SHOCKWAVE, &"rim", false]])
	assert_eq(arena.hp(&"center").native_at_scale(0), 64)
	assert_eq(arena.hp(&"rim").native_at_scale(0), 92)
	assert_eq(arena.hp(&"incompatible").native_at_scale(0), 100)
	assert_eq(arena.hp(&"late").native_at_scale(0), 100)
	assert_eq(arena.geometry.circle_center(&"center", 0).x, 75.0)
	assert_eq(arena.geometry.circle_center(&"center", 1).x, 75.0)
	assert_eq(arena.geometry.circle_center(HERO, 0).y, 45.0)
	var owner := arena.kernel.actor_snapshot(HERO)
	assert_eq(owner.resources[MANA].native_at_scale(0), 8)
	assert_false(owner.cooldown_ready(StarterCombat.WEAPON_COOLDOWN, CombatInstant.at_tick(108)))
	assert_true(owner.cooldown_ready(StarterCombat.WEAPON_COOLDOWN, CombatInstant.at_tick(109)))
	assert_true(arena.combat.cues().is_empty())


func test_warhammer_force_is_additive_and_cover_blocks_the_traveling_front() -> void:
	var arena := Arena.new(&"W05", &"H01", false, &"R03", &"", {&"W05": true})
	assert_true(arena.add(&"center", 55, 0, 100))
	assert_true(arena.add(&"covered", 105, -40, 100))
	assert_true(arena.add(&"half", 45, 55, 100, HOSTILE, true, &"", 0.5))
	assert_true(arena.wall(72, -55, -9))
	assert_eq(arena.attack(1), Committed)
	for tick: int in range(1, 33):
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.family, &"W05")
			if hit.target == &"center" and hit.stage == CombatAction.Stage.PRIMARY:
				assert_not_null(hit.displacement)
				assert_eq(arena.geometry.circle_center(&"center", 0).x, 75.0)
	assert_eq(arena.hp(&"center").native_at_scale(0), 64)
	assert_eq(arena.geometry.circle_center(&"center", 0).x, 115.0)
	assert_eq(arena.hp(&"half").native_at_scale(0), 92)
	assert_eq(arena.geometry.circle_center(&"half", 0).y, 75.0)
	assert_eq(arena.hp(&"covered").native_at_scale(0), 100)
	assert_eq(arena.geometry.circle_center(&"covered", 0).x, 105.0)


func test_warhammer_valid_miss_keeps_payment_and_a_committed_wave_survives_owner_death() -> void:
	for sealed: bool in [true, false]:
		var arena := Arena.new(&"W05", &"H01", false, &"", &"", {&"W05": true})
		assert_true(arena.add(&"aim", 55, 0, 100))
		assert_true(arena.add(&"rim", 105, 0, 100))
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(2)}), Committed)
		assert_true(arena.move(&"aim", 190, 0))
		if sealed:
			assert_true(arena.wall(30, -30, 30))
		for tick: int in range(1, 33):
			if tick == 7:
				assert_true(arena.swing_from(&"rim", HERO, 200, tick))
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family == &"W05":
					assert_eq(hit.stage, CombatAction.Stage.SHOCKWAVE)
					assert_eq(hit.target, &"rim")
		assert_false(arena.kernel.actor_snapshot(HERO).is_alive())
		assert_eq(arena.hp(&"rim").native_at_scale(0), 100 if sealed else 92)
		assert_eq(arena.hp(&"aim").native_at_scale(0), 100)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 8)


func test_chain_whip_pays_once_and_keeps_force_and_mass_sensitive_retraction_distinct() -> void:
	for force: bool in [false, true]:
		var rune := &"R03" if force else &""
		var arena := Arena.new(&"W08", &"H01", false, rune, &"", {&"W08": true})
		assert_false(&"W08" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.WEAPON, {}))
		assert_true(arena.add(&"aim", 60, 0, 100))
		assert_true(arena.geometry.add_circle(&"aim", 1, RealmSweep.Point.new(64, 0), 2.0, HOSTILE))
		assert_true(arena.add(&"heavy", 110, 0, 100, HOSTILE, true, &"", 0.0, 2.0))
		assert_true(arena.add(&"fixed", 84, -64, 100, HOSTILE, true, &"", 1.0))
		assert_true(arena.add(&"out_of_arc", 30, 110, 100))
		assert_true(arena.add(&"out_of_reach", 160, 0, 100))
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(2)}), Committed)
		var hits := arena.settle(1)
		var direct: Dictionary[StringName, CombatKernel.Hit] = {}
		var applied: Array[StringName] = []
		for hit: CombatKernel.Hit in hits:
			if hit.family == &"W08":
				assert_false(direct.has(hit.target))
				assert_eq(hit.wave, 1)
				assert_eq(hit.components[0].hp_removed.native_at_scale(0), 18)
				direct[hit.target] = hit
			elif hit.family == StarterWeapon.WHIP_RETRACTION:
				assert_true(direct.has(hit.target))
				assert_eq(hit.parent, direct[hit.target].event)
				assert_eq(hit.wave, 2)
				assert_true(hit.components.is_empty())
				assert_false(hit.dealt_hostile_damage())
				assert_not_null(hit.displacement)
				var outward: float = 20.0 if force else 0.0
				var source_x: float = (60.0 if hit.target == &"aim" else 110.0) + outward
				assert_eq(hit.displacement.start.x, source_x)
				assert_eq(hit.displacement.finish.x, source_x - (18.0 if hit.target == &"aim" else 9.0))
				applied.append(hit.target)
		assert_eq(applied, [&"aim", &"heavy"])
		assert_eq(direct.size(), 3)
		assert_eq(arena.hp(&"fixed").native_at_scale(0), 82)
		assert_eq(arena.hp(&"out_of_arc").native_at_scale(0), 100)
		assert_eq(arena.hp(&"out_of_reach").native_at_scale(0), 100)
		assert_eq(arena.attack(60), StarterCombat.Attempt.REJECTED)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 8)


func test_chain_whip_excludes_covered_targets_and_clips_the_inward_body_sweep() -> void:
	var covered := Arena.new(&"W08", &"H01", false, &"", &"", {&"W08": true})
	assert_true(covered.add(&"front", 60, 0, 100))
	assert_true(covered.add(&"rear", 110, 0, 100))
	assert_true(covered.wall(85, -20, 20))
	assert_eq(covered.attack(1), Committed)
	assert_eq(covered.settle(1).size(), 2)
	assert_eq(covered.hp(&"rear").native_at_scale(0), 100)
	assert_eq(covered.geometry.circle_center(&"rear", 0).x, 110.0)
	var clipped := Arena.new(&"W08", &"H01", false, &"", &"", {&"W08": true})
	assert_true(clipped.add(&"aim", 60, 0, 100))
	assert_true(clipped.wall(50, 2.5, 6.0))
	assert_eq(clipped.attack(1), Committed)
	var hits := clipped.settle(1)
	assert_eq(hits.size(), 2)
	if hits.size() == 2:
		var pull := hits[1]
		assert_eq(pull.family, StarterWeapon.WHIP_RETRACTION)
		assert_not_null(pull.displacement)
		assert_eq(pull.displacement.stopped_by[0].entity, &"wall")
		var settled := pull.displacement.finish.x
		assert_gt(settled, 50.0)
		assert_lt(settled, 60.0)
	assert_eq(clipped.hp(&"aim").native_at_scale(0), 82)


func test_frost_refreshes_without_damage_or_changed_force() -> void:
	for frosted: bool in [false, true]:
		var rune := &"R05" if frosted else &""
		var arena := Arena.new(&"W01", &"H01", false, rune, &"R03", {&"R05": true})
		assert_false(&"R05" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.RUNE, {}))
		assert_true(&"R05" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.RUNE, {&"R05": true}))
		assert_true(arena.add(&"aim", 30, 0, 500))
		for at: int in [1, 61]:
			assert_eq(arena.attack(at), Committed)
			var hits := arena.settle(at)
			assert_eq(hits.size(), 1)
			if hits.size() == 1:
				assert_eq(hits[0].family, &"W01")
				assert_eq(hits[0].components[0].hp_removed.native_at_scale(0), 20)
				assert_not_null(hits[0].displacement)
			assert_almost_eq(arena.kernel.voluntary_movement_multiplier(&"aim", at), 0.7 if frosted else 1.0, 0.000001)
		assert_eq(arena.geometry.circle_center(&"aim", 0).x, 70.0)
		assert_eq(arena.hp(&"aim").native_at_scale(0), 460)
		assert_eq(arena.kernel.is_chilled(&"aim", 181), frosted)
		assert_false(arena.kernel.is_chilled(&"aim", 182))
		assert_eq(arena.kernel.voluntary_movement_multiplier(&"aim", 182), 1.0)
		assert_null(arena.kernel.next_due())


func test_frost_strongest_for_two_owners_falls_back_at_expiry_and_respects_life() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R05", &"", {&"R05": true}, &"seat_a")
	assert_true(arena.add(&"aim", 30, 0, 500))
	assert_true(arena.add(&"partner", 0, 2, 100, FRIEND))
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"R05", &""], slots, {&"R05": true})
	var authored := arena.rules.duplicate() as StarterCombatRules
	authored.chill_basis_points = 10_000
	authored.chill_duration = 30
	var partner := StarterCombat.create(authored, arena.catalog, prep, arena.kernel, arena.geometry,
		&"partner", HOSTILE, HOSTILE, BLOCKER)
	assert_eq(arena.attack(1), Committed)
	arena.settle(1)
	assert_eq(partner.try_weapon(11, PlayerTargeting.new(), arena.candidates), Committed)
	arena.settle(11)
	assert_true(arena.swing_from(&"aim", HERO, 900, 14))
	arena.settle(14)
	assert_false(arena.kernel.actor_snapshot(HERO).is_alive())
	assert_almost_eq(arena.kernel.voluntary_movement_multiplier(&"aim", 41), 0.20, 0.000001)
	assert_almost_eq(arena.kernel.voluntary_movement_multiplier(&"aim", 42), 0.70, 0.000001)
	assert_true(arena.kernel.is_chilled(&"aim", 118))
	assert_true(arena.swing_from(&"partner", &"aim", 500, 119))
	arena.settle(119)
	assert_true(arena.kernel.reanimate_spawn(&"aim", 1, CombatInstant.at_tick(119), Quantity.from_count(1)))
	assert_false(arena.kernel.is_chilled(&"aim", 120))
	assert_eq(arena.kernel.voluntary_movement_multiplier(&"aim", 120), 1.0)


func test_frost_requires_hostile_damage_and_stays_private_until_group_publishes() -> void:
	for immune: bool in [false, true]:
		var control := Arena.new(&"W01", &"H01", false, &"R05", &"", {&"R05": true})
		assert_true(control.add(&"aim", 30, 0, 100, HOSTILE if immune else OBJECT))
		if immune:
			var defense := CombatantState.Defense.new()
			defense.immune = true
			assert_true(control.kernel.set_defense(&"aim", 1, CombatAction.Damage.PHYSICAL, defense))
		assert_eq(control.attack(1), Committed)
		control.settle(1)
		assert_false(control.kernel.is_chilled(&"aim", 1))
	for interrupted: bool in [false, true]:
		var arena := Arena.new(&"W01", &"H01", false, &"R05", &"R02", {&"R05": true})
		assert_true(arena.add(&"aim", 64, 0, 500))
		assert_true(arena.add(&"rear", 101, 0, 500))
		assert_eq(arena.attack(1), Committed)
		var now := CombatInstant.at_tick(1)
		assert_eq(arena.kernel.resolve_next(now, 1).result, CombatKernel.Result.YIELDED)
		assert_false(arena.kernel.is_chilled(&"aim", 1))
		if interrupted:
			assert_true(arena.move(&"rear", 103, 0))
		var result := arena.kernel.resolve_next(now)
		assert_eq(result.result, CombatKernel.Result.INTERRUPTED if interrupted else CombatKernel.Result.CLOSED)
		assert_eq(arena.kernel.is_chilled(&"aim", 1), not interrupted)
		assert_false(arena.kernel.is_chilled(&"rear", 1))
		assert_eq(arena.hp(&"aim").native_at_scale(0), 500 if interrupted else 480)


func test_lethal_lightning_rechecks_bleed_before_recording_death_statuses() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R01", &"R02")
	assert_true(arena.add(&"front", 30, 0, 25))
	assert_true(arena.add(&"flank", 40, 10, 100))
	assert_eq(arena.attack(1), Committed)
	var lethal := 0
	for hit: CombatKernel.Hit in arena.settle(1):
		if hit.eliminated:
			lethal += 1
			assert_eq(hit.family, &"R02.lightning")
			assert_false(hit.death_statuses.has(&"R01"))
	assert_eq(lethal, 1)


func test_lightning_cannot_rupture_a_teammates_only_bleed() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R01", &"R02")
	assert_true(arena.add(&"primary", 30, 0, 200))
	assert_true(arena.add(&"secondary", 85, 0, 200))
	assert_true(arena.add(&"partner", 120, 0, 100, FRIEND))
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"R01", &""], slots, {})
	var partner := StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
		&"partner", HOSTILE, HOSTILE, BLOCKER)
	assert_eq(partner.try_weapon(1, PlayerTargeting.new(), arena.candidates), Committed)
	assert_eq(arena.settle(1).size(), 1)
	assert_eq(arena.attack(11), Committed)
	var hits := arena.settle(11)
	assert_eq(hits.size(), 2)
	if hits.size() == 2:
		assert_eq(hits[1].family, &"R02.lightning")
		assert_eq(hits[1].target, &"secondary")
	var ticks := arena.settle(61)
	assert_eq(ticks.size(), 1)
	if ticks.size() == 1:
		assert_eq(ticks[0].origin.owner, &"partner")
		assert_eq(ticks[0].target, &"secondary")


func test_blood_wake_samples_real_motion_only_after_owned_bleed_exists() -> void:
	for resistance: float in [0.0, 1.0]:
		var arena := Arena.new(&"W01", &"H01", false, &"R01", &"R03")
		assert_true(arena.add(&"aim", 30, 0, 250, HOSTILE, true, &"", resistance))
		assert_true(arena.add(&"visitor", 150, 0, 100, HOSTILE, false))
		for tick: int in range(1, 108):
			if tick in [1, 61]:
				assert_eq(arena.attack(tick), Committed)
			if tick in [76, 106]:
				assert_true(arena.move(&"visitor", 60, 2))
			elif tick == 91:
				assert_true(arena.move(&"visitor", 60, 20))
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family == &"RP02.blood_wake":
					assert_eq(resistance, 0.0)
					assert_has([76, 91, 106], tick)
		assert_eq(arena.hp(&"visitor").native_at_scale(0), 92 if resistance == 0.0 else 100)
		assert_eq(arena.kernel.next_due().tick, 121)


func test_cinder_transfer_copies_pre_refresh_potency_and_duration_from_a_sword_collision() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R03", &"R04", {&"R04": true})
	assert_true(arena.add(&"donor", 45, 0, 100))
	assert_true(arena.add(&"receiver", 88, 0, 100))
	assert_eq(arena.attack(1), Committed)
	assert_eq(arena.settle(1).size(), 1)
	assert_eq(arena.attack(61), Committed)
	assert_eq(arena.settle(61).size(), 2)
	assert_eq(arena.hp(&"receiver").native_at_scale(0), 100)
	assert_eq(arena.geometry.circle_center(&"donor", 0).x, 85.0)
	assert_eq(arena.geometry.circle_center(&"receiver", 0).x, 88.0)
	var copied_ticks: Array[int] = []
	for hit: CombatKernel.Hit in arena.settle(121):
		if hit.target == &"receiver":
			assert_eq(hit.family, CombatBurn.FAMILY)
			assert_eq(hit.origin.owner, HERO)
			copied_ticks.append(hit.components[0].hp_removed.native_at_scale(2))
	assert_eq(copied_ticks, [350])
	for hit: CombatKernel.Hit in arena.settle(241):
		assert_ne(hit.target, &"receiver", "The donor's same-instant refresh cannot extend the copy.")
	assert_eq(arena.hp(&"donor").native_at_scale(0), 29)
	assert_eq(arena.hp(&"receiver").native_at_scale(2), 9650)


func test_cinder_transfer_requires_owned_prior_burn_a_pair_and_a_qualifying_collision() -> void:
	var donor := &"donor"
	var receiver := &"receiver"
	for control: String in ["first-hit", "same-instant", "teammate", "cover", "tangent", "full", "no-pair", "too-late"]:
		var flame := &"" if control == "no-pair" else &"R04"
		var arena := Arena.new(&"W01", &"H01", false, &"R03", flame, {&"R04": true})
		assert_true(arena.add(donor, 15, 0, 250, HOSTILE, true, &"", 1.0 if control == "full" else 0.0))
		assert_true(arena.add(receiver, 33, 6 if control == "tangent" else 0, 100))
		if control == "cover":
			assert_true(arena.wall(29.0, -20, 20))
		if control == "teammate":
			assert_true(arena.add(&"partner", 0, 10, 100, FRIEND))
		if control != "first-hit":
			var source := &"partner" if control == "teammate" else HERO
			var burn_tick := 2 if control == "same-instant" else 1
			assert_true(_elemental_hit(arena, source, donor, burn_tick, true, burn_tick - 1), control)
			if burn_tick == 1:
				assert_eq(arena.settle(1).size(), 1, control)
		var force_tick := 122 if control == "too-late" else 2
		var action := arena.swing_action(HERO, 1, force_tick)
		action.displacement = RealmSweep.Point.new(20, 0)
		action.burn = arena.rules.burn_application([])
		assert_true(arena.admit_swing(action, donor, force_tick), control)
		var hits := arena.settle(310)
		assert_gt(hits.size(), 1, control)
		for hit: CombatKernel.Hit in hits:
			assert_ne(hit.target, receiver, control)
		assert_eq(arena.hp(receiver).native_at_scale(0), 100, control)


func test_cinder_transfer_compares_the_owned_next_tick_and_preserves_its_phase() -> void:
	for base: int in [2, 4, 6]:
		var arena := Arena.new(&"W01", &"H01", false, &"R03", &"R04", {&"R04": true})
		assert_true(arena.add(&"donor", 15, 0, 250))
		assert_true(arena.add(&"receiver", 33, 0, 100))
		var donor := arena.swing_action(HERO, 1, 1)
		donor.burn = arena.rules.burn_application([])
		donor.burn.offense.base = Quantity.from_count(8)
		assert_true(arena.admit_swing(donor, &"donor", 1))
		assert_eq(arena.settle(1).size(), 1)
		var prior := arena.swing_action(HERO, 1, 30)
		prior.burn = arena.rules.burn_application([])
		prior.burn.offense.base = Quantity.from_count(base)
		assert_true(arena.admit_swing(prior, &"receiver", 30))
		assert_eq(arena.settle(30).size(), 1)
		var force := arena.swing_action(HERO, 1, 61)
		force.displacement = RealmSweep.Point.new(20, 0)
		assert_true(arena.admit_swing(force, &"donor", 61))
		assert_eq(arena.settle(61).size(), 2)
		assert_eq(arena.hp(&"receiver").native_at_scale(0), 99)
		var during := arena.settle(90)
		assert_eq(during.size(), 1)
		if during.size() == 1:
			assert_eq(during[0].target, &"receiver")
			assert_eq(during[0].components[0].hp_removed.native_at_scale(2), maxi(700, base * 175))
		var further_ticks := 0
		for hit: CombatKernel.Hit in arena.settle(210):
			if hit.target == &"receiver":
				further_ticks += 1
		assert_eq(further_ticks, 0 if base == 2 else 2)


func test_glacial_impact_scales_with_resisted_motion_and_caps_one_physical_hit() -> void:
	var target := &"aim"
	var owner := &"force-owner"
	for resistance: float in [0.0, 0.5, 1.0]:
		for mass: float in [1.0, 8.0]:
			var arena := Arena.new(&"W01", &"H01", false, &"R03", &"R05", {&"R05": true}, owner)
			assert_true(arena.add(target, 15, 0, 100, HOSTILE, true, &"", resistance, mass))
			assert_true(arena.add(&"bystander", 30, 0, 100, HOSTILE, false))
			assert_true(arena.wall(26, -20, 20))
			assert_true(_elemental_hit(arena, HERO, target, 1, false, 0))
			assert_eq(arena.settle(1).size(), 1)
			assert_eq(arena.attack(2), Committed)
			var hits := arena.settle(2)
			var damage := mini(1200, roundi(600 * mass * (1.0 - resistance) ** 2))
			assert_eq(hits.size(), 2 if damage > 0 else 1)
			assert_eq(arena.hp(target).native_at_scale(2), 7800 - damage)
			assert_eq(arena.hp(&"bystander").native_at_scale(0), 100)
			assert_true(arena.kernel.is_chilled(target, 2))
			if hits.size() == 2:
				assert_eq(hits[1].family, &"RP09.glacial_impact")
				assert_eq(hits[1].origin.owner, owner)
				assert_eq(hits[1].parent, hits[0].event)
				assert_eq(hits[1].components[0].kind, CombatAction.Damage.PHYSICAL)
				assert_null(hits[1].displacement)
				assert_eq(hits[0].displacement.stopped_by.size(), 1)
				assert_almost_eq(hits[1].contact_position.x, 23.0, 0.000001)
			var repeat := arena.swing_action(HERO, 1, 3)
			repeat.displacement = RealmSweep.Point.new(20, 0)
			assert_true(arena.admit_swing(repeat, target, 3))
			assert_eq(arena.settle(3).size(), 1, "Pushing again against a wall does not reopen contact.")


func test_glacial_impact_requires_the_pair_prior_owned_chill_and_a_real_stop() -> void:
	var target := &"aim"
	for control: String in ["first-hit", "same-instant", "teammate", "expired", "no-pair", "open", "resting"]:
		var frost := &"" if control == "no-pair" else &"R05"
		var arena := Arena.new(&"W01", &"H01", false, &"R03", frost, {&"R05": true})
		var start := 23.0 if control == "resting" else 15.0
		assert_true(arena.add(target, start, 0, 100))
		if control != "open":
			assert_true(arena.wall(26, -20, 20))
		var attack_tick := 122 if control == "expired" else 2
		if control == "teammate":
			assert_true(arena.add(&"partner", 0, 10, 100, FRIEND))
		if control != "first-hit":
			var source := &"partner" if control == "teammate" else HERO
			var chill_tick := 2 if control == "same-instant" else 1
			# A separate newly applied root at the collision's instant also fails pre-state.
			var slot := 1 if control == "same-instant" else 0
			assert_true(_elemental_hit(arena, source, target, chill_tick, false, slot))
			if chill_tick < attack_tick:
				assert_eq(arena.settle(chill_tick).size(), 1)
		assert_eq(arena.attack(attack_tick), Committed, control)
		var hits := arena.settle(attack_tick)
		assert_eq(hits.size(), 2 if control == "same-instant" else 1, control)
		for hit: CombatKernel.Hit in hits:
			assert_ne(hit.family, &"RP09.glacial_impact", control)
		assert_eq(arena.hp(target).native_at_scale(0), 80 if control == "first-hit" else 78, control)
		var end := 35.0 if control == "open" else 23.0
		assert_almost_eq(arena.geometry.circle_center(target, 0).x, end, 0.000001, control)


func test_glacial_impact_uses_the_normal_of_the_compound_member_that_contacts_the_wall() -> void:
	var target := &"aim"
	var arena := Arena.new(&"W01", &"H01", false, &"R03", &"R05", {&"R05": true})
	assert_true(arena.add(target, 15, 0, 100))
	assert_true(arena.geometry.add_circle(target, 1, RealmSweep.Point.new(15, 90), 3, HOSTILE))
	assert_true(arena.wall(26, 80, 125))
	assert_true(_elemental_hit(arena, HERO, target, 1, false, 0))
	assert_eq(arena.settle(1).size(), 1)
	var action := arena.swing_action(HERO, 2, 2)
	action.displacement = RealmSweep.Point.new(12, 16)
	assert_true(arena.admit_swing(action, target, 2))
	var draft := arena.kernel.resolve_next(CombatInstant.at_tick(2), 1)
	assert_eq(draft.result, CombatKernel.Result.YIELDED)
	assert_true(draft.hits.is_empty())
	assert_eq(arena.hp(target).native_at_scale(0), 98)
	assert_eq(arena.geometry.circle_center(target, 0).x, 15.0)
	var hits := arena.settle(2)
	assert_eq(hits.size(), 2)
	if hits.size() == 2:
		assert_almost_eq(hits[0].displacement.solid_approach, 12.0, 0.000001)
		assert_eq(hits[1].family, &"RP09.glacial_impact")
		assert_eq(hits[1].components[0].hp_removed.native_at_scale(2), 216)
	assert_eq(arena.hp(target).native_at_scale(2), 9384)
	assert_almost_eq(arena.geometry.circle_center(target, 1).x, 23.0, 0.000001)


func test_glacial_impact_uses_reduced_mass_and_the_strongest_tied_creature_contact() -> void:
	var target := &"mover"
	var owner := &"force-owner"
	for stronger_receiver: bool in [false, true]:
		var arena := Arena.new(&"W01", &"H01", false, &"R03", &"R05", {&"R05": true}, owner)
		assert_true(arena.add(target, 70, 0, 100, HOSTILE, true, &"", 0.0, 2.0))
		assert_true(arena.add(&"first", 88, 0, 100, HOSTILE, false, &"", 0.0, 2.0))
		if stronger_receiver:
			assert_true(arena.geometry.add_circle(target, 1, RealmSweep.Point.new(70, 20), 3, HOSTILE))
			assert_true(arena.add(&"second", 88, 20, 100, HOSTILE, false, &"", 0.0, 6.0))
			assert_true(arena.add(&"later", 92, 20, 100, HOSTILE, false, &"", 0.0, 12.0))
		assert_true(_elemental_hit(arena, HERO, target, 1, false, 0))
		assert_eq(arena.settle(1).size(), 1)
		assert_eq(arena.attack(2), Committed)
		var yielded := arena.kernel.resolve_next(CombatInstant.at_tick(2), 1)
		assert_eq(yielded.result, CombatKernel.Result.YIELDED)
		assert_true(yielded.hits.is_empty())
		assert_eq(arena.hp(target).native_at_scale(0), 98)
		assert_eq(arena.geometry.circle_center(target, 0).x, 70.0)
		var hits := arena.settle(2)
		assert_eq(hits.size(), 2)
		if hits.size() != 2:
			continue
		var damage := 900 if stronger_receiver else 600
		assert_eq(hits[1].family, &"RP09.glacial_impact")
		assert_eq(hits[1].origin.owner, owner)
		assert_eq(hits[1].parent, hits[0].event)
		assert_eq(hits[1].target, target)
		assert_eq(hits[1].components[0].kind, CombatAction.Damage.PHYSICAL)
		assert_eq(hits[1].components[0].hp_removed.native_at_scale(2), damage)
		assert_null(hits[1].displacement)
		assert_almost_eq(hits[1].contact_position.x, 82.0, 0.000001)
		assert_eq(hits[1].contact_position.y, 20.0 if stronger_receiver else 0.0)
		assert_eq(arena.geometry.circle_center(target, 0).x, 90.0)
		assert_eq(arena.hp(target).native_at_scale(2), 7800 - damage)
		assert_true(arena.kernel.is_chilled(target, 2))
		assert_eq(arena.hp(&"first").native_at_scale(0), 100)
		if stronger_receiver:
			assert_eq(arena.hp(&"second").native_at_scale(0), 100)
			assert_eq(arena.hp(&"later").native_at_scale(0), 100)


func test_glacial_impact_creature_contact_requires_owned_prior_chill_and_real_approach() -> void:
	var target := &"mover"
	for control: String in ["first-hit", "same-instant", "teammate", "standing", "tangent", "full", "half"]:
		var arena := Arena.new(&"W01", &"H01", false, &"R03", &"R05", {&"R05": true})
		var resistance := 1.0 if control == "full" else (0.5 if control == "half" else 0.0)
		assert_true(arena.add(target, 15, 0, 100, HOSTILE, true, &"", resistance), control)
		var x := 33.0
		if control == "standing":
			x = 21.0
		elif control == "half":
			x = 29.0
		assert_true(arena.add(&"receiver", x, 6.0 if control == "tangent" else 0.0, 100, HOSTILE, false), control)
		if control == "teammate":
			assert_true(arena.add(&"partner", 0, 10, 100, FRIEND))
		if control != "first-hit":
			var source := &"partner" if control == "teammate" else HERO
			var chill_tick := 2 if control == "same-instant" else 1
			assert_true(_elemental_hit(arena, source, target, chill_tick, false, chill_tick - 1), control)
			if chill_tick == 1:
				assert_eq(arena.settle(1).size(), 1, control)
		var swing := arena.swing_action(HERO, 20, 2)
		swing.displacement = RealmSweep.Point.new(20, 0)
		swing.chill = arena.rules.chill_application()
		assert_true(arena.admit_swing(swing, target, 2), control)
		var damage := 0
		for hit: CombatKernel.Hit in arena.settle(2):
			if hit.family == &"RP09.glacial_impact":
				damage += int(hit.components[0].hp_removed.native_at_scale(2))
		assert_eq(damage, 75 if control == "half" else 0, control)
		assert_eq(arena.hp(&"receiver").native_at_scale(0), 100, control)


func test_force_elemental_pairs_certify_the_creature_contact_from_an_ordinary_sword_attack() -> void:
	for element: StringName in [&"R04", &"R05"]:
		var arena := Arena.new(&"W01", &"H01", false, &"R03", element, {element: true})
		assert_true(arena.add(&"mover", 70, 0, 100))
		assert_true(arena.add(&"receiver", 90, 0, 100))
		assert_eq(arena.attack(1), Committed)
		var hits := arena.settle(1)
		assert_eq(hits.size(), 1)
		if hits.size() != 1:
			continue
		var evidence := hits[0].creature_contacts
		assert_not_null(evidence)
		if evidence == null:
			continue
		assert_true(evidence.certified)
		assert_eq(evidence.first.size(), 1)
		if evidence.first.size() != 1:
			continue
		var contact := evidence.first[0]
		assert_eq(contact.creature, &"receiver")
		assert_eq(contact.life, 1)
		assert_almost_eq(contact.time.earliest, 0.7, 0.000001)
		assert_almost_eq(contact.approach_distance, 14.0, 0.000001)
		assert_almost_eq(contact.normal.x, 1.0, 0.000001)
		assert_eq(contact.normal.y, 0.0)
		assert_eq(arena.geometry.circle_center(&"mover", 0).x, 90.0)
		assert_eq(arena.geometry.circle_center(&"receiver", 0).x, 90.0)
		assert_eq(arena.hp(&"receiver").native_at_scale(0), 100)
		assert_false(arena.kernel.is_chilled(&"receiver", 1))


func test_settled_creature_contact_rejects_overlap_tangency_ineligible_targets_and_unreached_paths() -> void:
	var blank: Array[String] = ["full-resistance", "force-only", "other-owner", "nonhostile"]
	for control: String in ["standing", "touching", "blocked", "wall-tie", "full-resistance", "half", "tangent",
			"tiny", "other-owner", "force-only", "friendly", "nonhostile", "incompatible", "dead"]:
		var frost := &"" if control == "force-only" else &"R05"
		var arena := Arena.new(&"W01", &"H01", false, &"R03", frost, {&"R05": true})
		var resistance := 1.0 if control == "full-resistance" else (0.5 if control == "half" else 0.0)
		assert_true(arena.add(&"mover", 15, 0, 100, HOSTILE, true, &"", resistance))
		var position := Vector2(33, 0)
		match control:
			"standing": position.x = 20.0
			"touching": position.x = 21.0
			"tangent": position.y = 6.0
			"tiny": position.x = 21.00390625
		var kind := FRIEND if control == "friendly" else (OBJECT if control == "incompatible" else HOSTILE)
		assert_true(arena.add(&"receiver", position.x, position.y, 100, kind))
		if control == "friendly":
			assert_true(arena.geometry.change_category(&"receiver", 0, HOSTILE))
		if control in ["blocked", "wall-tie"]:
			assert_true(arena.wall(29.0 if control == "blocked" else 30.0, -20, 20))
		if control == "dead":
			assert_true(arena.swing_from(HERO, &"receiver", 100, 1))
			assert_eq(arena.settle(1).size(), 1)
		if control == "other-owner":
			assert_true(arena.add(&"partner", 0, 10, 100, FRIEND))
		var action := arena.swing_action(&"partner" if control == "other-owner" else HERO, 1, 2)
		action.displacement = RealmSweep.Point.new(20, 0)
		assert_true(arena.admit_swing(action, &"mover", 2, control != "nonhostile"))
		var hits := arena.settle(2)
		assert_eq(hits.size(), 1, control)
		if hits.size() != 1:
			continue
		if control in blank:
			assert_null(hits[0].creature_contacts, control)
		else:
			var evidence := hits[0].creature_contacts
			assert_not_null(evidence, control)
			if evidence != null:
				assert_true(evidence.certified, control)
				assert_true(evidence.first.is_empty(), control)


func test_settled_creature_contact_orders_compound_hits_and_suppresses_standing_members() -> void:
	for standing: bool in [false, true]:
		var arena := Arena.new(&"W01", &"H01", false, &"R03", &"R05", {&"R05": true})
		assert_true(arena.add(&"mover", 15, 0, 100))
		assert_true(arena.geometry.add_circle(&"mover", 2, RealmSweep.Point.new(15, 40), 3, HOSTILE))
		assert_true(arena.geometry.add_circle(&"mover", 1, RealmSweep.Point.new(15, 20), 3, HOSTILE))
		assert_true(arena.add(&"zeta", 30, 0, 100))
		assert_true(arena.add(&"later", 34, 0, 100))
		assert_true(arena.add(&"alpha", 30, 20, 100))
		assert_true(arena.geometry.add_circle(&"alpha", 1, RealmSweep.Point.new(20 if standing else 30, 40), 3, HOSTILE))
		var action := arena.swing_action(HERO, 1, 1)
		action.displacement = RealmSweep.Point.new(20, 0)
		assert_true(arena.admit_swing(action, &"mover", 1))
		var hits := arena.settle(1)
		assert_eq(hits.size(), 1)
		if hits.size() != 1:
			continue
		var evidence := hits[0].creature_contacts
		assert_not_null(evidence)
		if evidence == null:
			continue
		assert_true(evidence.certified)
		var actual: Array[Array] = []
		for contact: CombatCreatureContact.Contact in evidence.first:
			actual.append([contact.creature, contact.mover_shape, contact.creature_shape])
			assert_almost_eq(contact.time.earliest, 0.45, 0.000001)
		assert_eq(actual, [[&"zeta", 0, 0]] if standing else [[&"alpha", 1, 0], [&"zeta", 0, 0]])


func test_tangency_cannot_certify_inward_travel_when_a_rounded_time_lies_before_contact() -> void:
	var certifier := RealmCircleTime.new()
	var start := RealmSweep.Point.new(0, 0)
	var finish := RealmSweep.Point.new(10_000_000_000_000_000.0, 0)
	var center := RealmSweep.Point.new(1_000_000_000_000_001.0, 6)
	var tangent := certifier.measure(start, finish, 3, center, center, 3)
	assert_eq(tangent.outcome, RealmCircleTime.Result.HIT)
	assert_true(tangent.earliest < tangent.latest)
	assert_false(certifier.certifies_circle_approach(tangent, start, finish, 3, center, 3,
		CombatCreatureContact.MIN_NORMAL_APPROACH))


func test_forced_creature_contact_reopens_after_real_separation() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R03", &"R04", {&"R04": true})
	assert_true(arena.add(&"mover", 70, 0, 100))
	assert_true(arena.add(&"receiver", 90, 0, 100))
	for tick: int in [1, 2, 3]:
		var action := arena.swing_action(HERO, 1, tick)
		action.displacement = RealmSweep.Point.new(-20 if tick == 2 else 20, 0)
		assert_true(arena.admit_swing(action, &"mover", tick))
		var hits := arena.settle(tick)
		assert_eq(hits.size(), 1)
		if hits.size() != 1:
			continue
		var evidence := hits[0].creature_contacts
		assert_not_null(evidence)
		if evidence != null:
			assert_true(evidence.certified)
			assert_eq(evidence.first.size(), 0 if tick == 2 else 1)
		assert_eq(arena.geometry.circle_center(&"mover", 0).x, 70.0 if tick == 2 else 90.0)


func test_settled_creature_contact_survives_publication_after_a_later_solid_stop() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R03", &"R05", {&"R05": true})
	assert_true(arena.add(&"mover", 15, 0, 100))
	assert_true(arena.add(&"receiver", 30, 0, 100))
	assert_true(arena.wall(32, -20, 20))
	assert_true(_elemental_hit(arena, HERO, &"mover", 1, false, 0))
	assert_eq(arena.settle(1).size(), 1)
	var action := arena.swing_action(HERO, 1, 2)
	action.displacement = RealmSweep.Point.new(20, 0)
	assert_true(arena.admit_swing(action, &"mover", 2))
	var yielded := arena.kernel.resolve_next(CombatInstant.at_tick(2), 1)
	assert_eq(yielded.result, CombatKernel.Result.YIELDED)
	assert_true(yielded.hits.is_empty())
	assert_eq(arena.geometry.circle_center(&"mover", 0).x, 15.0)
	var hits := arena.settle(2)
	assert_eq(hits.size(), 2)
	if hits.size() != 2:
		return
	assert_eq(hits[1].family, &"RP09.glacial_impact")
	assert_almost_eq(hits[1].contact_position.x, 29.0, 0.000001)
	assert_eq(hits[1].components[0].hp_removed.native_at_scale(2), 600)
	assert_eq(hits[0].displacement.stopped_by.size(), 1)
	assert_almost_eq(arena.geometry.circle_center(&"mover", 0).x, 29.0, 0.000001)
	var evidence := hits[0].creature_contacts
	assert_not_null(evidence)
	if evidence == null:
		return
	assert_true(evidence.certified)
	assert_eq(evidence.first.size(), 1)
	if evidence.first.size() == 1:
		assert_eq(evidence.first[0].creature, &"receiver")
		assert_almost_eq(evidence.first[0].approach_distance, 9.0, 0.000001)
	assert_eq(arena.hp(&"receiver").native_at_scale(0), 100)


func test_force_translates_all_body_circles_and_clips_at_an_unstruck_members_wall() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R03")
	assert_true(arena.add(&"aim", 30, 0, 100))
	assert_true(arena.geometry.add_circle(&"aim", 1, RealmSweep.Point.new(30, 90), 3, HOSTILE))
	assert_true(arena.wall(44, 84, 96))
	assert_eq(arena.attack(1), Committed)
	var hits := arena.settle(1)
	assert_eq(hits.size(), 1)
	if hits.size() == 1:
		assert_not_null(hits[0].displacement)
		assert_eq(hits[0].displacement.stopped_by.size(), 1)
	var primary := arena.geometry.circle_center(&"aim", 0)
	var secondary := arena.geometry.circle_center(&"aim", 1)
	assert_almost_eq(primary.x, 41.0, 0.000001)
	assert_eq(secondary.x, primary.x)
	assert_eq(secondary.y - primary.y, 90.0)


func test_sword_force_uses_the_same_compound_contact_when_slots_register_in_reverse() -> void:
	for reversed: bool in [false, true]:
		var arena := Arena.new(&"W01", &"H01", false, &"R03")
		assert_true(arena.move(HERO, 0, 40))
		var secondary_pose := RealmSweep.Point.new(30, 55)
		if reversed:
			assert_true(arena.geometry.add_circle(&"beast", 1, secondary_pose, 3, HOSTILE))
		assert_true(arena.add(&"beast", 30, 25, 100, HOSTILE, false))
		if not reversed:
			assert_true(arena.geometry.add_circle(&"beast", 1, secondary_pose, 3, HOSTILE))
		assert_true(arena.add(&"aim", 70, 40, 100))
		assert_eq(arena.attack(1), Committed)
		var hits := arena.settle(1)
		var contacted: Array[int] = []
		for hit: CombatKernel.Hit in hits:
			if hit.target == &"beast":
				contacted.append(hit.shape)
		assert_eq(contacted, [0])
		var primary := arena.geometry.circle_center(&"beast", 0)
		var secondary := arena.geometry.circle_center(&"beast", 1)
		assert_almost_eq(primary.y, 16.055728, 0.000001)
		assert_almost_eq(secondary.y - primary.y, 30.0, 0.000001)


func test_force_sword_uses_actual_target_direction_resistance_and_wall_clearance() -> void:
	for rune: StringName in [&"", &"R03"]:
		var arena := Arena.new(&"W01", &"H01", false, rune)
		assert_true(arena.add(&"aim", 15, 0, 100))
		assert_true(arena.add(&"flank", 30, 40, 100, HOSTILE, true, &"", 0.5))
		assert_true(arena.add(&"immune", 48, -24, 100, HOSTILE, true, &"", 1.0))
		assert_true(arena.wall(26, -6, 6))
		assert_eq(arena.attack(1), Committed)
		var hits := arena.settle(1)
		assert_eq(hits.size(), 3)
		var flank := arena.geometry.circle_center(&"flank", 0)
		assert_eq(flank.x, 36.0 if rune == &"R03" else 30.0)
		assert_eq(flank.y, 48.0 if rune == &"R03" else 40.0)
		var aim := arena.geometry.circle_center(&"aim", 0)
		if rune == &"R03":
			assert_gt(aim.x, 15.0)
			assert_lte(aim.x, 23.0)
		else:
			assert_eq(aim.x, 15.0)
		assert_eq(arena.geometry.circle_center(&"immune", 0).x, 48.0)
		for id: StringName in [&"aim", &"flank", &"immune"]:
			assert_eq(arena.hp(id).native_at_scale(0), 80)


func test_force_arrow_keeps_its_heading_and_staff_pushes_from_its_committed_center() -> void:
	for weapon: StringName in [&"W02", &"W03"]:
		var arena := Arena.new(weapon, &"H01", false, &"R03")
		assert_true(arena.add(&"aim", 50, 0, 100))
		assert_true(arena.add(&"interceptor", 20, 80, 100, HOSTILE, false))
		assert_eq(arena.attack(1), Committed)
		assert_true(arena.move(&"aim", 50, 120))
		assert_true(arena.move(&"interceptor", 32 if weapon == &"W02" else 50, 2 if weapon == &"W02" else -18))
		for tick: int in range(1, 26):
			assert_true(arena.combat.advance(tick))
			arena.settle(tick)
		var pose := arena.geometry.circle_center(&"interceptor", 0)
		assert_eq(pose.x, 52.0 if weapon == &"W02" else 50.0)
		assert_eq(pose.y, 2.0 if weapon == &"W02" else -38.0)
		assert_eq(arena.hp(&"interceptor").native_at_scale(0), 76)


func test_lightning_and_storm_relay_choose_from_the_struck_and_displaced_positions() -> void:
	for force: StringName in [&"", &"R03"]:
		for resistance: float in [0.0, 1.0]:
			var arena := Arena.new(&"W02", &"H01", false, &"R02", force)
			assert_true(arena.add(&"primary", 50, 0, 100, HOSTILE, true, &"", resistance))
			assert_true(arena.add(&"first", 30, 32, 100, HOSTILE, false))
			assert_true(arena.add(&"second", 90, 30, 100, HOSTILE, false))
			assert_eq(arena.attack(1), Committed)
			var hits: Array[CombatKernel.Hit] = []
			for tick: int in range(1, 8):
				assert_true(arena.combat.advance(tick))
				hits.append_array(arena.settle(tick))
			var relay := force == &"R03" and resistance == 0.0
			assert_eq(hits.size(), 3 if relay else 2)
			assert_eq(arena.hp(&"primary").native_at_scale(0), 76)
			assert_eq(arena.hp(&"first").native_at_scale(0), 90)
			assert_eq(arena.hp(&"second").native_at_scale(0), 90 if relay else 100)
			for hit: CombatKernel.Hit in hits:
				if hit.target == &"primary":
					continue
				assert_eq(hit.origin.owner, HERO)
				assert_eq(hit.parent, hits[0].event)
				assert_eq(hit.wave, hits[0].wave + 1)
				assert_eq(hit.family, &"R02.lightning" if hit.target == &"first" else &"RP03.storm_relay")
				assert_eq(hit.arc_start.x, 50.0 if hit.target == &"first" else 70.0)
				assert_eq(hit.arc_end.x, 30.0 if hit.target == &"first" else 90.0)


func test_lightning_and_relay_break_equal_distance_ties_by_stable_target_id() -> void:
	for reversed: bool in [false, true]:
		var arena := Arena.new(&"W02", &"H01", false, &"R02", &"R03")
		assert_true(arena.move(HERO, 0, 45))
		assert_true(arena.add(&"primary", 50, 45, 100))
		var ids: Array[StringName] = [&"alpha", &"beta", &"north", &"south"]
		if reversed:
			ids.reverse()
		for id: StringName in ids:
			var initial := id in [&"alpha", &"beta"]
			assert_true(arena.add(id, 40 if initial else 75, 35 if id in [&"alpha", &"north"] else 55,
				100, HOSTILE, false))
		assert_eq(arena.attack(1), Committed)
		var arcs: Dictionary[StringName, StringName] = {}
		for tick: int in range(1, 8):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family != &"W02":
					assert_false(arcs.has(hit.family))
					arcs[hit.family] = hit.target
		assert_eq(arcs.get(&"R02.lightning"), &"alpha")
		assert_eq(arcs.get(&"RP03.storm_relay"), &"north")


func test_sword_cleave_gives_the_same_parent_the_lethal_arc_when_shapes_register_in_reverse() -> void:
	for reversed: bool in [false, true]:
		var arena := Arena.new(&"W01", &"H01", false, &"R02", &"R01")
		assert_true(arena.move(HERO, 0, 40))
		var ids: Array[StringName] = [&"alpha", &"beta"]
		if reversed:
			ids.reverse()
		for id: StringName in ids:
			assert_true(arena.add(id, 60, 18 if id == &"alpha" else 62, 100))
		assert_true(arena.add(&"gamma", 95, 40, 10, HOSTILE, false))
		assert_eq(arena.attack(1), Committed)
		var alpha_event := 0
		var winning_parents: Array[int] = []
		for hit: CombatKernel.Hit in arena.settle(1):
			if hit.family == &"W01" and hit.target == &"alpha":
				assert_eq(hit.origin.delivery_part, 1)
				alpha_event = hit.event
			if hit.family == &"R02.lightning" and hit.target == &"gamma" and hit.eliminated:
				winning_parents.append(hit.parent)
		assert_gt(alpha_event, 0)
		assert_eq(winning_parents, [alpha_event])


func test_lightning_refuses_a_secondary_behind_cover_or_outside_reach() -> void:
	var arena := Arena.new(&"W02", &"H01", false, &"R02")
	assert_true(arena.add(&"primary", 50, 0, 100))
	assert_true(arena.add(&"covered", 78, 12, 100, HOSTILE, false))
	assert_true(arena.add(&"distant", 50, 75, 100, HOSTILE, false))
	assert_true(arena.wall(62, -15, 20))
	assert_eq(arena.attack(1), Committed)
	var hits: Array[CombatKernel.Hit] = []
	for tick: int in range(1, 8):
		assert_true(arena.combat.advance(tick))
		hits.append_array(arena.settle(tick))
	assert_eq(hits.size(), 1)
	assert_eq(arena.hp(&"covered").native_at_scale(0), 100)
	assert_eq(arena.hp(&"distant").native_at_scale(0), 100)


func test_bloodfire_pulses_recheck_ground_contact_and_a_field_kill_cannot_create_another() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R01", &"R04", {&"R04": true})
	assert_not_null(arena.combat)
	assert_true(arena.add(&"first", 30, 0, 30))
	assert_true(arena.add(&"second", 45, 0, 24))
	assert_eq(arena.attack(1), Committed)
	assert_eq(arena.settle(1).size(), 2)
	assert_true(arena.swing_from(HERO, &"first", 20, 2))
	var started := arena.settle(2)
	assert_eq(started.size(), 1)
	var fields := arena.kernel.bloodfire_cues(HERO, REALM)
	assert_eq(fields.size(), 1)
	if fields.size() != 1:
		return
	assert_eq(fields[0].center.x, 30.0)
	assert_eq([fields[0].began, fields[0].ends], [2, 92])
	assert_true(arena.add(&"visitor", 45, -12, 100))
	assert_true(arena.geometry.add_circle(&"visitor", 1, RealmSweep.Point.new(48, -12), 2.0, HOSTILE))
	assert_true(arena.add(&"screened", 30, 22, 100))
	assert_true(arena.add(&"airborne", 25, -17, 100, HOSTILE, true, &"", 0.0, 1.0, false))
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(21, 11)
	wall.last = RealmSweep.Point.new(39, 11)
	assert_true(arena.geometry.add_segment(&"screen", 0, wall, BLOCKER, false))
	assert_true(arena.settle(31).is_empty())
	var first_pulse := arena.settle(32)
	var reached: Array[StringName] = []
	for hit: CombatKernel.Hit in first_pulse:
		assert_eq(hit.family, StarterCombatRules.BLOODFIRE)
		if hit.dealt_hostile_damage():
			reached.append(hit.target)
			assert_eq(hit.components[0].kind, CombatAction.Damage.MAGICAL)
	assert_eq(reached, [&"second", &"visitor"])
	assert_eq(arena.hp(&"second").native_at_scale(0), 0)
	assert_eq(arena.kernel.bloodfire_cues(HERO, REALM).size(), 1)
	assert_true(arena.move(&"visitor", 72, -12))
	assert_true(arena.geometry.commit_circle_pose(&"visitor", 1, RealmSweep.Point.new(75, -12)))
	var later := arena.settle(62)
	for hit: CombatKernel.Hit in later:
		assert_false(hit.dealt_hostile_damage())
	assert_true(arena.move(&"visitor", 45, -12))
	assert_true(arena.geometry.commit_circle_pose(&"visitor", 1, RealmSweep.Point.new(48, -12)))
	arena.settle(92)
	assert_eq(arena.hp(&"visitor").native_at_scale(0), 90)
	assert_eq(arena.hp(&"airborne").native_at_scale(0), 100)
	assert_eq(arena.hp(&"screened").native_at_scale(0), 100)
	assert_true(arena.kernel.bloodfire_cues(HERO, REALM).is_empty())
	assert_null(arena.kernel.next_due())


func test_bloodfire_requires_the_pair_and_the_kill_owners_already_active_statuses() -> void:
	for scenario: String in ["unpaired", "first_hit", "other_owner", "expired"]:
		var burn := &"" if scenario == "unpaired" else &"R04"
		var arena := Arena.new(&"W01", &"H01", false, &"R01", burn, {&"R04": true})
		assert_true(arena.add(&"first", 30, 0, 12 if scenario == "first_hit" else 100))
		assert_true(arena.add(&"other", 0, -50, 100, FRIEND))
		if scenario == "other_owner":
			var primer := arena.swing_action(&"other", 20, 1)
			primer.burn = arena.rules.burn_application([])
			primer.bleed = arena.rules.bleed_application([])
			assert_true(arena.admit_swing(primer, &"first", 1))
		else:
			assert_eq(arena.attack(1), Committed)
		assert_eq(arena.settle(1).size(), 1)
		if scenario == "expired":
			arena.settle(182)
		if scenario != "first_hit":
			var tick := 183 if scenario == "expired" else 2
			assert_true(arena.swing_from(HERO, &"first", 150, tick))
			assert_eq(arena.settle(tick).size(), 1)
		assert_eq(arena.hp(&"first").native_at_scale(0), 0)
		assert_true(arena.kernel.bloodfire_cues(HERO, REALM).is_empty(), scenario)


func test_transmutation_transfers_bounded_owner_statuses_once_and_refuses_cover_or_chains() -> void:
	var arena := Arena.new(&"W01", &"H08", false, &"", &"", {&"H08": true})
	assert_true(arena.add(&"donor", 42, 0, 500))
	assert_true(arena.add(&"receiver", 78, 0, 500, HOSTILE, true, &"", 0.0, 1.0, true, 5000))
	assert_true(arena.add(&"covered", 48, 22, 500))
	assert_true(arena.add(&"late", 126, 0, 500))
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(20, 10)
	wall.last = RealmSweep.Point.new(90, 10)
	assert_true(arena.geometry.add_segment(&"transmutation-cover", 0, wall, BLOCKER, true))
	var primer := arena.swing_action(HERO, 1, 1)
	primer.burn = arena.rules.burn_application([])
	primer.chill = arena.rules.chill_application()
	assert_true(arena.admit_swing(primer, &"donor", 1))
	assert_eq(arena.settle(1).size(), 1)
	assert_eq(arena.combat.try_manual(2, RealmSweep.Point.new(60, 0)), Committed)
	assert_eq(arena.combat.try_manual(2, RealmSweep.Point.new(40, 0)), StarterCombat.Attempt.REJECTED)
	assert_true(arena.settle(31).is_empty())
	assert_true(arena.settle(32).is_empty())
	assert_true(arena.kernel.is_chilled(&"receiver", 32))
	assert_false(arena.kernel.is_chilled(&"covered", 32))
	assert_almost_eq(arena.kernel.voluntary_movement_multiplier(&"receiver", 32), 0.925, 0.000001)
	assert_true(arena.kernel.is_chilled(&"receiver", 76))
	assert_false(arena.kernel.is_chilled(&"receiver", 77))
	var donors: Dictionary = arena.kernel._burns.get(&"donor", {})
	var receivers: Dictionary = arena.kernel._burns.get(&"receiver", {})
	assert_eq(donors.size(), 1)
	assert_eq(receivers.size(), 1)
	if donors.size() != 1 or receivers.size() != 1:
		return
	var original: CombatBurn = donors.values()[0]
	var copied: CombatBurn = receivers.values()[0]
	var at := CombatInstant.at_tick(32)
	var offer := original.bounded_transfer(at, CombatTransmutation.TRANSFER_SHARE)
	assert_eq(original.deadline().tick, 61)
	assert_eq(copied.deadline().tick, 92)
	assert_eq(copied.due_through(copied.deadline()).unmitigated.compare(offer.potency), 0)
	assert_true(arena.move(&"donor", -20, 0))
	assert_true(arena.move(&"late", 55, 0))
	arena.settle(62)
	assert_false(arena.kernel.is_chilled(&"late", 62))
	assert_false(arena.kernel._burns.has(&"late"))
	assert_false(arena.kernel._burns.has(&"covered"))
	var marks: Array[CombatKernel.FieldCue] = []
	var fields := arena.kernel.transmutation_cues(HERO, REALM, marks)
	assert_eq(fields.size(), 1)
	assert_eq(marks.size(), 3)
	arena.settle(122)
	assert_false(arena.kernel.has_transmutation(HERO))


func test_isolated_transmutation_requires_the_owners_prior_pair_and_does_not_consume_it() -> void:
	for scope: String in ["paired", "lone", "foreign"]:
		var arena := Arena.new(&"W01", &"H08", false, &"", &"", {&"H08": true})
		assert_true(arena.add(&"target", 45, 0, 500))
		assert_true(arena.add(&"guest", 0, 65, 100, FRIEND))
		assert_true(arena.wall(20, -28, -12))
		assert_eq(arena.combat.try_manual(1, RealmSweep.Point.new(40, -40)), StarterCombat.Attempt.REJECTED)
		var primer := arena.swing_action(&"guest" if scope == "foreign" else HERO, 1, 1)
		primer.burn = arena.rules.burn_application([])
		if scope != "lone":
			primer.chill = arena.rules.chill_application()
		assert_true(arena.admit_swing(primer, &"target", 1))
		assert_eq(arena.settle(1).size(), 1)
		assert_eq(arena.combat.try_manual(2, RealmSweep.Point.new(45, 0)), Committed)
		var pulses: Array[int] = []
		for tick: int in [32, 62, 92, 122]:
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family != CombatTransmutation.ID:
					continue
				pulses.append(tick)
				assert_eq(hit.origin.owner, HERO)
				assert_eq(hit.components[0].hp_removed.native_at_scale(0), 8)
		assert_eq(pulses, [32, 62, 92] if scope == "paired" else [], scope)
		assert_false(arena.kernel.has_transmutation(HERO))
		assert_true(arena.kernel._burns.has(&"target"))


func test_flashfire_uses_owned_pre_child_burn_and_posts_once_per_reached_body() -> void:
	for mode: String in ["owned", "teammate", "absent", "unpaired", "blocked", "immune"]:
		var flame := &"" if mode == "unpaired" else &"R04"
		var arena := Arena.new(&"W02", &"H01", false, &"R02", flame, {&"R04": true})
		assert_true(arena.add(&"primary", 50, 0, 100))
		assert_true(arena.add(&"first", 50, 20, 100, HOSTILE, false))
		assert_true(arena.add(&"near", 72, 28, 100, HOSTILE, false))
		assert_true(arena.geometry.add_circle(&"near", 1, RealmSweep.Point.new(70, 27), 3.0, HOSTILE))
		if mode != "absent":
			var source := HERO
			if mode == "teammate":
				source = &"partner"
				assert_true(arena.add(source, 0, 5, 100, FRIEND))
			var primer := arena.swing_action(source, 1, 1)
			primer.burn = arena.rules.burn_application([])
			assert_true(arena.admit_swing(primer, &"first", 1))
			assert_eq(arena.settle(1).size(), 1)
		if mode == "blocked":
			assert_true(arena.wall(60, 21, 50))
		if mode == "immune":
			var defense := CombatantState.Defense.new()
			defense.immune = true
			assert_true(arena.kernel.set_defense(&"first", 1, CombatAction.Damage.MAGICAL, defense))
		assert_eq(arena.attack(2), Committed)
		var sparks: Array[CombatKernel.Hit] = []
		var arcs: Array[CombatKernel.Hit] = []
		for tick: int in range(2, 11):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family == &"R02.lightning":
					arcs.append(hit)
				elif hit.family == StarterCombatRules.FLASHFIRE:
					sparks.append(hit)
		assert_eq(arcs.size(), 1)
		assert_eq(sparks.size(), 3 if mode == "owned" else (2 if mode == "blocked" else 0), mode)
		assert_eq(arena.hp(&"near").native_at_scale(0), 92 if mode == "owned" else 100)
		assert_eq(arena.hp(&"primary").native_at_scale(0), 68 if mode in ["owned", "blocked"] else 76)
		if mode == "owned" and arcs.size() == 1:
			for hit: CombatKernel.Hit in sparks:
				assert_eq(hit.parent, arcs[0].event)
				assert_eq(hit.origin.owner, HERO)
				assert_eq(hit.components[0].kind, CombatAction.Damage.MAGICAL)
			var burns := arena.settle(61)
			assert_eq(burns.size(), 1)
			if burns.size() == 1:
				assert_eq(burns[0].family, CombatBurn.FAMILY)
				assert_eq(burns[0].target, &"first")
				assert_eq(burns[0].origin.committed_at.tick, 1)
				assert_eq(burns[0].components[0].hp_removed.native_at_scale(0), 7)


func test_same_instant_flashfire_competition_uses_the_first_delivery_part() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R02", &"R04", {&"R04": true})
	assert_true(arena.move(HERO, 0, 40))
	assert_true(arena.add(&"alpha", 60, 18, 100))
	assert_true(arena.add(&"beta", 60, 62, 100))
	assert_eq(arena.attack(1), Committed)
	var hits := arena.settle(1)
	assert_eq(hits.size(), 5)
	var bursts: Array[StringName] = []
	for hit: CombatKernel.Hit in hits:
		if hit.family == StarterCombatRules.FLASHFIRE:
			bursts.append(hit.target)
			assert_eq(hit.origin.delivery_part, 1)
	assert_eq(bursts, [&"beta"])


func test_flashfire_budget_follows_one_beam_across_pulses() -> void:
	var arena := Arena.new(&"W09", &"H01", false, &"R02", &"R04", {&"W09": true, &"R04": true})
	assert_true(arena.add(&"primary", 50, 0, 300))
	assert_true(arena.add(&"first", 50, 40, 300, HOSTILE, false))
	var primer := arena.swing_action(HERO, 1, 1)
	primer.burn = arena.rules.burn_application([])
	assert_true(arena.admit_swing(primer, &"first", 1))
	assert_eq(arena.settle(1).size(), 1)
	assert_eq(arena.attack(2), Committed)
	var arcs: Array[int] = []
	var bursts: Array[int] = []
	for tick: int in range(2, 61):
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == &"R02.lightning":
				arcs.append(tick)
			elif hit.family == StarterCombatRules.FLASHFIRE:
				bursts.append(tick)
	assert_eq(arcs, [2, 17, 32, 47])
	assert_eq(bursts, [2])
	assert_eq(arena.hp(&"first").native_at_scale(0), 251)


func test_conductive_rime_uses_the_childs_owned_chill_and_stops_after_one_jump() -> void:
	for mode: String in ["owned", "teammate", "absent", "no_pair", "blocked", "immune"]:
		var frost := &"" if mode == "no_pair" else &"R05"
		var arena := Arena.new(&"W02", &"H01", false, &"R02", frost, {&"R05": true})
		assert_true(arena.add(&"primary", 50, 0, 100))
		assert_true(arena.add(&"first", 50, 25, 100, HOSTILE, false))
		assert_true(arena.add(&"next", 82, 45, 100, HOSTILE, false))
		assert_true(arena.add(&"distant", 50, 100, 100, HOSTILE, false))
		if mode != "absent":
			var owner := HERO
			if mode == "teammate":
				owner = &"partner"
				assert_true(arena.add(owner, 0, 5, 100, FRIEND))
			var primer := arena.swing_action(owner, 1, 1)
			primer.chill = arena.rules.chill_application()
			assert_true(arena.admit_swing(primer, &"first", 1))
			if mode == "owned":
				var next_primer := arena.swing_action(HERO, 1, 1)
				next_primer.origin.source_slot = 1
				next_primer.chill = arena.rules.chill_application()
				assert_true(arena.admit_swing(next_primer, &"next", 1))
			assert_eq(arena.settle(1).size(), 2 if mode == "owned" else 1)
		if mode == "blocked":
			assert_true(arena.wall(65, 33, 60))
		if mode == "immune":
			var defense := CombatantState.Defense.new()
			defense.immune = true
			assert_true(arena.kernel.set_defense(&"first", 1, CombatAction.Damage.MAGICAL, defense))
		assert_eq(arena.attack(2), Committed)
		var hits: Array[CombatKernel.Hit] = []
		for tick: int in range(2, 11):
			assert_true(arena.combat.advance(tick))
			hits.append_array(arena.settle(tick))
		assert_eq(hits.size(), 3 if mode == "owned" else 2, mode)
		assert_eq(arena.hp(&"primary").native_at_scale(0), 76)
		assert_eq(arena.hp(&"next").native_at_scale(0), 93 if mode == "owned" else 100)
		assert_eq(arena.hp(&"distant").native_at_scale(0), 100)
		assert_eq(arena.kernel.is_chilled(&"next", 10), mode == "owned")
		assert_eq(arena.kernel.is_chilled(&"first", 10), mode != "absent")
		if mode == "owned" and hits.size() == 3:
			assert_eq(hits[1].family, &"R02.lightning")
			assert_eq(hits[2].family, StarterCombatRules.CONDUCTIVE_RIME)
			assert_eq(hits[2].origin.owner, HERO)
			assert_eq(hits[2].parent, hits[1].event)
			assert_eq(hits[2].wave, hits[1].wave + 1)
			assert_eq(hits[2].arc_start.y, 25.0)
			assert_eq(hits[2].arc_end.x, 82.0)


func test_conductive_rime_reads_same_instant_chill_on_a_different_child_target() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R02", &"R05", {&"R05": true})
	assert_true(arena.move(HERO, 0, 40))
	assert_true(arena.add(&"alpha", 60, 18, 100))
	assert_true(arena.add(&"beta", 60, 62, 100))
	assert_true(arena.add(&"gamma", 111, 40, 100, HOSTILE, false))
	assert_eq(arena.attack(1), Committed)
	var targets: Array[StringName] = []
	for hit: CombatKernel.Hit in arena.settle(1):
		if hit.family == StarterCombatRules.CONDUCTIVE_RIME:
			targets.append(hit.target)
	assert_eq(targets, [&"gamma", &"gamma"])
	assert_eq(arena.hp(&"gamma").native_at_scale(0), 88)
	assert_false(arena.kernel.is_chilled(&"gamma", 1))


func test_bow_keeps_its_launch_heading_through_a_paid_miss_and_interception() -> void:
	for intercepted: bool in [false, true]:
		var arena := Arena.new(&"W02")
		assert_true(arena.add(&"selected", 100, 0, 100))
		assert_true(arena.add(&"interloper", 55, 60, 100, HOSTILE, false))
		assert_true(arena.add(&"farther", 125, 0, 100, HOSTILE, false))
		if not intercepted:
			assert_true(arena.move(&"farther", 125, -80))
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(2)}), Committed)
		assert_true(arena.combat.advance(1))
		assert_true(arena.settle(1).is_empty())
		assert_true(arena.move(&"selected", 100, 80))
		if intercepted:
			assert_true(arena.move(&"interloper", 55, 0))
		assert_eq(arena.attack(2), StarterCombat.Attempt.REJECTED)
		var received: Array[CombatKernel.Hit] = []
		for tick: int in range(2, 48):
			assert_true(arena.combat.advance(tick))
			received.append_array(arena.settle(tick))
		assert_eq(received.size(), int(intercepted))
		assert_eq(arena.hp(&"selected").native_at_scale(0), 100)
		assert_eq(arena.hp(&"farther").native_at_scale(0), 100)
		assert_eq(arena.hp(&"interloper").native_at_scale(0), 76 if intercepted else 100)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 8)


func test_staff_rejects_sealed_placement_and_uses_frozen_offense_at_a_stationary_sigil() -> void:
	var arena := Arena.new(&"W03")
	assert_true(arena.add(&"selected", 160, 0, 100))
	assert_true(arena.add(&"arrival", 160, 110, 100, HOSTILE, false))
	assert_true(arena.wall(80, -20, 20))
	assert_eq(arena.attack(1, {MANA: Quantity.from_count(3)}), StarterCombat.Attempt.REJECTED)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 10)
	assert_true(arena.geometry.remove_mutable(&"wall", 0))
	var doubled := QuantityFormula.BonusCategory.new()
	doubled.values.append(Quantity.from_count(1))
	assert_eq(arena.combat.try_weapon(1, arena.targeting, arena.candidates, [doubled]), Committed)
	assert_eq(arena.combat.cues()[0].impact, 25)
	assert_eq(arena.combat.cues()[0].reach, 65.0)
	doubled.values.clear()
	assert_true(arena.move(&"selected", 160, -110))
	assert_true(arena.move(&"arrival", 160, 20))
	var defense := CombatantState.Defense.new()
	defense.rating = Quantity.from_count(100)
	assert_true(arena.kernel.set_defense(&"arrival", 1, CombatAction.Damage.MAGICAL, defense))
	for tick: int in range(1, 25):
		assert_true(arena.combat.advance(tick))
		assert_true(arena.settle(tick).is_empty())
	assert_true(arena.combat.advance(25))
	var hits := arena.settle(25)
	assert_eq(hits.size(), 1)
	assert_eq(hits[0].components[0].kind, CombatAction.Damage.MAGICAL)
	assert_eq(arena.hp(&"selected").native_at_scale(0), 100)
	assert_eq(arena.hp(&"arrival").native_at_scale(0), 76)


func test_undying_distinguishes_own_ally_and_object_kills_and_caps_personal_harvest() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"ally", 0, 20, 100, FRIEND))
	assert_true(arena.add(&"familiar", 0, -20, 100, FRIEND, true, HERO))
	assert_true(arena.add(&"uncredited", 24, 0, 10))
	assert_true(arena.swing_from(&"ally", &"uncredited", 20, 1))
	assert_eq(arena.settle(1).size(), 1)
	assert_null(arena.layer(StarterCombatRules.HARVEST))
	assert_true(arena.add(&"object", 26, 0, 10, OBJECT))
	assert_true(arena.swing_from(HERO, &"object", 20, 2, false))
	assert_eq(arena.settle(2).size(), 1)
	assert_null(arena.layer(StarterCombatRules.HARVEST))
	assert_true(arena.add(&"familiar_kill", 34, 0, 8))
	assert_true(arena.swing_from(&"familiar", &"familiar_kill", 20, 3))
	arena.settle(3)
	assert_eq(arena.layer(StarterCombatRules.HARVEST).pool.amount.native_at_scale(0), 2)
	for index: int in 18:
		assert_true(arena.add(StringName("crowd_%02d" % index), 42, float(index - 9), 10))
	assert_eq(arena.attack(4), Committed)
	assert_true(arena.combat.advance(4))
	assert_eq(arena.settle(4).size(), 18)
	assert_eq(arena.layer(StarterCombatRules.HARVEST).pool.amount.native_at_scale(0), 30)
	assert_null(arena.layer(StarterCombatRules.HARVEST).expires)


func test_post_death_committed_sigil_eliminates_without_harvest_before_or_after_rescue() -> void:
	var arena := Arena.new(&"W03")
	assert_true(arena.add(&"target", 120, 0, 10))
	assert_true(arena.add(&"slayer", -100, 0, 100, HOSTILE, false))
	assert_eq(arena.attack(1), Committed)
	assert_true(arena.combat.advance(1))
	assert_true(arena.settle(1).is_empty())
	assert_true(arena.swing_from(&"slayer", HERO, 300, 2))
	assert_true(arena.combat.advance(2))
	assert_eq(arena.settle(2).size(), 1)
	assert_eq(arena.hp(HERO).sign_value, 0)
	for tick: int in range(3, 25):
		assert_true(arena.combat.advance(tick))
		assert_true(arena.settle(tick).is_empty())
	assert_true(arena.combat.advance(25))
	var released := arena.settle(25)
	assert_eq(released.size(), 1)
	if released.size() == 1:
		assert_eq(released[0].target, &"target")
		assert_true(released[0].eliminated)
		assert_eq(released[0].granted_barrier, &"")
	assert_null(arena.layer(StarterCombatRules.HARVEST))
	assert_true(arena.kernel.revive_player(HERO, 1, CombatInstant.at_tick(26), Quantity.from_count(5, 1), 60))
	assert_eq(arena.kernel.actor_snapshot(HERO).life, 2)
	assert_null(arena.layer(StarterCombatRules.HARVEST))


func test_same_wave_mutual_elimination_grants_no_life_harvest() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"target", 30, 0, 10))
	assert_eq(arena.attack(1), Committed)
	assert_true(arena.combat.advance(1))
	assert_true(arena.swing_from(&"target", HERO, 300, 1))
	var hits := arena.settle(1)
	assert_eq(hits.size(), 2)
	for hit: CombatKernel.Hit in hits:
		assert_true(hit.eliminated)
		assert_eq(hit.granted_barrier, &"")
	assert_eq(arena.hp(HERO).sign_value, 0)
	assert_eq(arena.hp(&"target").sign_value, 0)
	assert_null(arena.layer(StarterCombatRules.HARVEST))


func test_siphon_converts_actual_hp_and_keeps_temporary_layer_before_harvest() -> void:
	var arena := Arena.new(&"W02")
	assert_true(arena.add(&"sacrificial", 10, 0, 10))
	assert_true(arena.add(&"durable", 50, 0, 100))
	assert_eq(arena.combat.try_manual(1), Committed)
	assert_true(arena.combat.advance(1))
	assert_eq(arena.settle(1).size(), 2)
	assert_eq(arena.layer(StarterCombatRules.SIPHON).pool.amount.native_at_scale(1), 255)
	assert_eq(arena.layer(StarterCombatRules.HARVEST).pool.amount.native_at_scale(0), 2)
	assert_eq(arena.hp(HERO).native_at_scale(0), 100)
	assert_true(arena.combat.advance(2))
	assert_true(arena.swing_from(&"durable", HERO, 33, 2))
	var hits := arena.settle(2)
	assert_eq(hits[0].components[0].barriers[0].id, StarterCombatRules.SIPHON)
	assert_eq(hits[0].components[0].barriers[1].id, StarterCombatRules.HARVEST)
	assert_eq(arena.hp(HERO).native_at_scale(1), 975)


func test_prepared_damage_and_recovery_keep_weapon_manual_and_effect_clocks_distinct() -> void:
	for upgraded: bool in [false, true]:
		var upgrades: Dictionary[StringName, int] = {}
		if upgraded:
			upgrades = {&"base_damage": 1250, &"automatic_attack_frequency": 500, &"manual_cooldown_recovery": 2000}
		var arena := Arena.new(&"W01", &"H01", false, &"", &"", {}, HERO, upgrades)
		assert_true(arena.add(&"target", 30, 0, 200))
		assert_eq(arena.attack(1, {MANA: Quantity.from_count(11)}), StarterCombat.Attempt.REJECTED)
		assert_eq(arena.attack(1), Committed)
		assert_eq(arena.combat.try_manual(1), Committed)
		assert_true(arena.combat.advance(1))
		assert_eq(arena.settle(1).size(), 2)
		assert_eq(arena.hp(&"target").native_at_scale(1), 1505 if upgraded else 1560)
		var barrier := arena.layer(StarterCombatRules.SIPHON)
		assert_eq(barrier.pool.amount.native_at_scale(2), 2025 if upgraded else 1800)
		assert_eq(barrier.expires.tick, 241)
		var source := arena.kernel.actor_snapshot(HERO)
		var weapon_tick := 59 if upgraded else 61
		var manual_tick := 501 if upgraded else 601
		assert_false(source.cooldown_ready(StarterCombat.WEAPON_COOLDOWN, CombatInstant.at_tick(weapon_tick - 1)))
		assert_true(source.cooldown_ready(StarterCombat.WEAPON_COOLDOWN, CombatInstant.at_tick(weapon_tick)))
		assert_false(source.cooldown_ready(StarterCombatRules.SIPHON, CombatInstant.at_tick(manual_tick - 1)))
		assert_true(source.cooldown_ready(StarterCombatRules.SIPHON, CombatInstant.at_tick(manual_tick)))


func test_gravity_weaver_amplifies_only_the_weapon_force_already_present() -> void:
	for arm: String in ["ordinary", "weaver", "plain"]:
		var hero := &"H01" if arm == "ordinary" else &"H05"
		var rune := &"" if arm == "plain" else &"R03"
		var arena := Arena.new(&"W01", hero, false, rune, &"", {&"H05": true})
		assert_not_null(arena.combat)
		assert_false(&"H05" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.HERO, {}))
		if arena.combat == null:
			continue
		assert_true(arena.add(&"target", 40, 0, 100))
		assert_eq(arena.attack(1), Committed)
		assert_true(arena.combat.advance(1))
		assert_eq(arena.settle(1).size(), 1)
		assert_eq(arena.hp(&"target").native_at_scale(0), 80)
		var expected := 60.0 if arm == "ordinary" else (66.0 if arm == "weaver" else 40.0)
		assert_almost_eq(arena.geometry.circle_center(&"target", 0).x, expected, 0.00001)


func test_singularity_pulls_without_damage_then_rechecks_range_cover_and_resistance_on_reversal() -> void:
	var arena := Arena.new(&"W01", &"H05", false, &"", &"", {&"H05": true})
	assert_not_null(arena.combat)
	if arena.combat == null:
		return
	assert_true(arena.add(&"ordinary", 88, 0, 100))
	assert_true(arena.add(&"centered", 54, 0, 100))
	assert_true(arena.add(&"resistant", 48, 40, 100, HOSTILE, true, &"", 1.0))
	assert_true(arena.add(&"covered", 90, 20, 100))
	assert_true(arena.add(&"friend", 80, -32, 100, FRIEND))
	assert_true(arena.add(&"entry", 124, 3, 100))
	assert_true(arena.add(&"leaving", 98, -35, 100))
	assert_true(arena.wall(72, 10, 36))
	var out_of_range := arena.combat.try_manual(1, RealmSweep.Point.new(151, 0))
	assert_eq(out_of_range, StarterCombat.Attempt.REJECTED)
	assert_eq(arena.combat.try_manual(1, RealmSweep.Point.new(48, 0)), Committed)
	assert_true(arena.combat.advance(1))
	var pulled := arena.settle(1)
	assert_eq(pulled.size(), 4)
	for hit: CombatKernel.Hit in pulled:
		assert_false(hit.dealt_hostile_damage())
	assert_almost_eq(arena.geometry.circle_center(&"ordinary", 0).x, 67.2, 0.00001)
	assert_eq(arena.geometry.circle_center(&"centered", 0).x, 48.0)
	assert_eq(arena.geometry.circle_center(&"resistant", 0).y, 40.0)
	assert_eq(arena.geometry.circle_center(&"covered", 0).x, 90.0)
	assert_eq(arena.geometry.circle_center(&"friend", 0).x, 80.0)
	assert_eq(arena.geometry.circle_center(&"entry", 0).x, 124.0)
	assert_eq(arena.combat.cues()[0].impact, 25)
	for tick: int in range(2, 25):
		assert_true(arena.combat.advance(tick))
		assert_true(arena.settle(tick).is_empty())
	assert_true(arena.move(&"entry", 106, 3))
	assert_true(arena.move(&"leaving", 135, -52))
	assert_true(arena.combat.advance(25))
	var reversed := arena.settle(25)
	assert_eq(reversed.size(), 4)
	for hit: CombatKernel.Hit in reversed:
		assert_eq(hit.family, StarterCombatRules.SINGULARITY)
		assert_eq(hit.origin.owner, HERO)
		assert_true(hit.dealt_hostile_damage())
	assert_almost_eq(arena.geometry.circle_center(&"ordinary", 0).x, 85.4, 0.00001)
	assert_eq(arena.geometry.circle_center(&"centered", 0).x, 48.0)
	assert_eq(arena.geometry.circle_center(&"resistant", 0).y, 40.0)
	for id: StringName in [&"ordinary", &"resistant", &"entry", &"centered"]:
		assert_eq(arena.hp(id).native_at_scale(0), 78)
	for id: StringName in [&"covered", &"friend", &"leaving"]:
		assert_eq(arena.hp(id).native_at_scale(0), 100)
	var source := arena.kernel.actor_snapshot(HERO)
	assert_false(source.cooldown_ready(StarterCombatRules.SINGULARITY, CombatInstant.at_tick(420)))
	assert_true(source.cooldown_ready(StarterCombatRules.SINGULARITY, CombatInstant.at_tick(421)))


func test_siphon_rejects_weaker_replacement_decays_and_preserves_miss_cooldown() -> void:
	var arena := Arena.new(&"W03", &"H01", true)
	assert_true(arena.add(&"body", 30, 0, 100))
	assert_true(arena.add(&"other", 50, 0, 100))
	assert_eq(arena.combat.try_manual(1), Committed)
	assert_true(arena.combat.advance(1))
	arena.settle(1)
	assert_eq(arena.layer(StarterCombatRules.SIPHON).pool.amount.native_at_scale(0), 36)
	assert_true(arena.move(&"other", 400, 0))
	assert_true(arena.combat.advance(2))
	arena.settle(2)
	assert_eq(arena.combat.try_manual(3), Committed)
	assert_true(arena.combat.advance(3))
	arena.settle(3)
	assert_eq(arena.layer(StarterCombatRules.SIPHON).expires.tick, 241)
	assert_eq(arena.layer(StarterCombatRules.SIPHON).pool.amount.native_at_scale(0), 36)
	assert_true(arena.move(&"body", 400, 0))
	assert_true(arena.combat.advance(4))
	arena.settle(4)
	assert_eq(arena.combat.try_manual(5), Committed)
	assert_true(arena.combat.advance(5))
	assert_true(arena.settle(5).is_empty())
	assert_eq(arena.combat.try_manual(6), StarterCombat.Attempt.REJECTED)
	for tick: int in range(6, 14):
		assert_true(arena.combat.advance(tick))
		arena.settle(tick)
	assert_eq(arena.layer(StarterCombatRules.SIPHON).pool.amount.native_at_scale(0), 35)


func _make_orbit(arena: Arena, rank: int, echo_rank: int = 0, bind_combat: bool = false) -> SpinningBlade:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = SpinningBlade.ID
	var unlocks: Dictionary[StringName, bool] = {}
	if echo_rank > 0:
		slots[1] = StarterCombat.ECHO_STRIKE
		unlocks[StarterCombat.ECHO_STRIKE] = true
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, unlocks)
	var powers := RunRewardQueue.begin(prep, RunRandom.new(3207), HERO)
	for tick: int in range(48):
		if powers.rank(SpinningBlade.ID) == rank and powers.rank(StarterCombat.ECHO_STRIKE) == echo_rank:
			break
		var offer := powers.read_offer(powers.earn(tick))
		if powers.rank(SpinningBlade.ID) < rank and offer.options.has(SpinningBlade.ID):
			assert_eq(powers.select(offer.ordinal, SpinningBlade.ID), RunRewardQueue.Selection.APPLIED)
		elif powers.rank(StarterCombat.ECHO_STRIKE) < echo_rank and offer.options.has(StarterCombat.ECHO_STRIKE):
			assert_eq(powers.select(offer.ordinal, StarterCombat.ECHO_STRIKE), RunRewardQueue.Selection.APPLIED)
	assert_eq(powers.rank(SpinningBlade.ID), rank)
	if echo_rank > 0:
		assert_eq(powers.rank(StarterCombat.ECHO_STRIKE), echo_rank)
	if bind_combat:
		arena.combat = StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
			HERO, HOSTILE | OBJECT, HOSTILE, BLOCKER, powers)
	return SpinningBlade.new(HERO, arena.kernel, arena.geometry, powers, arena.combat, HOSTILE, BLOCKER)


func _blade_tempest_orbit(arena: Arena, recipe: int) -> SpinningBlade:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = SpinningBlade.ID
	slots[1] = BattleTempo.ID
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {})
	var powers := RunRewardQueue.begin(prep, RunRandom.new(3207), HERO, recipe)
	for _attempt: int in range(32):
		if powers.rank(SpinningBlade.ID) == 5:
			break
		var offer := powers.read_offer(powers.earn(0))
		assert_eq(offer.evolution, &"", "Rank alone cannot offer the Evolution.")
		if offer.options.has(SpinningBlade.ID):
			assert_eq(powers.select(offer.ordinal, SpinningBlade.ID), RunRewardQueue.Selection.APPLIED)
	assert_eq(powers.rank(SpinningBlade.ID), 5)
	arena.combat = StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
		HERO, HOSTILE | OBJECT, HOSTILE, BLOCKER, powers)
	return SpinningBlade.new(HERO, arena.kernel, arena.geometry, powers, arena.combat, HOSTILE, BLOCKER)


func _learn_tempest_catalyst(powers: RunRewardQueue, tick: int) -> bool:
	for _attempt: int in range(32):
		var offer := powers.read_offer(powers.earn(tick))
		if offer.evolution != &"":
			return false
		if offer.options.has(BattleTempo.ID):
			return powers.select(offer.ordinal, BattleTempo.ID) == RunRewardQueue.Selection.APPLIED
	return false


func test_blade_tempest_needs_the_owned_catalyst_and_the_new_opening_recipe() -> void:
	for recipe: int in [17, 18]:
		var arena := Arena.new(&"W01")
		var orbit := _blade_tempest_orbit(arena, recipe)
		var powers := orbit._rewards
		assert_true(_learn_tempest_catalyst(powers, 1))
		var offer := powers.read_offer(powers.earn(2))
		assert_eq(powers.active_form(SpinningBlade.ID), SpinningBlade.ID)
		assert_eq(offer.evolution, SpinningBlade.BLADE_TEMPEST if recipe == 18 else &"")
		var snapshot := powers.checkpoint()
		var copy := RunRewardQueue.begin(powers._preparation, RunRandom.new(3207), HERO, recipe)
		assert_true(copy.restore(snapshot, offer.ordinal, 2))
		assert_eq(copy.checkpoint(), snapshot)
		if recipe == 17:
			assert_eq(copy.select(offer.ordinal, SpinningBlade.BLADE_TEMPEST), RunRewardQueue.Selection.INVALID_OPTION)
		else:
			var legacy := RunRewardQueue.begin(powers._preparation, RunRandom.new(3207), HERO, 17)
			assert_false(legacy.restore(snapshot, offer.ordinal, 2))
			assert_eq(copy.select(offer.ordinal, SpinningBlade.BLADE_TEMPEST), RunRewardQueue.Selection.APPLIED)
			assert_eq(copy.active_form(SpinningBlade.ID), SpinningBlade.BLADE_TEMPEST)
			assert_eq(copy.active_form(BattleTempo.ID), BattleTempo.ID)
			assert_eq(copy.ranks(), {SpinningBlade.ID: 5, BattleTempo.ID: 1})
			assert_eq(copy.read_offer(copy.earn(3)).evolution, &"")


func test_blade_tempest_begins_on_the_next_paid_turn_and_shares_contact_timing() -> void:
	var arena := Arena.new(&"W01")
	var orbit := _blade_tempest_orbit(arena, 18)
	assert_true(arena.add(&"both_rings", 0, 0, 1000))
	assert_true(arena.geometry.add_circle(&"both_rings", 1, RealmSweep.Point.new(0, 0), 66.0, HOSTILE))
	assert_true(arena.add(&"outer_only", 0, 55, 1000))
	var price: Dictionary[StringName, Quantity] = {MANA: Quantity.from_count(4)}
	var contacts: Array[Array] = []
	var outer_hits: Array[int] = []
	for tick: int in range(1, 122):
		if tick == 30:
			assert_true(_learn_tempest_catalyst(orbit._rewards, tick))
			var offer := orbit._rewards.read_offer(orbit._rewards.earn(tick))
			assert_eq(orbit._rewards.select(offer.ordinal, SpinningBlade.BLADE_TEMPEST), RunRewardQueue.Selection.APPLIED)
		if tick == 62:
			assert_true(arena.move(HERO, 4, 1))
		assert_true(orbit.advance(tick, price), str(tick))
		var positions := orbit.positions()
		assert_eq(positions.size(), 2 if tick < 61 else (4 if tick < 121 else 0), str(tick))
		if tick in [61, 62] and positions.size() == 4:
			var center := Vector2.ZERO if tick == 61 else Vector2(4, 1)
			var angle := TAU * (tick - 60) / 60.0
			var inner := Vector2(positions[0].x, positions[0].y) - center
			var outer := Vector2(positions[2].x, positions[2].y) - center
			assert_almost_eq(inner.x, 42.0 * cos(angle), 0.00001)
			assert_almost_eq(inner.y, 42.0 * sin(angle), 0.00001)
			assert_almost_eq(outer.x, 50.0 * sin(angle), 0.00001)
			assert_almost_eq(outer.y, 50.0 * cos(angle), 0.00001)
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.family, SpinningBlade.ID)
			assert_eq(hit.origin.source_slot, SpinningBlade.SLOT)
			if hit.target == &"both_rings":
				contacts.append([tick, hit.origin.activation])
			else:
				assert_eq(hit.target, &"outer_only")
				outer_hits.append(tick)
	assert_eq(contacts, [[1, 1], [25, 1], [49, 1], [73, 61], [97, 61]])
	assert_true(not outer_hits.is_empty())
	assert_true(outer_hits.all(func(tick: int) -> bool: return tick >= 61))
	assert_eq(arena.combat._blade_counter, 2, "Both formations contribute one paid activation.")
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 2)


func test_blade_bonus_counts_paid_sword_and_orbit_activations_once_each() -> void:
	var arena := Arena.new(&"W01")
	var orbit := _make_orbit(arena, 3, 0, true)
	assert_true(arena.add(&"first", 42, 0, 1000))
	assert_true(arena.geometry.add_circle(&"first", 1, RealmSweep.Point.new(41, 1), 3.0, HOSTILE))
	assert_true(arena.add(&"second", 44, -4, 1000))
	assert_true(arena.add(&"stock", 45, 5, 1000, OBJECT, false))
	var bonus_hits: Array[Array] = []
	for tick: int in range(1, 242):
		if tick in [1, 61, 121, 181, 241]:
			var price := 20 if tick == 61 else (2 if tick <= 121 else 0)
			var expected := StarterCombat.Attempt.REJECTED if tick == 61 else Committed
			assert_eq(arena.attack(tick, {MANA: Quantity.from_count(price)}), expected)
		assert_true(orbit.advance(tick, {MANA: Quantity.from_count(3)}))
		assert_true(arena.combat.advance(tick, arena.candidates, arena.targeting))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == StarterCombat.BLADE_BONUS_SLASH:
				assert_eq(hit.origin.source_slot, StarterCombat.BLADE_BONUS_SLOT)
				assert_eq(hit.origin.activation, tick)
				assert_eq(hit.components[0].hp_removed.native_at_scale(0), 10)
				bonus_hits.append([tick, hit.target])
	assert_eq(bonus_hits, [[61, &"first"], [61, &"second"], [241, &"first"], [241, &"second"]])
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 0)


func test_blade_bonus_counter_restarts_on_the_original_owners_replacement_life() -> void:
	var arena := Arena.new(&"W01")
	var orbit := _make_orbit(arena, 1, 0, true)
	assert_true(arena.add(&"foe", 42, 0, 1000))
	assert_true(arena.add(&"survivor", 100, 0, 100, FRIEND))
	assert_true(arena.kernel.configure_terminal(&"foe", [HERO, &"survivor"]))
	var bonus_hits: Array[Array] = []
	for tick: int in range(1, 129):
		if tick == 1:
			assert_eq(arena.attack(tick), Committed)
		elif tick == 2:
			assert_true(arena.swing_from(&"foe", HERO, 250, tick))
		elif tick == 8:
			assert_true(arena.kernel.revive_player(HERO, 1, CombatInstant.at_tick(tick), Quantity.from_count(50, 2), 1))
		assert_true(orbit.advance(tick))
		assert_true(arena.combat.advance(tick, arena.candidates, arena.targeting))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == StarterCombat.BLADE_BONUS_SLASH:
				bonus_hits.append([tick, hit.source_life])
	assert_eq(bonus_hits, [[128, 2]])


func test_paid_blade_counter_revolution_and_echo_use_distinct_occurrences() -> void:
	var arena := Arena.new(&"W01")
	var orbit := _make_orbit(arena, 1, 1, true)
	assert_true(arena.add(&"foe", 42, 0, 1000))
	var slots := [SpinningBlade.SLOT, StarterCombat.BLADE_BONUS_SLOT, WeaponEchoStrike.ORBIT_COPY_SLOT]
	var deliveries: Dictionary[int, Array] = {}
	var claims: Dictionary[String, bool] = {}
	for tick: int in range(1, 87):
		match tick:
			1: assert_eq(arena.attack(tick), Committed)
			2: assert_true(arena.move(&"foe", 110, 0))
			61: assert_true(arena.move(&"foe", 42, 0))
		assert_true(orbit.advance(tick, {MANA: Quantity.from_count(2)}))
		assert_true(arena.combat.advance(tick, arena.candidates, arena.targeting))
		for hit: CombatKernel.Hit in arena.settle(tick, orbit.observe):
			var origin := hit.origin
			if origin.activation != 61 or origin.source_slot not in slots:
				continue
			assert_eq(origin.delivery_part, 1)
			assert_false(claims.has(origin.occurrence_key()))
			claims[origin.occurrence_key()] = true
			deliveries[origin.source_slot] = [tick, hit.components[0].hp_removed.native_at_scale(0)]
	assert_eq(deliveries, {slots[0]: [61, 10], slots[1]: [61, 10], slots[2]: [85, 5]})
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 2)


func test_spinning_blades_share_target_life_interval_and_once_per_revolution_cost() -> void:
	for price: int in [4, 6]:
		var arena := Arena.new(&"W01")
		var orbit := _make_orbit(arena, 3)
		for id: StringName in [&"first", &"second"]:
			assert_true(arena.add(id, 42, 0, 500))
			assert_true(arena.geometry.add_circle(id, 1, RealmSweep.Point.new(0, 0), 65.0, HOSTILE))
		var ticks := {}
		for tick: int in range(1, 122):
			assert_true(orbit.advance(tick, {MANA: Quantity.from_count(price)}))
			for hit: CombatKernel.Hit in arena.settle(tick):
				assert_eq(hit.family, SpinningBlade.ID)
				var contacts: Array = ticks.get_or_add(hit.target, [])
				contacts.append(tick)
			if tick in [1, 60, 61, 120, 121]:
				assert_eq(orbit.positions().size(), 2 if tick <= (120 if price == 4 else 60) else 0)
		var expected := [1, 25, 49, 73, 97] if price == 4 else [1, 25, 49]
		assert_eq(ticks, {&"first": expected, &"second": expected})
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 2 if price == 4 else 4)


func test_spinning_blade_tempo_keeps_fractional_phase_and_the_shared_contact_interval() -> void:
	var arena := Arena.new(&"W01")
	var orbit := _make_orbit(arena, 3)
	assert_true(arena.add(&"foe", 42, 0, 500))
	assert_true(arena.geometry.add_circle(&"foe", 1, RealmSweep.Point.new(0, 0), 65.0, HOSTILE))
	var contacts: Array[int] = []
	var activations: Array[int] = []
	var funds := 10
	for tick: int in range(1, 80):
		assert_true(orbit.advance(tick, {MANA: Quantity.from_count(3)}, 1250 if tick <= 19 else 0))
		var balance: int = arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0)
		if balance != funds:
			activations.append(tick)
			funds = balance
		if tick in [1, 19, 20, 58, 59]:
			var angle := TAU * fmod(4.0 * tick + 0.5 * mini(tick, 19), 240.0) / 240.0
			var positions := orbit.positions()
			assert_eq(positions.size(), 2)
			if positions.size() != 2:
				return
			assert_almost_eq(positions[0].x, 42.0 * cos(angle), 0.000001)
			assert_almost_eq(positions[0].y, 42.0 * sin(angle), 0.000001)
			assert_almost_eq(positions[1].x, -positions[0].x, 0.000001)
			assert_almost_eq(positions[1].y, -positions[0].y, 0.000001)
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.family, SpinningBlade.ID)
			contacts.append(tick)
	assert_eq(activations, [1, 59])
	assert_eq(funds, 4)
	assert_eq(contacts, [1, 25, 49, 73])


func test_spinning_blade_freezes_peak_damage_for_the_entire_paid_revolution() -> void:
	var arena := Arena.new(&"W01")
	var orbit := _make_orbit(arena, 3)
	assert_true(arena.add(&"foe", 42, 0, 500))
	assert_true(arena.geometry.add_circle(&"foe", 1, RealmSweep.Point.new(0, 0), 65.0, HOSTILE))
	var contacts: Array[Array] = []
	for tick: int in range(1, 74):
		var peak := BattleTempo.peak_damage(4000, 5) if tick == 1 else null
		assert_true(orbit.advance(tick, {MANA: Quantity.from_count(3)}, 0, peak))
		for hit: CombatKernel.Hit in arena.settle(tick):
			contacts.append([tick, hit.origin.activation, hit.components[0].hp_removed.native_at_scale(2)])
	assert_eq(contacts, [[1, 1, 1440], [25, 1, 1440], [49, 1, 1440], [73, 61, 1200]])
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 4)


func test_spinning_blade_suspends_on_death_and_retains_surviving_target_interval() -> void:
	var arena := Arena.new(&"W01")
	var orbit := _make_orbit(arena, 1)
	assert_true(arena.add(&"foe", 42, 0, 500))
	assert_true(arena.geometry.add_circle(&"foe", 1, RealmSweep.Point.new(0, 0), 65.0, HOSTILE))
	assert_true(arena.add(&"survivor", 100, 0, 100, FRIEND))
	assert_true(arena.kernel.configure_terminal(&"foe", [HERO, &"survivor"]))
	var hits: Array[Array] = []
	for tick: int in range(1, 27):
		if tick == 2:
			assert_true(arena.swing_from(&"foe", HERO, 250, tick))
		if tick == 8:
			assert_true(arena.kernel.revive_player(HERO, 1, CombatInstant.at_tick(tick), Quantity.from_count(50, 2), 1))
		assert_true(orbit.advance(tick))
		assert_eq(orbit.positions().size(), 0 if tick >= 3 and tick < 8 else 1)
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == SpinningBlade.ID:
				hits.append([tick, hit.source_life])
	assert_eq(hits, [[1, 1], [25, 2]])


func test_spinning_blade_finishes_paid_cycle_on_disconnect_and_skips_unpaid_cycles() -> void:
	var arena := Arena.new(&"W01")
	var orbit := _make_orbit(arena, 1)
	assert_true(arena.add(&"foe", 42, 0, 500))
	assert_true(arena.geometry.add_circle(&"foe", 1, RealmSweep.Point.new(0, 0), 65.0, HOSTILE))
	var contacts: Array[int] = []
	for tick: int in range(1, 123):
		if tick == 2 or tick == 85:
			assert_true(arena.kernel.set_player_control(HERO, 1, tick == 85))
		assert_true(orbit.advance(tick, {MANA: Quantity.from_count(3)}))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == SpinningBlade.ID:
				contacts.append(tick)
	assert_eq(contacts, [1, 25, 49, 121])
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 4)


func test_spinning_blade_echo_replays_the_paid_chord_against_current_occupants_and_cover() -> void:
	for mode: String in ["clear", "screen", "unfunded"]:
		var arena := Arena.new(&"W01")
		var orbit := _make_orbit(arena, 1, 1)
		assert_true(arena.add(&"original", 42, 0, 100))
		var price := 6 if mode == "unfunded" else 3
		var original: Array = []
		var copies: Array = []
		for tick: int in range(1, 57):
			if tick == 2:
				assert_true(arena.move(&"original", 100, 0))
				assert_true(arena.add(&"replacement", 42, 0, 100))
				assert_true(arena.geometry.commit_circle_pose(HERO, 0, RealmSweep.Point.new(0, 20)))
			if tick == 20 and mode == "screen":
				assert_true(arena.wall(22, -10, 10))
			assert_true(orbit.advance(tick, {MANA: Quantity.from_count(price)}))
			for hit: CombatKernel.Hit in arena.settle(tick, orbit.observe):
				var sample := [tick, hit.target, hit.components[0].hp_removed.native_at_scale(0), hit.origin.activation]
				if hit.origin.source_slot == WeaponEchoStrike.ORBIT_COPY_SLOT:
					copies.append(sample)
				elif hit.target == &"original":
					original.append(sample)
		assert_eq(original, [[1, &"original", 10, 1]])
		assert_eq(copies, [[25, &"replacement", 5, 1]] if mode == "clear" else [], mode)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 4, mode)
		assert_eq(orbit.positions().size(), 0 if mode == "screen" else 1)


func test_spinning_blade_applies_compatible_runes_once_and_keeps_them_off_the_echo() -> void:
	for partner: StringName in [&"R01", &"R05"]:
		var arena := Arena.new(&"W01", &"H01", false, &"R04", partner, {&"R04": true, &"R05": true})
		var orbit := _make_orbit(arena, 3, 1)
		var original := &"original"
		var replacement := &"replacement"
		var price: Dictionary[StringName, Quantity] = {MANA: Quantity.from_count(3)}
		assert_true(arena.add(original, 42, 0, 500))
		assert_true(arena.geometry.add_circle(original, 1, RealmSweep.Point.new(-42, 0), 3.0, HOSTILE))
		assert_true(orbit.advance(1, price))
		var initial := arena.settle(1, orbit.observe)
		assert_eq(initial.size(), 1, "Twin Blades share the target-life contact interval.")
		assert_eq(arena.hp(original).native_at_scale(0), 488)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 7)
		var burns: Dictionary = arena.kernel._burns.get(original, {})
		assert_eq(burns.size(), 1, "The original hit creates one owned Burn.")
		if partner == &"R01":
			var bleed: CombatBleedLedger = arena.kernel._bleeds.get(original)
			assert_not_null(bleed)
			if bleed != null:
				assert_eq(bleed.stack_count(), 1)
		else:
			assert_true(arena.kernel.is_chilled(original, 1))

		assert_true(arena.move(original, 100, 0))
		assert_true(arena.geometry.commit_circle_pose(original, 1, RealmSweep.Point.new(-100, 0)))
		assert_true(arena.geometry.commit_circle_pose(HERO, 0, RealmSweep.Point.new(0, 120)))
		for tick: int in range(2, 26):
			# The original orbit follows the owner during tick two.
			if tick == 3:
				assert_true(arena.add(replacement, 42, 0, 500))
			assert_true(orbit.advance(tick, price))
			for hit: CombatKernel.Hit in arena.settle(tick, orbit.observe):
				if hit.target == replacement:
					assert_eq(tick, 25)
					assert_eq(hit.origin.source_slot, WeaponEchoStrike.ORBIT_COPY_SLOT)
		assert_eq(arena.hp(replacement).native_at_scale(0), 494, "The copied chord reaches the replacement target.")
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 4)
		assert_false(arena.kernel._burns.has(replacement))
		assert_false(arena.kernel._bleeds.has(replacement))
		assert_false(arena.kernel.is_chilled(replacement, 25))


func test_spinning_blade_force_follows_opposite_orbital_headings_and_stays_off_echo() -> void:
	for arm: String in ["equipped", "resisted", "clipped", "unequipped"]:
		var rune := &"" if arm == "unequipped" else &"R03"
		var arena := Arena.new(&"W01", &"H01", false, rune)
		var orbit := _make_orbit(arena, 3, 1)
		var first := &"first"
		var second := &"second"
		var replacement := &"replacement"
		var opposite := &"opposite-replacement"
		var resistance := 1.0 if arm == "resisted" else 0.0
		assert_true(arena.add(first, 42, 0, 500, HOSTILE, true, &"", resistance))
		assert_true(arena.add(second, -42, 0, 500, HOSTILE, true, &"", resistance))
		if arm == "clipped":
			var edge := RealmOutline.Edge.new()
			edge.first = RealmSweep.Point.new(30, 12)
			edge.last = RealmSweep.Point.new(55, 12)
			assert_true(arena.geometry.add_segment(&"push-wall", 0, edge, BLOCKER, false))
		var price: Dictionary[StringName, Quantity] = {MANA: Quantity.from_count(3)}
		assert_true(orbit.advance(1, price))
		var contacts := arena.settle(1, orbit.observe)
		assert_eq(contacts.size(), 2, arm)
		assert_eq(arena.hp(first).native_at_scale(0), 488, arm)
		assert_eq(arena.hp(second).native_at_scale(0), 488, arm)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 7, arm)
		var right := arena.geometry.circle_center(first, 0)
		var left := arena.geometry.circle_center(second, 0)
		match arm:
			"equipped":
				assert_gt(right.y, 19.0)
				assert_lt(left.y, -19.0)
			"clipped":
				assert_almost_eq(right.y, 9.0, 0.01)
				assert_lt(left.y, -19.0)
			_:
				assert_eq(right.y, 0.0, arm)
				assert_eq(left.y, 0.0, arm)

		assert_true(arena.move(first, 100, 0))
		assert_true(arena.move(second, -100, 0))
		assert_true(arena.geometry.commit_circle_pose(HERO, 0, RealmSweep.Point.new(0, 120)))
		for tick: int in range(2, 26):
			if tick == 3:
				assert_true(arena.add(replacement, 42, 0, 500))
				assert_true(arena.add(opposite, -42, 0, 500))
			assert_true(orbit.advance(tick, price))
			for hit: CombatKernel.Hit in arena.settle(tick, orbit.observe):
				assert_true(hit.target in [replacement, opposite], arm)
				assert_eq(hit.origin.source_slot, WeaponEchoStrike.ORBIT_COPY_SLOT, arm)
		assert_eq(arena.hp(replacement).add(arena.hp(opposite)).native_at_scale(0), 994, arm)
		assert_eq(arena.geometry.circle_center(replacement, 0).y, 0.0, arm)
		assert_eq(arena.geometry.circle_center(opposite, 0).y, 0.0, arm)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 4, arm)


func test_spinning_blade_relay_uses_the_settled_displacement_of_its_original_hit() -> void:
	for resistance: float in [0.0, 1.0]:
		var arena := Arena.new(&"W01", &"H01", false, &"R02", &"R03")
		var orbit := _make_orbit(arena, 1)
		assert_true(arena.add(&"primary", 42, 0, 500, HOSTILE, true, &"", resistance))
		assert_true(arena.add(&"first", 75, -25, 500))
		assert_true(arena.add(&"second", 47, 62, 500))
		assert_true(orbit.advance(1))
		var hits := arena.settle(1, orbit.observe)
		assert_eq(arena.hp(&"primary").native_at_scale(0), 490)
		assert_eq(arena.hp(&"first").native_at_scale(0), 490)
		assert_eq(arena.hp(&"second").native_at_scale(0), 490 if resistance == 0 else 500)
		for hit: CombatKernel.Hit in hits:
			if hit.family == &"RP03.storm_relay":
				assert_eq(hit.target, &"second")
				assert_almost_eq(hit.arc_start.y, arena.geometry.circle_center(&"primary", 0).y, 0.001)


func test_spinning_blade_inherits_one_lightning_arc_and_keeps_it_off_the_echo() -> void:
	for arm: String in ["equipped", "covered", "unequipped"]:
		var rune := &"" if arm == "unequipped" else &"R02"
		var arena := Arena.new(&"W01", &"H01", false, rune)
		var orbit := _make_orbit(arena, 3, 1)
		var original := &"original"
		var secondary := &"secondary"
		var replacement := &"replacement"
		var price: Dictionary[StringName, Quantity] = {MANA: Quantity.from_count(3)}
		assert_true(arena.add(original, 42, 0, 500))
		assert_true(arena.geometry.add_circle(original, 1, RealmSweep.Point.new(-42, 0), 3.0, HOSTILE))
		assert_true(arena.add(secondary, 72, 8, 500))
		if arm == "covered":
			assert_true(arena.wall(58, -12, 18))
		assert_true(orbit.advance(1, price))
		var initial := arena.settle(1, orbit.observe)
		assert_eq(initial.filter(func(hit: CombatKernel.Hit) -> bool: return hit.family == SpinningBlade.ID).size(), 1, arm)
		var arcs := initial.filter(func(hit: CombatKernel.Hit) -> bool: return hit.family == &"R02.lightning")
		assert_eq(arcs.size(), 1 if arm == "equipped" else 0, arm)
		if not arcs.is_empty():
			var arc: CombatKernel.Hit = arcs.front()
			assert_eq(arc.target, secondary)
			assert_eq(arc.origin.owner, HERO)
			assert_gt(arc.parent, 0, "Lightning is a child of the original Blade debit.")
		assert_eq(arena.hp(original).native_at_scale(0), 488, arm)
		var expected_hp := 490 if arm == "equipped" else 500
		assert_eq(arena.hp(secondary).native_at_scale(0), expected_hp, arm)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 7, arm)

		assert_true(arena.move(original, 100, 0))
		assert_true(arena.geometry.commit_circle_pose(original, 1, RealmSweep.Point.new(-100, 0)))
		assert_true(arena.geometry.commit_circle_pose(HERO, 0, RealmSweep.Point.new(0, 120)))
		for tick: int in range(2, 26):
			if tick == 3:
				assert_true(arena.add(replacement, 42, 0, 500))
			assert_true(orbit.advance(tick, price))
			for hit: CombatKernel.Hit in arena.settle(tick, orbit.observe):
				assert_eq(hit.target, replacement, arm)
				assert_eq(hit.origin.source_slot, WeaponEchoStrike.ORBIT_COPY_SLOT, arm)
				assert_eq(tick, 25, arm)
		assert_eq(arena.hp(replacement).native_at_scale(0), 494, arm)
		assert_eq(arena.hp(secondary).native_at_scale(0), expected_hp, "The Echo earns only its ordinary damage.")
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 4, arm)


func test_spinning_blade_fidelity_counts_both_debits_but_reserves_one_copy_per_revolution() -> void:
	var arena := Arena.new(&"W01")
	var orbit := _make_orbit(arena, 1, 3)
	for id: StringName in [&"first", &"second"]:
		assert_true(arena.add(id, 42, 0, 100))
		assert_true(arena.geometry.add_circle(id, 1, RealmSweep.Point.new(0, 0), 65, HOSTILE))
	var original: Array[int] = []
	var copied := {}
	for tick: int in range(1, 56):
		assert_true(orbit.advance(tick, {MANA: Quantity.from_count(3)}))
		for hit: CombatKernel.Hit in arena.settle(tick, orbit.observe):
			if hit.origin.source_slot == WeaponEchoStrike.ORBIT_COPY_SLOT:
				assert_eq(tick, 25)
				assert_false(copied.has(hit.target))
				copied[hit.target] = hit.components[0].hp_removed.native_at_scale(2)
			else:
				original.append(tick)
	assert_eq(original, [1, 1, 25, 25, 49, 49])
	assert_eq(copied, {&"first": 650, &"second": 650})
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[MANA].native_at_scale(0), 4)


func test_spinning_blade_adaptive_echo_turns_the_original_chord_toward_a_reachable_target() -> void:
	var arena := Arena.new(&"W01")
	var orbit := _make_orbit(arena, 1, 5)
	assert_true(arena.add(&"original", 42, 0, 100))
	assert_true(arena.add(&"too_close", 8, 0, 100))
	var copies: Array = []
	for tick: int in range(1, 30):
		if tick == 2:
			assert_true(arena.move(&"original", 100, 0))
			assert_true(arena.add(&"alternate", 0, 42, 100))
		assert_true(orbit.advance(tick, {}, 0, null, arena.candidates))
		for hit: CombatKernel.Hit in arena.settle(tick, orbit.observe):
			if hit.origin.source_slot == WeaponEchoStrike.ORBIT_COPY_SLOT:
				copies.append([tick, hit.target, hit.components[0].hp_removed.native_at_scale(2)])
	assert_eq(copies, [[25, &"alternate", 650]])
	assert_eq(arena.kernel.actor_snapshot(&"too_close").hp.amount.native_at_scale(0), 100)


func test_spinning_blade_echo_releases_after_death_but_retires_on_replacement() -> void:
	for revived: bool in [false, true]:
		var arena := Arena.new(&"W01")
		var orbit := _make_orbit(arena, 1, 1)
		assert_true(arena.add(&"original", 42, 0, 100))
		assert_true(arena.add(&"survivor", 100, 0, 100, FRIEND))
		assert_true(arena.kernel.configure_terminal(&"original", [HERO, &"survivor"]))
		var copies: Array = []
		for tick: int in range(1, 27):
			if tick == 2:
				assert_true(arena.swing_from(&"original", HERO, 250, tick))
			if tick == 8 and revived:
				assert_true(arena.kernel.revive_player(HERO, 1, CombatInstant.at_tick(tick), Quantity.from_count(50, 2), 1))
			assert_true(orbit.advance(tick, {MANA: Quantity.from_count(3)}))
			for hit: CombatKernel.Hit in arena.settle(tick, orbit.observe):
				if hit.origin.source_slot == WeaponEchoStrike.ORBIT_COPY_SLOT:
					copies.append([tick, hit.source_life])
		assert_eq(copies, [] if revived else [[25, 1]])
