extends GutTest

const StarterHarness := preload("res://tests/unit/test_starter_combat.gd")
const Arena := StarterHarness.Arena
const HERO := &"hero"
const P15 := StarterCombatRules.SPATIAL_REACH


func test_sword_rank_expands_only_its_certified_reach_and_keeps_cover() -> void:
	for arm: int in range(4):
		var rank := mini(arm, 2)
		var arena := Arena.new(&"W01")
		_learn(_equip(arena, &"W01"), rank)
		assert_true(arena.add(&"center", 70, 0, 100))
		assert_true(arena.add(&"inner", 82, 0, 100))
		assert_true(arena.add(&"outer", 89, 0, 100))
		if arm == 3:
			assert_true(arena.wall(85, -5, 5))
		var reach: float = [75.0, 82.5, 90.0][rank]
		assert_eq(arena.combat.weapon_target_reach(), reach)
		assert_eq(arena.attack(1), StarterHarness.Committed)
		var hits := arena.settle(1)
		var targets := hits.map(func(hit: CombatKernel.Hit) -> StringName: return hit.target)
		targets.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
		assert_eq(targets, [[&"center"], [&"center", &"inner"], [&"center", &"inner", &"outer"], [&"center", &"inner"]][arm])
		for hit: CombatKernel.Hit in hits:
			assert_eq(hit.components[0].hp_removed.native_at_scale(0), 20)
		var cues := arena.combat.cues()
		assert_eq(cues.size(), 1)
		if not cues.is_empty():
			assert_eq(cues[0].reach, reach)
			assert_eq(cues[0].half_angle, deg_to_rad(55.0))
		assert_false(arena.kernel.actor_snapshot(HERO).cooldown_ready(&"main_weapon", CombatInstant.at_tick(60)))
		assert_true(arena.kernel.actor_snapshot(HERO).cooldown_ready(&"main_weapon", CombatInstant.at_tick(61)))


func test_staff_keeps_its_placed_radius_when_a_later_offer_adds_reach() -> void:
	for rank: int in range(3):
		var arena := Arena.new(&"W03")
		var rewards := _equip(arena, &"W03")
		_learn(rewards, rank)
		assert_true(arena.add(&"center", 100, 0, 150))
		assert_true(arena.add(&"inner", 100, 73, 150))
		assert_true(arena.add(&"outer", 100, -77, 150))
		assert_eq(arena.combat.weapon_target_reach(), 360.0)
		assert_eq(arena.attack(1), StarterHarness.Committed)
		_learn(rewards, 2)
		var radius: float = [65.0, 71.5, 78.0][rank]
		var hits: Array[CombatKernel.Hit] = []
		for tick: int in range(1, 26):
			assert_true(arena.combat.advance(tick))
			var closed := arena.settle(tick)
			if not closed.is_empty():
				assert_eq(tick, 25)
				hits.append_array(closed)
			var cues := arena.combat.cues()
			assert_eq(cues.size(), 1)
			if not cues.is_empty():
				assert_eq(cues[0].reach, radius)
				assert_eq(cues[0].position.x, 100.0)
		var targets := hits.map(func(hit: CombatKernel.Hit) -> StringName: return hit.target)
		targets.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
		assert_eq(targets, [[&"center"], [&"center", &"inner"], [&"center", &"inner", &"outer"]][rank])
		for hit: CombatKernel.Hit in hits:
			assert_eq(hit.components[0].hp_removed.native_at_scale(0), 24)


func test_sword_echo_keeps_the_parent_reach_after_a_rank_change() -> void:
	var arena := Arena.new(&"W01")
	var rewards := _equip(arena, &"W01", true)
	_learn(rewards, 1, StarterCombat.ECHO_STRIKE)
	_learn(rewards, 1)
	assert_true(arena.add(&"center", 70, 0, 100))
	assert_true(arena.add(&"inner", 82, 0, 100))
	assert_true(arena.add(&"outer", 89, 0, 100))
	assert_eq(arena.attack(1), StarterHarness.Committed)
	assert_eq(arena.settle(1).size(), 2)
	_learn(rewards, 2)
	assert_eq(arena.combat.weapon_target_reach(), 90.0)
	for tick: int in range(2, 25):
		assert_true(arena.combat.advance(tick))
		assert_true(arena.settle(tick).is_empty())
	assert_true(arena.combat.advance(25))
	var copied := arena.settle(25)
	assert_eq(copied.size(), 2)
	for hit: CombatKernel.Hit in copied:
		assert_eq(hit.origin.source_slot, StarterCombat.ECHO_SLOT)
	assert_eq(arena.hp(&"center").native_at_scale(0), 70)
	assert_eq(arena.hp(&"inner").native_at_scale(0), 70)
	assert_eq(arena.hp(&"outer").native_at_scale(0), 100)
	var cues := arena.combat.cues()
	assert_eq(cues.size(), 1)
	if not cues.is_empty():
		assert_eq(cues[0].id, StarterCombat.ECHO_SWORD)
		assert_eq(cues[0].reach, 82.5)


func _equip(arena: Arena, weapon: StringName, with_echo: bool = false) -> RunRewardQueue:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P15
	assert_null(RunPreparation.select(arena.catalog, &"H01", weapon, [&"", &""], slots, {}))
	if with_echo:
		slots[1] = StarterCombat.ECHO_STRIKE
	var prepared := RunPreparation.select(arena.catalog, &"H01", weapon, [&"", &""], slots, {P15: true})
	var rewards := RunRewardQueue.begin(prepared, RunRandom.new(17), HERO)
	assert_eq(rewards.rank(P15), 0)
	arena.combat = StarterCombat.create(arena.rules, arena.catalog, prepared, arena.kernel, arena.geometry,
		HERO, StarterHarness.HOSTILE | StarterHarness.OBJECT, StarterHarness.HOSTILE, StarterHarness.BLOCKER, rewards)
	return rewards


func _learn(queue: RunRewardQueue, target: int, power: StringName = P15) -> void:
	var step := 1
	while queue.rank(power) < target and step < 20:
		var offer := queue.read_offer(queue.earn(step))
		if offer.options.has(power):
			assert_eq(queue.select(offer.ordinal, power), RunRewardQueue.Selection.APPLIED)
		step += 1
	assert_eq(queue.rank(power), target)
