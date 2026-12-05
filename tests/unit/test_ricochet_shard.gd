extends GutTest

const Harness := preload("res://tests/unit/test_starter_combat.gd")
const Arena := Harness.Arena
const ID := RicochetShard.FAMILY
const HERO := Harness.HERO


func test_open_flight_pierces_distinct_lives_and_stops_after_five_admitted_contacts() -> void:
	for rank: int in [1, 2]:
		var arena := Arena.new(&"W01")
		var shard := _make(arena, rank)
		assert_not_null(shard)
		var expected: Array[StringName] = []
		for index: int in 6:
			var id := StringName("body-%d" % index)
			assert_true(arena.add(id, 30 + 16 * index, 0, 100))
			if index < 5:
				expected.append(id)
		assert_true(arena.geometry.add_circle(&"body-0", 1, RealmSweep.Point.new(34, 0), 3.0, Harness.HOSTILE))
		var actual: Array[StringName] = []
		for tick: int in range(1, 27):
			assert_true(shard.advance(tick, arena.candidates))
			for hit: CombatKernel.Hit in arena.settle(tick):
				actual.append(hit.target)
				assert_eq(hit.origin.owner, HERO)
				assert_eq(hit.origin.source_slot, RicochetShard.SLOT)
				assert_eq(hit.origin.activation, 1)
				assert_eq(hit.components[0].hp_removed.native_at_scale(0), 10 if rank == 1 else 12)
				assert_eq(hit.components[0].kind, CombatAction.Damage.PHYSICAL)
				assert_null(hit.displacement)
		assert_eq(actual, expected)
		assert_null(shard.position())
		assert_null(arena.kernel.next_due())


func test_fixed_rebound_can_hit_an_outbound_life_again_after_its_interval() -> void:
	var arena := Arena.new(&"W01")
	var shard := _make(arena, 1)
	assert_true(arena.add(&"first", 24, 0, 100))
	assert_true(arena.add(&"near-wall", 84, 0, 100, Harness.HOSTILE, false))
	assert_true(arena.add(&"tied", 103, 0, 100, Harness.HOSTILE, false))
	assert_true(_edge(arena, &"wall", 100, -60, 100, 60))
	var hits: Array[StringName] = []
	var reflected := 0
	for tick: int in range(1, 23):
		assert_true(shard.advance(tick, arena.candidates))
		var direction := shard.heading()
		if reflected == 0 and direction != null and direction.x < 0.0:
			reflected = tick
			var at := shard.position()
			assert_almost_eq(at.x, 98.0, 0.0000001)
			assert_eq(at.y, 0.0)
		for hit: CombatKernel.Hit in arena.settle(tick):
			hits.append(hit.target)
			assert_eq(hit.origin.activation, 1)
	assert_eq(reflected, 9)
	assert_eq(hits, [&"first", &"near-wall", &"near-wall", &"first"])
	assert_eq(arena.hp(&"tied").native_at_scale(0), 100)


func test_reflection_respects_normal_interval_and_stops_on_mutable_or_grazing_contacts() -> void:
	for arm: String in ["oblique", "mutable", "tangent", "resting", "corner"]:
		var arena := Arena.new(&"W01")
		var shard := _make(arena, 1)
		var expected := arm == "oblique"
		match arm:
			"oblique":
				assert_true(arena.add(&"aim", 60, 30, 100))
				assert_true(_edge(arena, &"wall", 82, -70, 82, 100))
			"mutable":
				assert_true(arena.add(&"aim", 30, 0, 100))
				assert_true(_edge(arena, &"wall", 54, -40, 54, 40, false))
			"tangent":
				assert_true(arena.add(&"aim", 30, 0, 100))
				assert_true(_edge(arena, &"wall", 54, 2, 54, 40))
			"resting":
				assert_true(arena.add(&"aim", 30, 0, 100))
				assert_true(_edge(arena, &"wall", 2, -40, 2, 40))
			"corner":
				assert_true(arena.add(&"aim", 30, 30, 100))
				assert_true(_edge(arena, &"vertical", 55, -50, 55, 59))
				assert_true(_edge(arena, &"horizontal", -50, 55, 59, 55))
		var reflected := false
		for tick: int in range(1, 23):
			assert_true(shard.advance(tick, arena.candidates), arm)
			var heading := shard.heading()
			reflected = reflected or (heading != null and heading.x < 0.0)
			if expected and heading != null and heading.x < 0.0:
				assert_almost_eq(heading.x, -2.0 / sqrt(5.0), 0.0000001)
				assert_almost_eq(heading.y, 1.0 / sqrt(5.0), 0.0000001)
			arena.settle(tick)
		assert_eq(reflected, expected, arm)
		if not expected:
			assert_null(shard.position(), arm)


func test_shard_keeps_older_paid_flight_after_owner_death_and_never_launches_again() -> void:
	var arena := Arena.new(&"W01")
	var shard := _make(arena, 1)
	assert_true(arena.add(&"witness", 66, 0, 100))
	assert_true(arena.add(&"attacker", -24, 0, 100, Harness.HOSTILE, false))
	assert_true(shard.advance(1, arena.candidates))
	assert_true(arena.settle(1).is_empty())
	assert_true(arena.swing_from(&"attacker", HERO, 1000, 2))
	assert_true(shard.advance(2, arena.candidates))
	assert_eq(arena.settle(2).size(), 1)
	assert_eq(arena.hp(HERO).sign_value, 0)
	var hits: Array[int] = []
	for tick: int in range(3, 100):
		assert_true(shard.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.target, &"witness")
			assert_eq(hit.origin.owner, HERO)
			hits.append(hit.origin.activation)
	assert_eq(hits, [1])
	assert_null(shard.position())


func test_a_fast_return_respects_global_target_interval_and_third_wall_stops_flight() -> void:
	var arena := Arena.new(&"W01")
	var shard := _make(arena, 1)
	assert_true(arena.add(&"near", 7, 0, 100))
	assert_true(_edge(arena, &"east", 15, -20, 15, 20))
	assert_true(_edge(arena, &"west", -8, -20, -8, 20))
	var samples: Array[int] = []
	var impacts: Array[int] = []
	for tick: int in range(1, 13):
		assert_true(shard.advance(tick, arena.candidates))
		var heading := shard.heading()
		if heading != null:
			samples.append(signi(int(roundf(heading.x))))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.origin.activation, 1)
			impacts.append(tick)
	assert_eq(samples, [1, -1, -1, 1, 1])
	assert_eq(impacts, [2, 6])
	assert_null(shard.position())


func test_open_flight_spends_its_distance_budget_before_the_next_activation() -> void:
	var arena := Arena.new(&"W01")
	var shard := _make(arena, 1)
	assert_true(arena.add(&"aim", 60, 0, 100))
	assert_true(arena.add(&"beyond", 266, 0, 100, Harness.HOSTILE, false))
	for tick: int in range(1, 23):
		assert_true(shard.advance(tick, arena.candidates))
		arena.settle(tick)
		if tick < 22:
			assert_eq(shard.position().x, 12.0 * tick)
	assert_null(shard.position())
	assert_eq(arena.hp(&"beyond").native_at_scale(0), 100)


func test_rebound_momentum_uses_launch_rank_and_stops_after_two_rebounds() -> void:
	for rank: int in [3, 4]:
		var arena := Arena.new(&"W01")
		var rewards := _reward_queue(arena)
		_learn(rewards, rank)
		var shard := RicochetShard.create(HERO, rewards, arena.kernel, arena.geometry, Harness.HOSTILE, Harness.BLOCKER)
		assert_true(arena.add(&"near", 7, 0, 100))
		assert_true(_edge(arena, &"east", 15, -20, 15, 20))
		assert_true(_edge(arena, &"west", -8, -20, -8, 20))
		var damage: Array[int] = []
		for tick: int in range(1, 13):
			assert_true(shard.advance(tick, arena.candidates))
			if tick == 1:
				_learn(rewards, 5)
			for hit: CombatKernel.Hit in arena.settle(tick):
				assert_eq(hit.family, ID)
				damage.append(hit.components[0].hp_removed.native_at_scale(0))
			assert_null(shard.splinter_position())
		assert_eq(damage, [12, 18] if rank == 3 else [14, 22])
		assert_null(shard.position())


func test_first_reflection_creates_one_paid_offset_splinter() -> void:
	for rank: int in [4, 5]:
		var arena := Arena.new(&"W01")
		var shard := _make(arena, rank)
		assert_true(arena.add(&"aim", 30, 0, 100))
		assert_true(arena.add(&"offset", 66, -11, 100, Harness.HOSTILE, false))
		assert_true(_edge(arena, &"wall", 96, -60, 96, 60))
		assert_true(_edge(arena, &"second", -48, -60, -48, 60))
		var starts := 0
		var live := false
		var hits: Array[StringName] = []
		for tick: int in range(1, 29):
			assert_true(shard.advance(tick, arena.candidates))
			var split := shard.splinter_position()
			if split != null and not live:
				starts += 1
				assert_eq(split.y, 0.0)
				assert_true(shard.splinter_heading().y < 0.0)
			live = split != null
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family == RicochetShard.SPLINTER:
					hits.append(hit.target)
					assert_eq(hit.origin.owner, HERO)
					assert_eq(hit.origin.activation, 1)
					assert_eq(hit.components[0].hp_removed.native_at_scale(0), 7)
		assert_eq(starts, 1 if rank == 5 else 0)
		assert_eq(hits, [&"offset"] if rank == 5 else [])
		assert_eq(arena.hp(&"offset").native_at_scale(0), 93 if rank == 5 else 100)
		assert_null(shard.splinter_position())


func test_both_projectiles_spend_one_contact_budget_in_contact_order() -> void:
	var arena := Arena.new(&"W01")
	var shard := _make(arena, 5)
	assert_true(arena.add(&"aim", 30, 0, 100))
	assert_true(arena.add(&"main", 70, 0, 100, Harness.HOSTILE, false))
	assert_true(arena.add(&"first-splinter", 70, -9, 100, Harness.HOSTILE, false))
	assert_true(arena.add(&"second-splinter", 53, -15, 100, Harness.HOSTILE, false))
	assert_true(arena.add(&"too-late", 40, -20, 100, Harness.HOSTILE, false))
	assert_true(_edge(arena, &"wall", 96, -60, 96, 60))
	var targets: Array[StringName] = []
	for tick: int in range(1, 22):
		assert_true(shard.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in arena.settle(tick):
			targets.append(hit.target)
	assert_eq(targets, [&"aim", &"main", &"main", &"first-splinter", &"second-splinter"])
	assert_eq(arena.hp(&"main").native_at_scale(0), 68)
	assert_eq(arena.hp(&"too-late").native_at_scale(0), 100)
	assert_null(shard.position())
	assert_null(shard.splinter_position())


func test_spatial_range_uses_the_paid_rank_and_exact_original_distance() -> void:
	const P15 := StarterCombatRules.SPATIAL_REACH
	for arm: Array in [[0, 290.0, 10000], [1, 290.0, 9000], [1, 310.0, 10000],
			[5, 265.0, 9000], [5, 265.0000001, 8750], [5, 341.0, 8750], [5, 341.0000001, 10000]]:
		var arena := Arena.new(&"W01")
		var rewards := _reward_queue(arena, true)
		_learn(rewards, 1)
		_learn(rewards, arm[0], P15)
		var shard := RicochetShard.create(HERO, rewards, arena.kernel, arena.geometry, Harness.HOSTILE, Harness.BLOCKER)
		assert_true(arena.add(&"aim", 60, 0, 100))
		assert_true(arena.add(&"tip", arm[1], 0, 100, Harness.HOSTILE, false))
		for tick: int in range(1, 30):
			assert_true(shard.advance(tick, arena.candidates))
			if tick == 1:
				_learn(rewards, 5, P15)
			arena.settle(tick)
		assert_eq(arena.hp(&"tip").native_at_scale(2), arm[2])
		assert_null(shard.position())


func test_splinter_uses_only_the_path_budget_left_at_the_real_rebound() -> void:
	for arm: Array in [[0, true, 10000], [4, true, 9300], [5, true, 9125], [5, false, 10000]]:
		var arena := Arena.new(&"W01")
		var rewards := _reward_queue(arena, true)
		_learn(rewards, 5)
		_learn(rewards, arm[0], StarterCombatRules.SPATIAL_REACH)
		var shard := RicochetShard.create(HERO, rewards, arena.kernel, arena.geometry, Harness.HOSTILE, Harness.BLOCKER)
		assert_true(arena.add(&"aim", 60, 0, 100))
		var angle := RicochetShard.SPLINTER_ANGLE
		assert_true(arena.add(&"offset", 248.0 - 25.0 * cos(angle), -25.0 * sin(angle), 100, Harness.HOSTILE, false))
		assert_true(_edge(arena, &"wall", 250, -90, 250, 90, arm[1]))
		for tick: int in range(1, 29):
			assert_true(shard.advance(tick, arena.candidates))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.target == &"offset":
					assert_eq(hit.family, RicochetShard.SPLINTER)
					assert_eq(hit.origin.activation, 1)
		assert_eq(arena.hp(&"offset").native_at_scale(2), arm[2])
		assert_null(shard.splinter_position())


func test_outer_edge_scales_the_selected_rebound_damage_once() -> void:
	var arena := Arena.new(&"W01")
	var rewards := _reward_queue(arena, true)
	_learn(rewards, 5)
	_learn(rewards, 5, StarterCombatRules.SPATIAL_REACH)
	var shard := RicochetShard.create(HERO, rewards, arena.kernel, arena.geometry, Harness.HOSTILE, Harness.BLOCKER)
	assert_true(arena.add(&"target", 215, 0, 100))
	assert_true(_edge(arena, &"wall", 250, -90, 250, 90))
	var damage: Array[int] = []
	for tick: int in range(1, 30):
		assert_true(shard.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.family, ID)
			assert_eq(hit.origin.activation, 1)
			damage.append(hit.components[0].hp_removed.native_at_scale(2))
	assert_eq(damage, [1400, 2250])


func _make(arena: Arena, rank: int) -> RicochetShard:
	var rewards := _reward_queue(arena)
	_learn(rewards, rank)
	return RicochetShard.create(HERO, rewards, arena.kernel, arena.geometry, Harness.HOSTILE, Harness.BLOCKER)


func _reward_queue(arena: Arena, with_spatial: bool = false) -> RunRewardQueue:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = ID
	assert_null(RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {}))
	var owned: Dictionary[StringName, bool] = {ID: true}
	if with_spatial:
		slots[1] = StarterCombatRules.SPATIAL_REACH
		owned[StarterCombatRules.SPATIAL_REACH] = true
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, owned)
	var rewards := RunRewardQueue.begin(prep, RunRandom.new(17), HERO)
	assert_eq(rewards.rank(ID), 0)
	return rewards


func _learn(rewards: RunRewardQueue, rank: int, power: StringName = ID) -> void:
	for tick: int in range(64):
		if rewards.rank(power) == rank:
			break
		var offer := rewards.read_offer(rewards.earn(tick))
		if offer.options.has(power):
			assert_eq(rewards.select(offer.ordinal, power), RunRewardQueue.Selection.APPLIED)
	assert_eq(rewards.rank(power), rank)


static func _edge(arena: Arena, id: StringName, ax: float, ay: float, bx: float, by: float, fixed: bool = true) -> bool:
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(ax, ay)
	wall.last = RealmSweep.Point.new(bx, by)
	return arena.geometry.add_segment(id, 0, wall, Harness.BLOCKER, fixed)
