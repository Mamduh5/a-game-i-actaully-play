extends GutTest

const StarterHarness := preload("res://tests/unit/test_starter_combat.gd")
const Arena := StarterHarness.Arena
const P16 := StarterCombatRules.LINGERING_ESSENCE
const HERO := &"hero"
const TARGET := &"aim"
const COMMITTED := StarterCombat.Attempt.COMMITTED


func test_ranks_extend_owned_bleed_and_chill_from_their_authored_lifetimes() -> void:
	for rank: int in range(6):
		var arena := Arena.new(&"W01")
		var rewards := _equip(arena, &"W01", [&"R01", &"R05"])
		_learn(rewards, rank)
		assert_true(arena.add(TARGET, 30, 0, 1000))
		assert_eq(arena.attack(1), COMMITTED)
		var hits := arena.settle(1)
		assert_eq(hits.size(), 1)
		var bleed: CombatBleedLedger = arena.kernel._bleeds.get(TARGET)
		assert_not_null(bleed)
		if hits.size() != 1 or bleed == null:
			continue
		var bleed_last: int = 1 + [180, 225, 270, 270, 315, 315][rank]
		assert_true(bleed.capture(CombatInstant.at_tick(bleed_last)).has_owner(hits[0].origin))
		assert_false(bleed.capture(CombatInstant.at_tick(bleed_last + 1)).has_owner(hits[0].origin))
		var chill_last: int = 1 + [120, 150, 180, 180, 210, 210][rank]
		assert_true(arena.kernel.is_chilled(TARGET, chill_last))
		assert_false(arena.kernel.is_chilled(TARGET, chill_last + 1))


func test_burn_refresh_extends_lifetime_without_resetting_phase_or_origin() -> void:
	var arena := Arena.new(&"W01")
	var rewards := _equip(arena, &"W01", [&"R04", &""])
	_learn(rewards, 2)
	var base := arena.rules.burn_application([])
	var extended := arena.rules.burn_application([], 2)
	assert_eq(extended.duration, 270)
	assert_eq(extended.period, base.period)
	assert_eq(extended.offense.base.compare(base.offense.base), 0)
	assert_eq(extended.growth.compare(base.growth), 0)
	assert_eq(extended.cap.compare(base.cap), 0)
	assert_true(arena.add(TARGET, 30, 0, 1000))
	assert_eq(arena.attack(1), COMMITTED)
	assert_eq(arena.settle(1).size(), 1)
	_assert_burn_tick(arena, 61)
	assert_eq(arena.attack(62), COMMITTED)
	assert_eq(arena.settle(62).size(), 1)
	for tick: int in [121, 181, 241, 301]:
		assert_true(arena.settle(tick - 1).is_empty())
		_assert_burn_tick(arena, tick)
	assert_true(arena.settle(332).is_empty())
	assert_null(arena.kernel.next_due())


func test_final_resonance_posts_once_on_natural_expiry_across_a_yield() -> void:
	var arena := Arena.new(&"W01")
	_learn(_equip(arena, &"W01", [&"R04", &""]), 5)
	assert_true(arena.add(TARGET, 30, 0, 1000))
	assert_eq(arena.attack(1), COMMITTED)
	assert_eq(arena.settle(1).size(), 1)
	for tick: int in [61, 121, 181, 241, 301]:
		_assert_burn_tick(arena, tick)
	var now := CombatInstant.at_tick(316)
	var before := arena.hp(TARGET)
	assert_eq(arena.kernel.resolve_next(now, 1).result, CombatKernel.Result.YIELDED)
	assert_eq(arena.hp(TARGET).compare(before), 0)
	var result := arena.kernel.resolve_next(now, 1)
	assert_eq(result.result, CombatKernel.Result.CLOSED)
	_assert_resonance(result.hits, 14)
	assert_null(arena.kernel.next_due())


func test_final_resonance_waits_for_exact_expiry_refresh_and_caps_the_damage() -> void:
	var arena := Arena.new(&"W01")
	_learn(_equip(arena, &"W01", [&"R04", &""]), 5)
	assert_true(arena.add(TARGET, 30, 0, 1000))
	assert_eq(arena.attack(1), COMMITTED)
	arena.settle(1)
	arena.settle(315)
	assert_eq(arena.attack(316), COMMITTED)
	var refreshed := arena.settle(316)
	assert_eq(refreshed.size(), 1)
	assert_eq(refreshed[0].family, &"W01")
	arena.settle(630)
	_assert_resonance(arena.settle(631), 16)
	assert_null(arena.kernel.next_due())


func test_dead_source_and_a_late_rank_do_not_create_final_resonance() -> void:
	for dead: bool in [false, true]:
		var arena := Arena.new(&"W01")
		var rewards := _equip(arena, &"W01", [&"R04", &""])
		_learn(rewards, 5 if dead else 4)
		assert_true(arena.add(TARGET, 30, 0, 1000))
		assert_eq(arena.attack(1), COMMITTED)
		arena.settle(1)
		_learn(rewards, 5)
		if dead:
			assert_true(arena.add(&"attacker", -24, 0, 1000))
			assert_true(arena.swing_from(&"attacker", HERO, 1000, 2))
			arena.settle(2)
			assert_eq(arena.hp(HERO).sign_value, 0)
		for tick: int in [61, 121, 181, 241, 301]:
			_assert_burn_tick(arena, tick)
		assert_true(arena.settle(316).is_empty())
		assert_null(arena.kernel.next_due())


func _assert_resonance(hits: Array[CombatKernel.Hit], damage: int) -> void:
	assert_eq(hits.size(), 1)
	if hits.size() == 1:
		assert_eq(hits[0].family, CombatBurn.FINAL_RESONANCE)
		assert_eq(hits[0].origin.owner, HERO)
		assert_eq(hits[0].origin.activation, 1)
		assert_eq(hits[0].components[0].hp_removed.native_at_scale(0), damage)


func test_rank_learned_after_bow_launch_preserves_committed_bleed_offer() -> void:
	var arena := Arena.new(&"W02")
	var slots := _candidate_slots()
	assert_null(RunPreparation.select(arena.catalog, &"H01", &"W02", [&"R01", &""], slots, {}))
	var rewards := _equip(arena, &"W02", [&"R01", &""])
	assert_eq(rewards.rank(P16), 0, "Permanent ownership does not prelearn the run power.")
	assert_true(arena.add(TARGET, 80, 0, 1000))
	assert_eq(arena.attack(1), COMMITTED)
	_learn(rewards, 1)
	for tick: int in range(1, 14):
		assert_true(arena.combat.advance(tick))
		var due := arena.kernel.next_due()
		var hits := arena.settle(tick)
		if hits.is_empty():
			continue
		assert_eq(hits[0].family, &"W02")
		var bleed: CombatBleedLedger = arena.kernel._bleeds.get(TARGET)
		assert_not_null(bleed)
		if bleed != null:
			assert_true(bleed.capture(due.after_ticks(180)).has_owner(hits[0].origin))
			assert_false(bleed.capture(due.after_ticks(181)).has_owner(hits[0].origin))
		return
	fail_test("The committed Bow shot never hit the target.")


func test_bloodfire_keeps_the_duration_sampled_at_elimination_and_its_original_pulse_spacing() -> void:
	for rank: int in range(3):
		var arena := Arena.new(&"W01")
		var rewards := _equip(arena, &"W01", [&"R01", &"R04"])
		assert_true(arena.add(TARGET, 30, 0, 30))
		assert_eq(arena.attack(1), COMMITTED)
		assert_eq(arena.settle(1).size(), 1)
		_learn(rewards, rank)
		assert_true(arena.swing_from(HERO, TARGET, 20, 2))
		assert_eq(arena.settle(2).size(), 1)
		var fields := arena.kernel.bloodfire_cues(HERO, StarterHarness.REALM)
		var expiry: int = 2 + [90, 112, 135][rank]
		assert_eq(fields.size(), 1)
		if fields.size() != 1:
			continue
		assert_eq([fields[0].began, fields[0].ends, fields[0].radius], [2, expiry, 28.0])
		_learn(rewards, 2)
		assert_true(arena.add(&"witness", 45, 0, 100))
		var pulses: Array[int] = []
		for tick: int in range(3, expiry + 2):
			for hit: CombatKernel.Hit in arena.settle(tick):
				pulses.append(tick)
				assert_eq(hit.target, &"witness")
				assert_eq(hit.family, StarterCombatRules.BLOODFIRE)
				assert_eq(hit.origin.owner, HERO)
				assert_eq(hit.components[0].hp_removed.native_at_scale(0), 5)
		assert_eq(pulses, [32, 62, 92, 122] if rank == 2 else [32, 62, 92])
		assert_eq(arena.hp(&"witness").native_at_scale(0), 80 if rank == 2 else 85)
		assert_true(arena.kernel.bloodfire_cues(HERO, StarterHarness.REALM).is_empty())
		assert_null(arena.kernel.next_due())


func test_bloodfire_resonance_rechecks_cover_and_ground_at_natural_expiry_after_a_yield() -> void:
	var arena := Arena.new(&"W01")
	_open_ranked_bloodfire(arena, 5)
	assert_true(arena.add(&"reached", 45, 10, 100))
	assert_true(arena.add(&"covered", 49, -10, 100))
	assert_true(arena.add(&"flying", 35, -14, 100, StarterHarness.HOSTILE, true, &"", 0.0, 1.0, false))
	for tick: int in [32, 62, 92, 122, 152]:
		var pulses := arena.settle(tick).filter(func(hit: CombatKernel.Hit) -> bool: return hit.dealt_hostile_damage())
		assert_eq(pulses.size(), 2)
		for hit: CombatKernel.Hit in pulses:
			assert_eq(hit.family, StarterCombatRules.BLOODFIRE)
	assert_true(arena.wall(42, -18, 0))
	var due := CombatInstant.at_tick(159)
	assert_eq(arena.kernel.resolve_next(due, 1).result, CombatKernel.Result.YIELDED)
	assert_eq(arena.hp(&"reached").native_at_scale(0), 75)
	assert_eq(arena.kernel.bloodfire_cues(HERO, StarterHarness.REALM).size(), 1)
	var expired := arena.kernel.resolve_next(due, 1)
	assert_eq(expired.result, CombatKernel.Result.CLOSED)
	var resonant := expired.hits.filter(func(hit: CombatKernel.Hit) -> bool: return hit.dealt_hostile_damage())
	assert_eq(resonant.size(), 1)
	if resonant.size() == 1:
		var hit: CombatKernel.Hit = resonant[0]
		assert_eq(hit.family, CombatBurn.FINAL_RESONANCE)
		assert_eq(hit.target, &"reached")
		assert_eq(hit.origin.owner, HERO)
		assert_eq(hit.origin.activation, 2)
		assert_eq(hit.components[0].hp_removed.native_at_scale(6), 4361111)
	assert_eq(arena.hp(&"reached").native_at_scale(6), 70638889)
	assert_eq(arena.hp(&"covered").native_at_scale(0), 75)
	assert_eq(arena.hp(&"flying").native_at_scale(0), 100)
	assert_true(arena.settle(160).is_empty())
	assert_true(arena.kernel.bloodfire_cues(HERO, StarterHarness.REALM).is_empty())
	assert_null(arena.kernel.next_due())


func test_bloodfire_final_hit_requires_a_frozen_rank_and_the_original_live_visit() -> void:
	for control: String in ["late-rank", "owner-down", "left-and-returned"]:
		var arena := Arena.new(&"W01")
		var rewards := _open_ranked_bloodfire(arena, 4 if control == "late-rank" else 5)
		_learn(rewards, 5)
		assert_true(arena.add(&"witness", 45, 0, 100))
		for tick: int in [32, 62, 92, 122, 152]:
			assert_eq(arena.settle(tick).size(), 1)
		if control == "owner-down":
			assert_true(arena.swing_from(&"witness", HERO, 1000, 159))
			var hits := arena.settle(159)
			assert_eq(hits.size(), 1)
			assert_eq(arena.hp(HERO).sign_value, 0)
		else:
			if control == "left-and-returned":
				var away := RealmGeometry.new(&"other")
				var at := RealmSweep.Point.new(0, 0)
				assert_true(arena.kernel.attach_geometry(away, StarterHarness.BLOCKER))
				assert_true(arena.kernel.transfer_player(HERO, 1, arena.geometry, away, at))
				assert_true(arena.kernel.transfer_player(HERO, 1, away, arena.geometry, at))
			assert_true(arena.settle(159).is_empty())
		assert_eq(arena.hp(&"witness").native_at_scale(0), 75)
		assert_true(arena.kernel.bloodfire_cues(HERO, StarterHarness.REALM).is_empty())
		assert_null(arena.kernel.next_due())


func test_bloodfire_final_elimination_cannot_start_another_field() -> void:
	var arena := Arena.new(&"W01")
	_open_ranked_bloodfire(arena, 5)
	assert_true(arena.geometry.remove_mutable(TARGET, 0))
	assert_true(arena.add(&"primed", 45, 0, 100))
	arena.settle(132)
	assert_eq(arena.attack(133), COMMITTED)
	var priming := arena.settle(133)
	assert_eq(priming.size(), 1)
	if priming.size() == 1:
		var at := CombatInstant.at_tick(159)
		var origin := priming[0].origin
		assert_true(arena.kernel._bleeds[&"primed"].capture(at).has_owner(origin))
		assert_true(arena.kernel._burns[&"primed"].values()[0].active_for(origin, at, true))
	arena.settle(152)
	var hp: int = arena.hp(&"primed").native_at_scale(0)
	assert_true(arena.swing_from(HERO, &"primed", hp - 3, 158))
	arena.settle(158)
	assert_eq(arena.hp(&"primed").native_at_scale(0), 3)
	var expired := arena.settle(159)
	assert_eq(expired.size(), 1)
	if expired.size() == 1:
		assert_true(expired[0].eliminated)
		assert_eq(expired[0].family, CombatBurn.FINAL_RESONANCE)
	assert_true(arena.kernel.bloodfire_cues(HERO, StarterHarness.REALM).is_empty())


func _open_ranked_bloodfire(arena: Arena, rank: int) -> RunRewardQueue:
	var rewards := _equip(arena, &"W01", [&"R01", &"R04"])
	_learn(rewards, rank)
	assert_true(arena.add(TARGET, 30, 0, 30))
	assert_eq(arena.attack(1), COMMITTED)
	assert_eq(arena.settle(1).size(), 1)
	assert_true(arena.swing_from(HERO, TARGET, 20, 2))
	assert_eq(arena.settle(2).size(), 1)
	var fields := arena.kernel.bloodfire_cues(HERO, StarterHarness.REALM)
	assert_eq(fields.size(), 1)
	if fields.size() == 1:
		assert_eq([fields[0].began, fields[0].ends], [2, 159])
	return rewards


func test_guardian_expiry_uses_the_ranks_owned_at_valid_placement() -> void:
	for rank: int in range(3):
		var arena := Arena.new(&"W01", SharedEssence.HERO, false, &"", &"", {SharedEssence.HERO: true})
		var rewards := _equip(arena, &"W01", [&"", &""], SharedEssence.HERO)
		_learn(rewards, rank)
		var guardian := LivingGuardian.new(arena.kernel, arena.geometry, HERO, rewards,
			SharedEssence.new(HERO, &"W01"), 0, StarterHarness.HOSTILE | StarterHarness.FRIEND)
		assert_eq(guardian.summon(1, RealmSweep.Point.new(100, 0)), COMMITTED)
		_learn(rewards, 2)
		var expiry: int = 1 + [300, 375, 450][rank]
		assert_true(guardian.advance(expiry, []))
		assert_eq(guardian.cues().size(), 1)
		if not guardian.cues().is_empty():
			assert_eq(guardian.cues()[0].ends, expiry)
		assert_true(guardian.advance(expiry + 1, []))
		assert_null(arena.kernel.actor_vitals(guardian.actor_id))
		assert_null(arena.geometry.circle_center(guardian.actor_id, 1))
		assert_null(arena.kernel.next_due())


func test_formation_keeps_the_paid_expiry_through_rank_gain_damage_and_restore() -> void:
	var floor_state := WorldExploration.create(WorldTopology.generate(3207), [HERO])
	var from := RealmSweep.Point.new(62, 153)
	assert_true(floor_state.geometry().add_circle(HERO, 0, from, 14, StarterEncounter.PLAYER_BODY))
	var rewards := _equip(Arena.new(&"W01"), &"W01", [&"", &""], LivingFormation.HERO)
	_learn(rewards, 1)
	var formation := LivingFormation.new(HERO, floor_state, rewards)
	var paid := func() -> bool: return true
	assert_true(formation.place(1, RealmSweep.Point.new(190, 133), [from], paid))
	_learn(rewards, 5)
	var ids := LivingFormation.ids(HERO, 1)
	assert_eq(floor_state.formation_span(HERO), [1, 226])
	assert_true(floor_state.damage_route_solid(ids[1], Quantity.from_count(40), null, &"fixture").destroyed)
	var saved := floor_state.checkpoint()
	var reopened := WorldExploration.restore(saved, [HERO])
	assert_not_null(reopened)
	if reopened == null:
		return
	assert_eq(reopened.checkpoint(), saved)
	assert_true(reopened.expire_formations(225))
	assert_not_null(reopened.geometry().circle_center(ids[0], 0))
	assert_null(reopened.geometry().circle_center(ids[1], 0))
	assert_true(reopened.expire_formations(226))
	assert_true(reopened.formation_span(HERO).is_empty())
	assert_null(reopened.geometry().circle_center(ids[0], 0))
	var malformed := saved.duplicate(true)
	malformed.formations[HERO][1] = 227
	assert_null(WorldExploration.restore(malformed, [HERO]))
	var refused := func() -> bool: return false
	var replacement := RealmSweep.Point.new(85, 76)
	assert_false(formation.place(121, replacement, [from], refused))
	assert_eq(floor_state.checkpoint(), saved)
	assert_true(formation.place(122, replacement, [from], paid))
	assert_eq(floor_state.formation_span(HERO), [122, 437])
	assert_null(floor_state.geometry().circle_center(ids[0], 0))
	assert_false(formation.place(RunAuthority.MAX_TICK - 314, replacement, [from], paid))
	assert_eq(floor_state.formation_span(HERO), [122, 437])


func _deployment_rewards(arena: Arena, family: StringName) -> RunRewardQueue:
	var slots := _candidate_slots()
	slots[1] = family
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {P16: true, family: true})
	var rewards := RunRewardQueue.begin(prep, RunRandom.new(17), HERO)
	for tick: int in range(20):
		var offer := rewards.read_offer(rewards.earn(tick))
		if offer.options.has(family):
			assert_eq(rewards.select(offer.ordinal, family), RunRewardQueue.Selection.APPLIED)
			break
	assert_eq(rewards.rank(family), 1)
	return rewards


func test_transmutation_freezes_its_lifetime_when_the_field_is_paid() -> void:
	for rank: int in range(3):
		var hero := StarterCombatRules.ALCHEMIST
		var arena := Arena.new(&"W01")
		var rewards := _equip(arena, &"W01", [&"", &""], hero)
		_learn(rewards, rank)
		assert_eq(arena.combat.try_manual(1, RealmSweep.Point.new(35, 0)), COMMITTED)
		_learn(rewards, 2)
		var expiry: int = 1 + [120, 150, 180][rank]
		arena.settle(expiry - 1)
		var marks: Array[CombatKernel.FieldCue] = []
		var fields := arena.kernel.transmutation_cues(HERO, StarterHarness.REALM, marks)
		assert_eq(fields.size(), 1)
		if not fields.is_empty():
			assert_eq(fields[0].ends, expiry)
		arena.settle(expiry)
		assert_false(arena.kernel.has_transmutation(HERO))
		assert_null(arena.kernel.next_due())


func test_armed_mine_accepts_exact_extended_expiry_and_refuses_the_next_step() -> void:
	for rank: int in range(3):
		for late: bool in [false, true]:
			var arena := Arena.new(&"W01")
			assert_true(arena.add(TARGET, 200, 0, 200))
			var rewards := _deployment_rewards(arena, RunicMines.FAMILY)
			_learn(rewards, rank)
			var mines := RunicMines.create(HERO, rewards, arena.kernel, arena.geometry, 1, 2)
			var expiry: int = 1 + [150, 184, 219][rank]
			var contacts: Array[int] = []
			for tick: int in range(1, expiry + 2):
				if tick == 2:
					assert_true(arena.kernel.set_player_control(HERO, 1, false))
					_learn(rewards, 2)
				if tick == expiry + int(late):
					assert_true(arena.move(TARGET, 0, 0))
				assert_true(mines.advance(tick))
				for hit: CombatKernel.Hit in arena.settle(tick):
					contacts.append(tick)
					assert_eq(hit.origin.activation, 1)
					assert_eq(hit.components[0].hp_removed.native_at_scale(0), 16)
			assert_eq(contacts, [] if late else [expiry])
			assert_true(mines.positions().is_empty())


func test_extended_link_reconnects_once_and_keeps_each_due_pulse_until_original_expiry() -> void:
	for rank: int in range(3):
		var arena := Arena.new(&"W01")
		for pair: Array in [[&"first", 25], [&"second", 55], [&"replacement", 100]]:
			assert_true(arena.add(pair[0], pair[1], 0, 500))
		var rewards := _deployment_rewards(arena, ArcaneTether.FAMILY)
		_learn(rewards, rank)
		var tether := ArcaneTether.create(HERO, rewards, arena.kernel, arena.geometry, 1, 2)
		var end: int = 1 + [90, 112, 135][rank]
		var ticks: Array[int] = []
		for tick: int in range(1, end + 2):
			if tick == 2:
				assert_true(arena.kernel.set_player_control(HERO, 1, false))
				_learn(rewards, 2)
			if tick == 84:
				assert_true(arena.swing_from(&"first", &"second", 550, tick))
			assert_true(tether.advance(tick, arena.candidates))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family == ArcaneTether.FAMILY and hit.target == &"first":
					ticks.append(tick)
					assert_eq(hit.origin.activation, 1)
					assert_eq(hit.components[0].hp_removed.native_at_scale(0), 8)
			if tick == 85:
				assert_eq(tether.endpoints()[1].x, 100.0)
			assert_eq(tether.visible_segment().size(), 2 if tick < end and tick != 84 else 0)
		assert_eq(ticks, range(16, end + 1, 15))


func test_manual_duration_is_snapshotted_before_learning_and_next_cast_uses_new_rank() -> void:
	for hero: StringName in [&"H04", &"H07"]:
		var arena := Arena.new(&"W01", hero, false, &"", &"", {hero: true})
		var rewards := _equip(arena, &"W01", [&"", &""], hero)
		var fracture := hero == &"H04"
		var id := StarterCombatRules.TIME_FRACTURE if fracture else StarterCombatRules.CRIMSON_OFFERING
		var cooldown := 240 if fracture else 360
		var point := RealmSweep.Point.new(30, 0)
		for tick: int in range(1, cooldown + 3):
			if tick == 1:
				assert_eq(arena.combat.try_manual(tick, point), COMMITTED)
				_learn(rewards, 2)
			if tick == cooldown:
				assert_eq(arena.combat.try_manual(tick, point), StarterCombat.Attempt.REJECTED)
			if tick == cooldown + 1:
				assert_eq(arena.combat.try_manual(tick, point), COMMITTED)
			assert_true(arena.combat.advance(tick))
			arena.settle(tick)
			if tick in [1, cooldown + 1]:
				var ends: Array[int] = []
				for cue: StarterCombat.Cue in arena.combat.cues():
					if cue.id == id:
						ends.append(cue.ends)
				var first_duration := 90 if fracture else 180
				var second_duration := 135 if fracture else 270
				assert_eq(ends, [tick + (first_duration if tick == 1 else second_duration)])
				if not fracture:
					assert_eq(arena.hp(HERO).native_at_scale(0), 75 if tick == 1 else 50)


func _equip(arena: Arena, weapon: StringName, runes: Array[StringName], hero: StringName = &"H01") -> RunRewardQueue:
	var ownership: Dictionary[StringName, bool] = {P16: true, &"R04": true, &"R05": true}
	ownership[hero] = true
	var prep := RunPreparation.select(arena.catalog, hero, weapon, runes, _candidate_slots(), ownership)
	var rewards := RunRewardQueue.begin(prep, RunRandom.new(17), HERO)
	var targets := StarterHarness.HOSTILE | StarterHarness.OBJECT
	arena.combat = StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
		HERO, targets, StarterHarness.HOSTILE, StarterHarness.BLOCKER, rewards)
	return rewards


static func _candidate_slots() -> Array[StringName]:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P16
	return slots


func _learn(queue: RunRewardQueue, target: int) -> void:
	for tick: int in range(1, 20):
		if queue.rank(P16) == target:
			return
		var offer := queue.read_offer(queue.earn(tick))
		if offer.options.has(P16):
			assert_eq(queue.select(offer.ordinal, P16), RunRewardQueue.Selection.APPLIED)
	assert_eq(queue.rank(P16), target)


func _assert_burn_tick(arena: Arena, tick: int) -> void:
	var hits := arena.settle(tick)
	assert_eq(hits.size(), 1)
	if hits.size() == 1:
		assert_eq(hits[0].family, CombatBurn.FAMILY)
		assert_eq(hits[0].origin.committed_at.tick, 1)
