extends GutTest

const ROSTER := preload("res://src/catalog/starter_roster.tres")
const HOST := &"host"
const GUEST := &"guest"


func test_terrain_clips_to_known_cells_with_a_fog_gap_and_keeps_shared_seams() -> void:
	var terrain: Array[RealmOutline.Edge] = [
		_edge(-16.0, 16.0, 128.0, 16.0),
		_edge(32.0, -32.0, 32.0, 96.0),
		_edge(80.0, 16.0, 90.0, 16.0),
	]
	var cells: Array[Vector2i] = [Vector2i(1, 0), Vector2i(3, 0), Vector2i(0, 0)]
	var revealed := DisclosedTerrain.edges(terrain, cells)
	assert_eq(_rows(revealed), [[0.0, 16.0, 64.0, 16.0], [96.0, 16.0, 128.0, 16.0], [32.0, 0.0, 32.0, 32.0]])
	revealed[0].first.x = 900.0
	assert_eq(terrain[0].first.x, -16.0, "Terrain projection is detached from its source.")
	assert_true(DisclosedTerrain.edges(terrain, []).is_empty())


func test_negative_coordinates_and_reversed_diagonal_keep_the_disclosed_geometric_extent() -> void:
	var diagonal := _edge(96.0, 96.0, -96.0, -96.0)
	assert_eq(_rows(DisclosedTerrain.edges([diagonal], [Vector2i(-2, -2), Vector2i(0, 0)])),
		[[32.0, 32.0, 0.0, 0.0], [-32.0, -32.0, -64.0, -64.0]])
	assert_true(DisclosedTerrain.edges([diagonal], [Vector2i(-1, 0)]).is_empty(), "Corner-only touches disclose no segment.")


func test_hidden_geometry_does_not_retire_the_guest_baseline_and_newly_explored_geometry_does() -> void:
	var floor := WorldExploration.create(WorldTopology.generate(3207), [HOST, GUEST])
	assert_not_null(floor)
	var encounter := _encounter(floor)
	assert_not_null(encounter)
	if encounter == null:
		return
	assert_null(StarterRecipientMovement.new(encounter, &"stranger").sample(1))
	var recipient := StarterRecipientMovement.new(encounter, GUEST)
	var first := recipient.sample(1)
	assert_not_null(first)
	if first == null or first.baseline == null:
		return
	assert_eq(first.snapshot.tick, 0)
	var hidden := floor.module_center(WorldTopology.ANCHORS[2])
	var secret := _edge(hidden.x, hidden.y, hidden.x + 8.0, hidden.y)
	assert_true(floor.geometry().add_segment(&"secret", 0, secret, WorldExploration.SEALED_BLOCKER, true))
	var same := recipient.sample(2)
	assert_null(same.baseline, "An unseen blocker must neither leak nor invalidate the baseline.")
	assert_eq(same.snapshot.revision, first.snapshot.revision)
	assert_true(floor.observe_seat(HOST, WorldTopology.OVERWORLD, hidden))
	var revealed := recipient.sample(3)
	assert_not_null(revealed.baseline)
	if revealed.baseline == null:
		return
	var sent := revealed.baseline.pack()
	var received := MovementBaseline.read(sent)
	assert_not_null(received)
	if received == null:
		return
	assert_eq(received.state.baseline, first.snapshot.baseline + 1)
	assert_eq(received.state.revision, first.snapshot.revision + 1)
	assert_true(received.blockers.any(func(blocker: GuestMovement.Blocker) -> bool:
		return (blocker.first.x == secret.first.x and blocker.first.y == secret.first.y
			and blocker.last.x == secret.last.x and blocker.last.y == secret.last.y)))
	revealed.baseline.blockers.clear()
	assert_null(recipient.sample(4).baseline, "The returned baseline must not alias the publisher.")
	var replay := recipient.sample(5, true)
	assert_eq(replay.snapshot.revision, received.state.revision)
	assert_eq(replay.snapshot.baseline, received.state.baseline + 1)
	assert_eq(replay.baseline.blockers.size(), received.blockers.size())


func _encounter(floor: WorldExploration) -> StarterEncounter:
	var catalog := ROSTER.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = &"terrain-test"
	setup.authority_id = HOST
	setup.epoch = 1
	setup.seed = 3207
	setup.rules_revision = SoloStarterRun.RULES
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: WorldTopology.OVERWORLD, GUEST: WorldTopology.OVERWORLD}
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	for seat: StringName in [HOST, GUEST]:
		var prep := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
		var build := StarterEncounter.Build.new()
		build.preparation = prep
		build.powers = RunRewardQueue.begin(prep, RunRandom.new(setup.seed), seat)
		build.start = RealmSweep.Point.new(55.0, 86.0) if seat == HOST else RealmSweep.Point.new(62.0, 169.0)
		build.maximum_hp = Quantity.from_count(100)
		builds[seat] = build
	return StarterEncounter.assemble(setup, HOST, floor, builds)


static func _edge(x1: float, y1: float, x2: float, y2: float) -> RealmOutline.Edge:
	var edge := RealmOutline.Edge.new()
	edge.first = RealmSweep.Point.new(x1, y1)
	edge.last = RealmSweep.Point.new(x2, y2)
	return edge


static func _rows(edges: Array[RealmOutline.Edge]) -> Array[Array]:
	var result: Array[Array] = []
	for edge: RealmOutline.Edge in edges:
		result.append([edge.first.x, edge.first.y, edge.last.x, edge.last.y])
	return result
