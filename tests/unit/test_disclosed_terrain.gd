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
	assert_null(StarterRecipientMovement.new(encounter, &"stranger").sample(null, 1))
	var recipient := StarterRecipientMovement.new(encounter, GUEST)
	var first := recipient.sample(encounter.view_for(GUEST), 1)
	assert_not_null(first)
	if first == null or first.baseline == null:
		return
	assert_eq(first.snapshot.tick, 0)
	var hidden := floor.module_center(WorldTopology.ANCHORS[2])
	var secret := _edge(hidden.x, hidden.y, hidden.x + 8.0, hidden.y)
	assert_true(floor.geometry().add_segment(&"secret", 0, secret, WorldExploration.SEALED_BLOCKER, true))
	var same := recipient.sample(encounter.view_for(GUEST), 2)
	assert_null(same.baseline, "An unseen blocker must neither leak nor invalidate the baseline.")
	assert_eq(same.snapshot.revision, first.snapshot.revision)
	assert_true(floor.observe_seat(HOST, WorldTopology.OVERWORLD, hidden))
	var revealed := recipient.sample(encounter.view_for(GUEST), 3)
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
	assert_null(recipient.sample(encounter.view_for(GUEST), 4).baseline, "The returned baseline must not alias the publisher.")
	var replay := recipient.sample(encounter.view_for(GUEST), 5, true)
	assert_eq(replay.snapshot.revision, received.state.revision)
	assert_eq(replay.snapshot.baseline, received.state.baseline + 1)
	assert_eq(replay.baseline.blockers.size(), received.blockers.size())


func test_live_circles_follow_the_recipient_view_and_retire_on_removal() -> void:
	var floor := WorldExploration.create(WorldTopology.generate(3207), [HOST, GUEST])
	var encounter := _encounter(floor, &"H09")
	assert_not_null(encounter)
	if encounter == null:
		return
	assert_true(encounter.place_object(&"crate", &"loose_crate", RealmSweep.Point.new(95.0, 194.0)))
	var recipient := StarterRecipientMovement.new(encounter, GUEST)
	assert_null(recipient.sample(encounter.view_for(HOST), 1), "A different seat's view cannot publish this baseline.")
	var first := recipient.sample(encounter.view_for(GUEST), 1)
	assert_not_null(first)
	if first == null or first.baseline == null:
		return
	assert_eq(_circle_rows(first.baseline).size(), 1, "The visible crate uses its physical footprint.")
	assert_true(encounter.close_tick())
	var placement := PlayerCommand.new(PlayerCommand.MANUAL, 190.0, 133.0)
	var intent := RunIntent.new(&"terrain-test", 1, WorldTopology.OVERWORLD, HOST, 2, 1, placement.action, placement)
	assert_eq(encounter.submit(HOST, intent), RunAuthority.Admission.QUEUED)
	assert_true(encounter.close_tick())
	assert_eq(floor.formation_span(HOST), [2, 182])
	var view := encounter.view_for(GUEST)
	var placed := recipient.sample(view, 3)
	assert_not_null(placed)
	if placed == null or placed.baseline == null:
		return
	var installed := MovementBaseline.read(placed.baseline.pack())
	assert_not_null(installed)
	if installed == null:
		return
	assert_eq(placed.snapshot.revision, first.snapshot.revision + 1)
	var circles := _circle_rows(installed)
	var expected: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id in [LivingFormation.ID, WorldObjectField.OBJECT_CUE]:
			expected.append([cue.position.x, cue.position.y, cue.reach])
	assert_eq(circles, expected)
	assert_eq(circles.size(), 3, "The far member is occluded by another member.")
	var edges := recipient.disclosed_edges()
	assert_eq(edges.size(), installed.blockers.size() - circles.size())
	var hidden := RealmSweep.Point.new(-512.0, -512.0)
	assert_true(floor.geometry().add_circle(&"hidden", 0, hidden, 8.0, WorldExploration.SEALED_BLOCKER))
	var secret := recipient.sample(encounter.view_for(GUEST), 4)
	assert_null(secret.baseline)
	assert_eq(secret.snapshot.revision, placed.snapshot.revision)
	assert_true(floor.geometry().remove_mutable(&"hidden", 0))

	assert_true(floor.expire_formations(182))
	var withdrawn := recipient.sample(encounter.view_for(GUEST), 5)
	assert_not_null(withdrawn.baseline)
	if withdrawn.baseline != null:
		assert_eq(withdrawn.snapshot.revision, placed.snapshot.revision + 1)
		assert_eq(_circle_rows(withdrawn.baseline), _circle_rows(first.baseline))
		assert_eq(_rows(recipient.disclosed_edges()), _rows(edges))


static func _circle_rows(baseline: MovementBaseline) -> Array[Array]:
	var rows: Array[Array] = []
	for blocker: GuestMovement.Blocker in baseline.blockers:
		if blocker.center != null:
			rows.append([blocker.center.x, blocker.center.y, blocker.radius])
	return rows


func _encounter(floor: WorldExploration, host_hero: StringName = &"H01") -> StarterEncounter:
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
		var hero := host_hero if seat == HOST else &"H01"
		var prep := RunPreparation.select(catalog, hero, &"W01", [&"", &""], slots, {hero: true})
		var build := StarterEncounter.Build.new()
		build.preparation = prep
		build.powers = RunRewardQueue.begin(prep, RunRandom.new(setup.seed), seat)
		build.start = RealmSweep.Point.new(62.0, 169.0)
		if seat == HOST:
			build.start = RealmSweep.Point.new(62.0, 153.0) if hero == &"H09" else RealmSweep.Point.new(55.0, 86.0)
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
