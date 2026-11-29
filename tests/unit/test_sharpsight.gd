extends GutTest

const Arena := preload("res://tests/unit/test_starter_combat.gd").Arena
const HERO := &"hero"
const TARGET := &"foe"
const HOSTILE := 1
const WALL := 2


func test_linear_lead_respects_settled_position_visibility_and_rank_horizon() -> void:
	var origin := RealmSweep.Point.new(0, 0)
	var target := RealmSweep.Point.new(300, 0)
	var candidate := PlayerTargeting.Candidate.new()
	candidate.id = TARGET
	candidate.kind = PlayerTargeting.Kind.HOSTILE
	candidate.known = true
	candidate.compatible = true
	candidate.position = target
	candidate.velocity = RealmSweep.Point.new(0, 5)
	var candidates: Array[PlayerTargeting.Candidate] = [candidate]
	assert_eq(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 0), target)
	var rank_one := Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 1)
	var rank_two := Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 2)
	assert_eq(rank_one.x, 300.0)
	assert_eq(rank_one.y, 90.0)
	assert_almost_eq(rank_two.y, 5.0 * sqrt(1200.0), 0.000001)
	assert_eq(Sharpsight.aim(origin, target, TARGET, candidates, 10, 320, 2).y, 160.0)
	candidate.position = RealmSweep.Point.new(301, 0)
	assert_eq(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 2), target)
	candidate.position = target
	candidate.velocity = RealmSweep.Point.new(0, 11)
	assert_eq(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 2), target)
	candidate.velocity = RealmSweep.Point.new(-10, 0)
	assert_eq(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 1).x, 150.0)
	candidate.known = false
	assert_eq(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 1), target)


func test_adaptive_lead_uses_recent_acceleration_and_retains_rank_two_fallback() -> void:
	var origin := RealmSweep.Point.new(0, 0)
	var target := RealmSweep.Point.new(100, 0)
	var candidate := PlayerTargeting.Candidate.new()
	candidate.id = TARGET
	candidate.kind = PlayerTargeting.Kind.HOSTILE
	candidate.position = target
	candidate.known = true
	candidate.compatible = true
	candidate.velocity = RealmSweep.Point.new(0, 1)
	var candidates: Array[PlayerTargeting.Candidate] = [candidate]
	var linear := Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 2)
	var missing := Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 3)
	assert_eq(missing.y, linear.y)
	candidate.previous_velocity = RealmSweep.Point.new(0, 0.5)
	var accelerating := Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 3)
	assert_eq(accelerating.x, 100.0)
	assert_gt(accelerating.y, linear.y + 18.0)
	candidate.previous_velocity = RealmSweep.Point.new(0, -20)
	var capped := Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 3)
	assert_almost_eq(capped.y, accelerating.y, 0.000001)
	assert_eq(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 2).y, linear.y)
	candidate.previous_velocity = RealmSweep.Point.new(0, 1.25)
	assert_lt(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 3).y, linear.y)
	candidate.velocity = RealmSweep.Point.new(0, -1)
	assert_lt(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 3).y, -linear.y)


func test_fourth_rank_extends_bounded_acceleration_only_with_history_and_flight_time() -> void:
	var origin := RealmSweep.Point.new(0, 0)
	var target := RealmSweep.Point.new(200, 0)
	var candidate := PlayerTargeting.Candidate.new()
	candidate.id = TARGET
	candidate.position = target
	candidate.kind = PlayerTargeting.Kind.HOSTILE
	candidate.known = true
	candidate.compatible = true
	candidate.velocity = RealmSweep.Point.new(0, 0)
	var candidates: Array[PlayerTargeting.Candidate] = [candidate]
	assert_eq(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 4).y, 0.0)
	candidate.previous_velocity = RealmSweep.Point.new(0, -2)
	assert_eq(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 3).y, 18.0)
	assert_eq(Sharpsight.aim(origin, target, TARGET, candidates, 10, 450, 4).y, 39.0)
	candidate.position = RealmSweep.Point.new(60, 0)
	for rank: int in [3, 4]:
		assert_eq(Sharpsight.aim(origin, candidate.position, TARGET, candidates, 10, 70, rank).y, 10.5)


func test_learned_sharpsight_changes_launches_for_all_three_sources_and_preserves_cover_and_dodge() -> void:
	for family: StringName in [&"W02", &"P02", &"P04"]:
		for scenario: String in ["plain", "moving", "wall", "dodge"]:
			var arena := Arena.new(&"W02")
			assert_true(arena.add(TARGET, 100, 0, 100))
			arena.candidates[0].velocity = RealmSweep.Point.new(0, 3.2)
			var slots: Array[StringName] = []
			slots.resize(RunPreparation.CANDIDATE_SLOTS)
			slots.fill(&"")
			slots[0] = Sharpsight.ID
			slots[1] = &"" if family == &"W02" else family
			var preparation := RunPreparation.select(arena.catalog, &"H01", &"W02", [&"", &""], slots, {})
			var rewards := RunRewardQueue.begin(preparation, RunRandom.new(3206), HERO)
			var wanted: Array[StringName] = []
			if scenario != "plain":
				wanted.append(Sharpsight.ID)
			if family != &"W02":
				wanted.append(family)
			for offer_tick: int in range(20):
				if wanted.is_empty():
					break
				var offer := rewards.read_offer(rewards.earn(offer_tick))
				for id: StringName in wanted:
					if offer.options.has(id):
						assert_eq(rewards.select(offer.ordinal, id), RunRewardQueue.Selection.APPLIED)
						wanted.erase(id)
						break
			assert_true(wanted.is_empty())
			var bow: StarterCombat
			var familiar: SketchFamiliar
			var lance: SpectralLance
			var advance: Callable
			match family:
				&"W02":
					bow = StarterCombat.create(arena.rules, arena.catalog, preparation, arena.kernel,
						arena.geometry, HERO, HOSTILE, HOSTILE, WALL, rewards)
					assert_eq(bow.try_weapon(1, arena.targeting, arena.candidates), StarterCombat.Attempt.COMMITTED)
					advance = bow.advance
				&"P02":
					familiar = SketchFamiliar.create(arena.kernel, arena.geometry, HERO, rewards, HOSTILE, WALL)
					advance = familiar.advance.bind(arena.candidates)
				&"P04":
					lance = SpectralLance.create(HERO, rewards, arena.kernel, arena.geometry, HOSTILE, WALL)
					advance = lance.advance.bind(arena.candidates)
			var hit_families: Array[StringName] = []
			for tick: int in range(1, 17):
				if tick == 2 and scenario == "wall":
					assert_true(arena.wall(53, -20, 55))
				var stride := -3.2 if scenario == "dodge" else 3.2
				assert_true(arena.move(TARGET, 100, (tick - 1) * stride))
				assert_true(advance.call(tick))
				for hit: CombatKernel.Hit in arena.settle(tick):
					hit_families.append(hit.family)
			assert_eq(hit_families, [family] if scenario == "moving" else [], "%s %s" % [family, scenario])
