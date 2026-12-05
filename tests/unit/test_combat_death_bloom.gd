extends GutTest

const StarterHarness := preload("res://tests/unit/test_starter_combat.gd")
const Arena := StarterHarness.Arena
const PowerRanks := preload("res://tests/unit/test_sketch_familiar.gd")
const HERO := &"hero"
const P09 := CombatDeathBloom.ID
const SPATIAL := StarterCombatRules.SPATIAL_REACH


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


func test_rank_five_overlap_certifies_the_shared_center_and_posts_original_blooms_first() -> void:
	for mode: String in ["overlap", "three", "late", "covered", "rank-four", "other-seat"]:
		var arena := Arena.new(&"W01")
		var rank := 4 if mode == "rank-four" else 5
		var prepared := PowerRanks._earn(arena, rank, P09)
		assert_true(arena.kernel.bind_death_bloom(HERO, prepared, StarterHarness.HOSTILE))
		assert_true(arena.add(&"a", 30, -24, 8))
		assert_true(arena.add(&"b", 30, 24, 8))
		assert_true(arena.add(&"shared", 58, 0, 100))
		assert_true(arena.add(&"fringe", 64, 0, 100))
		if mode == "covered":
			assert_true(arena.wall(40, -24, -8))
		if mode == "three":
			assert_true(arena.add(&"c", 30, 0, 8))
			assert_true(_swing(arena, HERO, &"c", 1, 2))
		var second: StringName = HERO
		if mode == "other-seat":
			second = &"ally"
			assert_true(arena.add(second, -18, 18, 100, StarterHarness.FRIEND))
			assert_true(arena.kernel.bind_death_bloom(second, _other_rewards(arena, second), StarterHarness.HOSTILE))
		assert_true(_swing(arena, second, &"b", 2 if mode == "late" else 1, 1))
		assert_true(_swing(arena, HERO, &"a", 1, 0))
		var posts := arena.settle(2)
		var extra := 0
		var original := 0
		for hit: CombatKernel.Hit in posts:
			if hit.target != &"shared" or hit.family != P09:
				continue
			if hit.reaction == CombatDeathBloom.CONVERGENCE:
				extra += 1
				assert_eq(hit.wave, 2)
				assert_eq(original, 3 if mode == "three" else 2)
				assert_eq(hit.origin.owner, HERO)
				assert_eq(hit.components[0].incoming.native_at_scale(0), 8)
				assert_not_null(hit.contact_position)
				if hit.contact_position != null:
					assert_eq(hit.contact_position.x, 58.0)
			else:
				original += 1
		assert_eq(extra, int(mode in ["overlap", "three"]), mode)
		var original_blooms := 3 if mode == "three" else (1 if mode == "covered" else 2)
		var original_damage := 16 * original_blooms
		assert_eq(original, original_blooms, mode)
		assert_eq(arena.hp(&"shared").native_at_scale(0), 100 - original_damage - 8 * extra, mode)
		assert_eq(arena.hp(&"fringe").native_at_scale(0), 100 - original_damage, mode)


func test_convergence_elimination_continues_the_original_cascade() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.kernel.bind_death_bloom(HERO, PowerRanks._earn(arena, 5, P09), StarterHarness.HOSTILE))
	assert_true(arena.add(&"a", 30, -24, 8))
	assert_true(arena.add(&"b", 30, 24, 8))
	assert_true(arena.add(&"shared", 58, 0, 40))
	assert_true(arena.add(&"next", 100, 0, 100))
	assert_true(_swing(arena, HERO, &"a", 1, 0))
	assert_true(_swing(arena, HERO, &"b", 1, 1))
	var result := arena.kernel.resolve_next(CombatInstant.at_tick(1), 1)
	assert_eq(result.result, CombatKernel.Result.YIELDED)
	assert_eq(arena.hp(&"shared").native_at_scale(0), 40)
	result = arena.kernel.resolve_next(CombatInstant.at_tick(1), 64)
	assert_eq(result.result, CombatKernel.Result.CLOSED)
	assert_eq(result.waves, 3)
	assert_eq(result.eliminations.size(), 3)
	assert_eq(arena.hp(&"next").native_at_scale(0), 80)
	var decisive := result.hits.filter(func(hit: CombatKernel.Hit) -> bool:
		return hit.reaction == CombatDeathBloom.CONVERGENCE and hit.eliminated)
	assert_eq(decisive.size(), 1)
	if decisive.size() == 1:
		assert_eq(decisive[0].bloom_radius, 46.0)
		assert_eq(decisive[0].source_life, 1)
		assert_eq(result.hits.back().parent, decisive[0].event)


func test_spatial_bloom_uses_covered_and_open_body_shapes_for_outer_edge() -> void:
	for rank: int in [0, 1, 2, 4, 5]:
		var arena := Arena.new(&"W01")
		var rewards := _spatial_bloom_rewards(arena, 1, rank)
		assert_true(arena.kernel.bind_death_bloom(HERO, rewards, StarterHarness.HOSTILE))
		assert_true(arena.add(&"root", 20, 0, 8))
		assert_true(arena.add(&"inside", 52, 0, 100))
		assert_true(arena.add(&"rank_one", 65, 0, 100))
		assert_true(arena.add(&"rank_two", 70, 0, 100))
		assert_true(arena.add(&"rank_four", 74, 0, 100))
		assert_true(arena.add(&"compound", 74, -2, 100))
		assert_true(arena.geometry.add_circle(&"compound", 1, RealmSweep.Point.new(47, -10), 3, StarterHarness.HOSTILE))
		assert_true(arena.add(&"covered", 54, 39, 100))
		assert_true(arena.add(&"partly_covered", 62, -22, 100))
		assert_true(arena.geometry.add_circle(&"partly_covered", 1, RealmSweep.Point.new(46, 16),
			3, StarterHarness.HOSTILE))
		assert_true(arena.wall(40, 6, 60))
		assert_true(arena.swing_from(HERO, &"root", 8, 1))
		var hits := arena.settle(1)
		assert_eq(hits[0].bloom_radius, {0: 40.0, 1: 44.0, 2: 48.0, 4: 52.0, 5: 52.0}[rank])
		var outer_hp := 85 if rank == 5 else 88
		assert_eq(arena.hp(&"inside").native_at_scale(0), 88)
		assert_eq(arena.hp(&"rank_one").native_at_scale(0), outer_hp if rank >= 1 else 100)
		assert_eq(arena.hp(&"rank_two").native_at_scale(0), outer_hp if rank >= 2 else 100)
		assert_eq(arena.hp(&"rank_four").native_at_scale(0), outer_hp if rank >= 4 else 100)
		assert_eq(arena.hp(&"compound").native_at_scale(0), 88)
		assert_eq(arena.hp(&"covered").native_at_scale(0), 100)
		assert_eq(arena.hp(&"partly_covered").native_at_scale(0), outer_hp if rank >= 2 else 100)


func test_spatial_bloom_preserves_the_open_group_and_updates_for_an_independent_root() -> void:
	var arena := Arena.new(&"W01")
	var rewards := _spatial_bloom_rewards(arena, 4, 2)
	assert_true(arena.kernel.bind_death_bloom(HERO, rewards, StarterHarness.HOSTILE))
	assert_true(arena.add(&"first", 20, 0, 8))
	assert_true(arena.add(&"second", 66, 0, 8))
	assert_true(arena.add(&"third", 120, 0, 8))
	assert_true(arena.add(&"independent", 220, 0, 8))
	assert_true(arena.add(&"edge", 274, 0, 100))
	assert_true(arena.swing_from(HERO, &"first", 8, 1))
	var group := arena.kernel.resolve_next(CombatInstant.at_tick(1), 1)
	assert_eq(group.result, CombatKernel.Result.YIELDED)
	_learn_rank(rewards, SPATIAL, 5)
	group = arena.kernel.resolve_next(CombatInstant.at_tick(1), 64)
	assert_eq(group.result, CombatKernel.Result.CLOSED)
	assert_eq(group.eliminations.size(), 3)
	var expected := [48.0, 55.2, 62.4]
	for index: int in group.hits.size():
		assert_almost_eq(group.hits[index].bloom_radius, expected[index], 0.000001)
	assert_true(arena.swing_from(HERO, &"independent", 8, 2))
	var fresh := arena.settle(2)
	assert_eq(fresh.size(), 2)
	assert_eq(fresh[0].bloom_radius, 52.0)
	assert_eq(arena.hp(&"edge").native_at_scale(0), 80)


func test_downed_bloom_owner_uses_the_last_published_spatial_rank() -> void:
	var arena := Arena.new(&"W01", &"H01", false, &"R01")
	var rewards := _spatial_bloom_rewards(arena, 1, 2)
	assert_true(arena.kernel.bind_death_bloom(HERO, rewards, StarterHarness.HOSTILE))
	assert_true(arena.add(&"bleeding", 55, 0, 22))
	assert_true(arena.add(&"within", 104, 0, 100))
	assert_true(arena.add(&"beyond", 109, 0, 100))
	assert_true(arena.add(&"killer", 0, 95, 100))
	assert_true(arena.add(&"survivor", 0, -95, 100, StarterHarness.FRIEND))
	assert_eq(arena.attack(1), StarterCombat.Attempt.COMMITTED)
	assert_eq(arena.settle(1).size(), 1)
	assert_true(arena.swing_from(&"killer", HERO, 1_000, 2))
	assert_eq(arena.settle(2).size(), 1)
	assert_eq(arena.hp(HERO).sign_value, 0)
	_learn_rank(rewards, SPATIAL, 5)
	var hits := arena.settle(61)
	assert_eq(hits.size(), 2)
	assert_eq(hits[0].bloom_radius, 48.0)
	assert_eq(arena.hp(&"within").native_at_scale(0), 88)
	assert_eq(arena.hp(&"beyond").native_at_scale(0), 100)


func test_spatial_bloom_convergence_uses_expanded_centers_and_keeps_extra_posting_damage() -> void:
	for rank: int in [4, 5]:
		var arena := Arena.new(&"W01")
		assert_true(arena.kernel.bind_death_bloom(HERO, _spatial_bloom_rewards(arena, 5, rank), StarterHarness.HOSTILE))
		assert_true(arena.add(&"a", 30, -24, 8))
		assert_true(arena.add(&"b", 30, 24, 8))
		assert_true(arena.add(&"shared", 72, 0, 100))
		assert_true(arena.add(&"fringe", 78, 0, 100))
		assert_true(_swing(arena, HERO, &"a", 1, 0))
		assert_true(_swing(arena, HERO, &"b", 1, 1))
		var hits := arena.settle(1)
		var extra := hits.filter(func(hit: CombatKernel.Hit) -> bool: return hit.reaction == CombatDeathBloom.CONVERGENCE)
		assert_eq(extra.size(), 1)
		if extra.size() == 1:
			assert_eq(extra[0].target, &"shared")
			assert_eq(extra[0].components[0].incoming.native_at_scale(0), 8)
		assert_eq(arena.hp(&"shared").native_at_scale(0), 52 if rank == 5 else 60)
		assert_eq(arena.hp(&"fringe").native_at_scale(0), 60 if rank == 5 else 68)


func _spatial_bloom_rewards(arena: Arena, bloom_rank: int, spatial_rank: int) -> RunRewardQueue:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P09
	slots[1] = SPATIAL
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {SPATIAL: true})
	var rewards := RunRewardQueue.begin(prep, RunRandom.new(3207), HERO)
	_learn_rank(rewards, P09, bloom_rank)
	_learn_rank(rewards, SPATIAL, spatial_rank)
	return rewards


func _learn_rank(rewards: RunRewardQueue, power: StringName, rank: int) -> void:
	for tick: int in range(64):
		if rewards.rank(power) == rank:
			return
		var offer := rewards.read_offer(rewards.earn(tick))
		if offer.options.has(power):
			assert_eq(rewards.select(offer.ordinal, power), RunRewardQueue.Selection.APPLIED)
	assert_eq(rewards.rank(power), rank)


static func _swing(arena: Arena, seat: StringName, target: StringName, tick: int, slot: int) -> bool:
	var action := arena.swing_action(seat, 8, tick)
	action.origin.source_slot = slot
	return arena.admit_swing(action, target, tick)


static func _other_rewards(arena: Arena, seat: StringName) -> RunRewardQueue:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P09
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {})
	var rewards := RunRewardQueue.begin(prep, RunRandom.new(17), seat)
	for tick: int in range(1, 40):
		if rewards.rank(P09) == 5:
			break
		var offer := rewards.read_offer(rewards.earn(tick))
		if offer.options.has(P09):
			rewards.select(offer.ordinal, P09)
	return rewards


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
