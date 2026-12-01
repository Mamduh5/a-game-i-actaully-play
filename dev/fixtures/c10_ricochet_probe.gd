extends Node2D
## Read the settled projectile cue through the recipient codec while real
## P13 flights take the direct or reflected route through the encounter.

const PLAYER := &"player"
const RUN := &"c10-ricochet"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const ID := RicochetShard.FAMILY

var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _arm: String
var _capture: String
var _captures: Array[int] = []
var _positions: Array[Array] = []
var _contacts: Array[Array] = []
var _reflected: int


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["open", "wall", "mutable", "unlearned"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_capture = args[1] if DisplayServer.get_name() != "headless" else ""
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [PLAYER])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(122, 4)
	_display.scale = Vector2(2.6, 2.6)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _assemble(floor: WorldExploration) -> bool:
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = ID
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {ID: true})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), PLAYER)
	if build.powers == null or (_arm != "unlearned" and not _learn(build.powers)):
		return false
	build.start = RealmSweep.Point.new(62, 128)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = RUN
	setup.authority_id = PLAYER
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {PLAYER: REALM}
	_encounter = StarterEncounter.assemble(setup, PLAYER, floor, {PLAYER: build})
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/ricochet"
	enemy.hp = Quantity.from_count(300)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 7.0
	enemy.sight = 3.0
	enemy.attack_range = 3.0
	enemy.attack_radius = 7.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	if (_encounter == null or not _encounter.place_enemy(&"first", enemy, RealmSweep.Point.new(110, 152))
			or not _encounter.place_enemy(&"second", enemy, RealmSweep.Point.new(138, 166))
			or not _encounter.place_enemy(&"return", enemy, RealmSweep.Point.new(121, 191))):
		return false
	if _arm in ["wall", "mutable"]:
		var edge := RealmOutline.Edge.new()
		edge.first = RealmSweep.Point.new(156, 106)
		edge.last = RealmSweep.Point.new(156, 233)
		return floor.geometry().add_segment(&"screen", 0, edge, WorldExploration.SEALED_BLOCKER, _arm == "wall")
	return true


static func _learn(queue: RunRewardQueue) -> bool:
	for step: int in range(1, 20):
		var offer := queue.read_offer(queue.earn(step))
		if offer.options.has(ID):
			return queue.select(offer.ordinal, ID) == RunRewardQueue.Selection.APPLIED
	return false


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect(tick):
		_finish(false, "closed-tick")
		return
	var view := _encounter.view_for(PLAYER)
	var packet := RecipientView.pack_encounter(view, _encounter.movement_state(PLAYER, 1, tick + 1),
		REALM, _encounter.party_statuses(), null)
	var recipient := RecipientView.read(packet)
	if recipient == null or recipient.encounter == null:
		_finish(false, "recipient")
		return
	for cue: StarterCombat.Cue in recipient.encounter.cues:
		if cue.id != ID:
			continue
		_positions.append([tick, snappedf(cue.position.x, 0.001), snappedf(cue.position.y, 0.001),
			snappedf(cue.heading.x, 0.000001), snappedf(cue.heading.y, 0.000001)])
		if _reflected == 0 and cue.heading.x < 0.0:
			_reflected = tick
	_display.display(recipient.encounter)
	if tick in [5, 10] and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 17:
		_finish(_verdict() and (_capture.is_empty() or _captures == [5, 10]), "complete")


func _collect(tick: int) -> bool:
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("family") != ID:
			continue
		if not outcome.damage or outcome.owner != PLAYER or outcome.pushed:
			return false
		_contacts.append([outcome.target, outcome.at, tick])
	return true


func _verdict() -> bool:
	var reached := _contacts.map(func(sample: Array) -> StringName: return sample[0])
	if _arm == "unlearned":
		return reached.is_empty() and _positions.is_empty()
	if _arm == "wall":
		return (_reflected == 9 and reached == [&"first", &"second", &"return"]
			and _positions[8] == [9, 154.0, 174.0, -0.894427, 0.447214])
	return _reflected == 0 and reached == [&"first", &"second"]


func _save(tick: int) -> void:
	if get_viewport().get_texture().get_image().save_png(_capture.path_join("ricochet-%d.png" % tick)) == OK:
		_captures.append(tick)


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C10_RICOCHET ", JSON.stringify({"passed": passed, "stage": stage, "arm": _arm,
		"reflected": _reflected, "positions": _positions, "contacts": _contacts}))
	get_tree().quit(0 if passed else 1)
