extends GutTest

const WEAPON := &"W01"
const OWNER := &"alice"
const ELITE := &"razorfang"


func test_three_sources_qualify_inclusively_once_even_if_third_is_lethal() -> void:
	var tracker := UnifiedOffensive.new(OWNER, WEAPON)
	var owner := _vitals()
	var target := _vitals()
	assert_eq(_observe(tracker, WEAPON, 0, 10, owner, target), {})
	assert_eq(_observe(tracker, SketchFamiliar.FAMILY, 3, 12, owner, target), {})
	var final := _hit(SpectralLance.FAMILY, 6, 52)
	final.eliminated = true
	var fact := tracker.observe(final, CombatInstant.at_tick(52), owner, target)
	assert_eq(fact.get("discovery"), CombatConvergence.ID)
	assert_eq(fact.get("owner"), OWNER)
	assert_eq(fact.get("target"), ELITE)
	assert_eq(fact.get("sources"), [[SketchFamiliar.FAMILY, 3, 12, 12],
		[SpectralLance.FAMILY, 6, 52, 52], [WEAPON, 0, 10, 10]])
	assert_eq(_observe(tracker, StarterCombatRules.SIPHON, 1, 53, owner, target), {})


func test_slots_copies_teammates_and_expired_contacts_supply_no_third_family() -> void:
	var tracker := UnifiedOffensive.new(OWNER, WEAPON)
	var owner := _vitals()
	var target := _vitals()
	assert_eq(_observe(tracker, WEAPON, 0, 10, owner, target), {})
	assert_eq(_observe(tracker, RunicMines.FAMILY, 4, 20, owner, target), {})
	assert_eq(_observe(tracker, RunicMines.FAMILY, 5, 38, owner, target), {})
	var copy := _hit(SpectralLance.FAMILY, 6, 39)
	copy.parent = 1
	assert_eq(tracker.observe(copy, CombatInstant.at_tick(39), owner, target), {})
	var teammate := _hit(SketchFamiliar.FAMILY, 3, 41)
	teammate.source = &"bob"
	teammate.origin.owner = &"bob"
	assert_eq(tracker.observe(teammate, CombatInstant.at_tick(41), owner, target), {})
	assert_eq(_observe(tracker, SpectralLance.FAMILY, 6, 53, owner, target), {})
	var fact := _observe(tracker, WEAPON, 0, 54, owner, target)
	assert_eq(fact.get("sources"), [[RunicMines.FAMILY, 5, 38, 38],
		[SpectralLance.FAMILY, 6, 53, 53], [WEAPON, 0, 54, 54]])


func test_a_new_life_or_visit_requires_three_fresh_contacts() -> void:
	for change: String in ["target life", "target visit", "owner visit"]:
		var tracker := UnifiedOffensive.new(OWNER, WEAPON)
		var owner := _vitals()
		var target := _vitals()
		assert_eq(_observe(tracker, WEAPON, 0, 10, owner, target), {})
		assert_eq(_observe(tracker, SketchFamiliar.FAMILY, 3, 11, owner, target), {})
		match change:
			"target life": target.life += 1
			"target visit": target.realm_visit += 1
			"owner visit": owner.realm_visit += 1
		assert_eq(_observe(tracker, SpectralLance.FAMILY, 6, 12, owner, target), {}, change)
		assert_eq(_observe(tracker, WEAPON, 0, 13, owner, target), {}, change)
		assert_eq(_observe(tracker, SketchFamiliar.FAMILY, 3, 13, owner, target).get("target_life"), target.life, change)


static func _observe(tracker: UnifiedOffensive, family: StringName, slot: int, tick: int,
		owner: CombatKernel.ActorVitals, target: CombatKernel.ActorVitals) -> Dictionary:
	var hit := _hit(family, slot, tick)
	hit.source_life = owner.life
	hit.target_life = target.life
	return tracker.observe(hit, CombatInstant.at_tick(tick), owner, target)


static func _hit(family: StringName, slot: int, tick: int) -> CombatKernel.Hit:
	var hit := CombatKernel.Hit.new()
	hit.family = family
	hit.source = OWNER
	hit.source_life = 1
	hit.target = ELITE
	hit.target_life = 1
	hit.accepted = true
	hit.hostile = true
	hit.origin = CombatOrigin.new()
	hit.origin.owner = OWNER
	hit.origin.owner_life = 1
	hit.origin.source_slot = slot
	hit.origin.activation = tick
	hit.origin.committed_at = CombatInstant.at_tick(tick)
	var component := CombatKernel.ComponentReceipt.new()
	component.hostile_hp_removed = Quantity.from_count(1)
	hit.components = [component]
	return hit


static func _vitals() -> CombatKernel.ActorVitals:
	var vitals := CombatKernel.ActorVitals.new()
	vitals.realm = WorldTopology.OVERWORLD
	vitals.life = 1
	vitals.realm_visit = 1
	return vitals
