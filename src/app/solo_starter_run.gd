class_name SoloStarterRun
extends Node2D
## Native solo composition. Input and display only see the public tick frontier.

signal end_requested

const SEAT := &"solo"
const REALM := WorldTopology.OVERWORLD
const RULES := &"V42.6/R1"
const DISCOVERY_SETTLEMENT := "solo-discovery-settlement-v1"
# Bump when a new opening changes the reproduced encounter or its rules.
const LEGACY_OPENING_VERSION := 1
const OPENING_SUPPLY_VERSION := 2
const REGIONAL_OBJECTS_VERSION := 3
const RELIQUARY_VERSION := 4
const WILDBORN_BITES_VERSION := 5
const WILDBORN_POUNCES_VERSION := 6
const WILDBORN_MIXED_VERSION := 7
const WILDBORN_QUILLS_VERSION := 8
const WILDBORN_FULL_VERSION := 9
const WILDBORN_DISCOVERY_VERSION := 10
const TRANSMUTATION_RESONANCE_VERSION := 11
const WORLD_SCALING_VERSION := 12
const SCALED_TRANSMUTATION_VERSION := 13
const PRIMEVAL_REINFORCEMENT_VERSION := 14
const FOUNDRY_VENT_VERSION := 15
const CITADEL_COLLAPSE_VERSION := 16
const TETHER_RESONANCE_VERSION := 17
const BLADE_TEMPEST_VERSION := 18
const OPENING_VERSION := BLADE_TEMPEST_VERSION
const PRIMEVAL_REINFORCEMENT := &"primeval_fanglings"
const PRIMEVAL_FIRST_ARRIVAL := 120 * RunParty.LOGICAL_HZ
const DISPLAY_NAMES := preload("res://src/catalog/starter_roster.tres")
const OPENING_ENEMIES: Array[StringName] = [&"starter/first", &"starter/second"]
const FOLLOWUP_ENEMIES: Array[StringName] = [&"starter/followup-front", &"starter/followup-rear"]
const OPENING_SUPPLY := &"starter/supply"
const REGIONAL_OBJECTS := {
	&"ancient_worldtree": [&"wilds_tangled_roots", &"wilds_moss_boulder", &"wilds_spore_pod"],
	&"ancient_foundry": [&"expanse_runic_crystal", &"expanse_archive_storage", &"expanse_overloaded_conduit"],
	&"fallen_citadel": [&"lands_ash_urn", &"lands_iron_sarcophagus", &"lands_bone_barricade"],
}
const REGIONAL_POCKETS: Array[Vector2] = [
	Vector2(-74, -74), Vector2(74, -74), Vector2(74, 78), Vector2(-80, 82),
	Vector2(-91, -44), Vector2(88, -41), Vector2(92, 48), Vector2(-89, 43),
]
const FIRST_ENEMY_XP := 100
const SECOND_ENEMY_XP := 110
const FOLLOWUP_DISTANCE := [278.0, 338.0]
const DIRECTIONS := ["north", "east", "south", "west"]

class CollapseMap extends Node2D:
	const SIZE := Vector2(240, 146)
	const EXPLORED := Color("#415550")
	const CONNECTION := Color("#75887f")
	var _seen: Array[Vector2i] = []
	var _links: Array[RealmSweep.Point] = []
	var _gateway: Vector2
	var _player: Vector2

	func display(gateway: RealmSweep.Point, player: Vector2, seen: Array[Vector2i],
			connections: Array[RealmSweep.Point]) -> void:
		_gateway = Vector2(gateway.x, gateway.y)
		_player = player
		_seen = seen
		_links = connections
		show()
		queue_redraw()

	func _draw() -> void:
		var world := Rect2(_gateway, Vector2.ZERO).expand(_player)
		for point: RealmSweep.Point in _links:
			world = world.expand(Vector2(point.x, point.y))
		var cell_size := float(WorldExploration.EXPLORATION_CELL)
		for cell: Vector2i in _seen:
			var at := Vector2(cell) * cell_size
			world = world.expand(at).expand(at + Vector2.ONE * cell_size)
		world = world.grow(cell_size)
		var factor := minf((SIZE.x - 16.0) / world.size.x, (SIZE.y - 28.0) / world.size.y)
		var offset := SIZE * 0.5 + Vector2(0, 9) - world.get_center() * factor
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#263330"))
		draw_string(ThemeDB.fallback_font, Vector2(10, 19), "Collapse — final gateway", HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			StarterEncounterView.INK)
		for cell: Vector2i in _seen:
			draw_rect(Rect2(Vector2(cell) * cell_size * factor + offset, Vector2.ONE * cell_size * factor), EXPLORED)
		for point: RealmSweep.Point in _links:
			draw_circle(Vector2(point.x, point.y) * factor + offset, 3, CONNECTION, true, -1, true)
		draw_circle(_gateway * factor + offset, 6, StarterEncounterView.POWER, false, 2, true)
		draw_circle(_player * factor + offset, 3, StarterEncounterView.PLAYER, true, -1, true)


var authority: StarterEncounter
var _setup: RunSetup
var _opening_image: PackedByteArray
var _replay_inputs: SoloReplayInputs
var _discovery_commit: ProfileMutation
var _profile_connection: int
var _discovery_wait_since := -1
var _discovery_fault_time: int
var _missing_discovery_proof := false
var _floor: WorldExploration
var _arena: RealmGeometry
var _profile: ProfileStore
var _earnings: OrdinaryCurrency
var _stage: StarterEncounterView
var _router: PlayerInputRouter
var _status: Label
var _run_clock: RunClockDisplay
var _end: Button
var _recipes_button: Button
var _recipes: ProfileCodexPanel
var _reward_button: Button
var _reward_panel: RunProgressionPanel
var _collapse_map: CollapseMap
var _shown_reward: int
var _shown_ordinals: Array[int] = []
var _progression: ProfileProgression
var _catalog: DefinitionCatalog
var _cells: Array[Vector2i] = []
var _sequence: int
var _retry_at: int
var _saved: Quantity
var _finished: bool
var _followup_direction: Vector2i
var _wildborn_direction: Vector2i
var _wildborn_members: Array[StringName] = []
var _active_realm := REALM
var _world_epoch: int


static func assemble(profile: ProfileStore, preparation: RunPreparation) -> SoloStarterRun:
	if profile == null or preparation == null:
		return null
	var nonce := Crypto.new().generate_random_bytes(16)
	if nonce.size() != 16:
		return null
	var setup := _opening_setup(StringName("solo-" + nonce.hex_encode()), nonce.decode_s64(0), preparation.catalog_revision)
	return _assemble_opening(profile, preparation, setup)


## This reconstructs only the starting state for replay. The closed input suffix
## and proof of continued original authority belong to recovery.
static func rebuild_opening(profile: ProfileStore, catalog: DefinitionCatalog, run_id: StringName) -> SoloStarterRun:
	if profile == null or catalog == null or not ProfileMutation.valid_id(String(run_id)):
		return null
	var saved := profile.verified_frontier(String(run_id))
	if saved.get("tick") != 0 or saved.get("epoch") != 1 or not saved.get("operation") is String:
		return null
	var operation: String = saved["operation"]
	var bytes: Variant = saved.get("image")
	if (not ProfileOrdinarySession.is_opening_operation(operation, profile.identity(), String(run_id), String(RULES), String(catalog.revision))
			or not bytes is PackedByteArray or bytes.is_empty() or bytes.size() > ProfileMutation.MAX_BYTES):
		return null
	return _rebuild_saved_opening(profile, catalog, run_id, bytes, false)


static func _rebuild_saved_opening(profile: ProfileStore, catalog: DefinitionCatalog, run_id: StringName,
		bytes: PackedByteArray, detached: bool) -> SoloStarterRun:
	var image: Variant = bytes_to_var(bytes)
	if (not image is Array or image.size() != 8 or not image[0] is int
			or image[0] < LEGACY_OPENING_VERSION or image[0] > OPENING_VERSION
			or image[1] != Engine.get_version_info()["hash"] or image[2] != profile.identity()
			or image[3] != run_id or image[4] != RULES or image[5] != catalog.revision or not image[6] is int):
		return null
	var preparation := RunPreparation.reopen(catalog, image[7])
	if preparation == null:
		return null
	var setup := _opening_setup(run_id, image[6], catalog.revision)
	var version: int = image[0]
	if _encode_opening(profile, setup, preparation, version) != bytes:
		return null
	return _assemble_opening(null if detached else profile, preparation, setup, version)


## A current caller may combine the closed prefix with a durable mutation.
func replay_frontier() -> ProfileMutation.Frontier:
	if authority == null or _opening_image.is_empty():
		return null
	var bytes := _replay_inputs.image(_opening_image, authority)
	if bytes.is_empty():
		return null
	var result := ProfileMutation.Frontier.new()
	result.run = String(_setup.run_id)
	result.epoch = authority.checkpoint().get("world_epoch", _setup.epoch)
	result.tick = authority.next_tick() - 1
	result.image = bytes
	return result


## Check the immutable opening even when the main frontier has advanced.
static func replay_discoveries(profile: ProfileStore, catalog: DefinitionCatalog, run_id: StringName) -> Dictionary:
	if profile == null or catalog == null or not ProfileMutation.valid_id(String(run_id)):
		return {}
	var saved := profile.verified_frontier(String(run_id))
	if saved.is_empty():
		return {}
	var proof := SoloReplayInputs.restore_image(RunVictoryPayout.discovery_image(saved.image), saved.tick)
	if proof.is_empty() or not _matches_committed_opening(profile, catalog, run_id, proof[1]):
		return {}
	var detached := _rebuild_saved_opening(profile, catalog, run_id, proof[1], true)
	if detached == null:
		return {}
	var result := SoloReplayInputs.replay(detached.authority, run_id, SEAT, saved.epoch, saved.tick, proof, catalog)
	detached.free()
	return result


## Read a bounded adjudication from the original solo transaction.
## The immutable request identifies the cut and the claims prove personal settlement.
static func read_discovery_settlement(profile: ProfileStore, catalog: DefinitionCatalog,
		run: StringName, operation: String) -> Dictionary:
	if profile == null or catalog == null or not ProfileMutation.valid_id(String(run)):
		return {}
	var saved := profile.committed_occurrence(profile.lookup(operation))
	if saved.is_empty():
		return {}
	var payload: Variant = bytes_to_var(saved.bytes)
	var cut: Array = saved.frontier
	if (not payload is Array or payload.size() != 6 or payload[0] != DISCOVERY_SETTLEMENT
			or not payload[1] is PackedByteArray or not payload[2] is int or payload[2] <= 0
			or not payload[3] is int or payload[3] <= 0 or payload[3] > RunAuthority.MAX_TICK
			or cut[0] != String(run) or cut[1] != str(payload[2]) or cut[2] != str(payload[3])
			or not payload[4] is String or not ProfileMutation.valid_digest(payload[4])
			or not payload[5] is Array or payload[5].is_empty() or payload[5].size() > ProfileMutation.MAX_ITEMS
			or not _matches_committed_opening(profile, catalog, run, payload[1])):
		return {}
	var epoch: int = payload[2]
	var tick: int = payload[3]
	if (operation != _discovery_operation(String(run), epoch, tick)
			and operation != RunVictoryPayout.receipt_id(String(run))):
		return {}
	var progression := ProfileProgression.open(profile, catalog)
	var claims: Array[String] = []
	for fact: Variant in payload[5]:
		if not fact is Dictionary or fact.get("owner") != SEAT:
			return {}
		if fact.has("recipe") and (fact.has("discovery") or fact.get("tick") != tick
				or not fact.get("ordinal") is int or fact["ordinal"] <= 0):
			return {}
		var claim := _claim_for_fact(progression, fact)
		if claim.is_empty() or claim in claims:
			return {}
		var receipt := profile.lookup_claim(claim)
		if receipt.status != ProfileStore.CommitResult.COMMITTED or receipt.id != operation:
			return {}
		claims.append(claim)
	return {"tick": tick, "epoch": epoch, "witness": payload[4], "facts": payload[5]}


static func _claim_for_fact(progression: ProfileProgression, fact: Dictionary) -> String:
	var recipe: Variant = fact.get("recipe", &"")
	var discovery: Variant = fact.get("discovery", &"")
	if not recipe is StringName or not discovery is StringName:
		return ""
	if not recipe.is_empty():
		return progression.recipe_claim(recipe, ProfileProgression.Knowledge.VERIFIED)
	return progression.discovery_claim(discovery)


static func _discovery_operation(run: String, epoch: int, tick: int) -> String:
	return "solo-discovery/%s/%d/%d" % [run, epoch, tick]


static func _matches_committed_opening(profile: ProfileStore, catalog: DefinitionCatalog,
		run_id: StringName, image: PackedByteArray) -> bool:
	var run := String(run_id)
	var claim := "ordinary-opening/" + run.sha256_text()
	var matched := profile.lookup_claim(claim)
	if (matched.status != ProfileStore.CommitResult.COMMITTED
			or not ProfileOrdinarySession.is_opening_operation(matched.id, profile.identity(),
				run, String(RULES), String(catalog.revision))):
		return false
	var opening := ProfileMutation.new()
	opening.id = matched.id
	opening.rules = String(RULES)
	opening.catalog = String(catalog.revision)
	opening.claims = [claim]
	opening.frontier = ProfileMutation.Frontier.new()
	opening.frontier.run = run
	opening.frontier.epoch = 1
	opening.frontier.image = image
	var payload := opening.record()
	return not payload.is_empty() and matched.digest == payload.sha256_text()


func opening_frontier() -> ProfileMutation.Frontier:
	if authority == null or authority.next_tick() != 1 or authority.has_unpublished_tick():
		return null
	if _opening_image.is_empty() or _opening_image.size() > ProfileMutation.MAX_BYTES:
		return null
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = String(_setup.run_id)
	frontier.epoch = _setup.epoch
	frontier.image = _opening_image.duplicate()
	return frontier


static func _encode_opening(profile: ProfileStore, setup: RunSetup, preparation: RunPreparation, version: int) -> PackedByteArray:
	return var_to_bytes([version, Engine.get_version_info()["hash"], profile.identity(),
		setup.run_id, setup.rules_revision, setup.catalog_revision, setup.seed, preparation.checkpoint()])


static func _opening_setup(run_id: StringName, seed: int, catalog: StringName) -> RunSetup:
	var setup := RunSetup.new()
	setup.run_id = run_id
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = seed
	setup.rules_revision = RULES
	setup.catalog_revision = catalog
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	return setup


static func _assemble_opening(profile: ProfileStore, preparation: RunPreparation, setup: RunSetup,
		version: int = OPENING_VERSION) -> SoloStarterRun:
	var floor := WorldExploration.create(WorldTopology.generate(setup.seed), [SEAT])
	var progression := PartyProgression.begin(setup, {SEAT: preparation}, version)
	if floor == null or progression == null:
		return null
	var center := floor.module_center(WorldTopology.ANCHORS[0])
	var cell := Vector2i(floori(center.x / WorldTopology.MODULE_SIZE), floori(center.y / WorldTopology.MODULE_SIZE))
	var ring_index := WorldTopology.RING.find(cell)
	if ring_index < 0:
		return null
	var followup_direction: Vector2i = WorldTopology.RING[(ring_index + 1) % WorldTopology.RING.size()] - cell
	var build := StarterEncounter.Build.new()
	build.preparation = preparation
	build.powers = progression.reward_queue(SEAT)
	build.start = RealmSweep.Point.new(center.x - 78.0, center.y)
	build.maximum_hp = Quantity.from_count(100)
	build.transmutation_resonance = opening_has_transmutation_resonance(version)
	build.tether_resonance = version >= TETHER_RESONANCE_VERSION
	var encounter := StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build}, progression)
	var arena := _preparation_floor()
	var arrivals: Dictionary[StringName, RealmSweep.Point] = {SEAT: RealmSweep.Point.new(128, 128)}
	if (encounter == null or arena == null or not encounter.configure_normal_gateway(arena, arrivals)
			or not encounter.configure_solo_observatory(arrivals)):
		return null
	var earnings: OrdinaryCurrency
	var common_reward := 0
	if profile != null:
		earnings = OrdinaryCurrency.begin_local(profile, setup, StarterEncounter.COMMON_CURRENCY)
		if earnings == null or not encounter.bind_enemy_currency({SEAT: earnings}) or not encounter.require_ordinary_opening():
			return null
		common_reward = 3
	if not populate_starter_world(encounter, floor, center, followup_direction, common_reward, version):
		return null
	var run := SoloStarterRun.new()
	run.authority = encounter
	run._setup = setup
	run._world_epoch = setup.epoch
	run._floor = floor
	run._arena = arena
	run._profile = profile
	run._catalog = preparation.catalog
	run._replay_inputs = SoloReplayInputs.new(run._catalog)
	if profile != null:
		run._opening_image = _encode_opening(profile, setup, preparation, version)
		run._progression = ProfileProgression.open(profile, preparation.catalog)
		run._profile_connection = profile.open_connection_id()
		encounter._solo_discovery_gate = run._confirm_discoveries
	run._earnings = earnings
	run._followup_direction = followup_direction
	run._wildborn_members = _wildborn_members_for(version)
	if not run._wildborn_members.is_empty():
		run._wildborn_direction = WildbornBites.approach_from(center)
	return run


static func populate_starter_world(encounter: StarterEncounter, floor: WorldExploration, center: RealmSweep.Point,
		followup_direction: Vector2i, common_reward: int, version: int) -> bool:
	var scale_world := version in [WORLD_SCALING_VERSION, SCALED_TRANSMUTATION_VERSION,
		PRIMEVAL_REINFORCEMENT_VERSION, FOUNDRY_VENT_VERSION, CITADEL_COLLAPSE_VERSION, TETHER_RESONANCE_VERSION]
	if scale_world and not encounter.enable_world_scaling():
		return false
	if version >= PRIMEVAL_REINFORCEMENT_VERSION and not _schedule_primeval_reinforcement(encounter, center, common_reward):
		return false
	if version >= FOUNDRY_VENT_VERSION:
		var foundry := floor.module_center(&"ancient_foundry")
		if foundry == null or not encounter.schedule_foundry_vent(RealmSweep.Point.new(foundry.x + 72.0, foundry.y)):
			return false
	if version >= CITADEL_COLLAPSE_VERSION:
		var citadel := floor.module_center(&"fallen_citadel")
		if citadel == null or not encounter.schedule_citadel_collapse(RealmSweep.Point.new(citadel.x + 56.0, citadel.y)):
			return false
	if (not encounter.place_enemy(OPENING_ENEMIES[0], _enemy(20, 8),
				RealmSweep.Point.new(center.x - 12.0, center.y), common_reward, FIRST_ENEMY_XP)
			or not encounter.place_enemy(OPENING_ENEMIES[1], _enemy(40, 12),
				RealmSweep.Point.new(center.x + 56.0, center.y + 38.0), common_reward, SECOND_ENEMY_XP)):
		return false
	for index: int in FOLLOWUP_ENEMIES.size():
		var distance: float = FOLLOWUP_DISTANCE[index]
		var at := RealmSweep.Point.new(center.x + followup_direction.x * distance, center.y + followup_direction.y * distance)
		if not encounter.place_enemy(FOLLOWUP_ENEMIES[index], _enemy(40, 12), at, common_reward, SECOND_ENEMY_XP):
			return false
	if version >= OPENING_SUPPLY_VERSION:
		for offset: Vector2 in [Vector2(-58, 48), Vector2(-58, -48), Vector2(-24, 60)]:
			if encounter.place_object(OPENING_SUPPLY, &"supply_container", RealmSweep.Point.new(center.x + offset.x, center.y + offset.y)):
				break
	if version >= REGIONAL_OBJECTS_VERSION:
		_place_regional_objects(encounter, floor)
	if version >= RELIQUARY_VERSION:
		_place_buried_reliquary(encounter, floor)
	var members := _wildborn_members_for(version)
	if WildbornBites.FANG_ZERO in members and not WildbornBites.populate(encounter, center, common_reward):
		return false
	if WildbornPounces.PROWLER in members and not WildbornPounces.populate(encounter, center, common_reward):
		return false
	if WildbornQuills.THORNBACK in members and not WildbornQuills.populate(encounter, center, common_reward):
		return false
	return version < WILDBORN_DISCOVERY_VERSION or encounter.enable_unified_offensive()


static func _schedule_primeval_reinforcement(encounter: StarterEncounter, center: RealmSweep.Point,
		common_reward: int) -> bool:
	var world := WorldActivity.PopulationLimit.new()
	world.base_living = 28
	world.maximum_living = 44
	world.added_living_per_tier = 2
	var regional := WorldActivity.PopulationLimit.new()
	regional.base_living = 12
	regional.maximum_living = 20
	regional.added_living_per_tier = 1
	var regions: Dictionary[StringName, WorldActivity.PopulationLimit] = {}
	for region: StringName in WorldTopology.REGIONS:
		regions[region] = regional
	if not encounter.configure_world_population(world, regions):
		return false
	var site := WorldActivity.SpawnSite.new()
	site.id = PRIMEVAL_REINFORCEMENT
	site.realm = REALM
	site.rules = WildbornBites.rules(false)
	site.positions = [RealmSweep.Point.new(center.x + 88, center.y - 10),
		RealmSweep.Point.new(center.x + 88, center.y + 10)]
	site.first_tick = PRIMEVAL_FIRST_ARRIVAL
	site.period = 36 * RunParty.LOGICAL_HZ
	site.warning_ticks = 90
	site.limit = 2
	site.pressure = WorldActivity.SourcePressure.new()
	site.pressure.maximum_living = 4
	site.pressure.added_living_per_tier = 1
	site.pressure.minimum_period = 8 * RunParty.LOGICAL_HZ
	site.pressure.frequency_basis_points_per_tier = 1250
	return encounter.schedule_reinforcement(site, common_reward, WildbornBites.FANG_XP)


## The separate recipes retain their original combat rules when a run is rebuilt.
static func opening_has_transmutation_resonance(version: int) -> bool:
	return version in [TRANSMUTATION_RESONANCE_VERSION, SCALED_TRANSMUTATION_VERSION,
		PRIMEVAL_REINFORCEMENT_VERSION, FOUNDRY_VENT_VERSION, CITADEL_COLLAPSE_VERSION, TETHER_RESONANCE_VERSION]


static func _wildborn_members_for(version: int) -> Array[StringName]:
	var members: Array[StringName] = []
	var full := version >= WILDBORN_FULL_VERSION
	if full or version in [WILDBORN_BITES_VERSION, WILDBORN_MIXED_VERSION]:
		members.append_array(WildbornBites.PACK)
	if full or version in [WILDBORN_POUNCES_VERSION, WILDBORN_MIXED_VERSION]:
		members.append_array(WildbornPounces.PAIR)
	if full or version == WILDBORN_QUILLS_VERSION:
		members.append_array(WildbornQuills.PAIR)
	return members


static func _place_regional_objects(encounter: StarterEncounter, floor: WorldExploration) -> void:
	for anchor: StringName in WorldTopology.ANCHORS:
		var center := floor.module_center(anchor)
		var variants: Array = REGIONAL_OBJECTS[anchor]
		for index: int in variants.size():
			var variant: StringName = variants[index]
			var placement := StringName("regional/%s" % variant)
			for attempt: int in REGIONAL_POCKETS.size():
				var offset := REGIONAL_POCKETS[(index + attempt) % REGIONAL_POCKETS.size()]
				var point := RealmSweep.Point.new(center.x + offset.x, center.y + offset.y)
				if encounter.place_object(placement, variant, point):
					break


static func _place_buried_reliquary(encounter: StarterEncounter, floor: WorldExploration) -> void:
	var center := floor.module_center(WorldTopology.ANCHORS[2])
	for offset: Vector2 in [Vector2(17, 78), Vector2(-21, -79), Vector2(-77, 12), Vector2(80, -25)]:
		var at := RealmSweep.Point.new(center.x + offset.x, center.y + offset.y)
		var approach := offset.normalized() * 31.0
		var clue := RealmSweep.Point.new(at.x - approach.x, at.y - approach.y)
		if encounter.place_buried_reliquary(at, clue):
			return


static func _preparation_floor() -> RealmGeometry:
	var geometry := RealmGeometry.new(RunSetup.FINAL_REALM)
	var size := float(WorldTopology.MODULE_SIZE)
	var corners: Array[RealmSweep.Point] = [RealmSweep.Point.new(0, 0), RealmSweep.Point.new(size, 0),
		RealmSweep.Point.new(size, size), RealmSweep.Point.new(0, size)]
	for slot: int in corners.size():
		var edge := RealmOutline.Edge.new()
		edge.first = corners[slot]
		edge.last = corners[(slot + 1) % corners.size()]
		if not geometry.add_segment(&"arena_perimeter", slot, edge, WorldExploration.SEALED_BLOCKER, true):
			return null
	return geometry


static func _enemy(hp: int, damage: int) -> WorldEnemy.Rules:
	var rules := WorldEnemy.Rules.new()
	rules.faction = &"starter"
	rules.foes = [WorldEnemy.PARTY]
	rules.family = &"starter/ground_strike"
	rules.hp = Quantity.from_count(hp)
	rules.damage = Quantity.from_count(damage)
	rules.radius = 12.0
	rules.sight = 184.0
	rules.stride = 0.55
	rules.attack_range = 83.0
	rules.attack_radius = 24.0
	rules.windup_ticks = 32
	rules.recovery_ticks = 78
	return rules


func _ready() -> void:
	_saved = _profile.balance(StarterEncounter.COMMON_CURRENCY)
	_stage = StarterEncounterView.new()
	_stage.scale = Vector2.ONE * 1.9
	add_child(_stage)
	_router = PlayerInputRouter.new()
	_router.world_from_viewport = _stage.world_from_viewport
	add_child(_router)
	_status = Label.new()
	_status.position = Vector2(38, 30)
	_status.add_theme_font_size_override("font_size", 21)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status)
	_run_clock = RunClockDisplay.new()
	add_child(_run_clock)
	_collapse_map = CollapseMap.new()
	_collapse_map.position = Vector2(1000, 84)
	_collapse_map.hide()
	add_child(_collapse_map)
	_end = Button.new()
	_end.text = "End run"
	_end.position = Vector2(1030, 30)
	_end.size = Vector2(210, 44)
	_end.pressed.connect(func() -> void: end_requested.emit())
	add_child(_end)
	_recipes_button = Button.new()
	_recipes_button.text = "Recipes"
	_recipes_button.position = Vector2(870, 30)
	_recipes_button.size = Vector2(142, 44)
	_recipes_button.pressed.connect(_inspect_recipes)
	add_child(_recipes_button)
	_reward_button = Button.new()
	_reward_button.text = "Power reward"
	_reward_button.position = Vector2(692, 30)
	_reward_button.size = Vector2(160, 44)
	_reward_button.hide()
	_reward_button.pressed.connect(_open_rewards)
	add_child(_reward_button)
	var rewards := CanvasLayer.new()
	add_child(rewards)
	_reward_panel = RunProgressionPanel.new()
	_reward_panel.position = Vector2(692, 84)
	_reward_panel.hide()
	rewards.add_child(_reward_panel)
	_reward_panel.offer_requested.connect(_show_reward)
	_reward_panel.choice_requested.connect(_request_reward)
	_reward_panel.compensation_requested.connect(func(ordinal: int) -> void: _request_reward(ordinal, &""))
	_reward_panel.dismissed.connect(_close_rewards)
	_present()


func _open_rewards() -> void:
	var pending := authority.reward_ordinals(SEAT)
	if not pending.is_empty():
		_show_reward(pending.front())


func _show_reward(ordinal: int) -> void:
	var offer := authority.reward_offer(SEAT, ordinal)
	if offer == null:
		return
	if _recipes != null and _recipes.visible:
		_recipes.hide()
		_recipes_button.show()
	_shown_reward = ordinal
	_shown_ordinals = authority.reward_ordinals(SEAT)
	_reward_panel.show_offer(offer, DISPLAY_NAMES.display_names, _shown_ordinals)
	_reward_button.hide()


func _close_rewards() -> void:
	_reward_panel.hide()
	_shown_reward = 0
	_refresh_rewards()
	if _reward_button.visible:
		_reward_button.grab_focus()


func _request_reward(ordinal: int, option: StringName) -> void:
	if not authority.request_local_reward(SEAT, ordinal, option):
		_reward_panel.show_feedback("This reward cannot be selected right now.")


func _refresh_rewards() -> void:
	var pending := authority.reward_ordinals(SEAT)
	if _reward_panel.visible:
		if _shown_reward not in pending:
			_reward_panel.hide()
			_shown_reward = 0
		elif pending != _shown_ordinals:
			_show_reward(_shown_reward)
	_reward_button.visible = not pending.is_empty() and not _reward_panel.visible


func _inspect_recipes() -> void:
	if _reward_panel.visible:
		_close_rewards()
	if _recipes == null:
		var hud := CanvasLayer.new()
		add_child(hud)
		_recipes = preload("res://src/presentation/profile_codex_panel.tscn").instantiate()
		hud.add_child(_recipes)
		_recipes.configure_recipe_sidebar()
		_recipes.back_requested.connect(_close_recipes)
	if _recipes.show_profile(_progression, _catalog, DISPLAY_NAMES.display_names):
		_recipes_button.hide()


func _close_recipes() -> void:
	_recipes.hide()
	_recipes_button.show()
	_recipes_button.grab_focus()


func _draw() -> void:
	draw_rect(get_viewport_rect(), Color("#202b29"))


func freeze_for_exit() -> void:
	set_physics_process(false)
	_router.clear_focus()
	_end.disabled = true
	_recipes_button.disabled = true
	_reward_button.hide()
	_reward_panel.hide()
	if _recipes != null:
		_recipes.hide()
	_status.text = "Saving earned currency…"


## This callback receives only the encounter's resolved solo batch.
func _confirm_discoveries(epoch: int, observation: Dictionary, witness: Callable,
		victory: ProfileMutation = null) -> bool:
	var settled := _settle_discoveries(epoch, observation, witness, victory)
	if settled:
		_discovery_fault_time = discovery_fault_usec()
		_discovery_wait_since = -1
	elif _discovery_wait_since < 0:
		_discovery_wait_since = Time.get_ticks_usec()
	return settled


func _settle_discoveries(epoch: int, observation: Dictionary, witness: Callable,
		victory: ProfileMutation) -> bool:
	if _missing_discovery_proof or _profile.open_connection_id() != _profile_connection:
		return false
	if _discovery_commit == null:
		var claims: Array[String] = []
		var earned: Array[Dictionary] = []
		for fact: Dictionary in SoloReplayInputs.facts_for(observation, SEAT, _catalog):
			var discovery: StringName = fact.get("discovery", &"")
			var claim := _claim_for_fact(_progression, fact)
			if claim.is_empty() or claim in claims:
				continue
			var local := _profile.lookup_claim(claim).status
			var signed := (ProfileStore.CommitResult.MISSING if discovery.is_empty()
				else _profile.lookup_claim("discovery/" + String(discovery)).status)
			if local == ProfileStore.CommitResult.COMMITTED or signed == ProfileStore.CommitResult.COMMITTED:
				continue
			if local != ProfileStore.CommitResult.MISSING or signed != ProfileStore.CommitResult.MISSING:
				return false
			claims.append(claim)
			earned.append(fact)
		if claims.is_empty():
			if victory == null:
				return true
			_discovery_commit = victory
		else:
			_discovery_commit = _draft_discoveries(epoch, observation, witness, claims, earned, victory)
			if _discovery_commit == null:
				return false
	var receipt := _profile.commit_confirmed(_discovery_commit)
	if receipt.status not in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]:
		return false
	_discovery_commit = null
	_saved = _profile.balance(StarterEncounter.COMMON_CURRENCY)
	return true


func _draft_discoveries(epoch: int, observation: Dictionary, witness: Callable, claims: Array[String],
		earned: Array[Dictionary], victory: ProfileMutation) -> ProfileMutation:
	if not authority.flush_ordinary_currency(_profile.identity()):
		return null
	var digest: String = witness.call()
	if not ProfileMutation.valid_digest(digest):
		_missing_discovery_proof = true
		return null
	var image := _replay_inputs.stage(_opening_image, epoch, observation, SEAT, digest)
	var tick: int = observation["tick"]
	if not image.is_empty():
		var replayable := _discovery_mutation(epoch, tick, image, claims, victory)
		if replayable == null or not replayable.record().is_empty():
			return replayable
	elif not _replay_inputs.capacity_exhausted():
		_missing_discovery_proof = true
		return null
	# Keep the authoritative occurrence and the exact new claims when the
	# replay prefix or combined terminal mutation exceeds its storage budget.
	image = var_to_bytes([DISCOVERY_SETTLEMENT, _opening_image, epoch, tick, digest, earned])
	var settlement := _discovery_mutation(epoch, tick, image, claims, victory)
	if settlement != null:
		settlement.durable_occurrence = image
		if not settlement.record().is_empty():
			return settlement
	_missing_discovery_proof = true
	return null


func _discovery_mutation(epoch: int, tick: int, image: PackedByteArray, claims: Array[String],
		victory: ProfileMutation) -> ProfileMutation:
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = String(_setup.run_id)
	frontier.epoch = epoch
	frontier.tick = tick
	frontier.image = image
	if victory != null:
		var combined := RunVictoryPayout.with_discovery(victory, frontier)
		if combined != null:
			combined.claims.append_array(claims)
		return combined
	var mutation := ProfileMutation.new()
	mutation.id = _discovery_operation(frontier.run, epoch, tick)
	mutation.rules = String(_setup.rules_revision)
	mutation.catalog = String(_setup.catalog_revision)
	mutation.claims = claims
	mutation.frontier = frontier
	return mutation


func discovery_fault_usec() -> int:
	return _discovery_fault_time + (Time.get_ticks_usec() - _discovery_wait_since if _discovery_wait_since >= 0 else 0)


func _physics_process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now < _retry_at:
		return
	var before := _earnings.pending_amount()
	authority.service_ordinary_currency()
	var after := _earnings.pending_amount()
	var settled := before != null and after != null and before.compare(after) != 0
	if settled:
		_saved = _profile.balance(StarterEncounter.COMMON_CURRENCY)
	if _finished:
		if settled:
			_present()
		return
	if not authority.has_unpublished_tick() and authority.can_open_earning_group():
		var tick := authority.next_tick()
		for command: PlayerCommand in _router.drain():
			_sequence += 1
			var intent := RunIntent.new(_setup.run_id, _world_epoch, _active_realm, SEAT, tick, _sequence, command.action, command)
			authority.submit(SEAT, intent)
	if not authority.close_tick():
		_router.clear_focus()
		_retry_at = now + 125
		if _missing_discovery_proof:
			_status.text = "The discovery could not be saved because its run record is incomplete."
		elif _discovery_wait_since >= 0:
			_status.text = "Saving a discovery. Play will resume after storage recovers."
		else:
			_status.text = "Saving earned currency. Play will resume after storage recovers."
		return
	_replay_inputs.capture(authority, SEAT)
	_refresh_rewards()
	for outcome: Dictionary in authority.closed_result()["outcomes"]:
		if outcome.has("container") and outcome.get("issued", false):
			_saved = _profile.balance(StarterEncounter.COMMON_CURRENCY)
		if _reward_panel.visible and outcome.get("reward") == _shown_reward:
			_reward_panel.show_feedback("Choose an available option.")
	_present()


func _present() -> void:
	var view := authority.view_for(SEAT)
	if view == null:
		return
	if _world_epoch != view.epoch:
		_world_epoch = view.epoch
		_active_realm = view.realm
		_cells.clear()
		_router.clear_focus()
	var point := Vector2(view.player.at.x, view.player.at.y)
	var cell := Vector2i((point / WorldTopology.MODULE_SIZE).floor())
	if _cells.is_empty() or _cells[0] != cell:
		_cells.assign([cell])
		var offscreen := point + Vector2(0, 16384)
		var geometry := _arena if _active_realm == RunSetup.FINAL_REALM else _floor.geometry()
		_stage.prepare_floor(_cells, StarterEncounterView.section_edges(_cells, geometry), offscreen, offscreen)
	_stage.position = get_viewport_rect().size * 0.5 - point * _stage.scale
	_stage.display(view)
	if view.gateway != null:
		_collapse_map.display(view.gateway, point, _floor.view(SEAT)["explored"], _floor.collapse_connections())
	else:
		_collapse_map.hide()
	var terminal := view.terminal != CombatKernel.Terminal.ACTIVE
	if terminal:
		_saved = _profile.balance(StarterEncounter.COMMON_CURRENCY)
	var pending := _earnings.pending_amount()
	var waiting := "  ·  %s pending" % _amount(pending) if pending != null and pending.sign_value > 0 else ""
	_status.text = "HP %s / %s    Barrier %s\nCommon currency  %s%s" % [
		_amount(view.player.hp), _amount(view.player.maximum), _amount(view.barrier), _amount(_saved), waiting]
	var interrupted := not authority.fault().is_empty()
	_run_clock.present(view.tick, view.realm, not terminal and not interrupted)
	if terminal or interrupted:
		var verdict := "Victory" if view.terminal == CombatKernel.Terminal.VICTORY else "Defeated"
		_status.text += "\n" + ("Run interrupted" if interrupted else verdict)
		_end.text = "Return to preparation"
		_finished = true
		_router.clear_focus()
		_router.set_process_input(false)
		_router.set_process_unhandled_input(false)
		_reward_button.hide()
		_reward_panel.hide()
		return
	if view.cleared:
		_status.text += "\nEncounter cleared"
		_end.text = "Return to preparation"
	elif opening_encounter_cleared():
		if _floor.module_at(view.player.at) == WorldTopology.ANCHORS[0]:
			if not authority.enemies_defeated(FOLLOWUP_ENEMIES):
				var direction: String = DIRECTIONS[WorldTopology.CARDINAL.find(_followup_direction)]
				_status.text += "\nOpening encounter cleared. The next encounter is to the %s." % direction
			if _wildborn_direction != Vector2i.ZERO and not authority.enemies_defeated(_wildborn_members):
				var direction: String = DIRECTIONS[WorldTopology.CARDINAL.find(_wildborn_direction)]
				_status.text += "\nA Wildborn pack is through the %s exit." % direction
		_end.text = "Return to preparation"
	if view.gateway != null:
		_status.text += "\nCollapse · Approach the final gateway and interact."
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == WorldObjectField.CACHE_CLUE_CUE:
			var delta := Vector2(view.player.at.x - cue.position.x, view.player.at.y - cue.position.y)
			if delta.length_squared() <= StarterEncounter.CLUE_REACH ** 2:
				_status.text += "\nReliquary clue · Point at the clue and interact."
			break
	for mark: RunObservatoryGateway.Mark in view.observatory:
		if not mark.inscription.is_empty():
			_status.text += "\n" + mark.inscription
		elif mark.id == RunObservatoryGateway.GATE:
			_status.text += "\nObservatory gateway · Approach and interact."
	if view.preparation != null:
		var seconds := ceili(float(view.preparation.remaining_ticks) / 60.0)
		_status.text += "\nFinal arena · Preparing for %d s" % seconds if seconds > 0 else "\nFinal arena · Preparation complete"


func opening_encounter_cleared() -> bool:
	return authority != null and authority.enemies_defeated(OPENING_ENEMIES)


static func _amount(amount: Quantity) -> String:
	if amount == null:
		return "Unavailable"
	var digits := amount.magnitude_text()
	if amount.scale == 0:
		return digits
	digits = digits.pad_zeros(amount.scale + 1)
	var whole := digits.length() - amount.scale
	return digits.left(whole) + "." + digits.substr(whole)
