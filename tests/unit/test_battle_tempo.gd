extends GutTest

const Arena := preload("res://tests/unit/test_starter_combat.gd").Arena
const Ranks := preload("res://tests/unit/test_sketch_familiar.gd")


func test_personal_pool_requires_an_actual_direct_contact_and_expires_after_90_steps() -> void:
	var pool := BattleTempo.new()
	var hit := CombatKernel.Hit.new()
	hit.source = &"hero"
	hit.source_life = 1
	hit.origin = CombatOrigin.new()
	hit.origin.owner = &"hero"
	hit.origin.provenance = CombatOrigin.Provenance.SEAT
	hit.family = &"P02"
	hit.accepted = true
	hit.hostile = true
	var part := CombatKernel.ComponentReceipt.new()
	part.hostile_hp_removed = Quantity.from_count(0)
	hit.components = [part]
	pool.observe(hit, &"hero", &"W01", 1, 1)
	assert_eq(pool.bonus(2, 1, 1), 0)
	var barrier := CombatKernel.LayerReceipt.new()
	barrier.absorbed = Quantity.from_count(1)
	part.barriers = [barrier]
	pool.observe(hit, &"guest", &"W01", 1, 1)
	hit.parent = 1
	pool.observe(hit, &"hero", &"W01", 1, 1)
	hit.parent = 0
	hit.family = &"R01.bleed"
	pool.observe(hit, &"hero", &"W01", 1, 1)
	assert_eq(pool.bonus(2, 1, 1), 0)
	hit.family = &"W01"
	for tick: int in range(2, 8):
		pool.observe(hit, &"hero", &"W01", 1, tick)
		pool.observe(hit, &"hero", &"W01", 1, tick)
		assert_eq(pool.bonus(tick + 1, 1, 1), mini(tick - 1, 4) * 500)
	assert_eq(pool.bonus(97, 1, 2), 3000)
	assert_eq(pool.bonus(98, 1, 2), 0)
	assert_eq(pool.bonus(10, 2, 2), 0)
	pool.observe(hit, &"hero", &"W01", 1, 98)
	assert_eq(pool.bonus(99, 1, 1), 500)


func test_unbroken_rhythm_decays_at_exact_steps_and_a_hit_refreshes_only_remaining_beats() -> void:
	var pool := BattleTempo.new()
	var hit := _weapon_contact()
	for tick: int in range(1, 5):
		pool.observe(hit, &"hero", &"W01", 1, tick, 3)
	assert_eq(pool.bonus(94, 1, 3), 3000)
	assert_eq(pool.bonus(95, 1, 3), 2250)
	assert_eq(pool.bonus(124, 1, 3), 2250)
	assert_eq(pool.bonus(125, 1, 3), 1500)
	pool.observe(hit, &"hero", &"W01", 1, 125, 3)
	pool.observe(hit, &"hero", &"W01", 1, 125, 3)
	assert_eq(pool.bonus(126, 1, 3), 2250)
	assert_eq(pool.bonus(215, 1, 4), 3000)
	assert_eq(pool.bonus(216, 1, 4), 2000)
	assert_eq(pool.bonus(246, 1, 4), 1000)
	assert_eq(pool.bonus(276, 1, 4), 0)


func test_lingering_essence_only_extends_the_window_earned_by_the_qualifying_hit() -> void:
	var hit := _weapon_contact()
	for rank: int in [0, 1, 2]:
		var pool := BattleTempo.new()
		for tick: int in range(1, 5):
			pool.observe(hit, &"hero", &"W01", 1, tick, 3, rank)
		var deadline: int = 4 + [90, 112, 135][rank]
		assert_eq(pool.bonus(deadline, 1, 3), 3000)
		assert_eq(pool.bonus(deadline + 1, 1, 3), 2250)
		assert_eq(pool.bonus(deadline + 30, 1, 3), 2250)
		assert_eq(pool.bonus(deadline + 31, 1, 3), 1500)
		assert_eq(pool.bonus(deadline, 2, 3), 0)
		pool.observe(hit, &"hero", &"W01", 1, deadline + 31, 3, 2)
		pool.observe(hit, &"hero", &"W01", 1, deadline + 31, 3, 0)
		assert_eq(pool.bonus(deadline + 31 + 135, 1, 3), 2250)
		assert_eq(pool.bonus(deadline + 31 + 136, 1, 3), 1500)
	var early := BattleTempo.new()
	early.observe(hit, &"hero", &"W01", 1, 2, 1, 1)
	assert_eq(early.bonus(114, 1, 1), 500)
	assert_eq(early.bonus(115, 1, 1), 0)


func test_learning_unbroken_rhythm_extends_a_live_pool_and_leaves_expired_beats_retired() -> void:
	var live := BattleTempo.new()
	var expired := BattleTempo.new()
	var hit := _weapon_contact()
	for pool: BattleTempo in [live, expired]:
		pool.observe(hit, &"hero", &"W01", 1, 1, 2)
		pool.observe(hit, &"hero", &"W01", 1, 2, 2)
	assert_eq(live.bonus(92, 1, 3), 1500)
	assert_eq(live.bonus(93, 1, 3), 750)
	assert_eq(expired.bonus(92, 1, 2), 1500)
	assert_eq(expired.bonus(93, 1, 3), 0)
	expired.observe(hit, &"hero", &"W01", 1, 93, 3)
	assert_eq(expired.bonus(94, 1, 4), 1000)
	assert_eq(live.bonus(94, 2, 4), 0)
	hit.source_life = 2
	live.observe(hit, &"hero", &"W01", 2, 94, 4)
	assert_eq(live.bonus(95, 2, 4), 1000)


func test_peak_damage_requires_four_beats_on_the_current_life_and_rank_five() -> void:
	var pool := BattleTempo.new()
	var hit := _weapon_contact()
	for tick: int in range(1, 5):
		assert_null(BattleTempo.peak_damage(pool.bonus(tick, 1, 5), 5))
		pool.observe(hit, &"hero", &"W01", 1, tick, 5)
	assert_null(BattleTempo.peak_damage(pool.bonus(5, 1, 4), 4))
	assert_null(BattleTempo.peak_damage(pool.bonus(5, 2, 5), 5))
	assert_eq(BattleTempo.peak_damage(pool.bonus(5, 1, 5), 5).native_at_scale(4), 2000)
	assert_eq(BattleTempo.peak_damage(pool.bonus(94, 1, 5), 5).native_at_scale(4), 2000)
	assert_null(BattleTempo.peak_damage(pool.bonus(95, 1, 5), 5))
	pool.observe(hit, &"hero", &"W01", 1, 95, 5)
	assert_eq(BattleTempo.peak_damage(pool.bonus(96, 1, 5), 5).native_at_scale(4), 2000)


func test_peak_damage_can_be_committed_at_the_extended_retention_boundary() -> void:
	var pool := BattleTempo.new()
	var hit := _weapon_contact()
	for tick: int in range(1, 5):
		pool.observe(hit, &"hero", &"W01", 1, tick, 5, 2)
	assert_eq(BattleTempo.peak_damage(pool.bonus(139, 1, 5), 5).native_at_scale(4), 2000)
	assert_null(BattleTempo.peak_damage(pool.bonus(140, 1, 5), 5))


func test_peak_damage_stays_with_a_paid_arrow_and_leaves_manual_and_next_aim_at_base() -> void:
	var arena := Arena.new(&"W02")
	assert_true(arena.add(&"foe", 60, 0, 400))
	var peak := BattleTempo.peak_damage(4000, 5)
	var price: Dictionary[StringName, Quantity] = {&"mana": Quantity.from_count(2)}
	var bonuses: Array[QuantityFormula.BonusCategory] = []
	var damages: Array[Array] = []
	for tick: int in range(1, 72):
		if tick in [1, 61]:
			assert_eq(arena.combat.try_weapon(tick, arena.targeting, arena.candidates,
				bonuses, price, peak if tick == 1 else null), StarterCombat.Attempt.COMMITTED)
		if tick == 1:
			assert_eq(arena.combat.try_manual(tick), StarterCombat.Attempt.COMMITTED)
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			damages.append([hit.family, hit.components[0].hp_removed.native_at_scale(2)])
	assert_true(bonuses.is_empty())
	assert_eq(damages, [[StarterCombatRules.SIPHON, 2400], [&"W02", 2880], [&"W02", 2400]])
	assert_eq(arena.kernel.actor_snapshot(&"hero").resources[&"mana"].native_at_scale(0), 6)


func test_peak_damage_is_frozen_in_familiar_lance_and_charged_mine_commits() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"range", 50, 0, 400))
	assert_true(arena.add(&"entry", 170, 110, 400))
	var familiar := SketchFamiliar.create(arena.kernel, arena.geometry, &"hero",
		Ranks._earn(arena, 1, SketchFamiliar.FAMILY), 1, 2)
	var lance := SpectralLance.create(&"hero", Ranks._earn(arena, 1, SpectralLance.FAMILY),
		arena.kernel, arena.geometry, 1, 2)
	var mines := RunicMines.create(&"hero", Ranks._earn(arena, 5, RunicMines.FAMILY),
		arena.kernel, arena.geometry, 1, 2)
	var damage: Dictionary[StringName, int] = {}
	for tick: int in range(1, 15):
		if tick == 14:
			assert_true(arena.move(&"entry", -16, 0))
		var peak := BattleTempo.peak_damage(4000, 5) if tick == 1 else null
		assert_true(familiar.advance(tick, arena.candidates, 0, peak))
		assert_true(lance.advance(tick, arena.candidates, peak))
		assert_true(mines.advance(tick, peak))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.origin.activation, 1)
			damage[hit.family] = hit.components[0].hp_removed.native_at_scale(2)
	assert_eq(damage, {&"P02": 960, &"P03": 3000, &"P04": 1440})


static func _weapon_contact() -> CombatKernel.Hit:
	var hit := CombatKernel.Hit.new()
	hit.source = &"hero"
	hit.source_life = 1
	hit.origin = CombatOrigin.new()
	hit.origin.owner = &"hero"
	hit.origin.provenance = CombatOrigin.Provenance.SEAT
	hit.family = &"W01"
	hit.accepted = true
	hit.hostile = true
	var part := CombatKernel.ComponentReceipt.new()
	part.hostile_hp_removed = Quantity.from_count(1)
	hit.components = [part]
	return hit


func test_each_paid_clock_retains_its_own_fraction_and_excludes_manual_cooldown() -> void:
	var arena := Arena.new(&"W01")
	var actor := arena.kernel.actor_snapshot(&"hero")
	var now := CombatInstant.at_tick(1)
	for id: StringName in [&"main_weapon", &"P02", &"P04", &"manual"]:
		var action := CombatAction.new()
		action.origin = CombatOrigin.new()
		action.origin.committed_at = now
		action.cooldown = id
		action.cooldown_ticks = 10
		assert_true(actor.pay_activation(action))
	for tick: int in range(2, 6):
		actor.advance_tempo(tick, 2000, 0, 10)
	var copy := actor.copy()
	copy.advance_tempo(6, 2000, 0, 10)
	for id: StringName in BattleTempo.AUTOMATIC_COOLDOWNS:
		assert_true(copy.cooldown_ready(id, CombatInstant.at_tick(10)))
		assert_false(actor.cooldown_ready(id, CombatInstant.at_tick(10)))
	assert_false(copy.cooldown_ready(&"manual", CombatInstant.at_tick(10)))
	assert_true(copy.cooldown_ready(&"manual", CombatInstant.at_tick(11)))

func test_tempo_accelerates_paid_acrobat_swings_without_waiving_cost() -> void:
	var arena := Arena.new(&"W01", &"H02")
	assert_true(arena.add(&"foe", 20, 0, 400))
	var price: Dictionary[StringName, Quantity] = {&"mana": Quantity.from_count(3)}
	var swings: Array[int] = []
	for tick: int in range(1, 102):
		assert_true(arena.combat.advance_tempo(2000))
		if arena.attack(tick, price) == StarterCombat.Attempt.COMMITTED:
			swings.append(tick)
		assert_true(arena.combat.advance(tick))
		arena.settle(tick)
	assert_eq(swings, [1, 51, 101])
	assert_eq(arena.kernel.actor_snapshot(&"hero").resources[&"mana"].native_at_scale(0), 1)


func test_tempo_advances_mine_placement_while_the_existing_charge_arms_on_time() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"foe", 0, 0, 400))
	var rewards := Ranks._earn(arena, 1, RunicMines.FAMILY)
	var mines := RunicMines.create(&"hero", rewards, arena.kernel, arena.geometry, 1, 2)
	var hits: Array[int] = []
	var placements: Array[int] = []
	for tick: int in range(1, 91):
		mines.advance_tempo(tick, 2000)
		var before := mines.positions().size()
		assert_true(mines.advance(tick))
		if mines.positions().size() > before:
			placements.append(tick)
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == RunicMines.FAMILY:
				hits.append(tick)
	assert_eq(placements, [1, 76])
	assert_eq(hits, [13, 88])

func test_prepared_frequency_and_tempo_are_additive_across_rounding_boundaries() -> void:
	var arena := Arena.new(&"W01")
	for base_period: int in [60, 61, 62]:
		var actor := arena.kernel.actor_snapshot(&"hero")
		var action := CombatAction.new()
		action.origin = CombatOrigin.new()
		action.origin.committed_at = CombatInstant.at_tick(1)
		action.cooldown = &"main_weapon"
		action.cooldown_ticks = RunPreparation.rate_period(base_period, 2500)
		assert_true(actor.pay_activation(action))
		var expected := 1 + RunPreparation.rate_period(base_period, 4500)
		for tick: int in range(2, expected + 1):
			actor.advance_tempo(tick, 2000, 2500, base_period)
			assert_eq(actor.cooldown_ready(&"main_weapon", CombatInstant.at_tick(tick)), tick == expected)
