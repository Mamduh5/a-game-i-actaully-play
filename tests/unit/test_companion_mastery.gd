extends GutTest

const OWNER := &"player"


func test_companion_mastery_requires_distinct_opponents_eliminated_by_distinct_paid_volleys() -> void:
	var mastery := CompanionMastery.new(OWNER)
	assert_true(mastery.observe(_finisher(&"first", 1), CombatInstant.at_tick(4)).is_empty())
	var twin := _finisher(&"second", 1)
	twin.origin.delivery_part = 2
	assert_true(mastery.observe(twin, CombatInstant.at_tick(5)).is_empty())
	var reanimated := _finisher(&"first", 61)
	reanimated.target_life = 2
	assert_true(mastery.observe(reanimated, CombatInstant.at_tick(65)).is_empty())
	assert_true(mastery.observe(_finisher(&"second", 61), CombatInstant.at_tick(68)).is_empty())
	var fact := mastery.observe(_finisher(&"third", 121), CombatInstant.at_tick(129))
	assert_eq(fact.get("discovery"), &"H06")
	assert_eq(fact.get("owner"), OWNER)
	assert_eq(fact.get("source"), SketchFamiliar.FAMILY)
	var finishers: Array = fact.get("finishers", [])
	assert_eq(finishers.map(func(hit: Dictionary) -> int: return hit.activation), [1, 61, 121])
	assert_eq(finishers.map(func(hit: Dictionary) -> StringName: return hit.target), [&"first", &"second", &"third"])
	assert_true(mastery.observe(_finisher(&"later", 181), CombatInstant.at_tick(185)).is_empty())


func test_forged_source_slots_nondamaging_and_nonlethal_hits_cannot_advance_mastery() -> void:
	var mastery := CompanionMastery.new(OWNER)
	var sample := _finisher(&"refused", 1)
	sample.origin.source_slot = 8
	assert_true(mastery.observe(sample, CombatInstant.at_tick(5)).is_empty())
	sample.origin.source_slot = SketchFamiliar.SLOT
	sample.origin.owner = &"guest"
	assert_true(mastery.observe(sample, CombatInstant.at_tick(5)).is_empty())
	sample.origin.owner = OWNER
	sample.parent = 1
	assert_true(mastery.observe(sample, CombatInstant.at_tick(5)).is_empty())
	sample.parent = 0
	sample.eliminated = false
	assert_true(mastery.observe(sample, CombatInstant.at_tick(5)).is_empty())
	sample.eliminated = true
	sample.components[0].hostile_hp_removed = Quantity.from_count(0)
	assert_true(mastery.observe(sample, CombatInstant.at_tick(5)).is_empty())
	for i: int in 3:
		var due := 10 + i * 60
		var hit := _finisher(StringName("target/%d" % i), due - 3)
		assert_eq(mastery.observe(hit, CombatInstant.at_tick(due)).is_empty(), i < 2)


func _finisher(target: StringName, activation: int) -> CombatKernel.Hit:
	var hit := CombatKernel.Hit.new()
	hit.source = OWNER
	hit.source_life = 1
	hit.target = target
	hit.target_life = 1
	hit.family = SketchFamiliar.FAMILY
	hit.hostile = true
	hit.accepted = true
	hit.eliminated = true
	hit.origin = CombatOrigin.new()
	hit.origin.owner = OWNER
	hit.origin.provenance = CombatOrigin.Provenance.SEAT
	hit.origin.source_slot = SketchFamiliar.SLOT
	hit.origin.activation = activation
	hit.origin.committed_at = CombatInstant.at_tick(activation)
	var component := CombatKernel.ComponentReceipt.new()
	component.hostile_hp_removed = Quantity.from_count(1)
	hit.components = [component]
	return hit
