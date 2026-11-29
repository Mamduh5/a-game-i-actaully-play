extends GutTest

const Harness := preload("res://tests/unit/test_starter_combat.gd")
const Arena := Harness.Arena
const Ranks := preload("res://tests/unit/test_sketch_familiar.gd")
const HERO := &"hero"
const MOVER := &"mover"
const P11 := CombatCollisionBurst.ID


func test_solid_contact_uses_actual_surface_cover_speed_cap_and_rank_five_reach() -> void:
	for rank: int in [0, 1, 2, 3, 4, 5]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(MOVER, 20, 0, 100))
		assert_true(arena.wall(34, -60, 60))
		assert_true(arena.add(&"outside_base", 30, 42, 100))
		assert_true(arena.add(&"screened", 38, 0, 100))
		assert_true(arena.kernel.bind_collision_burst(HERO, Ranks._earn(arena, rank, P11), Harness.HOSTILE))
		var hits := _push(arena, HERO, 80)
		assert_false(hits.is_empty())
		if hits.is_empty():
			continue
		if rank == 0:
			assert_eq(hits.size(), 1)
			assert_null(hits[0].burst_at)
			continue
		assert_not_null(hits[0].burst_at)
		if hits[0].burst_at == null:
			continue
		assert_almost_eq(hits[0].burst_at.x, 34.0, 0.000001)
		assert_eq(hits[0].burst_radius, 44.0 if rank == 5 else 36.0)
		assert_eq(hits.size(), 3 if rank == 5 else 2)
		for hit: CombatKernel.Hit in hits.slice(1):
			assert_eq(hit.family, P11)
			assert_eq(hit.origin.owner, HERO)
			assert_null(hit.displacement)
			assert_eq(hit.components[0].kind, CombatAction.Damage.PHYSICAL)
			assert_eq(hit.components[0].incoming.native_at_scale(2), [1200, 1600, 2112, 2624, 3280][rank - 1])
		assert_eq(arena.hp(&"screened").native_at_scale(0), 100)
		assert_eq(arena.hp(&"outside_base").compare(Quantity.from_count(100)) < 0, rank == 5)


func test_new_creature_contact_respects_resistance_ownership_and_compound_body() -> void:
	for mode: String in ["approach", "standing", "tangent", "immune", "foreign", "spawn"]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(MOVER, 20, 0, 100, Harness.HOSTILE, true, &"", 1.0 if mode == "immune" else 0.5))
		var x := 26.0 if mode == "standing" else 31.0
		var y := 6.0 if mode == "tangent" else 0.0
		assert_true(arena.add(&"receiver", x, y, 100))
		assert_true(arena.geometry.add_circle(&"receiver", 1, RealmSweep.Point.new(x, y), 3, Harness.HOSTILE))
		var source := HERO
		if mode in ["foreign", "spawn"]:
			source = &"other"
			assert_true(arena.add(source, -40, 0, 100, Harness.FRIEND if mode == "foreign" else Harness.HOSTILE))
		assert_true(arena.kernel.bind_collision_burst(HERO, Ranks._earn(arena, 5, P11), Harness.HOSTILE))
		var hits := _push(arena, source, 20)
		assert_eq(hits.size(), 3 if mode == "approach" else 1)
		if mode == "approach" and hits.size() == 3:
			assert_almost_eq(hits[0].burst_at.x, 28.0, 0.000001)
			assert_eq(hits[0].burst_radius, 36.0)
			assert_eq(hits[1].components[0].incoming.native_at_scale(2), 1920)
			assert_ne(hits[1].target, hits[2].target)


func test_committed_push_survives_owner_death_without_adopting_spectator_upgrades() -> void:
	for revived: bool in [false, true]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(MOVER, 20, 0, 100))
		assert_true(arena.wall(34, -50, 50))
		assert_true(arena.add(&"killer", -60, 0, 100))
		assert_true(arena.add(&"survivor", -80, 0, 100, Harness.FRIEND))
		var powers := Ranks._earn(arena, 1, P11)
		assert_true(arena.kernel.bind_collision_burst(HERO, powers, Harness.HOSTILE))
		var held := arena.swing_action(HERO, 1, 1)
		held.displacement = RealmSweep.Point.new(20, 0)
		assert_true(arena.admit_swing(held, MOVER, 5))
		assert_true(arena.swing_from(&"killer", HERO, 1000, 2))
		assert_eq(arena.settle(2).size(), 1)
		if revived:
			assert_true(arena.kernel.revive_player(HERO, 1, CombatInstant.at_tick(3), Quantity.from_count(1), 1))
		else:
			for tick: int in range(3, 30):
				var offer := powers.read_offer(powers.earn(tick))
				if offer.options.has(P11):
					assert_eq(powers.select(offer.ordinal, P11), RunRewardQueue.Selection.APPLIED)
					break
			assert_eq(powers.rank(P11), 2)
		var hits := arena.settle(5)
		assert_eq(hits.size(), 2)
		if hits.size() == 2:
			assert_eq(hits[1].source_life, 1)
			assert_eq(hits[1].origin.activation, 1)
			assert_eq(hits[1].components[0].incoming.native_at_scale(0), 12)


static func _push(arena: Arena, source: StringName, dx: float) -> Array[CombatKernel.Hit]:
	var action := arena.swing_action(source, 1, 1)
	action.displacement = RealmSweep.Point.new(dx, 0)
	if not arena.admit_swing(action, MOVER, 1):
		return []
	return arena.settle(1)
