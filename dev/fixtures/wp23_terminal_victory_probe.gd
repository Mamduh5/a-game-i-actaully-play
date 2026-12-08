extends Node
## Native crash and cold readback of a controlled final-arena victory.

const ROSTER := preload("res://src/catalog/starter_roster.tres")
const Trial := preload("res://dev/fixtures/wp23_shared_discovery_trial.gd")
const HOST := &"host"
const GUEST := &"guest"
const CREATOR := &"fixture/creator"
const REALM := WorldTopology.OVERWORLD
const RUN := &"terminal-victory-native"
const Commit := ProfileStore.CommitResult

class BoundaryStore extends ProfileStore:
	var boundary: String
	var signal_path: String
	var _terminal_write: bool

	func commit(mutation: ProfileMutation) -> ProfileStore.Receipt:
		_terminal_write = mutation != null and mutation.id == RunVictoryPayout.receipt_id(String(RUN))
		return super.commit(mutation)

	func _commit_io() -> bool:
		if _terminal_write and boundary == "before":
			_wait_for_termination()
		var committed := super._commit_io()
		if committed and _terminal_write and boundary == "after":
			_wait_for_termination()
		return committed

	func _wait_for_termination() -> void:
		var marker := FileAccess.open(signal_path, FileAccess.WRITE)
		if marker != null and marker.store_8(1):
			marker.close()
			OS.delay_msec(15000)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in [
		"before", "after", "clean", "defeat", "combined-before", "combined-after", "combined-clean", "read",
	]:
		get_tree().quit(2)
		return
	var profile := BoundaryStore.new()
	if profile.open("alice", args[1]) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(3)
		return
	var passed := _read(profile) if args[0] == "read" else _play(profile, args[0], args[2])
	get_tree().quit(0 if passed and profile.close() else 4)


func _play(profile: BoundaryStore, mode: String, marker: String) -> bool:
	var setup := RunSetup.new()
	setup.run_id = RUN
	setup.role = RunSetup.Role.HOST
	setup.epoch = 1
	setup.seed = 3207
	setup.rules_revision = SoloStarterRun.RULES
	setup.authority_id = HOST
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: REALM, GUEST: REALM}
	var catalog := ROSTER.compile()
	setup.catalog_revision = catalog.revision
	var preparation := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], Trial.prepared_candidates(), {})
	var floor := WorldExploration.create(WorldTopology.generate(setup.seed), [HOST, GUEST])
	var gate := floor.module_center(WorldTopology.GATEWAY)
	var progression := PartyProgression.begin(setup, {HOST: preparation, GUEST: preparation})
	var combined := mode.begins_with("combined-")
	if combined and not Trial._learn_lance(progression.reward_queue(HOST)):
		return false
	var version := SoloStarterRun.WILDBORN_DISCOVERY_VERSION
	var builds: Dictionary[StringName, StarterEncounter.Build] = {
		HOST: SharedStarterOpening._build(preparation, progression.reward_queue(HOST), gate, 0, version),
		GUEST: SharedStarterOpening._build(preparation, progression.reward_queue(GUEST), gate, -38, version),
	}
	var encounter := StarterEncounter.assemble(setup, HOST, floor, builds, progression)
	var arena := SoloStarterRun._preparation_floor()
	var arrivals: Dictionary[StringName, RealmSweep.Point] = {
		HOST: RealmSweep.Point.new(128, 128), GUEST: RealmSweep.Point.new(128, 90),
	}
	var accounts := _accounts(profile, setup)
	var discoveries := SharedStarterDiscoveries.create(profile, accounts[HOST]._signer, catalog,
		profile.grant_binding(String(RUN), "alice"), profile.grant_binding(String(RUN), "bob"))
	if (encounter == null or not encounter.configure_normal_gateway(arena, arrivals)
			or not encounter.bind_enemy_currency(accounts)
			or not encounter.require_shared_opening(var_to_bytes([&"controlled-final-arena", 1]))
			or not encounter.bind_shared_discoveries(discoveries)
			or not encounter.begin_ordinary_session(profile)):
		print("fixture could not open the controlled run")
		return false
	if not floor.geometry().commit_circle_pose(HOST, 0, gate):
		print("fixture could not place the gateway entrant")
		return false
	var tick := RunParty.COLLAPSE_TICK
	# Fast-forward this empty control world to the real eligible gateway input.
	if not _stage_collapse(encounter, tick - 1):
		return false
	var command := PlayerCommand.new(PlayerCommand.INTERACT, gate.x, gate.y)
	var intent := RunIntent.new(RUN, 1, REALM, HOST, tick, 1, command.action, command)
	if (encounter.submit(HOST, intent) != RunAuthority.Admission.QUEUED or not encounter.close_tick()
			or encounter.view_for(HOST).realm != RunSetup.FINAL_REALM):
		print("fixture gateway failed ", JSON.stringify(encounter.closed_result()))
		return false
	for step: int in RunAuthority.ARENA_PREPARATION_TICKS:
		if not encounter.close_tick() or not encounter.fault().is_empty():
			print("fixture preparation failed at ", step, " ", encounter.fault())
			return false
	tick = encounter.next_tick()
	if not encounter._party.set_guest_connected(GUEST, false, tick):
		print("fixture could not disconnect the initialized guest")
		return false
	if (not _spawn(encounter, arena, CREATOR, 155, 5)
			or not encounter.configure_creator_victory(CREATOR, profile, Quantity.from_count(70),
				Quantity.from_count(5), ProfileShop.COMMON, Quantity.from_count(100))
			or accounts[HOST].accrue("fixture-ordinary", Quantity.from_count(7)) != OrdinaryCurrency.Eligibility.QUEUED):
		print("fixture could not arm the Creator and ordinary earning")
		return false
	if combined:
		if (not _spawn(encounter, arena, &"fixture/first", 134, 2)
				or not _spawn(encounter, arena, &"fixture/second", 140, 2)):
			return false
		encounter._enemies.assign([&"fixture/first", &"fixture/second"])
		# The spear launches at the opening boundary. Both swept contacts are
		# inside the following closed tick, ahead of the last lethal exchanges.
		if not encounter.close_tick() or not encounter.fault().is_empty():
			return false
		tick = encounter.next_tick()
	var strikes: Array = [[CREATOR, HOST], [CREATOR, GUEST]] if mode == "defeat" else [[CREATOR, HOST], [HOST, CREATOR]]
	for pair: Array in strikes:
		if not _strike(encounter._kernel, arena, pair[0], pair[1], tick):
			print("fixture strike failed ", pair)
			return false
	profile.boundary = mode.trim_prefix("combined-")
	profile.signal_path = marker
	if not encounter.close_tick():
		print("fixture terminal tick failed ", encounter.fault(), " ", profile.diagnostic())
		return false
	var view := encounter.view_for(HOST)
	if view == null:
		return false
	var result := "defeat" if view.terminal == CombatKernel.Terminal.DEFEAT else "victory"
	print("WP23_NATIVE_TERMINAL ", JSON.stringify({"result": result, "epoch": view.epoch, "tick": view.tick}))
	return view.terminal != CombatKernel.Terminal.ACTIVE and result == ("defeat" if mode == "defeat" else "victory")


static func _spawn(encounter: StarterEncounter, arena: RealmGeometry, id: StringName, x: float, radius: float) -> bool:
	var actor := CombatantState.new()
	actor.id = id
	actor.owner = id
	actor.realm = RunSetup.FINAL_REALM
	actor.provenance = CombatOrigin.Provenance.SPAWN
	actor.life = 1
	actor.max_hp = Quantity.from_count(100)
	actor.hp = QuantityLayerLedger.Pool.new(actor.max_hp, QuantityErrorBounds.new())
	return (encounter._kernel.add_actor(actor)
		and arena.add_circle(id, 0, RealmSweep.Point.new(x, 128), radius, WorldActivity.ACTORS))


static func _stage_collapse(encounter: StarterEncounter, tick: int) -> bool:
	if (encounter._kernel.pending_count() != 0
			or encounter._kernel.advance_survival(CombatInstant.at_tick(tick)).result != CombatKernel.Result.CLOSED):
		return false
	encounter._closed_tick = tick
	encounter._party._tick = tick
	encounter._activity._tick = tick
	for seat: StarterEncounter.Seat in encounter._seats.values():
		seat.combat._last_tick = tick
		seat.orbit._last_tick = tick
		seat.familiar._last_tick = tick
		seat.mines._last_tick = tick
		seat.lance._last_tick = tick
		seat.shard._last_tick = tick
		seat.tether._last_tick = tick
	return true


func _accounts(profile: ProfileStore, setup: RunSetup) -> Dictionary[StringName, OrdinaryCurrency]:
	var issuer := Crypto.new().generate_rsa(2048)
	var guest := Crypto.new().generate_rsa(2048)
	var binding := ProfileGrant.Binding.new()
	binding.run = String(RUN)
	binding.rules = String(setup.rules_revision)
	binding.catalog = String(setup.catalog_revision)
	binding.recipient = "bob"
	binding.issuer = issuer
	binding.recipient_key = guest
	if ProfileGrantSettlement.retain_original_binding(profile, binding, issuer).status != Commit.COMMITTED:
		return {}
	var remote := OrdinaryCurrency.begin(profile, binding, issuer, ProfileShop.COMMON)
	binding.recipient = "alice"
	binding.recipient_key = issuer
	if ProfileGrantSettlement.retain_original_binding(profile, binding, issuer).status != Commit.COMMITTED:
		return {}
	return {HOST: OrdinaryCurrency.begin(profile, binding, issuer, ProfileShop.COMMON), GUEST: remote}


static func _strike(kernel: CombatKernel, arena: RealmGeometry, source: StringName, target: StringName, tick: int) -> bool:
	var delivery := CombatAction.new()
	var actor := kernel.actor_snapshot(source)
	delivery.source = source
	delivery.source_life = actor.life
	delivery.family = &"fixture/terminal-strike"
	delivery.origin = CombatOrigin.new()
	delivery.origin.owner = actor.owner
	delivery.origin.provenance = actor.provenance
	delivery.origin.source_slot = 200
	# The Creator has two independent roots in the defeat control.
	delivery.origin.activation = 2 if target == GUEST else 1
	delivery.origin.committed_at = CombatInstant.at_tick(tick)
	var damage := CombatAction.Component.new()
	damage.base = Quantity.from_count(1000)
	delivery.components = [damage]
	var held := kernel.commit(delivery)
	var at := arena.circle_center(target, 0)
	var contact := arena.certify_circle_snapshot(arena.realm_id, at, 0, WorldActivity.ACTORS | StarterEncounter.PLAYER_BODY)
	for hit: RealmGeometry.Contact in contact.contacts:
		if hit.entity == target:
			return (kernel.admit_contact(held, 1, arena.realm_id, tick, hit, 1, true) == CombatRootQueue.Result.ACCEPTED
				and kernel.finish_delivery(held))
	return false


func _read(profile: ProfileStore) -> bool:
	var saved := profile.verified_frontier(String(RUN))
	var decision := profile.lookup(RunVictoryPayout.receipt_id(String(RUN)))
	var paired := profile.grant_binding(String(RUN), "bob")
	var pending := {}
	var signed_context := false
	for row: Dictionary in profile.pending_grants():
		var grant := ProfileGrant.open_authorization(row.body, paired)
		if grant == null or grant.occurrence != decision.id or pending.has(grant.award):
			return false
		if grant.kind == ProfileGrant.Kind.VICTORY_CONTEXT:
			signed_context = true
		else:
			pending[grant.award] = grant.amount.native_at_scale(0)
	var host_context := RunVictoryPayout.shared_victory_context(profile, String(RUN))
	var victory := decision.status == Commit.COMMITTED
	if victory != signed_context or victory == host_context.is_empty():
		return false
	var facts := {
		"receipt": decision.status == Commit.COMMITTED, "operation_matches": decision.id == saved.get("operation"),
		"epoch": saved.get("epoch", -1), "tick": saved.get("tick", -1), "pending": pending,
		"common": profile.balance(ProfileShop.COMMON).native_at_scale(0), "rare": profile.balance(ProfileShop.RARE).native_at_scale(0),
		"exposure": ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE,
	}
	var found := profile.lookup_claim("discovery/" + String(PiercingMastery.DISCOVERY))
	if found.status == Commit.COMMITTED:
		facts["discovery_matches"] = decision.id == found.id and decision.generation == found.generation
	print("WP23_NATIVE_TERMINAL_COLD ", JSON.stringify(facts))
	print("WP21_SHARED_VICTORY_STORAGE ", JSON.stringify({"host_context": host_context,
		"signed_guest_context": signed_context}))
	return not saved.is_empty()
