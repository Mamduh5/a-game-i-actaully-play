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
