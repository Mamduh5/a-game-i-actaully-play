extends GutTest

const Arena := preload("res://tests/unit/test_starter_combat.gd").Arena
const PowerRanks := preload("res://tests/unit/test_sketch_familiar.gd")
const HERO := &"hero"
const FOE := &"foe"
const P12 := StarterCombatRules.REPRISAL_PULSE


func test_reprisal_posts_once_on_full_absorption_and_reaches_clear_creatures() -> void:
	for rank: int in [0, 1, 2]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(FOE, 24, 0, 100))
		assert_true(arena.geometry.add_circle(FOE, 1, RealmSweep.Point.new(24, 2), 3.0, 1))
		assert_true(arena.add(&"open", 5, 30, 100))
		assert_true(arena.add(&"covered", 40, 12, 100))
		assert_true(arena.add(&"outside", 52, 0, 100))
		assert_true(arena.add(&"ally", 0, -18, 100, 4))
		assert_true(arena.wall(30, 5, 24))
		var rewards := PowerRanks._earn(arena, rank, P12)
		assert_eq(rewards.rank(P12), rank)
		assert_true(arena.kernel.bind_reprisal(HERO, rewards, arena.rules, 1))
		var ward := CombatAction.BarrierGrant.new()
		ward.id = &"test_ward"
		ward.mask = CombatAction.Damage.PHYSICAL | CombatAction.Damage.MAGICAL
		ward.capacity = Quantity.from_count(40)
		assert_true(arena.swing_from(HERO, FOE, 0, 1, true, ward))
		assert_eq(arena.settle(1).size(), 1)
		assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
		assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.MAGICAL, CombatantState.Defense.new()))
		var attack := arena.swing_action(FOE, 12, 2)
		var magic := CombatAction.Component.new()
		magic.kind = CombatAction.Damage.MAGICAL
		magic.base = Quantity.from_count(8)
		attack.components.append(magic)
		assert_true(arena.admit_swing(attack, HERO, 2))
		var hits := arena.settle(2)
		assert_eq(hits.size(), 1 if rank == 0 else 3)
		assert_eq(arena.hp(HERO).native_at_scale(0), 100)
		var remaining := arena.layer(&"test_ward")
		assert_not_null(remaining)
		if remaining != null:
			assert_eq(remaining.pool.amount.native_at_scale(0), 20)
		var damage: int = [0, 8, 12][rank]
		assert_eq(arena.hp(FOE).native_at_scale(0), 100 - damage)
		assert_eq(arena.hp(&"open").native_at_scale(0), 100 - damage)
		for recipient: StringName in [&"covered", &"outside", &"ally"]:
			assert_eq(arena.hp(recipient).native_at_scale(0), 100)
		if hits.size() == 3:
			assert_not_null(hits[0].reprisal_at)
			assert_eq(hits[0].reprisal_radius, 48.0)
			for hit: CombatKernel.Hit in hits.slice(1):
				assert_eq(hit.family, P12)
				assert_eq(hit.parent, hits[0].event)
				assert_eq(hit.origin.owner, HERO)
				assert_eq(hit.components[0].kind, CombatAction.Damage.MAGICAL)


func test_expanding_wrath_counts_hits_during_cooldown_and_decays_independently_of_damage() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 24, 0, 1000))
	assert_true(arena.add(&"edge", 70, 0, 1000))
	assert_true(arena.kernel.bind_reprisal(HERO, PowerRanks._earn(arena, 5, P12), arena.rules, 1))
	var expected := {1: 48.0, 2: 0.0, 3: 0.0, 61: 72.0, 121: 72.0, 361: 64.0, 841: 48.0}
	for tick: int in [1, 2, 3, 61, 121, 361, 841]:
		assert_true(arena.swing_from(FOE, HERO, 1, tick))
		var hits := arena.settle(tick)
		assert_eq(hits[0].reprisal_radius, expected[tick])
		var reached_edge := hits.any(func(hit: CombatKernel.Hit) -> bool: return hit.family == P12 and hit.target == &"edge")
		assert_eq(reached_edge, tick in [61, 121])
	assert_true(arena.swing_from(FOE, HERO, 1000, 842))
	assert_eq(arena.settle(842).size(), 1)
	assert_true(arena.kernel.revive_player(HERO, 1, CombatInstant.at_tick(843), Quantity.from_count(1), 1))
	assert_true(arena.swing_from(FOE, HERO, 1, 901))
	assert_eq(arena.settle(901)[0].reprisal_radius, 48.0)


func test_proportional_wrath_counts_only_settled_loss_on_the_triggering_hit() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 20, 0, 100))
	var ward := CombatAction.BarrierGrant.new()
	ward.id = &"wrath-ward"
	ward.mask = CombatAction.Damage.PHYSICAL
	ward.capacity = Quantity.from_count(4)
	assert_true(arena.swing_from(HERO, FOE, 0, 1, true, ward))
	assert_eq(arena.settle(1).size(), 1)
	var armor := CombatantState.Defense.new()
	armor.rating = Quantity.from_count(100)
	assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, armor))
	var immunity := CombatantState.Defense.new()
	immunity.immune = true
	assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.MAGICAL, immunity))
	var rewards := PowerRanks._earn(arena, 3, P12, {&"base_damage": 2500})
	assert_true(arena.kernel.bind_reprisal(HERO, rewards, arena.rules, 1))
	var attack := arena.swing_action(FOE, 19, 2)
	var magic := CombatAction.Component.new()
	magic.kind = CombatAction.Damage.MAGICAL
	magic.base = Quantity.from_count(1000)
	attack.components.append(magic)
	assert_true(arena.admit_swing(attack, HERO, 2))
	var hits := arena.settle(2)
	assert_eq(hits.size(), 2)
	if hits.size() == 2:
		assert_eq(hits[0].components[0].hp_removed.compare(Quantity.from_count(55, 1)), 0)
		assert_eq(hits[0].components[0].barriers[0].absorbed.native_at_scale(0), 4)
		assert_eq(hits[1].components[0].incoming.compare(Quantity.from_count(16425, 3)), 0)


func test_proportional_wrath_caps_a_large_hit_and_excludes_lethal_overkill() -> void:
	for remaining: int in [100, 3]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(FOE, 20, 0, 100))
		assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
		if remaining < 100:
			assert_true(arena.swing_from(FOE, HERO, 100 - remaining, 1))
			assert_eq(arena.settle(1).size(), 1)
		assert_true(arena.kernel.bind_reprisal(HERO, PowerRanks._earn(arena, 4, P12), arena.rules, 1))
		assert_true(arena.swing_from(FOE, HERO, 1000, 2))
		var hits := arena.settle(2)
		assert_eq(hits.size(), 2)
		if hits.size() == 2:
			assert_eq(hits[0].components[0].hp_removed.native_at_scale(0), remaining)
			assert_eq(hits[1].components[0].incoming.native_at_scale(2), 2100 if remaining == 100 else 1254)


func test_reprisal_cooldown_starts_with_the_first_eligible_posting_in_claim_order() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"a", 20, 0, 100))
	assert_true(arena.add(&"z", 30, 0, 100))
	assert_true(arena.kernel.bind_reprisal(HERO, PowerRanks._earn(arena, 1, P12), arena.rules, 1))
	assert_true(arena.swing_from(&"a", HERO, 10, 1, false))
	assert_eq(arena.settle(1).size(), 1)
	assert_true(arena.swing_from(&"a", HERO, 0, 2))
	assert_eq(arena.settle(2).size(), 1)
	assert_true(arena.swing_from(&"a", HERO, 12, 3))
	var preferred := arena.swing_action(&"z", 12, 3)
	preferred.origin.priority = 1
	assert_true(arena.admit_swing(preferred, HERO, 3))
	var hits := arena.settle(3)
	assert_eq(hits.size(), 4)
	if hits.size() == 4:
		assert_eq(hits[0].source, &"z")
		assert_not_null(hits[0].reprisal_at)
		assert_null(hits[1].reprisal_at)
		assert_eq(hits[2].parent, hits[0].event)
		assert_eq(hits[3].parent, hits[0].event)
	assert_true(arena.swing_from(&"a", HERO, 10, 62))
	assert_eq(arena.settle(62).size(), 1)
	assert_true(arena.swing_from(&"a", HERO, 10, 63))
	assert_eq(arena.settle(63).size(), 3)
	assert_eq(arena.hp(&"a").native_at_scale(0), 84)


func test_lethal_hostile_hit_retaliates_before_the_terminal_decision() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 20, 0, 8))
	assert_true(arena.kernel.bind_reprisal(HERO, PowerRanks._earn(arena, 1, P12), arena.rules, 1))
	assert_true(arena.kernel.configure_terminal(FOE, [HERO]))
	assert_true(arena.swing_from(FOE, HERO, 1_000, 1))
	var now := CombatInstant.at_tick(1)
	var draft := arena.kernel.resolve_next(now, 1)
	assert_eq(draft.result, CombatKernel.Result.YIELDED)
	assert_true(draft.hits.is_empty())
	assert_eq(arena.hp(HERO).native_at_scale(0), 100)
	assert_null(arena.kernel.actor_snapshot(HERO).last_reprisal)
	var closed := arena.kernel.resolve_next(now)
	assert_eq(closed.result, CombatKernel.Result.CLOSED)
	assert_eq(closed.terminal, CombatKernel.Terminal.VICTORY)
	assert_eq(closed.eliminations.size(), 2)
	assert_eq(arena.hp(HERO).native_at_scale(0), 0)
	assert_eq(arena.hp(FOE).native_at_scale(0), 0)


func test_reprisal_keeps_prepared_damage_and_uses_live_magical_defense() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 20, 0, 100))
	assert_true(arena.add(&"immune", 20, 18, 100))
	var defense := CombatantState.Defense.new()
	defense.immune = true
	assert_true(arena.kernel.set_defense(&"immune", 1, CombatAction.Damage.MAGICAL, defense))
	var rewards := PowerRanks._earn(arena, 1, P12, {&"base_damage": 2500})
	assert_true(arena.kernel.bind_reprisal(HERO, rewards, arena.rules, 1))
	assert_true(arena.swing_from(FOE, HERO, 12, 1))
	assert_eq(arena.settle(1).size(), 3)
	assert_eq(arena.hp(FOE).native_at_scale(0), 90)
	assert_eq(arena.hp(&"immune").native_at_scale(0), 100)


func test_lethal_self_payment_does_not_trigger_reprisal() -> void:
	var arena := Arena.new(&"W01", &"H07", false, &"", &"", {&"H07": true})
	assert_true(arena.add(FOE, 20, 0, 100))
	assert_true(arena.kernel.set_defense(HERO, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
	assert_true(arena.swing_from(FOE, HERO, 75, 1))
	assert_eq(arena.settle(1).size(), 1)
	assert_true(arena.kernel.bind_reprisal(HERO, PowerRanks._earn(arena, 1, P12), arena.rules, 1))
	assert_true(arena.combat.advance(1))
	assert_eq(arena.combat.try_manual(2, RealmSweep.Point.new(20, 0)), StarterCombat.Attempt.COMMITTED)
	assert_true(arena.settle(2).is_empty())
	assert_eq(arena.hp(HERO).native_at_scale(0), 0)
	assert_eq(arena.hp(FOE).native_at_scale(0), 100)
	assert_null(arena.kernel.actor_snapshot(HERO).last_reprisal)
