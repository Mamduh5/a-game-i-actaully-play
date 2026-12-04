extends GutTest

const Harness := preload("res://tests/unit/test_starter_combat.gd")
const Arena := Harness.Arena
const HERO := Harness.HERO
const ID := MomentumCharge.ID


func test_partial_charge_only_decays_on_idle_steps_after_grace_and_full_charge_stays() -> void:
	var arena := Arena.new(&"W01")
	_equip(arena, 1)
	var start := RealmSweep.Point.new(0, 0)
	var end := RealmSweep.Point.new(30, 0)
	assert_true(arena.combat.record_ground_step(1, start, end))
	assert_true(arena.combat.record_ground_step(31, end, end))
	assert_eq(arena.combat.momentum_meter(31).radius, 0.5)
	assert_true(arena.combat.record_ground_step(32, end, end))
	assert_eq(arena.combat.momentum_meter(32).radius, 29.5 / 60.0)
	assert_true(arena.combat.record_ground_step(33, null, null))
	assert_eq(arena.combat.momentum_meter(33).radius, 29.0 / 60.0)
	assert_true(arena.combat.record_ground_step(34, start, RealmSweep.Point.new(31, 0)))
	assert_eq(arena.combat.momentum_meter(34).radius, 1.0)
	assert_false(arena.combat.record_ground_step(34, start, end))
	assert_true(arena.combat.record_ground_step(150, end, end))
	assert_eq(arena.combat.momentum_meter(150).radius, 1.0)


func test_a_refused_payment_keeps_charge_and_one_wave_freezes_paid_magic_for_each_life() -> void:
	for rank: int in [1, 2]:
		var arena := Arena.new(&"W01")
		var rewards := _equip(arena, rank)
		var distance := 60.0 if rank == 1 else 48.0
		assert_true(arena.combat.record_ground_step(1, RealmSweep.Point.new(0, 0), RealmSweep.Point.new(distance, 0)))
		assert_eq(arena.attack(1), StarterCombat.Attempt.NO_TARGET)
		assert_eq(arena.combat.momentum_meter(1).radius, 1.0)
		assert_true(arena.combat.advance(1))
		arena.settle(1)
		assert_true(arena.add(&"first", 50, 0, 100))
		assert_true(arena.add(&"second", 88, 0, 100, Harness.HOSTILE, false))
		assert_true(arena.geometry.add_circle(&"first", 1, RealmSweep.Point.new(52, 0), 3.0, Harness.HOSTILE))
		assert_eq(arena.attack(2, {Harness.MANA: Quantity.from_count(100)}), StarterCombat.Attempt.REJECTED)
		assert_eq(arena.combat.momentum_meter(2).radius, 1.0)
		assert_eq(arena.attack(2), Harness.Committed)
		assert_null(arena.combat.momentum_meter(2))
		_learn(rewards, 2)
		var reached: Array[StringName] = []
		for tick: int in range(2, 65):
			if tick == 62:
				assert_eq(arena.attack(tick), Harness.Committed)
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family != ID:
					continue
				reached.append(hit.target)
				assert_eq(hit.origin.owner, HERO)
				assert_eq(hit.origin.source_slot, MomentumCharge.SLOT)
				assert_eq(hit.origin.activation, 2)
				assert_eq(hit.components[0].hp_removed.native_at_scale(0), 18 if rank == 1 else 22)
				assert_eq(hit.components[0].kind, CombatAction.Damage.MAGICAL)
				assert_null(hit.displacement)
		assert_eq(reached, [&"first", &"second"])


func test_a_paid_miss_spends_charge_and_a_wall_wins_the_shockwave_contact_tie() -> void:
	var arena := Arena.new(&"W01")
	_equip(arena, 1)
	assert_true(arena.wall(40, -20, 20))
	assert_true(arena.add(&"tied", 43, 0, 100))
	assert_true(arena.combat.record_ground_step(1, RealmSweep.Point.new(0, 0), RealmSweep.Point.new(60, 0)))
	assert_eq(arena.attack(1), Harness.Committed)
	assert_null(arena.combat.momentum_meter(1))
	for tick: int in range(1, 10):
		assert_true(arena.combat.advance(tick))
		assert_true(arena.settle(tick).is_empty())
	assert_eq(arena.hp(&"tied").native_at_scale(0), 100)
	assert_null(arena.combat.momentum_meter(9))


func test_full_charge_keeps_one_bounded_reserve_through_refusal_and_paid_release() -> void:
	for rank: int in [2, 3, 4]:
		var arena := Arena.new(&"W01")
		_equip(arena, rank)
		var start := RealmSweep.Point.new(0, 0)
		var cap := 42.0 if rank == 4 else 48.0
		assert_true(arena.combat.record_ground_step(1, start, RealmSweep.Point.new(cap, 0)))
		assert_eq(arena.combat.momentum_meter(1).radius, 1.0)
		assert_true(arena.combat.record_ground_step(2, null, null))
		assert_true(arena.combat.record_ground_step(3, start, RealmSweep.Point.new(100, 0)))
		assert_true(arena.add(&"foe", 40, 0, 100))
		assert_eq(arena.attack(3, {Harness.MANA: Quantity.from_count(100)}), StarterCombat.Attempt.REJECTED)
		assert_eq(arena.combat.momentum_meter(3).radius, 1.0)
		assert_eq(arena.attack(3), Harness.Committed)
		if rank == 2:
			assert_null(arena.combat.momentum_meter(3))
		else:
			assert_almost_eq(arena.combat.momentum_meter(3).radius, 18.0 / cap, 0.000001)
			assert_true(arena.combat.record_ground_step(33, null, null))
			assert_almost_eq(arena.combat.momentum_meter(33).radius, 18.0 / cap, 0.000001)
			assert_true(arena.combat.record_ground_step(34, null, null))
			assert_almost_eq(arena.combat.momentum_meter(34).radius, 17.5 / cap, 0.000001)


func test_flow_awards_one_window_per_damaging_release_and_retires_on_replacement_life() -> void:
	var arena := Arena.new(&"W01")
	_equip(arena, 5)
	assert_true(arena.add(&"first", 42, 0, 500))
	assert_true(arena.add(&"second", 99, 0, 500, Harness.HOSTILE, false))
	var first_hit := 0
	var later_hit := 0
	var total := 0
	for tick: int in range(1, 71):
		if tick in [1, 61]:
			assert_true(arena.combat.record_ground_step(tick, RealmSweep.Point.new(0, 0), RealmSweep.Point.new(42, 0)))
			assert_eq(arena.attack(tick), Harness.Committed)
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family != ID:
				continue
			assert_eq(hit.components[0].hp_removed.native_at_scale(0), 26)
			total += 1
			if first_hit == 0:
				first_hit = arena.combat._last_observed_group.tick
			if hit.origin.activation == 61 and later_hit == 0:
				later_hit = arena.combat._last_observed_group.tick
		if total == 2:
			assert_almost_eq(arena.combat.movement_multiplier(tick + 1), 1.10, 0.000001)
	assert_eq(total, 4)
	assert_true(first_hit > 0 and later_hit > first_hit)
	assert_almost_eq(arena.combat.movement_multiplier(71), 1.20, 0.000001)
	arena.combat.enter_arena(RealmGeometry.new(RunSetup.FINAL_REALM))
	assert_almost_eq(arena.combat.movement_multiplier(71), 1.20, 0.000001)
	assert_almost_eq(arena.combat.movement_multiplier(first_hit + 120), 1.20, 0.000001)
	assert_almost_eq(arena.combat.movement_multiplier(first_hit + 121), 1.10, 0.000001)
	assert_eq(arena.combat.movement_multiplier(later_hit + 121), 1.0)
	assert_true(arena.swing_from(&"first", HERO, 1000, 71))
	arena.settle(71)
	assert_eq(arena.combat.movement_multiplier(72), 1.0)
	assert_true(arena.kernel.revive_player(HERO, 1, CombatInstant.at_tick(72), Quantity.from_count(1), 1))
	assert_eq(arena.combat.movement_multiplier(73), 1.0)


func test_flow_uses_launch_rank_and_requires_a_paid_hostile_debit() -> void:
	for rank: int in [4, 5]:
		var arena := Arena.new(&"W01")
		var rewards := _equip(arena, rank)
		assert_true(arena.add(&"target", 50, 0, 100))
		if rank == 5:
			assert_true(arena.wall(40, -20, 20))
		assert_true(arena.combat.record_ground_step(1, RealmSweep.Point.new(0, 0), RealmSweep.Point.new(42, 0)))
		assert_eq(arena.attack(1), Harness.Committed)
		_learn(rewards, 5)
		var wave_debits := 0
		for tick: int in range(1, 11):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family == ID and hit.dealt_hostile_damage():
					wave_debits += 1
		assert_eq(wave_debits, 1 if rank == 4 else 0)
		assert_eq(arena.combat.movement_multiplier(11), 1.0)


func _equip(arena: Arena, rank: int) -> RunRewardQueue:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = ID
	assert_null(RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {}))
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {ID: true})
	var rewards := RunRewardQueue.begin(prep, RunRandom.new(17), HERO)
	_learn(rewards, rank)
	arena.combat = StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
		HERO, Harness.HOSTILE, Harness.HOSTILE, Harness.BLOCKER, rewards)
	return rewards


func _learn(rewards: RunRewardQueue, rank: int) -> void:
	for step: int in range(20):
		if rewards.rank(ID) == rank:
			break
		var offer := rewards.read_offer(rewards.earn(step))
		if offer.options.has(ID):
			assert_eq(rewards.select(offer.ordinal, ID), RunRewardQueue.Selection.APPLIED)
	assert_eq(rewards.rank(ID), rank)
