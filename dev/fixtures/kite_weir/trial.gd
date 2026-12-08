extends RefCounted
## One ordinary StarterEncounter on a compact court in an existing realm module.

const Site := preload("site.gd")
const ROSTER := preload("res://src/catalog/starter_roster.tres")
const SEAT := &"solo"
const RUN := &"kite-weir-solo"
const REALM := WorldTopology.OVERWORLD
const SEED := 4041
const BOUNDS := Rect2(-5.70, -6.45, 9.60, 9.60)
const SPAWN := Vector2(-3.25, 2.48)
const ENEMIES := [Vector2(2.5, -3.65), Vector2(3.08, -1.65), Vector2(-2.62, -4.86),
	Vector2(-0.40, -2.70), Vector2(0.25, 1.77), Vector2(-4.36, -1.85)]

var authority: StarterEncounter
var floor: WorldExploration
var origin: Vector2
var sequence: int


func open(count: int, hero: StringName = &"H01", weapon: StringName = &"W01",
		runes: Array[StringName] = [&"", &""]) -> bool:
	if count < 1 or count > ENEMIES.size():
		return false
	sequence = 0
	floor = WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null:
		return false
	var center := floor.module_center(WorldTopology.ANCHORS[1])
	origin = Vector2(center.x, center.y) - BOUNDS.get_center() * Site.METRE
	var outline := boundary()
	if not _block(&"kite_weir/pilot_extent", outline):
		return false
	for index: int in Site.ABUTMENTS.size():
		if not _block(StringName("kite_weir/plinth_%d" % index), Site.foundation_outline(Site.ABUTMENTS[index])):
			return false
	if not _block(&"kite_weir/basin_rim", Site.basin_outline(Vector2(-6.85, 0.4))):
		return false

	var catalog: DefinitionCatalog = ROSTER.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, hero, weapon, runes, slots, {})
	if build.preparation == null:
		return false
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	build.start = to_game(SPAWN)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = RUN
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	authority = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
	if authority == null:
		return false
	authority.enable_illustrated_local_view()
	for index: int in count:
		var reinforcing := index >= 3
		if not authority.place_enemy(enemy_id(index),
				SoloStarterRun.opening_enemy_rules(40 if reinforcing else 20, 12 if reinforcing else 8),
				to_game(ENEMIES[index])):
			push_error("Kite Weir opening could not place Watcher %d at %s." % [index + 1, ENEMIES[index]])
			return false
	return true


func step(commands: Array[PlayerCommand]) -> bool:
	var tick := authority.next_tick()
	for command: PlayerCommand in commands:
		sequence += 1
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, sequence, command.action, command)
		authority.submit(SEAT, intent)
	return authority.close_tick() and authority.fault().is_empty()


static func enemy_id(index: int) -> StringName:
	return StringName("kite_weir/enemy_%d" % index)


func to_game(metres: Vector2) -> RealmSweep.Point:
	var position := origin + metres * Site.METRE
	return RealmSweep.Point.new(position.x, position.y)


func to_site(point: RealmSweep.Point) -> Vector2:
	return (Vector2(point.x, point.y) - origin) / Site.METRE


static func boundary() -> PackedVector2Array:
	return PackedVector2Array([BOUNDS.position, Vector2(BOUNDS.end.x, BOUNDS.position.y),
		BOUNDS.end, Vector2(BOUNDS.position.x, BOUNDS.end.y)])


func _block(id: StringName, points: PackedVector2Array) -> bool:
	var baked := RealmOutline.bake(points, Transform2D(0.0, Vector2.ONE * Site.METRE, 0.0, Vector2.ZERO),
		RealmSweep.Point.new(origin.x, origin.y))
	for index: int in baked.size():
		if not floor.geometry().add_segment(id, index, baked[index], WorldExploration.SEALED_BLOCKER, true):
			return false
	return baked.size() == points.size()
