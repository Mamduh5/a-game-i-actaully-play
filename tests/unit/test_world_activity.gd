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

	func enter(objects: WorldObjectField = null) -> bool:
		var hero := CombatantState.new()
		hero.id = Hero
		hero.owner = Hero
		hero.realm = Realm
		hero.life = 1
		hero.max_hp = Quantity.from_count(20)
		hero.hp = QuantityLayerLedger.Pool.new(hero.max_hp, QuantityErrorBounds.new())
		return (world.register_realm(exploration, objects) and kernel.add_actor(hero)
			and exploration.geometry().add_circle(Hero, 0, point(0, 0), 4, WorldActivity.ACTORS)
			and world.track_player(Hero))

	func point(x: float, y: float) -> RealmSweep.Point:
		return RealmSweep.Point.new(center.x + x, center.y + y)

	func add(id: StringName, x: float, foes: Array[StringName] = [], hunter: bool = false,
			pursuit_ticks: int = 30) -> bool:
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
		return world.introduce_enemy(id, Realm, rules, point(x, 0))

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
		assert_eq(floor.circle_center(&"crate", 0).y, crate.y)
		assert_eq(other_world.geometry().circle_center(&"crate", 0).y, other_crate.y)
		assert_eq(room.kernel.actor_vitals(Enemy).hp.native_at_scale(0), 7)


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
