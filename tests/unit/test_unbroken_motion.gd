extends GutTest

const WorldHarness := preload("res://tests/unit/test_world_activity.gd")
const Room := WorldHarness.Room
const HERO := WorldHarness.Hero
const ATTACKER := WorldHarness.Attacker
const SCALE := WorldActivity.GROUND_DISTANCE_SCALE


func test_held_strike_certifies_only_continuous_ground_escape() -> void:
	for arm: String in ["ground", "forced", "covered", "still", "airborne"]:
		var room := Room.new()
		assert_true(room.enter())
		assert_true(room.add(ATTACKER, -24.0, [WorldEnemy.PARTY]))
		assert_not_null(room.world.advance(1, null, _ground.bind(room, 0.0)))
		assert_eq(room.world.threats(WorldHarness.Realm).size(), 1)
		var floor := room.exploration.geometry()
		if arm == "forced":
			assert_true(floor.commit_circle_pose(HERO, 0, room.point(0, 16)))
		assert_not_null(room.world.advance(2, null, _ground.bind(room, 0.0 if arm == "still" else 16.0)))
		if arm == "covered":
			var panel := RealmOutline.Edge.new()
			panel.first = room.point(-12, -8)
			panel.last = room.point(-12, 8)
			assert_true(floor.add_segment(&"panel", 0, panel, WorldExploration.BLOCKER, true))
		var play := _ground.bind(room, 0.0 if arm == "still" else 16.0)
		if arm == "airborne":
			play = func() -> bool: return _ground(room, 16.0) and room.world.mark_airborne(HERO)
		var closed := room.world.advance(3, null, play)
		assert_not_null(closed, arm)
		if closed == null:
			continue
		assert_true(closed.near_misses.is_empty(), arm)
		assert_eq(closed.ground_evasions.size(), 1 if arm == "ground" else 0, arm)
		assert_eq(room.kernel.actor_vitals(HERO).hp.native_at_scale(0), 16 if arm == "still" else 20, arm)
		if arm == "ground" and closed.ground_evasions.size() == 1:
			var evasion := closed.ground_evasions[0]
			assert_eq([evasion.seat, evasion.attacker, evasion.committed, evasion.released],
				[HERO, ATTACKER, 1, 3])
			assert_eq(evasion.after - evasion.before, 16 * SCALE)


func test_motion_claim_deduplicates_owned_activations_and_overlapping_distance() -> void:
	var tracker := UnbrokenMotion.new(HERO, &"W01")
	var first := _hit(HERO, 1, 1)
	tracker.observe_hit(first, CombatInstant.at_tick(1))
	tracker.observe_hit(first, CombatInstant.at_tick(2))
	tracker.observe_hit(_hit(&"guest", 2, 10), CombatInstant.at_tick(10))
	var copy := _hit(HERO, 2, 10)
	copy.origin.source_slot = 8
	tracker.observe_hit(copy, CombatInstant.at_tick(10))
	var harmless := _hit(HERO, 2, 10)
	harmless.components[0].hostile_hp_removed = Quantity.from_count(0)
	tracker.observe_hit(harmless, CombatInstant.at_tick(10))

	var evasion := _evasion(HERO, 1, 0, 30)
	tracker.observe_evasion(evasion)
	tracker.observe_evasion(evasion)
	tracker.observe_evasion(_evasion(&"guest", 2, 30, 80))
	tracker.observe_evasion(_evasion(HERO, 3, 12, 40))
	assert_true(tracker.claim(34, 1).is_empty())
	tracker.observe_hit(_hit(HERO, 2, 42), CombatInstant.at_tick(42))
	assert_true(tracker.claim(43, 1).is_empty(), "The two overlapping paths cover only 40 units.")

	tracker.observe_evasion(_evasion(HERO, 4, 40, 48))
	var fact := tracker.claim(181, 1)
	assert_false(fact.is_empty())
	assert_eq(fact.get("distance"), 48 * SCALE)
	assert_eq(fact.get("strikes", []).size(), 2)
	assert_eq(fact.get("evasions", []).size(), 3)
	assert_true(tracker.claim(181, 1).is_empty())


func test_motion_claim_excludes_expired_windups_and_a_previous_life() -> void:
	for context: Array in [[182, 1], [90, 2]]:
		var tracker := UnbrokenMotion.new(HERO, &"W01")
		tracker.observe_hit(_hit(HERO, 1, 1), CombatInstant.at_tick(1))
		tracker.observe_hit(_hit(HERO, 2, 61), CombatInstant.at_tick(61))
		tracker.observe_evasion(_evasion(HERO, 1, 0, 26))
		tracker.observe_evasion(_evasion(HERO, 2, 26, 52))
		assert_true(tracker.claim(context[0], context[1]).is_empty())


static func _ground(room: Room, y: float) -> bool:
	var floor := room.exploration.geometry()
	var before := floor.circle_center(HERO, 0)
	var step := floor.displace_circle(HERO, 0, room.point(0, y), WorldExploration.BLOCKER)
	if step == null:
		return false
	room.world.record_ground_step(HERO, before, step.finish)
	return true


static func _hit(owner: StringName, activation: int, committed: int) -> CombatKernel.Hit:
	var hit := CombatKernel.Hit.new()
	hit.origin = CombatOrigin.new()
	hit.origin.owner = owner
	hit.origin.activation = activation
	hit.origin.committed_at = CombatInstant.at_tick(committed)
	hit.source = owner
	hit.source_life = 1
	hit.family = &"W01"
	hit.target = &"target"
	hit.hostile = true
	hit.accepted = true
	var amount := CombatKernel.ComponentReceipt.new()
	amount.hostile_hp_removed = Quantity.from_count(12)
	hit.components = [amount]
	return hit


static func _evasion(seat: StringName, activation: int, before: int, after: int) -> WorldEnemy.GroundEvasion:
	var event := WorldEnemy.GroundEvasion.new()
	event.seat = seat
	event.life = 1
	event.attacker = ATTACKER
	event.attacker_life = 1
	event.activation = activation
	event.committed = 1 if activation == 1 else 3
	event.released = 16 + activation
	event.before = before * SCALE
	event.after = after * SCALE
	return event
