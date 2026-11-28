extends Node2D
## Two Sword contacts prime Lightning children in one closed tick.

const SEAT := &"player"
const RUN := &"c07-rime"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const ALPHA := &"alpha"
const BETA := &"beta"
const THIRD := &"third"

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _equipped: bool
var _flashfire: bool
var _capture: String
var _saved := true
var _receipt: Dictionary


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["rime", "lightning", "flashfire"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_equipped = args[0] == "rime"
	_flashfire = args[0] == "flashfire"
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(320, 112)
	_display.scale = Vector2(2, 2)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(320, 38)
	title.add_theme_font_size_override("font_size", 30)
	title.text = {"rime": "Conductive Rime", "lightning": "Lightning without Frost", "flashfire": "Flashfire"}[args[0]]
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	var companion := &"R05" if _equipped else (&"R04" if _flashfire else &"")
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"R02", companion], slots, {&"R04": true, &"R05": true})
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
	var target := WorldEnemy.Rules.new()
	target.faction = &"fixture"
	target.family = &"fixture/target"
	target.hp = Quantity.from_count(100)
	target.damage = Quantity.from_count(1)
	target.radius = 8.0
	target.sight = 10.0
	target.attack_range = 10.0
	target.attack_radius = 8.0
	target.windup_ticks = 1
	target.recovery_ticks = 1
	return (_encounter != null
		and _encounter.place_enemy(ALPHA, target, RealmSweep.Point.new(122, 106))
		and _encounter.place_enemy(BETA, target, RealmSweep.Point.new(122, 150))
		and _encounter.place_enemy(THIRD, target, RealmSweep.Point.new(173, 128)))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	if tick == 1:
		if not _observe(tick):
			_finish(false, "arc")
			return
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	elif tick == 4:
		_finish(_saved, "complete")


func _observe(tick: int) -> bool:
	var state := _encounter.movement_state(SEAT, 1, tick)
	if not _replica.install_scope(REALM, state):
		return false
	var body := RecipientView.pack_encounter(_encounter.view_for(SEAT), state, REALM, _encounter.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var packet := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, body))
	if _replica.receive_frame(NativeSessionFrame.read(packet, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		return false
	var view := _replica.encounter_view(SEAT, tick)
	if view == null:
		return false
	_display.display(view)
	var actors := {}
	for fighter: StarterEncounter.Fighter in view.others:
		actors[fighter.id] = [fighter.hp.native_at_scale(0), fighter.chilled]
	var arcs: Array[Array] = []
	var bursts: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombatRules.CONDUCTIVE_RIME:
			arcs.append([cue.position.y, roundi(cue.position.x + cue.heading.x * cue.reach),
				roundi(cue.position.y + cue.heading.y * cue.reach)])
		if cue.id == StarterCombatRules.FLASHFIRE:
			bursts.append([cue.position.x, cue.position.y, cue.reach])
	arcs.sort()
	_receipt = {"actors": actors, "arcs": arcs}
	if _flashfire:
		_receipt["bursts"] = bursts
	var beta_hp := 62 if _flashfire else 70
	return (actors == {ALPHA: [70, _equipped], BETA: [beta_hp, _equipped], THIRD: [88 if _equipped else 100, false]}
		and arcs == ([[106.0, 173, 128], [150.0, 173, 128]] if _equipped else [])
		and bursts == ([[122.0, 150.0, 24.0]] if _flashfire else []))


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("arcs.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C07_RIME ", JSON.stringify({"passed": passed, "stage": stage, "facts": _receipt}))
	get_tree().quit(0 if passed else 1)
