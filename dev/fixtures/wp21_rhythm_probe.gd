extends Node2D
## Authenticated profile awards are separate from this closed eligibility fact.

const SEAT := &"player"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207

var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _arm: String
var _dir: String
var _facts: Array[Dictionary] = []
var _sword: Array[int] = []
var _familiar: Array[int] = []
var _captured := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["paired", "sword", "covered"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false)
		return
	_arm = args[0]
	_dir = args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = SketchFamiliar.FAMILY
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(roster.compile(), &"H01", &"W01", [&"", &""], slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if _arm != "sword":
		for tick: int in range(20):
			var offer := build.powers.read_offer(build.powers.earn(tick))
			if (SketchFamiliar.FAMILY in offer.options
					and build.powers.select(offer.ordinal, SketchFamiliar.FAMILY) == RunRewardQueue.Selection.APPLIED):
				break
		if build.powers.rank(SketchFamiliar.FAMILY) != 1:
			_finish(false)
			return
	build.maximum_hp = Quantity.from_count(100)
	build.start = RealmSweep.Point.new(70, 128)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = &"rhythm"
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = build.preparation.catalog_revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	_encounter = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
	var foe := WorldEnemy.Rules.new()
	foe.faction = &"fixture"
	foe.family = &"fixture/rhythm"
	foe.hp = Quantity.from_count(1000)
	foe.damage = Quantity.from_count(1)
	foe.radius = 9.0
	foe.attack_radius = 6.0
	foe.windup_ticks = 1
	foe.recovery_ticks = 1
	foe.sight = 5.0
	foe.attack_range = 5.0
	if _encounter == null or not _encounter.place_enemy(&"target", foe, RealmSweep.Point.new(126, 128)):
		_finish(false)
		return
	if _arm == "covered":
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(94, 100)
		wall.last = RealmSweep.Point.new(94, 156)
		if not floor.geometry().add_segment(&"cover", 0, wall, WorldExploration.BLOCKER, true):
			_finish(false)
			return
	_display.position = Vector2(233, 22)
	_display.scale = Vector2(2, 2)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false)
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.has("discovery"):
			_facts.append(outcome.discovery)
		if outcome.get("damage") and outcome.get("family") == SketchFamiliar.FAMILY:
			_familiar.append(tick)
		if outcome.get("damage") and outcome.get("family") == &"W01":
			_sword.append(tick)
	_display.display(_encounter.view_for(SEAT))
	if tick == 64 and DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 186:
		var ok := _facts.is_empty()
		if _arm == "paired":
			ok = (_facts.size() == 1 and _facts[0].discovery == &"W06" and _facts[0].owner == SEAT
				and _facts[0].attacks.size() == RelentlessRhythm.REQUIRED and _familiar.size() >= 3)
		elif _arm == "covered":
			ok = ok and _sword.is_empty() and _familiar.is_empty()
		if _arm != "covered":
			ok = ok and _sword == [1, 61, 121, 181]
		_finish(ok and (_captured or DisplayServer.get_name() == "headless"))


func _save() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_dir.path_join("rhythm-64.png")) == OK


func _finish(passed: bool) -> void:
	set_physics_process(false)
	print("WP21_RHYTHM ", JSON.stringify({"passed": passed, "arm": _arm, "facts": _facts, "sword": _sword,
		"familiar": _familiar}))
	get_tree().quit(0 if passed else 1)
