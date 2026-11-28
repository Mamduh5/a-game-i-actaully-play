extends GutTest

const Arena := preload("res://tests/unit/test_starter_combat.gd").Arena
const PowerRanks := preload("res://tests/unit/test_sketch_familiar.gd")
const HERO := &"hero"
const FOE := &"foe"
const P07 := &"P07"


func test_vital_exchange_posts_capped_actual_damage_recovery_to_missing_hp() -> void:
	for rank: int in [1, 2]:
		for control: String in ["barrier", "lethal", "overkill", "cap", "one-missing"]:
			var arena := Arena.new(&"W01")
			var maximum := 200 if control == "cap" else 20
			var injury := 1 if control == "one-missing" else 40
			assert_true(arena.add(FOE, 20, 0, maximum))
			assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
			var rewards := PowerRanks._earn(arena, rank, P07)
			assert_eq(rewards.rank(P07), rank)
			assert_true(arena.kernel.bind_vital_exchange(HERO, rewards, arena.rules))
			var ward: CombatAction.BarrierGrant
			if control == "barrier":
				ward = CombatAction.BarrierGrant.new()
				ward.id = &"witness"
				ward.mask = CombatAction.Damage.PHYSICAL
				ward.capacity = Quantity.from_count(30)
			assert_true(arena.swing_from(FOE, HERO, injury, 1, true, ward))
			assert_eq(arena.settle(1).size(), 1)
			var amount := 200 if control in ["cap", "overkill"] else 20
			assert_true(arena.swing_from(HERO, FOE, amount, 2))
			var hits := arena.settle(2)
			assert_eq(hits.size(), 1)
			if hits.size() != 1:
				continue
			var recoveries := hits[0].damage_recovery
			var base_offer := 2 if rank == 1 else 3
			var offered := 12 if control == "cap" else base_offer
			var restoration := 1 if control == "one-missing" else offered
			if control == "barrier":
				assert_true(recoveries.is_empty())
				assert_eq(arena.hp(HERO).native_at_scale(0), 60)
				assert_eq(arena.hp(FOE).native_at_scale(0), 20)
				continue
			assert_eq(recoveries.size(), 1)
			if recoveries.size() != 1:
				continue
			var receipt: CombatKernel.RecoveryReceipt = recoveries[0]
			assert_eq(receipt.id, P07)
			assert_eq(receipt.recipient, HERO)
			assert_eq(receipt.eligible_hp_removed.native_at_scale(0), maximum)
			assert_eq(receipt.offered.native_at_scale(0), offered)
			assert_eq(receipt.restored.native_at_scale(0), restoration)
			assert_eq(receipt.discarded.native_at_scale(0), offered - restoration)
			assert_eq(arena.hp(HERO).native_at_scale(0), 100 - injury + restoration)


func test_vital_exchange_credits_the_original_living_seat_and_preserves_recovery_sources() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 40, 0, 200))
	assert_true(arena.add(&"companion", 0, 15, 50, 4, false, HERO))
	assert_true(arena.add(&"partner", 0, -15, 100, 4))
	assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
	assert_true(arena.kernel.bind_vital_exchange(HERO, PowerRanks._earn(arena, 1, P07), arena.rules))
	assert_true(arena.swing_from(FOE, HERO, 40, 1))
	arena.settle(1)
	var action := arena.swing_action(&"companion", 20, 2)
	var existing := arena.rules.vital_exchange(1)
	existing.id = &"independent"
	existing.rate = QuantityFraction.from_amount(Quantity.from_count(25, 2))
	action.damage_recovery = [existing]
	assert_true(arena.admit_swing(action, FOE, 2))
	var hits := arena.settle(2)
	assert_eq(hits.size(), 1)
	if hits.size() == 1:
		var credited: Array[StringName] = []
		for receipt: CombatKernel.RecoveryReceipt in hits[0].damage_recovery:
			credited.append(receipt.id)
			assert_eq(receipt.recipient, HERO)
		assert_eq(credited, [&"independent", P07])
	assert_eq(arena.hp(HERO).native_at_scale(0), 67)
	assert_eq(arena.hp(&"companion").native_at_scale(0), 50)
	assert_true(arena.swing_from(&"partner", FOE, 20, 3))
	assert_true(arena.swing_from(HERO, FOE, 20, 3, false))
	for hit: CombatKernel.Hit in arena.settle(3):
		assert_true(hit.damage_recovery.is_empty())
	assert_eq(arena.hp(HERO).native_at_scale(0), 67)
	assert_true(arena.swing_from(FOE, HERO, 200, 4))
	assert_true(arena.swing_from(&"companion", FOE, 20, 4))
	for hit: CombatKernel.Hit in arena.settle(4):
		assert_true(hit.damage_recovery.is_empty())
	assert_eq(arena.hp(HERO).native_at_scale(0), 0)
