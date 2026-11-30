extends GutTest

const SEAT := &"player"


func test_rhythm_counts_distinct_personal_attacks_at_the_inclusive_window_boundary() -> void:
	var rhythm := RelentlessRhythm.new(SEAT, &"W01")
	var landed := _rhythm_hit(&"W01", 1)
	assert_true(rhythm.observe(landed, CombatInstant.at_tick(1)).is_empty())
	landed.target = &"second"
	landed.origin.delivery_part = 2
	assert_true(rhythm.observe(landed, CombatInstant.at_tick(2)).is_empty())
	assert_true(rhythm.observe(_rhythm_hit(&"P02", 30), CombatInstant.at_tick(32)).is_empty())
	assert_true(rhythm.observe(_rhythm_hit(&"P04", 68), CombatInstant.at_tick(70)).is_empty())
	var last := _rhythm_hit(&"W01", 91)
	var fact := rhythm.observe(last, CombatInstant.at_tick(91))
	assert_eq(fact.get("owner"), SEAT)
	assert_eq(fact.get("discovery"), &"W06")
	assert_eq(fact.get("attacks", []).size(), 4)
	assert_true(rhythm.observe(_rhythm_hit(&"P04", 92), CombatInstant.at_tick(92)).is_empty())


func test_rhythm_rejects_late_contacts_reactions_foreign_hits_and_prior_lives() -> void:
	var rhythm := RelentlessRhythm.new(SEAT, &"W01")
	for tick: int in [1, 20, 50]:
		assert_true(rhythm.observe(_rhythm_hit(&"W01", tick), CombatInstant.at_tick(tick)).is_empty())
	var sample := _rhythm_hit(&"W01", 51)
	sample.origin.owner = &"guest"
	assert_true(rhythm.observe(sample, CombatInstant.at_tick(51)).is_empty())
	sample.origin.owner = SEAT
	sample.parent = 1
	assert_true(rhythm.observe(sample, CombatInstant.at_tick(51)).is_empty())
	sample.parent = 0
	sample.family = CombatBurn.FAMILY
	assert_true(rhythm.observe(sample, CombatInstant.at_tick(51)).is_empty())
	sample.family = &"W01"
	sample.components.clear()
	assert_true(rhythm.observe(sample, CombatInstant.at_tick(51)).is_empty())
	var mid := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.5, 0.5)
	assert_true(rhythm.observe(_rhythm_hit(&"W01", 90), CombatInstant.at_contact(91, mid)).is_empty())
	var revived := _rhythm_hit(&"W01", 92)
	revived.source_life = 2
	assert_true(rhythm.observe(revived, CombatInstant.at_tick(92)).is_empty())
	assert_true(rhythm.observe(_rhythm_hit(&"P02", 90), CombatInstant.at_tick(93)).is_empty())
	for tick: int in [94, 95, 96]:
		var hit := _rhythm_hit(&"P04", tick)
		hit.source_life = 2
		assert_eq(rhythm.observe(hit, CombatInstant.at_tick(tick)).is_empty(), tick < 96)


func test_sibling_mines_share_a_commitment_and_absorbed_barrier_counts() -> void:
	var rhythm := RelentlessRhythm.new(SEAT, &"W01")
	for slot: int in [4, 5, 6]:
		var mine := _rhythm_hit(RunicMines.FAMILY, 1)
		mine.origin.source_slot = slot
		assert_true(rhythm.observe(mine, CombatInstant.at_tick(10)).is_empty())
	for tick: int in [20, 30]:
		assert_true(rhythm.observe(_rhythm_hit(&"W01", tick), CombatInstant.at_tick(tick)).is_empty())
	var guarded := _rhythm_hit(&"W01", 40)
	guarded.components[0].hostile_hp_removed = Quantity.from_count(0)
	var layer := CombatKernel.LayerReceipt.new()
	layer.absorbed = Quantity.from_count(0)
	guarded.components[0].barriers.append(layer)
	assert_true(rhythm.observe(guarded, CombatInstant.at_tick(40)).is_empty())
	layer.absorbed = Quantity.from_count(1)
	var fact := rhythm.observe(guarded, CombatInstant.at_tick(40))
	assert_eq(fact.get("discovery"), &"W06")
	assert_eq(fact.get("attacks", []).size(), 4)


func test_spectral_weapon_copy_cannot_complete_a_fourth_direct_commitment() -> void:
	var rhythm := RelentlessRhythm.new(SEAT, &"W01")
	for tick: int in [1, 20, 40]:
		assert_true(rhythm.observe(_rhythm_hit(&"W01", tick), CombatInstant.at_tick(tick)).is_empty())
	var copy := _rhythm_hit(&"W01", 50)
	copy.origin.source_slot = 8
	assert_true(rhythm.observe(copy, CombatInstant.at_tick(50)).is_empty())
	var direct := rhythm.observe(_rhythm_hit(&"W01", 60), CombatInstant.at_tick(60))
	assert_eq(direct.get("discovery"), &"W06")


func test_two_blades_and_repeated_contacts_share_one_paid_revolution() -> void:
	var rhythm := RelentlessRhythm.new(SEAT, &"W01")
	assert_true(rhythm.observe(_rhythm_hit(&"W01", 1), CombatInstant.at_tick(1)).is_empty())
	var orbit := _rhythm_hit(SpinningBlade.ID, 1)
	orbit.origin.source_slot = SpinningBlade.SLOT
	for tick: int in [1, 28, 58]:
		orbit.origin.delivery_part = tick
		orbit.target = StringName("target/%d" % tick)
		assert_true(rhythm.observe(orbit, CombatInstant.at_tick(tick)).is_empty())
	assert_true(rhythm.observe(_rhythm_hit(&"W01", 61), CombatInstant.at_tick(61)).is_empty())
	var next := _rhythm_hit(SpinningBlade.ID, 61)
	next.origin.source_slot = 8
	assert_true(rhythm.observe(next, CombatInstant.at_tick(88)).is_empty())
	next.origin.source_slot = SpinningBlade.SLOT
	var fact := rhythm.observe(next, CombatInstant.at_tick(88))
	assert_eq(fact.get("discovery"), &"W06")
	assert_eq(fact.get("attacks", []).size(), 4)
	for index: int in range(1, 4, 2):
		assert_eq(fact.attacks[index].family, SpinningBlade.ID)
		assert_eq(fact.attacks[index].activation, 1 if index == 1 else 61)


func _rhythm_hit(family: StringName, tick: int) -> CombatKernel.Hit:
	var hit := CombatKernel.Hit.new()
	hit.source = SEAT
	hit.source_life = 1
	hit.target = &"enemy"
	hit.target_life = 1
	hit.family = family
	hit.hostile = true
	hit.accepted = true
	hit.origin = CombatOrigin.new()
	hit.origin.owner = SEAT
	hit.origin.provenance = CombatOrigin.Provenance.SEAT
	hit.origin.activation = tick
	hit.origin.committed_at = CombatInstant.at_tick(tick)
	var part := CombatKernel.ComponentReceipt.new()
	part.hostile_hp_removed = Quantity.from_count(1)
	hit.components = [part]
	return hit
