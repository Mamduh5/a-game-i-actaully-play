extends GutTest

const Harness := preload("res://tests/unit/test_starter_combat.gd")
const Arena := Harness.Arena
const HERO := Harness.HERO
const ALPHA := &"alpha"
const ZETA := &"zeta"
const QUILL := SketchFamiliar.FAMILY


func test_rank_five_distributes_or_converges_the_two_paid_quills() -> void:
	for arm: String in ["split", "one", "duplicate", "four", "wall", "single-dart"]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(ZETA, 60, 20, 100))
		if arm != "one":
			assert_true(arena.add(ALPHA, 60, -20, 100))
		var rewards := _learn(arena, 4 if arm == "four" else 5, 2 if arm == "single-dart" else 3)
		var familiar := SketchFamiliar.create(arena.kernel, arena.geometry, HERO, rewards, Harness.HOSTILE, Harness.BLOCKER)
		if arm == "duplicate":
			arena.candidates.append(arena.candidates[1])
		if arm == "wall":
			assert_true(arena.wall(45, -44, 44))
		assert_true(familiar.advance(1, arena.candidates))
		assert_eq(familiar.dart_positions().size(), 1 if arm == "single-dart" else 2, arm)
		var contacts: Array[CombatKernel.Hit] = arena.settle(1)
		for tick: int in range(2, 16):
			assert_true(familiar.advance(tick, arena.candidates))
			contacts.append_array(arena.settle(tick))
		var targets: Array[StringName] = []
		var parts: Array[int] = []
		for hit: CombatKernel.Hit in contacts:
			assert_eq(hit.family, QUILL)
			assert_eq(hit.origin.activation, 1)
			targets.append(hit.target)
			parts.append(hit.origin.delivery_part)
		targets.sort_custom(func(first: StringName, second: StringName) -> bool: return String(first) < String(second))
		match arm:
			"split", "duplicate": assert_eq(targets, [ALPHA, ZETA], arm)
			"one": assert_eq(targets, [ZETA, ZETA])
			"four": assert_eq(targets, [ALPHA, ALPHA])
			"wall": assert_true(targets.is_empty())
			"single-dart": assert_eq(targets, [ALPHA])
		if targets.size() == 2:
			assert_ne(parts[0], parts[1])


func _learn(arena: Arena, sharpsight: int, quills: int) -> RunRewardQueue:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = Sharpsight.ID
	slots[1] = QUILL
	var build := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {})
	var queue := RunRewardQueue.begin(build, RunRandom.new(3207), HERO)
	var desired := {Sharpsight.ID: sharpsight, QUILL: quills}
	for draw: int in range(60):
		if queue.rank(Sharpsight.ID) == sharpsight and queue.rank(QUILL) == quills:
			break
		var offer := queue.read_offer(queue.earn(draw))
		for id: StringName in desired:
			if id in offer.options and queue.rank(id) < desired[id]:
				assert_eq(queue.select(offer.ordinal, id), RunRewardQueue.Selection.APPLIED)
				break
	assert_eq(queue.rank(Sharpsight.ID), sharpsight)
	assert_eq(queue.rank(QUILL), quills)
	return queue
