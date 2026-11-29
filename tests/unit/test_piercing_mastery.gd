extends GutTest

const HERO := &"player"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const LANCE := SpectralLance.FAMILY
const ROSTER: CatalogBundle = preload("res://src/catalog/starter_roster.tres")


func test_one_ordinary_issued_lance_earns_piercing_mastery_only_through_clear_contacts() -> void:
	for mode: String in ["aligned", "screened", "off-axis", "unlearned"]:
		var authority := _encounter(mode)
		assert_not_null(authority, mode)
		if authority == null:
			continue
		var targets: Array[StringName] = []
		var decisions: Array[Dictionary] = []
		for tick: int in range(1, 22):
			assert_true(authority.close_tick(), mode)
			assert_eq(authority.fault(), &"", mode)
			var result := authority.closed_result()
			for outcome: Dictionary in result["outcomes"]:
				if outcome.get("family") != LANCE:
					continue
				targets.append(outcome["target"])
				if outcome.has("discovery"):
					var fact: Dictionary = outcome["discovery"]
					assert_eq(fact["second"], [outcome["target"], 1, outcome["at"]])
					assert_eq(result, authority.closed_result())
					decisions.append(fact)
		if mode == "aligned":
			assert_eq(targets, [&"front", &"rear"])
			assert_eq(decisions.size(), 1)
			if decisions.size() == 1:
				var fact := decisions[0]
				assert_eq(fact["discovery"], &"W04")
				assert_eq(fact["owner"], HERO)
				assert_eq(fact["source"], LANCE)
				assert_eq(fact["activation"], 1)
				assert_eq(fact["first"][0], &"front")
				assert_true(int(fact["first"][2]) < int(fact["second"][2]))
		elif mode == "unlearned":
			assert_true(targets.is_empty())
			assert_true(decisions.is_empty())
		else:
			assert_eq(targets, [&"front"], mode)
			assert_true(decisions.is_empty(), mode)


func test_compound_shapes_stale_deliveries_and_distinct_activations_do_not_combine() -> void:
	var tracker := PiercingMastery.new(HERO)
	assert_true(tracker.observe(_hit(1, &"front"), 2).is_empty())
	var another_member := _hit(1, &"front")
	another_member.shape = 2
	another_member.target_life = 2
	another_member.origin.delivery_part = 4
	assert_true(tracker.observe(another_member, 3).is_empty())
	assert_true(tracker.observe(_hit(20, &"rear"), 21).is_empty())
	assert_true(tracker.observe(_hit(1, &"late"), 22).is_empty())
	var another_slot := _hit(20, &"third")
	another_slot.origin.source_slot += 1
	assert_true(tracker.observe(another_slot, 22).is_empty())
	var another_life := _hit(20, &"third")
	another_life.source_life = 2
	assert_true(tracker.observe(another_life, 22).is_empty())
	var shared_flight := _hit(20, &"third")
	shared_flight.origin.delivery_part = 6
	var fact := tracker.observe(shared_flight, 23)
	assert_eq(fact.get("activation"), 20)
	assert_eq(fact.get("first"), [&"rear", 1, 21])
	assert_eq(fact.get("second"), [&"third", 1, 23])
	assert_true(tracker.observe(_hit(20, &"fourth"), 24).is_empty())


func test_rejected_aid_companion_and_reaction_events_leave_the_original_owner_pending() -> void:
	var tracker := PiercingMastery.new(HERO)
	assert_true(tracker.observe(_hit(1, &"front"), 2).is_empty())
	var wrong := _hit(1, &"rear")
	wrong.origin.owner = &"teammate"
	assert_true(tracker.observe(wrong, 3).is_empty())
	wrong.origin.owner = HERO
	wrong.source = &"companion"
	assert_true(tracker.observe(wrong, 3).is_empty())
	wrong.source = HERO
	wrong.hostile = false
	assert_true(tracker.observe(wrong, 3).is_empty())
	wrong.hostile = true
	wrong.accepted = false
	assert_true(tracker.observe(wrong, 3).is_empty())
	wrong.accepted = true
	wrong.parent = 1
	assert_true(tracker.observe(wrong, 3).is_empty())
	assert_eq(tracker.observe(_hit(1, &"rear"), 4).get("owner"), HERO)


static func _hit(activation: int, target: StringName) -> CombatKernel.Hit:
	var hit := CombatKernel.Hit.new()
	hit.source = HERO
	hit.source_life = 1
	hit.family = LANCE
	hit.target = target
	hit.target_life = 1
	hit.accepted = true
	hit.hostile = true
	hit.origin = CombatOrigin.new()
	hit.origin.provenance = CombatOrigin.Provenance.SEAT
	hit.origin.owner = HERO
	hit.origin.activation = activation
	hit.origin.source_slot = 6
	hit.origin.committed_at = CombatInstant.at_tick(activation)
	return hit


static func _encounter(mode: String) -> StarterEncounter:
	var catalog := ROSTER.compile()
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [HERO])
	if floor == null:
		return null
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = LANCE
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), HERO)
	if build.powers == null:
		return null
	if mode != "unlearned":
		for tick: int in range(1, 20):
			var offer := build.powers.read_offer(build.powers.earn(tick))
			if offer != null and offer.options.has(LANCE):
				if build.powers.select(offer.ordinal, LANCE) != RunRewardQueue.Selection.APPLIED:
					return null
				break
		if build.powers.rank(LANCE) != 1:
			return null
	build.start = RealmSweep.Point.new(70, 128)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = &"piercing-mastery-witness"
	setup.authority_id = HERO
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HERO: REALM}
	var authority := StarterEncounter.assemble(setup, HERO, floor, {HERO: build})
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/armored"
	enemy.hp = Quantity.from_count(100)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.sight = 180.0
	enemy.attack_range = 30.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 20
	enemy.recovery_ticks = 80
	var rear_y := 174.0 if mode == "off-axis" else 128.0
	if (authority == null or not authority.place_enemy(&"front", enemy, RealmSweep.Point.new(170, 128))
			or not authority.place_enemy(&"rear", enemy, RealmSweep.Point.new(210, rear_y))):
		return null
	if mode == "screened":
		var screen := RealmOutline.Edge.new()
		screen.first = RealmSweep.Point.new(189, 99)
		screen.last = RealmSweep.Point.new(189, 157)
		if not floor.geometry().add_segment(&"screen", 0, screen, WorldExploration.SEALED_BLOCKER, true):
			return null
	return authority
