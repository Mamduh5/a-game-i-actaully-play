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


func test_recovery_surge_needs_a_fresh_crossing_and_obeys_both_deadlines() -> void:
	for crossing: int in [600, 601]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(FOE, 20, 0, 2000))
		assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
		assert_true(arena.kernel.bind_vital_exchange(HERO, PowerRanks._earn(arena, 5, P07), arena.rules))
		assert_true(arena.swing_from(FOE, HERO, 75, 1))
		assert_eq(arena.settle(1).size(), 1)
		assert_eq(arena.hp(HERO).native_at_scale(0), 25)
		for tick: int in [120, 121]:
			assert_true(arena.swing_from(HERO, FOE, 20, tick))
			var hits := arena.settle(tick)
			assert_eq(hits[0].damage_recovery[0].offered.native_at_scale(0), 10 if tick == 120 else 7)
		assert_eq(arena.hp(HERO).native_at_scale(0), 42)
		assert_true(arena.swing_from(FOE, HERO, 17, crossing))
		assert_eq(arena.settle(crossing).size(), 1)
		assert_true(arena.swing_from(HERO, FOE, 20, crossing + 1))
		var after := arena.settle(crossing + 1)
		assert_eq(after[0].damage_recovery[0].offered.native_at_scale(0), 7 if crossing == 600 else 10)


func test_recovery_surge_crossing_distinguishes_equal_displayed_hp_and_handles_hp_payment() -> void:
	var arena := Arena.new(&"W01")
	var prior := arena.kernel.actor_snapshot(HERO)
	var current := prior.copy()
	var fraction := QuantityFraction.create(Quantity.from_count(1), Quantity.from_count(3))
	prior.hp = QuantityLayerLedger.Pool.new(Quantity.from_count(25), QuantityErrorBounds.new(fraction))
	current.hp = QuantityLayerLedger.Pool.new(Quantity.from_count(25), QuantityErrorBounds.new())
	var group := CombatKernel.Group.new()
	group.receipt = CombatKernel.WaveResult.new()
	group.receipt.due = CombatInstant.at_tick(1)
	group.vital_exchange_ranks[HERO] = 5
	assert_true(CombatKernel.VitalExchangeBinding.observe_loss(group, prior, current))
	assert_eq(current.last_recovery_surge, group.receipt.due)
	assert_true(arena.add(FOE, 20, 0, 100))
	assert_true(arena.kernel.bind_vital_exchange(HERO, PowerRanks._earn(arena, 5, P07), arena.rules))
	var paid := arena.swing_action(HERO, 0, 1)
	paid.hp_cost = Quantity.from_count(75)
	assert_true(arena.admit_swing(paid, FOE, 1))
	assert_eq(arena.settle(1).size(), 1)
	assert_eq(arena.hp(HERO).native_at_scale(0), 25)
	assert_true(arena.swing_from(HERO, FOE, 20, 2))
	assert_eq(arena.settle(2)[0].damage_recovery[0].offered.native_at_scale(0), 10)
	assert_true(arena.swing_from(FOE, HERO, 1000, 3))
	assert_eq(arena.settle(3).size(), 1)
	assert_eq(arena.hp(HERO).sign_value, 0)
	assert_true(arena.kernel.revive_player(HERO, 1, CombatInstant.at_tick(4), Quantity.from_count(25, 2), 1))
	assert_null(arena.kernel.actor_snapshot(HERO).last_recovery_surge)
	assert_true(arena.swing_from(HERO, FOE, 20, 5))
	assert_eq(arena.settle(5)[0].damage_recovery[0].offered.native_at_scale(0), 7)


func test_survival_instinct_uses_owner_hp_after_independent_recovery_and_ignores_barriers() -> void:
	for rank: int in [3, 4]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(FOE, 40, 0, 300))
		assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
		assert_true(arena.kernel.bind_vital_exchange(HERO, PowerRanks._earn(arena, rank, P07), arena.rules))
		assert_true(arena.swing_from(FOE, HERO, 62, 1))
		arena.settle(1)
		var ward := CombatAction.BarrierGrant.new()
		ward.id = &"fixture"
		ward.mask = CombatAction.Damage.PHYSICAL
		ward.capacity = Quantity.from_count(100)
		assert_true(arena.swing_from(HERO, FOE, 0, 2, true, ward))
		arena.settle(2)
		# The source cap takes 38 HP to exactly half health for both ranks.
		assert_true(arena.swing_from(HERO, FOE, 100, 3))
		var hits := arena.settle(3)
		assert_eq(hits[0].damage_recovery[0].offered.native_at_scale(0), 12)
		assert_eq(arena.hp(HERO).native_at_scale(0), 50)
		assert_true(arena.swing_from(HERO, FOE, 10, 4))
		hits = arena.settle(4)
		assert_eq(hits[0].damage_recovery[0].restored.native_at_scale(1), 30 if rank == 3 else 35)
		var attack := arena.swing_action(HERO, 20, 5)
		var separate := arena.rules.vital_exchange(1)
		separate.id = &"independent"
		separate.rate = QuantityFraction.from_amount(Quantity.from_count(5, 1))
		attack.damage_recovery = [separate]
		assert_true(arena.admit_swing(attack, FOE, 5))
		hits = arena.settle(5)
		assert_eq(hits[0].damage_recovery.size(), 2)
		assert_eq(hits[0].damage_recovery[0].restored.native_at_scale(0), 10)
		# At 63 or 63.5 HP the missing fraction is 37% or 36.5%.
		assert_eq(hits[0].damage_recovery[1].restored.native_at_scale(2), 522 if rank == 3 else 592)
		assert_eq(arena.layer(&"fixture").pool.amount.native_at_scale(0), 100)


func test_reward_upgrade_during_private_lightning_wave_waits_for_the_next_group() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R02")
	assert_true(arena.add(FOE, 30, 0, 200))
	assert_true(arena.add(&"secondary", 85, 0, 200))
	assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
	var rewards := PowerRanks._earn(arena, 2, P07)
	assert_true(arena.kernel.bind_vital_exchange(HERO, rewards, arena.rules))
	assert_true(arena.swing_from(FOE, HERO, 55, 1))
	arena.settle(1)
	assert_eq(arena.attack(2), StarterCombat.Attempt.COMMITTED)
	var at := CombatInstant.at_tick(2)
	assert_eq(arena.kernel.resolve_next(at, 1).result, CombatKernel.Result.YIELDED)
	assert_eq(arena.hp(HERO).native_at_scale(0), 45)
	for tick: int in range(3, 30):
		if rewards.rank(P07) == 3:
			break
		var offer := rewards.read_offer(rewards.earn(tick))
		rewards.select(offer.ordinal, P07 if offer.options.has(P07) else offer.options.keys()[0])
	assert_eq(rewards.rank(P07), 3)
	var closed := arena.kernel.resolve_next(at)
	assert_eq(closed.result, CombatKernel.Result.CLOSED)
	assert_eq(closed.hits.size(), 2)
	for hit: CombatKernel.Hit in closed.hits:
		var receipt := hit.damage_recovery[0]
		assert_eq(receipt.offered.compare(receipt.eligible_hp_removed.multiply(Quantity.from_count(15, 2))), 0)
	assert_true(arena.swing_from(HERO, FOE, 10, 3))
	var later := arena.settle(3)
	assert_eq(later[0].damage_recovery[0].offered.native_at_scale(0), 3)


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
