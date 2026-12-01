extends GutTest

const Harness := preload("res://tests/unit/test_starter_combat.gd")
const Arena := Harness.Arena
const HERO := Harness.HERO
const TARGET := &"target"
const ID := CombatConvergence.ID


func test_convergence_snapshots_rank_across_a_yield_and_requires_fresh_cooldown_evidence() -> void:
	var arena := Arena.new(&"W01")
	var powers := _bind(arena, HERO)
	assert_true(arena.add(TARGET, 34, 0, 500))
	for tick: int in [1, 2, 3]:
		assert_true(_strike(arena, HERO, &"W01" if tick < 3 else SketchFamiliar.FAMILY, 0 if tick < 3 else 8, tick))
		assert_eq(arena.settle(tick).size(), 1)
	assert_true(_strike(arena, HERO, SketchFamiliar.FAMILY, 3, 5))
	var now := CombatInstant.at_tick(5)
	assert_eq(arena.kernel.resolve_next(now, 1).result, CombatKernel.Result.YIELDED)
	assert_eq(arena.hp(TARGET).native_at_scale(0), 497)
	_learn(powers, 2)
	var closed := arena.kernel.resolve_next(now, 1)
	assert_eq(closed.result, CombatKernel.Result.CLOSED)
	_assert_burst(closed.hits, HERO, 12)
	assert_true(_strike(arena, HERO, SpectralLance.FAMILY, 6, 64))
	assert_eq(arena.settle(64).size(), 1)
	assert_true(_strike(arena, HERO, SketchFamiliar.FAMILY, 3, 65))
	assert_eq(arena.settle(65).size(), 1)
	assert_true(_strike(arena, HERO, SketchFamiliar.FAMILY, 3, 66))
	assert_eq(arena.settle(66).size(), 1)
	assert_true(_strike(arena, HERO, &"W01", 0, 67))
	_assert_burst(arena.settle(67), HERO, 16)


func test_convergence_owners_and_target_lives_do_not_share_windows() -> void:
	var arena := Arena.new(&"W01")
	_bind(arena, HERO)
	assert_true(arena.add(&"guest", 0, 26, 100, Harness.FRIEND))
	_bind(arena, &"guest")
	assert_true(arena.add(TARGET, 34, 0, 100))
	assert_true(_strike(arena, HERO, &"W01", 0, 1))
	assert_true(_strike(arena, &"guest", SketchFamiliar.FAMILY, 3, 1))
	assert_eq(arena.settle(1).size(), 2)
	assert_true(_strike(arena, HERO, SketchFamiliar.FAMILY, 3, 2))
	_assert_burst(arena.settle(2), HERO, 12)
	assert_true(_strike(arena, &"guest", &"W01", 0, 3))
	_assert_burst(arena.settle(3), &"guest", 12)
	assert_true(_strike(arena, HERO, &"W01", 0, 4, 500))
	assert_eq(arena.settle(4).size(), 1)
	assert_true(arena.kernel.reanimate_spawn(TARGET, 1, CombatInstant.at_tick(4), Quantity.from_count(1)))
	assert_true(_strike(arena, HERO, SketchFamiliar.FAMILY, 3, 5))
	assert_eq(arena.settle(5).size(), 1)
	assert_true(_strike(arena, HERO, &"W01", 0, 6))
	var closed := arena.settle(6)
	_assert_burst(closed, HERO, 12)
	if closed.size() == 2:
		assert_eq(closed[1].target_life, 2)


func test_convergence_window_ends_inclusively_and_is_fed_by_actual_damage() -> void:
	for late: bool in [false, true]:
		var arena := Arena.new(&"W01")
		_bind(arena, HERO)
		assert_true(arena.add(TARGET, 34, 0, 100))
		assert_true(_strike(arena, HERO, &"W01", 0, 1))
		assert_eq(arena.settle(1).size(), 1)
		# An explicitly zero-damage activation cannot extend the first window.
		assert_true(_strike(arena, HERO, &"W01", 0, 20, 0))
		assert_eq(arena.settle(20).size(), 1)
		var due := 1 + CombatConvergence.WINDOW + int(late)
		assert_true(_strike(arena, HERO, SketchFamiliar.FAMILY, 3, due))
		var closed := arena.settle(due)
		if late:
			assert_eq(closed.size(), 1)
		else:
			_assert_burst(closed, HERO, 12)


func _assert_burst(hits: Array[CombatKernel.Hit], owner: StringName, damage: int) -> void:
	assert_eq(hits.size(), 2)
	if hits.size() != 2:
		return
	assert_eq(hits[1].family, ID)
	assert_eq(hits[1].parent, hits[0].event)
	assert_eq(hits[1].wave, 2)
	assert_eq(hits[1].origin.owner, owner)
	assert_eq(hits[1].components[0].hp_removed.native_at_scale(0), damage)
	assert_eq(hits[1].components[0].kind, CombatAction.Damage.MAGICAL)
	assert_null(hits[1].displacement)


static func _strike(arena: Arena, owner: StringName, family: StringName, slot: int, tick: int, damage: int = 1) -> bool:
	var action := arena.swing_action(owner, damage, tick)
	action.family = family
	action.origin.source_slot = slot
	return arena.admit_swing(action, TARGET, tick)


func _bind(arena: Arena, owner: StringName) -> RunRewardQueue:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = ID
	assert_null(RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {}))
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {ID: true})
	var powers := RunRewardQueue.begin(prep, RunRandom.new(17), owner)
	assert_true(arena.kernel.bind_convergence(owner, powers, &"W01"))
	_learn(powers, 1)
	return powers


func _learn(queue: RunRewardQueue, rank: int) -> void:
	for at: int in range(20):
		if queue.rank(ID) == rank:
			break
		var offer := queue.read_offer(queue.earn(at))
		if offer.options.has(ID):
			assert_eq(queue.select(offer.ordinal, ID), RunRewardQueue.Selection.APPLIED)
	assert_eq(queue.rank(ID), rank)
