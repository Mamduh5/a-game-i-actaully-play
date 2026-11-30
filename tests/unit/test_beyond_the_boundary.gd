extends GutTest


func test_partial_attacks_remain_distinct_within_one_closed_instant() -> void:
	var area := BeyondTheBoundary.new()
	var due := CombatInstant.at_tick(25)
	var first := _hit(&"first")
	assert_true(area.observe(first, due).is_empty())
	var repeated := _hit(&"first")
	repeated.origin.delivery_part = 2
	repeated.shape = 3
	repeated.target_life = 2
	assert_true(area.observe(repeated, due).is_empty())
	assert_true(area.observe(_hit(&"second"), due).is_empty())
	for change: String in ["activation", "partner", "life", "family"]:
		var other := _hit(&"third")
		match change:
			"activation": other.origin.activation = 2
			"partner":
				other.source = &"guest"
				other.origin.owner = other.source
			"life": other.source_life = 2
			"family": other.family = &"W03"
		assert_true(area.observe(other, due).is_empty(), change)
	var third := _hit(&"third")
	third.origin.delivery_part = 3
	var fact := area.observe(third, due)
	assert_eq(fact.get("discovery"), &"P15")
	assert_eq(fact.get("targets"), {&"first": 1, &"second": 1, &"third": 1})
	assert_true(area.observe(_hit(&"fourth"), due).is_empty())
	assert_true(BeyondTheBoundary.new().observe(_hit(&"third"), due).is_empty())


func test_only_paid_original_starter_area_hits_count_including_absorbed_damage() -> void:
	var area := BeyondTheBoundary.new()
	var due := CombatInstant.at_tick(25)
	assert_true(area.observe(_hit(&"first"), due).is_empty())
	assert_true(area.observe(_hit(&"second"), due).is_empty())
	for change: String in ["copy", "reaction", "stage", "source", "spawn", "bow", "prevented", "aid", "future", "unpaid"]:
		var hit := _hit(&"third")
		match change:
			"copy": hit.origin.source_slot = 8
			"reaction": hit.parent = 1
			"stage": hit.stage = CombatAction.Stage.SHOCKWAVE
			"source": hit.source = &"companion"
			"spawn": hit.origin.provenance = CombatOrigin.Provenance.SPAWN
			"bow": hit.family = &"W02"
			"prevented": hit.accepted = false
			"aid": hit.hostile = false
			"future": hit.origin.committed_at = CombatInstant.at_tick(26)
			"unpaid": hit.components[0].hostile_hp_removed = Quantity.from_count(0)
		assert_true(area.observe(hit, due).is_empty(), change)
	var paid := _hit(&"third")
	paid.components[0].hostile_hp_removed = Quantity.from_count(0)
	var layer := CombatKernel.LayerReceipt.new()
	layer.absorbed = Quantity.from_count(1)
	paid.components[0].barriers.append(layer)
	assert_eq(area.observe(paid, due).get("owner"), &"host")


static func _hit(target: StringName) -> CombatKernel.Hit:
	var hit := CombatKernel.Hit.new()
	hit.family = &"W01"
	hit.target = target
	hit.source = &"host"
	hit.source_life = 1
	hit.target_life = 1
	hit.hostile = true
	hit.accepted = true
	hit.origin = CombatOrigin.new()
	hit.origin.owner = hit.source
	hit.origin.activation = 1
	hit.origin.committed_at = CombatInstant.at_tick(1)
	var component := CombatKernel.ComponentReceipt.new()
	component.hostile_hp_removed = Quantity.from_count(1)
	hit.components.append(component)
	return hit
