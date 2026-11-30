extends GutTest

const Arena := preload("res://tests/unit/test_starter_combat.gd").Arena
const FamiliarTest := preload("res://tests/unit/test_sketch_familiar.gd")
const OWNER := &"hero"


func _group(tick: int, life: int = 1) -> CombatKernel.WaveResult:
	var group := CombatKernel.WaveResult.new()
	group.result = CombatKernel.Result.CLOSED
	group.due = CombatInstant.at_tick(tick)
	var hit := CombatKernel.Hit.new()
	hit.accepted = true
	hit.hostile = true
	hit.source = OWNER
	hit.source_life = life
	hit.target = &"creature"
	hit.target_life = 1
	hit.family = &"W01"
	hit.origin = CombatOrigin.new()
	hit.origin.provenance = CombatOrigin.Provenance.SEAT
	hit.origin.owner = OWNER
	var component := CombatKernel.ComponentReceipt.new()
	component.hostile_hp_removed = Quantity.from_count(1)
	hit.components.append(component)
	group.hits.append(hit)
	return group


func test_cap_replaces_oldest_and_each_expiry_is_inclusive() -> void:
	var stock := SharedEssence.new(OWNER, &"W01")
	for tick: int in range(1, 7):
		var group := _group(tick)
		stock.observe(group)
		stock.observe(group)
		assert_eq(stock.bonus_at(tick + 1, 1), 500 * mini(tick, 5))
	assert_eq(stock.bonus_at(182, 1), 2500)
	assert_eq(stock.bonus_at(183, 1), 2000)
	assert_eq(stock.bonus_at(186, 1), 500)
	assert_eq(stock.bonus_at(187, 1), 0)


func test_only_direct_owned_damaging_weapon_hits_supply_the_current_life() -> void:
	var stock := SharedEssence.new(OWNER, &"W01")
	for tick: int in range(1, 8):
		var group := _group(tick)
		var hit := group.hits[0]
		match tick:
			1: hit.source = &"guest"
			2: hit.origin.owner = &"guest"
			3: hit.family = SketchFamiliar.FAMILY
			4: hit.parent = 1
			5: hit.origin.source_slot = 3
			6: hit.hostile = false
			7: hit.components.clear()
		stock.observe(group)
		assert_eq(stock.bonus_at(tick + 1, 1), 0)
	var barrier := _group(8)
	var layer := CombatKernel.LayerReceipt.new()
	layer.absorbed = Quantity.from_count(1)
	barrier.hits[0].components[0].hostile_hp_removed = Quantity.from_count(0)
	barrier.hits[0].components[0].barriers.append(layer)
	stock.observe(barrier)
	assert_eq(stock.bonus_at(9, 1), 500)
	assert_eq(stock.bonus_at(9, 2), 0)
	stock.observe(_group(10, 2))
	stock.observe(_group(11, 1))
	assert_eq(stock.bonus_at(12, 2), 500)
	assert_eq(stock.bonus_at(12, 1), 0)


func test_familiar_keeps_paid_damage_and_combines_rate_without_resetting_recovery() -> void:
	var arena := Arena.new(&"W01", SharedEssence.HERO, false, &"", &"", {SharedEssence.HERO: true})
	assert_false(SharedEssence.HERO in RunPreparation.available(arena.catalog, CatalogEntry.Kind.HERO, {}))
	assert_true(arena.add(&"foe", 75, 0, 200))
	var stock := SharedEssence.new(OWNER, &"W01")
	var upgrades: Dictionary[StringName, int] = {&"automatic_attack_frequency": 2500}
	var rewards := FamiliarTest._earn(arena, 1, SketchFamiliar.FAMILY, upgrades)
	var familiar := SketchFamiliar.create(arena.kernel, arena.geometry, OWNER, rewards, 1, 2, stock)
	var launches: Array[int] = []
	var damage_tenths: Array[int] = []
	for tick: int in range(1, 65):
		assert_true(familiar.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in arena.settle(tick):
			launches.append(hit.origin.activation)
			damage_tenths.append(hit.components[0].hp_removed.native_at_scale(1))
		if tick == 3:
			stock.observe(_group(tick))
	# Two elapsed steps at 1.25, then 45 at 1.30 complete the second volley.
	assert_eq(launches, [1, 48])
	assert_eq(damage_tenths, [80, 84])
