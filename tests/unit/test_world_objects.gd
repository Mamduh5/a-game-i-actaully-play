extends GutTest

const RULES := preload("res://src/world/objects/world_objects.tres")
const CREATURE := 2

var _world: WorldExploration
var _layout: WorldTopology
var _field: WorldObjectField
var _entry: RealmSweep.Point


func before_each() -> void:
	_layout = WorldTopology.generate_optional(7, &"silent_garden")
	_world = WorldExploration.create(_layout, [&"host"])
	_field = WorldObjectField.create(_world, RULES, CREATURE)
	_entry = _layout.center(WorldTopology.ENTRY)


func test_contact_step_orders_reverse_deliveries_and_coalesces_tied_parts() -> void:
	assert_true(_field.place(&"pillar", &"fallen_pillar", _point(-10, 39)))
	var early := _hit(&"pillar", 3, _origin(&"host", CombatOrigin.Provenance.SEAT, 1))
	var same := _hit(&"pillar", 3, early.origin, CombatAction.Damage.PHYSICAL, 2)
	var late := _hit(&"pillar", 4, _origin(&"host", CombatOrigin.Provenance.SEAT, 2))
	early.contact.proof = RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.25, 0.25)
	same.contact.proof = early.contact.proof.copy()
	late.contact.proof = RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 1.0, 1.0)
	var step := _field.plan_contact_step(2, [late, same, early], [])
	assert_not_null(step)
	if step == null:
		return
	assert_eq(step.next_due().order_against(CombatInstant.at_contact(2, early.contact.proof)), RealmCircleTime.Order.SAME)
	# The delivery owner can reuse its input after planning the interval.
	early.amount = Quantity.from_count(30)
	same.origin.owner = &"rewritten"
	late.contact.entity = &"elsewhere"
	var first := step.settle_next()
	assert_not_null(first)
	if first == null:
		return
	assert_eq(first.damage.size(), 1)
	assert_eq(first.damage[0].origin.owner, &"host")
	assert_eq(first.damage[0].paid.native_at_scale(0), 3)
	assert_eq(step.next_due().order_against(CombatInstant.at_tick(3)), RealmCircleTime.Order.SAME)
	var last := step.settle_next()
	assert_not_null(last)
	if last != null:
		assert_eq(last.damage[0].paid.native_at_scale(0), 4)
	assert_null(step.next_due())
	assert_null(step.settle_next())


func test_contact_step_combines_a_direct_hit_with_a_real_compound_collision() -> void:
	assert_true(_field.place(&"pillar", &"fallen_pillar", _point(-10, 49)))
	assert_true(_world.geometry().add_circle(&"foe", 0, _point(12, 78), 3.0, CREATURE))
	var cause := _origin(&"host", CombatOrigin.Provenance.SEAT, 1)
	assert_true(_field.apply_impulse(&"pillar", RealmSweep.Point.new(0, 12000), CombatInstant.at_tick(1), cause))
	var moved := _field.advance_movable(&"pillar", 2, {&"foe": WorldMomentum.create(2.0, 0.0)})
	assert_not_null(moved)
	if moved == null or moved.collisions.size() != 1:
		fail_test("Expected a certified impact at the tip")
		return
	# Inject a direct hit at the physical impact instant to challenge co-settlement.
	var hit := _hit(&"pillar", 2, _origin(&"guest", CombatOrigin.Provenance.SEAT, 2))
	hit.contact.proof = moved.collisions[0].contact.proof.copy()
	var step := _field.plan_contact_step(2, [hit], moved.collisions)
	assert_not_null(step)
	if step == null:
		return
	moved.collisions[0].impact.strength = 0.0
	moved.collisions[0].contact.entity = &"elsewhere"
	var posted := step.settle_next()
	assert_not_null(posted)
	if posted != null:
		assert_eq(posted.creature_impacts.size(), 1)
		assert_eq(posted.creature_impacts[0].collision.contact.entity, &"foe")
		assert_true(posted.damage.any(func(debit: WorldExploration.SolidDamage) -> bool:
			return debit.origin != null and debit.origin.owner == &"guest" and debit.paid.compare(Quantity.from_count(2)) == 0))
	assert_null(step.next_due())


func test_contact_step_retains_refused_group_across_a_due_reaction() -> void:
	assert_true(_field.place(&"pillar", &"brittle_pillar", _point(-42, 42)))
	assert_true(_field.place(&"crate", &"loose_crate", _point(48, 42)))
	var trigger := _hit(&"pillar", 30, null)
	trigger.neutral_cause = &"collapse_fault"
	assert_not_null(_settle(2, [trigger]))
	var hit := _hit(&"crate", 2, _origin(&"host", CombatOrigin.Provenance.SEAT, 2))
	hit.contact.proof = RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.5, 0.5)
	var step := _field.plan_contact_step(38, [hit], [])
	assert_not_null(step)
	if step == null:
		return
	var due := step.next_due()
	assert_null(step.settle_next())
	assert_eq(step.next_due().order_against(due), RealmCircleTime.Order.SAME)
	assert_not_null(_field.settle_reactions(CombatInstant.at_tick(38)))
	var posted := step.settle_next()
	assert_not_null(posted)
	if posted != null:
		assert_eq(posted.damage.size(), 1)
		assert_eq(posted.damage[0].paid.native_at_scale(0), 2)
	assert_null(step.settle_next())


func test_contact_step_rejects_ambiguous_order_before_any_durability_is_spent() -> void:
	assert_true(_field.place(&"crate", &"loose_crate", _point(0, 54)))
	var first := _hit(&"crate", 1, _origin(&"host", CombatOrigin.Provenance.SEAT, 1))
	var other := _hit(&"crate", 1, _origin(&"host", CombatOrigin.Provenance.SEAT, 2))
	first.contact.proof = RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.2, 0.6)
	other.contact.proof = RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.4, 0.7)
	assert_null(_field.plan_contact_step(2, [first, other], []))
	assert_null(_field.plan_contact_step(2, [other, first], []))
	other.contact.proof = RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.0, 0.0)
	assert_null(_field.plan_contact_step(2, [first], []))
	assert_null(_field.plan_contact_step(2, [other, first], []))
	var step := _field.plan_contact_step(2, [other], [])
	assert_not_null(step)
	if step != null:
		var result := step.settle_next()
		assert_not_null(result)
		if result != null:
			assert_eq(result.damage[0].paid.native_at_scale(0), 1)


func test_catalog_contains_twelve_base_profiles_and_functional_regional_variants() -> void:
	assert_true(RULES.is_valid())
	assert_eq(RULES.profiles.size(), 22)
	assert_gt(RULES.lookup(&"stone_boulder").mass, RULES.lookup(&"loose_crate").mass)
	assert_gt(RULES.lookup(&"burial_sarcophagus").resistance, RULES.lookup(&"broken_construct").resistance)
	assert_gt(RULES.lookup(&"fallen_pillar").radius, RULES.lookup(&"stone_boulder").radius)
	assert_gt(RULES.lookup(&"wilds_spore_pod").warning_ticks, RULES.lookup(&"volatile_vessel").warning_ticks)
	assert_gt(RULES.lookup(&"expanse_runic_crystal").effect_radius, RULES.lookup(&"volatile_crystal").effect_radius)
	assert_gt(RULES.lookup(&"lands_iron_sarcophagus").resistance, RULES.lookup(&"burial_sarcophagus").resistance)
	assert_false(RULES.lookup(&"wilds_tangled_roots").accepts(CombatAction.Damage.MAGICAL))
	assert_false(RULES.lookup(&"expanse_runic_crystal").accepts(CombatAction.Damage.PHYSICAL))


func test_selection_prefers_hostiles_and_only_deliberately_targets_dangerous_objects() -> void:
	assert_true(_field.place(&"barricade", &"fragile_barricade", _point(-52)))
	assert_true(_field.place(&"hazard", &"volatile_crystal", _point(50)))
	assert_true(_field.place(&"hidden", &"sealed_cache", _point(0, -48)))
	var targeting := PlayerTargeting.new()
	var candidates := _field.attack_candidates(CombatAction.Damage.PHYSICAL)
	assert_eq(candidates.size(), 2)
	assert_eq(targeting.attack_target(_entry, 80.0, candidates), &"barricade")
	assert_eq(targeting.attack_target(_point(50), 12.0, candidates), &"")
	assert_eq(targeting.select(_entry, _point(0, -48), 82.0, candidates), &"")
	var hostile := PlayerTargeting.Candidate.new()
	hostile.id = &"threat"
	hostile.position = _point(68)
	hostile.kind = PlayerTargeting.Kind.HOSTILE
	hostile.compatible = true
	hostile.known = true
	candidates.append(hostile)
	assert_eq(targeting.attack_target(_entry, 80.0, candidates), &"threat")
	assert_eq(targeting.select(_entry, _point(50), 80.0, candidates), &"hazard")
	assert_eq(targeting.attack_target(_entry, 80.0, candidates), &"hazard")
	assert_true(_field.discover(&"hidden"))
	var ids := _field.attack_candidates(CombatAction.Damage.PHYSICAL).map(
		func(candidate: PlayerTargeting.Candidate) -> StringName: return candidate.id)
	assert_eq(ids, [&"barricade", &"hazard", &"hidden"], "Published object candidates use lexical placement order.")


func test_cache_contents_require_discovery_and_cannot_be_claimed_twice_on_revisit() -> void:
	assert_true(_field.place(&"hidden", &"sealed_cache", _point(48)))
	assert_true(_world.geometry().add_circle(&"host", 0, _point(-45), 4.0, CREATURE))
	var player := _origin(&"host", CombatOrigin.Provenance.SEAT, 1)
	var blind := _hit(&"hidden", 100, player)
	var early := _settle(2, [blind])
	assert_not_null(early)
	if early == null:
		return
	assert_eq(early.damage.size(), 0)
	assert_null(_field.take_contents(&"hidden", &"host", 0, 30.0))
	assert_true(_field.discover(&"hidden"))
	assert_false(_field.discover(&"hidden"))
	var broke := _settle(3, [_hit(&"hidden", 100, player)])
	assert_not_null(broke)
	if broke == null or broke.damage.size() != 1:
		fail_test("Expected one discovered cache destruction")
		return
	assert_true(broke.damage[0].destroyed)
	assert_eq(broke.damage[0].paid.compare(Quantity.from_count(9)), 0)
	assert_null(_field.take_contents(&"hidden", &"host", 0, 30.0))
	assert_true(_world.geometry().commit_circle_pose(&"host", 0, _point(40)))
	var contents := _field.take_contents(&"hidden", &"host", 0, 30.0)
	assert_not_null(contents)
	if contents != null:
		assert_eq(contents.item, &"ordinary_currency")
		assert_eq(contents.placement, &"hidden")
		assert_eq(contents.amount.compare(Quantity.from_count(8)), 0)
	assert_true(_world.geometry().commit_circle_pose(&"host", 0, _point(-45)))
	assert_true(_world.geometry().commit_circle_pose(&"host", 0, _point(40)))
	assert_null(_field.take_contents(&"hidden", &"host", 0, 30.0))
	assert_false(_field.place(&"hidden", &"sealed_cache", _point(48)))
	assert_null(_world.geometry().circle_center(&"hidden", 0))



func test_broken_container_stock_survives_reopen_and_spent_stock_stays_spent() -> void:
	assert_true(_field.place(&"box", &"expanse_archive_storage", _point(48)))
	var source := _origin(&"host", CombatOrigin.Provenance.SEAT, 1)
	var damage := _settle(2, [_hit(&"box", 100, source)])
	assert_not_null(damage)
	if damage == null or damage.damage.size() != 1:
		return
	assert_true(damage.damage[0].destroyed)
	var saved := _world.checkpoint()
	var floor := WorldExploration.restore(saved, [&"host"])
	assert_not_null(floor)
	if floor == null:
		return
	var field := WorldObjectField.create(floor, RULES, CREATURE)
	var other := WorldObjectField.create(floor, RULES, CREATURE)
	assert_false(field.place(&"box", &"supply_container", _point(48)))
	assert_true(floor.geometry().add_circle(&"host", 0, _point(18), 4.0, CREATURE))
	assert_null(field.take_contents(&"box", &"host", 0, 29.99))
	assert_true(floor.place_route_solid(&"cover", _point(32), 5.0))
	assert_null(field.take_contents(&"box", &"host", 0, 30.0))
	assert_true(floor.remove_route_solid(&"cover"))
	var drop := field.take_contents(&"box", &"host", 0, 30.0)
	assert_not_null(drop)
	if drop == null:
		return
	assert_eq(drop.amount.native_at_scale(0), 5)
	assert_eq(drop.item, &"ordinary_currency")
	assert_null(other.take_contents(&"box", &"host", 0, 30.0))
	var spent := WorldExploration.restore(floor.checkpoint(), [&"host"])
	assert_not_null(spent)
	if spent != null:
		assert_true(spent.geometry().add_circle(&"host", 0, _point(48), 4.0, CREATURE))
		assert_null(WorldObjectField.create(spent, RULES, CREATURE).take_contents(&"box", &"host", 0, 30.0))
		assert_false(spent.place_route_solid(&"box", _point(80), 5.0))
	assert_false(saved["released_containers"][0].taken)


func test_released_stock_rejects_forged_amount_duplicate_live_placement_and_foreign_catalog() -> void:
	assert_true(_field.place(&"cache", &"sealed_cache", _point(48)))
	assert_true(_field.discover(&"cache"))
	var live := _world.checkpoint()
	assert_false(live.has("released_containers"))
	assert_not_null(WorldExploration.restore(live, [&"host"]))
	var result := _settle(2, [_hit(&"cache", 100, _origin(&"host", CombatOrigin.Provenance.SEAT, 1))])
	assert_not_null(result)
	var saved := _world.checkpoint()
	if not saved.has("released_containers"):
		fail_test("Missing broken stock in the realm checkpoint")
		return
	for change: Dictionary in [{"count": 80}, {"profile": &"loose_crate"}, {"revision": 0},
			{"item": &"rare_currency"}, {"taken": 1}, {"x": NAN}, {"x": 1.0e20}]:
		var altered := saved.duplicate(true)
		altered["released_containers"][0].merge(change, true)
		assert_null(WorldExploration.restore(altered, [&"host"]), str(change))
	var twice := saved.duplicate(true)
	twice["released_containers"].append(twice["released_containers"][0])
	assert_null(WorldExploration.restore(twice, [&"host"]))
	live["released_containers"] = saved["released_containers"]
	assert_null(WorldExploration.restore(live, [&"host"]))


func test_a_real_compatible_contact_and_shared_realm_are_required_for_durability() -> void:
	assert_true(_field.place(&"root", &"wilds_tangled_roots", _point(-52)))
	assert_true(_world.place_route_solid(&"protected", _point(52), 8.0))
	var source := _origin(&"host", CombatOrigin.Provenance.SEAT, 1)
	var incompatible := _hit(&"root", 100, source, CombatAction.Damage.MAGICAL)
	var protected := _hit(&"protected", 100, source)
	var rejected := _settle(2, [incompatible, protected])
	assert_not_null(rejected)
	if rejected != null:
		assert_eq(rejected.damage.size(), 0)
	var valid := _hit(&"root", 100, source)
	assert_null(_field.settle_contacts(&"other_realm", CombatInstant.at_tick(3), 3, [valid]))
	var wrong_time := CombatInstant.at_tick(4)
	assert_null(_field.settle_contacts(_layout.realm, wrong_time, 3, [valid]))
	assert_null(_settle(3, [valid, valid]))
	var actual := _settle(3, [valid])
	assert_not_null(actual)
	if actual != null:
		assert_eq(actual.damage.size(), 1)
		assert_eq(actual.unsettled.size(), 0)
	assert_null(_world.geometry().circle_center(&"root", 0))
	assert_not_null(_world.geometry().circle_center(&"protected", 0))
	assert_null(_settle(3, [valid]))


func test_finite_durability_is_ordered_by_stable_causal_priority() -> void:
	assert_true(_field.place(&"first", &"fragile_barricade", _point(-52)))
	assert_true(_field.place(&"second", &"fragile_barricade", _point(52)))
	var player := _origin(&"host", CombatOrigin.Provenance.SEAT, 2)
	var faction := _origin(&"ironhide", CombatOrigin.Provenance.SPAWN, 1)
	faction.priority = 1
	var forward: Array[WorldObjectField.ContactDamage] = [_hit(&"first", 5, faction), _hit(&"first", 30, player)]
	var reverse: Array[WorldObjectField.ContactDamage] = [_hit(&"second", 30, player), _hit(&"second", 5, faction)]
	for contacts: Array[WorldObjectField.ContactDamage] in [forward, reverse]:
		var group := _settle(2 if contacts == forward else 3, contacts)
		assert_not_null(group)
		if group == null or group.damage.size() != 2:
			fail_test("Expected two ordered durability debits")
			continue
		assert_eq(group.damage[0].origin.owner, &"ironhide")
		assert_eq(group.damage[0].paid.compare(Quantity.from_count(5)), 0)
		assert_false(group.damage[0].destroyed)
		assert_eq(group.damage[1].origin.owner, &"host")
		assert_eq(group.damage[1].paid.compare(Quantity.from_count(9)), 0)
		assert_true(group.damage[1].destroyed)


func test_a_late_retry_cannot_pay_the_same_delivery_part_again() -> void:
	assert_true(_field.place(&"fence", &"fragile_barricade", _point(-45)))
	var first := _hit(&"fence", 4, _origin(&"host", CombatOrigin.Provenance.SEAT, 1))
	var paid := _settle(2, [first])
	assert_not_null(paid)
	var retried := _settle(3, [first])
	assert_not_null(retried)
	if retried != null:
		assert_eq(retried.damage.size(), 0)
	var second := _hit(&"fence", 4, _origin(&"host", CombatOrigin.Provenance.SEAT, 2))
	var new_contact := _settle(4, [second])
	assert_not_null(new_contact)
	if new_contact != null and new_contact.damage.size() == 1:
		assert_eq(new_contact.damage[0].remaining.compare(Quantity.from_count(6)), 0)
	else:
		fail_test("Expected the second source part to pay the next debit")


func test_faction_crystal_chain_contacts_reached_targets_and_keeps_spawn_origin() -> void:
	assert_true(_field.place(&"root", &"volatile_crystal", _point(-52, 56)))
	assert_true(_field.place(&"child", &"volatile_crystal", _point(-12, 56)))
	assert_true(_world.geometry().add_circle(&"local_creature", 0, _point(32, 56), 5.0, CREATURE))
	assert_true(_world.geometry().add_circle(&"far_creature", 0, _point(85, 56), 5.0, CREATURE))
	var faction := _origin(&"ironhide", CombatOrigin.Provenance.SPAWN, 1)
	var broke := _settle(2, [_hit(&"root", 30, faction)])
	assert_not_null(broke)
	var instant := CombatInstant.at_tick(2)
	assert_eq(_field.pending_count(), 1)
	assert_eq(_field.warnings().size(), 0)
	assert_null(_field.settle_reactions(CombatInstant.at_tick(3)))
	var first := _field.settle_reactions(instant)
	assert_not_null(first)
	if first == null or first.damage.size() != 1:
		fail_test("Expected the root crystal to break only its reached neighbor")
		return
	assert_true(first.damage[0].destroyed)
	assert_eq(first.damage[0].origin.occurrence_key(), faction.occurrence_key())
	assert_eq(first.creature_effects.size(), 0)
	assert_eq(_field.pending_count(), 1)
	var child := _field.settle_reactions(instant)
	assert_not_null(child)
	if child == null or child.creature_effects.size() != 1:
		fail_test("Expected the second crystal to contact only the local creature")
		return
	var effect := child.creature_effects[0]
	assert_eq(effect.contact.entity, &"local_creature")
	assert_eq(effect.reaction.object, &"child")
	assert_eq(effect.reaction.kind, CombatAction.Damage.MAGICAL)
	assert_eq(effect.reaction.origin.provenance, CombatOrigin.Provenance.SPAWN)
	assert_eq(effect.reaction.origin.occurrence_key(), faction.occurrence_key())
	assert_eq(effect.reaction.neutral_cause, &"")
	assert_eq(_field.pending_count(), 0)
	assert_null(_field.settle_reactions(instant))


func test_delayed_neutral_collapse_samples_due_positions_and_cover() -> void:
	assert_true(_field.place(&"pillar", &"brittle_pillar", _point(-42, 42)))
	assert_true(_world.place_route_solid(&"cover", _point(-16, 42), 5.0))
	assert_true(_world.geometry().add_circle(&"escaping", 0, _point(-42, 15), 4.0, CREATURE))
	assert_true(_world.geometry().add_circle(&"occluded", 0, _point(2, 42), 4.0, CREATURE))
	var hit := _hit(&"pillar", 30, null)
	hit.neutral_cause = &"collapse_fault"
	assert_not_null(_settle(2, [hit]))
	var pending := _field.warnings()
	assert_eq(pending.size(), 1)
	if pending.size() != 1:
		return
	assert_eq(pending[0].due.tick, 38)
	assert_eq(pending[0].kind, CombatAction.Damage.PHYSICAL)
	pending[0].center.x = 999.0
	assert_null(_field.settle_reactions(CombatInstant.at_tick(37)))
	assert_true(_world.geometry().commit_circle_pose(&"escaping", 0, _point(-42, -36)))
	assert_true(_world.geometry().add_circle(&"arriving", 0, _point(-41, 70), 4.0, CREATURE))
	var release := _field.settle_reactions(CombatInstant.at_tick(38))
	assert_not_null(release)
	if release == null or release.creature_effects.size() != 1:
		fail_test("Expected only the exposed arrival at the due instant")
		return
	var effect := release.creature_effects[0]
	assert_eq(effect.contact.entity, &"arriving")
	assert_null(effect.reaction.origin)
	assert_eq(effect.reaction.neutral_cause, &"collapse_fault")
	assert_gt(effect.impulse.y, 0.0)
	assert_eq(_field.warnings().size(), 0)
	assert_not_null(_world.geometry().circle_center(&"cover", 0))


func test_reaction_accepts_one_exposed_shape_per_creature_in_either_registration_order() -> void:
	for reversed: bool in [false, true]:
		_world = WorldExploration.create(_layout, [&"host"])
		_field = WorldObjectField.create(_world, RULES, CREATURE)
		assert_true(_field.place(&"pillar", &"brittle_pillar", _point(-42, 42)))
		assert_true(_world.place_route_solid(&"cover", _point(-16, 42), 5.0))
		var shapes: Array[int] = [0, 1]
		if reversed:
			shapes.reverse()
		for slot: int in shapes:
			assert_true(_world.geometry().add_circle(&"exposed", slot, _point(-41 + 8 * slot, 70), 4.0, CREATURE))
			assert_true(_world.geometry().add_circle(&"partly_covered", slot, _point(2, 42 + 22 * slot), 4.0, CREATURE))
		var hit := _hit(&"pillar", 30, null)
		hit.neutral_cause = &"collapse_fault"
		assert_not_null(_settle(2, [hit]))
		var release := _field.settle_reactions(CombatInstant.at_tick(38))
		assert_not_null(release)
		var struck: Array[Array] = []
		for effect: WorldObjectField.EffectContact in release.creature_effects:
			struck.append([effect.contact.entity, effect.contact.shape])
		assert_eq(struck, [[&"exposed", 0], [&"partly_covered", 1]])


func test_boulder_impact_uses_dominant_remaining_force_and_does_not_repeat_at_rest() -> void:
	assert_true(_field.place(&"boulder", &"stone_boulder", _point(-40, 38)))
	assert_true(_world.geometry().add_circle(&"receiver", 0, _point(0, 38), 5.0, CREATURE))
	var receiver := WorldMomentum.create(3.0, 0.0)
	var bodies: Dictionary[StringName, WorldMomentum] = {&"receiver": receiver}
	var stationary := _field.advance_movable(&"boulder", 1, bodies)
	assert_not_null(stationary)
	if stationary != null:
		assert_eq(stationary.collisions.size(), 0)
	var own := _origin(&"ironhide", CombatOrigin.Provenance.SPAWN, 1)
	var opposing := _origin(&"host", CombatOrigin.Provenance.SEAT, 2)
	var light := _origin(&"second_seat", CombatOrigin.Provenance.SEAT, 2)
	var start := CombatInstant.at_tick(2)
	assert_true(_field.apply_impulse(&"boulder", RealmSweep.Point.new(17000.0, 0.0), start, own))
	assert_true(_field.apply_impulse(&"boulder", RealmSweep.Point.new(-2000.0, 0.0), start, opposing))
	assert_true(_field.apply_impulse(&"boulder", RealmSweep.Point.new(50.0, 0.0), start, light))
	var moved := _field.advance_movable(&"boulder", 2, bodies)
	assert_not_null(moved)
	if moved == null or moved.collisions.size() != 1:
		fail_test("Expected a certified collision with the creature")
		return
	var contact := moved.collisions[0]
	assert_eq(contact.contact.entity, &"receiver")
	assert_eq(contact.impact.primary.owner, &"ironhide")
	assert_eq(contact.impact.participants.size(), 2)
	assert_true(contact.transferred)
	assert_gt(receiver.velocity().x, 0.0)
	assert_lt(moved.route.motion.finish.x, _point(0, 38).x)
	var instant := CombatInstant.at_contact(2, contact.contact.proof)
	var group := _field.settle_contacts(_layout.realm, instant, 2, [], moved.collisions)
	assert_not_null(group)
	if group != null:
		assert_eq(group.creature_impacts.size(), 1)
		assert_eq(group.damage.size(), 1)
		assert_false(group.damage[0].destroyed)
	var still_touching := _field.advance_movable(&"boulder", 3, bodies)
	assert_not_null(still_touching)
	if still_touching != null:
		assert_eq(still_touching.collisions.size(), 0)
	assert_null(_field.advance_movable(&"boulder", 3, bodies))


func test_one_kinetic_debit_when_a_boulder_hits_two_shapes_of_one_creature() -> void:
	assert_true(_field.place(&"boulder", &"stone_boulder", _point(-40, 38)))
	for slot: int in [1, 0]:
		assert_true(_world.geometry().add_circle(&"receiver", slot, _point(0, 38), 5.0, CREATURE))
	var source := _origin(&"ironhide", CombatOrigin.Provenance.SPAWN, 1)
	var start := CombatInstant.at_tick(2)
	assert_true(_field.apply_impulse(&"boulder", RealmSweep.Point.new(17000.0, 0.0), start, source))
	var moved := _field.advance_movable(&"boulder", 2)
	if moved == null or moved.collisions.size() != 2:
		fail_test("Expected certified contacts on both shapes")
		return
	var reverse: Array[WorldObjectField.Collision] = moved.collisions.duplicate()
	reverse.reverse()
	var instant := CombatInstant.at_contact(2, reverse[0].contact.proof)
	var group := _field.settle_contacts(_layout.realm, instant, 2, [], reverse)
	assert_not_null(group)
	if group == null:
		return
	assert_eq(group.creature_impacts.size(), 1)
	assert_eq(group.creature_impacts[0].collision.contact.shape, 0)
	assert_eq(group.creature_impacts[0].collision.impact.primary.owner, &"ironhide")


func test_compound_receiver_accepts_one_normal_impulse_without_transferring_to_a_crowd() -> void:
	for crowd: bool in [false, true]:
		before_each()
		assert_true(_field.place(&"boulder", &"stone_boulder", _point(-40, 38)))
		for slot: int in [2, 0]:
			assert_true(_world.geometry().add_circle(&"receiver", slot, _point(0, 38), 5.0, CREATURE))
		var receiver := WorldMomentum.create(3.0, 0.0)
		var rival := WorldMomentum.create(3.0, 0.0)
		var bodies: Dictionary[StringName, WorldMomentum] = {&"receiver": receiver}
		if crowd:
			assert_true(_world.geometry().add_circle(&"rival", 0, _point(0, 38), 5.0, CREATURE))
			bodies[&"rival"] = rival
		var source := _origin(&"ironhide", CombatOrigin.Provenance.SPAWN, 1)
		assert_true(_field.apply_impulse(&"boulder", RealmSweep.Point.new(17000.0, 0.0), CombatInstant.at_tick(2), source))
		var movement := _field.advance_movable(&"boulder", 2, bodies)
		assert_not_null(movement)
		if movement == null:
			continue
		var transferred: Array[int] = []
		for collision: WorldObjectField.Collision in movement.collisions:
			if collision.transferred:
				transferred.append(collision.contact.shape)
		assert_eq(transferred, [] if crowd else [0])
		assert_eq(receiver.velocity().x > 0.0, not crowd)
		assert_eq(rival.velocity().x, 0.0)
		var at := CombatInstant.at_contact(2, movement.collisions[0].contact.proof)
		var settled := _field.settle_contacts(_layout.realm, at, 2, [], movement.collisions)
		assert_not_null(settled)
		if settled != null:
			assert_eq(settled.creature_impacts.size(), 2 if crowd else 1)


func test_neutral_vessel_ruptures_after_real_wall_contact() -> void:
	var toward_wall := -1.0 if _entry.y < WorldTopology.MODULE_SIZE else 1.0
	var start := _point(0, toward_wall * 86.0)
	assert_true(_field.place(&"vessel", &"volatile_vessel", start))
	assert_true(_field.apply_impulse(&"vessel", RealmSweep.Point.new(0.0, toward_wall * 5000.0),
		CombatInstant.at_tick(2), null, &"ground_shift"))
	var motion := _field.advance_movable(&"vessel", 2)
	assert_not_null(motion)
	if motion == null or motion.collisions.size() != 1:
		fail_test("Expected one genuine impact against fixed terrain")
		return
	var instant := CombatInstant.at_contact(2, motion.collisions[0].contact.proof)
	var posted := _field.settle_contacts(_layout.realm, instant, 2, [], motion.collisions)
	assert_not_null(posted)
	if posted == null or posted.damage.size() != 1:
		fail_test("Expected only the vessel to break")
		return
	assert_eq(posted.damage[0].solid, &"vessel")
	assert_true(posted.damage[0].destroyed)
	assert_null(posted.damage[0].origin)
	assert_eq(posted.damage[0].neutral_cause, &"ground_shift")
	assert_null(_world.geometry().circle_center(&"vessel", 0))
	assert_eq(_field.pending_count(), 1)


func test_placement_does_not_obstruct_a_reserved_rescue_approach() -> void:
	assert_true(_world.reserve_route_approach(&"corpse", _entry))
	assert_false(_field.place(&"blocking", &"fallen_pillar", _entry))
	assert_null(_world.geometry().circle_center(&"blocking", 0))
	assert_false(_world.physical_route(WorldTopology.ENTRY, WorldTopology.RETURN_EXIT).is_empty())


func test_fallen_pillar_tips_share_durability_and_restore_the_exact_moved_shape() -> void:
	var geometry := _world.geometry()
	assert_true(geometry.add_circle(&"resident", 0, _point(40, 52), 3.0, CREATURE))
	var revision := geometry.revision
	assert_false(_field.place(&"pillar", &"fallen_pillar", _point(0, 52)))
	assert_eq(geometry.revision, revision)
	assert_true(geometry.remove_mutable(&"resident", 0))
	assert_true(_field.place(&"pillar", &"fallen_pillar", _point(0, 52)))
	assert_eq(geometry.circle_slots(&"pillar"), [0, 1, 2])
	var tip := geometry.certify_circle_snapshot(_layout.realm, _point(42, 52), 0.0, WorldExploration.BLOCKER)
	assert_eq(tip.contacts.size(), 1)
	if tip.contacts.size() == 1:
		assert_eq(tip.contacts[0].shape, 2)
	var side := geometry.certify_circle_snapshot(_layout.realm, _point(0, 83), 0.0, WorldExploration.BLOCKER)
	assert_true(side.contacts.is_empty())
	var targeting := PlayerTargeting.new()
	var candidates := _field.attack_candidates(CombatAction.Damage.PHYSICAL)
	assert_eq(targeting.attack_target(_point(51, 52), 60, candidates), &"")
	assert_eq(targeting.select(_point(51, 52), _point(42, 52), 60, candidates), &"pillar")
	assert_eq(targeting.select(_point(51, 52), _point(0, 83), 60, candidates), &"")
	var displaced := _world.move_route_solid(&"pillar", _point(0.125, 64.25))
	assert_not_null(displaced)
	if displaced == null:
		return
	assert_false(displaced.route_limited)
	var from := _origin(&"host", CombatOrigin.Provenance.SEAT, 1)
	var center_hit := _hit(&"pillar", 9, from)
	var tip_hit := _hit(&"pillar", 9, from, CombatAction.Damage.PHYSICAL, 2)
	assert_null(_settle(2, [tip_hit, tip_hit]))
	var first := _settle(2, [tip_hit, center_hit])
	assert_not_null(first)
	if first == null or first.damage.size() != 1:
		fail_test("One delivery should debit the whole body once")
		return
	assert_eq(first.damage[0].remaining.native_at_scale(0), 63)
	var saved := _world.checkpoint()
	var reopened := WorldExploration.restore(saved, [&"host"])
	assert_not_null(reopened)
	if reopened == null:
		return
	assert_eq(reopened.checkpoint(), saved)
	for slot: int in [0, 1, 2]:
		var at := reopened.geometry().circle_center(&"pillar", slot)
		assert_eq(at.x, _point(0.125, 64.25).x + [0, -22, 22][slot])
		assert_eq(at.y, _point(0.125, 64.25).y)
	var destroyed := _settle(3, [_hit(&"pillar", 100, _origin(&"host", CombatOrigin.Provenance.SEAT, 2),
		CombatAction.Damage.PHYSICAL, 1)])
	assert_not_null(destroyed)
	if destroyed != null and destroyed.damage.size() == 1:
		assert_true(destroyed.damage[0].destroyed)
	assert_true(geometry.circle_slots(&"pillar").is_empty())
	assert_false(_world.physical_route(WorldTopology.ENTRY, WorldTopology.RETURN_EXIT).is_empty())


func test_fallen_pillar_tip_sets_the_impact_normal_and_stops_the_whole_body() -> void:
	var geometry := _world.geometry()
	assert_true(_field.place(&"pillar", &"fallen_pillar", _point(-10, 49)))
	assert_true(geometry.add_circle(&"foe", 0, _point(12, 78), 3.0, CREATURE))
	var source := _origin(&"host", CombatOrigin.Provenance.SEAT, 1)
	assert_true(_field.apply_impulse(&"pillar", RealmSweep.Point.new(0, 12000), CombatInstant.at_tick(1), source))
	var receiver := WorldMomentum.create(2.0, 0.0)
	var moved := _field.advance_movable(&"pillar", 2, {&"foe": receiver})
	assert_not_null(moved)
	if moved == null or moved.collisions.size() != 1:
		fail_test("Expected one positive-time tip impact")
		return
	var contact := moved.collisions[0]
	assert_eq(contact.contact.entity, &"foe")
	assert_eq(contact.contact.mover_shape, 2)
	assert_eq(contact.impact.primary.owner, &"host")
	assert_true(contact.transferred)
	assert_almost_eq(receiver.velocity().x, 0.0, 0.000001)
	assert_gt(receiver.velocity().y, 0.0)
	for slot: int in [0, 1, 2]:
		var center := geometry.circle_center(&"pillar", slot)
		assert_almost_eq(center.x, _point(-10, 49).x + [0, -22, 22][slot], 0.000001)
		assert_almost_eq(center.y, _point(-10, 53).y, 0.000001)
	var at := CombatInstant.at_contact(2, contact.contact.proof)
	var settled := _field.settle_contacts(_layout.realm, at, 2, [], moved.collisions)
	assert_not_null(settled)
	if settled != null:
		assert_eq(settled.creature_impacts.size(), 1)
	var repeated := _field.advance_movable(&"pillar", 3, {&"foe": receiver})
	assert_not_null(repeated)
	if repeated != null:
		assert_true(repeated.collisions.is_empty())


func test_two_pillar_members_receive_one_kinetic_debit_from_a_single_mover() -> void:
	assert_true(_field.place(&"pillar", &"fallen_pillar", _point(0, 72)))
	assert_true(_field.place(&"crate", &"loose_crate", _point(11, 30)))
	var source := _origin(&"host", CombatOrigin.Provenance.SEAT, 1)
	assert_true(_field.apply_impulse(&"crate", RealmSweep.Point.new(0, 1800), CombatInstant.at_tick(1), source))
	var moved := _field.advance_movable(&"crate", 2)
	assert_not_null(moved)
	if moved == null or moved.collisions.size() != 2:
		fail_test("Expected simultaneous physical contact on two members of the same receiver")
		return
	assert_eq(moved.collisions[0].contact.shape, 0)
	assert_eq(moved.collisions[1].contact.shape, 2)
	assert_true(moved.collisions[0].transferred)
	assert_false(moved.collisions[1].transferred)
	var at := CombatInstant.at_contact(2, moved.collisions[0].contact.proof)
	moved.collisions.reverse()
	var settled := _field.settle_contacts(_layout.realm, at, 2, [], moved.collisions)
	assert_not_null(settled)
	if settled != null:
		var debits := settled.damage.filter(func(row: WorldExploration.SolidDamage) -> bool: return row.solid == &"pillar")
		assert_eq(debits.size(), 1)
		if debits.size() == 1:
			assert_eq(debits[0].origin.owner, &"host")


func test_joint_motion_uses_relative_paths_in_both_registration_orders() -> void:
	for reversed: bool in [false, true]:
		_world = WorldExploration.create(_layout, [&"host"])
		_field = WorldObjectField.create(_world, RULES, CREATURE)
		var pair := {&"left": _point(-42, 42), &"right": _point(-18, 42)}
		var ids := pair.keys()
		if reversed:
			ids.reverse()
		for id: StringName in ids:
			assert_true(_field.place(id, &"loose_crate", pair[id]))
			_field._placed[id].momentum = WorldMomentum.create(1.0, 0.0)
		var at := CombatInstant.at_tick(2)
		assert_true(_field.apply_impulse(&"left", RealmSweep.Point.new(600, 0), at, null, &"left_impulse"))
		var frozen := _field.plan_motion_interval(2, 0.0, 1.0)
		assert_not_null(frozen)
		if frozen == null or frozen.contacts.size() != 1:
			fail_test("The stationary receiver should offer one directed contact")
			return
		var reference := RealmCircleTime.new().measure(pair[&"left"], _point(-32, 42), 9.0,
			pair[&"right"], pair[&"right"], 9.0)
		assert_eq(frozen.due.order_against(CombatInstant.at_contact(2, reference)), RealmCircleTime.Order.SAME)
		assert_true(_field.apply_impulse(&"right", RealmSweep.Point.new(-120, 0), at, null, &"right_impulse"))
		var geometry := _world.geometry()
		var revision := geometry.revision
		var checkpoint := _world.checkpoint()
		var closing := _field.plan_motion_interval(2, 0.0, 1.0)
		assert_not_null(closing)
		if closing == null or closing.contacts.size() != 2:
			fail_test("The joint plan should retain both directions at the same instant")
			return
		var half := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.5, 0.5)
		assert_eq(closing.due.order_against(CombatInstant.at_contact(2, half)), RealmCircleTime.Order.SAME)
		assert_eq(closing.due.order_against(frozen.due), RealmCircleTime.Order.BEFORE)
		assert_eq(closing.contacts[0].mover, &"left")
		assert_eq(closing.contacts[0].contact.entity, &"right")
		assert_eq(closing.contacts[1].mover, &"right")
		assert_eq(closing.contacts[1].contact.entity, &"left")
		assert_eq(closing.geometry_revision, revision)
		assert_eq(geometry.revision, revision)
		assert_eq(_world.checkpoint(), checkpoint)
		assert_false(_field.commit_motion_prefix(closing, 0.5))
		assert_eq(geometry.revision, revision)
		assert_true(_field.commit_motion_prefix(closing, 0.25))
		assert_eq(geometry.circle_center(&"left", 0).x, _point(-39.5).x)
		assert_eq(geometry.circle_center(&"right", 0).x, _point(-18.5).x)
		assert_false(_field.commit_motion_prefix(closing, 0.25))


func test_joint_motion_replaces_an_old_contact_after_a_quarter_tick_impulse() -> void:
	var starts := {&"left": _point(-42, 42), &"right": _point(-18, 42),
		&"independent": _point(-42, 82), &"receiver": _point(-21, 82)}
	for id: StringName in starts:
		assert_true(_field.place(id, &"loose_crate", starts[id]))
		_field._placed[id].momentum = WorldMomentum.create(1.0, 0.0)
	var tick := CombatInstant.at_tick(2)
	assert_true(_field.apply_impulse(&"left", RealmSweep.Point.new(600, 0), tick, null, &"left_impulse"))
	assert_true(_field.apply_impulse(&"independent", RealmSweep.Point.new(240, 0), tick, null, &"other_impulse"))
	var original := _field.plan_motion_interval(2, 0.0, 1.0)
	assert_not_null(original)
	if original == null or original.contacts.size() != 1:
		fail_test("Expected the first lane to contact ahead of the independent lane")
		return
	assert_eq(original.contacts[0].mover, &"left")
	var boundary := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.25, 0.25)
	var pulse := CombatInstant.at_contact(2, boundary)
	assert_true(_field.commit_motion_prefix(original, 0.25))
	assert_true(_field.apply_impulse(&"right", RealmSweep.Point.new(240, 0), pulse, null, &"delay"))
	var next := _field.plan_motion_interval(2, 0.25, 1.0)
	assert_not_null(next)
	if next == null or next.contacts.size() != 1:
		fail_test("The earlier impulse should put the independent contact first")
		return
	var three_quarters := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.75, 0.75)
	assert_eq(next.due.order_against(CombatInstant.at_contact(2, three_quarters)), RealmCircleTime.Order.SAME)
	assert_eq(next.contacts[0].mover, &"independent")
	assert_eq(next.due.order_against(original.due), RealmCircleTime.Order.AFTER)
	_field._placed[&"independent"].momentum = WorldMomentum.create(1.0, 0.0)
	var delayed := _field.plan_motion_interval(2, 0.25, 1.0)
	assert_not_null(delayed)
	if delayed == null or delayed.contacts.size() != 2:
		fail_test("Expected both directions of the delayed first-lane contact")
		return
	var expected := RealmCircleTime.new().measure(_point(0), _point(4.5), 9.0, _point(21.5), _point(21.5), 9.0)
	assert_eq(delayed.due.order_against(CombatInstant.at_contact(2, expected.in_tick_interval(0.25, 1.0))),
		RealmCircleTime.Order.SAME)
	assert_eq(delayed.due.order_against(next.due), RealmCircleTime.Order.AFTER)
	assert_true(_field.apply_impulse(&"right", RealmSweep.Point.new(480, 0), pulse, null, &"separate"))
	var separated := _field.plan_motion_interval(2, 0.25, 1.0)
	assert_not_null(separated)
	if separated != null:
		assert_null(separated.due)
		assert_true(separated.contacts.is_empty())


func test_joint_prefix_checks_reserved_routes_and_rejects_a_stale_momentum_plan() -> void:
	assert_true(_world.reserve_route_approach(&"corpse", _point(0, 58)))
	assert_true(_field.place(&"pillar", &"fallen_pillar", _point(-64, 58)))
	assert_true(_field.place(&"crate", &"loose_crate", _point(48, 42)))
	for id: StringName in [&"pillar", &"crate"]:
		_field._placed[id].momentum = WorldMomentum.create(1.0, 0.0)
	var tick := CombatInstant.at_tick(2)
	assert_true(_field.apply_impulse(&"pillar", RealmSweep.Point.new(1200, 0), tick, null, &"pillar_impulse"))
	assert_true(_field.apply_impulse(&"crate", RealmSweep.Point.new(60, 0), tick, null, &"crate_impulse"))
	var plan := _field.plan_motion_interval(2, 0.0, 1.0)
	assert_not_null(plan)
	if plan == null:
		return
	assert_null(plan.due)
	var geometry := _world.geometry()
	var revision := geometry.revision
	assert_false(_field.commit_motion_prefix(plan, 1.0), "The reserved approach must stay clear")
	assert_eq(geometry.revision, revision)
	assert_true(_field.apply_impulse(&"crate", RealmSweep.Point.new(60, 0), tick, null, &"new_impulse"))
	assert_false(_field.commit_motion_prefix(plan, 0.125), "Changing momentum invalidates the entire old plan")
	assert_eq(geometry.revision, revision)
	var refreshed := _field.plan_motion_interval(2, 0.0, 1.0)
	assert_true(_field.commit_motion_prefix(refreshed, 0.125))
	assert_eq(geometry.circle_center(&"pillar", 0).x, _point(-61.5).x)
	assert_eq(geometry.circle_center(&"pillar", 2).x, _point(-39.5).x)
	assert_eq(geometry.circle_center(&"crate", 0).x, _point(48.25).x)
	assert_false(_world.physical_route(WorldTopology.ENTRY, WorldTopology.RETURN_EXIT).is_empty())


func test_partial_movable_preview_resamples_after_an_earlier_impulse() -> void:
	var geometry := _world.geometry()
	var start := _point(-10, 49)
	assert_true(_field.place(&"pillar", &"fallen_pillar", start))
	assert_true(geometry.add_circle(&"foe", 0, _point(12, 78), 3.0, CREATURE))
	var onset := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.25, 0.25)
	var impulse := CombatInstant.at_contact(2, onset)
	var source := _origin(&"host", CombatOrigin.Provenance.SEAT, 1)
	assert_true(_field.apply_impulse(&"pillar", _point(0, 12000), impulse, source))
	assert_null(_field.preview_movable(&"pillar", 2))
	var first := _field.preview_movable(&"pillar", 2, 0.25, 0.75)
	assert_not_null(first)
	if first == null or first.motion.stopped_by.size() != 1:
		fail_test("Expected the compound tip contact within the remaining interval")
		return
	var contact := first.motion.stopped_by[0]
	assert_eq(contact.mover_shape, 2)
	assert_eq(contact.time, contact.proof.earliest)
	assert_eq(contact.proof.order_against(onset), RealmCircleTime.Order.AFTER)
	var end := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.75, 0.75)
	assert_eq(contact.proof.order_against(end), RealmCircleTime.Order.BEFORE)
	assert_true(geometry.commit_circle_pose(&"foe", 0, _point(12, 77)))
	var revision := geometry.revision
	var checkpoint := _world.checkpoint()
	var fresh := _field.preview_movable(&"pillar", 2, 0.25, 0.75)
	assert_not_null(fresh)
	if fresh == null or fresh.motion.stopped_by.size() != 1:
		fail_test("Expected a fresh contact after the receiver changed position")
		return
	assert_eq(fresh.motion.revision, revision)
	assert_eq(fresh.motion.stopped_by[0].proof.order_against(contact.proof), RealmCircleTime.Order.BEFORE)
	assert_eq(geometry.revision, revision)
	assert_eq(geometry.circle_center(&"pillar", 0).y, start.y)
	assert_eq(_world.checkpoint(), checkpoint)
	assert_eq(_field._placed[&"pillar"].last_motion_tick, -1)
	assert_eq(_field._latest.order_against(impulse), RealmCircleTime.Order.SAME)
	assert_null(_field.preview_movable(&"pillar", 2, 0.1, 0.75))


func test_movable_preview_resamples_without_spending_the_step() -> void:
	var geometry := _world.geometry()
	var start := _point(-10, 49)
	assert_true(_field.place(&"pillar", &"fallen_pillar", start))
	assert_true(geometry.add_circle(&"foe", 0, _point(12, 78), 3.0, CREATURE))
	var source := _origin(&"host", CombatOrigin.Provenance.SEAT, 1)
	assert_true(_field.apply_impulse(&"pillar", RealmSweep.Point.new(0, 12000), CombatInstant.at_tick(1), source))
	var revision := geometry.revision
	var checkpoint := _world.checkpoint()
	var old := _field.preview_movable(&"pillar", 2)
	assert_not_null(old)
	if old == null or old.motion.stopped_by.size() != 1:
		fail_test("Expected the first compound tip contact in the preview")
		return
	assert_eq(old.motion.revision, revision)
	assert_eq(old.motion.stopped_by[0].mover_shape, 2)
	assert_true(old.impacts.is_empty())
	assert_eq(geometry.revision, revision)
	assert_eq(_world.checkpoint(), checkpoint)
	assert_true(geometry.commit_circle_pose(&"foe", 0, _point(12, 77)))
	var changed_revision := geometry.revision
	var fresh := _field.preview_movable(&"pillar", 2)
	assert_not_null(fresh)
	if fresh == null or fresh.motion.stopped_by.size() != 1:
		fail_test("Expected the moved receiver to remain inside the tip sweep")
		return
	assert_eq(fresh.motion.revision, changed_revision)
	assert_lt(fresh.motion.finish.y, old.motion.finish.y)
	var fresh_contact := fresh.motion.stopped_by[0]
	assert_eq(fresh_contact.proof.order_against(old.motion.stopped_by[0].proof), RealmCircleTime.Order.BEFORE)
	old.motion.finish.y = -1000.0
	old.motion.stopped_by[0].entity = &"altered"
	assert_eq(geometry.revision, changed_revision)
	assert_eq(geometry.circle_center(&"pillar", 0).y, start.y)
	var receiver := WorldMomentum.create(2.0, 0.0)
	var moved := _field.advance_movable(&"pillar", 2, {&"foe": receiver})
	assert_not_null(moved)
	if moved == null or moved.collisions.size() != 1:
		fail_test("Expected the resampled impact when advancing that same tick")
		return
	assert_eq(moved.route.motion.finish.y, fresh.motion.finish.y)
	assert_eq(moved.collisions[0].contact.entity, &"foe")
	assert_eq(moved.collisions[0].contact.proof.order_against(fresh_contact.proof), RealmCircleTime.Order.SAME)
	assert_true(moved.collisions[0].transferred)
	assert_gt(receiver.velocity().y, 0.0)
	assert_null(_field.preview_movable(&"pillar", 2))
	assert_null(_field.advance_movable(&"pillar", 2, {&"foe": receiver}))


func test_fallen_pillar_tip_cannot_cross_a_reserved_rescue_approach() -> void:
	assert_true(_world.reserve_route_approach(&"corpse", _point(0, 58)))
	assert_false(_field.place(&"blocked", &"fallen_pillar", _point(-40, 58)))
	assert_true(_world.geometry().circle_slots(&"blocked").is_empty())
	assert_true(_field.place(&"pillar", &"fallen_pillar", _point(-64, 58)))
	var geometry := _world.geometry()
	assert_true(geometry.add_circle(&"foe", 0, _point(32, 58), 4.0, CREATURE))
	var destination := _point(75, 58)
	var physical := geometry.fork().displace_body(&"pillar", 0, destination, WorldExploration.BLOCKER | CREATURE)
	assert_not_null(physical)
	if physical != null:
		assert_eq(physical.stopped_by.size(), 1)
		if physical.stopped_by.size() == 1:
			assert_eq(physical.stopped_by[0].entity, &"foe")
	var result := _world.move_route_solid(&"pillar", destination, CREATURE)
	assert_not_null(result)
	if result == null:
		return
	assert_true(result.route_limited)
	assert_gt(result.motion.finish.x, _point(-64, 58).x)
	assert_lt(result.motion.finish.x, _point(-58, 58).x)
	assert_true(result.motion.stopped_by.is_empty())
	assert_true(result.impacts.is_empty())
	assert_false(_world.physical_route(WorldTopology.ENTRY, WorldTopology.RETURN_EXIT).is_empty())


func test_displacement_keeps_all_exactly_tied_mover_contacts_in_slot_order() -> void:
	for reverse: bool in [false, true]:
		var geometry := RealmGeometry.new(_layout.realm)
		var slots := [2, 0] if reverse else [0, 2]
		for slot: int in slots:
			assert_true(geometry.add_circle(&"body", slot, _point(22 if slot == 2 else 0), 22.0, WorldExploration.BLOCKER))
		assert_true(geometry.add_circle(&"foe", 0, _point(11, 38), 3.0, CREATURE))
		var moved := geometry.displace_body(&"body", 0, _point(0, 23), CREATURE)
		assert_not_null(moved)
		if moved == null or moved.stopped_by.size() != 2:
			fail_test("Both member contacts should survive the sweep")
			continue
		assert_eq(moved.stopped_by[0].entity, &"foe")
		assert_eq(moved.stopped_by[0].mover_shape, 0)
		assert_eq(moved.stopped_by[1].entity, &"foe")
		assert_eq(moved.stopped_by[1].mover_shape, 2)


func test_vertical_pillar_impact_uses_the_lower_mover_slot_at_equal_strength() -> void:
	for side: int in [-1, 1]:
		before_each()
		assert_true(_field.place(&"pillar", &"fallen_pillar", _point(0, -42.75)))
		assert_true(_world.geometry().add_circle(&"foe", 0, _point(side * 11, -10.75), 9.25, CREATURE))
		var body := WorldMomentum.create(9.5, 0.0)
		assert_true(body.apply_impulse(RealmSweep.Point.new(0, 836), null, &"test"))
		var moved := _world.push_route_solid(&"pillar", body, 0.0625, 8.0, 0.25, {}, 0.2, CREATURE)
		assert_not_null(moved)
		if moved == null:
			continue
		assert_false(moved.route_limited)
		assert_eq(moved.motion.stopped_by.size(), 2)
		assert_eq(moved.impacts.size(), 1)
		if moved.impacts.size() == 1:
			assert_eq(moved.impacts[0].contact.mover_shape, 0)


func test_oblique_pillar_saddle_transfers_and_settles_mirrored_impacts() -> void:
	var velocity_x := 219.375
	var velocity_y := 82.5
	var profile := RULES.lookup(&"fallen_pillar")
	var force_scale := profile.mass / (1.0 - profile.resistance)
	var receivers: Array[RealmSweep.Point] = []
	var damage: Array[int] = []
	for direction: int in [1, -1]:
		before_each()
		# At the halfway point both circles touch the same foe exactly:
		# 11Â² + 29.25Â² = (22 + 9.25)Â². One circle is tangent to the path.
		assert_true(_field.place(&"pillar", &"fallen_pillar", _point(-direction * 1.828125, -40.6875)))
		assert_true(_world.geometry().add_circle(&"foe", 0, _point(11, -10.75), 9.25, CREATURE))
		var force := RealmSweep.Point.new(direction * velocity_x * force_scale, velocity_y * force_scale)
		var origin := _origin(&"host", CombatOrigin.Provenance.SEAT, 1)
		assert_true(_field.apply_impulse(&"pillar", force, CombatInstant.at_tick(1), origin))
		var receiver := WorldMomentum.create(2.0, 0.0)
		var moved := _field.advance_movable(&"pillar", 2, {&"foe": receiver})
		assert_not_null(moved)
		if moved == null or moved.collisions.size() != 1:
			fail_test("Expected exactly one impact in direction %d" % direction)
			continue
		var collision := moved.collisions[0]
		assert_eq(collision.contact.mover_shape, 0 if direction == 1 else 2)
		assert_true(collision.transferred)
		assert_eq(collision.impact.primary.owner, &"host")
		receivers.append(receiver.velocity())
		var at := CombatInstant.at_contact(2, collision.contact.proof)
		var settled := _field.settle_contacts(_layout.realm, at, 2, [], moved.collisions)
		assert_not_null(settled)
		if settled == null or settled.creature_impacts.size() != 1:
			fail_test("Expected exactly one creature debit in direction %d" % direction)
			continue
		damage.append(settled.creature_impacts[0].damage.native_at_scale(0))
	if receivers.size() == 2 and damage.size() == 2:
		assert_gt(receivers[0].x, 0.0)
		assert_gt(receivers[0].y, 0.0)
		assert_almost_eq(receivers[0].x, -receivers[1].x, 0.000001)
		assert_almost_eq(receivers[0].y, receivers[1].y, 0.000001)
		assert_gt(damage[0], 0)
		assert_eq(damage[0], damage[1])


func _point(dx: float, dy: float = 0.0) -> RealmSweep.Point:
	return RealmSweep.Point.new(_entry.x + dx, _entry.y + dy)


func _origin(owner: StringName, provenance: CombatOrigin.Provenance, delivery: int) -> CombatOrigin:
	var origin := CombatOrigin.new()
	origin.owner = owner
	origin.provenance = provenance
	origin.activation = 1
	origin.delivery_part = delivery
	origin.committed_at = CombatInstant.at_tick(1)
	return origin


func _hit(target: StringName, count: int, origin: CombatOrigin,
		kind: CombatAction.Damage = CombatAction.Damage.PHYSICAL, slot: int = 0) -> WorldObjectField.ContactDamage:
	var geometry := _world.geometry()
	var proof := geometry.certify_circle_snapshot(_layout.realm, geometry.circle_center(target, slot),
		0.0, WorldExploration.BLOCKER)
	var hit := WorldObjectField.ContactDamage.new()
	hit.origin = origin
	hit.kind = kind
	hit.amount = Quantity.from_count(count)
	if proof != null:
		for contact: RealmGeometry.Contact in proof.contacts:
			if contact.entity == target and contact.shape == slot:
				hit.contact = contact
				break
	return hit


func _settle(tick: int, hits: Array[WorldObjectField.ContactDamage]) -> WorldObjectField.Resolution:
	return _field.settle_contacts(_layout.realm, CombatInstant.at_tick(tick), tick, hits)
