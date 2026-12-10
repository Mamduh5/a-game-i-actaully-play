class_name SharedStarterOpening
extends RefCounted
## An assembled private game remains unopened until its original host confirms the activity.

const HOST := &"host"
const GUEST := &"guest"
const RECIPE := &"shared_starter"
const RECIPE_VERSION := 1
const REGION := WorldTopology.OVERWORLD
const RUN_PREFIX := "coop-"
const RECOVERY_GENERATION_PREFIX := "host-restart-generation/"

class ParkedReplay:
	var authority: StarterEncounter
	var admission_suffix: SharedAdmissionSuffix
	var witness: String

class ColdBaseline:
	var packets: Array[PackedByteArray]
	var frontier: SharedRecoveryFrame
	var movement: StarterRecipientMovement

class ParkedRoom:
	var admission: NativeAdmission
	var pairing: ProfilePeerPairing
	var address: String
	var port: int
	var _profile: ProfileStore
	var _connection: int
	var _run: StringName
	var _generation: int
	var _epoch: int
	var _tick: int
	var _binding: ProfileGrant.Binding
	var _authority: StarterEncounter
	var _admission_suffix: SharedAdmissionSuffix
	var _published: Array[SharedRecoveryFrame]
	var _published_rewards: Array[SharedRewardWire.Publication]
	var _fenced := false
	var _baseline: ColdBaseline
	var _return_window: RunRecoveryWindow
	var _offered_generation: int
	var _generation_connection: int
	var _restored: SharedStarterOpening

	func confirm_reclaim() -> bool:
		# Native admission has verified the original guest's proof before this callback.
		var proof_arrived_at := Time.get_ticks_msec()
		if not _current() or (_return_window != null
				and not _return_window.authenticated_return(proof_arrived_at)):
			return false
		if not _fenced and SharedAdmissionSuffix.parked_publication_interval_closed(_profile, _run,
				_generation, _epoch, _tick):
			var parked := SharedAdmissionSuffix.parked_operation(_run, _generation, _epoch, _tick)
			_fenced = SharedAdmissionSuffix.confirm_republication(_profile, parked, _binding.rules, _binding.catalog)
		return _fenced and _within_window()

	func baseline_for(request: SharedRecoveryFrame) -> ColdBaseline:
		if not matches_request(request):
			return null
		if _baseline != null:
			return _baseline
		if not _authority._allow_parked_projection():
			return null
		var seat := SharedStarterOpening.GUEST
		var scope := StarterRecipientMovement.new(_authority, seat, _published.back().baseline)
		var view := _authority.view_for(seat)
		var sample := scope.sample(view, 1, true)
		if sample == null or sample.baseline == null:
			return null
		var bytes := RecipientView.pack_encounter(view, sample.snapshot, view.realm,
			_authority.party_statuses(), _authority.recipient_exploration(seat))
		var terrain := sample.baseline.envelopes(1)
		var views := ReplicationChunks.split(ReplicationMessage.Kind.VIEW, 1, bytes)
		var frontier := SharedRecoveryFrame.publication(view.epoch, view.tick, sample.snapshot.baseline, bytes)
		if terrain.is_empty() or views.is_empty() or frontier == null or not _within_window():
			return null
		_baseline = ColdBaseline.new()
		_baseline.packets = terrain + views
		_baseline.frontier = frontier
		_baseline.movement = scope
		return _baseline

	func matches_request(frame: SharedRecoveryFrame) -> bool:
		return (_fenced and _current() and _within_window()
			and frame != null and frame.stage == SharedRecoveryFrame.Stage.REQUEST
			and _published.any(frame.matches))

	func matches_ready(frame: SharedRecoveryFrame) -> bool:
		return (_baseline != null and _current() and _within_window()
			and frame != null and frame.stage == SharedRecoveryFrame.Stage.READY
			and _baseline.frontier.matches(frame))

	## Reserve the durable next generation. The transport remains suspended until handoff.
	func confirm_next_generation(socket: NativeSessionHost, command: NativeSessionHost.Command) -> int:
		if (_return_window == null or not _fenced or _generation == Quantity.INT_MAX or socket == null
				or not socket.controls_admission_command(admission, command)
				or command.frame.kind != NativeSessionFrame.Kind.RELIABLE or command.frame.generation != _generation
				or command.seat != PrivateCooperativeEntry.GUEST_SEAT):
			return 0
		var wire := ReplicationMessage.read(command.frame)
		if wire == null or wire.kind != ReplicationMessage.Kind.RUN_RECOVERY:
			return 0
		var ready := SharedRecoveryFrame.read(wire.body, _run)
		if not matches_ready(ready):
			return 0
		var next := _generation + 1
		var operation := SharedStarterOpening.recovery_generation_operation(_run, next)
		var frontier := ProfileMutation.Frontier.new()
		frontier.run = operation
		frontier.epoch = _epoch
		frontier.tick = _tick
		frontier.image = _generation_image(next, ready)
		var mutation := ProfileMutation.new()
		mutation.id = operation
		mutation.rules = _binding.rules
		mutation.catalog = _binding.catalog
		mutation.frontier = frontier
		mutation.claims.append(operation)
		var receipt := _profile.commit_confirmed(mutation)
		return next if (receipt.status in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]
			and _within_window()) else 0

	func offer_next_generation(socket: NativeSessionHost, command: NativeSessionHost.Command, sequence: int) -> bool:
		if _offered_generation != 0:
			return false
		var next := confirm_next_generation(socket, command)
		if next == 0:
			return false
		var offer := _baseline.frontier.packet(SharedRecoveryFrame.Stage.GENERATION, _run)
		if (socket.send(command.connection, NativeSessionFrame.Kind.RELIABLE, sequence, offer) != OK
				or not socket.advance_recovery_generation(admission, command, next)):
			return false
		_offered_generation = next
		_generation_connection = command.connection
		return true

	func matches_generation_ack(socket: NativeSessionHost, command: NativeSessionHost.Command) -> bool:
		if (_offered_generation == 0 or not _current() or not _within_window() or socket == null
				or not socket.controls_admission_command(admission, command)
				or command.connection != _generation_connection or command.seat != PrivateCooperativeEntry.GUEST_SEAT
				or command.frame.generation != _offered_generation or command.frame.kind != NativeSessionFrame.Kind.RELIABLE):
			return false
		var wire := ReplicationMessage.read(command.frame)
		var frame := SharedRecoveryFrame.read(wire.body, _run) if wire != null and wire.kind == ReplicationMessage.Kind.RUN_RECOVERY else null
		return frame != null and frame.stage == SharedRecoveryFrame.Stage.GENERATION and frame.matches(_baseline.frontier)

	func activate_authority(socket: NativeSessionHost, command: NativeSessionHost.Command) -> StarterEncounter:
		if not matches_generation_ack(socket, command):
			return null
		var operation := SharedStarterOpening.recovery_generation_operation(_run, _offered_generation)
		var saved := _profile.verified_frontier(operation)
		var receipt := _profile.lookup_claim(operation)
		if (saved.get("operation") != operation or saved.get("epoch") != _epoch or saved.get("tick") != _tick
				or saved.get("image") != _generation_image(_offered_generation, _baseline.frontier)
				or receipt.status != ProfileStore.CommitResult.COMMITTED or receipt.id != operation
				or not _within_window() or not _authority._activate_detached_shared(_profile)):
			return null
		if not _within_window():
			return null
		_restored = SharedStarterOpening.new()
		_restored._encounter = _authority
		_restored._profile = _profile
		return _authority

	func _generation_image(next: int, frontier: SharedRecoveryFrame) -> PackedByteArray:
		var cut := SharedAdmissionSuffix.parked_operation(_run, _generation, _epoch, _tick)
		return var_to_bytes([1, _run, _generation, next, cut, frontier.publication_key(), _binding.fields()])

	func _within_window() -> bool:
		return _return_window == null or _return_window.check(Time.get_ticks_msec())

	func _current() -> bool:
		return (_profile.open_connection_id() == _connection
			and SharedRunInterruption.permits_parked_admission(_profile, String(_run)))

var _encounter: StarterEncounter
var _profile: ProfileStore
var _connection_current: Callable


static func recovery_generation_operation(run: StringName, generation: int) -> String:
	return RECOVERY_GENERATION_PREFIX + String(run).sha256_text() + "/" + str(generation)


static func assemble(profile: ProfileStore, setup: RunSetup, host: RunPreparation, guest: RunPreparation,
		accounts: Dictionary[StringName, OrdinaryCurrency], connection_current: Callable,
		discoveries: SharedStarterDiscoveries = null) -> SharedStarterOpening:
	if (profile == null or setup == null or setup.role != RunSetup.Role.HOST or setup.authority_id != HOST
			or setup.rules_revision != SoloStarterRun.RULES or setup.epoch != 1
			or setup.initial_realms != {HOST: REGION, GUEST: REGION} or not connection_current.is_valid()
			or not connection_current.call()):
		return null
	var version := SoloStarterRun.OPENING_VERSION if discoveries != null else SoloStarterRun.WILDBORN_FULL_VERSION
	var encounter := _assemble_encounter(setup, host, guest, accounts, version)
	if encounter == null or (discoveries != null and not encounter.bind_shared_discoveries(discoveries)):
		return null
	var opening := SharedStarterOpening.new()
	opening._encounter = encounter
	opening._profile = profile
	opening._connection_current = connection_current
	return opening


## Rebuild the pristine recipe on the original issuer's store for recovery proof.
## The result stays unopened. Live admission still needs a proved recovery frontier.
static func rebuild_for_replay(profile: ProfileStore, catalog: DefinitionCatalog, run_id: StringName,
		guest_profile: String, issuer: CryptoKey) -> StarterEncounter:
	if profile == null or catalog == null or guest_profile == profile.identity():
		return null
	var run := String(run_id)
	var saved := ProfileOrdinarySession.original_opening(profile, run, String(SoloStarterRun.RULES),
		String(catalog.revision), 1)
	if saved.is_empty():
		return null
	var envelope: Variant = bytes_to_var(saved["image"])
	if (not envelope is Array or envelope.size() != 5 or envelope[0] != 1
			or envelope[1] != Engine.get_version_info()["hash"]
			or not envelope[2] is PackedByteArray or not envelope[3] is PackedByteArray):
		return null
	var recipe: Variant = bytes_to_var(envelope[2])
	if (not recipe is Array or recipe.size() != 3 or recipe[0] != RECIPE or recipe[1] != RECIPE_VERSION
			or not recipe[2] is int or recipe[2] < SoloStarterRun.WILDBORN_FULL_VERSION
			or recipe[2] > SoloStarterRun.OPENING_VERSION):
		return null
	var prepared: Variant = bytes_to_var(envelope[3])
	if (not prepared is Dictionary or not prepared.get("identity") is Dictionary
			or not prepared["identity"].get("seed") is int or not prepared.get("preparation") is Dictionary):
		return null
	var host := RunPreparation.reopen(catalog, prepared["preparation"].get(HOST))
	var guest := RunPreparation.reopen(catalog, prepared["preparation"].get(GUEST))
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = run_id
	setup.authority_id = HOST
	setup.epoch = 1
	setup.seed = prepared["identity"]["seed"]
	setup.rules_revision = SoloStarterRun.RULES
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: REGION, GUEST: REGION}
	var local := profile.grant_binding(run, profile.identity())
	var remote := profile.grant_binding(run, guest_profile)
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {
		HOST: OrdinaryCurrency.begin(profile, local, issuer, StarterEncounter.COMMON_CURRENCY),
		GUEST: OrdinaryCurrency.begin(profile, remote, issuer, StarterEncounter.COMMON_CURRENCY),
	}
	var version: int = recipe[2]
	var encounter := _assemble_encounter(setup, host, guest, accounts, version)
	# The canonical envelope covers the original recipients and prepared queues.
	if encounter == null or not encounter.matches_shared_opening(saved["image"]):
		return null
	if version >= SoloStarterRun.WILDBORN_DISCOVERY_VERSION:
		var discoveries := SharedStarterDiscoveries.create(profile, issuer, catalog, local, remote)
		if discoveries == null or not encounter.bind_shared_discoveries(discoveries):
			return null
	return encounter


## Verify an opening-to-park cut. The reconstructed encounter stays detached.
static func verify_parked_replay(profile: ProfileStore, catalog: DefinitionCatalog, run: StringName,
		guest: String, issuer: CryptoKey, generation: int, epoch: int, tick: int,
		observed: SharedRecoveryFrame = null, original_host: PackedByteArray = PackedByteArray()) -> String:
	var replayed := _verify_parked_replay(profile, catalog, run, guest, issuer, generation, epoch, tick, observed, original_host)
	return replayed.witness if replayed != null else ""


static func _verify_parked_replay(profile: ProfileStore, catalog: DefinitionCatalog, run: StringName,
		guest: String, issuer: CryptoKey, generation: int, epoch: int, tick: int,
		observed: SharedRecoveryFrame, original_host: PackedByteArray,
		return_window: RunRecoveryWindow = null) -> ParkedReplay:
	var saved := SharedAdmissionSuffix.read_parked(profile, run, generation, epoch, tick)
	var payload := SharedAdmissionSuffix.parked_payload(saved)
	if not payload.has("world"):
		return null
	if payload.has("reclaim"):
		var binding := profile.grant_binding(String(run), guest)
		var native_run := String(run).trim_prefix(RUN_PREFIX)
		if (binding == null or not String(run).begins_with(RUN_PREFIX) or not ProfileMutation.valid_digest(native_run)
				or not NativeAdmission.matches_parked_guest_verifier(payload["reclaim"], original_host,
					native_run.hex_decode(), generation, PrivateCooperativeEntry.GUEST_SEAT,
					NativeJoinChallenge.key_fingerprint(binding.recipient_key))):
			return null
	var publications: Array[SharedRecoveryFrame] = []
	if payload.has("publications"):
		publications.assign(payload["publications"])
	if observed != null and not publications.any(observed.matches):
		return null
	var rewards: Array[SharedRewardWire.Publication] = []
	if payload.has("rewards"):
		rewards.assign(payload["rewards"])
	var detached := rebuild_for_replay(profile, catalog, run, guest, issuer)
	if detached == null or not detached._begin_detached_shared_opening_replay():
		return null
	publications.reverse()
	rewards.reverse()
	var verify_cut := func(closed_tick: int) -> bool:
		if return_window != null and not return_window.check(Time.get_ticks_msec()):
			return false
		while not publications.is_empty() and publications.back().tick == closed_tick:
			if not detached._matches_replayed_guest_view(publications.pop_back()):
				return false
		while not rewards.is_empty() and rewards.back().tick == closed_tick:
			if not detached._matches_replayed_guest_reward(rewards.pop_back()):
				return false
		return true
	var inputs: PackedByteArray = payload["inputs"]
	var continuation := SharedAdmissionSuffix.begin(detached)
	if (continuation == null
			or not SharedAdmissionSuffix.replay(detached, inputs, ProfileMutation.sha256(inputs), tick, verify_cut, continuation)
			or not publications.is_empty() or not rewards.is_empty()):
		return null
	var witness := detached.closed_shared_replay_witness()
	if witness != payload["world"]:
		return null
	if payload.has("combatants") and payload["combatants"] != detached.closed_shared_combatant_ledgers():
		return null
	var replayed := ParkedReplay.new()
	replayed.authority = detached
	replayed.admission_suffix = continuation
	replayed.witness = witness
	return replayed


## Recover admission custody from an unconsumed original cut. Play remains detached.
static func reopen_parked_admission(profile: ProfileStore, catalog: DefinitionCatalog, run: StringName,
		guest: String, original: ProfileLocalIdentity, generation: int, epoch: int, tick: int,
		clock: RecoveryElapsedClock = null) -> NativeAdmission:
	var room := prepare_parked_room(profile, catalog, run, guest, original, generation, epoch, tick, clock)
	return room.admission if room != null else null


static func prepare_original_room(profile: ProfileStore, catalog: DefinitionCatalog, original: ProfileLocalIdentity,
		cut: Dictionary, clock: RecoveryElapsedClock) -> ParkedRoom:
	if cut.is_empty() or clock == null:
		return null
	var run: StringName = cut["run"]
	var generation: int = cut["generation"]
	var epoch: int = cut["epoch"]
	var tick: int = cut["tick"]
	var saved := SharedAdmissionSuffix.read_parked(profile, run, generation, epoch, tick)
	var payload := SharedAdmissionSuffix.parked_payload(saved)
	if not payload.has("return_deadline") or not payload.has("endpoint"):
		return null
	var retained := NativeAdmission.read_parked_guest_verifier(payload["reclaim"])
	if retained.is_empty():
		return null
	var signer: PackedByteArray = retained[6]
	var pair := ProfilePeerPairing.reopen_original_peer(profile, original, String(run), signer.hex_encode())
	if pair == null:
		return null
	var room := prepare_parked_room(profile, catalog, run, pair.peer_profile, original, generation, epoch, tick, clock)
	if room == null:
		return null
	room.pairing = pair
	room.address = payload["endpoint"][0]
	room.port = payload["endpoint"][1]
	return room


static func prepare_parked_room(profile: ProfileStore, catalog: DefinitionCatalog, run: StringName,
		guest: String, original: ProfileLocalIdentity, generation: int, epoch: int, tick: int,
		clock: RecoveryElapsedClock = null) -> ParkedRoom:
	if (original == null or not SharedRunInterruption.permits_parked_admission(profile, String(run))
			or not SharedAdmissionSuffix.parked_publication_interval_closed(profile, run, generation, epoch, tick)):
		return null
	var saved := SharedAdmissionSuffix.read_parked(profile, run, generation, epoch, tick)
	var payload := SharedAdmissionSuffix.parked_payload(saved)
	var binding := profile.grant_binding(String(run), guest)
	var host := original.certificate_fingerprint()
	if not payload.has("reclaim") or binding == null:
		return null
	var window: RunRecoveryWindow
	if payload.has("return_deadline"):
		if clock == null:
			return null
		window = clock.reopen_window(payload["return_deadline"], Time.get_ticks_msec())
		if window == null:
			return null
	var replayed := _verify_parked_replay(profile, catalog, run, guest, original.signing_key(), generation, epoch, tick,
		null, host, window)
	if replayed == null or (window != null and not window.check(Time.get_ticks_msec())):
		return null
	var native_run := String(run).trim_prefix(RUN_PREFIX).hex_decode()
	var admission := NativeAdmission.reopen_parked_guest(payload["reclaim"], host, native_run, generation,
		PrivateCooperativeEntry.GUEST_SEAT, binding.recipient_key)
	if admission == null:
		return null
	var room := ParkedRoom.new()
	room.admission = admission
	room._profile = profile
	room._connection = profile.open_connection_id()
	room._run = run
	room._generation = generation
	room._epoch = epoch
	room._tick = tick
	room._binding = binding
	room._authority = replayed.authority
	room._admission_suffix = replayed.admission_suffix
	room._published.assign(payload["publications"])
	room._published_rewards.assign(payload["rewards"])
	room._return_window = window
	return room


static func _assemble_encounter(setup: RunSetup, host: RunPreparation, guest: RunPreparation,
		accounts: Dictionary[StringName, OrdinaryCurrency], version: int) -> StarterEncounter:
	var seats: Array[StringName] = [HOST, GUEST]
	var floor := WorldExploration.create(WorldTopology.generate(setup.seed), seats)
	var progression := PartyProgression.begin(setup, {HOST: host, GUEST: guest}, version)
	if floor == null or progression == null:
		return null
	var center := floor.module_center(WorldTopology.ANCHORS[0])
	var cell := Vector2i(floori(center.x / WorldTopology.MODULE_SIZE), floori(center.y / WorldTopology.MODULE_SIZE))
	var ring_index := WorldTopology.RING.find(cell)
	if ring_index < 0:
		return null
	var direction: Vector2i = WorldTopology.RING[(ring_index + 1) % WorldTopology.RING.size()] - cell
	var builds: Dictionary[StringName, StarterEncounter.Build] = {
		HOST: _build(host, progression.reward_queue(HOST), center, 0.0, version),
		GUEST: _build(guest, progression.reward_queue(GUEST), center, -38.0, version),
	}
	var encounter := StarterEncounter.assemble(setup, HOST, floor, builds, progression)
	var arena := SoloStarterRun._preparation_floor()
	var arrivals: Dictionary[StringName, RealmSweep.Point] = {
		HOST: RealmSweep.Point.new(128, 128), GUEST: RealmSweep.Point.new(128, 90),
	}
	if (encounter == null or arena == null or not encounter.configure_normal_gateway(arena, arrivals)
			or not encounter.bind_enemy_currency(accounts)
			or not SoloStarterRun.populate_starter_world(encounter, floor, center, direction, 3, version)
			or not encounter.require_shared_opening(var_to_bytes([RECIPE, RECIPE_VERSION, version]))):
		return null
	return encounter


## Publish the authority only after the current original room confirms its opening receipt.
func open() -> StarterEncounter:
	if not _connection_current.is_valid() or not _connection_current.call():
		return null
	return _encounter if _encounter.begin_ordinary_session(_profile) else null


func owns_encounter(encounter: StarterEncounter) -> bool:
	return encounter != null and _encounter == encounter


static func _build(preparation: RunPreparation, powers: RunRewardQueue, center: RealmSweep.Point,
		vertical_offset: float, version: int) -> StarterEncounter.Build:
	var build := StarterEncounter.Build.new()
	build.preparation = preparation
	build.powers = powers
	build.start = RealmSweep.Point.new(center.x - 78.0, center.y + vertical_offset)
	build.maximum_hp = Quantity.from_count(100)
	build.transmutation_resonance = SoloStarterRun.opening_has_transmutation_resonance(version)
	build.tether_resonance = version >= SoloStarterRun.TETHER_RESONANCE_VERSION
	return build
