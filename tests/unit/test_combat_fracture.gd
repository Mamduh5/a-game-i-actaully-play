extends GutTest

const Arena := preload("res://tests/unit/test_starter_combat.gd").Arena
const HERO := &"hero"
const ALLY := &"ally"
const FOE := &"foe"
const P08 := CombatFracture.ID


func test_owner_stocks_share_a_cap_and_expire_independently() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 20, 0, 1000))
	assert_true(arena.add(ALLY, 0, 20, 100, 4))
	assert_true(_armor(arena, FOE))
	assert_true(arena.kernel.bind_fracture(HERO, _rewards(arena, HERO, 1)))
	assert_true(arena.kernel.bind_fracture(ALLY, _rewards(arena, ALLY, 2)))
	for tick: int in range(1, 5):
		assert_true(arena.admit_swing(_weapon(arena, ALLY, 20, tick), FOE, tick))
		assert_true(arena.admit_swing(_weapon(arena, HERO, 20, tick), FOE, tick))
		var hits := arena.settle(tick)
		assert_eq(hits.size(), 2)
		for hit: CombatKernel.Hit in hits:
			assert_eq(hit.fracture_before, mini((tick - 1) * 1250, 3000))
			assert_true(hit.fracture_applied)
			if tick == 1:
				assert_eq(hit.components[0].incoming.native_at_scale(0), 10)
	assert_true(arena.admit_swing(_weapon(arena, ALLY, 20, 5), FOE, 5))
	assert_eq(arena.settle(5).size(), 1)
	var stock := arena.kernel.actor_snapshot(FOE).fracture
	assert_eq(stock.stacks_at(HERO, CombatInstant.at_tick(184)), 3)
	assert_eq(stock.stacks_at(ALLY, CombatInstant.at_tick(184)), 3)
	assert_eq(stock.reduction_at(CombatInstant.at_tick(184)), 3000)
	assert_eq(stock.reduction_at(CombatInstant.at_tick(185)), 2250)
	assert_eq(stock.reduction_at(CombatInstant.at_tick(186)), 0)
	for tick: int in [184, 185, 186]:
		var neutral := arena.swing_action(ALLY, 20, tick)
		neutral.components[0].kind = CombatAction.Damage.MAGICAL
		assert_true(arena.admit_swing(neutral, FOE, tick))
		var hits := arena.settle(tick)
		assert_eq(hits.size(), 1)
		assert_false(hits[0].fracture_applied)
		var incoming := hits[0].components[0].incoming
		var expected: int = [117647, 112676, 100000][tick - 184]
		assert_gte(incoming.compare(Quantity.from_count(expected - 2, 4)), 0)
		assert_lte(incoming.compare(Quantity.from_count(expected + 2, 4)), 0)


func test_deepening_cracks_refreshes_only_the_applying_owners_curve() -> void:
	var stock := CombatFracture.new()
	var at := CombatInstant.at_tick(1)
	assert_true(stock.apply(HERO, 2, at))
	assert_eq(stock.reduction_at(at), 750)
	var snapshot := stock.copy()
	at = CombatInstant.at_tick(2)
	assert_true(stock.apply(HERO, 3, at))
	assert_eq(stock.reduction_at(at), 1650)
	assert_eq(snapshot.reduction_at(at), 750)
	assert_true(stock.apply(ALLY, 1, at))
	assert_eq(stock.reduction_at(at), 2150)
	at = CombatInstant.at_tick(3)
	assert_true(stock.apply(HERO, 3, at))
	assert_eq(stock.reduction_at(at), 3000)
	assert_eq(stock.reduction_at(CombatInstant.at_tick(183)), 2700)
	assert_true(stock.apply(HERO, 4, CombatInstant.at_tick(183)))
	assert_eq(stock.reduction_at(CombatInstant.at_tick(363)), 3000)
	assert_true(stock.apply(HERO, 4, CombatInstant.at_tick(364)))
	assert_eq(stock.reduction_at(CombatInstant.at_tick(364)), 800)
	assert_true(stock.apply(HERO, 4, CombatInstant.at_tick(365)))
	assert_eq(stock.reduction_at(CombatInstant.at_tick(365)), 1800)


func test_total_exposure_benefits_the_party_once_and_ends_with_the_last_full_stock() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 20, 0, 1000))
	assert_true(arena.add(ALLY, 0, 20, 100, 4))
	assert_true(arena.add(&"outsider", -20, 0, 100))
	var defense := CombatantState.Defense.new()
	defense.vulnerability = Quantity.from_count(2)
	assert_true(arena.kernel.set_defense(FOE, 1, CombatAction.Damage.PHYSICAL, defense))
	for seat: StringName in [HERO, ALLY]:
		assert_true(arena.kernel.bind_fracture(seat, _rewards(arena, seat, 5)))
	for tick: int in range(1, 4):
		for seat: StringName in [HERO, ALLY]:
			assert_true(arena.admit_swing(_weapon(arena, seat, 1, tick), FOE, tick))
		var building := arena.settle(tick)
		assert_eq(building.size(), 2)
		for hit: CombatKernel.Hit in building:
			assert_eq(hit.exposure_before, 0)
			assert_eq(hit.components[0].incoming.native_at_scale(0), 2)
	# Only the second owner refreshes. Its own full stock survives the first's expiry.
	assert_true(arena.admit_swing(_weapon(arena, ALLY, 20, 4), FOE, 4))
	assert_eq(arena.settle(4)[0].components[0].incoming.native_at_scale(0), 46)
	assert_true(arena.swing_from(&"outsider", FOE, 20, 5))
	assert_eq(arena.settle(5)[0].components[0].incoming.native_at_scale(0), 40)
	assert_true(arena.swing_from(HERO, FOE, 20, 184))
	assert_eq(arena.settle(184)[0].components[0].incoming.native_at_scale(0), 46)
	assert_true(arena.swing_from(ALLY, FOE, 20, 185))
	assert_eq(arena.settle(185)[0].components[0].incoming.native_at_scale(0), 40)


func test_only_qualified_hostile_hits_on_live_creatures_apply_a_stack() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 20, 0, 100))
	assert_true(arena.add(ALLY, 0, 20, 100, 4))
	assert_true(arena.kernel.bind_fracture(HERO, _rewards(arena, HERO, 1)))
	var ward := CombatAction.BarrierGrant.new()
	ward.id = &"ward"
	ward.mask = CombatAction.Damage.PHYSICAL | CombatAction.Damage.MAGICAL
	ward.capacity = Quantity.from_count(50)
	assert_true(arena.swing_from(FOE, HERO, 0, 1, false, ward))
	assert_eq(arena.settle(1).size(), 1)
	var mixed := _weapon(arena, HERO, 5, 2)
	var magic := CombatAction.Component.new()
	magic.kind = CombatAction.Damage.MAGICAL
	magic.base = Quantity.from_count(5)
	mixed.components.append(magic)
	assert_true(arena.admit_swing(mixed, FOE, 2))
	var hits := arena.settle(2)
	assert_eq(hits.size(), 1)
	assert_true(hits[0].fracture_applied)
	assert_eq(arena.hp(FOE).native_at_scale(0), 100)
	var immune := CombatantState.Defense.new()
	immune.immune = true
	assert_true(arena.kernel.set_defense(FOE, 1, CombatAction.Damage.PHYSICAL, immune))
	assert_true(arena.admit_swing(_weapon(arena, HERO, 4, 3), FOE, 3))
	hits = arena.settle(3)
	assert_true(hits[0].accepted)
	assert_false(hits[0].fracture_applied)
	assert_true(arena.admit_swing(_weapon(arena, HERO, 4, 4), ALLY, 4, false))
	assert_false(arena.settle(4)[0].fracture_applied)
	assert_null(arena.kernel.actor_snapshot(ALLY).fracture)
	var before := arena.kernel.actor_snapshot(FOE).fracture
	assert_eq(before.stacks_at(HERO, CombatInstant.at_tick(4)), 1)
	assert_true(arena.kernel.set_defense(FOE, 1, CombatAction.Damage.PHYSICAL, CombatantState.Defense.new()))
	assert_true(arena.admit_swing(_weapon(arena, HERO, 200, 5), FOE, 5))
	var slain := arena.settle(5)[0]
	assert_true(slain.eliminated)
	assert_false(slain.fracture_applied)
	assert_true(arena.kernel.reanimate_spawn(FOE, 1, CombatInstant.at_tick(5), Quantity.from_count(1)))
	assert_null(arena.kernel.actor_snapshot(FOE).fracture)


func test_pr10_child_keeps_parent_prestate_across_a_private_yield() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 20, 0, 100))
	assert_true(_armor(arena, FOE))
	var companion := _lightning_seat()
	assert_true(arena.kernel.add_actor(companion))
	assert_true(arena.geometry.add_circle(ALLY, 0, RealmSweep.Point.new(0, 20), 4.0, 4))
	assert_true(arena.kernel.bind_fracture(ALLY, _rewards(arena, ALLY, 1)))
	assert_true(arena.admit_swing(_weapon(arena, ALLY, 20, 1), FOE, 1))
	var now := CombatInstant.at_tick(1)
	assert_eq(arena.kernel.resolve_next(now, 1).result, CombatKernel.Result.YIELDED)
	assert_null(arena.kernel.actor_snapshot(FOE).fracture)
	assert_eq(arena.hp(FOE).native_at_scale(0), 100)
	var finished := arena.kernel.resolve_next(now)
	assert_eq(finished.result, CombatKernel.Result.CLOSED)
	assert_eq(finished.hits.size(), 2)
	assert_true(finished.hits[0].fracture_applied)
	assert_false(finished.hits[1].fracture_applied)
	assert_eq(finished.hits[1].fracture_before, 0)
	assert_eq(finished.hits[1].components[0].incoming.native_at_scale(0), 10)
	assert_eq(arena.hp(FOE).native_at_scale(0), 80)


func test_same_target_lightning_uses_the_pre_wave_exposure_at_the_third_stack() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 20, 0, 1000))
	assert_true(arena.kernel.add_actor(_lightning_seat()))
	assert_true(arena.geometry.add_circle(ALLY, 0, RealmSweep.Point.new(0, 20), 4.0, 4))
	assert_true(arena.kernel.bind_fracture(HERO, _rewards(arena, HERO, 5)))
	for tick: int in [1, 2, 3]:
		assert_true(arena.admit_swing(_weapon(arena, HERO, 1, tick), FOE, tick))
		if tick == 3:
			assert_true(arena.admit_swing(_weapon(arena, ALLY, 10, tick), FOE, tick))
		var hits := arena.settle(tick)
		if tick == 3:
			assert_eq(hits.size(), 3)
			var child := hits.back() as CombatKernel.Hit
			assert_eq(child.family, &"R02.lightning")
			assert_eq(child.exposure_before, 0)
			assert_eq(child.components[0].incoming.native_at_scale(0), 20)
	assert_true(arena.swing_from(ALLY, FOE, 20, 4))
	assert_eq(arena.settle(4)[0].components[0].incoming.native_at_scale(0), 23)


func test_bleed_samples_existing_fracture_and_does_not_refresh_it() -> void:
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 20, 0, 1000))
	assert_true(_armor(arena, FOE))
	assert_true(arena.kernel.bind_fracture(HERO, _rewards(arena, HERO, 2)))
	var attack := _weapon(arena, HERO, 20, 1)
	var bleed := CombatBleedLedger.Application.new()
	bleed.offense = attack.components[0].copy()
	bleed.capacity = 1
	bleed.period = 5
	bleed.duration = 10
	attack.bleed = bleed
	assert_true(arena.admit_swing(attack, FOE, 1))
	assert_true(arena.settle(1)[0].fracture_applied)
	var due := arena.settle(6)
	assert_eq(due.size(), 1)
	assert_eq(due[0].family, &"R01.bleed")
	assert_eq(due[0].fracture_before, 750)
	assert_false(due[0].fracture_applied)
	assert_eq(due[0].components[0].incoming.compare(Quantity.from_count(10)), 1)
	assert_eq(arena.kernel.actor_snapshot(FOE).fracture.stacks_at(HERO, CombatInstant.at_tick(182)), 0)


static func _lightning_seat() -> CombatantState:
	var companion := Arena.make_actor(ALLY, 100, CombatOrigin.Provenance.SEAT)
	var recorded := CombatFollowUp.new()
	recorded.id = &"R02.lightning"
	recorded.family = recorded.id
	recorded.cause = CombatFollowUp.Cause.PAID_HIT
	recorded.inherit_parent_statuses = true
	recorded.resource = &"charge"
	recorded.cost = Quantity.from_count(1)
	recorded.component = CombatAction.Component.new()
	recorded.component.kind = CombatAction.Damage.MAGICAL
	recorded.component.base = Quantity.from_count(20)
	companion.follow_ups.append(recorded)
	companion.resources[recorded.resource] = recorded.cost
	return companion


func test_extended_fracture_retains_the_exact_fraction_of_the_application() -> void:
	var stock := CombatFracture.new()
	var mid := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.5, 0.5)
	var later := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.75, 0.75)
	assert_true(stock.apply(HERO, 1, CombatInstant.at_contact(10, mid), 270))
	assert_eq(stock.stacks_at(HERO, CombatInstant.at_tick(280)), 1)
	assert_eq(stock.stacks_at(HERO, CombatInstant.at_contact(280, mid)), 1)
	assert_eq(stock.stacks_at(HERO, CombatInstant.at_contact(280, later)), 0)


func test_lingering_rank_is_snapshotted_on_the_attack_and_renewal_uses_the_new_offer() -> void:
	const P16 := StarterCombatRules.LINGERING_ESSENCE
	var arena := Arena.new(&"W01")
	assert_true(arena.add(FOE, 20, 0, 1000))
	assert_true(arena.add(ALLY, 0, 20, 100, 4))
	var powers := _rewards(arena, HERO, 1, true)
	assert_true(arena.kernel.bind_fracture(HERO, powers))
	assert_true(arena.kernel.bind_fracture(ALLY, _rewards(arena, ALLY, 1)))
	var delayed := _weapon(arena, HERO, 20, 1)
	assert_true(arena.admit_swing(delayed, FOE, 12))
	for tick: int in range(20, 80):
		if powers.rank(P16) == 2:
			break
		var offer := powers.read_offer(powers.earn(tick))
		if offer.options.has(P16):
			assert_eq(powers.select(offer.ordinal, P16), RunRewardQueue.Selection.APPLIED)
	assert_eq(powers.rank(P16), 2)
	assert_true(arena.settle(12)[0].fracture_applied)
	var first := arena.kernel.actor_snapshot(FOE).fracture
	assert_eq(first.stacks_at(HERO, CombatInstant.at_tick(192)), 1)
	assert_eq(first.stacks_at(HERO, CombatInstant.at_tick(193)), 0)
	assert_true(arena.admit_swing(_weapon(arena, HERO, 20, 15), FOE, 15))
	assert_true(arena.admit_swing(_weapon(arena, ALLY, 20, 15), FOE, 15))
	assert_eq(arena.settle(15).size(), 2)
	var renewed := arena.kernel.actor_snapshot(FOE).fracture
	assert_eq(renewed.stacks_at(HERO, CombatInstant.at_tick(285)), 2)
	assert_eq(renewed.stacks_at(HERO, CombatInstant.at_tick(286)), 0)
	assert_eq(renewed.stacks_at(ALLY, CombatInstant.at_tick(195)), 1)
	assert_eq(renewed.stacks_at(ALLY, CombatInstant.at_tick(196)), 0)
	assert_eq(renewed.reduction_at(CombatInstant.at_tick(196)), 1000)


func _rewards(arena: Arena, seat: StringName, rank: int, prepare_lingering := false) -> RunRewardQueue:
	var slots: Array[StringName] = [P08]
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	for index: int in range(1, slots.size()):
		slots[index] = &""
	var known: Dictionary[StringName, bool] = {}
	if prepare_lingering:
		slots[1] = StarterCombatRules.LINGERING_ESSENCE
		known[slots[1]] = true
	var prep := RunPreparation.select(arena.catalog, &"H01", &"W01", [&"", &""], slots, known)
	var queue := RunRewardQueue.begin(prep, RunRandom.new(17), seat)
	for tick: int in range(1, 20):
		if queue.rank(P08) == rank:
			break
		var offer := queue.read_offer(queue.earn(tick))
		if offer.options.has(P08):
			queue.select(offer.ordinal, P08)
	assert_eq(queue.rank(P08), rank)
	return queue


static func _weapon(arena: Arena, source: StringName, amount: int, tick: int) -> CombatAction:
	var action := arena.swing_action(source, amount, tick)
	action.family = &"W01"
	return action


static func _armor(arena: Arena, actor: StringName) -> bool:
	var defense := CombatantState.Defense.new()
	defense.rating = Quantity.from_count(100)
	return (arena.kernel.set_defense(actor, 1, CombatAction.Damage.PHYSICAL, defense)
		and arena.kernel.set_defense(actor, 1, CombatAction.Damage.MAGICAL, defense))
