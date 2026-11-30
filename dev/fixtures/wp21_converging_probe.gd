extends Node2D
## Normal manual input and closed discovery outcomes in a controlled encounter.

const SEAT := &"player"
const REALM := WorldTopology.OVERWORLD
const RUN := &"wp21-convergence"
const SEED := 3207
const ARMS := ["pair", "partial", "immune", "screened", "centered", "unused"]

var _arm: String
var _capture: String
var _saved := false
var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _replica := GuestReplica.new()
var _label := Label.new()
var _facts: Array[Dictionary] = []
var _reversals: Array = []
var _pulls: Array = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ARMS or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(175, 10)
	_display.scale = Vector2(2.4, 2.4)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	_label.position = Vector2(240, 36)
	_label.add_theme_font_size_override("font_size", 24)
	add_child(_label)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H05", &"W01", [&"", &""], slots, {&"H05": true})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	build.start = RealmSweep.Point.new(70, 128)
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
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/convergence"
	enemy.hp = Quantity.from_count(200)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 6.0
	enemy.sight = 180
	enemy.attack_range = 20
	enemy.attack_radius = 8
	enemy.windup_ticks = 20
	enemy.recovery_ticks = 80
	if _encounter == null or not _encounter.place_enemy(&"front", enemy, RealmSweep.Point.new(125, 128)):
		return false
	enemy.displacement_resistance = 1.0 if _arm == "immune" else (0.5 if _arm == "partial" else 0.0)
	var rear_x := 160 if _arm == "centered" else 195
	if not _encounter.place_enemy(&"rear", enemy, RealmSweep.Point.new(rear_x, 128)):
		return false
	if _arm == "screened":
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(178, 97)
		wall.last = RealmSweep.Point.new(178, 159)
		return floor.geometry().add_segment(&"screen", 0, wall, WorldExploration.SEALED_BLOCKER, true)
	return true


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 2 and _arm != "unused":
		var command := PlayerCommand.new(PlayerCommand.MANUAL, 160, 128)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "input")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "closure")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("family") == StarterCombatRules.SINGULARITY:
			if outcome.get("damage"):
				_reversals.append([tick, outcome.target])
			elif outcome.get("pushed"):
				_pulls.append([tick, outcome.target])
			if outcome.has("discovery"):
				_facts.append(outcome.discovery)
	var view := _read_view(tick)
	if view == null:
		_finish(false, "view")
		return
	_display.display(view)
	_label.text = "Converging Force  /  %s" % ("Qualified" if not _facts.is_empty() else "Tracking")
	if tick == 8 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 30:
		_finish(_matches() and (_capture.is_empty() or _saved), "complete")


func _matches() -> bool:
	if _arm == "unused":
		return _facts.is_empty() and _pulls.is_empty() and _reversals.is_empty()
	if [2, &"front"] not in _pulls or [26, &"front"] not in _reversals:
		return false
	if _arm not in ["pair", "partial"]:
		return _facts.is_empty() and _pulls.size() == 1
	if _facts.size() != 1 or _pulls.size() != 2 or _reversals.size() != 2:
		return false
	var fact := _facts[0]
	if (fact.discovery != &"W08" or fact.activation != 2 or fact.owner != SEAT
			or fact.center != [160.0, 128.0] or fact.source != StarterCombatRules.SINGULARITY):
		return false
	var bodies := {fact.first[0]: fact.first, fact.second[0]: fact.second}
	return (_body_matches(bodies.get(&"front", []), 125.0, 145.8)
		and _body_matches(bodies.get(&"rear", []), 195.0, 184.6 if _arm == "partial" else 174.2))


static func _body_matches(body: Array, start_x: float, finish_x: float) -> bool:
	return (body.size() == 6 and body[1] == 1 and body[2] == start_x and body[3] == 128.0
		and is_equal_approx(body[4], finish_x) and body[5] == 128.0)


func _read_view(tick: int) -> StarterEncounter.View:
	var state := _encounter.movement_state(SEAT, 1, tick)
	if tick == 1 and not _replica.install_scope(REALM, state):
		return null
	var body := RecipientView.pack_encounter(_encounter.view_for(SEAT), state, REALM, _encounter.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var packet := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, body))
	if _replica.receive_frame(NativeSessionFrame.read(packet, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		return null
	return _replica.encounter_view(SEAT, tick)


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("convergence.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("WP21_CONVERGING ", JSON.stringify({"passed": passed, "stage": stage, "arm": _arm,
		"pulls": _pulls, "reversals": _reversals, "facts": _facts}))
	get_tree().quit(0 if passed else 1)
