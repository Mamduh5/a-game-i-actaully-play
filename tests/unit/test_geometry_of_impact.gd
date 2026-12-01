extends GutTest

const Harness := preload("res://tests/unit/test_starter_combat.gd")
const Arena := Harness.Arena
const HERO := Harness.HERO


func test_sword_and_bow_force_produce_two_certified_solid_impacts() -> void:
	for weapon: StringName in [&"W01", &"W02"]:
		var arena := Arena.new(weapon, &"H01", false, &"R03")
		assert_true(arena.kernel.bind_impact_discovery(HERO, Harness.HOSTILE))
		for index: int in 2:
			var y := 125.0 * index
			var target := &"first" if index == 0 else &"second"
			assert_true(arena.add(target, 58, y, 100, Harness.HOSTILE, index == 0))
			var wall := RealmOutline.Edge.new()
			wall.first = RealmSweep.Point.new(69, y - 12)
			wall.last = RealmSweep.Point.new(69, y + 12)
			assert_true(arena.geometry.add_segment(StringName("stop-%d" % index), 0, wall, Harness.BLOCKER, true))
		var mastery := GeometryOfImpact.new(HERO, weapon)
		var witnesses: Array[Dictionary] = []
		for tick: int in range(1, 107):
			if tick == 81:
				arena.candidates[0].known = false
				arena.candidates[1].known = true
				assert_true(arena.move(HERO, 0, 125))
			if tick in [1, 81]:
				assert_eq(arena.attack(tick), Harness.Committed, String(weapon))
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				var fact := mastery.observe(hit, CombatInstant.at_tick(tick))
				if not fact.is_empty():
					witnesses.append(fact)
		assert_eq(witnesses.size(), 1, String(weapon))
		if witnesses.size() != 1:
			continue
		var first: Dictionary = witnesses[0].first
		var second: Dictionary = witnesses[0].second
		assert_eq([first.target, first.activation, first.solid], [&"first", 1, &"stop-0"])
		assert_eq([second.target, second.activation, second.solid], [&"second", 81, &"stop-1"])
		assert_almost_eq(first.approach, 8.0, 0.000001)
		assert_almost_eq(second.approach, 8.0, 0.000001)


func test_staff_force_counts_two_off_center_targets_and_leaves_centers_uncredited() -> void:
	var arena := Arena.new(&"W03", &"H01", false, &"R03")
	assert_true(arena.kernel.bind_impact_discovery(HERO, Harness.HOSTILE))
	var mastery := GeometryOfImpact.new(HERO, &"W03")
	for index: int in 2:
		var y := 125.0 * index
		assert_true(arena.add(StringName("guide-%d" % index), 40, y, 100, Harness.HOSTILE, index == 0))
		assert_true(arena.add(StringName("pushed-%d" % index), 58, y, 100, Harness.HOSTILE, false))
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(69, y - 12)
		wall.last = RealmSweep.Point.new(69, y + 12)
		assert_true(arena.geometry.add_segment(StringName("stop-%d" % index), 0, wall, Harness.BLOCKER, true))
	var fact: Dictionary
	for tick: int in range(1, 107):
		if tick == 81:
			arena.candidates[0].known = false
			arena.candidates[2].known = true
		if tick in [1, 81]:
			assert_eq(arena.attack(tick), Harness.Committed)
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			var result := mastery.observe(hit, CombatInstant.at_tick(tick))
			if not result.is_empty():
				fact = result
	assert_eq(fact.get("discovery"), &"P13")
	if not fact.is_empty():
		assert_eq([fact.first.target, fact.second.target], [&"pushed-0", &"pushed-1"])


func test_geometry_of_impact_excludes_replayed_parts_resting_motion_and_other_source_slots() -> void:
	var mastery := GeometryOfImpact.new(HERO, &"W01")
	var other := GeometryOfImpact.new(&"guest", &"W01")
	var hit := _witness(&"first", 1)
	assert_true(mastery.observe(hit, CombatInstant.at_tick(1)).is_empty())
	assert_true(other.observe(hit, CombatInstant.at_tick(1)).is_empty())
	var duplicate := _witness(&"first", 30)
	duplicate.target_life = 2
	assert_true(mastery.observe(duplicate, CombatInstant.at_tick(30)).is_empty())
	assert_true(mastery.observe(_witness(&"second", 1), CombatInstant.at_tick(30)).is_empty())
	var rejected := _witness(&"second", 31)
	rejected.displacement.stopped_by[0].proof = RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT)
	assert_true(mastery.observe(rejected, CombatInstant.at_tick(31)).is_empty())
	rejected = _witness(&"second", 32)
	rejected.origin.source_slot = 8
	assert_true(mastery.observe(rejected, CombatInstant.at_tick(32)).is_empty())
	rejected = _witness(&"second", 33)
	rejected.displacement.finish = rejected.displacement.start
	assert_true(mastery.observe(rejected, CombatInstant.at_tick(33)).is_empty())
	var genuine := mastery.observe(_witness(&"second", 34), CombatInstant.at_tick(34))
	assert_eq(genuine.get("discovery"), &"P13")
	assert_true(mastery.observe(_witness(&"later", 35), CombatInstant.at_tick(35)).is_empty())


func _witness(target: StringName, activation: int) -> CombatKernel.Hit:
	var hit := CombatKernel.Hit.new()
	hit.family = &"W01"
	hit.hostile = true
	hit.accepted = true
	hit.target = target
	hit.target_life = 1
	hit.source = HERO
	hit.source_life = 1
	hit.origin = CombatOrigin.new()
	hit.origin.owner = HERO
	hit.origin.activation = activation
	hit.origin.committed_at = CombatInstant.at_tick(activation)
	var motion := RealmGeometry.Displacement.new()
	motion.start = RealmSweep.Point.new(16, 0)
	motion.finish = RealmSweep.Point.new(26, 0)
	var stop := RealmGeometry.Contact.new()
	stop.entity = &"wall"
	stop.proof = RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.5, 0.5)
	stop.normal_approach = 20.0
	motion.stopped_by.append(stop)
	hit.displacement = motion
	return hit
