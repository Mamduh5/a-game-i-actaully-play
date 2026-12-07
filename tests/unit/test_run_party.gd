extends GutTest

const HOST := &"host"
const GUEST := &"guest"
const ALLY := &"ally"
const REMOTE := &"remote"
const FIRST := &"overworld"
const SECOND := &"observatory"
const ENEMY := &"enemy"
const CREATOR := &"creator"
const BLOCKERS := 2
const Commit := ProfileStore.CommitResult

class UnconfirmedStore extends ProfileStore:
	var persist := false

	func _commit_io() -> bool:
		if persist:
			super._commit_io()
		return false

class TerminalStore extends ProfileStore:
	var block_victory := false
	var lose_victory_response := false
	var _writing_victory: bool

	func commit(mutation: ProfileMutation) -> ProfileStore.Receipt:
		_writing_victory = mutation != null and mutation.id.begins_with(RunVictoryPayout.RECEIPT_PREFIX)
		return super.commit(mutation)

	func _commit_io() -> bool:
		if not _writing_victory:
			return super._commit_io()
		if block_victory:
			return false
		var committed := super._commit_io()
		return committed and not lose_victory_response

class Scenario:
	var setup := RunSetup.new()
	var kernel := CombatKernel.new()
	var realms: Dictionary[StringName, RealmGeometry] = {}
	var party: RunParty

	func _init(seats: Array[StringName]) -> void:
		setup.role = RunSetup.Role.SOLO if seats.size() == 1 else RunSetup.Role.HOST
		setup.run_id = &"party-test"
		setup.authority_id = &"owner"
		setup.epoch = 1
		setup.rules_revision = &"wp22"
		setup.catalog_revision = &"starter"
		setup.challenge_id = &"default"
		realms[FIRST] = RealmGeometry.new(FIRST)
		realms[SECOND] = RealmGeometry.new(SECOND)
		var actors: Dictionary[StringName, StringName] = {}
		for index: int in seats.size():
			var seat := seats[index]
			var realm := SECOND if seat == REMOTE else FIRST
			setup.initial_realms[seat] = realm
			actors[seat] = seat
			add_actor(seat, realm, CombatOrigin.Provenance.SEAT, float(index) * 10.0)
		add_actor(ENEMY, FIRST, CombatOrigin.Provenance.SPAWN, 100.0)
		for geometry: RealmGeometry in realms.values():
			kernel.attach_geometry(geometry, BLOCKERS)
		party = RunParty.begin(setup, HOST, kernel, realms, actors, BLOCKERS)

	func add_actor(id: StringName, realm: StringName, cause: CombatOrigin.Provenance, x: float) -> void:
		var actor := CombatantState.new()
		actor.id = id
		actor.owner = id
		actor.realm = realm
		actor.provenance = cause
		actor.life = 1
		actor.max_hp = Quantity.from_count(100)
		actor.hp = QuantityLayerLedger.Pool.new(actor.max_hp, QuantityErrorBounds.new())
		actor.resources[&"mana"] = Quantity.from_count(10)
		kernel.add_actor(actor)
		realms[realm].add_circle(id, 0, RealmSweep.Point.new(x, 0), 2.0, 1)

	func move(seat: StringName, x: float) -> bool:
		return party.apply_input(seat, PlayerCommand.new(PlayerCommand.MOVE_TO, x, 0))

	func action(source: StringName, tick: int, damage: int) -> CombatAction:
		var actor := kernel.actor_snapshot(source)
		var result := CombatAction.new()
		result.source = source
		result.source_life = actor.life
		result.family = &"fixture"
		result.origin = CombatOrigin.new()
		result.origin.owner = actor.owner
		result.origin.provenance = actor.provenance
		result.origin.activation = tick
		result.origin.committed_at = CombatInstant.at_tick(tick)
		var component := CombatAction.Component.new()
		component.base = Quantity.from_count(damage)
		result.components = [component]
		return result

	func contact_for(target: StringName, realm: StringName) -> RealmGeometry.Contact:
		var geometry := realms[realm]
		var center := geometry.circle_center(target, 0)
		for hit: RealmGeometry.Contact in geometry.certify_circle_snapshot(realm, center, 0.0, 1).contacts:
			if hit.entity == target:
				return hit
		return null

	func admit(held: String, target: StringName, tick: int, hostile: bool) -> CombatRootQueue.Result:
		var actor := kernel.actor_snapshot(target)
		return kernel.admit_contact(held, 1, actor.realm, tick, contact_for(target, actor.realm),
			actor.life, hostile)

	func hit(source: StringName, target: StringName, tick: int, damage: int) -> CombatKernel.WaveResult:
		var held := kernel.commit(action(source, tick, damage))
		if admit(held, target, tick, true) != CombatRootQueue.Result.ACCEPTED:
			return null
		kernel.finish_delivery(held)
		return resolve(tick)

	func pay(source: StringName, tick: int, price: int, automatic: bool) -> CombatKernel.WaveResult:
		var cast := action(source, tick, 1)
		cast.hp_cost = Quantity.from_count(price)
		cast.automatic_hp_cost = automatic
		cast.activation_costs[&"mana"] = Quantity.from_count(1)
		if kernel.commit(cast).is_empty():
			return null
		return resolve(tick)

	func resolve(tick: int) -> CombatKernel.WaveResult:
		var wave := kernel.resolve_next(CombatInstant.at_tick(tick))
		return wave if party.observe_combat(wave) else null

	func close_through(first: int, last: int) -> bool:
		for tick: int in range(first, last + 1):
			if not party.close_tick(tick):
				return false
		return true

	func view(seat: StringName, tick: int) -> RunParty.View:
		return party.view(seat, CombatInstant.at_tick(tick))


func test_party_multiplier_is_locked_from_the_initialized_roster() -> void:
	var seats: Array[StringName] = [HOST, GUEST, ALLY, REMOTE]
	for size: int in range(1, seats.size() + 1):
		var run := Scenario.new(seats.slice(0, size))
		assert_eq(run.party.hp_scale().native_at_scale(2), 100 + 50 * (size - 1))
		assert_eq(run.party.attack_scale().native_at_scale(2), 100 + 10 * (size - 1))
		assert_eq(run.party.population_scale().native_at_scale(2), 100 + 25 * (size - 1))
		assert_eq(run.party.reinforcement_frequency_scale().native_at_scale(2), 100 + 25 * (size - 1))
		assert_false(run.party.set_guest_connected(&"new_seat", true, 1))
		assert_false(run.party.set_guest_connected(HOST, false, 1))
		if size > 1:
			assert_true(run.party.set_guest_connected(GUEST, false, 1))
			assert_true(run.party.close_tick(1))
			assert_eq(run.party.hp_scale().native_at_scale(2), 100 + 50 * (size - 1))


func test_stationary_guest_stays_vulnerable_and_resolves_its_paid_attack() -> void:
	var run := Scenario.new([HOST, GUEST])
	assert_true(run.move(GUEST, 80))
	assert_eq(run.party.step_movement(GUEST, 60, 1.0 / 60.0).x, 11.0)
	var held := run.kernel.commit(run.action(GUEST, 1, 9))
	assert_false(held.is_empty())
	assert_true(run.party.close_tick(1))
	assert_true(run.party.set_guest_connected(GUEST, false, 2))
	assert_false(run.move(GUEST, 90))
	assert_eq(run.party.step_movement(GUEST, 60, 1.0 / 60.0).x, 11.0)
	assert_eq(run.kernel.commit(run.action(GUEST, 2, 20)), "")
	assert_eq(run.admit(held, ENEMY, 2, true), CombatRootQueue.Result.ACCEPTED)
	assert_true(run.kernel.finish_delivery(held))
	assert_not_null(run.resolve(2))
	assert_eq(run.kernel.actor_snapshot(ENEMY).hp.amount.native_at_scale(0), 91)
	assert_true(run.party.close_tick(2))
	var hit := run.hit(ENEMY, GUEST, 3, 120)
	assert_not_null(hit)
	assert_eq(hit.eliminations[0].target, GUEST)
	assert_true(run.party.close_tick(3))
	assert_false(run.view(GUEST, 3).alive)
	assert_eq(run.view(GUEST, 3).position.x, 11.0)
	assert_true(run.party.set_guest_connected(GUEST, true, 4))
	assert_eq(run.party.status_ids()[GUEST], &"down")
	assert_false(run.party.can_control(GUEST))
	assert_true(run.party.close_tick(4))


func test_last_living_guest_reclaims_before_or_at_deadline_and_wipe_is_final_after_it() -> void:
	var deadline := 2 + RunParty.GUEST_GRACE
	for offset: int in [-1, 0, 1]:
		var run := Scenario.new([HOST, GUEST])
		assert_true(run.party.close_tick(1))
		assert_true(run.party.set_guest_connected(GUEST, false, 2))
		assert_not_null(run.pay(HOST, 2, 100, false))
		assert_true(run.close_through(2, deadline - 2))
		assert_true(run.view(GUEST, deadline - 2).within_grace)
		assert_false(run.party.defeated)
		for tick: int in range(deadline - 1, deadline + 1):
			if tick == deadline + offset:
				assert_true(run.party.set_guest_connected(GUEST, true, tick))
			assert_true(run.party.close_tick(tick))
		assert_eq(run.party.defeated, offset == 1)
		assert_true(run.view(GUEST, deadline).alive)
		if offset == 1:
			assert_false(run.party.set_guest_connected(GUEST, true, deadline + 1))
			assert_false(run.party.close_tick(deadline + 1))


func test_expiry_keeps_a_vulnerable_guest_in_a_run_with_another_survivor() -> void:
	var run := Scenario.new([HOST, GUEST])
	assert_true(run.party.set_guest_connected(GUEST, false, 1))
	var deadline := 1 + RunParty.GUEST_GRACE
	assert_true(run.close_through(1, deadline))
	assert_false(run.party.defeated)
	assert_false(run.view(GUEST, deadline).within_grace)
	assert_eq(run.kernel.actor_snapshot(GUEST).hp.amount.native_at_scale(0), 100)
	assert_true(run.party.set_guest_connected(GUEST, true, deadline + 1))
	assert_eq(run.party.step_movement(GUEST, 100, 1.0).x, 10.0)


func test_rescue_obeys_physical_access_interruptions_and_shared_diminishing_rate() -> void:
	var run := Scenario.new([HOST, GUEST, ALLY, REMOTE])
	assert_true(run.party.set_guest_connected(GUEST, false, 1))
	assert_not_null(run.hit(ENEMY, GUEST, 1, 100))
	var ready := 1 + RunParty.INITIAL_WAIT
	assert_true(run.close_through(1, ready - 2))
	assert_false(run.party.begin_rescue(HOST, GUEST, ready - 1))
	assert_false(run.party.apply_input(HOST, PlayerCommand.new(PlayerCommand.INTERACT, 10, 0)))
	assert_true(run.party.close_tick(ready - 1))
	var edge := RealmOutline.Edge.new()
	edge.first = RealmSweep.Point.new(5, -10)
	edge.last = RealmSweep.Point.new(5, 10)
	assert_true(run.realms[FIRST].add_segment(&"door", 0, edge, BLOCKERS, false))
	assert_false(run.party.begin_rescue(HOST, GUEST, ready))
	assert_false(run.party.begin_rescue(REMOTE, GUEST, ready))
	assert_false(run.party.apply_input(ALLY, PlayerCommand.new(PlayerCommand.INTERACT, 50, 0)))
	assert_true(run.party.apply_input(ALLY, PlayerCommand.new(PlayerCommand.INTERACT, 10, 0)))
	assert_true(run.party.close_tick(ready))
	assert_eq(run.view(GUEST, ready).rescue_progress, 4)
	assert_true(run.realms[FIRST].remove_mutable(&"door", 0))
	assert_true(run.party.begin_rescue(HOST, GUEST, ready + 1))
	assert_true(run.party.close_tick(ready + 1))
	assert_eq(run.view(GUEST, ready + 1).rescue_progress, 10)
	assert_true(run.move(ALLY, 21))
	assert_eq(run.party.step_movement(ALLY, 60, 1.0 / 60.0).x, 21.0)
	assert_not_null(run.hit(ENEMY, HOST, ready + 2, 1))
	assert_true(run.party.close_tick(ready + 2))
	assert_eq(run.view(GUEST, ready + 2).rescue_progress, 10)
	assert_eq(run.view(HOST, ready + 2).rescue_interruption, RunParty.RescueInterruption.HOSTILE_DAMAGE)
	assert_eq(run.view(ALLY, ready + 2).rescue_interruption, RunParty.RescueInterruption.MOVED_AWAY)
	assert_true(run.party.begin_rescue(HOST, GUEST, ready + 3))
	assert_true(run.party.begin_rescue(ALLY, GUEST, ready + 3))
	assert_true(run.close_through(ready + 3, ready + 80))
	assert_false(run.view(GUEST, ready + 80).alive)
	assert_true(run.party.close_tick(ready + 81))
	assert_true(run.view(GUEST, ready + 81).alive)
	assert_false(run.party.can_control(GUEST))
	assert_eq(run.kernel.actor_snapshot(GUEST).life, 2)
	assert_eq(run.kernel.actor_snapshot(GUEST).hp.amount.native_at_scale(0), 30)
	assert_eq(run.view(GUEST, ready + 81).position.x, 10.0)
	assert_true(run.party.set_guest_connected(GUEST, true, ready + 82))
	assert_true(run.party.can_control(GUEST))
	assert_eq(run.party.step_movement(GUEST, 60, 1.0).x, 10.0)


func test_revival_protection_blocks_hostile_damage_and_only_fatal_automatic_hp_prices() -> void:
	var run := Scenario.new([HOST, GUEST])
	assert_not_null(run.pay(GUEST, 1, 100, false))
	var ready := 1 + RunParty.INITIAL_WAIT
	assert_true(run.close_through(1, ready - 1))
	assert_true(run.party.begin_rescue(HOST, GUEST, ready))
	var revived := ready + 119
	assert_true(run.close_through(ready, revived))
	var blocked := run.hit(ENEMY, GUEST, revived + 1, 100)
	assert_not_null(blocked)
	assert_true(blocked.hits[0].components.is_empty())
	assert_eq(run.kernel.actor_snapshot(GUEST).hp.amount.native_at_scale(0), 30)
	assert_true(run.party.close_tick(revived + 1))
	var refused := run.pay(GUEST, revived + 2, 30, true)
	assert_eq(refused.activations[0].outcome, CombatKernel.ActivationOutcome.SUPPRESSED)
	assert_eq(run.kernel.actor_snapshot(GUEST).resources[&"mana"].native_at_scale(0), 9)
	assert_true(run.party.close_tick(revived + 2))
	var affordable := run.pay(GUEST, revived + 3, 5, true)
	assert_eq(affordable.activations[0].outcome, CombatKernel.ActivationOutcome.PAID)
	assert_eq(run.kernel.actor_snapshot(GUEST).hp.amount.native_at_scale(0), 25)
	assert_true(run.close_through(revived + 3, revived + RunParty.REVIVE_PROTECTION - 1))
	var expiry := revived + RunParty.REVIVE_PROTECTION
	var lethal := run.pay(GUEST, expiry, 25, true)
	assert_eq(lethal.activations[0].outcome, CombatKernel.ActivationOutcome.LETHAL)
	assert_true(run.party.close_tick(expiry))
	assert_eq(run.view(GUEST, expiry).wait_until.tick, expiry + RunParty.INITIAL_WAIT + RunParty.WAIT_INCREMENT)


func test_repeated_deaths_cap_the_wait_without_replenishing_resources() -> void:
	var run := Scenario.new([HOST, GUEST])
	var tick := 1
	for death: int in range(1, 8):
		assert_not_null(run.pay(GUEST, tick, 100 if death == 1 else 30, false))
		assert_true(run.party.close_tick(tick))
		var wait := mini(300 + (death - 1) * 180, 1200)
		var view := run.view(GUEST, tick)
		assert_eq(view.deaths, death)
		assert_eq(view.wait_until.tick, tick + wait)
		var ready := tick + wait
		assert_true(run.close_through(tick + 1, ready - 1))
		assert_true(run.party.begin_rescue(HOST, GUEST, ready))
		tick = ready + 120
		assert_true(run.close_through(ready, tick - 1))
		assert_eq(run.kernel.actor_snapshot(GUEST).resources[&"mana"].native_at_scale(0), 10 - death)


func test_last_disconnected_survivor_dying_removes_grace_immediately() -> void:
	var run := Scenario.new([HOST, GUEST])
	var after_wipe := run.kernel.commit(run.action(GUEST, 1, 100))
	assert_eq(run.admit(after_wipe, ENEMY, 3, true), CombatRootQueue.Result.ACCEPTED)
	assert_true(run.party.set_guest_connected(GUEST, false, 1))
	assert_not_null(run.pay(HOST, 1, 100, false))
	assert_true(run.party.close_tick(1))
	assert_false(run.party.defeated)
	assert_eq(run.kernel.pending_count(), 1)
	assert_not_null(run.hit(ENEMY, GUEST, 2, 100))
	assert_eq(run.party.terminal, CombatKernel.Terminal.DEFEAT)
	assert_eq(run.kernel.pending_count(), 0)
	assert_true(run.party.close_tick(2))
	assert_true(run.view(GUEST, 2).within_grace)
	assert_false(run.view(GUEST, 2).alive)
	assert_true(run.party.defeated)
	assert_false(run.party.close_tick(3))
	assert_eq(run.kernel.actor_snapshot(ENEMY).hp.amount.native_at_scale(0), 100)


func test_roster_keeps_same_group_creator_victory_when_the_last_player_dies() -> void:
	var run := Scenario.new([HOST])
	assert_false(run.party.close_tick(0))
	assert_true(run.kernel.configure_terminal(ENEMY, [HOST]))
	for pair: Array in [[HOST, ENEMY], [ENEMY, HOST]]:
		var output := run.kernel.commit(run.action(pair[0], 1, 100))
		assert_eq(run.admit(output, pair[1], 1, true), CombatRootQueue.Result.ACCEPTED)
		assert_true(run.kernel.finish_delivery(output))
	var terminal := run.resolve(1)
	assert_eq(terminal.terminal, CombatKernel.Terminal.VICTORY)
	assert_eq(run.party.terminal, CombatKernel.Terminal.VICTORY)
	assert_false(run.party.can_control(HOST))
	assert_true(run.party.close_tick(1))
	assert_false(run.party.defeated)
	assert_false(run.party.close_tick(2))


func test_local_encounter_presence_is_inclusive_realm_scoped_and_frozen_once() -> void:
	var run := Scenario.new([HOST, GUEST, ALLY, REMOTE])
	assert_true(run.move(GUEST, 400))
	assert_eq(run.party.step_movement(GUEST, 1000, 1.0).x, 400.0)
	var center := RealmSweep.Point.new(0, 0)
	var encounter := RunEncounterPresence.start(run.party, &"local", FIRST, center, 20.0,
		CombatInstant.at_tick(0))
	var control := RunEncounterPresence.start(run.party, &"opposing", FIRST, center, 20.0,
		CombatInstant.at_tick(0))
	assert_true(run.party.close_tick(1))
	assert_true(run.move(GUEST, 220))
	assert_eq(run.party.step_movement(GUEST, 1000, 1.0).x, 220.0)
	assert_true(encounter.observe(CombatInstant.at_tick(2)))
	assert_true(run.move(ALLY, 220.125))
	assert_eq(run.party.step_movement(ALLY, 1000, 1.0).x, 220.125)
	assert_true(run.party.close_tick(2))
	assert_true(run.party.set_guest_connected(GUEST, false, 3))
	assert_not_null(run.hit(ENEMY, GUEST, 3, 100))
	assert_true(run.party.close_tick(3))
	assert_true(encounter.settle(CombatInstant.at_tick(3)))
	assert_eq(encounter.recipients(), [GUEST, HOST])
	assert_false(encounter.settle(CombatInstant.at_tick(4)))
	assert_true(control.settle(CombatInstant.at_tick(3)))
	assert_eq(control.recipients(), [HOST])


func test_blessing_award_recovers_in_its_original_run_and_stays_out_of_profile_balances() -> void:
	if not OS.has_feature("windows"):
		return
	var run := Scenario.new([HOST, GUEST, ALLY, REMOTE])
	var bundle: CatalogBundle = load("res://src/catalog/starter_roster.tres")
	var catalog := bundle.compile()
	run.setup.catalog_revision = catalog.revision
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var prep := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	var preparations: Dictionary[StringName, RunPreparation] = {HOST: prep, GUEST: prep, ALLY: prep, REMOTE: prep}
	var progression := PartyProgression.begin(run.setup, preparations)
	assert_true(run.move(GUEST, 400))
	assert_eq(run.party.step_movement(GUEST, 1000, 1.0).x, 400.0)
	assert_true(run.move(ALLY, 220.125))
	assert_eq(run.party.step_movement(ALLY, 1000, 1.0).x, 220.125)
	var presence := RunEncounterPresence.start(run.party, &"boss/first", FIRST, RealmSweep.Point.new(0, 0), 20.0,
		CombatInstant.at_tick(0))
	var scratch := DirAccess.create_temp("agip-run-blessing")
	var store := UnconfirmedStore.new()
	assert_eq(store.open("host", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var blessing := &"primal_instinct"
	assert_eq(progression.settle_blessing(store, presence, blessing, 1).status, Commit.INVALID)
	assert_true(run.move(GUEST, 220))
	assert_eq(run.party.step_movement(GUEST, 1000, 1.0).x, 220.0)
	assert_true(run.party.close_tick(1))
	assert_true(presence.settle(CombatInstant.at_tick(1)))
	assert_eq(presence.recipients(), [GUEST, HOST])
	assert_eq(progression.settle_blessing(store, presence, blessing, 1).status, Commit.MISSING)
	assert_false(progression.has_blessing(GUEST, blessing))
	assert_true(store.frontier(String(run.setup.run_id)).is_empty())
	store.persist = true
	var saved := progression.settle_blessing(store, presence, blessing, 1)
	assert_eq(saved.status, Commit.COMMITTED)
	assert_true(saved.balances.is_empty())
	assert_true(store.pending_grants().is_empty())
	assert_true(progression.has_blessing(HOST, blessing))
	assert_true(progression.has_blessing(GUEST, blessing))
	assert_false(progression.has_blessing(ALLY, blessing))
	assert_false(progression.has_blessing(REMOTE, blessing))
	assert_eq(progression.settle_blessing(store, presence, &"substitution", 1).status, Commit.CONFLICT)
	assert_true(store.close())
	assert_eq(store.open("host", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var frontier := store.frontier(String(run.setup.run_id))
	assert_eq(frontier.operation, saved.id)
	var resumed := PartyProgression.reopen(run.setup, catalog, frontier)
	assert_eq(resumed.frontier(1).image, frontier.image)
	assert_true(resumed.has_blessing(GUEST, blessing))
	assert_false(resumed.has_blessing(REMOTE, blessing))
	var repeated := resumed.settle_blessing(store, presence, blessing, 2)
	assert_eq(repeated.status, Commit.DUPLICATE)
	assert_eq(repeated.generation, saved.generation)
	run.setup.run_id = &"next-run"
	var next := PartyProgression.begin(run.setup, preparations)
	assert_false(next.has_blessing(HOST, blessing))
	assert_eq(next.settle_blessing(store, presence, blessing, 1).status, Commit.INVALID)
	assert_null(PartyProgression.reopen(run.setup, catalog, frontier))
	assert_true(store.close())


func test_terminal_result_waits_for_ordinary_currency_flush_before_publication() -> void:
	if not OS.has_feature("windows"):
		return
	var signer := Crypto.new().generate_rsa(2048)
	for outcome: CombatKernel.Terminal in [CombatKernel.Terminal.DEFEAT, CombatKernel.Terminal.VICTORY]:
		var run := Scenario.new([HOST])
		var scratch := DirAccess.create_temp("agip-terminal-currency")
		var store := UnconfirmedStore.new()
		assert_eq(store.open("host", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
		var paired := ProfileGrant.Binding.new()
		paired.run = String(run.setup.run_id)
		paired.rules = String(run.setup.rules_revision)
		paired.catalog = String(run.setup.catalog_revision)
		paired.recipient = "host"
		paired.issuer = signer
		paired.recipient_key = signer
		var earnings := OrdinaryCurrency.begin(store, paired, signer, "currency/permanent")
		var authority := RunAuthority.new()
		assert_true(authority.start(run.setup, run.setup.authority_id))
		assert_true(authority.attach_ordinary_currency(earnings))
		assert_true(run.party.attach_currency_authority(authority))
		assert_eq(earnings.accrue("ordinary-enemy/9", Quantity.from_count(7)), OrdinaryCurrency.Eligibility.QUEUED)
		if outcome == CombatKernel.Terminal.VICTORY:
			assert_true(run.kernel.configure_terminal(ENEMY, [HOST]))
			assert_not_null(run.hit(HOST, ENEMY, 1, 100))
		else:
			assert_not_null(run.hit(ENEMY, HOST, 1, 100))
		assert_true(run.party.settlement_pending)
		assert_eq(run.party.terminal, CombatKernel.Terminal.ACTIVE)
		assert_false(run.party.close_tick(1))
		assert_false(run.party.close_tick(2))
		assert_eq(earnings.pending_amount().native_at_scale(0), 7)
		assert_eq(store.balance("currency/permanent").native_at_scale(0), 0)
		store.persist = true
		assert_true(run.party.close_tick(1))
		assert_eq(run.party.terminal, outcome)
		assert_false(run.party.settlement_pending)
		assert_false(run.party.close_tick(1))
		assert_true(store.close())
		assert_eq(store.open("host", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
		assert_eq(store.balance("currency/permanent").native_at_scale(0), 7)
		assert_eq(store.checkpoint()["generation"], 1)
		assert_true(store.close())


func test_creator_victory_waits_for_one_durable_roster_payout_and_reconciles_an_absent_guest() -> void:
	if not OS.has_feature("windows"):
		return
	var run := Scenario.new([HOST, GUEST])
	var scratch := DirAccess.create_temp("agip-creator-victory")
	var store := TerminalStore.new()
	var guest := ProfileStore.new()
	assert_eq(store.open("host", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("guest", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var signer := Crypto.new().generate_rsa(2048)
	var recipient := Crypto.new().generate_rsa(2048)
	var paired := ProfileGrant.Binding.new()
	paired.run = String(run.setup.run_id)
	paired.rules = String(run.setup.rules_revision)
	paired.catalog = String(run.setup.catalog_revision)
	paired.recipient = "guest"
	paired.issuer = signer
	paired.recipient_key = recipient
	assert_eq(ProfileGrantSettlement.retain_original_binding(store, paired, signer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(guest, paired, recipient).status, Commit.COMMITTED)
	var guest_earnings := OrdinaryCurrency.begin(store, paired, signer, ProfileShop.COMMON)
	var local := ProfileGrant.Binding.restore(paired.record())
	local.recipient = "host"
	local.recipient_key = signer
	var host_earnings := OrdinaryCurrency.begin(store, local, signer, ProfileShop.COMMON)
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {HOST: host_earnings, GUEST: guest_earnings}
	var authority := RunAuthority.new()
	assert_true(authority.start(run.setup, run.setup.authority_id))
	assert_true(authority.attach_ordinary_currency(host_earnings))
	assert_true(authority.attach_ordinary_currency(guest_earnings))
	assert_true(authority.begin_ordinary_session(store))
	assert_true(run.party.attach_currency_authority(authority))
	var payout := RunVictoryPayout.prepare(store, run.setup.identity(), HOST, accounts,
		Quantity.from_count(70), Quantity.from_count(5), ProfileShop.COMMON, Quantity.from_count(100))
	assert_not_null(payout)
	assert_false(run.party.configure_creator_victory(ENEMY, payout), "An ordinary enemy cannot arm final victory.")
	assert_not_null(run.hit(ENEMY, GUEST, 1, 100))
	assert_true(run.party.close_tick(1))
	assert_true(run.party.set_guest_connected(GUEST, false, 2))
	var arena := RealmGeometry.new(RunSetup.FINAL_REALM)
	var arrivals: Dictionary[StringName, RealmSweep.Point] = {HOST: RealmSweep.Point.new(0, 0),
		GUEST: RealmSweep.Point.new(10, 0)}
	assert_true(run.party.enter_gateway(run.party.stage_gateway(HOST, 1, arena, arrivals), 2))
	authority._epoch = 2 # The isolated party test mirrors the authority's gateway publication.
	run.realms[RunSetup.FINAL_REALM] = arena
	run.add_actor(CREATOR, RunSetup.FINAL_REALM, CombatOrigin.Provenance.SPAWN, 100)
	assert_true(run.party.configure_creator_victory(CREATOR, payout))
	assert_false(run.party.configure_creator_victory(CREATOR, payout))
	assert_eq(host_earnings.accrue("fixture-ordinary", Quantity.from_count(7)), OrdinaryCurrency.Eligibility.QUEUED)
	for pair: Array in [[HOST, CREATOR], [CREATOR, HOST]]:
		var attack := run.kernel.commit(run.action(pair[0], 2, 100))
		assert_eq(run.admit(attack, pair[1], 2, true), CombatRootQueue.Result.ACCEPTED)
		assert_true(run.kernel.finish_delivery(attack))
	assert_eq(run.resolve(2).terminal, CombatKernel.Terminal.VICTORY)
	assert_false(run.view(HOST, 2).alive)
	assert_false(run.view(GUEST, 2).connected)
	store.block_victory = true
	assert_false(run.party.close_tick(2))
	assert_eq(run.party.closed_tick, 1)
	assert_eq(run.party.terminal, CombatKernel.Terminal.ACTIVE)
	assert_false(authority.settle_orderly_quit())
	assert_false(authority.settle_terminal_currency())
	assert_false(authority.can_open_earning_group())
	assert_eq(store.balance(ProfileShop.COMMON).native_at_scale(0), 7)
	assert_eq(store.balance(ProfileShop.RARE).native_at_scale(0), 0)
	assert_true(store.pending_grants().is_empty())
	assert_eq(store.lookup(RunVictoryPayout.receipt_id(paired.run)).status, Commit.MISSING)
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE)
	store.block_victory = false
	store.lose_victory_response = true
	assert_true(run.party.close_tick(2))
	assert_eq(run.party.terminal, CombatKernel.Terminal.VICTORY)
	assert_false(run.party.close_tick(3))
	assert_true(store.close())
	assert_true(guest.close())
	assert_eq(store.open("host", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("guest", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var frontier := store.verified_frontier(paired.run)
	assert_eq(frontier.get("operation"), RunVictoryPayout.receipt_id(paired.run))
	assert_eq([frontier.get("epoch"), frontier.get("tick")], [2, 2])
	assert_eq(store.balance(ProfileShop.COMMON).native_at_scale(0), 177)
	assert_eq(store.balance(ProfileShop.RARE).native_at_scale(0), 5)
	assert_eq(ProfileOrdinarySession.reopen_status(store), ProfileOrdinarySession.ReopenStatus.CLEAR)
	var pending := store.pending_grants()
	assert_eq(pending.size(), 2)
	for row: Dictionary in pending:
		var grant := ProfileGrant.open_authorization(row.body, paired)
		assert_eq(grant.occurrence, RunVictoryPayout.receipt_id(paired.run))
		var applied := ProfileGrantSettlement.apply(guest, paired, recipient, row.body)
		assert_eq(applied.receipt.status, Commit.COMMITTED)
		var replay := ProfileGrantSettlement.apply(guest, paired, recipient, row.body)
		assert_eq(replay.receipt.status, Commit.DUPLICATE)
		assert_eq(replay.receipt.generation, applied.receipt.generation)
		assert_eq(ProfileGrantSettlement.acknowledge(store, paired, replay.acknowledgement).status, Commit.COMMITTED)
	assert_true(store.pending_grants().is_empty())
	assert_eq(guest.balance(ProfileShop.COMMON).native_at_scale(0), 170)
	assert_eq(guest.balance(ProfileShop.RARE).native_at_scale(0), 5)
	assert_true(store.close())
	assert_true(guest.close())


func test_connected_spectator_retains_personal_reward_and_can_follow_a_living_teammate() -> void:
	var run := Scenario.new([HOST, GUEST, REMOTE])
	var bundle: CatalogBundle = load("res://src/catalog/starter_roster.tres")
	var catalog := bundle.compile()
	run.setup.catalog_revision = catalog.revision
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var prep := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	var progression := PartyProgression.begin(run.setup, {HOST: prep, GUEST: prep, REMOTE: prep})
	assert_not_null(run.hit(ENEMY, GUEST, 1, 100))
	assert_true(run.party.close_tick(1))
	assert_false(run.party.can_control(GUEST))
	assert_true(run.party.can_choose_reward(GUEST))
	var corpse := RecipientView.Scope.new()
	corpse.seat = GUEST
	corpse.realm = run.view(GUEST, 1).realm
	var other := RecipientView.Scope.new()
	other.seat = REMOTE
	other.realm = run.view(REMOTE, 1).realm
	var follow := RecipientView.spectator_scope(corpse, REMOTE, {REMOTE: other}, run.party.status_ids())
	assert_eq(follow.seat, GUEST)
	assert_eq(follow.realm, SECOND)
	var unrelated := RecipientView.spectator_scope(corpse, &"unknown", {REMOTE: other}, run.party.status_ids())
	assert_eq(unrelated.realm, FIRST)
	assert_eq(progression.grant_xp(&"ordinary", Quantity.from_count(100), 1), PartyProgression.Award.APPLIED)
	var offer := progression.offer(GUEST, 1)
	assert_eq(progression.select(GUEST, 1, offer.options.keys()[0]), RunRewardQueue.Selection.APPLIED)
	assert_not_null(progression.offer(HOST, 1))
	assert_not_null(progression.offer(REMOTE, 1))
	assert_false(run.party.can_control(GUEST))
	assert_true(run.party.set_guest_connected(GUEST, false, 2))
	assert_false(run.party.can_choose_reward(GUEST))
	assert_true(run.party.can_choose_reward(HOST))


func test_personal_kill_assist_and_local_entitlement_use_different_facts() -> void:
	var run := Scenario.new([HOST, GUEST, ALLY, REMOTE])
	var credit := RunCombatCredit.new(run.party)
	var local := RunEncounterPresence.start(run.party, &"local", FIRST, RealmSweep.Point.new(0, 0),
		0.0, CombatInstant.at_tick(0))
	var first := run.hit(GUEST, ENEMY, 1, 1)
	assert_true(credit.observe_hit(first.hits[0], first.due, 2))
	assert_true(credit.observe_hit(first.hits[0], first.due, 2))
	assert_true(run.party.close_tick(1))
	var short_lived := run.hit(ALLY, ENEMY, 2, 1)
	assert_true(credit.observe_hit(short_lived.hits[0], short_lived.due, 0))
	assert_true(run.party.close_tick(2))
	var last := run.hit(HOST, ENEMY, 3, 100)
	assert_true(credit.observe_hit(last.hits[0], last.due, 10))
	var kill := credit.settle(last.eliminations[0], last.due)
	assert_eq(kill.killer, HOST)
	assert_eq(kill.assists, [GUEST])
	assert_null(credit.settle(last.eliminations[0], last.due))
	assert_false(credit.observe_hit(first.hits[0], first.due, 2))
	assert_true(run.party.close_tick(3))
	assert_true(local.settle(CombatInstant.at_tick(3)))
	assert_eq(local.recipients(), [ALLY, GUEST, HOST])
