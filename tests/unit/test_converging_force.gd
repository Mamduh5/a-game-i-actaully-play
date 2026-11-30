extends GutTest

const HERO := &"player"


func test_one_paid_pull_needs_two_distinct_creatures_and_only_earns_once() -> void:
	var tracker := ConvergingForce.new(HERO)
	assert_true(tracker.observe(_hit(10, &"first"), 10).is_empty())
	var sibling := _hit(10, &"first")
	sibling.shape = 3
	sibling.target_life = 2
	assert_true(tracker.observe(sibling, 10).is_empty())
	var other_life := _hit(10, &"second")
	other_life.source_life = 2
	assert_true(tracker.observe(other_life, 10).is_empty())
	var different := _hit(10, &"second")
	different.inward_center.x += 1
	assert_true(tracker.observe(different, 10).is_empty())
	assert_true(tracker.observe(_hit(11, &"second"), 11).is_empty())
	assert_true(tracker.observe(_hit(10, &"late"), 11).is_empty())
	var fact := tracker.observe(_hit(11, &"third"), 11)
	assert_eq(fact.get("discovery"), &"W08")
	assert_eq(fact.get("first"), [&"second", 1, 15.0, 2.0, 12.0, 2.0])
	assert_eq(fact.get("second"), [&"third", 1, 15.0, 2.0, 12.0, 2.0])
	assert_true(tracker.observe(_hit(11, &"fourth"), 11).is_empty())


func test_reversal_foreign_ownership_and_nonconvergent_segments_are_ineligible() -> void:
	var tracker := ConvergingForce.new(HERO)
	assert_true(tracker.observe(_hit(8, &"first"), 8).is_empty())
	var second := _hit(8, &"other")
	second.origin.source_slot = 1
	assert_true(tracker.observe(second, 8).is_empty())
	second.origin.source_slot = StarterCombat.GRAVITY_PULL_SLOT
	second.origin.owner = &"teammate"
	assert_true(tracker.observe(second, 8).is_empty())
	second.origin.owner = HERO
	second.displacement.finish.x = 16
	assert_true(tracker.observe(second, 8).is_empty())
	second.displacement.finish.x = 9
	assert_true(tracker.observe(second, 8).is_empty())
	second.displacement.finish.x = 15
	assert_true(tracker.observe(second, 8).is_empty())
	second.displacement.finish.x = 12
	second.hostile = false
	assert_true(tracker.observe(second, 8).is_empty())
	second.hostile = true
	second.parent = 1
	assert_true(tracker.observe(second, 8).is_empty())
	second.parent = 0
	assert_false(tracker.observe(second, 8).is_empty())


static func _hit(tick: int, victim: StringName) -> CombatKernel.Hit:
	var hit := CombatKernel.Hit.new()
	hit.source = HERO
	hit.source_life = 1
	hit.target = victim
	hit.target_life = 1
	hit.family = StarterCombatRules.SINGULARITY
	hit.accepted = true
	hit.hostile = true
	hit.origin = CombatOrigin.new()
	hit.origin.owner = HERO
	hit.origin.provenance = CombatOrigin.Provenance.SEAT
	hit.origin.source_slot = StarterCombat.GRAVITY_PULL_SLOT
	hit.origin.activation = tick
	hit.origin.committed_at = CombatInstant.at_tick(tick)
	hit.inward_center = RealmSweep.Point.new(10, 2)
	hit.displacement = RealmGeometry.Displacement.new()
	hit.displacement.start = RealmSweep.Point.new(15, 2)
	hit.displacement.finish = RealmSweep.Point.new(12, 2)
	return hit
