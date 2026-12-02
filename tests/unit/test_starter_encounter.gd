extends GutTest

const SEAT := &"player"
const REALM := WorldTopology.OVERWORLD
const RUN := &"wp32-test"
const CURRENCY := StarterEncounter.COMMON_CURRENCY

class TerminalWriteStore extends ProfileStore:
	var commits_before_refusal := -1

	func _commit_io() -> bool:
		if commits_before_refusal == 0:
			return false
		if commits_before_refusal > 0:
			commits_before_refusal -= 1
		return super._commit_io()

class EarningClock:
	var reads_before_deadline := -1
	var now: int

	func sample() -> int:
		if reads_before_deadline == 0:
			now = OrdinaryCurrency.MAX_AGE_USEC
		elif reads_before_deadline > 0:
			reads_before_deadline -= 1
		return now


func test_playable_gateway_waits_for_storage_and_continues_the_closed_arena_clock() -> void:
	if not OS.has_feature("windows"):
		return
	var powers: Array[StringName] = [RicochetShard.FAMILY, MomentumCharge.ID]
	var encounter := _assemble({SEAT: 62.0}, &"H01", &"W02", true, powers)
	var seat := encounter._seats[SEAT]
	for age: int in 40:
		if powers.all(func(id: StringName) -> bool: return seat.powers.rank(id) == 1):
			break
		var offer := seat.powers.read_offer(seat.powers.earn(age))
		for id: StringName in powers:
			if seat.powers.rank(id) == 0 and offer.options.has(id):
				assert_eq(seat.powers.select(offer.ordinal, id), RunRewardQueue.Selection.APPLIED)
				break
	assert_eq(seat.powers.rank(RicochetShard.FAMILY), 1)
	assert_eq(seat.powers.rank(MomentumCharge.ID), 1)
	var gate := encounter._floor.module_center(WorldTopology.GATEWAY)
	var arena := SoloStarterRun._preparation_floor()
	assert_true(encounter.configure_normal_gateway(arena, {SEAT: RealmSweep.Point.new(128, 128)}))
	assert_null(encounter.view_for(SEAT).gateway)
	var floor := encounter._floor.geometry()
	assert_true(floor.commit_circle_pose(SEAT, 0, RealmSweep.Point.new(gate.x - 24, gate.y)))
	var foe := _foe()
	foe.sight = 8.0
	foe.attack_range = 8.0
	assert_true(encounter.place_enemy(&"approach_foe", foe, RealmSweep.Point.new(gate.x - 90, gate.y)))

	var scratch := DirAccess.create_temp("agip-playable-gate")
	var store := TerminalWriteStore.new()
	assert_eq(store.open("issuer", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var key := Crypto.new().generate_rsa(2048)
	var ordinary := OrdinaryCurrency.begin(store, _grant_binding(encounter, "issuer", key, key), key, CURRENCY)
	assert_true(encounter.attach_ordinary_currency(ordinary))
	assert_true(encounter.begin_ordinary_session(store))
	var ready_before := RunParty.COLLAPSE_TICK - 2
	encounter._closed_tick = ready_before
	encounter._party._tick = ready_before
	encounter._activity._tick = ready_before
	encounter._seats[SEAT].orbit._last_tick = ready_before
	assert_eq(encounter._kernel.advance_survival(CombatInstant.at_tick(ready_before)).result, CombatKernel.Result.CLOSED)
	assert_true(seat.combat.record_ground_step(ready_before, RealmSweep.Point.new(0, 0), RealmSweep.Point.new(60, 0)))

	var tap := PlayerCommand.new(PlayerCommand.INTERACT, gate.x, gate.y)
	assert_eq(_submit(encounter, 1, tap), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	assert_eq(encounter.fault(), &"")
	assert_null(encounter.view_for(SEAT).gateway)
	assert_eq(encounter.view_for(SEAT).realm, REALM)
	assert_true(encounter.view_for(SEAT).cues.any(func(cue: StarterCombat.Cue) -> bool: return cue.id == &"W02"))
	assert_not_null(seat.shard.position())
	assert_eq(seat.combat._momentum._waves.size(), 1)
	assert_eq(ordinary.accrue("fixture/approach", Quantity.from_count(7)), OrdinaryCurrency.Eligibility.QUEUED)
	var offer := seat.powers.read_offer(seat.powers.earn(ready_before))
	assert_not_null(offer)
	assert_true(encounter.request_local_reward(SEAT, offer.ordinal, &"P99"))
	store.commits_before_refusal = 0
	assert_eq(_submit(encounter, 2, PlayerCommand.new(PlayerCommand.MOVE_AXES, 0, 1)), RunAuthority.Admission.QUEUED)
	assert_eq(_submit(encounter, 3, tap), RunAuthority.Admission.QUEUED)
	assert_false(encounter.close_tick())
	var waiting := encounter.view_for(SEAT)
	assert_eq(waiting.tick, RunParty.COLLAPSE_TICK)
	assert_eq(waiting.realm, REALM)
	assert_eq(waiting.epoch, 1)
	assert_not_null(waiting.gateway)
	if waiting.gateway != null:
		assert_eq(waiting.gateway.x, gate.x)
	assert_null(waiting.preparation)
	var input: Dictionary = encounter.closed_result().get("reward_request", {})
	assert_eq(input, {"run": RUN, "epoch": 1, "tick": RunParty.COLLAPSE_TICK,
		"seat": SEAT, "ordinal": offer.ordinal, "option": &"P99"})
	var carried_meter := seat.combat.momentum_meter(waiting.tick)
	assert_not_null(carried_meter)
	assert_false(encounter.close_tick())
	assert_eq(encounter.next_tick(), waiting.tick + 1)
	assert_null(arena.circle_center(SEAT, 0))
	assert_eq(store.balance(CURRENCY).sign_value, 0)

	store.commits_before_refusal = -1
	assert_true(encounter.close_tick())
	var entered := encounter.view_for(SEAT)
	assert_eq(entered.tick, RunParty.COLLAPSE_TICK)
	assert_eq(entered.realm, RunSetup.FINAL_REALM)
	assert_eq(entered.epoch, 2)
	assert_eq(encounter.closed_result().get("reward_request"), input)
	assert_false(encounter.replay_local_reward(SEAT, input))
	assert_null(entered.gateway)
	assert_eq(entered.preparation.remaining_ticks, 600)
	assert_eq(entered.player.hp.compare(waiting.player.hp), 0)
	assert_null(seat.shard.position())
	assert_eq(seat.shard._floor, arena)
	assert_eq(seat.combat._momentum._waves.size(), 0)
	assert_eq(entered.cues.size(), 1)
	if entered.cues.size() == 1:
		assert_eq(entered.cues[0].id, MomentumCharge.METER)
	var arena_meter := seat.combat.momentum_meter(entered.tick)
	assert_not_null(arena_meter)
	if carried_meter != null and arena_meter != null:
		assert_eq(arena_meter.radius, carried_meter.radius)
		assert_eq(arena_meter.position.x, 128.0)
		assert_eq(arena_meter.position.y, 128.0)
	assert_null(encounter._kernel.actor_vitals(&"approach_foe"))
	assert_eq(store.balance(CURRENCY).native_at_scale(0), 7)
	var walk := PlayerCommand.new(PlayerCommand.MOVE_TO, 158, 128)
	assert_eq(_submit(encounter, 4, walk), RunAuthority.Admission.WRONG_EPOCH)
	var arena_move := RunIntent.new(RUN, 2, RunSetup.FINAL_REALM, SEAT, encounter.next_tick(), 4, walk.action, walk)
	assert_eq(encounter.submit(SEAT, arena_move), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	assert_false(encounter.closed_result().has("reward_request"))
	assert_eq(encounter.view_for(SEAT).preparation.remaining_ticks, 599)
	assert_gt(encounter.view_for(SEAT).player.at.x, 128.0)
	for tick: int in range(2, 601):
		assert_true(encounter.close_tick(), "arena step %d" % tick)
	assert_eq(encounter.view_for(SEAT).player.at.x, 158.0)
	assert_eq(encounter.view_for(SEAT).preparation.remaining_ticks, 0)
	assert_eq(encounter.fault(), &"")
	assert_true(encounter.settle_orderly_quit())
	assert_true(store.close())


func test_two_paid_hammers_settle_each_exposed_pillar_tip_once_in_contact_order() -> void:
	# The guest is processed first and reaches the pillar later in the same interval.
	var encounter := _assemble({SEAT: 137.0, &"guest": 70.0}, &"H01", &"W05")
	var foe := _foe()
	foe.sight = 8.0
	foe.attack_range = 8.0
	assert_true(encounter.place_enemy(&"bait", foe, RealmSweep.Point.new(104, 128)))
	assert_true(encounter.place_object(&"pillar", &"fallen_pillar", RealmSweep.Point.new(132, 190)))
	for tick: int in range(1, 34):
		assert_true(encounter.close_tick())
		assert_eq(encounter.fault(), &"")
	var body := encounter._objects._placed[&"pillar"].momentum
	assert_eq(body._influences.size(), 2)
	var centers := {SEAT: 114.0, &"guest": 94.0}
	var speed := 20.0 * (1.0 - WorldObjectField.TICK_RETENTION) / WorldObjectField.SECONDS_PER_TICK
	for entry: WorldMomentum.Influence in body._influences.values():
		var dx: float = 110.0 - centers[entry.origin.owner]
		var norm := sqrt(dx * dx + 62.0 * 62.0)
		assert_eq(entry.origin.activation, 1)
		assert_eq(entry.origin.committed_at.tick, 1)
		assert_almost_eq(entry.x, speed * dx / norm / 9.5 * 0.48, 0.000001)
		assert_almost_eq(entry.y, speed * 62.0 / norm / 9.5 * 0.48, 0.000001)
	var moved := encounter._objects.advance_movable(&"pillar", 33)
	assert_not_null(moved)
	if moved != null:
		assert_gt(moved.route.motion.finish.x, 132.0)
		assert_gt(moved.route.motion.finish.y, 190.0)


func test_storage_wait_holds_hammer_impulse_at_one_paid_occurrence() -> void:
	if not OS.has_feature("windows"):
		return
	var encounter := _assemble({SEAT: 62.0}, &"H01", &"W05")
	var foe := _foe()
	foe.sight = 8.0
	foe.attack_range = 8.0
	assert_true(encounter.place_enemy(&"bait", foe, RealmSweep.Point.new(117, 128)))
	assert_true(encounter.place_object(&"pillar", &"fallen_pillar", RealmSweep.Point.new(150, 185)))
	var body := encounter._objects._placed[&"pillar"].momentum
	var scratch := DirAccess.create_temp("agip-hammer-wait")
	var store := TerminalWriteStore.new()
	assert_eq(store.open("issuer", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var key := Crypto.new().generate_rsa(2048)
	var clock := EarningClock.new()
	var ordinary := OrdinaryCurrency.begin(store, _grant_binding(encounter, "issuer", key, key), key, CURRENCY, clock.sample)
	assert_true(encounter.attach_ordinary_currency(ordinary))
	assert_true(encounter.begin_ordinary_session(store))
	for tick: int in range(1, 24):
		assert_true(encounter.close_tick())
	assert_true(body._influences.is_empty())
	assert_eq(ordinary.accrue("fixture/earlier", Quantity.from_count(7)), OrdinaryCurrency.Eligibility.QUEUED)
	assert_eq(_submit(encounter, 1, PlayerCommand.new(PlayerCommand.MANUAL, 137, 128)), RunAuthority.Admission.QUEUED)
	var previous := encounter.closed_result()
	clock.reads_before_deadline = 4
	store.commits_before_refusal = 0
	assert_false(encounter.close_tick())
	assert_true(encounter.has_unpublished_tick())
	assert_null(encounter.view_for(SEAT))
	assert_eq(encounter.closed_result(), previous)
	assert_eq(body._influences.size(), 1)
	var speed := body.velocity()
	encounter.service_ordinary_currency()
	assert_false(encounter.close_tick())
	store.commits_before_refusal = -1
	encounter.service_ordinary_currency()
	assert_true(encounter.close_tick())
	assert_eq(encounter.fault(), &"")
	assert_eq(body._influences.size(), 1)
	assert_eq(body.velocity().x, speed.x)
	assert_eq(body.velocity().y, speed.y)
	assert_eq(encounter.next_tick(), 25)
	assert_eq(store.balance(CURRENCY).native_at_scale(0), 7)
	assert_true(encounter.settle_orderly_quit())
	assert_true(store.close())


func test_chain_whip_retraction_cues_use_only_the_remaining_view_budget() -> void:
	var encounter := _encounter(62.0)
	assert_true(encounter.close_tick())
	var view := encounter.view_for(SEAT)
	var regular := StarterCombat.Cue.new()
	regular.id = &"W01"
	regular.position = view.player.at
	var pull := StarterCombat.Cue.new()
	pull.id = StarterWeapon.WHIP_RETRACTION
	pull.position = RealmSweep.Point.new(120, 128)
	view.cues.resize(EncounterViewCodec.MAX_RECORDS - 1)
	view.cues.fill(regular)
	view.cues.push_front(pull)
	view.cues.append(pull)
	var fields := EncounterViewCodec.fields(view, {String(SEAT): true})
	assert_eq(fields.cues.size(), EncounterViewCodec.MAX_RECORDS)
	assert_eq(fields.cues[0][0], "W01")
	assert_eq(fields.cues.back()[0], String(StarterWeapon.WHIP_RETRACTION))
	view.cues.append(regular)
	fields = EncounterViewCodec.fields(view, {String(SEAT): true})
	assert_eq(fields.cues.size(), EncounterViewCodec.MAX_RECORDS)
	assert_eq(fields.cues.back()[0], "W01")


func test_generated_encounter_strike_hits_a_stationary_player_and_misses_after_legal_movement() -> void:
	for evades: bool in [false, true]:
		var encounter := _encounter(62.0)
		assert_not_null(encounter)
		assert_true(encounter.close_tick())
		var warning := encounter.view_for(SEAT).threats[0]
		assert_eq(warning.impact_tick, 40)
		assert_eq(warning.center.x, 62.0)
		warning.center.x = -999.0
		assert_eq(encounter.view_for(SEAT).threats[0].center.x, 62.0)
		if evades:
			var move := PlayerCommand.new(PlayerCommand.MOVE_AXES, 0.0, -1.0)
			assert_eq(_submit(encounter, 1, move), RunAuthority.Admission.QUEUED)
		while encounter.next_tick() <= warning.impact_tick:
			assert_true(encounter.close_tick())
			assert_eq(encounter.fault(), &"")
		var view := encounter.view_for(SEAT)
		assert_true(view.threats.is_empty())
		assert_eq(view.player.hp.native_at_scale(0), 100 if evades else 84)
		var events: Array = encounter.closed_result()["outcomes"]
		assert_eq(events.size(), 0 if evades else 1)
		if evades:
			assert_lt(view.player.at.y, 80.0)


func test_encounter_manual_and_weapon_commit_at_the_closed_boundary_with_a_hidden_foe() -> void:
	var encounter := _encounter(90.0)
	assert_not_null(encounter)
	assert_true(encounter.place_enemy(&"covered", _foe(), RealmSweep.Point.new(344, 228)))
	assert_eq(encounter.view_for(SEAT).others.size(), 1)
	var aim := PlayerCommand.new(PlayerCommand.TARGET, 344, 228)
	assert_eq(_submit(encounter, 1, aim), RunAuthority.Admission.QUEUED)
	var cast := PlayerCommand.new(PlayerCommand.MANUAL, 155, 128)
	var bridge := HostMovementBridge.new(encounter)
	assert_true(bridge.bind(1, 20, 3, RUN, 1, REALM, SEAT, 17))
	var payload := ReplicationMessage.pack(ReplicationMessage.Kind.INTERACTION,
		RealmInteractionFrame.pack(1, 17, cast))
	var received := NativeSessionHost.Command.new()
	received.seat = 1
	received.connection = 20
	received.frame = NativeSessionFrame.read(NativeSessionFrame.pack(NativeSessionFrame.Kind.RELIABLE, 3, 1, payload),
		NativeSessionFrame.channel(NativeSessionFrame.Kind.RELIABLE))
	assert_eq(bridge.submit_interaction(received), RunAuthority.Admission.QUEUED)
	assert_eq(bridge.submit_interaction(received), RunAuthority.Admission.DUPLICATE)
	assert_true(encounter.close_tick())
	assert_eq(encounter.checkpoint().sequences[SEAT], 1)
	assert_eq(encounter.closed_result().accepted.size(), 2)
	assert_true(encounter.closed_result().accepted[1].reliable)
	var view := encounter.view_for(SEAT)
	assert_false(view.manual_ready)
	assert_eq(view.selected, &"")
	assert_eq(view.others.size(), 1)
	assert_eq(view.others[0].id, &"near")
	assert_eq(view.barrier.native_at_scale(0), 18)
	var hits: Array[StringName] = []
	for outcome: Dictionary in encounter.closed_result()["outcomes"]:
		if outcome.has("family"):
			hits.append(outcome.family)
			assert_eq(outcome.target, &"near")
			assert_eq(outcome.owner, SEAT)
	assert_eq(hits.size(), 2)
	assert_true(&"W01" in hits)
	assert_true(StarterCombatRules.SIPHON in hits)


func test_guardian_retires_with_its_realm_and_keeps_paid_recovery_at_gateway() -> void:
	if not OS.has_feature("windows"):
		return
	var encounter := _assemble({SEAT: 62.0}, SharedEssence.HERO, &"W02", true)
	var guardian := encounter._seats[SEAT].guardian
	var gate := encounter._floor.module_center(WorldTopology.GATEWAY)
	var arena := SoloStarterRun._preparation_floor()
	assert_true(encounter.configure_normal_gateway(arena, {SEAT: RealmSweep.Point.new(128, 128)}))
	var world := encounter._floor.geometry()
	assert_true(world.commit_circle_pose(SEAT, 0, RealmSweep.Point.new(gate.x - 24, gate.y)))
	var scratch := DirAccess.create_temp("agip-guardian-gate")
	var store := TerminalWriteStore.new()
	assert_eq(store.open("issuer", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var key := Crypto.new().generate_rsa(2048)
	var ordinary := OrdinaryCurrency.begin(store, _grant_binding(encounter, "issuer", key, key), key, CURRENCY)
	assert_true(encounter.attach_ordinary_currency(ordinary))
	assert_true(encounter.begin_ordinary_session(store))
	var staged := RunParty.COLLAPSE_TICK - 2
	encounter._closed_tick = staged
	encounter._party._tick = staged
	encounter._activity._tick = staged
	encounter._seats[SEAT].orbit._last_tick = staged
	assert_eq(encounter._kernel.advance_survival(CombatInstant.at_tick(staged)).result, CombatKernel.Result.CLOSED)
	var summon := PlayerCommand.new(PlayerCommand.MANUAL, gate.x - 100, gate.y)
	assert_eq(_submit(encounter, 1, summon), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	var original := encounter._kernel.actor_snapshot(guardian.actor_id)
	assert_not_null(original)
	assert_not_null(world.circle_center(guardian.actor_id, 0))
	assert_not_null(world.circle_center(guardian.actor_id, 1))
	assert_eq(ordinary.accrue("fixture/guardian-gate", Quantity.from_count(7)), OrdinaryCurrency.Eligibility.QUEUED)
	store.commits_before_refusal = 0
	assert_eq(_submit(encounter, 2, PlayerCommand.new(PlayerCommand.INTERACT, gate.x, gate.y)), RunAuthority.Admission.QUEUED)
	assert_false(encounter.close_tick())
	assert_eq(encounter.view_for(SEAT).epoch, 1)
	assert_not_null(world.circle_center(guardian.actor_id, 1))
	assert_null(arena.circle_center(SEAT, 0))
	assert_eq(store.balance(CURRENCY).sign_value, 0)
	assert_false(encounter.close_tick())

	store.commits_before_refusal = -1
	assert_true(encounter.close_tick())
	assert_eq(encounter.view_for(SEAT).epoch, 2)
	assert_eq(encounter.view_for(SEAT).tick, RunParty.COLLAPSE_TICK)
	assert_null(encounter._kernel.actor_vitals(guardian.actor_id))
	assert_null(world.circle_center(guardian.actor_id, 0))
	assert_null(world.circle_center(guardian.actor_id, 1))
	assert_true(guardian.cues().is_empty())
	assert_false(encounter.view_for(SEAT).manual_ready)
	assert_eq(store.balance(CURRENCY).native_at_scale(0), 7)
	var arena_summon := PlayerCommand.new(PlayerCommand.MANUAL, 188, 128)
	var premature := RunIntent.new(RUN, 2, RunSetup.FINAL_REALM, SEAT, encounter.next_tick(), 3,
		arena_summon.action, arena_summon)
	assert_eq(encounter.submit(SEAT, premature), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	assert_eq(encounter.fault(), &"")
	assert_null(encounter._kernel.actor_vitals(guardian.actor_id))
	var ready := staged + 1 + LivingGuardian.COOLDOWN
	for tick: int in range(encounter.next_tick(), ready):
		assert_true(encounter.close_tick(), "arena step %d" % tick)
	assert_true(encounter.view_for(SEAT).manual_ready)
	if original != null:
		original.realm = RunSetup.FINAL_REALM
		var owner := encounter._kernel.actor_snapshot(SEAT)
		var stale := LivingGuardian._action(owner, ready, LivingGuardian.MANUAL, 1)
		stale.cooldown = LivingGuardian.MANUAL
		stale.cooldown_ticks = LivingGuardian.COOLDOWN
		assert_false(encounter._kernel.deploy_companion(stale, original, RealmSweep.Point.new(158, 128),
			LivingGuardian.BODY_RADIUS, LivingGuardian.BODY))
	var cast := RunIntent.new(RUN, 2, RunSetup.FINAL_REALM, SEAT, ready, 4, arena_summon.action, arena_summon)
	assert_eq(encounter.submit(SEAT, cast), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	var replacement := encounter._kernel.actor_vitals(guardian.actor_id)
	assert_not_null(replacement)
	if replacement != null:
		assert_eq(replacement.life, 2)
		assert_eq(replacement.realm, RunSetup.FINAL_REALM)
		assert_eq(replacement.hp.native_at_scale(0), LivingGuardian.HP)
	assert_not_null(arena.circle_center(guardian.actor_id, 0))
	assert_not_null(arena.circle_center(guardian.actor_id, 1))
	assert_eq(encounter.fault(), &"")
	assert_true(encounter.settle_orderly_quit())
	assert_true(store.close())


func test_guardian_intercepts_a_compatible_path_and_preserves_unguarded_and_area_hits() -> void:
	for arm: String in ["front", "flank", "area", "destroy"]:
		var encounter := _assemble({SEAT: 62.0}, SharedEssence.HERO)
		var enemy := _foe()
		enemy.windup_ticks = 2
		enemy.attack_radius = 7.0
		enemy.shield_interceptable = arm != "area"
		if arm == "destroy":
			enemy.damage = Quantity.from_count(LivingGuardian.HP)
		assert_true(encounter.place_enemy(&"attacker", enemy, RealmSweep.Point.new(145, 128)))
		assert_true(encounter.close_tick())
		var cast := PlayerCommand.new(PlayerCommand.MANUAL, 128 if arm != "flank" else 62, 128 if arm != "flank" else 190)
		assert_eq(_submit(encounter, 1, cast), RunAuthority.Admission.QUEUED)
		assert_true(encounter.close_tick(), String(encounter.fault()))
		var guardian: LivingGuardian = encounter._seats[SEAT].guardian
		assert_not_null(encounter._kernel.actor_vitals(guardian.actor_id))
		assert_true(encounter.close_tick(), String(encounter.fault()))
		var expected_target := guardian.actor_id if arm in ["front", "destroy"] else SEAT
		var hits: Array[StringName] = []
		for outcome: Dictionary in encounter.closed_result()["outcomes"]:
			if outcome.get("family") == enemy.family and outcome.get("damage"):
				hits.append(outcome.target)
				assert_eq(outcome.owner, &"attacker")
		assert_eq(hits, [expected_target], arm)
		assert_eq(encounter.view_for(SEAT).player.hp.native_at_scale(0), 100 if expected_target != SEAT else 84, arm)
		var body := encounter._kernel.actor_vitals(guardian.actor_id)
		if arm == "destroy":
			assert_null(body)
			assert_null(encounter._geometry.circle_center(guardian.actor_id, 1))
			assert_true(guardian.cues().is_empty())
		else:
			assert_not_null(body)
			if body != null:
				assert_eq(body.hp.native_at_scale(0), 54 if arm == "front" else 70, arm)


func test_guardian_refuses_sealed_placement_without_spending_its_cooldown() -> void:
	var encounter := _assemble({SEAT: 62.0}, SharedEssence.HERO)
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(82, 114)
	wall.last = RealmSweep.Point.new(82, 142)
	assert_true(encounter._geometry.add_segment(&"guardian-cover", 0, wall, WorldExploration.SEALED_BLOCKER, true))
	assert_eq(_submit(encounter, 1, PlayerCommand.new(PlayerCommand.MANUAL, 128, 128)), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick(), String(encounter.fault()))
	assert_true(encounter.view_for(SEAT).manual_ready)
	var guardian: LivingGuardian = encounter._seats[SEAT].guardian
	assert_null(encounter._kernel.actor_vitals(guardian.actor_id))
	assert_eq(_submit(encounter, 2, PlayerCommand.new(PlayerCommand.MANUAL, 20, 128)), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick(), String(encounter.fault()))
	assert_false(encounter.view_for(SEAT).manual_ready)
	assert_eq(encounter._geometry.circle_center(guardian.actor_id, 0).x, 32.0)
	assert_eq(_submit(encounter, 3, PlayerCommand.new(PlayerCommand.MANUAL, 62, 185)), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick(), String(encounter.fault()))
	assert_eq(encounter._geometry.circle_center(guardian.actor_id, 0).x, 32.0)
	assert_eq(encounter._kernel.actor_snapshot(guardian.actor_id).life, 1)


func test_guardian_keeps_its_dormant_shield_and_expires_while_the_guest_survives() -> void:
	var encounter := _assemble({SEAT: 62.0, &"guest": 220.0}, SharedEssence.HERO)
	var enemy := _foe()
	enemy.damage = Quantity.from_count(100)
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 500
	enemy.attack_radius = 7.0
	assert_true(encounter.place_enemy(&"slayer", enemy, RealmSweep.Point.new(62, 75)))
	assert_eq(_submit(encounter, 1, PlayerCommand.new(PlayerCommand.MANUAL, 128, 128)), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick(), String(encounter.fault()))
	assert_true(encounter.close_tick(), String(encounter.fault()))
	assert_eq(encounter.view_for(SEAT).player.hp.sign_value, 0)
	assert_eq(encounter.view_for(&"guest").player.hp.native_at_scale(0), 100)
	var guardian: LivingGuardian = encounter._seats[SEAT].guardian
	var body := encounter._geometry.circle_center(guardian.actor_id, 0)
	var shield := encounter._geometry.circle_center(guardian.actor_id, 1)
	assert_not_null(body)
	assert_not_null(shield)
	if body == null or shield == null:
		return
	for tick: int in range(3, LivingGuardian.LIFETIME + 2):
		assert_true(encounter.close_tick(), String(encounter.fault()))
		for outcome: Dictionary in encounter.closed_result()["outcomes"]:
			assert_ne(outcome.get("family"), LivingGuardian.STRIKE)
	assert_eq(encounter._geometry.circle_center(guardian.actor_id, 0).x, body.x)
	assert_eq(encounter._geometry.circle_center(guardian.actor_id, 1).y, shield.y)
	assert_true(encounter.close_tick(), String(encounter.fault()))
	assert_null(encounter._kernel.actor_vitals(guardian.actor_id))
	assert_null(encounter._geometry.circle_center(guardian.actor_id, 0))
	assert_null(encounter._geometry.circle_center(guardian.actor_id, 1))
	assert_true(_eliminations(encounter).is_empty())


func test_peer_encounter_snapshot_preserves_closed_health_and_omits_covered_creatures() -> void:
	var encounter := _encounter(90.0)
	assert_true(encounter.place_enemy(&"covered", _foe(), RealmSweep.Point.new(344, 228)))
	var cast := PlayerCommand.new(PlayerCommand.MANUAL, 155, 128)
	assert_eq(_submit(encounter, 1, cast), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	var state := encounter.movement_state(SEAT, 1, 2)
	var source := encounter.view_for(SEAT)
	var body := RecipientView.pack_encounter(source, state, REALM, encounter.party_statuses(), null)
	assert_false(body.get_string_from_utf8().contains("covered"))
	var replica := GuestReplica.new()
	assert_true(replica.install_scope(REALM, state))
	var frame := _view_frame(body, ReplicationMessage.Kind.VIEW_STATE)
	assert_eq(replica.receive_frame(frame), GuestReplica.Acceptance.APPLIED)
	assert_eq(replica.receive_frame(frame), GuestReplica.Acceptance.STALE)
	assert_null(replica.encounter_view(&"other", 1))
	var view := replica.encounter_view(SEAT, 1, RealmSweep.Point.new(91, 128))
	assert_not_null(view)
	if view != null:
		assert_eq(view.player.at.x, 91.0)
		assert_eq(view.player.hp.native_at_scale(0), 100)
		assert_eq(view.others[0].hp.native_at_scale(0), 56)
		assert_eq(view.barrier.native_at_scale(0), 18)
		assert_false(view.manual_ready)
		assert_eq(view.threats.size(), 1)
		assert_eq(view.threats[0].impact_tick, 40)
		assert_eq(view.cues.size(), source.cues.size())
		view.others[0].at.x = 999.0
		view.threats[0].center.x = 999.0
		assert_eq(replica.encounter_view(SEAT, 1).others[0].at.x, 155.0)
		assert_eq(replica.encounter_view(SEAT, 1).threats[0].center.x, 90.0)
	var invalid: Dictionary = JSON.parse_string(body.get_string_from_utf8())
	invalid["encounter"]["roster"]["near"][1] = "zz"
	assert_eq(replica.receive_frame(_view_frame(JSON.stringify(invalid).to_utf8_buffer(),
		ReplicationMessage.Kind.VIEW)), GuestReplica.Acceptance.INVALID)
	var newer := encounter.movement_state(SEAT, 2, 3)
	assert_true(replica.install_scope(REALM, newer))
	assert_eq(replica.receive_frame(frame), GuestReplica.Acceptance.STALE)
	assert_null(replica.encounter_view(SEAT, 1))


func test_bloodbound_publishes_paid_health_and_crimson_cue_in_scoped_view() -> void:
	var encounter := _encounter(90.0, &"H07")
	assert_not_null(encounter)
	assert_eq(_submit(encounter, 1, PlayerCommand.new(PlayerCommand.MANUAL, 155, 128)), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	var state := encounter.movement_state(SEAT, 1, 2)
	var source := encounter.view_for(SEAT)
	var body := RecipientView.pack_encounter(source, state, REALM, encounter.party_statuses(), null)
	var replica := GuestReplica.new()
	assert_true(replica.install_scope(REALM, state))
	assert_eq(replica.receive_frame(_view_frame(body, ReplicationMessage.Kind.VIEW_STATE)), GuestReplica.Acceptance.APPLIED)
	var view := replica.encounter_view(SEAT, 1)
	assert_not_null(view)
	assert_eq(view.player.hp.native_at_scale(0), 75)
	assert_false(view.manual_ready)
	assert_true(view.cues.any(func(cue: StarterCombat.Cue) -> bool: return cue.id == StarterCombatRules.CRIMSON_OFFERING))


func test_spear_is_selectable_for_an_eligible_hero_and_publishes_direction_while_moving() -> void:
	var encounter := _encounter(62.0, &"H02", &"W04")
	assert_not_null(encounter)
	assert_eq(_submit(encounter, 1, PlayerCommand.new(PlayerCommand.MOVE_TO, 75, 128)), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	var state := encounter.movement_state(SEAT, 1, 2)
	var source := encounter.view_for(SEAT)
	var body := RecipientView.pack_encounter(source, state, REALM, encounter.party_statuses(), null)
	var replica := GuestReplica.new()
	assert_true(replica.install_scope(REALM, state))
	assert_eq(replica.receive_frame(_view_frame(body, ReplicationMessage.Kind.VIEW_STATE)), GuestReplica.Acceptance.APPLIED)
	var view := replica.encounter_view(SEAT, 1)
	assert_not_null(view)
	assert_almost_eq(view.player.at.x, 62.0 + 100.0 / 60.0, 0.000001)
	assert_eq(view.others[0].hp.native_at_scale(0), 80)
	assert_eq(view.cues[0].id, &"W04")
	assert_eq(view.cues[0].heading.x, 1.0)
	assert_eq(view.cues[0].reach, 125.0)


func test_twin_daggers_cadence_and_hands_reach_guest_replica_while_hero_moves() -> void:
	var encounter := _encounter(121.0, &"H02", &"W06")
	assert_not_null(encounter)
	var sides: Array[float] = []
	for tick: int in range(1, 26):
		if tick in [1, 25]:
			assert_eq(_submit(encounter, tick, PlayerCommand.new(PlayerCommand.MOVE_AXES, 1, 0)), RunAuthority.Admission.QUEUED)
		elif tick == 4:
			assert_eq(_submit(encounter, tick, PlayerCommand.new(PlayerCommand.MOVE_AXES)), RunAuthority.Admission.QUEUED)
		assert_true(encounter.close_tick())
		if tick not in [1, 24, 25]:
			continue
		var source := encounter.view_for(SEAT)
		var state := encounter.movement_state(SEAT, 1, 2)
		var replica := GuestReplica.new()
		assert_true(replica.install_scope(REALM, state))
		var body := RecipientView.pack_encounter(source, state, REALM, encounter.party_statuses(), null)
		assert_eq(replica.receive_frame(_view_frame(body, ReplicationMessage.Kind.VIEW_STATE)), GuestReplica.Acceptance.APPLIED)
		var view := replica.encounter_view(SEAT, tick)
		assert_not_null(view)
		assert_eq(view.others[0].hp.native_at_scale(0), 82 if tick == 25 else 91)
		if tick == 24:
			assert_true(view.cues.is_empty())
			continue
		assert_almost_eq(view.player.at.x, 121.0 + (4.0 if tick == 25 else 1.0) * 100.0 / 60.0, 0.000001)
		assert_eq(view.cues.size(), 1)
		assert_eq(view.cues[0].id, &"W06")
		assert_eq(view.cues[0].heading.x, 1.0)
		sides.append(view.cues[0].position.y - view.player.at.y)
	assert_eq(sides, [-5.0, 5.0])


func test_arcane_focus_moves_with_its_owner_in_the_scoped_encounter_view() -> void:
	var encounter := _encounter(62.0, &"H01", &"W09")
	assert_not_null(encounter)
	var replica := GuestReplica.new()
	for tick: int in range(1, 32):
		if tick in [2, 17]:
			var axis := 1 if tick == 2 else -1
			assert_eq(_submit(encounter, tick, PlayerCommand.new(PlayerCommand.MOVE_AXES, 0, axis)),
				RunAuthority.Admission.QUEUED)
		assert_true(encounter.close_tick())
		if tick not in [1, 16, 31]:
			continue
		var source := encounter.view_for(SEAT)
		var state := encounter.movement_state(SEAT, 1, 2)
		if tick == 1:
			assert_true(replica.install_scope(REALM, state))
		var body := RecipientView.pack_encounter(source, state, REALM, encounter.party_statuses(), null)
		assert_eq(replica.receive_frame(_view_frame(body, ReplicationMessage.Kind.VIEW_STATE)), GuestReplica.Acceptance.APPLIED)
		var view := replica.encounter_view(SEAT, tick)
		assert_not_null(view)
		if view == null:
			return
		assert_almost_eq(view.player.at.y, 153.0 if tick == 16 else 128.0, 0.000001)
		assert_eq(view.others[0].hp.native_at_scale(0), 88 if tick == 31 else 94)
		assert_eq(view.cues.size(), 1)
		if view.cues.size() == 1:
			var beam := view.cues[0]
			assert_eq(beam.id, &"W09")
			assert_eq(beam.impact, tick)
			assert_eq(beam.ends, 61)
			assert_eq([beam.heading.x, beam.heading.y], [1.0, 0.0])
			assert_eq(beam.position.y, view.player.at.y)


func test_live_defeat_waits_for_currency_and_closing_marker_then_publishes_once() -> void:
	if not OS.has_feature("windows"):
		return
	var signer := Crypto.new().generate_rsa(2048)
	for committed_before_refusal: int in [0, 1]:
		var foe := _foe()
		foe.damage = Quantity.from_count(100)
		foe.windup_ticks = 2
		var encounter := _encounter(62.0, &"H01", &"W01", foe)
		assert_not_null(encounter)
		var scope := encounter.checkpoint().identity as Dictionary
		var scratch := DirAccess.create_temp("agip-encounter-ending")
		var store := TerminalWriteStore.new()
		assert_eq(store.open(String(SEAT), scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
		var binding := ProfileGrant.Binding.new()
		binding.run = String(scope.run)
		binding.rules = String(scope.rules)
		binding.catalog = String(scope.catalog)
		binding.recipient = String(SEAT)
		binding.issuer = signer
		binding.recipient_key = signer
		var account := "currency/permanent"
		var ordinary := OrdinaryCurrency.begin(store, binding, signer, account)
		assert_true(encounter.attach_ordinary_currency(ordinary))
		assert_true(encounter.begin_ordinary_session(store))
		assert_true(encounter.close_tick())
		assert_true(encounter.close_tick())
		assert_eq(encounter.view_for(SEAT).threats[0].impact_tick, 3)
		assert_eq(ordinary.accrue("fixture/earlier-spawn", Quantity.from_count(7)), OrdinaryCurrency.Eligibility.QUEUED)
		var previous := encounter.closed_result()
		var move := PlayerCommand.new(PlayerCommand.MOVE_TO, 64, 128)
		assert_eq(_submit(encounter, 1, move), RunAuthority.Admission.QUEUED)
		store.commits_before_refusal = committed_before_refusal
		assert_false(encounter.close_tick())
		assert_eq(encounter.next_tick(), 3)
		assert_eq(encounter.movement_acknowledgement(SEAT), 0)
		assert_eq(encounter.closed_result(), previous)
		assert_true(encounter.checkpoint().is_empty())
		assert_eq(encounter.fault(), &"")
		assert_null(encounter.view_for(SEAT))
		assert_eq(_submit(encounter, 2, move), RunAuthority.Admission.INACTIVE)
		assert_eq(ordinary.accrue("fixture/late-spawn", Quantity.from_count(1)), OrdinaryCurrency.Eligibility.FENCED)
		assert_eq(store.balance(account).native_at_scale(0), 7 * committed_before_refusal)
		assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE)
		assert_false(encounter.close_tick())
		store.commits_before_refusal = -1
		assert_true(encounter.close_tick())
		assert_eq(encounter.closed_result().accepted.size(), 1)
		assert_eq(encounter.closed_result().outcomes.size(), 1)
		assert_eq(encounter.movement_acknowledgement(SEAT), 1)
		assert_true(encounter.view_for(SEAT).defeated)
		assert_eq(encounter.view_for(SEAT).player.hp.sign_value, 0)
		assert_false(encounter.close_tick())
		assert_eq(encounter.next_tick(), 4)
		assert_true(store.close())
		assert_eq(store.open(String(SEAT), scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
		assert_eq(store.balance(account).native_at_scale(0), 7)
		assert_eq(store.checkpoint()["generation"], 3)
		assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)
		assert_true(store.close())


func test_active_currency_deadline_holds_input_and_resumes_world_at_the_same_tick() -> void:
	if not OS.has_feature("windows"):
		return
	var signer := Crypto.new().generate_rsa(2048)
	var foe := _foe()
	foe.windup_ticks = 2
	var control := _encounter(62.0, &"H01", &"W01", foe, true)
	var walk := PlayerCommand.new(PlayerCommand.MOVE_TO, 78, 128)
	var siphon := PlayerCommand.new(PlayerCommand.MANUAL, 155, 128)
	assert_true(control.close_tick())
	assert_true(control.close_tick())
	var offer := control._seats[SEAT].powers.earn(2)
	assert_true(control.request_local_reward(SEAT, offer, &"P99"))
	assert_eq(_submit(control, 1, walk), RunAuthority.Admission.QUEUED)
	assert_eq(_submit(control, 2, siphon), RunAuthority.Admission.QUEUED)
	assert_true(control.close_tick())
	var expected := control.closed_result()
	assert_eq(expected.get("reward_request"), {"run": RUN, "epoch": 1, "tick": 3,
		"seat": SEAT, "ordinal": offer, "option": &"P99"})
	var view := control.view_for(SEAT)
	assert_eq(view.player.hp.native_at_scale(0), 84)
	assert_eq(view.others[0].hp.native_at_scale(0), 76)
	assert_eq(view.barrier.native_at_scale(0), 18)
	# With two or five reads the deadline falls before decisions or just
	# before the combat wave publishes. The accepted commands are identical.
	for reads: int in [1, 4]:
		var encounter := _encounter(62.0, &"H01", &"W01", foe, true)
		var scope := encounter.checkpoint().identity as Dictionary
		var scratch := DirAccess.create_temp("agip-active-earning")
		var store := TerminalWriteStore.new()
		assert_eq(store.open(String(SEAT), scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
		var binding := ProfileGrant.Binding.new()
		binding.run = String(scope.run)
		binding.rules = String(scope.rules)
		binding.catalog = String(scope.catalog)
		binding.recipient = String(SEAT)
		binding.issuer = signer
		binding.recipient_key = signer
		var clock := EarningClock.new()
		var ordinary := OrdinaryCurrency.begin(store, binding, signer, "currency/permanent", clock.sample)
		assert_true(encounter.attach_ordinary_currency(ordinary))
		assert_true(encounter.begin_ordinary_session(store))
		assert_true(encounter.close_tick())
		assert_true(encounter.close_tick())
		assert_eq(ordinary.accrue("fixture/earlier-spawn", Quantity.from_count(7)), OrdinaryCurrency.Eligibility.QUEUED)
		var previous := encounter.closed_result()
		assert_eq(encounter._seats[SEAT].powers.earn(2), offer)
		assert_true(encounter.request_local_reward(SEAT, offer, &"P99"))
		assert_eq(_submit(encounter, 1, walk), RunAuthority.Admission.QUEUED)
		assert_eq(_submit(encounter, 2, siphon), RunAuthority.Admission.QUEUED)
		store.commits_before_refusal = 0
		clock.reads_before_deadline = reads
		assert_false(encounter.close_tick())
		assert_eq(encounter.fault(), &"")
		assert_eq(encounter.next_tick(), 3)
		assert_true(encounter.has_unpublished_tick())
		assert_eq(encounter.closed_result(), previous)
		assert_false(encounter.request_local_reward(SEAT, offer, &"P05"))
		assert_eq(encounter.movement_acknowledgement(SEAT), 0)
		assert_null(encounter.view_for(SEAT))
		assert_null(encounter.movement_state(SEAT, 1, 3))
		assert_true(encounter.checkpoint().is_empty())
		assert_eq(_submit(encounter, 3, walk), RunAuthority.Admission.INACTIVE)
		assert_eq(encounter._kernel.actor_vitals(SEAT).hp.native_at_scale(0), 100)
		assert_almost_eq(encounter._geometry.circle_center(SEAT, 0).x, 62.0 if reads == 1 else view.player.at.x, 0.000001)
		encounter.service_ordinary_currency()
		assert_false(encounter.close_tick())
		assert_eq(store.balance("currency/permanent").sign_value, 0)
		store.commits_before_refusal = -1
		encounter.service_ordinary_currency()
		assert_true(encounter.close_tick())
		assert_eq(encounter.closed_result(), expected)
		assert_eq(encounter.movement_acknowledgement(SEAT), 2)
		assert_eq(encounter.view_for(SEAT).player.at.x, view.player.at.x)
		assert_eq(encounter.view_for(SEAT).player.hp.native_at_scale(0), 84)
		assert_eq(encounter.view_for(SEAT).others[0].hp.native_at_scale(0), 76)
		assert_eq(encounter.view_for(SEAT).barrier.native_at_scale(0), 18)
		assert_eq(store.balance("currency/permanent").native_at_scale(0), 7)
		assert_true(encounter.close_tick())
		assert_eq(encounter.closed_result().outcomes, [])
		assert_true(encounter.settle_orderly_quit())
		assert_true(store.close())
		assert_eq(store.open(String(SEAT), scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
		assert_eq(store.balance("currency/permanent").native_at_scale(0), 7)
		assert_eq(store.checkpoint()["generation"], 3)
		assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)
		assert_true(store.close())


func test_gameplay_earning_retains_its_deadline_and_later_elimination_across_sqlite_refusal() -> void:
	if not OS.has_feature("windows"):
		return
	var encounter := _assemble({SEAT: 62.0}, &"H01", &"W01", true)
	assert_not_null(encounter)
	var scratch := DirAccess.create_temp("agip-closed-earning")
	var store := TerminalWriteStore.new()
	assert_eq(store.open("issuer", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var key := Crypto.new().generate_rsa(2048)
	var clock := EarningClock.new()
	var ordinary := OrdinaryCurrency.begin(store, _grant_binding(encounter, "issuer", key, key), key, CURRENCY, clock.sample)
	var first := _foe()
	first.hp = Quantity.from_count(20)
	var second := _foe()
	second.hp = Quantity.from_count(24)
	assert_false(encounter.place_enemy(&"first", first, RealmSweep.Point.new(110, 128), 7))
	assert_true(encounter.bind_enemy_currency({SEAT: ordinary}))
	assert_true(encounter.place_enemy(&"first", first, RealmSweep.Point.new(110, 128), 7, 100))
	assert_true(encounter.place_enemy(&"second", second, RealmSweep.Point.new(155, 128), 11, 110))
	assert_false(encounter.close_tick())
	assert_true(encounter.begin_ordinary_session(store))
	assert_true(encounter.close_tick())
	assert_eq(_eliminations(encounter), [&"first"])
	assert_eq(encounter.reward_ordinals(SEAT), [1])
	assert_eq(encounter.reward_offer(SEAT, 1).earned_at, 1)
	assert_eq(encounter._progression.level(), 2)
	assert_eq(ordinary.pending_amount().native_at_scale(0), 7)
	assert_eq(ordinary.oldest_eligible_usec(), 0)
	assert_true(encounter.close_tick())
	var before := encounter.closed_result()
	assert_eq(_submit(encounter, 1, PlayerCommand.new(PlayerCommand.MOVE_TO, 78, 128)), RunAuthority.Admission.QUEUED)
	assert_eq(_submit(encounter, 2, PlayerCommand.new(PlayerCommand.MANUAL, 155, 128)), RunAuthority.Admission.QUEUED)
	store.commits_before_refusal = 0
	clock.reads_before_deadline = 4
	assert_false(encounter.close_tick())
	assert_true(encounter.has_unpublished_tick())
	assert_eq(encounter.closed_result(), before)
	assert_eq(encounter.movement_acknowledgement(SEAT), 0)
	assert_null(encounter.view_for(SEAT))
	assert_null(encounter.reward_offer(SEAT, 1))
	assert_eq(encounter._progression.carried_xp().native_at_scale(0), 0)
	assert_eq(encounter._kernel.actor_vitals(&"second").hp.native_at_scale(0), 24)
	encounter.service_ordinary_currency()
	assert_false(encounter.close_tick())
	assert_eq(ordinary.pending_amount().native_at_scale(0), 7)
	assert_eq(ordinary.oldest_eligible_usec(), 0)
	assert_eq(store.balance(CURRENCY).sign_value, 0)
	store.commits_before_refusal = -1
	encounter.service_ordinary_currency()
	assert_true(encounter.close_tick())
	assert_eq(_eliminations(encounter), [&"second"])
	assert_eq(encounter.movement_acknowledgement(SEAT), 2)
	assert_eq(encounter.closed_result().accepted.size(), 2)
	assert_true(encounter.view_for(SEAT).cleared)
	assert_eq(encounter.reward_ordinals(SEAT), [1])
	assert_eq(encounter._progression.carried_xp().native_at_scale(0), 110)
	assert_eq(ordinary.pending_amount().native_at_scale(0), 11)
	assert_eq(ordinary.oldest_eligible_usec(), OrdinaryCurrency.MAX_AGE_USEC)
	assert_eq(store.balance(CURRENCY).native_at_scale(0), 7)
	assert_true(encounter.close_tick())
	assert_eq(_eliminations(encounter), [])
	assert_eq(encounter._progression.carried_xp().native_at_scale(0), 110)
	assert_true(encounter.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("issuer", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(store.balance(CURRENCY).native_at_scale(0), 18)
	assert_eq(store.checkpoint()["generation"], 4)
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)
	assert_true(store.close())


func test_reward_is_frozen_until_one_valid_choice_reaches_the_bound_seats_combat_queue() -> void:
	var encounter := _assemble({SEAT: 62.0}, &"H01", &"W01", true)
	var foe := _foe()
	foe.hp = Quantity.from_count(20)
	assert_true(encounter.place_enemy(&"reward", foe, RealmSweep.Point.new(110, 128), 0, 212))
	assert_true(encounter.close_tick())
	assert_eq(encounter.reward_ordinals(SEAT), [1, 2])
	var first := encounter.reward_offer(SEAT, 1)
	var second := encounter.reward_offer(SEAT, 2)
	assert_not_null(first)
	assert_not_null(second)
	if first == null or second == null:
		return
	var choice: StringName = second.options.keys().front()
	var second_options := second.options.duplicate()
	second.options.clear()
	var queue := encounter._seats[SEAT].powers
	assert_true(queue.ranks().is_empty())
	assert_false(encounter.request_local_reward(&"other-seat", 2, choice))
	assert_false(encounter.request_local_reward(SEAT, 3, choice))
	assert_true(encounter.request_local_reward(SEAT, 2, &"P99"))
	assert_false(encounter.request_local_reward(SEAT, 2, choice))
	assert_true(encounter.close_tick())
	assert_eq(queue.rank(choice), 0)
	assert_eq(encounter.reward_offer(SEAT, 2).options, second_options)
	assert_true(encounter.request_local_reward(SEAT, 2, choice))
	assert_true(encounter.close_tick())
	assert_eq(queue.rank(choice), 1)
	assert_eq(encounter.reward_ordinals(SEAT), [1])
	assert_eq(encounter.reward_offer(SEAT, 1).options, first.options)
	assert_false(encounter.request_local_reward(SEAT, 2, choice))


func test_closed_reward_request_replays_the_original_choice_and_scope() -> void:
	var original := _assemble({SEAT: 62.0}, &"H01", &"W01", true)
	var replay := _assemble({SEAT: 62.0}, &"H01", &"W01", true)
	for encounter: StarterEncounter in [original, replay]:
		var foe := _foe()
		foe.hp = Quantity.from_count(20)
		assert_true(encounter.place_enemy(&"reward", foe, RealmSweep.Point.new(110, 128), 0, 212))
		assert_true(encounter.close_tick())
		assert_false(encounter.closed_result().has("reward_request"))
	var choice: StringName = original.reward_offer(SEAT, 2).options.keys().front()
	for option: StringName in [&"P99", &"", choice]:
		var before := original.closed_result()
		assert_true(original.request_local_reward(SEAT, 2, option))
		assert_eq(original.closed_result(), before)
		assert_true(original.close_tick())
		var closed := original.closed_result()
		var facts: Dictionary = bytes_to_var(var_to_bytes(closed.get("reward_request", {})))
		assert_eq(facts, {"run": RUN, "epoch": 1, "tick": closed["tick"], "seat": SEAT, "ordinal": 2, "option": option})
		for fields: Dictionary in [{"run": &"other"}, {"seat": &"other"}, {"tick": 1}, {"epoch": 2},
				{"ordinal": 3}, {"ordinal": 2.0}, {"option": String(option)}, {"extra": true}]:
			var changed := facts.duplicate()
			changed.merge(fields, true)
			assert_false(replay.replay_local_reward(SEAT, changed), str(fields))
		assert_false(replay.replay_local_reward(&"other", facts))
		assert_true(replay.replay_local_reward(SEAT, facts))
		assert_false(replay.replay_local_reward(SEAT, facts))
		facts["option"] = &"changed"
		assert_true(replay.close_tick())
		assert_eq(replay.closed_result(), closed)
		assert_eq(replay._seats[SEAT].powers.checkpoint(), original._seats[SEAT].powers.checkpoint())
		assert_false(replay.replay_local_reward(SEAT, closed["reward_request"]))
	assert_eq(replay._seats[SEAT].powers.rank(choice), 1)
	assert_true(replay.close_tick())
	assert_false(replay.closed_result().has("reward_request"))


func test_gameplay_currency_issues_for_a_late_nearby_guest_and_excludes_outside_guest() -> void:
	if not OS.has_feature("windows"):
		return
	var encounter := _assemble({SEAT: 62.0, &"late": 323.5, &"outside": 322.25}, &"H01", &"W01", true)
	assert_not_null(encounter)
	var scratch := DirAccess.create_temp("agip-gameplay-party-earning")
	var issuer := ProfileStore.new()
	var late_store := ProfileStore.new()
	var outside_store := ProfileStore.new()
	assert_eq(issuer.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(late_store.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(outside_store.open("carol", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var crypto := Crypto.new()
	var owner := crypto.generate_rsa(2048)
	var late := crypto.generate_rsa(2048)
	var outside := crypto.generate_rsa(2048)
	var local := _grant_binding(encounter, "alice", owner, owner)
	var eligible := _grant_binding(encounter, "bob", owner, late)
	var excluded := _grant_binding(encounter, "carol", owner, outside)
	assert_eq(ProfileGrantSettlement.retain_original_binding(issuer, eligible, owner).status, ProfileStore.CommitResult.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(issuer, excluded, owner).status, ProfileStore.CommitResult.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(late_store, eligible, late).status, ProfileStore.CommitResult.COMMITTED)
	var first := OrdinaryCurrency.begin(issuer, local, owner, CURRENCY)
	var second := OrdinaryCurrency.begin(issuer, eligible, owner, CURRENCY)
	var third := OrdinaryCurrency.begin(issuer, excluded, owner, CURRENCY)
	assert_false(encounter.bind_enemy_currency({SEAT: first, &"late": first, &"outside": third}))
	assert_false(encounter.bind_enemy_currency({SEAT: second, &"late": first, &"outside": third}))
	assert_true(encounter.bind_enemy_currency({SEAT: first, &"late": second, &"outside": third}))
	assert_true(encounter.begin_ordinary_session(issuer))
	var foe := _foe()
	foe.hp = Quantity.from_count(20)
	assert_true(encounter.place_enemy(&"reward", foe, RealmSweep.Point.new(110, 128), 3, 100))
	var step := PlayerCommand.new(PlayerCommand.MOVE_AXES, -1, 0)
	var intent := RunIntent.new(RUN, 1, REALM, &"late", 1, 1, step.action, step)
	assert_eq(encounter.submit(&"late", intent), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	assert_eq(_eliminations(encounter), [&"reward"])
	assert_eq(encounter.closed_result().outcomes[1].owner, SEAT)
	assert_eq(first.pending_amount().native_at_scale(0), 3)
	assert_eq(second.pending_amount().native_at_scale(0), 3)
	assert_eq(third.pending_amount().native_at_scale(0), 0)
	for seat: StringName in [SEAT, &"late", &"outside"]:
		assert_eq(encounter.reward_ordinals(seat), [1])
		assert_true(encounter._seats[seat].powers.ranks().is_empty())
	assert_false(encounter.request_local_reward(&"outside", 1, &"P04"))
	assert_true(encounter.settle_orderly_quit())
	assert_eq(issuer.balance(CURRENCY).native_at_scale(0), 3)
	var grants := issuer.pending_grants()
	assert_eq(grants.size(), 1)
	if grants.size() == 1:
		assert_eq(grants[0].recipient, "bob")
		var applied := ProfileGrantSettlement.apply(late_store, eligible, late, grants[0].body)
		assert_eq(applied.receipt.status, ProfileStore.CommitResult.COMMITTED)
		assert_eq(ProfileGrantSettlement.apply(late_store, eligible, late, grants[0].body).receipt.status, ProfileStore.CommitResult.DUPLICATE)
		assert_eq(ProfileGrantSettlement.acknowledge(issuer, eligible, applied.acknowledgement).status, ProfileStore.CommitResult.COMMITTED)
	assert_true(issuer.pending_grants().is_empty())
	assert_eq(late_store.balance(CURRENCY).native_at_scale(0), 3)
	assert_eq(outside_store.balance(CURRENCY).sign_value, 0)
	assert_true(late_store.close())
	assert_eq(late_store.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(late_store.balance(CURRENCY).native_at_scale(0), 3)
	assert_true(late_store.close())
	assert_true(outside_store.close())
	assert_true(issuer.close())


func test_gameplay_currency_survives_faction_only_kill_and_pays_once_across_combat_lives() -> void:
	if not OS.has_feature("windows"):
		return
	var encounter := _assemble({SEAT: 62.0}, &"H01", &"W01", true)
	var scratch := DirAccess.create_temp("agip-original-spawn-earning")
	var store := ProfileStore.new()
	assert_eq(store.open("issuer", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var key := Crypto.new().generate_rsa(2048)
	var binding := _grant_binding(encounter, "issuer", key, key)
	var ordinary := OrdinaryCurrency.begin(store, binding, key, CURRENCY)
	assert_true(encounter.bind_enemy_currency({SEAT: ordinary}))
	assert_true(encounter.begin_ordinary_session(store))
	var foe := _foe()
	foe.faction = &"victim"
	foe.foes = []
	foe.hp = Quantity.from_count(9)
	var striker := _foe()
	striker.faction = &"predator"
	striker.foes = [&"victim"]
	striker.radius = 4
	striker.attack_radius = 4
	striker.windup_ticks = 1
	assert_true(encounter.place_enemy(&"reward", foe, RealmSweep.Point.new(144, 128), 3, 100))
	assert_true(encounter.place_enemy(&"faction", striker, RealmSweep.Point.new(173, 128)))
	assert_true(encounter.close_tick())
	assert_true(encounter.close_tick())
	assert_eq(_eliminations(encounter), [&"reward"])
	assert_eq(ordinary.pending_amount().sign_value, 0)
	assert_true(encounter.reward_ordinals(SEAT).is_empty())
	assert_true(encounter._activity.reanimate(&"reward", 1, Quantity.from_count(1), 10))
	assert_eq(_submit(encounter, 1, PlayerCommand.new(PlayerCommand.MANUAL, 144, 128)), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	assert_eq(_eliminations(encounter), [&"reward"])
	assert_eq(ordinary.pending_amount().native_at_scale(0), 3)
	assert_eq(encounter.reward_ordinals(SEAT), [1])
	assert_true(encounter._activity.reanimate(&"reward", 2, Quantity.from_count(1), 10))
	assert_eq(_submit(encounter, 2, PlayerCommand.new(PlayerCommand.MOVE_TO, 78, 128)), RunAuthority.Admission.QUEUED)
	var later_kills: Array[StringName] = []
	for tick: int in range(4, 13):
		assert_true(encounter.close_tick())
		later_kills.append_array(_eliminations(encounter))
	assert_eq(later_kills, [&"reward"])
	assert_eq(ordinary.pending_amount().native_at_scale(0), 3)
	assert_eq(encounter.reward_ordinals(SEAT), [1])
	assert_eq(encounter._progression.carried_xp().native_at_scale(0), 0)
	assert_true(encounter.settle_orderly_quit())
	assert_true(store.close())
	assert_eq(store.open("issuer", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(store.balance(CURRENCY).native_at_scale(0), 3)
	# Replay the same original occurrence from an empty live earning buffer.
	var replay := _assemble({SEAT: 62.0})
	var retry := OrdinaryCurrency.begin(store, binding, key, CURRENCY)
	assert_true(replay.bind_enemy_currency({SEAT: retry}))
	assert_true(replay.place_enemy(&"reward", foe, RealmSweep.Point.new(144, 128), 3))
	assert_true(replay.begin_ordinary_session(store))
	assert_true(replay.close_tick())
	assert_true(replay.close_tick())
	assert_eq(_submit(replay, 1, PlayerCommand.new(PlayerCommand.MANUAL, 144, 128)), RunAuthority.Admission.QUEUED)
	assert_true(replay.close_tick())
	assert_eq(_eliminations(replay), [&"reward"])
	assert_true(replay.settle_orderly_quit())
	assert_eq(store.balance(CURRENCY).native_at_scale(0), 3)
	assert_true(store.close())


static func _grant_binding(encounter: StarterEncounter, recipient: String, issuer: CryptoKey,
		key: CryptoKey) -> ProfileGrant.Binding:
	var identity: Dictionary = encounter.checkpoint().identity
	var binding := ProfileGrant.Binding.new()
	binding.run = String(identity.run)
	binding.rules = String(identity.rules)
	binding.catalog = String(identity.catalog)
	binding.recipient = recipient
	binding.issuer = issuer
	binding.recipient_key = key
	return binding


func test_two_seats_earn_area_discoveries_only_from_their_own_simultaneous_attacks() -> void:
	const GUEST := &"ally"
	for shared: bool in [false, true]:
		var positions: Dictionary[StringName, float] = {SEAT: 40.0, GUEST: 70.0 if shared else 215.0}
		var encounter := _assemble(positions)
		assert_not_null(encounter)
		if encounter == null:
			continue
		var enemy := _foe()
		enemy.radius = 3.0
		var locations := [91, 103, 115] if shared else [73, 90, 157, 175]
		for x: int in locations:
			assert_true(encounter.place_enemy(StringName("at%d" % x), enemy, RealmSweep.Point.new(x, 128)))
		assert_true(encounter.close_tick())
		assert_eq(encounter.fault(), &"")
		var counts := {SEAT: 0, GUEST: 0}
		var owners: Array[StringName] = []
		for outcome: Dictionary in encounter.closed_result().outcomes:
			if outcome.get("family") == &"W01" and outcome.get("damage"):
				counts[outcome.owner] += 1
			if outcome.has("discovery"):
				var fact: Dictionary = outcome.discovery
				assert_eq(fact.discovery, BeyondTheBoundary.DISCOVERY)
				assert_eq(fact.targets.size(), 3)
				assert_eq(fact.activation, 1)
				owners.append(fact.owner)
		assert_eq(counts[SEAT], 3 if shared else 2)
		assert_eq(counts[GUEST], 3 if shared else 2)
		if shared:
			assert_eq(owners.count(GUEST), 1)
			assert_eq(owners.count(SEAT), 1)
			assert_eq(owners.size(), 2)
		else:
			assert_true(owners.is_empty())


static func _eliminations(encounter: StarterEncounter) -> Array[StringName]:
	var ids: Array[StringName] = []
	for outcome: Dictionary in encounter.closed_result().outcomes:
		if outcome.get("eliminated", false):
			ids.append(outcome.target)
	return ids


static func _encounter(start_x: float, hero: StringName = &"H01", weapon: StringName = &"W01",
		foe: WorldEnemy.Rules = null, earn_experience: bool = false) -> StarterEncounter:
	var encounter := _assemble({SEAT: start_x}, hero, weapon, earn_experience)
	var enemy := foe if foe != null else _foe()
	return encounter if encounter != null and encounter.place_enemy(&"near", enemy, RealmSweep.Point.new(155, 128)) else null


static func _assemble(positions: Dictionary[StringName, float], hero: StringName = &"H01",
		weapon: StringName = &"W01", earn_experience: bool = false,
		candidate_powers: Array[StringName] = []) -> StarterEncounter:
	var bundle: CatalogBundle = load("res://src/catalog/starter_roster.tres")
	var catalog := bundle.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var unlocked: Dictionary[StringName, bool] = {hero: true, weapon: true}
	for index: int in candidate_powers.size():
		slots[index] = candidate_powers[index]
		unlocked[candidate_powers[index]] = true
	var setup := RunSetup.new()
	setup.run_id = RUN
	setup.epoch = 1
	setup.seed = 3207
	setup.authority_id = SEAT
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"test"
	setup.role = RunSetup.Role.HOST if positions.size() > 1 else RunSetup.Role.SOLO
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	var preparations: Dictionary[StringName, RunPreparation] = {}
	for id: StringName in positions:
		setup.initial_realms[id] = REALM
		var build := StarterEncounter.Build.new()
		build.preparation = RunPreparation.select(catalog, hero, weapon, [&"", &""], slots, unlocked)
		preparations[id] = build.preparation
		build.start = RealmSweep.Point.new(positions[id], 128.0)
		build.maximum_hp = Quantity.from_count(100)
		builds[id] = build
	var progression := PartyProgression.begin(setup, preparations) if earn_experience else null
	for id: StringName in builds:
		builds[id].powers = (progression.reward_queue(id) if progression != null
			else RunRewardQueue.begin(builds[id].preparation, RunRandom.new(setup.seed), id))
	var floor := WorldExploration.create(WorldTopology.generate(setup.seed), positions.keys())
	return StarterEncounter.assemble(setup, SEAT, floor, builds, progression)


static func _foe() -> WorldEnemy.Rules:
	var rules := WorldEnemy.Rules.new()
	rules.faction = &"test-foe"
	rules.foes = [WorldEnemy.PARTY]
	rules.family = &"fixture/test-sweep"
	rules.hp = Quantity.from_count(100)
	rules.damage = Quantity.from_count(16)
	rules.radius = 12.0
	rules.sight = 154.0
	rules.attack_range = 103.0
	rules.attack_radius = 26.0
	rules.windup_ticks = 39
	rules.recovery_ticks = 78
	return rules


static func _submit(encounter: StarterEncounter, sequence: int, command: PlayerCommand) -> RunAuthority.Admission:
	var intent := RunIntent.new(RUN, 1, REALM, SEAT, encounter.next_tick(), sequence, command.action, command)
	return encounter.submit(SEAT, intent)


static func _view_frame(body: PackedByteArray, kind: ReplicationMessage.Kind) -> NativeSessionFrame:
	var lane := ReplicationMessage.transport_kind(kind)
	return NativeSessionFrame.read(NativeSessionFrame.pack(lane, 1, 1, ReplicationMessage.pack(kind, body)),
		NativeSessionFrame.channel(lane))
