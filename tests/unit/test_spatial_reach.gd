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


func test_adaptive_sword_retains_priority_and_skips_screened_coverage() -> void:
	for arm: int in range(3):
		var arena := Arena.new(&"W01")
		_learn(_equip(arena, &"W01"), 2 if arm == 0 else 3)
		assert_true(arena.add(&"priority", 50, 0, 100))
		assert_true(arena.add(&"neighbor", 32, 64, 100))
		if arm == 2:
			assert_true(arena.wall(16, 18, 38))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		assert_eq(arena.settle(1).size(), 2 if arm == 1 else 1)
		assert_eq(arena.hp(&"priority").native_at_scale(0), 80)
		assert_eq(arena.hp(&"neighbor").native_at_scale(0), 80 if arm == 1 else 100)
		assert_almost_eq(arena.combat.cues()[0].heading.y, sin(deg_to_rad(15.0)) if arm == 1 else 0.0, 0.000001)


func test_outer_edge_compares_eligible_lives_instead_of_the_first_shape() -> void:
	for rank: int in [4, 5]:
		var arena := Arena.new(&"W01")
		_learn(_equip(arena, &"W01"), rank)
		assert_true(arena.add(&"priority", 50, 0, 100))
		assert_true(arena.add(&"compound", 92, 0, 100))
		assert_true(arena.geometry.add_circle(&"compound", 1, RealmSweep.Point.new(73, 0), 3.0, StarterHarness.HOSTILE))
		assert_true(arena.add(&"edge", 91, -12, 100))
		assert_true(arena.add(&"outside", 110, 0, 100))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		assert_eq(arena.settle(1).size(), 3)
		assert_eq(arena.combat.weapon_target_reach(), 97.5)
		assert_eq(arena.hp(&"priority").native_at_scale(0), 80)
		assert_eq(arena.hp(&"compound").native_at_scale(0), 80)
		assert_eq(arena.hp(&"edge").native_at_scale(0), 75 if rank == 5 else 80)
		assert_eq(arena.hp(&"outside").native_at_scale(0), 100)


func test_staff_shifts_lawful_placement_and_snapshots_outer_edge() -> void:
	for rank: int in [2, 3, 4, 5]:
		var arena := Arena.new(&"W03")
		var rewards := _equip(arena, &"W03")
		_learn(rewards, rank)
		assert_true(arena.add(&"priority", 120, 0, 100))
		assert_true(arena.add(&"edge", 120, 90, 100))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		_learn(rewards, 5)
		for tick: int in range(1, 26):
			assert_true(arena.combat.advance(tick))
			arena.settle(tick)
			assert_eq(arena.combat.cues()[0].position.y, 0.0 if rank == 2 else 12.0)
		assert_eq(arena.hp(&"priority").native_at_scale(0), 76)
		assert_eq(arena.hp(&"edge").native_at_scale(0), [100, 76, 76, 70][rank - 2])


func test_spear_adapts_the_capsule_with_the_priority_still_inside() -> void:
	for rank: int in [2, 3]:
		var arena := Arena.new(&"W04", &"H01", false, &"", &"", {&"W04": true})
		_learn(_equip(arena, &"W04"), rank)
		assert_true(arena.add(&"priority", 35, 0, 100))
		assert_true(arena.add(&"side", 100, 29, 100))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		assert_eq(arena.settle(1).size(), 1 if rank == 2 else 2)
		assert_eq(arena.hp(&"priority").native_at_scale(0), 80)
		assert_eq(arena.hp(&"side").native_at_scale(0), 100 if rank == 2 else 80)
		assert_almost_eq(arena.combat.cues()[0].heading.y, sin(deg_to_rad(15.0)) if rank == 3 else 0.0, 0.000001)


func test_spear_outer_edge_compares_reach_and_width_with_unchanged_interception() -> void:
	for screened: bool in [false, true]:
		var arena := Arena.new(&"W04", &"H01", false, &"", &"", {&"W04": true})
		_learn(_equip(arena, &"W04"), 5)
		assert_true(arena.add(&"center", 45, 0, 100))
		assert_true(arena.add(&"width", 96, 16, 100))
		assert_true(arena.add(&"tip", 151, 0, 100))
		if screened:
			assert_true(arena.wall(130, -25, 25))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		assert_eq(arena.settle(1).size(), 2 if screened else 3)
		assert_eq(arena.hp(&"center").native_at_scale(0), 80)
		assert_eq(arena.hp(&"width").native_at_scale(0), 75)
		assert_eq(arena.hp(&"tip").native_at_scale(0), 100 if screened else 75)
		assert_almost_eq(arena.combat.cues()[0].radius, 14.3, 0.000001)


func test_dagger_expansion_preserves_the_alternating_hand_and_first_hit() -> void:
	for rank: int in [0, 5]:
		var arena := Arena.new(&"W06", &"H01", false, &"", &"", {&"W06": true})
		_learn(_equip(arena, &"W06"), rank)
		assert_true(arena.add(&"anchor", 42, 0, 100))
		assert_true(arena.add(&"left", 32, -15, 100))
		assert_true(arena.add(&"right", 32, 15, 100))
		var selected := arena.targeting.select(RealmSweep.Point.new(0, 0), RealmSweep.Point.new(42, 0),
			arena.combat.weapon_target_reach(), arena.candidates)
		assert_eq(selected, &"anchor")
		for tick: int in [1, 25]:
			assert_eq(arena.attack(tick), StarterHarness.Committed)
			var hits := arena.settle(tick)
			assert_eq(hits.size(), 1)
			assert_eq(arena.combat.cues()[0 if tick == 1 else -1].position.y, -5.0 if tick == 1 else 5.0)
		assert_eq(arena.hp(&"anchor").native_at_scale(0), 100 if rank == 5 else 82)
		assert_eq(arena.hp(&"left").native_at_scale(2), 8875 if rank == 5 else 10000)
		assert_eq(arena.hp(&"right").native_at_scale(2), 8875 if rank == 5 else 10000)


func test_whip_outer_edge_extends_the_sweep_and_preserves_retraction() -> void:
	var arena := Arena.new(&"W08", &"H01", false, &"", &"", {&"W08": true})
	_learn(_equip(arena, &"W08"), 5)
	assert_true(arena.add(&"priority", 70, 0, 100))
	assert_true(arena.add(&"edge", 185, 0, 100))
	assert_eq(arena.attack(1), StarterHarness.Committed)
	var hits := arena.settle(1)
	var direct := hits.filter(func(hit: CombatKernel.Hit) -> bool: return hit.family == &"W08")
	assert_eq(direct.size(), 2)
	assert_eq(arena.hp(&"priority").native_at_scale(0), 82)
	assert_eq(arena.hp(&"edge").native_at_scale(1), 775)
	assert_almost_eq(arena.geometry.circle_center(&"edge", 0).x, 167.0, 0.000001)
	assert_eq(arena.combat.cues()[0].reach, 195.0)


func test_whip_echo_retracts_toward_the_live_body_only_when_the_path_is_open() -> void:
	for screened: bool in [false, true]:
		var arena := Arena.new(&"W08", &"H01", false, &"", &"", {&"W08": true})
		var rewards := _equip(arena, &"W08", true)
		_learn(rewards, 3, StarterCombat.ECHO_STRIKE)
		assert_true(arena.add(&"pulled", 70, 0, 100))
		assert_true(arena.add(&"resistant", 92, 0, 100, StarterHarness.HOSTILE, true, &"", 1.0))
		assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(3)}), StarterHarness.Committed)
		arena.settle(1)
		var initial := arena.geometry.circle_center(&"pulled", 0)
		assert_almost_eq(initial.x, 52.0, 0.000001)
		assert_eq(arena.geometry.circle_center(&"resistant", 0).x, 92.0)
		assert_true(arena.move(HERO, 0, 30))
		assert_true(arena.add(&"stock", 35, 0, 100, StarterHarness.OBJECT))
		if screened:
			assert_true(arena.wall(24, 10, 25))
		var copies: Array[Array] = []
		var pulls: Array[StringName] = []
		for tick: int in range(1, 51):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.origin.source_slot != StarterCombat.ECHO_SLOT:
					continue
				if hit.family == &"W08":
					copies.append([tick, hit.target, hit.components[0].hp_removed.native_at_scale(2)])
				elif hit.family == StarterWeapon.WHIP_RETRACTION and hit.displacement != null:
					pulls.append(hit.target)
					assert_true(hit.components.is_empty())
		assert_eq(copies, [[25, &"pulled", 1170], [25, &"resistant", 1170]])
		assert_eq(pulls, [] if screened else [&"pulled"])
		var final := arena.geometry.circle_center(&"pulled", 0)
		if screened:
			assert_eq([final.x, final.y], [52.0, 0.0])
		else:
			assert_almost_eq(sqrt((final.x - 52.0) ** 2 + final.y ** 2), 18.0, 0.000001)
			assert_true(final.x < 52.0 and final.y > 0.0)
		assert_eq(arena.hp(&"stock").native_at_scale(0), 100)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 4)
		assert_true(arena.combat.cues().is_empty())


func test_whip_echo_awards_outer_edge_for_its_own_sector_contact() -> void:
	var arena := Arena.new(&"W08", &"H01", false, &"", &"", {&"W08": true})
	var rewards := _equip(arena, &"W08", true)
	_learn(rewards, 5)
	_learn(rewards, 1, StarterCombat.ECHO_STRIKE)
	assert_true(arena.add(&"original", 70, 0, 100))
	assert_eq(arena.attack(1), StarterHarness.Committed)
	arena.settle(1)
	assert_true(arena.move(&"original", 20, 170))
	assert_true(arena.add(&"edge", 185, 0, 100))
	for tick: int in range(1, 25):
		assert_true(arena.combat.advance(tick))
		arena.settle(tick)
	assert_true(arena.combat.advance(25))
	var hits := arena.settle(25)
	var copied := hits.filter(func(hit: CombatKernel.Hit) -> bool: return hit.origin.source_slot == StarterCombat.ECHO_SLOT)
	assert_eq(copied.size(), 2)
	assert_eq(arena.hp(&"edge").native_at_scale(2), 8875)
	assert_almost_eq(arena.geometry.circle_center(&"edge", 0).x, 167.0, 0.000001)
	assert_eq(arena.combat.cues()[0].id, StarterCombat.ECHO_WHIP)
	assert_eq(arena.combat.cues()[0].reach, 195.0)


func test_hammer_snapshots_impact_and_wave_reach_and_awards_only_outer_damage() -> void:
	for rank: int in [0, 4, 5]:
		var arena := Arena.new(&"W05", &"H01", false, &"", &"", {&"W05": true})
		var rewards := _equip(arena, &"W05")
		_learn(rewards, rank)
		assert_true(arena.add(&"priority", 50, 0, 100))
		assert_true(arena.add(&"impact_edge", 40, 26, 100))
		assert_true(arena.add(&"wave_edge", 170, 0, 100))
		assert_true(arena.add(&"screened", 36, -125, 100))
		assert_true(arena.wall(38, -95, -55))
		assert_true(arena.geometry.add_circle(&"screened", 1, RealmSweep.Point.new(37, -120), 3.0, StarterHarness.HOSTILE))
		assert_eq(arena.combat.weapon_target_reach(), 65.0 if rank == 0 else 71.0)
		var selected := arena.targeting.select(RealmSweep.Point.new(0, 0), RealmSweep.Point.new(50, 0),
			arena.combat.weapon_target_reach(), arena.candidates)
		assert_eq(selected, &"priority")
		assert_eq(arena.attack(1), StarterHarness.Committed)
		_learn(rewards, 5)
		var primary: Dictionary[StringName, int] = {}
		var wave: Dictionary[StringName, int] = {}
		for tick: int in range(1, 37):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				assert_eq(hit.origin.activation, 1)
				var stage := primary if hit.stage == CombatAction.Stage.PRIMARY else wave
				assert_false(stage.has(hit.target))
				stage[hit.target] = hit.components[0].hp_removed.native_at_scale(0)
		assert_eq(primary, {&"priority": 28} if rank == 0 else
			{&"priority": 28, &"impact_edge": 35 if rank == 5 else 28})
		assert_eq(wave, {&"priority": 8, &"impact_edge": 8} if rank == 0 else
			{&"priority": 8, &"impact_edge": 8, &"wave_edge": 10 if rank == 5 else 8})
		assert_eq(arena.geometry.circle_center(&"wave_edge", 0).x, 170.0 if rank == 0 else 190.0)


func test_adaptive_hammer_keeps_ground_priority_and_skips_a_screened_contact() -> void:
	for screened: bool in [false, true]:
		var arena := Arena.new(&"W05", &"H01", false, &"", &"", {&"W05": true})
		_learn(_equip(arena, &"W05"), 3)
		assert_true(arena.add(&"priority", 50, 0, 100))
		assert_true(arena.add(&"neighbor", 40, 28, 100))
		assert_true(arena.add(&"air", 38, -25, 100, StarterHarness.HOSTILE, true, &"", 0.0, 1.0, false))
		if screened:
			assert_true(arena.wall(40, 12, 26))
		var selected := arena.targeting.select(RealmSweep.Point.new(0, 0), RealmSweep.Point.new(50, 0),
			arena.combat.weapon_target_reach(), arena.candidates)
		assert_eq(selected, &"priority")
		assert_eq(arena.attack(1), StarterHarness.Committed)
		assert_eq(arena.combat.cues()[0].position.y, 0.0 if screened else 6.0)
		assert_eq(arena.combat.cues()[0].reach, 24.0)
		assert_true(arena.combat.advance(19))
		assert_eq(arena.settle(19).size(), 1 if screened else 2)
		assert_eq(arena.hp(&"priority").native_at_scale(0), 72)
		assert_eq(arena.hp(&"neighbor").native_at_scale(0), 100 if screened else 72)
		assert_eq(arena.hp(&"air").native_at_scale(0), 100)


func test_hammer_echo_replays_both_paid_stages_and_checks_late_cover() -> void:
	for screened: bool in [false, true]:
		var arena := Arena.new(&"W05", &"H01", false, &"", &"", {&"W05": true})
		var rewards := _equip(arena, &"W05", true)
		_learn(rewards, 3, StarterCombat.ECHO_STRIKE)
		assert_true(arena.add(&"primary", 48, 0, 100))
		assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(3)}), StarterHarness.Committed)
		var primary: Array[Array] = []
		var wave: Dictionary[StringName, int] = {}
		for tick: int in range(1, 58):
			if tick == 38:
				assert_true(arena.move(&"primary", 48, 0))
				assert_true(arena.add(&"distant", 130, 0, 100))
				assert_true(arena.add(&"air", 49, 11, 100, StarterHarness.HOSTILE, true, &"", 0.0, 1.0, false))
				assert_true(arena.add(&"stock", 39, 3, 100, StarterHarness.OBJECT))
				if screened:
					assert_true(arena.wall(25, -20, 20))
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.origin.source_slot != StarterCombat.ECHO_SLOT:
					continue
				assert_eq(hit.origin.activation, 1)
				var amount: int = hit.components[0].hp_removed.native_at_scale(2)
				if hit.stage == CombatAction.Stage.PRIMARY:
					primary.append([tick, hit.target, amount])
				else:
					assert_false(wave.has(hit.target))
					wave[hit.target] = amount
		assert_eq(primary, [] if screened else [[43, &"primary", 1680]])
		assert_eq(wave, {} if screened else {&"primary": 480, &"distant": 480})
		assert_eq(arena.hp(&"air").native_at_scale(0), 100)
		assert_eq(arena.hp(&"stock").native_at_scale(0), 100)
		assert_eq(arena.geometry.circle_center(&"distant", 0).x, 130.0 if screened else 150.0)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 4)
		assert_null(arena.kernel.next_due())


func test_hammer_echo_can_claim_the_front_and_adapt_the_local_impact_once() -> void:
	var arena := Arena.new(&"W05", &"H01", false, &"", &"", {&"W05": true})
	var rewards := _equip(arena, &"W05", true)
	_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
	assert_true(arena.add(&"first", 48, 0, 100))
	assert_eq(arena.attack(1), StarterHarness.Committed)
	assert_true(arena.move(&"first", 100, 0))
	var first_contact := -1
	var copied: Array[Array] = []
	for tick: int in range(1, 65):
		if tick == 34:
			assert_true(arena.add(&"air", 0, 15, 100, StarterHarness.HOSTILE, true, &"", 0.0, 1.0, false))
			assert_true(arena.add(&"new", 0, 55, 100))
		assert_true(arena.combat.advance(tick, arena.candidates))
		var at := arena.kernel.next_due()
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.origin.source_slot == 0:
				assert_eq(hit.stage, CombatAction.Stage.SHOCKWAVE)
				assert_eq(hit.target, &"first")
				first_contact = at.tick
			else:
				copied.append([at.tick, hit.stage, hit.target])
		for cue: StarterCombat.Cue in arena.combat.cues():
			if cue.id == StarterCombat.ECHO_HAMMER and cue.impact == tick:
				assert_eq([cue.position.x, cue.position.y], [0.0, 45.0])
	assert_true(first_contact > 19)
	assert_eq(copied, [
		[first_contact + 24, CombatAction.Stage.PRIMARY, &"new"],
		[first_contact + 25, CombatAction.Stage.SHOCKWAVE, &"new"],
	])
	assert_eq(arena.geometry.circle_center(&"new", 0).y, 75.0)
	assert_eq(arena.hp(&"new").native_at_scale(2), 7660)
	assert_eq(arena.hp(&"air").native_at_scale(0), 100)


func test_focus_base_ranks_expand_the_same_capsule_used_for_targeting_and_damage() -> void:
	for rank: int in [0, 1, 2]:
		var arena := Arena.new(&"W09", &"H01", false, &"", &"", {&"W09": true})
		_learn(_equip(arena, &"W09"), rank)
		assert_true(arena.add(&"priority", 45, 0, 100))
		assert_true(arena.add(&"near_length", 325, 0, 100))
		assert_true(arena.add(&"far_length", 355, 0, 100))
		assert_true(arena.add(&"near_width", 120, 16, 100))
		assert_true(arena.add(&"far_width", 120, -17, 100))
		assert_eq(arena.combat.weapon_target_reach(), 300.0 + 30.0 * rank)
		assert_eq(arena.attack(1), StarterHarness.Committed)
		assert_true(arena.combat.advance(1))
		var hits := arena.settle(1)
		assert_eq(hits.size(), 1 + 2 * rank)
		assert_eq(arena.hp(&"priority").native_at_scale(0), 94)
		for id: StringName in [&"near_length", &"near_width"]:
			assert_eq(arena.hp(id).native_at_scale(0), 94 if rank >= 1 else 100)
		for id: StringName in [&"far_length", &"far_width"]:
			assert_eq(arena.hp(id).native_at_scale(0), 94 if rank == 2 else 100)
		assert_eq(arena.combat.cues()[0].reach, 300.0 + 30.0 * rank)
		assert_almost_eq(arena.combat.cues()[0].radius, 12.0 + 1.2 * rank, 0.000001)


func test_focus_adapts_once_for_visible_coverage_and_keeps_the_priority_through_cover() -> void:
	for arm: int in range(4):
		var arena := Arena.new(&"W09", &"H01", false, &"", &"", {&"W09": true})
		_learn(_equip(arena, &"W09"), 2 if arm == 0 else 3)
		assert_true(arena.add(&"priority", 40, 0, 100))
		assert_true(arena.add(&"neighbor", 145, 39, 100, StarterHarness.HOSTILE, arm != 2))
		if arm == 3:
			assert_true(arena.wall(100, 16, 54))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		assert_true(arena.combat.advance(1))
		assert_eq(arena.settle(1).size(), 2 if arm == 1 else 1)
		assert_eq(arena.hp(&"priority").native_at_scale(0), 94)
		assert_eq(arena.hp(&"neighbor").native_at_scale(0), 94 if arm == 1 else 100)
		var heading := sin(deg_to_rad(15.0)) if arm == 1 else 0.0
		assert_almost_eq(arena.combat.cues()[0].heading.y, heading, 0.000001)
		assert_true(arena.move(HERO, 0, 6))
		assert_true(arena.combat.advance(2))
		assert_almost_eq(arena.combat.cues()[0].heading.y, heading, 0.000001)
		assert_eq(arena.combat.cues()[0].position.y, 6.0)


func test_focus_freezes_paid_dimensions_and_checks_outer_edge_at_each_pulse_pose() -> void:
	for rank: int in [2, 4, 5]:
		var arena := Arena.new(&"W09", &"H01", false, &"", &"", {&"W09": true})
		var rewards := _equip(arena, &"W09")
		_learn(rewards, rank)
		assert_true(arena.add(&"priority", 44, 0, 100))
		assert_true(arena.add(&"side", 120, 17, 100))
		assert_true(arena.add(&"compound", 145, 17, 100))
		assert_true(arena.geometry.add_circle(&"compound", 1, RealmSweep.Point.new(145, 12), 3.0, StarterHarness.HOSTILE))
		assert_true(arena.add(&"tip", 375, 0, 100))
		assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(3)}), StarterHarness.Committed)
		_learn(rewards, 5)
		var side: Array[Array] = []
		var tip: Array[Array] = []
		for tick: int in range(1, 63):
			if tick == 16:
				assert_true(arena.move(HERO, 0, 8))
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				assert_eq(hit.origin.activation, 1)
				var amount: int = hit.components[0].hp_removed.native_at_scale(2)
				match hit.target:
					&"side": side.append([tick, amount])
					&"tip": tip.append([tick, amount])
					_: assert_eq(amount, 600)
			if tick == 31:
				assert_eq(arena.combat.cues()[0].reach, 360.0 if rank == 2 else 390.0)
				assert_eq(arena.combat.cues()[0].position.y, 8.0)
		assert_eq(side, [[1, 750 if rank == 5 else 600], [16, 600], [31, 600], [46, 600]])
		var tip_amount := 750 if rank == 5 else 600
		assert_eq(tip, [] if rank == 2 else [[1, tip_amount], [16, tip_amount], [31, tip_amount], [46, tip_amount]])
		assert_eq(arena.hp(&"compound").native_at_scale(0), 76)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 7)
		assert_true(arena.combat.cues().is_empty())


func test_focus_echo_uses_the_first_debit_and_pays_once_for_four_pulses() -> void:
	var arena := Arena.new(&"W09", &"H01", false, &"", &"", {&"W09": true})
	var rewards := _equip(arena, &"W09", true)
	_learn(rewards, 3, StarterCombat.ECHO_STRIKE)
	assert_true(arena.add(&"one", 50, 0, 100))
	assert_true(arena.geometry.add_circle(&"one", 1, RealmSweep.Point.new(50, 5), 3, StarterHarness.HOSTILE))
	assert_true(arena.add(&"two", 70, 0, 100))
	assert_true(arena.add(&"late", 95, 55, 100))
	assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(2)}), StarterHarness.Committed)
	var copied: Array[Array] = []
	for tick: int in range(1, 86):
		if tick == 2:
			_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
			_learn(rewards, 5)
			assert_true(arena.move(&"late", 95, 0))
		if tick == 28:
			assert_true(arena.wall(80, -17, 17))
		if tick == 49:
			assert_true(arena.geometry.remove_mutable(&"wall", 0))
			assert_true(arena.move(HERO, 10, 0))
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.origin.source_slot == StarterCombat.ECHO_SLOT:
				copied.append([tick, hit.target, hit.components[0].hp_removed.native_at_scale(2)])
				assert_eq(hit.origin.activation, 1)
		if tick == 55:
			for cue: StarterCombat.Cue in arena.combat.cues():
				if cue.id == StarterCombat.ECHO_BEAM:
					assert_eq([cue.position.x, cue.heading.x, cue.reach, cue.radius], [10.0, 1.0, 300.0, 12.0])
	assert_eq(copied, [
		[25, &"late", 390], [25, &"one", 390], [25, &"two", 390],
		[40, &"one", 390], [40, &"two", 390],
		[55, &"late", 390], [55, &"one", 390], [55, &"two", 390],
		[70, &"late", 390], [70, &"one", 390], [70, &"two", 390],
	])
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 6)
	assert_true(arena.combat.cues().is_empty())


func test_focus_echo_waits_for_a_later_debit_and_retires_on_a_new_visit() -> void:
	for transfer: bool in [false, true]:
		var arena := Arena.new(&"W09", &"H01", false, &"", &"", {&"W09": true})
		var rewards := _equip(arena, &"W09", true)
		_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
		assert_true(arena.add(&"one", 80, 0, 100))
		assert_true(arena.add(&"two", 20, 170, 100))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		assert_true(arena.move(&"one", 80, 65))
		var copied: Array[Array] = []
		for tick: int in range(1, 101):
			if tick == 16:
				assert_true(arena.move(&"one", 80, 0))
			if tick == 17:
				assert_true(arena.move(&"one", 300, 100))
				assert_true(arena.move(HERO, 20, 20))
			if tick == 45 and transfer:
				var away := RealmGeometry.new(&"away")
				var at := RealmSweep.Point.new(20, 20)
				assert_true(arena.kernel.attach_geometry(away, StarterHarness.BLOCKER))
				assert_true(arena.kernel.transfer_player(HERO, 1, arena.geometry, away, at))
				assert_true(arena.kernel.transfer_player(HERO, 1, away, arena.geometry, at))
			assert_true(arena.combat.advance(tick, arena.candidates))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.origin.source_slot == StarterCombat.ECHO_SLOT:
					copied.append([tick, hit.target])
		assert_eq(copied, [[40, &"two"]] if transfer else [[40, &"two"], [55, &"two"], [70, &"two"], [85, &"two"]])
		assert_eq(arena.hp(&"one").native_at_scale(0), 94)
		assert_true(arena.combat.cues().is_empty())


func test_focus_echo_refuses_without_the_second_payment() -> void:
	var arena := Arena.new(&"W09", &"H01", false, &"", &"", {&"W09": true})
	_learn(_equip(arena, &"W09", true), 1, StarterCombat.ECHO_STRIKE)
	assert_true(arena.add(&"one", 50, 0, 100))
	assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(7)}), StarterHarness.Committed)
	var originals: Array[int] = []
	for tick: int in range(1, 86):
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.origin.source_slot, 0)
			originals.append(tick)
	assert_eq(originals, [1, 16, 31, 46])
	assert_eq(arena.hp(&"one").native_at_scale(0), 76)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 3)
	assert_true(arena.combat.cues().is_empty())


func test_focus_echo_applies_outer_edge_to_its_own_hostile_contacts() -> void:
	var arena := Arena.new(&"W09", &"H01", false, &"", &"", {&"W09": true})
	var rewards := _equip(arena, &"W09", true)
	_learn(rewards, 5)
	_learn(rewards, 1, StarterCombat.ECHO_STRIKE)
	assert_true(arena.add(&"inner", 60, 0, 100))
	assert_eq(arena.attack(1), StarterHarness.Committed)
	var copied: Dictionary[StringName, int] = {}
	for tick: int in range(1, 26):
		if tick == 24:
			assert_true(arena.add(&"nonhostile", 45, 0, 100, StarterHarness.OBJECT))
			assert_true(arena.add(&"edge", 100, 18, 100))
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.origin.source_slot == StarterCombat.ECHO_SLOT:
				copied[hit.target] = hit.components[0].hp_removed.native_at_scale(2)
	assert_eq(copied, {&"inner": 300, &"edge": 375})
	assert_eq(arena.hp(&"edge").native_at_scale(2), 9625)
	assert_eq(arena.hp(&"nonhostile").native_at_scale(0), 100)


func test_bow_lightning_keeps_its_paid_hop_distance_through_rank_gains_in_flight() -> void:
	var cases := [[0, 65, 1000], [0, 69, 0], [1, 72, 1000], [2, 78, 1000], [4, 84, 1000], [5, 84, 1250]]
	for case: Array in cases:
		var arena := Arena.new(&"W02", &"H01", false, &"R02")
		var rewards := _equip(arena, &"W02", false, [&"R02", &""])
		_learn(rewards, case[0])
		assert_true(arena.add(&"primary", 60, 0, 100))
		assert_true(arena.add(&"secondary", 60 + case[1], 0, 100, StarterHarness.HOSTILE, false))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		var arcs: Array[int] = []
		for tick: int in range(1, 15):
			if tick == 2:
				_learn(rewards, 5)
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family == &"R02.lightning":
					arcs.append(hit.components[0].hp_removed.native_at_scale(2))
		assert_eq(arcs, [] if case[2] == 0 else [case[2]])
		assert_eq(arena.hp(&"primary").native_at_scale(0), 76)


func test_lightning_outer_edge_checks_only_reachable_shapes_of_its_selected_life() -> void:
	for screened: bool in [false, true]:
		var arena := Arena.new(&"W02", &"H01", false, &"R02")
		_learn(_equip(arena, &"W02", false, [&"R02", &""]), 5)
		assert_true(arena.add(&"primary", 60, 0, 100))
		assert_true(arena.add(&"recipient", 143, 0, 100, StarterHarness.HOSTILE, false))
		assert_true(arena.geometry.add_circle(&"recipient", 1, RealmSweep.Point.new(119, 28), 3, StarterHarness.HOSTILE))
		if screened:
			assert_true(arena.wall(95, 12, 36))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		var arcs: Array[Array] = []
		for tick: int in range(1, 15):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.family == &"R02.lightning":
					arcs.append([hit.arc_start.x, hit.arc_end.x, hit.components[0].hp_removed.native_at_scale(2)])
		assert_eq(arcs, [[60.0, 143.0, 1250]] if screened else [[60.0, 119.0, 1000]])


func test_spatial_lightning_uses_each_real_storm_relay_and_conductive_rime_origin() -> void:
	for force: bool in [true, false]:
		var pair := &"R03" if force else &"R05"
		var arena := Arena.new(&"W02", &"H01", false, &"R02", pair, {&"R05": true})
		_learn(_equip(arena, &"W02", false, [&"R02", pair]), 5)
		assert_true(arena.add(&"primary", 60, 0, 100))
		assert_true(arena.add(&"first", 15 if force else 60, 70 if force else 74, 100, StarterHarness.HOSTILE, false))
		assert_true(arena.add(&"last", 125 if force else 126, 60 if force else 120, 100, StarterHarness.HOSTILE, false))
		if not force:
			var primer := arena.swing_action(HERO, 1, 1)
			primer.chill = arena.rules.chill_application()
			assert_true(arena.admit_swing(primer, &"first", 1))
			assert_eq(arena.settle(1).size(), 1)
		assert_eq(arena.attack(2), StarterHarness.Committed)
		var arcs: Dictionary[StringName, Array] = {}
		for tick: int in range(2, 17):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.arc_start != null:
					assert_false(arcs.has(hit.family))
					arcs[hit.family] = [hit.target, hit.arc_start.x, hit.arc_start.y, hit.components[0].hp_removed.native_at_scale(2)]
		assert_eq(arcs.size(), 2)
		assert_eq(arcs.get(&"R02.lightning"), [&"first", 60.0, 0.0, 1250])
		if force:
			assert_eq(arcs.get(&"RP03.storm_relay"), [&"last", 80.0, 0.0, 1250])
		else:
			assert_eq(arcs.get(StarterCombatRules.CONDUCTIVE_RIME), [&"last", 60.0, 74.0, 750])


func test_tether_keeps_its_paid_link_length_across_later_ranks_and_expiry() -> void:
	var cases := [[0, 104, false], [1, 109, true], [1, 116, false], [2, 118, true], [4, 129, true], [5, 129, true]]
	for case: Array in cases:
		var arena := Arena.new(&"W01")
		var rewards := _spatial_power_rewards(arena, ArcaneTether.FAMILY, 1, case[0])
		assert_true(arena.add(&"first", 30, 0, 500))
		assert_true(arena.add(&"last", 30 + case[1], 0, 500))
		var tether := ArcaneTether.create(HERO, rewards, arena.kernel, arena.geometry, 1, 2)
		var pulses: Array[int] = []
		for tick: int in range(1, 138):
			if tick == 2:
				_learn(rewards, 5)
			assert_true(tether.advance(tick, arena.candidates))
			for hit: CombatKernel.Hit in arena.settle(tick):
				if hit.target == &"last":
					pulses.append(tick)
					assert_eq(hit.components[0].hp_removed.native_at_scale(0), 10 if tick == 136 or case[0] == 5 else 8)
			if tick == 16:
				assert_eq(tether.endpoints()[1].x, float(30 + case[1]) if case[2] else -2.0)
		assert_eq(pulses, [16, 31, 46, 61, 76, 91, 136] if case[2] else [136])


func test_tether_adaptive_coverage_preserves_first_endpoint_and_checks_clear_known_contacts() -> void:
	for arm: int in range(4):
		var arena := Arena.new(&"W01")
		var rewards := _spatial_power_rewards(arena, ArcaneTether.FAMILY, 1, 2 if arm == 0 else 3)
		assert_true(arena.add(&"first", 30, 0, 100))
		assert_true(arena.add(&"nearest", 57, -17, 100))
		assert_true(arena.add(&"second", 90, 0, 100))
		assert_true(arena.add(&"bystander", 120, 0, 100, StarterHarness.HOSTILE, arm != 2))
		if arm == 3:
			assert_true(arena.wall(105, -10, 10))
		var tether := ArcaneTether.create(HERO, rewards, arena.kernel, arena.geometry, 1, 2)
		for tick: int in range(1, 17):
			assert_true(tether.advance(tick, arena.candidates))
			arena.settle(tick)
		assert_eq(tether.endpoints()[0].x, 30.0)
		assert_eq(tether.endpoints()[1].x, 120.0 if arm == 1 else 57.0)
		assert_eq(arena.hp(&"first").native_at_scale(0), 92)
		assert_eq(arena.hp(&"nearest").native_at_scale(0), 100 if arm == 1 else 92)
		assert_eq(arena.hp(&"second").native_at_scale(0), 92 if arm == 1 else 100)
		assert_eq(arena.hp(&"bystander").native_at_scale(0), 92 if arm == 1 else 100)


func test_tether_compares_live_width_and_length_and_keeps_resonant_cadence() -> void:
	var arena := Arena.new(&"W01")
	var rewards := _spatial_power_rewards(arena, ArcaneTether.FAMILY, 5, 5)
	assert_true(arena.add(&"first", 30, 0, 500))
	assert_true(arena.add(&"last", 100, 0, 500))
	assert_true(arena.add(&"side", 56, 10, 500, StarterHarness.HOSTILE, false))
	assert_true(arena.add(&"compound", 70, -10, 500, StarterHarness.HOSTILE, false))
	assert_true(arena.geometry.add_circle(&"compound", 1, RealmSweep.Point.new(72, -8), 3, StarterHarness.HOSTILE))
	var tether := ArcaneTether.create(HERO, rewards, arena.kernel, arena.geometry, 1, 2)
	var damage: Dictionary[StringName, Array] = {}
	for tick: int in range(1, 62):
		if tick == 31:
			assert_true(arena.move(&"last", 215, 0))
		if tick == 46:
			assert_true(arena.move(&"last", 234, 0))
		if tick == 61:
			assert_true(arena.move(&"last", 100, 0))
		assert_true(tether.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.origin.activation, 1)
			var received: Array = damage.get_or_add(hit.target, [])
			received.append([tick, hit.components[0].hp_removed.native_at_scale(0)])
		if tick == 46:
			assert_true(tether.visible_segment().is_empty())
	assert_eq(damage.get(&"first"), [[16, 16], [31, 25], [61, 16]])
	assert_eq(damage.get(&"last"), [[16, 16], [31, 25], [61, 16]])
	assert_eq(damage.get(&"compound"), [[16, 16], [31, 25], [61, 16]])
	assert_eq(damage.get(&"side"), [[16, 20], [31, 25], [61, 20]])


func test_orbit_expansion_starts_at_the_next_paid_revolution_without_a_radial_sweep() -> void:
	var arena := Arena.new(&"W01")
	var rewards := _spatial_power_rewards(arena, SpinningBlade.ID, 1, 0)
	var orbit := SpinningBlade.new(HERO, arena.kernel, arena.geometry, rewards, arena.combat, 1, 2)
	assert_true(arena.add(&"old_ring", 44, 0, 100))
	assert_true(arena.add(&"edge", 55, 0, 100))
	assert_true(arena.add(&"gap", 201, 0, 100))
	var contacts: Array[Array] = []
	for tick: int in range(1, 62):
		if tick == 2:
			_learn(rewards, 5)
			assert_true(arena.move(&"old_ring", 200, 0))
		if tick == 61:
			assert_true(arena.move(&"gap", 44, 0))
		assert_true(orbit.advance(tick, {StarterHarness.MANA: Quantity.from_count(2)}))
		for hit: CombatKernel.Hit in arena.settle(tick):
			contacts.append([tick, hit.target, hit.origin.activation, hit.components[0].incoming.native_at_scale(2)])
		var point := orbit.positions()[0]
		assert_almost_eq(sqrt(point.x ** 2 + point.y ** 2), 42.0 if tick < 61 else 54.6, 0.000001)
		assert_eq(orbit.blade_radius(), 5.0 if tick < 61 else 6.5)
	assert_eq(contacts, [[1, &"old_ring", 1, 1000], [61, &"edge", 61, 1250]])
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 6)


func test_orbit_outer_edge_compares_the_whole_life_at_the_actual_moving_contact() -> void:
	for spatial: int in [4, 5]:
		var arena := Arena.new(&"W01")
		var rewards := _spatial_power_rewards(arena, SpinningBlade.ID, 3, spatial)
		var orbit := SpinningBlade.new(HERO, arena.kernel, arena.geometry, rewards, arena.combat, 1, 2)
		assert_true(arena.add(&"moving", 61, 0, 100))
		assert_true(arena.geometry.stage_circle_motion(&"moving", 0, RealmSweep.Point.new(44, 0)))
		assert_true(arena.add(&"compound", 55, 0, 100))
		assert_true(arena.geometry.add_circle(&"compound", 1, RealmSweep.Point.new(-42, 1), 3, StarterHarness.HOSTILE))
		assert_true(arena.add(&"covered", -56, -3, 100))
		assert_true(arena.wall(-48, -6, 0))
		assert_true(orbit.advance(1))
		var hits := arena.settle(1)
		assert_eq(hits.size(), 2)
		assert_eq(arena.hp(&"compound").native_at_scale(0), 88)
		assert_eq(arena.hp(&"moving").native_at_scale(0), 85 if spatial == 5 else 88)
		assert_eq(arena.hp(&"covered").native_at_scale(0), 100)
		for hit: CombatKernel.Hit in hits:
			assert_eq(hit.origin.source_slot, SpinningBlade.SLOT)
			assert_eq(hit.origin.activation, 1)


func test_bow_spatial_reach_keeps_the_paid_range_when_passive_rank_changes_in_flight() -> void:
	for arm: Array in [[0, 450.0, 490.0, 100], [1, 495.0, 490.0, 76], [2, 540.0, 537.0, 76],
			[4, 585.0, 578.0, 76], [5, 585.0, 578.0, 70], [5, 585.0, 400.0, 76]]:
		var arena := Arena.new(&"W02")
		var rewards := _equip(arena, &"W02")
		_learn(rewards, arm[0])
		assert_true(arena.add(&"target", 400, 0, 100))
		assert_true(arena.add(&"off_ray", 90, 3.5, 100, StarterHarness.HOSTILE, false))
		assert_eq(arena.combat.weapon_target_reach(), arm[1])
		assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(2)}), StarterHarness.Committed)
		_learn(rewards, 5)
		assert_true(arena.move(&"target", arm[2], 0))
		var hits: Array[StringName] = []
		for tick: int in range(1, 60):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				hits.append(hit.target)
				assert_eq(hit.origin.activation, 1)
		assert_eq(hits, [] if arm[3] == 100 else [&"target"])
		assert_eq(arena.hp(&"target").native_at_scale(0), arm[3])
		assert_eq(arena.hp(&"off_ray").native_at_scale(0), 100)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 8)


func test_bow_outer_edge_compares_the_exact_original_cutoff_inside_a_step() -> void:
	for arm: Array in [[458.0, false, 76], [458.0000001, false, 70], [480.0, true, 100]]:
		var arena := Arena.new(&"W02")
		_learn(_equip(arena, &"W02"), 5)
		arena.combat._weapon = arena.combat._weapon.duplicate() as StarterWeapon
		arena.combat._weapon.reach = 455.0
		assert_true(arena.add(&"target", arm[0], 0, 100))
		if arm[1]:
			assert_true(arena.wall(477.0, -4.0, 4.0))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		for tick: int in range(1, 54):
			assert_true(arena.combat.advance(tick))
			arena.settle(tick)
		assert_eq(arena.hp(&"target").native_at_scale(0), arm[2])


func test_bow_outer_edge_accounts_for_a_replanned_suffix() -> void:
	var local := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.5, 0.5)
	assert_eq(CombatDelivery.travel_range_order(local, 6.0, 10.0, 0.5, 1.0), RealmCircleTime.Order.AFTER)
	assert_eq(CombatDelivery.travel_range_order(local, 7.5, 10.0, 0.5, 1.0), RealmCircleTime.Order.SAME)
	assert_eq(CombatDelivery.travel_range_order(local, 8.0, 10.0, 0.5, 1.0), RealmCircleTime.Order.BEFORE)


func test_chakram_applies_outer_edge_only_beyond_the_paid_outbound_cutoff() -> void:
	for arm: Array in [[0, 300.0, false, []], [1, 300.0, false, [12, 12]], [1, 320.0, false, []],
			[5, 274.0, false, [12, 12]], [5, 274.0000001, false, [15, 12]], [5, 310.0, true, []]]:
		var arena := Arena.new(&"W07")
		var rewards := _equip(arena, &"W07")
		_learn(rewards, arm[0])
		arena.combat._weapon = arena.combat._weapon.duplicate() as StarterWeapon
		arena.combat._weapon.reach = 265.0
		assert_true(arena.add(&"target", 100, 0, 100))
		if arm[2]:
			assert_true(arena.wall(307.0, -20.0, 20.0))
		assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(2)}), StarterHarness.Committed)
		_learn(rewards, 5)
		assert_true(arena.move(&"target", arm[1], 0))
		var amounts: Array[int] = []
		for tick: int in range(1, 87):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				assert_eq(hit.origin.activation, 1)
				amounts.append(hit.components[0].hp_removed.native_at_scale(0))
		assert_eq(amounts, arm[3])
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 8)


func test_chakram_echo_turns_at_cover_and_hits_once_on_each_pass() -> void:
	var arena := Arena.new(&"W07", &"H01", false, &"", &"", {&"W07": true})
	var rewards := _equip(arena, &"W07", true)
	_learn(rewards, 3, StarterCombat.ECHO_STRIKE)
	assert_true(arena.add(&"target", 60, 0, 100))
	assert_true(arena.wall(120, -20, 20))
	assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(2)}), StarterHarness.Committed)
	var copied: Array[int] = []
	var headings: Array[int] = []
	var furthest := 0.0
	var last := 0.0
	for tick: int in range(1, 80):
		if tick == 35:
			assert_true(arena.move(HERO, 20, 0))
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.origin.source_slot == StarterCombat.ECHO_SLOT:
				copied.append(hit.components[0].hp_removed.native_at_scale(2))
				assert_eq(hit.target, &"target")
				assert_eq(hit.origin.activation, 1)
		for cue: StarterCombat.Cue in arena.combat.cues():
			if cue.id == StarterCombat.ECHO_CHAKRAM:
				last = cue.position.x
				furthest = maxf(furthest, last)
				headings.append(signi(int(cue.heading.x)))
	assert_eq(copied, [720, 720])
	assert_true(1 in headings and -1 in headings)
	assert_almost_eq(furthest, 114.0, 0.000001)
	assert_true(last >= 20.0 and last < 44.0)
	assert_eq(arena.hp(&"target").native_at_scale(2), 6160)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 6)
	assert_true(arena.combat.cues().is_empty())


func test_chakram_echo_declines_without_payment_when_the_blade_limit_is_full() -> void:
	var arena := Arena.new(&"W07", &"H01", false, &"", &"", {&"W07": true})
	_learn(_equip(arena, &"W07", true), 1, StarterCombat.ECHO_STRIKE)
	arena.combat._weapon = arena.combat._weapon.duplicate() as StarterWeapon
	arena.combat._weapon.blade_limit = 1
	assert_true(arena.add(&"target", 60, 0, 100))
	assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(2)}), StarterHarness.Committed)
	for tick: int in range(1, 120):
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.origin.source_slot, 0)
		for cue: StarterCombat.Cue in arena.combat.cues():
			assert_eq(cue.id, &"W07")
	assert_eq(arena.hp(&"target").native_at_scale(0), 76)
	assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 8)
	assert_true(arena.kernel._weapon_echo_payments.is_empty())


func test_chakram_echo_checks_its_own_outward_edge_and_uses_normal_return_damage() -> void:
	var arena := Arena.new(&"W07", &"H01", false, &"", &"", {&"W07": true})
	var rewards := _equip(arena, &"W07", true)
	_learn(rewards, 5)
	_learn(rewards, 1, StarterCombat.ECHO_STRIKE)
	assert_true(arena.add(&"inner", 61, 0, 100))
	assert_true(arena.add(&"edge", 314, 0, 100, StarterHarness.HOSTILE, false))
	assert_eq(arena.attack(1), StarterHarness.Committed)
	var amounts: Array[int] = []
	for tick: int in range(1, 123):
		assert_true(arena.combat.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			if hit.origin.source_slot == StarterCombat.ECHO_SLOT and hit.target == &"edge":
				amounts.append(hit.components[0].hp_removed.native_at_scale(2))
	assert_eq(amounts, [750, 600])
	assert_eq(arena.hp(&"edge").native_at_scale(2), 5950)


func test_chakram_adaptive_heading_keeps_the_priority_and_requires_known_open_coverage() -> void:
	for arm: Array in [[2, true, false, 0.0], [3, false, false, 0.0], [3, true, true, 0.0], [3, true, false, 15.0]]:
		var arena := Arena.new(&"W07")
		_learn(_equip(arena, &"W07"), arm[0])
		assert_true(arena.add(&"priority", 28, 0, 100))
		assert_true(arena.add(&"flank", 100, 27, 100, StarterHarness.HOSTILE, arm[1]))
		if arm[2]:
			assert_true(arena.wall(65.0, 12.0, 45.0))
		assert_eq(arena.attack(1), StarterHarness.Committed)
		var blade := arena.combat._chakrams[0].flight
		assert_almost_eq(rad_to_deg(atan2(blade.heading().y, blade.heading().x)), arm[3], 0.001)
		var hits: Array[StringName] = []
		for tick: int in range(1, 13):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				hits.append(hit.target)
		assert_eq(hits, [&"priority", &"flank"] if arm[3] > 0.0 else [&"priority"])


func test_paid_bow_echo_captures_range_and_applies_edge_to_its_own_flight() -> void:
	for arm: Array in [[5, 480, 100, 30, 12], [5, 65, 480, 24, 15], [0, 65, 480, 24, 0], [1, 65, 480, 24, 12]]:
		var arena := Arena.new(&"W02")
		var rewards := _equip(arena, &"W02", true)
		_learn(rewards, 1, StarterCombat.ECHO_STRIKE)
		_learn(rewards, arm[0])
		assert_true(arena.add(&"receiver", arm[1], 0, 100))
		assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(2)}), StarterCombat.Attempt.COMMITTED)
		_learn(rewards, 5)
		var original_hits: Array[int] = []
		var echoed_hits: Array[int] = []
		for tick: int in range(1, 130):
			assert_true(arena.combat.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				assert_eq(hit.origin.activation, 1)
				assert_eq(hit.family, &"W02")
				var amount: int = hit.components[0].hp_removed.native_at_scale(0)
				if hit.origin.source_slot == StarterCombat.ECHO_SLOT:
					echoed_hits.append(amount)
				else:
					original_hits.append(amount)
					assert_true(arena.move(&"receiver", arm[2], 0))
		assert_eq(original_hits, [arm[3]])
		assert_eq(echoed_hits, [] if arm[4] == 0 else [arm[4]])
		assert_eq(arena.hp(&"receiver").native_at_scale(0), 100 - arm[3] - arm[4])
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 6)


func test_staff_echo_reuses_the_paid_area_and_checks_outer_edge_at_its_own_impact() -> void:
	for expanded: bool in [false, true]:
		var arena := Arena.new(&"W03")
		var rewards := _equip(arena, &"W03", true)
		_learn(rewards, 3 if expanded else 1, StarterCombat.ECHO_STRIKE)
		_learn(rewards, 5 if expanded else 0)
		assert_true(arena.add(&"primary", 100, 0, 100))
		assert_true(arena.add(&"partner", 130, 0, 100, StarterHarness.HOSTILE, false))
		assert_true(arena.geometry.add_circle(&"partner", 1, RealmSweep.Point.new(129, 2), 3.0, StarterHarness.HOSTILE))
		assert_true(arena.add(&"inner", 310, 200, 100, StarterHarness.HOSTILE, false))
		assert_true(arena.add(&"rim", 310, -200, 100, StarterHarness.HOSTILE, false))
		assert_true(arena.add(&"stock", 320, 100, 100, StarterHarness.OBJECT, false))
		assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(2)}), StarterCombat.Attempt.COMMITTED)
		_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
		_learn(rewards, 5)
		var copies: Dictionary[StringName, int] = {}
		for tick: int in range(1, 52):
			if tick == 26:
				assert_true(arena.move(&"primary", 300, 40))
				assert_true(arena.move(&"partner", 300, -20))
				assert_true(arena.geometry.remove_mutable(&"partner", 1))
				assert_true(arena.move(&"inner", 150, 0))
				assert_true(arena.move(&"rim", 175, 0))
				assert_true(arena.move(&"stock", 100, 18))
				assert_true(arena.move(HERO, -400, 0))
			assert_true(arena.combat.advance(tick, arena.candidates))
			var hits := arena.settle(tick)
			if tick == 25:
				assert_eq(hits.size(), 2)
				assert_eq(arena.combat._weapon_echoes.size(), 1)
				if not arena.combat._weapon_echoes.is_empty():
					var echo := arena.combat._weapon_echoes[0]
					assert_eq(echo.due, 49)
					assert_eq(echo.action.components[0].kind, CombatAction.Damage.MAGICAL)
			for hit: CombatKernel.Hit in hits:
				if hit.origin.source_slot == StarterCombat.ECHO_SLOT:
					assert_eq(tick, 49)
					assert_eq(hit.family, &"W03")
					assert_eq(hit.origin.activation, 1)
					assert_false(copies.has(hit.target))
					copies[hit.target] = hit.components[0].hp_removed.native_at_scale(2)
		assert_eq(copies, {&"inner": 1560, &"rim": 1950} if expanded else {&"inner": 1200})
		assert_eq(arena.hp(&"stock").native_at_scale(0), 100)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 6)


func test_staff_echo_requires_a_detonation_debit_and_its_own_payment() -> void:
	for misses: bool in [true, false]:
		var arena := Arena.new(&"W03")
		_learn(_equip(arena, &"W03", true), 1, StarterCombat.ECHO_STRIKE)
		assert_true(arena.add(&"target", 120, 0, 100))
		assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(6)}), StarterCombat.Attempt.COMMITTED)
		if misses:
			assert_true(arena.move(&"target", 230, 0))
		for tick: int in range(1, 55):
			if tick == 26 and misses:
				assert_true(arena.move(&"target", 120, 0))
			assert_true(arena.combat.advance(tick, arena.candidates))
			for hit: CombatKernel.Hit in arena.settle(tick):
				assert_eq(hit.origin.source_slot, 0)
			if tick == 25:
				assert_eq(arena.combat._weapon_echoes.size(), 0 if misses else 1)
		assert_true(arena.combat._weapon_echoes.is_empty())
		assert_eq(arena.hp(&"target").native_at_scale(0), 100 if misses else 76)
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 4)


func test_spear_echo_keeps_its_paid_capsule_and_counters_current_cover() -> void:
	for screened: bool in [false, true]:
		var arena := Arena.new(&"W04")
		var rewards := _equip(arena, &"W04", true)
		_learn(rewards, 3, StarterCombat.ECHO_STRIKE)
		_learn(rewards, 5)
		assert_true(arena.add(&"first", 50, 0, 100))
		assert_true(arena.add(&"second", 95, 0, 100, StarterHarness.HOSTILE, false))
		assert_true(arena.geometry.add_circle(&"second", 1, RealmSweep.Point.new(93, 1), 3.0, StarterHarness.HOSTILE))
		assert_true(arena.add(&"inner", 75, 60, 100, StarterHarness.HOSTILE, false))
		assert_true(arena.add(&"rim", 153, 60, 100, StarterHarness.HOSTILE, false))
		assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(2)}), StarterCombat.Attempt.COMMITTED)
		assert_eq(arena.settle(1).size(), 2)
		_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
		assert_true(arena.move(&"first", 300, 40))
		assert_true(arena.move(&"second", 300, -20))
		assert_true(arena.geometry.remove_mutable(&"second", 1))
		assert_true(arena.move(&"inner", 75, 0))
		assert_true(arena.move(&"rim", 153, 0))
		if screened:
			assert_true(arena.wall(100, -40, 40))
		var copies: Dictionary[StringName, int] = {}
		for tick: int in range(1, 27):
			assert_true(arena.combat.advance(tick, arena.candidates))
			for hit: CombatKernel.Hit in arena.settle(tick):
				assert_eq(tick, 25)
				assert_eq(hit.origin.source_slot, StarterCombat.ECHO_SLOT)
				assert_eq(hit.origin.activation, 1)
				assert_eq(hit.family, &"W04")
				copies[hit.target] = hit.components[0].hp_removed.native_at_scale(2)
		assert_eq(copies, {&"inner": 1300} if screened else {&"inner": 1300, &"rim": 1625})
		assert_eq(arena.kernel.actor_snapshot(HERO).resources[StarterHarness.MANA].native_at_scale(0), 6)


func test_dagger_echo_uses_the_paid_hand_and_one_contact_without_advancing_alternation() -> void:
	var arena := Arena.new(&"W06")
	_learn(_equip(arena, &"W06", true), 1, StarterCombat.ECHO_STRIKE)
	assert_true(arena.add(&"initial", 20, 0, 100))
	assert_eq(arena.attack(1, {StarterHarness.MANA: Quantity.from_count(2)}), StarterCombat.Attempt.COMMITTED)
	assert_eq(arena.settle(1).size(), 1)
	assert_false(arena.combat._left_dagger_next)
	assert_true(arena.move(&"initial", 200, 30))
	assert_true(arena.add(&"left", 28, -9, 100))
	assert_true(arena.add(&"farther", 40, -9, 100))
	assert_true(arena.add(&"right", 26, 9, 100))
	assert_true(arena.add(&"stock", 13, -5, 100, StarterHarness.OBJECT))
	var copied: Array[StringName] = []
	for tick: int in range(1, 27):
		assert_true(arena.combat.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(tick, 25)
			assert_eq(hit.origin.source_slot, StarterCombat.ECHO_SLOT)
			assert_eq(hit.family, &"W06")
			copied.append(hit.target)
	assert_eq(copied, [&"left"])
	assert_eq(arena.hp(&"stock").native_at_scale(0), 100)
	assert_false(arena.combat._left_dagger_next)
	var cues := arena.combat.cues().filter(func(cue: StarterCombat.Cue) -> bool: return cue.id == StarterCombat.ECHO_THRUST)
	assert_eq(cues.size(), 1)
	if not cues.is_empty():
		assert_eq([cues[0].position.x, cues[0].position.y, cues[0].reach, cues[0].radius], [0.0, -5.0, 50.0, 6.0])


func _spatial_power_rewards(arena: Arena, power: StringName, power_rank: int, spatial_rank: int) -> RunRewardQueue:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = power
	slots[1] = P15
	var prepared := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots,
		{P15: true, power: true})
	var rewards := RunRewardQueue.begin(prepared, RunRandom.new(3207), HERO)
	_learn(rewards, power_rank, power)
	_learn(rewards, spatial_rank)
	return rewards


func test_twin_mine_echoes_keep_separate_blasts_and_do_not_earn_tempo() -> void:
	var arena := Arena.new(&"W01")
	var rewards := _mine_echo_rewards(arena)
	_learn(rewards, 3, RunicMines.FAMILY)
	_learn(rewards, 3, StarterCombat.ECHO_STRIKE)
	var mines := RunicMines.create(HERO, rewards, arena.kernel, arena.geometry, StarterHarness.HOSTILE,
		StarterHarness.BLOCKER, arena.combat)
	var tempo := BattleTempo.new()
	assert_true(arena.add(&"near", -90, 0, 200))
	assert_true(arena.add(&"far", 90, 0, 200))
	var originals: Dictionary[int, int] = {}
	var copies: Dictionary[int, int] = {}
	for tick: int in range(1, 53):
		if tick == 13:
			assert_true(arena.move(&"near", -16, 0))
			assert_true(arena.move(&"far", 16, 0))
		assert_true(arena.combat.advance(tick))
		assert_true(mines.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			assert_eq(hit.family, RunicMines.FAMILY)
			tempo.observe(hit, HERO, &"W01", 1, tick)
			var slot := hit.origin.source_slot
			if WeaponEchoStrike.is_copy_origin(hit.family, slot):
				assert_eq(tick, 37)
				assert_eq(hit.components[0].hp_removed.native_at_scale(0), 13)
				copies[slot] = copies.get(slot, 0) + 1
			else:
				assert_eq(tick, 13)
				originals[slot] = originals.get(slot, 0) + 1
	assert_eq(originals, {4: 2, 5: 2})
	assert_eq(copies, {14: 2, 15: 2})
	assert_eq(tempo.bonus(38, 1, 1), 500)
	assert_eq(arena.hp(&"near").native_at_scale(0), 134)
	assert_eq(arena.hp(&"far").native_at_scale(0), 134)
	assert_true(mines.positions().is_empty())
	assert_null(arena.kernel.next_due())


func test_mine_echo_keeps_pressure_charge_and_tests_its_own_outer_edge() -> void:
	var arena := Arena.new(&"W01")
	var rewards := _mine_echo_rewards(arena)
	_learn(rewards, 5, RunicMines.FAMILY)
	_learn(rewards, 3, StarterCombat.ECHO_STRIKE)
	_learn(rewards, 5)
	var mines := RunicMines.create(HERO, rewards, arena.kernel, arena.geometry, StarterHarness.HOSTILE,
		StarterHarness.BLOCKER, arena.combat)
	assert_true(arena.add(&"trigger", -90, 0, 200))
	assert_true(arena.add(&"edge", 90, 0, 200))
	var traces: Array[Array] = []
	for tick: int in range(1, 75):
		if tick == 2:
			_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
			assert_true(arena.move(HERO, 0, 45))
		if tick == 34:
			assert_true(arena.move(&"trigger", -16, 0))
		if tick == 35:
			assert_true(arena.move(&"trigger", -90, 0))
			assert_true(arena.move(&"edge", -56, 0))
		assert_true(arena.combat.advance(tick, arena.candidates))
		assert_true(mines.advance(tick))
		for hit: CombatKernel.Hit in arena.settle(tick):
			traces.append([tick, hit.origin.source_slot, hit.target, hit.components[0].hp_removed.native_at_scale(2)])
		if tick == 58:
			var cues := arena.combat.cues().filter(func(cue: StarterCombat.Cue) -> bool: return cue.id == StarterCombat.ECHO_MINE)
			assert_eq(cues.size(), 1)
			if cues.size() == 1:
				assert_eq([cues[0].position.x, cues[0].position.y, cues[0].reach], [-16.0, 0.0, 46.8])
	assert_eq(traces, [[34, 4, &"trigger", 4500], [58, 14, &"edge", 3375]])
	assert_eq(arena.hp(&"edge").native_at_scale(2), 16625)
	assert_eq(mines.positions().size(), 1)


func test_mine_echo_cannot_be_added_after_placement_or_carried_from_a_prior_visit() -> void:
	for visit_changed: bool in [false, true]:
		var arena := Arena.new(&"W01")
		var rewards := _mine_echo_rewards(arena)
		_learn(rewards, 1, RunicMines.FAMILY)
		if visit_changed:
			_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
		var mines := RunicMines.create(HERO, rewards, arena.kernel, arena.geometry, StarterHarness.HOSTILE,
			StarterHarness.BLOCKER, arena.combat)
		assert_true(arena.add(&"trigger", 90, 0, 100))
		var contacts: Array[int] = []
		for tick: int in range(1, 52):
			if tick == 2:
				if visit_changed:
					var away := RealmGeometry.new(&"away")
					var at := RealmSweep.Point.new(0, 0)
					assert_true(arena.kernel.attach_geometry(away, StarterHarness.BLOCKER))
					assert_true(arena.kernel.transfer_player(HERO, 1, arena.geometry, away, at))
					assert_true(arena.kernel.transfer_player(HERO, 1, away, arena.geometry, at))
				else:
					_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
			if tick == 13:
				assert_true(arena.move(&"trigger", 0, 0))
			assert_true(arena.combat.advance(tick))
			assert_true(mines.advance(tick))
			for hit: CombatKernel.Hit in arena.settle(tick):
				contacts.append(tick)
				assert_eq(hit.origin.source_slot, RunicMines.FIRST_SLOT)
		assert_eq(contacts, [13])
		assert_eq(arena.hp(&"trigger").native_at_scale(0), 84)


func test_lance_echo_keeps_paid_width_and_starts_a_fresh_piercing_count() -> void:
	var arena := Arena.new(&"W01")
	var rewards := _lance_echo_rewards(arena)
	_learn(rewards, 5, SpectralLance.FAMILY)
	_learn(rewards, 3, StarterCombat.ECHO_STRIKE)
	var lance := SpectralLance.create(HERO, rewards, arena.kernel, arena.geometry,
		StarterHarness.HOSTILE, StarterHarness.BLOCKER)
	assert_true(arena.add(&"first", 60, 0, 100))
	assert_true(arena.add(&"wide", 110, 7, 100))
	var original: Array[Array] = []
	var copied: Array[Array] = []
	var saw_width := false
	var tempo := BattleTempo.new()
	for tick: int in range(1, 51):
		if tick == 2:
			_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
		assert_true(lance.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in _close_echo_groups(arena, lance.observe_closed_group, tick):
			assert_eq(hit.family, SpectralLance.FAMILY)
			assert_eq(hit.origin.activation, 1)
			tempo.observe(hit, HERO, &"W01", 1, tick)
			var trace := [hit.target, hit.components[0].hp_removed.native_at_scale(0)]
			if WeaponEchoStrike.is_copy_origin(hit.family, hit.origin.source_slot):
				copied.append(trace)
			else:
				original.append(trace)
		for cue: StarterCombat.Cue in lance.echo_cues(tick):
			saw_width = true
			assert_eq(cue.radius, 6.0)
			assert_eq([cue.heading.x, cue.heading.y], [1.0, 0.0])
	assert_eq(original, [[&"first", 20], [&"wide", 25]])
	assert_eq(copied, [[&"first", 12], [&"wide", 15]])
	assert_true(saw_width)
	assert_eq(tempo.bonus(45, 1, 1), 1000)
	assert_eq(arena.hp(&"first").native_at_scale(0), 68)
	assert_eq(arena.hp(&"wide").native_at_scale(0), 60)
	assert_true(lance.echo_cues(50).is_empty())


func test_lance_echo_uses_current_cover_and_only_adapts_at_release() -> void:
	for screened: bool in [false, true]:
		var arena := Arena.new(&"W01")
		var rewards := _lance_echo_rewards(arena)
		_learn(rewards, 1, SpectralLance.FAMILY)
		_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
		var lance := SpectralLance.create(HERO, rewards, arena.kernel, arena.geometry,
			StarterHarness.HOSTILE, StarterHarness.BLOCKER)
		assert_true(arena.add(&"original", 60, 0, 100))
		assert_true(arena.add(&"new", 0, 90, 100))
		var copied: Array[StringName] = []
		for tick: int in range(1, 52):
			if tick == 11:
				assert_true(arena.move(&"original", 100, 70))
				assert_true(arena.move(HERO, 20, 0))
				if screened:
					var edge := RealmOutline.Edge.new()
					edge.first = RealmSweep.Point.new(-8, 35)
					edge.last = RealmSweep.Point.new(65, 35)
					assert_true(arena.geometry.add_segment(&"screen", 0, edge, StarterHarness.BLOCKER, false))
			assert_true(lance.advance(tick, arena.candidates))
			for hit: CombatKernel.Hit in _close_echo_groups(arena, lance.observe_closed_group, tick):
				if hit.origin.source_slot == WeaponEchoStrike.LANCE_COPY_SLOT:
					copied.append(hit.target)
			if not screened:
				for cue: StarterCombat.Cue in lance.echo_cues(tick):
					assert_eq([cue.position.x, cue.heading.x, cue.heading.y], [0.0, 0.0, 1.0])
		assert_eq(copied, [] if screened else [&"new"])
		assert_eq(arena.hp(&"original").native_at_scale(0), 88)
		assert_eq(arena.hp(&"new").native_at_scale(2), 10000 if screened else 9220)


func _lance_echo_rewards(arena: Arena) -> RunRewardQueue:
	var echo := StarterCombat.ECHO_STRIKE
	var lance := SpectralLance.FAMILY
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = echo
	slots[1] = lance
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {echo: true, lance: true})
	return RunRewardQueue.begin(prep, RunRandom.new(17), HERO)


func _close_echo_groups(arena: Arena, observe: Callable, tick: int) -> Array[CombatKernel.Hit]:
	var now := CombatInstant.at_tick(tick)
	var due := arena.kernel.next_due()
	var hits: Array[CombatKernel.Hit] = []
	while due != null and due.order_against(now) != RealmCircleTime.Order.AFTER:
		var group := arena.kernel.resolve_next(now)
		assert_eq(group.result, CombatKernel.Result.CLOSED)
		if group.result != CombatKernel.Result.CLOSED:
			break
		observe.call(group)
		hits.append_array(group.hits)
		due = arena.kernel.next_due()
	arena.kernel.advance_survival(now)
	return hits


func test_familiar_echo_copies_both_paid_quills_and_counts_their_shared_target_once() -> void:
	var arena := Arena.new(&"W01")
	var rewards := _familiar_echo_rewards(arena)
	_learn(rewards, 5, SketchFamiliar.FAMILY)
	_learn(rewards, 3, StarterCombat.ECHO_STRIKE)
	var familiar := SketchFamiliar.create(arena.kernel, arena.geometry, HERO, rewards,
		StarterHarness.HOSTILE, StarterHarness.BLOCKER)
	assert_true(arena.add(&"first", 40, 0, 200))
	assert_true(arena.add(&"second", 60, 0, 200))
	var copies: Array[Array] = []
	var launch: Array[float] = []
	for tick: int in range(1, 58):
		if tick == 10:
			_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
			assert_true(arena.move(HERO, 0, 25))
		assert_true(familiar.advance(tick, arena.candidates))
		for hit: CombatKernel.Hit in _close_echo_groups(arena, familiar.observe_closed_group, tick):
			if hit.origin.source_slot == WeaponEchoStrike.FAMILIAR_COPY_SLOT:
				assert_eq(hit.origin.activation, 1)
				copies.append([hit.target, hit.components[0].hp_removed.native_at_scale(2)])
		var cues := familiar.echo_cues(tick)
		if launch.is_empty() and not cues.is_empty():
			assert_eq(cues.size(), 2)
			for cue: StarterCombat.Cue in cues:
				launch.append(cue.position.y)
				assert_eq(cue.radius, 1.0)
			assert_true(familiar.dart_positions().is_empty())
	assert_eq(copies, [[&"first", 720], [&"first", 720], [&"second", 720], [&"second", 720]])
	assert_eq(launch.size(), 2)
	if launch.size() == 2:
		assert_almost_eq(launch[0], -launch[1], 0.000001)
	assert_eq(arena.hp(&"first").native_at_scale(2), 16160)
	assert_eq(arena.hp(&"second").native_at_scale(2), 16160)
	assert_true(familiar.echo_cues(57).is_empty())


func test_familiar_echo_adapts_from_the_paid_origin_and_keeps_real_cover() -> void:
	for screened: bool in [false, true]:
		var arena := Arena.new(&"W01")
		var rewards := _familiar_echo_rewards(arena)
		_learn(rewards, 1, SketchFamiliar.FAMILY)
		_learn(rewards, 5, StarterCombat.ECHO_STRIKE)
		var familiar := SketchFamiliar.create(arena.kernel, arena.geometry, HERO, rewards,
			StarterHarness.HOSTILE, StarterHarness.BLOCKER)
		assert_true(arena.add(&"old", 45, 0, 100))
		assert_true(arena.add(&"new", -3, 75, 100))
		var copies: Array[StringName] = []
		for tick: int in range(1, 56):
			if tick == 12:
				assert_true(arena.move(&"old", 90, 55))
				if screened:
					var wall := RealmOutline.Edge.new()
					wall.first = RealmSweep.Point.new(-18, 30)
					wall.last = RealmSweep.Point.new(60, 30)
					assert_true(arena.geometry.add_segment(&"screen", 0, wall, StarterHarness.BLOCKER, false))
			assert_true(familiar.advance(tick, arena.candidates))
			for hit: CombatKernel.Hit in _close_echo_groups(arena, familiar.observe_closed_group, tick):
				if hit.origin.source_slot == WeaponEchoStrike.FAMILIAR_COPY_SLOT:
					copies.append(hit.target)
			if not screened:
				for cue: StarterCombat.Cue in familiar.echo_cues(tick):
					assert_eq([cue.position.x, cue.heading.x, cue.heading.y], [-3.0, 0.0, 1.0])
		assert_eq(copies, [] if screened else [&"new"])
		assert_eq(arena.hp(&"old").native_at_scale(0), 92)
		assert_eq(arena.hp(&"new").native_at_scale(2), 10000 if screened else 9480)


func _familiar_echo_rewards(arena: Arena) -> RunRewardQueue:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = SketchFamiliar.FAMILY
	slots[1] = StarterCombat.ECHO_STRIKE
	var ownership: Dictionary[StringName, bool] = {SketchFamiliar.FAMILY: true, StarterCombat.ECHO_STRIKE: true}
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, ownership)
	return RunRewardQueue.begin(prep, RunRandom.new(17), HERO)


func _mine_echo_rewards(arena: Arena) -> RunRewardQueue:
	var echo := StarterCombat.ECHO_STRIKE
	var mine := RunicMines.FAMILY
	var slots: Array[StringName] = [mine, echo, P15]
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	for index: int in range(3, slots.size()):
		slots[index] = &""
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, {mine: true, echo: true, P15: true})
	var rewards := RunRewardQueue.begin(prep, RunRandom.new(17), HERO)
	arena.combat = StarterCombat.create(arena.rules, arena.catalog, prep, arena.kernel, arena.geometry,
		HERO, StarterHarness.HOSTILE, StarterHarness.HOSTILE, StarterHarness.BLOCKER, rewards)
	return rewards


func _equip(arena: Arena, weapon: StringName, with_echo: bool = false,
		runes: Array[StringName] = [&"", &""]) -> RunRewardQueue:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P15
	assert_null(RunPreparation.select(arena.catalog, &"H01", weapon, [&"", &""], slots, {}))
	if with_echo:
		slots[1] = StarterCombat.ECHO_STRIKE
	var unlocked: Dictionary[StringName, bool] = {P15: true, weapon: true, &"R05": true}
	var prepared := RunPreparation.select(arena.catalog, &"H01", weapon, runes, slots, unlocked)
	var rewards := RunRewardQueue.begin(prepared, RunRandom.new(17), HERO)
	assert_eq(rewards.rank(P15), 0)
	arena.combat = StarterCombat.create(arena.rules, arena.catalog, prepared, arena.kernel, arena.geometry,
		HERO, StarterHarness.HOSTILE | StarterHarness.OBJECT, StarterHarness.HOSTILE, StarterHarness.BLOCKER, rewards)
	return rewards


func _learn(queue: RunRewardQueue, target: int, power: StringName = P15) -> void:
	var step := 1
	while queue.rank(power) < target and step < 64:
		var offer := queue.read_offer(queue.earn(step))
		if offer.options.has(power):
			assert_eq(queue.select(offer.ordinal, power), RunRewardQueue.Selection.APPLIED)
		step += 1
	assert_eq(queue.rank(power), target)
