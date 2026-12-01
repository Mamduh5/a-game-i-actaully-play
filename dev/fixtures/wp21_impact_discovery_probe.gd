extends Node2D
## The player earns the fact with ordinary Sword, starter Force and a move
## between two hostile bodies. Each opposing arm changes one condition.

const SEAT := &"player"
const RUN := &"wp21-impact-discovery"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207

var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _arm: String
var _capture: String
var _saved := false
var _samples: Array[Array] = []
var _facts: Array[Dictionary] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["force", "no-force", "open", "resting", "braced"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_capture = args[1] if DisplayServer.get_name() != "headless" else ""
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _prepare(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(168, 12)
	_display.scale = Vector2(2.5, 2.5)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _prepare(floor: WorldExploration) -> bool:
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	var runes: Array[StringName] = [&"R03" if _arm != "no-force" else &"", &""]
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", runes, slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	build.start = RealmSweep.Point.new(62, 128)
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
	_encounter = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
	if _encounter == null:
		return false
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/impact-discovery"
	enemy.hp = Quantity.from_count(300)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.displacement_resistance = 1.0 if _arm == "braced" else 0.0
	enemy.sight = 4.0
	enemy.attack_range = 4.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	var x := 132.0 if _arm == "resting" else 119.0
	if (not _encounter.place_enemy(&"first", enemy, RealmSweep.Point.new(x, 128))
			or not _encounter.place_enemy(&"second", enemy, RealmSweep.Point.new(x, 215))):
		return false
	if _arm == "open":
		return true
	# Place the evidence terrain after spawning. The resting control starts
	# exactly touching it and never qualifies a new solid approach.
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(140, 96)
	wall.last = RealmSweep.Point.new(140, 242)
	return floor.geometry().add_segment(&"impact-wall", 0, wall, WorldExploration.SEALED_BLOCKER, true)


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 2:
		var command := PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 215)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "admission")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect(tick):
		_finish(false, "closed-tick")
		return
	_display.display(_encounter.view_for(SEAT))
	if tick == 61 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 125:
		_finish(_verdict() and (_capture.is_empty() or _saved), "complete")


func _collect(tick: int) -> bool:
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.has("discovery"):
			var fact: Dictionary = outcome.discovery
			if fact.get("discovery") == GeometryOfImpact.DISCOVERY:
				_facts.append(fact)
		if outcome.get("family") != &"W01" or not outcome.get("damage", false):
			continue
		if outcome.owner != SEAT:
			return false
		var at := _encounter._geometry.circle_center(outcome.target, 0)
		_samples.append([tick, outcome.target, snappedf(at.x, 0.001), outcome.pushed])
	return true


func _verdict() -> bool:
	if _arm == "force":
		if _facts.size() != 1 or _samples.size() != 3:
			return false
		var fact := _facts[0]
		return (fact.owner == SEAT and fact.first.target == &"first" and fact.second.target == &"second"
			and fact.first.activation == 1 and fact.second.activation == 61
			and fact.first.solid == &"impact-wall" and fact.second.solid == &"impact-wall"
			and is_equal_approx(fact.first.approach, 13.0) and is_equal_approx(fact.second.approach, 13.0)
			and _samples[0][2] == 132.0 and _samples[1][2] == 132.0)
	if not _facts.is_empty() or _samples.size() < 2:
		return false
	var expected := 139.0 if _arm == "open" else (132.0 if _arm == "resting" else 119.0)
	return _samples[0][2] == expected and _samples[1][2] == expected


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("impact-61.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("WP21_IMPACT_DISCOVERY ", JSON.stringify({"passed": passed, "stage": stage, "arm": _arm,
		"contacts": _samples, "facts": _facts}))
	get_tree().quit(0 if passed else 1)
