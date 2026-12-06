extends GutTest

const Arena := preload("res://tests/unit/test_starter_combat.gd").Arena
const PowerRanks := preload("res://tests/unit/test_sketch_familiar.gd")
const HERO := &"hero"


func test_prepared_offense_changes_link_reactivation_without_changing_pulses_or_lifetime() -> void:
	for upgraded: bool in [false, true]:
		var upgrades: Dictionary[StringName, int] = {&"manual_cooldown_recovery": 2500}
		if upgraded:
			upgrades[&"base_damage"] = 2500
			upgrades[&"automatic_attack_frequency"] = 2500
		var arena := Arena.new(&"W01")
		assert_true(arena.add(&"foe", 45, 0, 200))
		var rewards := PowerRanks._earn(arena, 1, &"P14", upgrades)
		var tether := ArcaneTether.create(&"hero", rewards, arena.kernel, arena.geometry, 1, 2)
		var contacts: Array[int] = []
		for tick: int in range(1, 137):
			assert_true(tether.advance(tick, arena.candidates))
			for hit: CombatKernel.Hit in arena.settle(tick):
				contacts.append(tick)
				assert_eq(hit.components[0].hp_removed.native_at_scale(0), 10 if upgraded else 8)
			if tick == 90 or tick == 91:
				assert_eq(tether.visible_segment().size(), 2 if tick == 90 else 0)
		assert_eq(contacts, [16, 31, 46, 61, 76, 91, 112, 127] if upgraded else [16, 31, 46, 61, 76, 91, 136])


func test_rank_five_contacts_follow_endpoints_and_losing_one_interval_resets_only_that_enemy() -> void:
	var arena := Arena.new(&"W01")
	assert_false(&"P14" in RunPreparation.available(arena.catalog, CatalogEntry.Kind.POWER, {}))
	assert_true(arena.add(&"first", 20, 0, 500))
	assert_true(arena.add(&"last", 140, 0, 500))
	assert_true(arena.add(&"visitor", 80, 7, 500, 1, false))
	var tether := ArcaneTether.create(&"hero", PowerRanks._earn(arena, 5, &"P14"), arena.kernel, arena.geometry, 1, 2)
	var visitor: Array[int] = []
	var first: Array[int] = []
	for tick: int in range(1, 93):
		if tick == 46:
			assert_true(arena.move(&"last", 140, 60))
		if tick == 61:
			assert_true(arena.move(&"visitor", 80, 29))
		assert_true(tether.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.target == &"visitor":
				visitor.append(hit.components[0].hp_removed.native_at_scale(0))
			if hit.target == &"first":
				first.append(hit.components[0].hp_removed.native_at_scale(0))
	assert_eq(visitor, [16, 20, 16, 20, 24])
	assert_eq(first, [16, 20, 24, 28, 32, 32])
	assert_true(tether.endpoints().is_empty())


func test_stationary_anchor_and_obstructed_pulse_keep_original_cadence() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"first", 45, 0, 200))
	var tether := ArcaneTether.create(&"hero", PowerRanks._earn(arena, 1, &"P14"), arena.kernel, arena.geometry, 1, 2)
	var ticks: Array[int] = []
	for tick: int in range(1, 48):
		if tick == 10:
			assert_true(arena.move(&"first", 55, 0))
		if tick == 31:
			assert_true(arena.wall(30, -10, 10))
		if tick == 46:
			assert_true(arena.geometry.remove_mutable(&"wall", 0))
		assert_true(tether.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in arena.settle(tick):
			ticks.append(tick)
			assert_eq(hit.target, &"first")
			assert_eq(hit.components[0].hp_removed.native_at_scale(0), 8)
		assert_eq(tether.endpoints()[1].x, 13.0)
		assert_eq(tether.visible_segment().size(), 0 if tick >= 31 and tick < 46 else 2)
	assert_eq(ticks, [16, 46])


func test_a_single_reconnection_preserves_lifetime_and_refuses_a_second_replacement() -> void:
	var arena := Arena.new(&"W01")
	for target: Array in [[&"first", 20], [&"lost", 80], [&"next", 100], [&"spare", 110]]:
		assert_true(arena.add(target[0], target[1], 0, 200))
	var tether := ArcaneTether.create(&"hero", PowerRanks._earn(arena, 2, &"P14"), arena.kernel, arena.geometry, 1, 2)
	var pulse_ticks: Array[int] = []
	for tick: int in range(1, 93):
		if tick == 10 or tick == 25:
			assert_true(arena.swing_from(&"hero", &"lost" if tick == 10 else &"next", 300, tick))
		assert_true(tether.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.family == &"P14" and hit.target == &"first":
				pulse_ticks.append(tick)
		if tick == 12:
			assert_eq(tether.endpoints()[1].x, 100.0)
	assert_eq(pulse_ticks, [16])
	assert_true(tether.endpoints().is_empty())


func test_tether_echo_captures_the_paid_pulse_geometry_and_checks_current_cover() -> void:
	for screen: bool in [false, true]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(&"first", 20, 0, 500))
		assert_true(arena.add(&"last", 100, 0, 500))
		assert_true(arena.add(&"visitor", 60, 100, 500, 1, false))
		var tether := _make_echo(arena, 5, 3)
		var original: Array[int] = []
		var copies: Array[int] = []
		for tick: int in range(1, 93):
			if tick == 12:
				assert_true(arena.move(&"first", 28, 0))
			if tick == 35:
				assert_true(arena.move(&"first", 28, 50))
				assert_true(arena.move(&"last", 100, 50))
				assert_true(arena.move(&"visitor", 60, 0))
				if screen:
					assert_true(arena.wall(70, -20, 20))
			assert_true(tether.advance(tick, arena.candidates), "tick %d" % tick)
			var cues := tether.echo_cues()
			assert_eq(cues.size(), 1 if tick == 40 and not screen else 0)
			if not cues.is_empty():
				assert_eq(cues[0].position.x, 28.0)
				assert_eq(cues[0].position.y, 0.0)
				assert_eq(cues[0].reach, 72.0)
			for hit: CombatKernel.Hit in _settle_tether(arena, tether, tick):
				assert_eq(hit.origin.activation, 1)
				if hit.origin.source_slot == ArcaneTether.SLOT:
					if hit.target == &"first":
						original.append(tick)
				else:
					assert_eq(hit.origin.source_slot, WeaponEchoStrike.TETHER_COPY_SLOT)
					assert_eq(hit.target, &"visitor")
					assert_eq(hit.components[0].hp_removed.native_at_scale(2), 1040)
					copies.append(tick)
		assert_eq(original, [16, 31, 46, 61, 76, 91])
		assert_eq(copies, [] if screen else [40])


func test_adaptive_tether_echo_keeps_first_position_and_aims_at_clear_known_hostile() -> void:
	for rank: int in [1, 5]:
		var arena := Arena.new(&"W01")
		assert_true(arena.add(&"first", 20, 0, 200))
		assert_true(arena.add(&"last", 100, 0, 200))
		var tether := _make_echo(arena, 1, rank)
		var copies: Array[StringName] = []
		for tick: int in range(1, 44):
			if tick == 32:
				assert_true(arena.move(&"first", 20, 250))
				assert_true(arena.move(&"last", 100, 250))
				assert_true(arena.add(&"clear", 20, 70, 200))
				assert_true(arena.add(&"unknown", 20, -40, 200, 1, false))
				assert_true(arena.add(&"covered", -10, 0, 200))
				assert_true(arena.wall(0, -12, 12))
			assert_true(tether.advance(tick, arena.candidates), "tick %d" % tick)
			if tick == 40:
				assert_eq(tether.echo_cues().size(), 1)
				var cue := tether.echo_cues()[0]
				assert_eq(cue.position.x, 20.0)
				assert_eq(cue.position.y, 0.0)
				assert_eq(cue.heading.x, 0.0 if rank == 5 else 1.0)
				assert_eq(cue.heading.y, 1.0 if rank == 5 else 0.0)
			for hit: CombatKernel.Hit in _settle_tether(arena, tether, tick):
				if hit.origin.source_slot == WeaponEchoStrike.TETHER_COPY_SLOT:
					assert_eq(hit.components[0].hp_removed.native_at_scale(2), 560)
					copies.append(hit.target)
		assert_eq(copies, [&"clear"] if rank == 5 else [])


func test_final_paid_pulse_can_qualify_after_original_link_expires() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"first", 20, 0, 100))
	assert_true(arena.add(&"last", 100, 0, 100))
	var tether := _make_echo(arena, 1, 1)
	assert_true(arena.wall(60, -20, 20))
	var first_hits: Array[int] = []
	for tick: int in range(1, 121):
		if tick == 91:
			assert_true(arena.geometry.remove_mutable(&"wall", 0))
		assert_true(tether.advance(tick, arena.candidates), "tick %d" % tick)
		for hit: CombatKernel.Hit in _settle_tether(arena, tether, tick):
			if hit.target == &"first":
				assert_eq(hit.origin.activation, 1)
				first_hits.append(tick)
		if tick >= 91:
			assert_true(tether.visible_segment().is_empty())
	assert_eq(first_hits, [91, 115])


func test_shard_and_tether_each_reserve_an_echo_from_the_same_closed_group() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(&"first", 185, 0, 200))
	assert_true(arena.add(&"last", 185, 40, 200))
	var rewards := _echo_rewards(arena, 1, 1, true)
	var tether := ArcaneTether.create(HERO, rewards, arena.kernel, arena.geometry, 1, 2)
	var shard := RicochetShard.create(HERO, rewards, arena.kernel, arena.geometry, 1, 2)
	var originals := {}
	var copies := {}
	var shared_groups := 0
	for tick: int in range(1, 59):
		assert_true(shard.advance(tick, arena.candidates))
		assert_true(tether.advance(tick, arena.candidates))
		var now := CombatInstant.at_tick(tick)
		var next := arena.kernel.next_due()
		while next != null and next.order_against(now) != RealmCircleTime.Order.AFTER:
			var wave := arena.kernel.resolve_next(now)
			assert_eq(wave.result, CombatKernel.Result.CLOSED)
			if wave.due.tick == 16:
				shared_groups += 1
				assert_eq(wave.hits.size(), 3)
			shard.observe_closed_group(wave)
			tether.observe_closed_group(wave)
			for hit: CombatKernel.Hit in wave.hits:
				if hit.target != &"first":
					continue
				var slot := hit.origin.source_slot
				var amount: int = hit.components[0].hp_removed.native_at_scale(0)
				assert_eq(hit.origin.activation, 1)
				if wave.due.tick == 16:
					originals[slot] = amount
				if WeaponEchoStrike.is_copy_origin(hit.family, slot):
					assert_false(copies.has(slot))
					assert_eq(hit.origin.committed_at.tick, 40)
					copies[slot] = [wave.due.tick, amount]
			next = arena.kernel.next_due()
		arena.kernel.advance_survival(now)
	assert_eq(shared_groups, 1)
	assert_eq(originals, {ArcaneTether.SLOT: 8, RicochetShard.SLOT: 10})
	assert_eq(copies, {WeaponEchoStrike.TETHER_COPY_SLOT: [40, 4], WeaponEchoStrike.RICOCHET_COPY_SLOT: [55, 5]})


func _make_echo(arena: Arena, tether_rank: int, echo_rank: int) -> ArcaneTether:
	var rewards := _echo_rewards(arena, tether_rank, echo_rank)
	return ArcaneTether.create(HERO, rewards, arena.kernel, arena.geometry, 1, 2)


func _echo_rewards(arena: Arena, tether_rank: int, echo_rank: int, with_shard: bool = false) -> RunRewardQueue:
	var power := ArcaneTether.FAMILY
	var echo := StarterCombat.ECHO_STRIKE
	var slots: Array[StringName] = [power, echo]
	var unlocked: Dictionary[StringName, bool] = {power: true, echo: true}
	var ranks: Dictionary[StringName, int] = {power: tether_rank, echo: echo_rank}
	if with_shard:
		slots.append(RicochetShard.FAMILY)
		unlocked[RicochetShard.FAMILY] = true
		ranks[RicochetShard.FAMILY] = 1
	var populated := slots.size()
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	for i: int in range(populated, slots.size()):
		slots[i] = &""
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, unlocked)
	var rewards := RunRewardQueue.begin(prep, RunRandom.new(17), HERO)
	for selected: StringName in ranks:
		var rank := ranks[selected]
		for tick: int in range(64):
			if rewards.rank(selected) == rank:
				break
			var offer := rewards.read_offer(rewards.earn(tick))
			if offer.options.has(selected):
				assert_eq(rewards.select(offer.ordinal, selected), RunRewardQueue.Selection.APPLIED)
		assert_eq(rewards.rank(selected), rank)
	return rewards


static func _settle_tether(arena: Arena, tether: ArcaneTether, tick: int) -> Array[CombatKernel.Hit]:
	var results: Array[CombatKernel.Hit] = []
	var now := CombatInstant.at_tick(tick)
	var next := arena.kernel.next_due()
	while next != null and next.order_against(now) != RealmCircleTime.Order.AFTER:
		var wave := arena.kernel.resolve_next(now)
		if wave.result == CombatKernel.Result.INTERRUPTED:
			return []
		arena.combat.observe_closed_group(wave)
		tether.observe_closed_group(wave)
		results.append_array(wave.hits)
		next = arena.kernel.next_due()
	arena.kernel.advance_survival(now)
	return results
