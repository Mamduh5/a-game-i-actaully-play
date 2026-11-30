extends GutTest

const StarterHarness := preload("res://tests/unit/test_starter_combat.gd")
const Arena := StarterHarness.Arena
const PowerRanks := preload("res://tests/unit/test_sketch_familiar.gd")
const HERO := &"hero"
const P09 := CombatDeathBloom.ID


func test_cascade_survives_beyond_the_damage_cap_and_independent_roots_restart() -> void:
	for rank: int in [1, 2, 3, 4]:
		for budget: int in [1, 64]:
			var arena := Arena.new(&"W01")
			assert_true(arena.kernel.bind_death_bloom(HERO, PowerRanks._earn(arena, rank, P09), StarterHarness.HOSTILE))
			for index: int in 7:
				assert_true(arena.add(_foe(index), 65 + index * 36, 0, 10))
			assert_true(arena.add(&"fresh", 450, 0, 10))
			assert_true(arena.add(&"fresh_witness", 475, 0, 100))
			assert_eq(arena.attack(1), StarterCombat.Attempt.COMMITTED)
			var now := CombatInstant.at_tick(1)
			var result := arena.kernel.resolve_next(now, budget)
			if budget == 1:
				assert_eq(result.result, CombatKernel.Result.YIELDED)
				assert_true(result.hits.is_empty())
				assert_eq(arena.hp(_foe(0)).native_at_scale(0), 10)
			for _step: int in 7:
				if result.result != CombatKernel.Result.YIELDED:
					break
				result = arena.kernel.resolve_next(now, budget)
			assert_eq(result.result, CombatKernel.Result.CLOSED)
			assert_eq(result.waves, 7)
			assert_eq(result.eliminations.size(), 7)
			var expected := [12, 15, 18, 21, 21, 21] if rank == 1 else [16, 20, 24, 28, 28, 28]
			var received: Array[int] = []
			for hit: CombatKernel.Hit in result.hits:
				assert_true(hit.eliminated)
				assert_not_null(hit.bloom_at)
				var growth := 0.0
				if rank >= 3:
					growth = mini(hit.wave - 1, 4) * (4.0 if rank == 3 else 6.0)
				assert_eq(hit.bloom_radius, 40.0 + growth)
				assert_eq(hit.target, _foe(hit.wave - 1))
				if hit.family == P09:
					assert_eq(hit.parent, hit.event - 1)
					assert_eq(hit.origin.owner, HERO)
					assert_eq(hit.components[0].kind, CombatAction.Damage.MAGICAL)
					received.append(hit.components[0].incoming.native_at_scale(0))
			assert_eq(received, expected)
			assert_true(arena.swing_from(HERO, &"fresh", 10, 2))
			var fresh := arena.settle(2)
			assert_eq(fresh.size(), 2)
			assert_eq(fresh[0].bloom_radius, 40.0)
			assert_eq(arena.hp(&"fresh_witness").native_at_scale(0), 100 - int(expected[0]))


func test_only_credited_creature_elimination_blooms_and_cover_clips_compound_targets() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"root", 20, 0, 8))
	assert_true(arena.add(&"open", 25, -17, 100))
	assert_true(arena.geometry.add_circle(&"open", 1, RealmSweep.Point.new(35, -10), 3.0, StarterHarness.HOSTILE))
	assert_true(arena.add(&"covered", 50, 12, 100))
	assert_true(arena.add(&"object", 23, -10, 8, StarterHarness.OBJECT))
	assert_true(arena.add(&"neutral_kill", -22, 0, 8))
	assert_true(arena.add(&"ally", -20, 19, 100, StarterHarness.FRIEND))
	assert_true(arena.wall(38, -1, 34))
	assert_true(arena.kernel.bind_death_bloom(HERO, PowerRanks._earn(arena, 1, P09), StarterHarness.HOSTILE))
	assert_true(arena.swing_from(HERO, &"object", 8, 1))
	assert_true(arena.swing_from(&"ally", &"neutral_kill", 8, 1))
	var kills := arena.settle(1)
	assert_eq(kills.size(), 2)
	for hit: CombatKernel.Hit in kills:
		assert_true(hit.eliminated)
		assert_null(hit.bloom_at)
	assert_true(arena.swing_from(HERO, &"root", 8, 2))
	var group := arena.settle(2)
	assert_eq(group.size(), 2)
	assert_eq(arena.hp(&"open").native_at_scale(0), 88)
	assert_eq(arena.hp(&"covered").native_at_scale(0), 100)
	assert_eq(arena.hp(&"ally").native_at_scale(0), 100)
	if group.size() == 2:
		assert_almost_eq(group[0].bloom_at.x, 20.0, 0.000001)
		assert_eq(group[1].target, &"open")
		assert_eq(group[1].origin.owner, HERO)
		assert_eq(group[1].parent, group[0].event)
		assert_null(group[1].bloom_at, "A surviving damage recipient does not continue the cascade.")


func test_committed_bleed_during_spectating_uses_the_last_active_rank() -> void:
	for rank_at_death: int in [0, 1]:
		var arena := Arena.new(&"W01", &"H01", false, &"R01")
		var rewards := PowerRanks._earn(arena, rank_at_death, P09)
		assert_true(arena.kernel.bind_death_bloom(HERO, rewards, StarterHarness.HOSTILE))
		assert_true(arena.add(&"bleeding", 55, 0, 22))
		assert_true(arena.add(&"bystander", 92, 0, 100))
		assert_true(arena.add(&"killer", 0, 95, 100))
		assert_true(arena.add(&"survivor", 0, -95, 100, StarterHarness.FRIEND))
		assert_eq(arena.attack(1), StarterCombat.Attempt.COMMITTED)
		assert_eq(arena.settle(1).size(), 1)
		assert_true(arena.swing_from(&"killer", HERO, 1_000, 2))
		assert_eq(arena.settle(2).size(), 1)
		assert_eq(arena.hp(HERO).sign_value, 0)
		for tick: int in range(3, 30):
			var offer := rewards.read_offer(rewards.earn(tick))
			if offer.options.has(P09):
				assert_eq(rewards.select(offer.ordinal, P09), RunRewardQueue.Selection.APPLIED)
				break
		assert_eq(rewards.rank(P09), rank_at_death + 1)
		var bleed := arena.settle(61)
		assert_eq(bleed.size(), 1 + rank_at_death)
		if not bleed.is_empty():
			assert_eq(bleed[0].family, &"R01.bleed")
			assert_true(bleed[0].eliminated)
		if bleed.size() == 2:
			assert_eq(bleed[1].family, P09)
			assert_eq(bleed[1].origin.owner, HERO)
			assert_eq(bleed[1].source_life, 1)
		assert_eq(arena.hp(&"bystander").native_at_scale(0), 100 - 12 * rank_at_death)


func test_last_seat_defeat_waits_for_the_immediate_bloom() -> void:
	for rank: int in [0, 1]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(&"root", 24, 0, 8))
		assert_true(arena.add(&"creator", 58, 0, 12))
		assert_true(arena.kernel.bind_death_bloom(HERO, PowerRanks._earn(arena, rank, P09), StarterHarness.HOSTILE))
		assert_true(arena.kernel.configure_terminal(&"creator", [HERO]))
		assert_true(arena.swing_from(HERO, &"root", 8, 1))
		assert_true(arena.swing_from(&"creator", HERO, 1_000, 1))
		var result := arena.kernel.resolve_next(CombatInstant.at_tick(1), 64)
		assert_eq(result.result, CombatKernel.Result.CLOSED)
		assert_eq(result.waves, 1 + rank)
		assert_eq(result.terminal, CombatKernel.Terminal.VICTORY if rank == 1 else CombatKernel.Terminal.DEFEAT)


static func _foe(index: int) -> StringName:
	return StringName("creature_%d" % index)
