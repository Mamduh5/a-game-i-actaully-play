extends GutTest

const Realm := &"silent_garden"
const Hero := &"hero"
const Attacker := &"wildborn"
const Enemy := &"legion"

class TracedObjectField extends WorldObjectField:
	var _order: Array[StringName]

	func _init(world: WorldExploration, catalog: WorldObjectCatalog, order: Array[StringName]) -> void:
		_world = world
		_catalog = catalog
		_creature_mask = WorldActivity.ACTORS
		_order = order

	func settle_wave_impulses(through: CombatInstant) -> bool:
		if not super.settle_wave_impulses(through):
			return false
		_order.append(_world.geometry().realm_id)
		return true

class Room:
	var layout := WorldTopology.generate_optional(122, Realm)
	var exploration := WorldExploration.create(layout, [Hero])
	var kernel := CombatKernel.new()
	var world := WorldActivity.new(kernel, 122)
	var center := layout.center(WorldTopology.ENTRY)

	func enter(objects: WorldObjectField = null, hit_points: int = 20) -> bool:
		var hero := CombatantState.new()
		hero.id = Hero
		hero.owner = Hero
		hero.realm = Realm
		hero.life = 1
		hero.max_hp = Quantity.from_count(hit_points)
		hero.hp = QuantityLayerLedger.Pool.new(hero.max_hp, QuantityErrorBounds.new())
		return (world.register_realm(exploration, objects) and kernel.add_actor(hero)
			and exploration.geometry().add_circle(Hero, 0, point(0, 0), 4, WorldActivity.ACTORS)
			and world.track_player(Hero))

	func point(x: float, y: float) -> RealmSweep.Point:
		return RealmSweep.Point.new(center.x + x, center.y + y)

	func add(id: StringName, x: float, foes: Array[StringName] = [], hunter: bool = false,
			pursuit_ticks: int = 30) -> bool:
		return world.introduce_enemy(id, Realm, rules_for(id, foes, hunter, pursuit_ticks), point(x, 0))

	func rules_for(id: StringName, foes: Array[StringName] = [], hunter: bool = false,
			pursuit_ticks: int = 30) -> WorldEnemy.Rules:
		var rules := WorldEnemy.Rules.new()
		rules.faction = id
		rules.family = &"fixture"
		rules.foes = foes
		rules.hp = Quantity.from_count(10)
		rules.damage = Quantity.from_count(4)
		rules.radius = 4.0
		rules.sight = 80.0
		rules.attack_range = 48.0
		rules.attack_radius = 4.0
		rules.windup_ticks = 2
		rules.recovery_ticks = 2
		if hunter:
			rules.hunter = true
			rules.sight = 120.0
			rules.stride = 8.0
			rules.attack_range = 8.0
			rules.pursuit_ticks = pursuit_ticks
		return rules

	func hit(source: StringName, target_life: int, ordinal: int, commit_tick: int, due: int,
			chill: CombatChillLedger.Application = null, contact: RealmGeometry.Contact = null,
			damage: int = 10) -> bool:
		var state := kernel.actor_snapshot(source)
		var action := CombatAction.new()
		action.source = source
		action.source_life = state.life
		action.family = &"fixture_contact"
		action.origin = CombatOrigin.new()
		action.origin.provenance = state.provenance
		action.origin.owner = source
		action.origin.activation = ordinal
		action.origin.committed_at = CombatInstant.at_tick(commit_tick)
		var component := CombatAction.Component.new()
		component.base = Quantity.from_count(damage)
		action.components = [component]
		action.chill = chill
		var delivery := CombatDelivery.activate(kernel, action, Realm)
		if delivery == null:
			return false
		if contact == null:
			var floor := exploration.geometry()
			var where := floor.circle_center(Enemy, 0)
			var sample := floor.certify_circle_snapshot(Realm, where, 0.0, WorldActivity.ACTORS, source)
			if sample.contacts.size() != 1:
				return false
			contact = sample.contacts[0]
		return (contact.entity == Enemy
			and delivery.admit(due, contact, target_life, true) == CombatDelivery.Result.ADMITTED
			and delivery.finish())

	func stage_strike(field: WorldObjectField, at: RealmSweep.Point, due: CombatInstant, damage: int) -> bool:
		var proof := exploration.geometry().certify_circle_snapshot(Realm, at, 0, WorldExploration.BLOCKER)
		if proof == null or proof.contacts.size() != 1:
			return false
		var action := CombatAction.new()
		action.source = Hero
		action.source_life = 1
		action.family = &"W01"
		action.origin = CombatOrigin.new()
		action.origin.owner = Hero
		action.origin.activation = 1
		action.origin.committed_at = due
		var component := CombatAction.Component.new()
		component.base = Quantity.from_count(damage)
		action.components = [component]
		var paid := CombatDelivery.activate(kernel, action, Realm)
		return paid != null and paid.finish() and field.stage_paid_strike(action, proof.contacts)

	func offer_projectile(field: WorldObjectField, destination: RealmSweep.Point, tick: int, damage: int = 24,
			family: StringName = &"W02") -> WorldObjectField.ProjectileStep:
		var action := CombatAction.new()
		action.source = Hero
		action.source_life = 1
		action.family = family
		action.origin = CombatOrigin.new()
		action.origin.owner = Hero
		action.origin.activation = tick
		action.origin.committed_at = CombatInstant.at_tick(tick)
		var component := CombatAction.Component.new()
		component.base = Quantity.from_count(damage)
		action.components = [component]
		var step := WorldObjectField.ProjectileStep.new()
		step.tick = tick
		step.start = exploration.geometry().circle_center(Hero, 0)
		step.finish = destination
		step.action = action
		if family == &"W07":
			var outward_end := RealmSweep.Point.new(destination.x + 10, destination.y)
			step.flight = CombatReturningFlight.create(kernel, action, Realm, step.start, outward_end, 10)
			step.flight_step = step.flight.propose(null, destination.x - step.start.x, 0)
			step.radius = 6.0
		else:
			step.delivery = CombatDelivery.activate(kernel, action, Realm)
		step.targets = WorldActivity.ACTORS
		step.hostiles = WorldActivity.ACTORS
		step.blockers = WorldExploration.BLOCKER
		return step if field.offer_projectile(step) else null


func test_razorfang_second_bite_survives_evading_the_first_and_has_its_own_warning() -> void:
	for dodge_first: bool in [false, true]:
		var room := Room.new()
		assert_true(room.enter(null, 100))
		var rules := WildbornBites.rules(true)
		var geometry := room.exploration.geometry()
		assert_true(room.world.introduce_enemy(WildbornBites.RAZOR, Realm, rules, room.point(-24, 0)))
		var first_due := 1 + rules.windup_ticks
		var second_due := first_due + rules.followup_windup_ticks
		var ready := second_due + rules.recovery_ticks
		for tick: int in range(1, ready + 1):
			if dodge_first and tick == first_due:
				assert_true(geometry.commit_circle_pose(Hero, 0, room.point(0, 34)))
			if dodge_first and tick == first_due + 1:
				assert_true(geometry.commit_circle_pose(Hero, 0, room.point(0, 0)))
			var frame := room.world.advance(tick)
			assert_not_null(frame, "Closed tick %d" % tick)
			if frame == null:
				return
			var threats := room.world.threats(Realm)
			if tick in [1, first_due, ready]:
				assert_eq(threats.size(), 1)
				if threats.size() != 1:
					return
				assert_eq(threats[0].start_tick, tick)
				assert_eq(threats[0].impact_tick, second_due if tick == first_due else tick + rules.windup_ticks)
				assert_eq(threats[0].center.x, room.center.x)
				assert_eq(threats[0].center.y, room.center.y)
			if tick == first_due:
				assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 100 if dodge_first else 90)
			if tick == second_due:
				assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 90 if dodge_first else 80)
				assert_true(threats.is_empty())
			if tick > second_due and tick < ready:
				assert_true(threats.is_empty())


func test_fangling_uses_an_open_flank_and_keeps_pursuing_after_a_pack_casualty() -> void:
	var room := Room.new()
	assert_true(room.enter(null, 100))
	var rules := WildbornBites.rules(false)
	assert_true(room.world.introduce_enemy(Enemy, Realm, rules, room.point(-24, 0)))
	assert_true(room.world.introduce_enemy(Attacker, Realm, rules, room.point(-54, 0)))
	for tick: int in range(1, 10):
		assert_not_null(room.world.advance(tick))
	var geometry := room.exploration.geometry()
	var flank := geometry.circle_center(Attacker, 0)
	assert_gt(absf(flank.y - room.center.y), 1.0)
	assert_true(room.hit(Hero, 1, 1, 10, 10, null, null, 30))
	assert_not_null(room.world.advance(10))
	assert_eq(room.kernel.actor_vitals(Enemy).hp.sign_value, 0)
	assert_true(room.world.threats(Realm).is_empty(), "A defeat retires the original Fangling warning.")
	var alive_hunter_bit := false
	for tick: int in range(11, 90):
		assert_not_null(room.world.advance(tick))
		if room.kernel.actor_vitals(Hero).hp.native_at_scale(0) < 100:
			alive_hunter_bit = true
			break
	assert_true(alive_hunter_bit, "The surviving Fangling still pursues and bites.")


func test_prowler_closes_on_a_shoulder_before_telegraphing() -> void:
	var room := Room.new()
	assert_true(room.enter(null, 100))
	var id := WildbornPounces.PROWLER
	var rules := WildbornPounces.rules(false)
	assert_true(room.world.introduce_enemy(id, Realm, rules, room.point(-108.0, 0.0)))
	var geometry := room.exploration.geometry()
	for tick: int in range(1, 10):
		assert_not_null(room.world.advance(tick))
	var at := geometry.circle_center(id, 0)
	assert_gt(at.x, room.center.x - 108.0)
	assert_gt(absf(at.y - room.center.y), 1.0)
	assert_true(room.world.threats(Realm).is_empty())


func test_prowler_pounce_uses_committed_path_and_hits_a_life_once() -> void:
	for evade: bool in [false, true]:
		var room := Room.new()
		assert_true(room.enter(null, 100))
		var geometry := room.exploration.geometry()
		var id := WildbornPounces.PROWLER
		var rules := WildbornPounces.rules(false)
		assert_true(room.world.introduce_enemy(id, Realm, rules, room.point(-44.0, 0.0)))
		assert_not_null(room.world.advance(1))
		var warnings := room.world.threats(Realm)
		assert_eq(warnings.size(), 1)
		if warnings.size() != 1:
			return
		var launch := warnings[0].impact_tick
		var landing := launch + ceili(rules.pounce_reach / rules.pounce_stride) - 1
		var ready := landing + rules.recovery_ticks
		assert_eq(launch, 28)
		assert_eq(warnings[0].origin.x, room.center.x - 44.0)
		assert_eq(warnings[0].center.x, room.center.x + 51.0)
		for tick: int in range(2, ready + 1):
			if evade and tick == launch - 3:
				assert_true(geometry.commit_circle_pose(Hero, 0, room.point(0.0, 28.0)))
			if evade and tick == landing + 1:
				assert_true(geometry.commit_circle_pose(Hero, 0, room.point(0.0, 0.0)))
			assert_not_null(room.world.advance(tick))
			if tick == launch:
				var first := geometry.circle_center(id, 0)
				assert_eq(first.x, room.center.x - 34.0)
				assert_eq(first.y, room.center.y)
			if tick in [landing, ready - 1]:
				var end := geometry.circle_center(id, 0)
				assert_eq(end.x, room.center.x + 51.0)
				assert_eq(end.y, room.center.y)
				assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 100 if evade else 91)
				assert_true(room.world.threats(Realm).is_empty())
		assert_eq(room.world.threats(Realm).size(), 1)


func test_dreadstalker_predicts_before_commitment_and_ignores_a_later_turn() -> void:
	var room := Room.new()
	assert_true(room.enter(null, 100))
	var geometry := room.exploration.geometry()
	var id := WildbornPounces.DREADSTALKER
	var rules := WildbornPounces.rules(true)
	assert_true(room.world.introduce_enemy(id, Realm, rules, room.point(-61.0, 0.0)))
	assert_not_null(room.world.advance(1))
	assert_true(room.world.threats(Realm).is_empty(), "One visible sample cannot predict a direction.")
	assert_true(geometry.commit_circle_pose(Hero, 0, room.point(0.0, 2.0)))
	assert_not_null(room.world.advance(2))
	var warnings := room.world.threats(Realm)
	assert_eq(warnings.size(), 1)
	if warnings.size() != 1:
		return
	var warning := warnings[0]
	assert_eq(warning.start_tick, 2)
	assert_eq(warning.impact_tick, 34)
	var dx := warning.center.x - warning.origin.x
	var dy := warning.center.y - warning.origin.y
	var aim := room.point(0.0, 32.0)
	assert_almost_eq(dx * (aim.y - warning.origin.y) - dy * (aim.x - warning.origin.x), 0.0, 0.000001)
	assert_true(geometry.commit_circle_pose(Hero, 0, room.point(0.0, -32.0)))
	for tick: int in range(3, 44):
		assert_not_null(room.world.advance(tick))
		if tick == 5:
			var held := room.world.threats(Realm)[0]
			assert_eq([held.center.x, held.center.y], [warning.center.x, warning.center.y])
	var landing := geometry.circle_center(id, 0)
	assert_almost_eq(landing.x, warning.center.x, 0.000001)
	assert_almost_eq(landing.y, warning.center.y, 0.000001)
	assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 100)


func test_late_cover_and_displacement_interrupt_the_pounce_without_an_extra_hit() -> void:
	for displace: bool in [false, true]:
		var room := Room.new()
		assert_true(room.enter(null, 100))
		var geometry := room.exploration.geometry()
		var id := WildbornPounces.PROWLER
		var rules := WildbornPounces.rules(false)
		assert_true(room.world.introduce_enemy(id, Realm, rules, room.point(-64.0, 0.0)))
		assert_not_null(room.world.advance(1))
		var warnings := room.world.threats(Realm)
		assert_eq(warnings.size(), 1)
		if warnings.size() != 1:
			return
		if displace:
			assert_true(geometry.commit_circle_pose(id, 0, room.point(-52.0, 20.0)))
		else:
			var wall := RealmOutline.Edge.new()
			wall.first = room.point(-24.0, -48.0)
			wall.last = room.point(-24.0, 48.0)
			assert_true(geometry.add_segment(&"new_cover", 0, wall, WorldExploration.BLOCKER, true))
		for tick: int in range(2, 44):
			assert_not_null(room.world.advance(tick))
		var end := geometry.circle_center(id, 0)
		assert_almost_eq(end.x, room.center.x - (52.0 if displace else 36.0), 0.000001)
		assert_eq(end.y, room.center.y + (20.0 if displace else 0.0))
		assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 100)
		assert_true(room.world.threats(Realm).is_empty())


func test_quillstorm_changes_the_safe_gap_without_tracking_a_moving_target() -> void:
	var room := Room.new()
	assert_true(room.enter(null, 100))
	var id := WildbornQuills.QUILLSTORM
	var rules := WildbornQuills.rules(true)
	var geometry := room.exploration.geometry()
	var initial := room.point(-95.0, 0.0)
	assert_true(room.world.introduce_enemy(id, Realm, rules, initial))
	assert_not_null(room.world.advance(1))
	var first := room.world.threats(Realm)
	assert_eq(first.size(), 3)
	if first.size() != 3:
		return
	var first_due := 1 + rules.windup_ticks
	var second_due := first_due + WildbornQuills.STAGGER
	assert_eq(first[1].start_tick, 1)
	assert_eq(first[1].impact_tick, first_due)
	assert_eq(first[1].center.y, initial.y)
	var gap := 95.0 * tan(WildbornQuills.SPREAD * 0.5)
	assert_true(geometry.commit_circle_pose(Hero, 0, room.point(0, gap)))
	var hit_slots: Array[int] = []
	for tick: int in range(2, 65):
		var frame := room.world.advance(tick)
		assert_not_null(frame)
		if frame == null:
			return
		for wave: CombatKernel.WaveResult in frame.combat:
			for hit: CombatKernel.Hit in wave.hits:
				if hit.dealt_hostile_damage():
					assert_eq(hit.origin.owner, id)
					assert_eq(hit.origin.provenance, CombatOrigin.Provenance.SPAWN)
					hit_slots.append(hit.origin.source_slot)
		var warnings := room.world.threats(Realm)
		if tick == first_due - 2:
			assert_eq(warnings[1].center.y, initial.y)
		if tick == first_due:
			assert_eq(warnings.size(), 3)
			if warnings.size() != 3:
				return
			assert_eq(warnings[1].start_tick, first_due)
			assert_eq(warnings[1].impact_tick, second_due)
			assert_gt(warnings[1].center.y, initial.y)
			assert_eq(room.world.spine_cues(Realm).size(), 3)
		if tick == second_due - 1:
			assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 100)
	assert_eq(hit_slots, [5])
	assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 89)
	assert_true(room.world.threats(Realm).is_empty())
	assert_true(room.world.spine_cues(Realm).is_empty())


func test_thornback_opens_distance_before_throwing_an_independent_spread() -> void:
	for roof: bool in [false, true]:
		var room := Room.new()
		assert_true(room.enter(null, 100))
		var id := WildbornQuills.THORNBACK
		var rules := WildbornQuills.rules(false)
		var geometry := room.exploration.geometry()
		assert_true(room.world.introduce_enemy(id, Realm, rules, room.point(-43.0, 0.0)))
		assert_not_null(room.world.advance(1))
		assert_lt(geometry.circle_center(id, 0).x, room.center.x - 43.0)
		assert_true(room.world.threats(Realm).is_empty())
		var launch := 0
		for tick: int in range(2, 95):
			assert_not_null(room.world.advance(tick))
			var warnings := room.world.threats(Realm)
			if launch == 0 and warnings.size() == 3:
				launch = warnings[0].impact_tick
				if roof:
					var edge := RealmOutline.Edge.new()
					edge.first = room.point(-28.0, -65.0)
					edge.last = room.point(-28.0, 65.0)
					assert_true(geometry.add_segment(&"late_cover", 0, edge, WorldExploration.BLOCKER, true))
		assert_gt(launch, 0)
		assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 100 if roof else 92)


func test_normal_faction_attack_releases_exposed_compatible_stock() -> void:
	for material: StringName in [&"exposed", &"covered", &"incompatible"]:
		var room := Room.new()
		var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
		var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
		assert_true(room.enter(field))
		assert_true(room.add(Attacker, 55, [WorldEnemy.PARTY]))
		var rules := room.world._enemies[Attacker]._rules
		rules.attack_range = 80
		rules.attack_radius = 42
		rules.damage = Quantity.from_count(12)
		if material == &"incompatible":
			rules.damage_kind = CombatAction.Damage.MAGICAL
		var profile := &"stone_boulder" if material == &"incompatible" else &"supply_container"
		assert_true(field.place(&"stock", profile, room.point(40, -18)))
		assert_not_null(room.world.advance(1))
		var threat := room.world._enemies[Attacker].threat()
		assert_not_null(threat)
		if threat == null:
			continue
		assert_eq(threat.impact_tick, 3)
		if material == &"covered":
			var edge := RealmOutline.Edge.new()
			edge.first = room.point(48, -12)
			edge.last = room.point(48, -6)
			assert_true(room.exploration.geometry().add_segment(&"cover", 0, edge, WorldExploration.SEALED_BLOCKER, true))
		assert_not_null(room.world.advance(2))
		assert_not_null(room.exploration.geometry().circle_center(&"stock", 0))
		var release := room.world.advance(3)
		assert_not_null(release)
		if release == null:
			continue
		assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 8)
		assert_eq(release.object_results.size(), 1 if material == &"exposed" else 0)
		if material == &"exposed":
			assert_null(room.exploration.geometry().circle_center(&"stock", 0))
			assert_eq(room.exploration.checkpoint().get("released_containers", []).size(), 1)
			if release.object_results.size() == 1 and release.object_results[0].damage.size() == 1:
				var source: CombatOrigin = release.object_results[0].damage[0].origin
				assert_eq(source.provenance, CombatOrigin.Provenance.SPAWN)
				assert_eq(source.owner, Attacker)
				assert_eq(source.committed_at.tick, 1)
		else:
			var durability: Quantity = room.exploration._durability.get(&"stock")
			assert_not_null(durability)
			if durability != null:
				assert_eq(durability.native_at_scale(0), 80 if material == &"incompatible" else 12)


func test_faction_and_player_strikes_share_a_single_durability_wave() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	assert_true(room.add(Attacker, 55, [WorldEnemy.PARTY]))
	var rules := room.world._enemies[Attacker]._rules
	rules.attack_range = 80
	rules.attack_radius = 42
	rules.damage = Quantity.from_count(6)
	var at := room.point(40, -18)
	assert_true(field.place(&"stock", &"supply_container", at))
	assert_not_null(room.world.advance(1))
	assert_not_null(room.world.advance(2))
	var player_strike := func() -> bool: return room.stage_strike(field, at, CombatInstant.at_tick(3), 6)
	var release := room.world.advance(3, null, player_strike)
	assert_not_null(release)
	if release == null:
		return
	assert_eq(release.object_results.size(), 1)
	assert_eq(room.exploration.checkpoint().get("released_containers", []).size(), 1)
	if release.object_results.size() != 1:
		return
	var debits := release.object_results[0].damage
	assert_eq(debits.size(), 2)
	if debits.size() == 2:
		assert_eq(debits[0].origin.owner, Attacker)
		assert_eq(debits[0].remaining.native_at_scale(0), 6)
		assert_eq(debits[1].origin.owner, Hero)
		assert_true(debits[1].destroyed)


func test_faction_strike_releases_a_secondary_hit_with_faction_ownership() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field, 100))
	assert_true(room.add(Attacker, 55, [WorldEnemy.PARTY, Enemy]))
	assert_true(room.add(Enemy, -11))
	var rules := room.world._enemies[Attacker]._rules
	rules.attack_range = 80
	rules.attack_radius = 42
	rules.damage = Quantity.from_count(12)
	assert_true(field.place(&"crystal", &"volatile_crystal", room.point(40, -18)))
	assert_not_null(room.world.advance(1))
	assert_not_null(room.world.advance(2))
	var release := room.world.advance(3)
	assert_not_null(release)
	if release == null:
		return
	assert_null(room.exploration.geometry().circle_center(&"crystal", 0))
	assert_eq(room.kernel.actor_vitals(Attacker).hp.native_at_scale(0), 10)
	assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 70)
	var deaths: Array[CombatKernel.Hit] = []
	for group: CombatKernel.WaveResult in release.combat:
		deaths.append_array(group.eliminations)
	assert_eq(deaths.size(), 1)
	if deaths.size() != 1:
		return
	var death := deaths[0]
	assert_eq(death.target, Enemy)
	assert_eq(death.source, Attacker)
	assert_eq(death.environmental_source, &"crystal")
	assert_eq(death.origin.provenance, CombatOrigin.Provenance.SPAWN)
	assert_eq(death.origin.owner, Attacker)
	assert_eq(death.origin.committed_at.tick, 1)


func test_world_orders_certified_object_impulses_with_combat_and_tick_boundaries() -> void:
	for fraction: float in [0.5, 1.0]:
		var room := Room.new()
		var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
		var order: Array[StringName] = []
		var objects := TracedObjectField.new(room.exploration, catalog, order)
		var other_realm := &"inverted_archive"
		var other_layout := WorldTopology.generate_optional(122, other_realm)
		var other_world := WorldExploration.create(other_layout, [Hero])
		var other_objects := TracedObjectField.new(other_world, catalog, order)
		if fraction == 0.5:
			assert_true(room.world.register_realm(other_world, other_objects))
		assert_true(room.enter(objects))
		if fraction == 1.0:
			assert_true(room.world.register_realm(other_world, other_objects))
		assert_true(room.add(Enemy, 30))
		var floor := room.exploration.geometry()
		var crate := room.point(0, 47)
		assert_true(objects.place(&"crate", &"loose_crate", crate))
		var gap := 47.0 - floor.circle_radius(&"crate", 0)
		var start := gap - fraction * 16.0
		var wave := floor.certify_expanding_front(Realm, room.center, start, start + 16.0, WorldExploration.BLOCKER, Hero)
		var origin := CombatOrigin.new()
		origin.owner = Hero
		origin.provenance = CombatOrigin.Provenance.SEAT
		origin.activation = 1
		origin.committed_at = CombatInstant.at_tick(1)
		assert_true(objects.sample_wave(room.center, wave, 1, 20.0, origin, {}))
		assert_not_null(objects.next_wave_impulse())
		var other_center := other_layout.center(WorldTopology.ENTRY)
		var other_crate := RealmSweep.Point.new(other_center.x, other_center.y + 47.0)
		assert_true(other_objects.place(&"crate", &"loose_crate", other_crate))
		var other_wave := other_world.geometry().certify_expanding_front(other_realm, other_center,
			start, start + 16.0, WorldExploration.BLOCKER, Hero)
		assert_true(other_objects.sample_wave(other_center, other_wave, 1, 20.0, origin, {}))
		assert_eq(objects.next_wave_impulse().order_against(other_objects.next_wave_impulse()), RealmCircleTime.Order.SAME)
		# Admit the later hit first. Each proof comes from a real crossing
		# of the same target at x=26 relative to the room center.
		var index := 0
		for x: float in [2.0, 10.0, 18.0]:
			index += 1
			var sweep := floor.certify_circle_sweep(Realm, room.point(x, 0), room.point(x + 32.0, 0),
				0.0, WorldActivity.ACTORS, Hero)
			assert_eq(sweep.contacts.size(), 1)
			assert_true(room.hit(Hero, 1, index, 1, 1, null, sweep.contacts[0], 1))
		var observations: Array[Array] = []
		assert_not_null(room.world.advance(1))
		assert_true(objects.has_wave_impulses())
		assert_true(other_objects.has_wave_impulses())
		var previews := func() -> Array:
			return [objects.preview_movable(&"crate", 2).motion.finish.y > crate.y,
				other_objects.preview_movable(&"crate", 2).motion.finish.y > other_crate.y]
		var play := func() -> bool:
			observations.append(previews.call())
			return true
		var inspect := func(_closed: CombatKernel.WaveResult) -> bool:
			observations.append(previews.call())
			return true
		assert_not_null(room.world.advance(2, null, play, inspect))
		var early := fraction == 0.5
		assert_eq(observations, [[false, false], [early, early], [early, early], [true, true]])
		assert_eq(order, [other_realm, Realm])
		assert_false(objects.has_wave_impulses())
		assert_false(other_objects.has_wave_impulses())
		var expected_advance := (1.0 - fraction) * 20.0 * (1.0 - WorldObjectField.TICK_RETENTION) / 1.4 * 0.92
		assert_almost_eq(floor.circle_center(&"crate", 0).y, crate.y + expected_advance, 0.000001)
		assert_almost_eq(other_world.geometry().circle_center(&"crate", 0).y, other_crate.y + expected_advance, 0.000001)
		assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(0), 7)


func test_world_posts_a_physical_contact_then_resamples_the_remaining_paths() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	var geometry := room.exploration.geometry()
	var placements := {&"left": room.point(-42, 42), &"receiver": room.point(-23.5, 42),
		&"elsewhere": room.point(-42, 82)}
	for id: StringName in placements:
		assert_true(field.place(id, &"loose_crate", placements[id]))
		field._placed[id].momentum = WorldMomentum.create(1.0, 0.0)
	var start := CombatInstant.at_tick(0)
	assert_true(field.apply_impulse(&"left", RealmSweep.Point.new(60, 0), start, null, &"test_contact"))
	assert_true(field.apply_impulse(&"elsewhere", RealmSweep.Point.new(120, 0), start, null, &"other_motion"))
	var frame := room.world.advance(1)
	assert_not_null(frame)
	if frame == null:
		return
	assert_eq(frame.object_results.size(), 1)
	if frame.object_results.size() == 1:
		var result := frame.object_results[0]
		assert_eq(result.damage.size(), 2)
		for debit: WorldExploration.SolidDamage in result.damage:
			assert_eq(debit.neutral_cause, &"test_contact")
			assert_eq(debit.paid.native_at_scale(0), 1)
	assert_almost_eq(geometry.circle_center(&"left", 0).x, room.point(-41.3, 42).x, 0.000001)
	assert_almost_eq(geometry.circle_center(&"receiver", 0).x, room.point(-23.2, 42).x, 0.000001)
	assert_almost_eq(geometry.circle_center(&"elsewhere", 0).x, room.point(-40, 82).x, 0.000001)
	var next := room.world.advance(2)
	assert_not_null(next)
	if next != null:
		assert_true(next.object_results.is_empty())


func test_foundry_vent_warns_and_posts_one_neutral_strike_per_compatible_body() -> void:
	var evader := &"evader"
	var exploration := WorldExploration.create(WorldTopology.generate(122), [Hero, evader])
	var geometry := exploration.geometry()
	var foundry := exploration.module_center(&"ancient_foundry")
	var center := RealmSweep.Point.new(foundry.x + 72.0, foundry.y)
	var kernel := CombatKernel.new()
	var activity := WorldActivity.new(kernel, 122)
	assert_true(activity.register_realm(exploration))
	assert_true(activity.schedule_foundry_vent(center))
	assert_false(activity.schedule_foundry_vent(center), "Only the original vent is scheduled.")
	for id: StringName in [Hero, evader]:
		var actor := CombatantState.new()
		actor.id = id
		actor.owner = id
		actor.realm = WorldTopology.OVERWORLD
		actor.life = 1
		actor.max_hp = Quantity.from_count(100)
		actor.hp = QuantityLayerLedger.Pool.new(actor.max_hp, QuantityErrorBounds.new())
		assert_true(kernel.add_actor(actor))
		var offset := 12 if id == evader else 0
		assert_true(geometry.add_circle(id, 0, RealmSweep.Point.new(center.x, center.y + offset), 4, WorldActivity.ACTORS))
		assert_true(activity.track_player(id))
	assert_true(geometry.add_circle(Hero, 1, center, 3, WorldActivity.ACTORS))
	var rules := Room.new().rules_for(Enemy)
	rules.hp = Quantity.from_count(100)
	assert_true(activity.introduce_enemy(Enemy, WorldTopology.OVERWORLD, rules, RealmSweep.Point.new(center.x - 12, center.y)))
	var warning := RunParty.COLLAPSE_TICK
	activity._tick = warning - 2
	assert_not_null(activity.advance(warning - 1))
	assert_true(activity.threats(WorldTopology.OVERWORLD).is_empty())
	assert_not_null(activity.advance(warning))
	var threats := activity.threats(WorldTopology.OVERWORLD)
	assert_eq(threats.size(), 1)
	if threats.size() != 1:
		return
	var due := warning + 90
	assert_eq(threats[0].start_tick, warning)
	assert_eq(threats[0].impact_tick, due)
	assert_eq(threats[0].radius, 32.0)
	assert_true(activity.threats(Realm).is_empty())
	assert_true(geometry.commit_circle_pose(evader, 0, RealmSweep.Point.new(center.x - 47, center.y)))
	for tick: int in range(warning + 1, due):
		assert_not_null(activity.advance(tick))
	assert_eq(kernel.actor_vitals(Hero).hp.native_at_scale(0), 100, "The warning never deals damage.")
	var frame := activity.advance(due)
	assert_not_null(frame)
	if frame == null:
		return
	var targets: Array[StringName] = []
	for group: CombatKernel.WaveResult in frame.combat:
		for hit: CombatKernel.Hit in group.hits:
			targets.append(hit.target)
			assert_eq(hit.origin.provenance, CombatOrigin.Provenance.ENVIRONMENT)
			assert_eq(hit.source, &"")
			assert_eq(hit.neutral_cause, WorldActivity.FOUNDRY_FLAME_VENT)
	assert_eq(targets.size(), 2)
	assert_has(targets, Hero)
	assert_has(targets, Enemy)
	assert_eq(kernel.actor_vitals(Hero).hp.native_at_scale(0), 90)
	assert_eq(kernel.actor_vitals(Enemy).hp.native_at_scale(0), 90)
	assert_eq(kernel.actor_vitals(evader).hp.native_at_scale(0), 100)
	assert_true(activity.threats(WorldTopology.OVERWORLD).is_empty())
	var vent := activity._collapse_strikes[WorldActivity.FOUNDRY_FLAME_VENT]
	assert_eq(vent.due, due + 1800)
	# Skip quiet intervals. Keep each warning and impact on the fixed-step path.
	for wave: int in range(1, 5):
		var next_warning := warning + wave * 1800
		activity._tick = next_warning - 1
		for tick: int in range(next_warning, next_warning + 91):
			assert_not_null(activity.advance(tick))
	assert_eq(kernel.actor_vitals(Hero).hp.native_at_scale(1), 475, "Tier two posts exactly 12.5 damage.")
	assert_eq(vent.due, due + 7200 + 1600, "Tier two increases the strike frequency by 12.5 percent.")


func test_citadel_debris_is_a_separate_warned_physical_strike() -> void:
	var exploration := WorldExploration.create(WorldTopology.generate(122), [Hero])
	var citadel := exploration.module_center(&"fallen_citadel")
	var center := RealmSweep.Point.new(citadel.x + 56.0, citadel.y)
	var foundry := exploration.module_center(&"ancient_foundry")
	var vent_center := RealmSweep.Point.new(foundry.x + 72.0, foundry.y)
	var kernel := CombatKernel.new()
	var activity := WorldActivity.new(kernel, 122)
	assert_true(activity.register_realm(exploration))
	assert_true(activity.schedule_foundry_vent(vent_center))
	assert_true(activity.schedule_citadel_collapse(center))
	assert_false(activity.schedule_citadel_collapse(center))

	var actor := CombatantState.new()
	actor.id = Hero
	actor.owner = Hero
	actor.realm = WorldTopology.OVERWORLD
	actor.life = 1
	actor.magical.immune = true
	actor.max_hp = Quantity.from_count(100)
	actor.hp = QuantityLayerLedger.Pool.new(actor.max_hp, QuantityErrorBounds.new())
	assert_true(kernel.add_actor(actor))
	assert_true(exploration.geometry().add_circle(Hero, 0, center, 4, WorldActivity.ACTORS))
	assert_true(activity.track_player(Hero))
	var warning_tick := WorldActivity.CITADEL_COLLAPSE_FIRST_WARNING
	var due := warning_tick + WorldActivity.CITADEL_COLLAPSE_WARNING
	activity._tick = RunParty.COLLAPSE_TICK - 1
	var frame: WorldActivity.Frame
	for tick: int in range(RunParty.COLLAPSE_TICK, due + 1):
		frame = activity.advance(tick)
		if frame == null:
			fail_test("Environmental schedule stopped at tick %d." % tick)
			return
		if tick == warning_tick:
			var warnings := activity.threats(WorldTopology.OVERWORLD)
			assert_eq(warnings.size(), 1)
			if warnings.size() != 1:
				return
			assert_eq(warnings[0].impact_tick, due)
			assert_eq(warnings[0].radius, 30.0)
			assert_eq(Vector2(warnings[0].center.x, warnings[0].center.y), Vector2(center.x, center.y))
			assert_true(activity.threats(Realm).is_empty())
		if tick == due - 1:
			assert_eq(kernel.actor_vitals(Hero).hp.native_at_scale(0), 100)
	assert_eq(kernel.actor_vitals(Hero).hp.native_at_scale(0), 85)
	var hits: Array[CombatKernel.Hit] = []
	for wave: CombatKernel.WaveResult in frame.combat:
		hits.append_array(wave.hits)
	assert_eq(hits.size(), 1)
	if hits.size() == 1:
		assert_eq(hits[0].neutral_cause, WorldActivity.CITADEL_COLLAPSE)
		assert_eq(hits[0].source, &"")
	assert_true(activity.threats(WorldTopology.OVERWORLD).is_empty())
	var saved := activity.snapshot()
	assert_eq(saved["foundry_flame_vent"][2], RunParty.COLLAPSE_TICK + 90 + 1800)
	assert_eq(saved["citadel_structural_collapse"][2], due + 2520)


func test_live_neutral_kinetic_contact_posts_creature_hp_without_player_credit() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	assert_true(room.add(Enemy, 30))
	var geometry := room.exploration.geometry()
	assert_true(geometry.commit_circle_pose(Enemy, 0, room.point(-28.5, 42)))
	assert_true(field.place(&"crate", &"loose_crate", room.point(-42, 42)))
	field._placed[&"crate"].momentum = WorldMomentum.create(1.0, 0.0)
	assert_true(field.apply_impulse(&"crate", RealmSweep.Point.new(60, 0), CombatInstant.at_tick(0),
		null, &"fixture_rockslide"))
	var frame := room.world.advance(1)
	assert_not_null(frame)
	if frame == null:
		return
	var contacts: Array[WorldObjectField.CreatureImpact] = []
	for result: WorldObjectField.Resolution in frame.object_results:
		contacts.append_array(result.creature_impacts)
	assert_eq(contacts.size(), 1)
	if contacts.size() == 1:
		assert_eq(contacts[0].collision.contact.entity, Enemy)
		assert_eq(contacts[0].collision.impact.neutral_cause, &"fixture_rockslide")
		assert_null(contacts[0].collision.impact.primary)
		assert_eq(contacts[0].damage.native_at_scale(0), 1, "Damage uses the actual reduced mass")
		assert_true(contacts[0].collision.transferred)
	var hits: Array[CombatKernel.Hit] = []
	for group: CombatKernel.WaveResult in frame.combat:
		hits.append_array(group.hits)
	assert_eq(hits.size(), 1)
	if hits.size() == 1:
		assert_eq(hits[0].origin.provenance, CombatOrigin.Provenance.ENVIRONMENT)
		assert_eq(hits[0].neutral_cause, &"fixture_rockslide")
		assert_eq(hits[0].environmental_source, &"crate")
		assert_eq(hits[0].source, &"")
		assert_not_null(hits[0].displacement)
	assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(0), 9, "The closed contact removed one HP")
	assert_almost_eq(geometry.circle_center(Enemy, 0).x, room.point(-27.9, 42).x, 0.000001)
	assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 20)


func test_delayed_faction_collapse_keeps_the_cause_and_spares_nonfoes() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	assert_true(room.add(Attacker, 60, [Enemy]))
	assert_true(room.add(Enemy, 30))
	var geometry := room.exploration.geometry()
	assert_true(geometry.commit_circle_pose(Enemy, 0, room.point(-42, 70)))
	assert_true(geometry.commit_circle_pose(Hero, 0, room.point(-30, 20)))
	var pillar := room.point(-42, 42)
	assert_true(field.place(&"pillar", &"brittle_pillar", pillar))
	var proof := geometry.certify_circle_snapshot(Realm, pillar, 0.0, WorldExploration.BLOCKER)
	assert_not_null(proof)
	if proof == null or proof.contacts.size() != 1:
		return
	var origin := CombatOrigin.new()
	origin.provenance = CombatOrigin.Provenance.SPAWN
	origin.owner = Attacker
	origin.owner_life = 1
	origin.activation = 1
	origin.committed_at = CombatInstant.at_tick(1)
	var contact := WorldObjectField.ContactDamage.new()
	contact.contact = proof.contacts[0]
	contact.origin = origin
	contact.kind = CombatAction.Damage.PHYSICAL
	contact.amount = Quantity.from_count(30)
	assert_not_null(field.settle_contacts(Realm, origin.committed_at, 1, [contact]))
	assert_eq(field.warnings().size(), 1)
	for tick: int in range(1, 37):
		assert_not_null(room.world.advance(tick))
	var warnings := room.world.threats(Realm)
	assert_eq(warnings.size(), 1)
	if warnings.size() == 1:
		assert_eq(warnings[0].start_tick, 1)
		assert_eq(warnings[0].impact_tick, 37)
		assert_eq(warnings[0].radius, 54.0)
	assert_true(room.world.threats(&"overworld").is_empty())
	assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(0), 10)
	var frame := room.world.advance(37)
	assert_not_null(frame)
	if frame == null or frame.combat.size() != 1:
		fail_test("Expected an ordinary combat group for the due collapse")
		return
	var closed := frame.combat[0]
	assert_eq(closed.due.tick, 37)
	assert_eq(closed.hits.size(), 1)
	assert_eq(closed.eliminations.size(), 1)
	if closed.eliminations.size() == 1:
		var hit := closed.eliminations[0]
		assert_eq(hit.origin.provenance, CombatOrigin.Provenance.SPAWN)
		assert_eq(hit.origin.occurrence_key(), origin.occurrence_key())
		assert_eq(hit.source, Attacker)
		assert_eq(hit.source_life, 1)
		assert_eq(hit.environmental_source, &"pillar")
		assert_true(hit.neutral_cause.is_empty())
		assert_eq(hit.target, Enemy)
	assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 20)
	assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(0), 0)
	assert_eq(field.pending_count(), 0)
	assert_true(room.world.threats(Realm).is_empty())


func test_object_contact_and_an_ordinary_hit_share_the_exact_combat_wave() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	assert_true(room.add(Enemy, 30))
	var geometry := room.exploration.geometry()
	assert_true(geometry.commit_circle_pose(Enemy, 0, room.point(-28.5, 42)))
	assert_true(field.place(&"crate", &"loose_crate", room.point(-42, 42)))
	field._placed[&"crate"].momentum = WorldMomentum.create(1.0, 0.0)
	var shot := geometry.certify_circle_sweep(Realm, room.point(-37.5, 42), room.point(-27.5, 42),
		0.0, WorldActivity.ACTORS, Hero)
	assert_not_null(shot)
	if shot == null or shot.contacts.size() != 1:
		return
	assert_true(room.hit(Hero, 1, 1, 1, 1, null, shot.contacts[0], 2))
	assert_not_null(room.world.advance(1))
	var start := CombatInstant.at_tick(1)
	assert_true(field.apply_impulse(&"crate", RealmSweep.Point.new(60, 0), start, null, &"fixture_rockslide"))
	var tick := room.world.advance(2)
	assert_not_null(tick)
	if tick == null or tick.combat.size() != 1:
		fail_test("The tied effects must close in one group")
		return
	var closed := tick.combat[0]
	var due := CombatInstant.at_contact(1, shot.contacts[0].proof)
	assert_eq(closed.due.order_against(due), RealmCircleTime.Order.SAME)
	assert_eq(closed.waves, 1)
	assert_eq(closed.hits.size(), 2)
	assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(0), 7)


func test_projectiles_resample_a_blocker_after_an_earlier_same_interval_impulse() -> void:
	for family: StringName in [&"W02", &"W07"]:
		for crosses: bool in [true, false]:
			_check_moving_blocker(family, crosses)


func _check_moving_blocker(family: StringName, crosses: bool) -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	assert_true(room.add(Enemy, 70))
	var starting_y := -18.0 if crosses else 0.0
	assert_true(field.place(&"crate", &"loose_crate", room.point(40, starting_y)))
	field._placed[&"crate"].momentum = WorldMomentum.create(1.0, 0.0)
	var launch := func() -> bool: return room.offer_projectile(field, room.point(80, 0), 1, 24, family) != null
	assert_not_null(room.world.advance(1, null, launch))
	if field._projectile_steps.size() != 1:
		fail_test("Expected one paid projectile from the opening phase.")
		return
	var step := field._projectile_steps[0]
	var impulse := WorldObjectField.WaveImpulse.new()
	impulse.object = &"crate"
	var at := 0.125 if family == &"W07" and not crosses else 0.25
	impulse.at = CombatInstant.at_contact(1, RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, at, at))
	impulse.force = RealmSweep.Point.new(0, 3600)
	impulse.origin = CombatOrigin.new()
	impulse.origin.owner = Hero
	impulse.origin.source_slot = 2
	impulse.origin.activation = 1
	impulse.origin.committed_at = CombatInstant.at_tick(1)
	field._wave_impulses.append(impulse)
	var frame := room.world.advance(2)
	assert_not_null(frame)
	if frame == null or step == null:
		return
	assert_eq(step.ended, family == &"W02" or crosses)
	if family == &"W07":
		assert_eq(step.flight.phase, CombatReturningFlight.Phase.RETURNING if crosses else CombatReturningFlight.Phase.OUTWARD)
	assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(0), 10 if crosses else 0)
	if crosses:
		assert_eq(frame.object_results.size(), 1)
		if frame.object_results.size() == 1:
			assert_eq(frame.object_results[0].damage[0].solid, &"crate")
			assert_eq(frame.object_results[0].damage[0].origin.occurrence_key(), step.action.origin.occurrence_key())
		assert_null(room.exploration.geometry().circle_center(&"crate", 0))
		if family == &"W07":
			_check_return_interception(room, field, step)
	else:
		assert_true(frame.object_results.is_empty())
		assert_not_null(room.exploration.geometry().circle_center(&"crate", 0))


func _check_return_interception(room: Room, field: WorldObjectField, outward: WorldObjectField.ProjectileStep) -> void:
	var anchor := room.point(58, 0)
	var geometry := room.exploration.geometry()
	assert_true(geometry.commit_circle_pose(Hero, 0, anchor), "Move the room fixture's owner beyond the return obstruction.")
	if not field.place(&"return_crate", &"loose_crate", room.point(40, 0)):
		fail_test("Expected the proven crate placement to be available after the previous crate broke.")
		return
	var returning := WorldObjectField.ProjectileStep.new()
	returning.tick = 3
	returning.flight = outward.flight
	returning.flight_step = returning.flight.propose(anchor, 80, 4)
	returning.start = returning.flight_step.start
	returning.finish = returning.flight_step.desired
	returning.action = outward.action
	returning.radius = outward.radius
	returning.targets = outward.targets
	returning.hostiles = outward.hostiles
	returning.blockers = outward.blockers
	var third := room.world.advance(3, null, func() -> bool: return field.offer_projectile(returning))
	var fourth := room.world.advance(4)
	assert_not_null(third)
	assert_not_null(fourth)
	if third == null or fourth == null:
		return
	assert_eq(returning.flight.phase, CombatReturningFlight.Phase.FINISHED)
	assert_null(geometry.circle_center(&"return_crate", 0))
	var impacts := third.object_results + fourth.object_results
	assert_eq(impacts.size(), 1, "The return settles one durability wave.")
	if impacts.size() != 1:
		return
	assert_eq(impacts[0].damage.size(), 1)
	if impacts[0].damage.size() != 1:
		return
	var origin: CombatOrigin = impacts[0].damage[0].origin
	assert_eq(origin.owner, Hero)
	assert_eq(origin.activation, 1)
	assert_eq(origin.delivery_part, int(CombatReturningFlight.Phase.RETURNING))


func test_bow_opening_overlap_joins_the_combat_group_that_already_has_a_hit() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	assert_true(room.add(Attacker, 70))
	assert_true(room.add(Enemy, 30))
	var geometry := room.exploration.geometry()
	assert_true(geometry.commit_circle_pose(Enemy, 0, room.point(1, 0)))
	var witness := geometry.certify_circle_snapshot(Realm, room.point(1, 0), 0.0, WorldActivity.ACTORS, Hero)
	assert_not_null(witness)
	if witness == null or witness.contacts.size() != 1:
		return
	assert_true(room.hit(Attacker, 1, 1, 1, 1, null, witness.contacts[0], 1))
	var opening := func() -> bool: return room.offer_projectile(field, room.point(80, 0), 1, 3) != null
	var frame := room.world.advance(1, null, opening)
	assert_not_null(frame)
	if frame != null:
		assert_eq(frame.combat.size(), 1)
		if frame.combat.size() == 1:
			assert_eq(frame.combat[0].hits.size(), 2)
	assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(0), 6)
	assert_not_null(room.world.advance(2))


func test_protected_cover_intercepts_a_projectile_tied_with_a_breakable_member() -> void:
	for family: StringName in [&"W02", &"W07"]:
		_check_projectile_cover_tie(family)


func _check_projectile_cover_tie(family: StringName) -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	assert_true(field.place(&"a_crate", &"loose_crate", room.point(40, 0)))
	var edge := RealmOutline.Edge.new()
	edge.first = room.point(31, -2)
	edge.last = room.point(31, 2)
	var geometry := room.exploration.geometry()
	assert_true(geometry.add_segment(&"z_protected", 0, edge, WorldExploration.SEALED_BLOCKER, true))
	var launch := func() -> bool: return room.offer_projectile(field, room.point(80, 0), 1, 24, family) != null
	assert_not_null(room.world.advance(1, null, launch))
	if field._projectile_steps.size() != 1:
		fail_test("Expected one paid projectile from the opening phase.")
		return
	var step := field._projectile_steps[0]
	var preview := field.plan_motion_interval(1, 0, 1, null, Callable(), room.kernel)
	assert_not_null(preview)
	if preview == null or preview.projectiles.is_empty():
		fail_test("Expected a certified interception.")
		return
	assert_eq(preview.projectiles[0].contact.entity, &"z_protected")
	var frame := room.world.advance(2)
	assert_not_null(frame)
	if frame != null and step != null:
		assert_true(step.ended)
		assert_true(frame.object_results.is_empty())
		if family == &"W07":
			assert_eq(step.flight.phase, CombatReturningFlight.Phase.RETURNING)
	assert_not_null(geometry.circle_center(&"a_crate", 0))


func test_bow_and_kinetic_contact_debit_one_container_at_the_same_endpoint() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	var geometry := room.exploration.geometry()
	assert_true(geometry.commit_circle_pose(Hero, 0, room.point(-59, 42)))
	assert_true(field.place(&"crate", &"loose_crate", room.point(-2, 42)))
	assert_true(field.place(&"supply", &"supply_container", room.point(-22, 42)))
	field._placed[&"crate"].momentum = WorldMomentum.create(1.0, 0.0)
	var launch := func() -> bool: return room.offer_projectile(field, room.point(-32, 42), 1, 10) != null
	assert_not_null(room.world.advance(1, null, launch))
	assert_true(field.apply_impulse(&"crate", RealmSweep.Point.new(-60, 0), CombatInstant.at_tick(1),
		null, &"fixture_roll"))
	var preview := field.plan_motion_interval(1, 0.0, 1.0, null, Callable(), room.kernel)
	assert_not_null(preview)
	if preview == null or preview.due == null or preview.projectile_due == null:
		fail_test("Expected simultaneous certified endpoint contacts.")
		return
	assert_eq(preview.projectile_due.order_against(CombatInstant.at_tick(2)), RealmCircleTime.Order.SAME)
	assert_eq(preview.projectile_due.order_against(preview.due), RealmCircleTime.Order.SAME)
	var frame := room.world.advance(2)
	assert_not_null(frame)
	if frame == null or frame.object_results.size() != 1:
		fail_test("Expected a single shared durability wave.")
		return
	var hits := frame.object_results[0].damage.filter(
		func(hit: WorldExploration.SolidDamage) -> bool: return hit.solid == &"supply")
	assert_eq(hits.size(), 2)
	if hits.size() == 2:
		assert_eq(hits[0].paid.native_at_scale(0), 10)
		assert_eq(hits[0].origin.owner, Hero)
		assert_eq(hits[1].paid.native_at_scale(0), 2)
		assert_eq(hits[1].neutral_cause, &"fixture_roll")
		assert_true(hits[1].destroyed)
	assert_eq(room.exploration.checkpoint().released_containers.size(), 1)


func test_paid_opening_strike_and_exact_endpoint_impact_share_one_durability_wave() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	var supply := room.point(-22, 42)
	assert_true(field.place(&"crate", &"loose_crate", room.point(-42, 42)))
	assert_true(field.place(&"supply", &"supply_container", supply))
	field._placed[&"crate"].momentum = WorldMomentum.create(1.0, 0.0)
	assert_true(field.apply_impulse(&"crate", RealmSweep.Point.new(60, 0), CombatInstant.at_tick(0), null, &"fixture_roll"))
	var preview := field.plan_motion_interval(0, 0.0, 1.0, WorldObjectField.LiveMotion.new())
	assert_not_null(preview)
	if preview == null or preview.due == null:
		fail_test("Expected the crate to meet the supply at the end of the interval.")
		return
	var due := CombatInstant.at_tick(1)
	assert_eq(preview.due.order_against(due), RealmCircleTime.Order.SAME)
	var strike := func() -> bool: return room.stage_strike(field, supply, due, 10)
	var frame := room.world.advance(1, null, strike)
	assert_not_null(frame)
	if frame == null or frame.object_results.size() != 1:
		fail_test("Expected one object durability wave.")
		return
	var supply_hits := frame.object_results[0].damage.filter(
		func(hit: WorldExploration.SolidDamage) -> bool: return hit.solid == &"supply")
	assert_eq(supply_hits.size(), 2)
	if supply_hits.size() == 2:
		assert_eq(supply_hits[0].paid.native_at_scale(0), 10)
		assert_eq(supply_hits[0].origin.owner, Hero)
		assert_false(supply_hits[0].destroyed)
		assert_eq(supply_hits[1].paid.native_at_scale(0), 2)
		assert_eq(supply_hits[1].neutral_cause, &"fixture_roll")
		assert_true(supply_hits[1].destroyed)
	assert_eq(room.exploration.checkpoint().released_containers.size(), 1)


func test_due_reaction_shares_cover_with_a_sword_break_at_the_same_instant() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	assert_true(room.add(Enemy, 30))
	var geometry := room.exploration.geometry()
	var pillar := room.point(-52, 42)
	var supply := room.point(-27, 42)
	assert_true(geometry.commit_circle_pose(Enemy, 0, room.point(-10, 42)))
	assert_true(field.place(&"pillar", &"brittle_pillar", pillar))
	assert_true(field.place(&"supply", &"supply_container", supply))
	var proof := geometry.certify_circle_snapshot(Realm, pillar, 0, WorldExploration.BLOCKER)
	assert_not_null(proof)
	if proof == null or proof.contacts.size() != 1:
		return
	var opening := WorldObjectField.ContactDamage.new()
	opening.contact = proof.contacts[0]
	opening.kind = CombatAction.Damage.PHYSICAL
	opening.amount = Quantity.from_count(30)
	opening.neutral_cause = &"fixture_collapse"
	assert_not_null(field.settle_contacts(Realm, CombatInstant.at_tick(0), 0, [opening]))
	for tick: int in range(1, 36):
		assert_not_null(room.world.advance(tick))
	var due := CombatInstant.at_tick(36)
	assert_eq(field.next_reaction().order_against(due), RealmCircleTime.Order.SAME)
	var frame := room.world.advance(36, null, func() -> bool: return room.stage_strike(field, supply, due, 20))
	assert_not_null(frame)
	assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(0), 10,
		"The attack and the warned blast must read the same intact cover.")
	assert_null(geometry.circle_center(&"supply", 0))
	assert_eq(field.pending_count(), 0)


func test_creature_contact_respects_player_ownership_revival_and_airborne_state() -> void:
	for condition: String in ["owned", "revival", "airborne", "exposed"]:
		var room := Room.new()
		var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
		var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
		assert_true(room.enter(field))
		var geometry := room.exploration.geometry()
		var at := room.point(-28.5, 42)
		assert_true(geometry.commit_circle_pose(Hero, 0, at))
		assert_true(field.place(&"crate", &"loose_crate", room.point(-42, 42)))
		field._placed[&"crate"].momentum = WorldMomentum.create(1.0, 0.0)
		var first := room.world.advance(1, null, func() -> bool:
			return condition != "airborne" or room.world.mark_airborne(Hero))
		assert_not_null(first)
		var origin: CombatOrigin
		var neutral := &"fixture_rockslide"
		var start := CombatInstant.at_tick(1)
		if condition == "owned":
			origin = CombatOrigin.new()
			origin.owner = Hero
			origin.owner_life = 1
			origin.activation = 1
			origin.committed_at = start
			neutral = &""
		if condition == "revival":
			room.kernel._actors[Hero].revival_protected_until = CombatInstant.at_tick(3)
		assert_true(field.apply_impulse(&"crate", RealmSweep.Point.new(60, 0), start, origin, neutral))
		var frame := room.world.advance(2)
		assert_not_null(frame)
		if frame == null:
			continue
		var eligible := condition == "exposed"
		assert_eq(frame.combat.size(), int(eligible), condition)
		assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 19 if eligible else 20, condition)
		assert_almost_eq(geometry.circle_center(Hero, 0).x, at.x + (0.6 if eligible else 0.0), 0.000001, condition)
		if condition == "airborne":
			assert_almost_eq(geometry.circle_center(&"crate", 0).x, room.point(-41, 42).x, 0.000001)


func test_world_halts_only_the_paths_that_would_cut_a_reserved_approach() -> void:
	var room := Room.new()
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	var field := WorldObjectField.create(room.exploration, catalog, WorldActivity.ACTORS)
	assert_true(room.enter(field))
	var geometry := room.exploration.geometry()
	assert_true(room.exploration.reserve_route_approach(&"rescue", room.point(0, 58)))
	assert_true(field.place(&"pillar", &"fallen_pillar", room.point(-64, 58)))
	assert_true(field.place(&"crate", &"loose_crate", room.point(48, 42)))
	for id: StringName in [&"pillar", &"crate"]:
		field._placed[id].momentum = WorldMomentum.create(1.0, 0.0)
	var start := CombatInstant.at_tick(0)
	assert_true(field.apply_impulse(&"pillar", RealmSweep.Point.new(1200, 0), start, null, &"pillar_motion"))
	assert_true(field.apply_impulse(&"crate", RealmSweep.Point.new(60, 0), start, null, &"crate_motion"))
	var frame := room.world.advance(1)
	assert_not_null(frame)
	if frame == null:
		return
	assert_true(frame.object_results.is_empty())
	assert_gt(geometry.circle_center(&"pillar", 0).x, room.point(-64, 58).x)
	assert_lt(geometry.circle_center(&"pillar", 0).x, room.point(-58, 58).x)
	assert_almost_eq(geometry.circle_center(&"crate", 0).x, room.point(49, 42).x, 0.000001)
	assert_false(room.exploration.physical_route(WorldTopology.ENTRY, WorldTopology.RETURN_EXIT).is_empty())


func test_frost_does_not_interrupt_a_committed_world_strike() -> void:
	var room := Room.new()
	assert_true(room.enter())
	var rules := WorldEnemy.Rules.new()
	rules.faction = &"striker"
	rules.family = &"fixture/committed_strike"
	rules.foes = [WorldEnemy.PARTY]
	rules.hp = Quantity.from_count(100)
	rules.damage = Quantity.from_count(4)
	rules.radius = 4
	rules.sight = 60
	rules.attack_range = 48
	rules.attack_radius = 8
	rules.windup_ticks = 2
	rules.recovery_ticks = 2
	assert_true(room.world.introduce_enemy(Enemy, Realm, rules, room.point(30, 0)))
	var application := CombatChillLedger.Application.new()
	application.basis_points = 10_000
	application.duration = 30
	assert_true(room.hit(Hero, 1, 1, 1, 1, application))
	assert_not_null(room.world.advance(1))
	assert_true(room.kernel.is_chilled(Enemy, 1))
	var warning := room.world.threats(Realm)
	assert_eq(warning.size(), 1)
	if warning.size() == 1:
		assert_eq(warning[0].impact_tick, 3)
	assert_not_null(room.world.advance(2))
	assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 20)
	assert_not_null(room.world.advance(3))
	assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 16)
	assert_true(room.kernel.is_chilled(Enemy, 3))
	assert_true(room.world.threats(Realm).is_empty())


func test_world_health_samples_are_detached_and_refresh_after_cap_change() -> void:
	var room := Room.new()
	assert_true(room.enter())
	var old := room.kernel.actor_vitals(Hero)
	assert_null(room.kernel.actor_vitals(&"missing"))
	assert_eq(old.realm, Realm)
	assert_eq(old.life, 1)
	assert_true(room.kernel.change_max_hp(Hero, old.life, Quantity.from_count(30)))
	assert_eq(old.maximum.native_at_scale(0), 20)
	old.hp = Quantity.from_count(1)
	old.realm = &"elsewhere"
	var observed: Array = room.world.snapshot()["actors"][Hero]
	assert_eq(observed[0], Realm)
	assert_eq(observed[2], "20")
	assert_eq(observed[8], ["30", 0])


func test_warned_reinforcement_waits_for_its_exact_clear_opportunity() -> void:
	var room := Room.new()
	assert_true(room.enter())
	var site := WorldActivity.SpawnSite.new()
	site.id = &"watch"
	site.realm = Realm
	site.rules = room.rules_for(&"reinforcement")
	var at := room.point(24, 0)
	var clear := room.point(0, 0)
	site.positions = [at]
	site.first_tick = 4
	site.period = 6
	site.limit = 1
	site.warning_ticks = 4
	assert_false(room.world.schedule_spawn(site), "a positive warning must open after the current tick")
	site.warning_ticks = 2
	assert_true(room.world.schedule_spawn(site))
	assert_true(room.world.advance(1).spawns.is_empty())
	assert_true(room.world.threats(Realm).is_empty())
	assert_true(room.world.advance(2).spawns.is_empty())
	var warnings := room.world.threats(Realm)
	assert_eq(warnings.size(), 1)
	if warnings.size() != 1:
		return
	assert_eq(warnings[0].start_tick, 2)
	assert_eq(warnings[0].impact_tick, 4)
	assert_eq(warnings[0].center.x, at.x)
	assert_eq(warnings[0].center.y, at.y)
	assert_eq(warnings[0].radius, site.rules.radius)
	assert_true(room.world.threats(WorldTopology.OVERWORLD).is_empty())
	var saved := room.world.snapshot()
	assert_eq(saved["spawn_warnings"][site.id], [Realm, at.x, at.y, site.rules.radius, 2, 4])
	warnings[0].center.x += 100.0
	assert_eq(room.world.threats(Realm)[0].center.x, at.x)
	assert_eq(room.world.snapshot(), saved, "taking a view preserves the announced point and RNG")
	var geometry := room.exploration.geometry()
	assert_true(room.world.advance(3).spawns.is_empty())
	var step_onto_warning := func() -> bool: return geometry.commit_circle_pose(Hero, 0, at)
	assert_eq(room.world.advance(4, null, step_onto_warning).spawns, [[site.id, &"no_clearance"]])
	assert_false(room.world.has_enemy(&"spawn/5:watch/4"))
	assert_true(room.world.threats(Realm).is_empty())
	assert_eq(room.world.snapshot()["opportunities"][site.id], 10)
	assert_true(geometry.commit_circle_pose(Hero, 0, clear))
	for tick: int in range(5, 8):
		assert_true(room.world.advance(tick).spawns.is_empty())
		assert_true(room.world.threats(Realm).is_empty())
	assert_true(room.world.advance(8).spawns.is_empty())
	assert_eq(room.world.threats(Realm)[0].impact_tick, 10)
	assert_true(room.world.advance(9).spawns.is_empty())
	var spawned := &"spawn/5:watch/10"
	assert_eq(room.world.advance(10).spawns, [[site.id, spawned]])
	assert_true(room.world.threats(Realm).is_empty())
	var spawned_at := geometry.circle_center(spawned, 0)
	assert_not_null(spawned_at)
	if spawned_at != null:
		assert_eq(spawned_at.x, at.x)
		assert_eq(spawned_at.y, at.y)
	for tick: int in range(11, 16):
		assert_true(room.world.advance(tick).spawns.is_empty())
		assert_true(room.world.threats(Realm).is_empty())
	assert_eq(room.world.advance(16).spawns, [[site.id, &"full"]])
	assert_eq(room.world.snapshot()["opportunities"][site.id], 22)


func test_erasure_registration_requires_a_collapse_warning_and_a_clear_core_location() -> void:
	var room := Room.new()
	assert_true(room.enter())
	var floor_state := WorldExploration.create(WorldTopology.generate(122), [Hero])
	assert_true(room.world.register_realm(floor_state))
	var center := floor_state.module_center(&"ancient_foundry")
	var rules := room.rules_for(&"erasure", [], true)
	var site := WorldActivity.hunter_site(WorldActivity.HunterKind.ERASURE, rules, [center])
	assert_false(room.world.schedule_spawn(site), "The Hunter needs the initialized world factors")
	assert_true(room.world.enable_enemy_scaling(2))
	site.hunter_kind = WorldActivity.HunterKind.NONE
	assert_false(room.world.schedule_spawn(site), "Ordinary sources cannot use a Hunter identity")
	site.hunter_kind = WorldActivity.HunterKind.ERASURE
	site.first_tick -= 1
	assert_false(room.world.schedule_spawn(site), "Even the warning cannot precede Collapse")
	site.first_tick += 1
	for unsafe: StringName in [WorldTopology.GATEWAY, &"transition_0"]:
		site.positions = [floor_state.module_center(unsafe)]
		assert_false(room.world.schedule_spawn(site), "Do not establish a Hunter arrival in a gateway or seam")
	site.positions = [center]
	var floor := floor_state.geometry()
	assert_true(floor.add_circle(&"blocked_core", 0, center, 4.0, WorldExploration.BLOCKER))
	assert_false(room.world.schedule_spawn(site), "Static blockers invalidate the scheduled footprint")
	assert_true(floor.remove_mutable(&"blocked_core", 0))
	assert_true(room.world.schedule_spawn(site))
	assert_false(room.world.schedule_spawn(site), "There is one roaming source of each kind")
	site.positions[0] = floor_state.module_center(&"fallen_citadel")
	rules.hp = Quantity.from_count(1)
	var collapse := RunParty.COLLAPSE_TICK
	room.world._tick = collapse - 2
	assert_true(room.world.advance(collapse - 1).spawns.is_empty())
	assert_true(room.world.threats(WorldTopology.OVERWORLD).is_empty())
	assert_true(room.world.advance(collapse).spawns.is_empty())
	var warnings := room.world.threats(WorldTopology.OVERWORLD)
	assert_eq(warnings.size(), 1)
	if warnings.size() != 1:
		return
	assert_eq(warnings[0].start_tick, collapse)
	assert_eq(warnings[0].impact_tick, collapse + 180)
	assert_eq(Vector2(warnings[0].center.x, warnings[0].center.y), Vector2(center.x, center.y))
	assert_true(room.world.threats(Realm).is_empty(), "Only recipients in the warned realm receive the tell")
	for tick: int in range(collapse + 1, collapse + 180):
		assert_true(room.world.advance(tick).spawns.is_empty())
	var admitted: Array[Array] = []
	var admit := func(source: StringName, actor: StringName, _radius: float, _at: RealmSweep.Point, tick: int) -> bool:
		admitted.append([source, actor, tick])
		return true
	var arrival := collapse + 180
	var id := StringName("spawn/14:hunter/erasure/%d" % arrival)
	var frame := room.world.advance(arrival, null, Callable(), Callable(), admit)
	assert_eq(frame.spawns, [[&"hunter/erasure", id]])
	assert_eq(admitted, [[&"hunter/erasure", id, arrival]])
	var spawned := room.kernel.actor_vitals(id)
	assert_not_null(spawned)
	if spawned != null:
		assert_eq(spawned.maximum.compare(Quantity.from_count(63)), 0,
			"Base 10 uses 1.5 party HP and 4.2 Collapse HP with no Runic region multiplier")
		assert_eq(spawned.hp.compare(spawned.maximum), 0)


func test_hunter_opportunities_share_the_world_but_keep_independent_capacity_and_cadence() -> void:
	var room := Room.new()
	assert_true(room.enter())
	assert_true(room.world.enable_enemy_scaling(1))
	var floor_state := WorldExploration.create(WorldTopology.generate(122), [Hero])
	assert_true(room.world.register_realm(floor_state))
	var capacity := WorldActivity.PopulationLimit.new()
	capacity.base_living = 1
	capacity.maximum_living = 1
	assert_true(room.world.configure_population_limits(capacity, {}))
	var tree := floor_state.module_center(&"ancient_worldtree")
	var foundry := floor_state.module_center(&"ancient_foundry")
	assert_true(room.world.introduce_enemy(&"resident", WorldTopology.OVERWORLD, room.rules_for(&"resident"),
		RealmSweep.Point.new(tree.x - 45, tree.y)))
	var unravel := WorldActivity.hunter_site(WorldActivity.HunterKind.UNRAVELLING,
		room.rules_for(&"unravelling", [], true), [tree])
	var erasure := WorldActivity.hunter_site(WorldActivity.HunterKind.ERASURE,
		room.rules_for(&"erasure", [], true), [foundry])
	assert_true(room.world.schedule_spawn(unravel))
	assert_true(room.world.schedule_spawn(erasure))
	assert_eq(room.world.snapshot()["opportunities"], {unravel.id: 28_800, erasure.id: 90_180})
	room.world._tick = 28_619
	assert_not_null(room.world.advance(28_620))
	assert_eq(room.world.threats(WorldTopology.OVERWORLD)[0].impact_tick, 28_800)
	room.world._tick = 28_799
	var first := &"spawn/18:hunter/unravelling/28800"
	assert_eq(room.world.advance(28_800).spawns, [[unravel.id, first]])
	assert_eq(room.world.snapshot()["opportunities"][unravel.id], 50_400)
	var before := room.kernel.actor_vitals(first)
	assert_not_null(before)
	if before == null:
		return
	room.world._tick = 50_219
	assert_not_null(room.world.advance(50_220))
	assert_true(room.world.threats(WorldTopology.OVERWORLD).is_empty())
	room.world._tick = 50_399
	assert_eq(room.world.advance(50_400).spawns, [[unravel.id, &"full"]])
	assert_eq(room.world.snapshot()["opportunities"][unravel.id], 72_000)

	# At twenty minutes this kind has space for a second actor. Cancel a committed
	# arrival by obstructing its footprint at the due cut.
	var floor := floor_state.geometry()
	assert_true(floor.commit_circle_pose(first, 0, RealmSweep.Point.new(tree.x + 45.0, tree.y)))
	room.world._tick = 71_819
	assert_not_null(room.world.advance(71_820))
	assert_eq(room.world.threats(WorldTopology.OVERWORLD)[0].impact_tick, 72_000)
	assert_true(floor.add_circle(&"later_blocker", 0, tree, 5.0, WorldExploration.BLOCKER))
	room.world._tick = 71_999
	assert_eq(room.world.advance(72_000).spawns, [[unravel.id, &"no_clearance"]])
	assert_true(floor.remove_mutable(&"later_blocker", 0))
	assert_true(room.world.advance(72_001).spawns.is_empty())
	assert_eq(room.world.snapshot()["opportunities"][unravel.id], 86_400)

	room.world._tick = 86_219
	assert_not_null(room.world.advance(86_220))
	assert_eq(room.world.threats(WorldTopology.OVERWORLD)[0].impact_tick, 86_400)
	room.world._tick = 86_399
	var second := &"spawn/18:hunter/unravelling/86400"
	assert_eq(room.world.advance(86_400).spawns, [[unravel.id, second]])
	assert_eq(room.world.snapshot()["opportunities"][unravel.id], 97_200)

	room.world._tick = 89_999
	assert_not_null(room.world.advance(90_000))
	assert_eq(room.world.threats(WorldTopology.OVERWORLD)[0].impact_tick, 90_180)
	room.world._tick = 90_179
	assert_eq(room.world.advance(90_180).spawns, [[erasure.id, &"spawn/14:hunter/erasure/90180"]])
	assert_eq(room.kernel.actor_vitals(first).hp.compare(before.hp), 0)
	assert_true(room.kernel.actor_snapshot(first).is_alive())
	assert_true(room.kernel.actor_snapshot(second).is_alive())
	assert_eq(room.world.snapshot()["ordinary_spawn_regions"], {&"resident": &"primeval_wilds"})
	assert_eq(room.world.snapshot()["opportunities"][erasure.id], 102_780)
	room.world._tick = 97_019
	assert_not_null(room.world.advance(97_020))
	assert_true(room.world.threats(WorldTopology.OVERWORLD).is_empty())
	room.world._tick = 97_199
	assert_eq(room.world.advance(97_200).spawns, [[unravel.id, &"full"]])
	assert_eq(room.world.snapshot()["opportunities"][unravel.id], 108_000)

	room.world._tick = 102_599
	assert_not_null(room.world.advance(102_600))
	assert_true(room.world.threats(WorldTopology.OVERWORLD).is_empty())
	room.world._tick = 102_779
	assert_eq(room.world.advance(102_780).spawns, [[erasure.id, &"full"]])
	assert_eq(room.world.snapshot()["opportunities"][erasure.id], 113_580)

	var sampled_tiers := [90_000, 97_200, 104_400, 111_600, 118_800, 900_000]
	var periods: Array[int] = []
	var allowances: Array[int] = []
	for tick: int in sampled_tiers:
		periods.append(room.world._site_period(erasure, tick))
		allowances.append(room.world._site_limit(erasure, tick))
		assert_eq(room.world._site_period(unravel, tick), 10_800)
		assert_eq(room.world._site_limit(unravel, tick), 2)
	assert_eq(periods, [12_600, 10_800, 9_000, 7_200, 5_400, 5_400])
	assert_eq(allowances, [1, 1, 2, 2, 3, 3])


func test_source_pressure_keeps_its_party_factor_warning_and_independent_limits() -> void:
	var observer := Room.new()
	var headless := Room.new()
	var boundary := RunParty.COLLAPSE_TICK
	var site := WorldActivity.SpawnSite.new()
	site.id = &"tier_source"
	site.realm = Realm
	site.rules = observer.rules_for(&"reinforcement")
	site.positions = [observer.point(24, 0)]
	site.first_tick = boundary - 1
	site.period = 20
	site.limit = 4
	site.warning_ticks = 2
	site.pressure = WorldActivity.SourcePressure.new()
	site.pressure.maximum_living = 7
	site.pressure.added_living_per_tier = 1
	site.pressure.minimum_period = 12
	site.pressure.frequency_basis_points_per_tier = 2500
	for room: Room in [observer, headless]:
		assert_true(room.enter())
		assert_false(room.world.schedule_spawn(site), "pressure needs the initialized party")
		assert_true(room.world.enable_enemy_scaling(2))
		assert_true(room.world.schedule_spawn(site))
		room.world._tick = boundary - 4
	site.pressure.maximum_living = 4
	site.pressure.minimum_period = 20
	var retained := observer.world._sites[site.id].site
	assert_eq(observer.world._site_limit(retained), 5)
	assert_eq(observer.world._site_period(retained), 16, "25% more frequent means one opportunity every 16 ticks")
	for tick: int in range(boundary - 3, boundary + 16):
		var visible := observer.world.advance(tick)
		var unseen := headless.world.advance(tick)
		assert_eq(visible.spawns, unseen.spawns)
		assert_eq(observer.world.snapshot(), headless.world.snapshot())
		var warnings := observer.world.threats(Realm)
		if tick == boundary - 3:
			assert_eq(warnings.size(), 1)
			assert_eq(warnings[0].impact_tick, boundary - 1)
		if tick == boundary:
			assert_eq(observer.world.snapshot()["opportunities"][site.id], boundary + 15)
			assert_eq(observer.world._site_limit(retained), 6, "a 6.25 allowance fits six whole enemies")
			assert_eq(observer.world._site_period(retained), 13, "the two rate factors multiply before rounding up")
	assert_eq(observer.world.snapshot()["opportunities"][site.id], boundary + 28)
	# A synthetic high-tier arithmetic cut challenges the separate authored limits.
	observer.world._world_tier = 1_280_000_000_000_000
	assert_eq(observer.world._site_limit(retained), 7)
	assert_eq(observer.world._site_period(retained), 12)


func test_warned_overworld_sources_share_world_and_assigned_region_capacity() -> void:
	var room := Room.new()
	assert_true(room.enter())
	assert_true(room.world.enable_enemy_scaling(2))
	var overworld := WorldExploration.create(WorldTopology.generate(122), [Hero])
	assert_true(room.world.register_realm(overworld))
	var primeval := overworld.module_center(WorldTopology.ANCHORS[0])
	var runic := overworld.module_center(WorldTopology.ANCHORS[1])
	var forgotten := overworld.module_center(WorldTopology.ANCHORS[2])
	var world_limit := WorldActivity.PopulationLimit.new()
	world_limit.base_living = 2
	world_limit.maximum_living = 3
	world_limit.added_living_per_tier = 1
	var regional_limit := WorldActivity.PopulationLimit.new()
	regional_limit.base_living = 1
	regional_limit.maximum_living = 2
	regional_limit.added_living_per_tier = 1
	assert_true(room.world.configure_population_limits(world_limit,
		{&"primeval_wilds": regional_limit, &"runic_expanse": regional_limit}))
	world_limit.base_living = 3
	regional_limit.base_living = 2
	var resident := RealmSweep.Point.new(primeval.x - 35, primeval.y)
	assert_true(room.world.introduce_enemy(Enemy, WorldTopology.OVERWORLD, room.rules_for(Enemy), resident))
	var moved := RealmSweep.Point.new(forgotten.x - 35, forgotten.y)
	assert_true(overworld.geometry().commit_circle_pose(Enemy, 0, moved))
	assert_eq(overworld.spawn_region(moved), &"forgotten_lands")

	var ids: Array[StringName] = [&"primeval", &"a_runic", &"b_forgotten", &"c_hunter", &"d_trial"]
	var hunter_at := RealmSweep.Point.new(runic.x + 40, runic.y)
	var locations: Array[RealmSweep.Point] = [primeval, runic, forgotten, hunter_at, room.point(26, 0)]
	var sources: Array[WorldActivity.SpawnSite] = []
	for index: int in ids.size():
		var site := WorldActivity.SpawnSite.new()
		site.id = ids[index]
		site.realm = Realm if index == 4 else WorldTopology.OVERWORLD
		site.rules = room.rules_for(site.id, [], index == 3)
		site.positions = [locations[index]]
		site.first_tick = 4
		site.period = 8
		site.limit = 2
		if index == 0:
			assert_false(room.world.schedule_spawn(site), "A budgeted ordinary source must warn.")
		site.warning_ticks = 2
		assert_true(room.world.schedule_spawn(site))
		sources.append(site)

	assert_not_null(room.world.advance(1))
	assert_not_null(room.world.advance(2))
	var warned := room.world.snapshot()
	assert_eq(warned["ordinary_spawn_regions"], {Enemy: &"primeval_wilds"})
	assert_eq(warned["population_blocked"], [&"primeval"])
	assert_false(warned["spawn_warnings"].has(&"primeval"))
	assert_true(warned["spawn_warnings"].has(&"a_runic"))
	assert_true(warned["spawn_warnings"].has(&"b_forgotten"))
	assert_not_null(room.world.advance(3))
	var due := room.world.advance(4)
	assert_not_null(due)
	if due == null:
		return
	assert_eq(due.spawns, [[&"a_runic", &"spawn/7:a_runic/4"], [&"b_forgotten", &"full"],
		[&"c_hunter", &"spawn/8:c_hunter/4"], [&"d_trial", &"spawn/7:d_trial/4"], [&"primeval", &"full"]])
	var settled := room.world.snapshot()
	assert_eq(settled["ordinary_spawn_regions"], {Enemy: &"primeval_wilds", &"spawn/7:a_runic/4": &"runic_expanse"})
	assert_eq(settled["opportunities"][&"b_forgotten"], 12)
	assert_true(room.world.has_enemy(Enemy))
	assert_false(room.world.introduce_enemy(&"unwarned", WorldTopology.OVERWORLD, room.rules_for(Enemy), forgotten))
	assert_false(room.world._population_has_capacity(sources[0], primeval))
	# The same living population fits at tier one without retiring an actor or
	# moving the skipped opportunity forward.
	room.world._world_tier = 1
	assert_true(room.world._population_has_capacity(sources[0], primeval))
	assert_eq(room.world.snapshot()["opportunities"][&"primeval"], 12)


func test_collapse_preserves_wounds_barrier_and_committed_damage() -> void:
	var room := Room.new()
	assert_true(room.enter(null, 100))
	assert_true(room.world.enable_enemy_scaling(2))
	assert_true(room.add(Enemy, 30, [WorldEnemy.PARTY]))
	assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(0), 15)
	var boundary := RunParty.COLLAPSE_TICK
	var site := WorldActivity.SpawnSite.new()
	site.id = &"wave"
	site.realm = Realm
	site.rules = room.rules_for(&"reinforcement")
	site.positions = [room.point(-40, 20)]
	site.first_tick = boundary
	site.period = 60
	site.limit = 1
	assert_true(room.world.schedule_spawn(site))
	# Set the cursor immediately before the boundary. This is a synthetic
	# time control and the windup, hit and spawn use consecutive world steps.
	room.world._tick = boundary - 2
	assert_true(room.hit(Hero, 1, 1, boundary - 1, boundary - 1, null, null, 3))
	assert_not_null(room.world.advance(boundary - 1))
	var wounded := room.kernel.actor_vitals(Enemy)
	assert_eq(wounded.hp.native_at_scale(0), 12)
	assert_eq(wounded.maximum.native_at_scale(6), 44_999_333)
	var grant := CombatAction.BarrierGrant.new()
	grant.id = &"existing_barrier"
	grant.mask = CombatAction.Damage.PHYSICAL
	grant.capacity = Quantity.from_count(7)
	assert_not_null(room.kernel._actors[Enemy].grant_barrier(grant, CombatInstant.at_tick(boundary - 1)))
	var first := room.world.advance(boundary)
	assert_not_null(first)
	var grown := room.kernel.actor_snapshot(Enemy)
	assert_eq(grown.hp.amount.native_at_scale(0), 12)
	assert_eq(grown.barriers[0].pool.amount.native_at_scale(0), 7)
	assert_eq(grown.max_hp.native_at_scale(0), 63)
	assert_eq(first.spawns.size(), 1)
	var late := room.kernel.actor_vitals(first.spawns[0][1])
	assert_eq(late.hp.native_at_scale(0), 63)
	assert_eq(late.maximum.native_at_scale(0), 63)
	assert_not_null(room.world.advance(boundary + 1))
	assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(6), 91_200_098)
	for tick: int in range(boundary + 2, boundary + 6):
		assert_not_null(room.world.advance(tick))
	assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(6), 80_200_098)


func test_enemy_keeps_its_spawn_region_and_initialized_party_factor() -> void:
	var room := Room.new()
	assert_true(room.enter())
	assert_true(room.world.enable_enemy_scaling(4))
	var world_map := WorldTopology.generate(122)
	var overworld := WorldExploration.create(world_map, [Hero])
	assert_true(room.world.register_realm(overworld))
	var foundry := overworld.module_center(WorldTopology.ANCHORS[1])
	var origin := RealmSweep.Point.new(foundry.x + 24.0, foundry.y)
	assert_eq(overworld.spawn_region(origin), &"runic_expanse")
	assert_true(room.world.introduce_enemy(Enemy, WorldTopology.OVERWORLD, room.rules_for(Enemy), origin))
	assert_true(room.world.introduce_enemy(Attacker, WorldTopology.OVERWORLD,
		room.rules_for(Attacker, [], true), RealmSweep.Point.new(foundry.x - 24.0, foundry.y)))
	assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(2), 3_125)
	assert_eq(room.kernel.actor_vitals(Attacker).hp.native_at_scale(0), 25)
	var first_region := overworld.module_center(WorldTopology.ANCHORS[0])
	assert_eq(overworld.spawn_region(first_region), &"primeval_wilds")
	assert_true(overworld.geometry().commit_circle_pose(Enemy, 0, first_region))
	assert_false(room.world.enable_enemy_scaling(1))
	var second_tier := RunParty.COLLAPSE_TICK + WorldActivity.TIER_TICKS
	room.world._tick = second_tier - 1
	assert_not_null(room.world.advance(second_tier))
	assert_eq(room.kernel.actor_vitals(Enemy).maximum.native_at_scale(2), 18_375)
	assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(2), 3_125)
	assert_eq(room.kernel.actor_vitals(Attacker).maximum.native_at_scale(0), 147)
	assert_eq(room.kernel.actor_vitals(Attacker).hp.native_at_scale(0), 25)


func test_committed_strike_rechecks_aim_point_after_blocker_changes() -> void:
	for control: String in ["actor-motion", "new-wall", "closed-wall", "reopened"]:
		var room := Room.new()
		assert_true(room.enter())
		assert_true(room.add(Attacker, 30, [WorldEnemy.PARTY]))
		var floor := room.exploration.geometry()
		var wall := RealmOutline.Edge.new()
		wall.first = room.point(15, -12)
		wall.last = room.point(15, 12)
		if control == "closed-wall":
			assert_true(floor.add_segment(&"screen", 0, wall, WorldActivity.ACTORS, false))
		assert_not_null(room.world.advance(1))
		assert_eq(room.world.threats(Realm).size(), 1, control)
		var original_revision := floor.compatible_revision(WorldExploration.BLOCKER)
		match control:
			"actor-motion":
				assert_true(floor.commit_circle_pose(Attacker, 0, room.point(30, 15)))
				assert_eq(floor.compatible_revision(WorldExploration.BLOCKER), original_revision)
			"new-wall", "reopened":
				assert_true(floor.add_segment(&"screen", 0, wall, WorldExploration.SEALED_BLOCKER, false))
			"closed-wall":
				assert_true(floor.change_category(&"screen", 0, WorldExploration.SEALED_BLOCKER))
		assert_not_null(room.world.advance(2))
		if control == "reopened":
			assert_true(floor.remove_mutable(&"screen", 0))
		assert_not_null(room.world.advance(3))
		var expected := 16 if control in ["actor-motion", "reopened"] else 20
		assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), expected, control)
		assert_true(room.world.threats(Realm).is_empty(), control)


func test_due_strike_checks_cover_after_the_targets_world_movement() -> void:
	for moves_into_cover: bool in [false, true]:
		var room := Room.new()
		assert_true(room.enter())
		var floor := room.exploration.geometry()
		assert_true(floor.commit_circle_pose(Hero, 0, room.point(-55, -55)))
		var wall := RealmOutline.Edge.new()
		wall.first = room.point(20, 5)
		wall.last = room.point(20, 22)
		assert_true(floor.add_segment(&"stone_screen", 0, wall, WorldExploration.BLOCKER, false))
		var striker := WorldEnemy.Rules.new()
		striker.faction = &"strikers"
		striker.foes = [&"prey"]
		striker.family = &"fixture/held_strike"
		striker.hp = Quantity.from_count(10)
		striker.damage = Quantity.from_count(4)
		striker.radius = 4.0
		striker.sight = 120.0
		striker.attack_range = 64.0
		striker.attack_radius = 19.0
		striker.windup_ticks = 1
		striker.recovery_ticks = 2
		var aim := striker.copy()
		aim.faction = &"prey"
		aim.foes = []
		var walker := aim.copy()
		walker.foes = [&"marker"]
		walker.attack_range = 1.0
		walker.stride = 15.0
		var marker := aim.copy()
		marker.faction = &"marker"
		assert_true(room.world.introduce_enemy(&"striker", Realm, striker, room.point(0, 0)))
		assert_true(room.world.introduce_enemy(&"aim", Realm, aim, room.point(40, 0)))
		assert_true(room.world.introduce_enemy(&"walker", Realm, walker, room.point(44, -15 if moves_into_cover else 30)))
		assert_true(room.world.introduce_enemy(&"marker", Realm, marker, room.point(44, 60 if moves_into_cover else -40)))
		assert_not_null(room.world.advance(1))
		assert_eq(floor.circle_center(&"walker", 0).y, room.center.y + (0.0 if moves_into_cover else 15.0))
		assert_not_null(room.world.advance(2))
		assert_eq(floor.circle_center(&"walker", 0).y, room.center.y + (15.0 if moves_into_cover else 0.0))
		assert_eq(room.kernel.actor_vitals(&"aim").hp.native_at_scale(0), 6)
		assert_eq(room.kernel.actor_vitals(&"walker").hp.native_at_scale(0), 10 if moves_into_cover else 6)


func test_due_strike_uses_only_the_targets_settled_pose() -> void:
	for settle_motion: bool in [false, true]:
		var room := Room.new()
		assert_true(room.enter())
		assert_true(room.add(Attacker, 30, [WorldEnemy.PARTY]))
		assert_not_null(room.world.advance(1))
		assert_eq(room.world.threats(Realm).size(), 1)
		var floor := room.exploration.geometry()
		assert_true(floor.commit_circle_pose(Hero, 0, room.point(0, 24)))
		assert_true(floor.stage_circle_motion(Hero, 0, room.point(0, 0)))
		assert_not_null(room.world.advance(2))
		if settle_motion:
			assert_true(floor.commit_circle_motion(Hero, 0))
		assert_not_null(room.world.advance(3))
		assert_not_null(room.world.advance(4))
		assert_eq(room.kernel.actor_vitals(Hero).hp.native_at_scale(0), 16 if settle_motion else 20)


func test_first_entry_to_idle_realm_matches_early_registration_during_remote_combat() -> void:
	var reference: Array = []
	for defer_registration: bool in [false, true]:
		var room := Room.new()
		assert_true(room.enter())
		assert_true(room.add(Attacker, -24.0, [WorldEnemy.PARTY]))
		var layout := WorldTopology.generate_optional(122, &"hall_of_echoes")
		var interior := WorldExploration.create(layout, [Hero, &"visitor"])
		if not defer_registration:
			assert_true(room.world.register_realm(interior))
		var trace: Array = []
		for tick: int in range(1, 8):
			if tick == 4:
				assert_true(interior.view(&"visitor").explored.is_empty())
				if defer_registration:
					assert_true(room.world.register_realm(interior))
				var arrival := room.kernel.actor_snapshot(Hero)
				arrival.id = &"visitor"
				arrival.owner = arrival.id
				arrival.realm = layout.realm
				var entry := layout.center(WorldTopology.ENTRY)
				assert_true(room.kernel.add_actor(arrival))
				assert_true(interior.geometry().add_circle(arrival.id, 0, entry, 4, WorldActivity.ACTORS))
				assert_true(room.world.track_player(arrival.id))
				assert_true(interior.observe_seat(arrival.id, arrival.realm, entry))
				assert_eq(interior.view(arrival.id).visible.size(), 1)
				assert_true(interior.view(Hero).visible.is_empty())
			assert_not_null(room.world.advance(tick))
			trace.append([room.world.snapshot(), interior.view(&"visitor"), interior.view(Hero)])
		assert_lt(room.kernel.actor_snapshot(Hero).hp.amount.compare(Quantity.from_count(20)), 0)
		if defer_registration:
			assert_eq(trace, reference)
		else:
			reference = trace


func test_windup_preserves_its_attack_center_when_the_target_evades() -> void:
	for evades: bool in [false, true]:
		var room := Room.new()
		assert_true(room.enter())
		assert_true(room.add(Attacker, -24.0, [WorldEnemy.PARTY]))
		assert_not_null(room.world.advance(1))
		var windup: Array = room.world.snapshot().actors[Attacker][7][4]
		assert_eq(windup[0], 3)
		if evades:
			var floor := room.exploration.geometry()
			var moved := floor.displace_circle(Hero, 0, room.point(16, 0), WorldExploration.BLOCKER)
			assert_not_null(moved)
		assert_not_null(room.world.advance(2))
		var closed := room.world.advance(3)
		assert_eq(closed.combat.size(), 0 if evades else 1)
		assert_eq(room.kernel.actor_snapshot(Hero).hp.amount.native_at_scale(0), 20 if evades else 16)


func test_one_world_strike_reaches_a_multishape_actor_once() -> void:
	var room := Room.new()
	assert_true(room.enter())
	assert_true(room.exploration.geometry().add_circle(Hero, 1, room.point(1.0, 0.0), 3.0, WorldActivity.ACTORS))
	assert_true(room.add(Attacker, -24.0, [WorldEnemy.PARTY]))
	assert_not_null(room.world.advance(1))
	assert_not_null(room.world.advance(2))
	var released := room.world.advance(3)
	assert_not_null(released)
	if released != null and released.combat.size() == 1:
		assert_eq(released.combat[0].hits.size(), 1)
	else:
		fail_test("Expected one closed strike group")
	assert_eq(room.kernel.actor_snapshot(Hero).hp.amount.native_at_scale(0), 16)


func test_reanimated_enemy_has_a_new_life_and_old_contact_creates_no_award() -> void:
	var room := Room.new()
	assert_true(room.enter())
	assert_true(room.add(Attacker, -32.0))
	assert_true(room.add(Enemy, 24.0))
	assert_false(room.world.reanimate(Enemy, 1, Quantity.from_count(5, 1), 2))
	assert_true(room.hit(Hero, 1, 1, 1, 4))
	assert_true(room.hit(Attacker, 1, 1, 1, 2))
	assert_not_null(room.world.advance(1))
	var first := room.world.advance(2)
	assert_eq(first.combat[0].eliminations.size(), 1)
	assert_eq(first.combat[0].eliminations[0].origin.provenance, CombatOrigin.Provenance.SPAWN)
	assert_true(room.world.reanimate(Enemy, 1, Quantity.from_count(5, 1), 2))
	assert_false(room.world.reanimate(Enemy, 1, Quantity.from_count(5, 1), 2))
	var restored := room.kernel.actor_snapshot(Enemy)
	assert_eq(restored.id, Enemy)
	assert_eq(restored.life, 2)
	assert_eq(restored.hp.amount.native_at_scale(0), 5)
	assert_true(room.hit(Hero, 2, 2, 3, 5))
	assert_not_null(room.world.advance(3))
	var stale := room.world.advance(4)
	assert_true(stale.combat[0].eliminations.is_empty())
	assert_false(stale.combat[0].hits[0].accepted)
	assert_eq(room.kernel.actor_snapshot(Enemy).hp.amount.native_at_scale(0), 5)
	var final := room.world.advance(5)
	assert_eq(final.combat[0].eliminations.size(), 1)
	var earned := final.combat[0].eliminations[0]
	assert_eq(earned.target, Enemy)
	assert_eq(earned.target_life, 2)
	assert_eq(earned.origin.provenance, CombatOrigin.Provenance.SEAT)
	assert_eq(earned.origin.owner, Hero)
	assert_eq(room.world.snapshot().defeated_lives[Enemy], 2)


func test_hunter_uses_a_real_route_to_its_last_seen_point_when_vision_is_blocked() -> void:
	var room := Room.new()
	var floor := room.exploration.geometry()
	assert_true(room.enter())
	assert_true(room.add(&"hunter", -48.0, [], true))
	assert_true(floor.commit_circle_pose(&"hunter", 0, room.point(-48.0, 41.0)))
	assert_true(floor.commit_circle_pose(Hero, 0, room.point(56.0, 41.0)))
	assert_not_null(room.world.advance(1))
	var remembered: Array = room.world.snapshot().actors[&"hunter"][7][3]
	assert_eq(remembered[0], Hero)
	assert_true(room.exploration.place_route_solid(&"shut", room.point(0.0, 41.0), 18.0))
	var obstruction := floor.certify_frozen_path(Realm, floor.circle_center(&"hunter", 0),
		floor.circle_center(Hero, 0), 0.0, WorldExploration.BLOCKER)
	assert_false(obstruction.contacts.is_empty())
	assert_not_null(room.world.advance(2))
	assert_eq(room.world.snapshot().actors[&"hunter"][7][3], remembered)
	var around := false
	for tick: int in range(3, 17):
		assert_not_null(room.world.advance(tick))
		var here := floor.circle_center(&"hunter", 0)
		around = around or absf(here.y - room.point(0.0, 41.0).y) >= 8.0
		var contact := floor.certify_circle_snapshot(Realm, here, 4.0, WorldExploration.BLOCKER)
		assert_true(contact.contacts.is_empty() and contact.unresolved.is_empty())
	assert_true(around)
	assert_gt(floor.circle_center(&"hunter", 0).x, room.center.x)


func test_hunter_keeps_active_memory_over_a_nearby_faction_rival_then_engages_after_expiry() -> void:
	var room := Room.new()
	var floor := room.exploration.geometry()
	assert_true(room.enter())
	assert_true(room.add(&"hunter", -48.0, [&"rival"], true, 1))
	assert_true(floor.commit_circle_pose(&"hunter", 0, room.point(-48.0, 41.0)))
	assert_true(floor.commit_circle_pose(Hero, 0, room.point(56.0, 41.0)))
	assert_not_null(room.world.advance(1))
	var memory: Array = room.world.snapshot().actors[&"hunter"][7][3]
	assert_eq(memory, [Hero, room.point(56.0, 41.0).x, room.point(56.0, 41.0).y, 2])
	assert_true(room.exploration.place_route_solid(&"shut", room.point(0.0, 41.0), 18.0))
	assert_true(room.add(&"rival", -40.0))
	var before := floor.circle_center(&"hunter", 0)
	var rival_at := RealmSweep.Point.new(before.x, before.y - 8.0)
	assert_true(floor.commit_circle_pose(&"rival", 0, rival_at))
	var blocker := floor.certify_frozen_path(Realm, before, floor.circle_center(Hero, 0), 0.0, WorldExploration.BLOCKER)
	assert_false(blocker.contacts.is_empty())
	var sight := floor.certify_frozen_path(Realm, before, rival_at, 0.0, WorldExploration.BLOCKER)
	assert_true(sight.contacts.is_empty() and sight.unresolved.is_empty())
	assert_not_null(room.world.advance(2))
	var pursuing: Array = room.world.snapshot().actors[&"hunter"][7]
	assert_eq(pursuing[3], memory)
	assert_eq(pursuing[4], [])
	var after := floor.circle_center(&"hunter", 0)
	assert_true(after.x != before.x or after.y != before.y)
	rival_at = RealmSweep.Point.new(after.x, after.y - 8.0)
	assert_true(floor.commit_circle_pose(&"rival", 0, rival_at))
	assert_not_null(room.world.advance(3))
	var reengaged: Array = room.world.snapshot().actors[&"hunter"][7]
	assert_eq(reengaged[3], [])
	var strike: Array = reengaged[4]
	assert_eq(strike.size(), 5)
	if strike.size() == 5:
		assert_eq(strike[0], 5)
		assert_eq(strike[3], rival_at.x)
		assert_eq(strike[4], rival_at.y)


func test_hunter_retains_last_seen_pose_after_the_seat_leaves_its_realm() -> void:
	var room := Room.new()
	var floor := room.exploration.geometry()
	assert_true(room.enter())
	assert_true(room.add(&"hunter", -48.0, [], true, 2))
	assert_true(floor.commit_circle_pose(&"hunter", 0, room.point(-48.0, 41.0)))
	assert_true(floor.commit_circle_pose(Hero, 0, room.point(56.0, 41.0)))
	assert_not_null(room.world.advance(1))
	var memory: Array = room.world.snapshot().actors[&"hunter"][7][3]
	assert_eq(memory, [Hero, room.point(56.0, 41.0).x, room.point(56.0, 41.0).y, 3])
	var far_layout := WorldTopology.generate_optional(122, &"hall_of_echoes")
	var far_room := WorldExploration.create(far_layout, [Hero])
	assert_true(room.world.register_realm(far_room))
	assert_true(room.kernel.transfer_player(Hero, 1, floor, far_room.geometry(), far_layout.center(WorldTopology.ENTRY)))
	for tick: int in [2, 3]:
		assert_not_null(room.world.advance(tick))
		assert_eq(room.world.snapshot().actors[&"hunter"][7][3], memory)
	assert_not_null(room.world.advance(4))
	var last: Dictionary = room.world.snapshot().actors
	assert_eq(last[&"hunter"][7][3], [])
	assert_eq(last[&"hunter"][7][4], [])
	assert_eq(last[Hero][0], far_layout.realm)
	assert_eq(last[Hero][2], "20")
