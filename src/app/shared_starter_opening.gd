class_name SharedStarterOpening
extends RefCounted
## An assembled private game remains unopened until its original host confirms the activity.

const HOST := &"host"
const GUEST := &"guest"
const RECIPE := &"shared_starter"
const RECIPE_VERSION := 1
const REGION := WorldTopology.OVERWORLD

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
	var version := SoloStarterRun.OPENING_VERSION if discoveries != null else SoloStarterRun.WILDBORN_FULL_VERSION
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
	if discoveries != null and not encounter.bind_shared_discoveries(discoveries):
		return null
	var opening := SharedStarterOpening.new()
	opening._encounter = encounter
	opening._profile = profile
	opening._connection_current = connection_current
	return opening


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
