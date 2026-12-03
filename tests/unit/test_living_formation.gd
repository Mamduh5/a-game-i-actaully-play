extends GutTest

const SEAT := &"caster"


func test_three_physical_members_keep_separate_damage_and_restore_their_original_expiry() -> void:
	var floor_state := WorldExploration.create(WorldTopology.generate(3207), [SEAT])
	var center := RealmSweep.Point.new(190, 133)
	var from := RealmSweep.Point.new(62, 153)
	assert_true(floor_state.geometry().add_circle(SEAT, 0, from, 14, StarterEncounter.PLAYER_BODY))
	var formation := LivingFormation.new(SEAT, floor_state)
	var counter := [0]
	var pay := func() -> bool:
		counter[0] += 1
		return true
	assert_true(formation.place(1, center, [from], pay))
	assert_eq(counter[0], 1)
	var ids := LivingFormation.ids(SEAT, 1)
	for id: StringName in ids:
		assert_eq(floor_state.geometry().circle_category(id, 0), WorldExploration.SEALED_BLOCKER)
	var gap := floor_state.geometry().certify_frozen_path(floor_state.geometry().realm_id,
		RealmSweep.Point.new(190, 133), RealmSweep.Point.new(190, 172), WorldExploration.STARTER_RADIUS, WorldExploration.BLOCKER)
	assert_true(gap.unresolved.is_empty() and gap.contacts.is_empty())
	var solid := floor_state.geometry().certify_frozen_path(floor_state.geometry().realm_id,
		RealmSweep.Point.new(190, 133), RealmSweep.Point.new(190, 90), 2.0, WorldExploration.BLOCKER)
	assert_false(solid.contacts.is_empty())
	var weak := floor_state.damage_route_solid(ids[0], Quantity.from_count(7), null, &"fixture")
	assert_not_null(weak)
	assert_eq(weak.remaining.native_at_scale(0), 33)
	var broken := floor_state.damage_route_solid(ids[1], Quantity.from_count(45), null, &"fixture")
	assert_true(broken.destroyed)
	assert_null(floor_state.geometry().circle_center(ids[1], 0))
	var saved := floor_state.checkpoint()
	var reopened := WorldExploration.restore(saved, [SEAT])
	assert_not_null(reopened)
	if reopened == null:
		return
	assert_eq(reopened.checkpoint(), saved)
	assert_true(reopened.expire_formations(180))
	assert_eq(reopened.damage_route_solid(ids[0], Quantity.from_count(1), null, &"fixture").remaining.native_at_scale(0), 32)
	assert_eq(reopened.damage_route_solid(ids[2], Quantity.from_count(1), null, &"fixture").remaining.native_at_scale(0), 39)
	assert_true(reopened.expire_formations(181))
	assert_true(reopened.formation_span(SEAT).is_empty())
	for id: StringName in ids:
		assert_null(reopened.geometry().circle_center(id, 0))
	assert_false(reopened.checkpoint().has("formations"))
	var malformed := saved.duplicate(true)
	for unsupported: int in [1, 180, 301]:
		malformed.formations[SEAT][1] = unsupported
		assert_null(WorldExploration.restore(malformed, [SEAT]))
	malformed = saved.duplicate(true)
	malformed.solids[0]["vaultable"] = true
	assert_null(WorldExploration.restore(malformed, [SEAT]))
	for excess: Quantity in [Quantity.from_count(41), Quantity.from_count(4001, 2)]:
		malformed = saved.duplicate(true)
		malformed.solids[0]["durability"] = QuantityCodec.encode(excess)
		assert_null(WorldExploration.restore(malformed, [SEAT]))
	malformed = saved.duplicate(true)
	malformed.erase("formations")
	assert_null(WorldExploration.restore(malformed, [SEAT]))
	malformed = saved.duplicate(true)
	malformed.solids[0].erase("formation_owner")
	assert_null(WorldExploration.restore(malformed, [SEAT]))


func test_rejected_payment_or_protected_approach_preserves_every_existing_member() -> void:
	var floor_state := WorldExploration.create(WorldTopology.generate(3207), [SEAT])
	var from := RealmSweep.Point.new(62, 153)
	assert_true(floor_state.geometry().add_circle(SEAT, 0, from, 14, StarterEncounter.PLAYER_BODY))
	var formation := LivingFormation.new(SEAT, floor_state)
	var ok := func() -> bool: return true
	assert_false(formation.place(1, RealmSweep.Point.new(150, 128), [from], ok))
	assert_true(floor_state.formation_span(SEAT).is_empty())
	assert_true(formation.place(1, RealmSweep.Point.new(190, 133), [from], ok))
	var revision := floor_state.geometry().revision
	var counts := [0]
	var reject := func() -> bool:
		counts[0] += 1
		return false
	assert_false(formation.place(121, RealmSweep.Point.new(85, 76), [from], reject))
	assert_eq(counts[0], 1)
	assert_eq(floor_state.geometry().revision, revision)
	var protected := RealmSweep.Point.new(85, 44)
	assert_true(floor_state.reserve_route_approach(&"rescue", protected))
	assert_false(formation.place(122, RealmSweep.Point.new(85, 76), [from], reject))
	assert_eq(counts[0], 1)
	assert_eq(floor_state.geometry().revision, revision)
	for id: StringName in LivingFormation.ids(SEAT, 1):
		assert_not_null(floor_state.geometry().circle_center(id, 0))
	assert_true(floor_state.release_route_approach(&"rescue"))
	assert_true(formation.place(123, RealmSweep.Point.new(85, 76), [from], ok))
	assert_eq(floor_state.formation_span(SEAT), [123, 303])
	for id: StringName in LivingFormation.ids(SEAT, 1):
		assert_null(floor_state.geometry().circle_center(id, 0))


func test_resonance_reopens_each_member_and_releases_a_paid_pulse_once() -> void:
	var floor_state := WorldExploration.create(WorldTopology.generate(3207), [SEAT])
	var from := RealmSweep.Point.new(62, 153)
	assert_true(floor_state.geometry().add_circle(SEAT, 0, from, 14, StarterEncounter.PLAYER_BODY))
	var formation := LivingFormation.new(SEAT, floor_state)
	var paid := func() -> bool: return true
	assert_true(formation.place(1, RealmSweep.Point.new(190, 133), [from], paid, 2))
	var ids := LivingFormation.ids(SEAT, 1)
	var now := CombatInstant.at_tick(2)
	floor_state.charge_formation(ids[0], now)
	floor_state.charge_formation(ids[0], now)
	floor_state.charge_formation(ids[1], now)
	var snapshot := floor_state.checkpoint()
	var reopened := WorldExploration.restore(snapshot, [SEAT])
	assert_not_null(reopened)
	if reopened == null:
		return
	assert_eq(reopened.checkpoint(), snapshot)
	reopened.charge_formation(ids[0], CombatInstant.at_tick(3))
	var pending := reopened.checkpoint()
	var pending_copy := WorldExploration.restore(pending, [SEAT])
	assert_not_null(pending_copy)
	if pending_copy == null:
		return
	assert_eq(pending_copy.checkpoint(), pending)
	assert_true(pending_copy.take_formation_pulses(3).is_empty())
	var pulses := pending_copy.take_formation_pulses(4)
	assert_eq(pulses.size(), 1)
	if pulses.size() == 1:
		assert_eq(pulses[0].member, ids[0])
		assert_eq(pulses[0].origin.owner, SEAT)
		assert_eq(pulses[0].origin.owner_life, 2)
	assert_true(pending_copy.take_formation_pulses(4).is_empty())
	assert_true(pending_copy.expire_formations(181))
	assert_eq(pending_copy.formation_owner(ids[1]), &"")
	var tampered := snapshot.duplicate(true)
	tampered.solids[0]["resonance"] = [2, LivingFormation.RESONANCE_THRESHOLD, 4]
	assert_null(WorldExploration.restore(tampered, [SEAT]))
