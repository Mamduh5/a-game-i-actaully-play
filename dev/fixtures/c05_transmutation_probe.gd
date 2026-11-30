extends Node2D
## Cast through the normal input boundary after a prepared Sword has applied its runes.

const SEAT := &"player"
const RUN := &"c05-transmutation"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const DONOR := &"donor"
const RECEIVER := &"receiver"
const COVERED := &"covered"

var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _mode: String
var _capture: String
var _saved := false
var _casts: int
var _pulses: Array[int] = []
var _burns: Array[Array] = []
var _sample: Array = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["spread", "paired", "lone"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _prepare(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(184, 22)
	_display.scale = Vector2(2.0, 2.0)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _prepare(floor: WorldExploration) -> bool:
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	var frost := &"" if _mode == "lone" else &"R05"
	var hero := StarterCombatRules.ALCHEMIST
	build.preparation = RunPreparation.select(catalog, hero, &"W01", [&"R04", frost], slots,
		{hero: true, &"R04": true, &"R05": true})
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
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/transmutation"
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.sight = 5.0
	enemy.attack_range = 5.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	if _encounter == null or not _encounter.place_enemy(DONOR, enemy, RealmSweep.Point.new(120, 128)):
		return false
	if _mode != "spread":
		return true
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(80, 147)
	wall.last = RealmSweep.Point.new(184, 147)
	return (_encounter.place_enemy(RECEIVER, enemy, RealmSweep.Point.new(151, 128))
		and _encounter.place_enemy(COVERED, enemy, RealmSweep.Point.new(140, 163))
		and floor.geometry().add_segment(&"screen", 0, wall, WorldExploration.SEALED_BLOCKER, true))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	var command: PlayerCommand
	if tick in [2, 4]:
		command = PlayerCommand.new(PlayerCommand.MANUAL, 130, 128)
	elif tick == 3:
		command = PlayerCommand.new(PlayerCommand.MOVE_TO, 28, 128)
	if command != null:
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, tick, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "admission")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect():
		_finish(false, "closed-tick")
		return
	var view := _encounter.view_for(SEAT)
	_display.display(view)
	if tick == 32:
		var state := _encounter.movement_state(SEAT, 1, tick + 1)
		var packet := RecipientView.pack_encounter(view, state, REALM, _encounter.party_statuses(), null)
		var recipient := RecipientView.read(packet)
		if recipient == null or not _sample_view(recipient.encounter):
			_finish(false, "recipient")
			return
		_display.display(recipient.encounter)
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 126:
		_finish(_verdict(view) and (_capture.is_empty() or _saved), "complete")


func _collect() -> bool:
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("manual", false):
			_casts += 1
		if not outcome.get("damage", false):
			continue
		if outcome.owner != SEAT or outcome.target == COVERED:
			return false
		match outcome.family:
			CombatTransmutation.ID: _pulses.append(outcome.at)
			CombatBurn.FAMILY: _burns.append([outcome.target, outcome.at])
	return true


func _sample_view(view: StarterEncounter.View) -> bool:
	if view == null or view.manual_ready:
		return false
	var fields: Array[Array] = []
	var marks: Array[float] = []
	for cue: StarterCombat.Cue in view.cues:
		match cue.id:
			CombatTransmutation.ID: fields.append([cue.position.x, cue.reach, cue.ends])
			CombatTransmutation.MARK: marks.append(cue.position.x)
	var chilled := false
	for other: StarterEncounter.Fighter in view.others:
		if other.id == RECEIVER:
			chilled = other.chilled
	_sample = [fields, marks, chilled]
	return (fields == [[130.0, 48.0, 122]] and marks == ([120.0, 151.0] if _mode == "spread" else [120.0])
		and chilled == (_mode == "spread"))


func _verdict(view: StarterEncounter.View) -> bool:
	var still_visible := view.cues.any(func(cue: StarterCombat.Cue) -> bool:
		return cue.id in [CombatTransmutation.ID, CombatTransmutation.MARK])
	var expected_burn: Array = [[DONOR, 61], [DONOR, 121]]
	if _mode == "spread":
		expected_burn.insert(1, [RECEIVER, 92])
	return (_casts == 1 and not still_visible and _burns == expected_burn
		and _pulses == ([32, 62, 92] if _mode == "paired" else []))


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("transmutation-32.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C05_TRANSMUTATION ", JSON.stringify({"passed": passed, "arm": _mode, "stage": stage,
		"casts": _casts, "pulses": _pulses, "burns": _burns, "sample": _sample}))
	get_tree().quit(0 if passed else 1)
