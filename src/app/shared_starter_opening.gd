class_name SharedStarterOpening
extends RefCounted
## An assembled private game remains unopened until its original host confirms the activity.

const HOST := &"host"
const GUEST := &"guest"
const RECIPE := &"shared_starter"
const RECIPE_VERSION := 1
const REGION := WorldTopology.OVERWORLD
const RUN_PREFIX := "coop-"

var _encounter: StarterEncounter
var _profile: ProfileStore
var _connection_current: Callable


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
	var saved := SharedAdmissionSuffix.read_parked(profile, run, generation, epoch, tick)
	var payload := SharedAdmissionSuffix.parked_payload(saved)
	if not payload.has("world"):
		return ""
	if payload.has("reclaim"):
		var binding := profile.grant_binding(String(run), guest)
		var native_run := String(run).trim_prefix(RUN_PREFIX)
		if (binding == null or not String(run).begins_with(RUN_PREFIX) or not ProfileMutation.valid_digest(native_run)
				or not NativeAdmission.matches_parked_guest_verifier(payload["reclaim"], original_host,
					native_run.hex_decode(), generation, PrivateCooperativeEntry.GUEST_SEAT,
					NativeJoinChallenge.key_fingerprint(binding.recipient_key))):
			return ""
	var publications: Array[SharedRecoveryFrame] = []
	if payload.has("publications"):
		publications.assign(payload["publications"])
	if observed != null and not publications.any(observed.matches):
		return ""
	var rewards: Array[SharedRewardWire.Publication] = []
	if payload.has("rewards"):
		rewards.assign(payload["rewards"])
	var detached := rebuild_for_replay(profile, catalog, run, guest, issuer)
	if detached == null or not detached._begin_detached_shared_opening_replay():
		return ""
	publications.reverse()
	rewards.reverse()
	var verify_cut := func(closed_tick: int) -> bool:
		while not publications.is_empty() and publications.back().tick == closed_tick:
			if not detached._matches_replayed_guest_view(publications.pop_back()):
				return false
		while not rewards.is_empty() and rewards.back().tick == closed_tick:
			if not detached._matches_replayed_guest_reward(rewards.pop_back()):
				return false
		return true
	var inputs: PackedByteArray = payload["inputs"]
	if (not SharedAdmissionSuffix.replay(detached, inputs, ProfileMutation.sha256(inputs), tick, verify_cut)
			or not publications.is_empty() or not rewards.is_empty()):
		return ""
	var witness := detached.closed_shared_replay_witness()
	if witness != payload["world"]:
		return ""
	if payload.has("combatants") and payload["combatants"] != detached.closed_shared_combatant_ledgers():
		return ""
	return witness


## Recover admission custody from an unconsumed original cut. Play remains detached.
static func reopen_parked_admission(profile: ProfileStore, catalog: DefinitionCatalog, run: StringName,
		guest: String, original: ProfileLocalIdentity, generation: int, epoch: int, tick: int) -> NativeAdmission:
	if (original == null or not SharedRunInterruption.permits_parked_admission(profile, String(run))
			or not SharedAdmissionSuffix.parked_publication_interval_closed(profile, run, generation, epoch, tick)):
		return null
	var saved := SharedAdmissionSuffix.read_parked(profile, run, generation, epoch, tick)
	var payload := SharedAdmissionSuffix.parked_payload(saved)
	var binding := profile.grant_binding(String(run), guest)
	var host := original.certificate_fingerprint()
	if (not payload.has("reclaim") or binding == null
			or verify_parked_replay(profile, catalog, run, guest, original.signing_key(), generation, epoch, tick,
				null, host).is_empty()):
		return null
	return NativeAdmission.reopen_parked_guest(payload["reclaim"], host, String(run).trim_prefix(RUN_PREFIX).hex_decode(),
		generation, PrivateCooperativeEntry.GUEST_SEAT, binding.recipient_key)


static func _assemble_encounter(setup: RunSetup, host: RunPreparation, guest: RunPreparation,
		accounts: Dictionary[StringName, OrdinaryCurrency], version: int) -> StarterEncounter:
	var seats: Array[StringName] = [HOST, GUEST]
	var floor := WorldExploration.create(WorldTopology.generate(setup.seed), seats)
	var progression := PartyProgression.begin(setup, {HOST: host, GUEST: guest})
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
	return build
