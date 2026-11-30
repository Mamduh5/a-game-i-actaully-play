extends Node2D
## Four authored creature lives outside weapon reach and a controlled P02 offer.

const SEAT := &"player"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const OPPONENTS: Array[StringName] = [&"first", &"second", &"third", &"fourth"]

var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _mode: String
var _capture: String
var _saved := false
var _finishes: Array[Array] = []
var _facts: Array[Dictionary] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["learned", "unlearned"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _prepare(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(195, 43)
	_display.scale = Vector2(2, 2)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _prepare(floor: WorldExploration) -> bool:
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = SketchFamiliar.FAMILY
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if build.powers == null or (_mode == "learned" and not _learn(build.powers)):
		return false
	build.start = RealmSweep.Point.new(62, 128)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = &"wp21-companion-mastery"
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
	enemy.family = &"fixture/companion-mastery"
	enemy.hp = Quantity.from_count(8)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.sight = 3.0
	enemy.attack_range = 3.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	for i: int in OPPONENTS.size():
		if not _encounter.place_enemy(OPPONENTS[i], enemy, RealmSweep.Point.new(150.0 + 25.0 * i, 128)):
			return false
	return true


static func _learn(queue: RunRewardQueue) -> bool:
	for tick: int in range(1, 20):
		var offer := queue.read_offer(queue.earn(tick))
		if offer.options.has(SketchFamiliar.FAMILY):
			return queue.select(offer.ordinal, SketchFamiliar.FAMILY) == RunRewardQueue.Selection.APPLIED
	return false


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect(tick):
		_finish(false, "closed-tick")
		return
	_display.display(_encounter.view_for(SEAT))
	if tick == 126 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 209:
		_finish(_verdict() and (_capture.is_empty() or _saved), "complete")


func _collect(tick: int) -> bool:
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if not outcome.get("damage", false):
			continue
		if (outcome.family != SketchFamiliar.FAMILY or not outcome.eliminated
				or outcome.owner != SEAT or outcome.target not in OPPONENTS):
			return false
		_finishes.append([outcome.target, outcome.at, tick])
		if outcome.has("discovery"):
			_facts.append(outcome.discovery)
	return true


func _verdict() -> bool:
	if _mode == "unlearned":
		return _finishes.is_empty() and _facts.is_empty() and _encounter.view_for(SEAT).others.size() == 4
	if _finishes.size() != 4 or _facts.size() != 1 or not _encounter.enemies_defeated(OPPONENTS):
		return false
	var fact := _facts[0]
	if fact.discovery != &"H06" or fact.owner != SEAT or fact.source != SketchFamiliar.FAMILY or fact.finishers.size() != 3:
		return false
	for i: int in 3:
		var hit: Dictionary = fact.finishers[i]
		if ([hit.target, hit.contact_tick] != _finishes[i].slice(0, 2) or hit.target != OPPONENTS[i]
				or hit.activation != 1 + i * SketchFamiliar.PERIOD or hit.contact_tick <= hit.committed):
			return false
	return true


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("mastery-126.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("WP21_COMPANION_MASTERY ", JSON.stringify({"passed": passed, "stage": stage, "arm": _mode,
		"finishes": _finishes, "facts": _facts}))
	get_tree().quit(0 if passed else 1)
