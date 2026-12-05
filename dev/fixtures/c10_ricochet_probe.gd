extends Node2D
## Read the settled projectile cue through the recipient codec while real
## P13 flights take the direct or reflected route through the encounter.

const PLAYER := &"player"
const RUN := &"c10-ricochet"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const ID := RicochetShard.FAMILY
const P15 := StarterCombatRules.SPATIAL_REACH
const HIGH_RANKS := {"rank-three": 3, "rank-four": 4, "rank-five": 5, "mutable-five": 5}
const SPATIAL_RANKS := {"spatial-base": 0, "spatial-range": 1, "spatial-edge": 5, "spatial-tie": 5,
	"spatial-late": 0, "spatial-adaptive": 3, "spatial-split": 5, "spatial-mutable": 5}

var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _arm: String
var _capture: String
var _captures: Array[int] = []
var _positions: Array[Array] = []
var _contacts: Array[Array] = []
var _splinters: Array[Array] = []
var _splinter_contacts: Array[Array] = []
var _reflected: int
var _return_hp: int
var _offset_hp: int
var _powers: RunRewardQueue
var _spatial_hp: int


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 2 or (args[0] not in ["open", "wall", "mutable", "unlearned"]
			and not HIGH_RANKS.has(args[0]) and not SPATIAL_RANKS.has(args[0]))
			or not DirAccess.dir_exists_absolute(args[1])):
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
	var cells: Array[Vector2i] = [Vector2i.ZERO]
	if SPATIAL_RANKS.has(_arm):
		_display.position = Vector2(42, 30)
		_display.scale = Vector2(1.7, 1.7)
		cells.append(Vector2i.RIGHT)
	add_child(_display)
	_display.prepare(cells, floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _assemble(floor: WorldExploration) -> bool:
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = ID
	var owned: Dictionary[StringName, bool] = {ID: true}
	if SPATIAL_RANKS.has(_arm):
		slots[1] = P15
		owned[P15] = true
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, owned)
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), PLAYER)
	var rank: int = HIGH_RANKS.get(_arm, 0 if _arm == "unlearned" else 1)
	if _arm in ["spatial-split", "spatial-mutable"]:
		rank = 5
	if build.powers == null or not _learn(build.powers, rank):
		return false
	_powers = build.powers
	if SPATIAL_RANKS.has(_arm) and not _learn(_powers, SPATIAL_RANKS[_arm], P15):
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
	if SPATIAL_RANKS.has(_arm):
		return _assemble_spatial(floor, enemy)
	if (_encounter == null or not _encounter.place_enemy(&"first", enemy, RealmSweep.Point.new(110, 152))
			or not _encounter.place_enemy(&"second", enemy, RealmSweep.Point.new(138, 166))
			or not _encounter.place_enemy(&"return", enemy, RealmSweep.Point.new(121, 191))):
		return false
	if rank == 5:
		enemy.radius = 4.0
		if not _encounter.place_enemy(&"offset", enemy, RealmSweep.Point.new(126, 177)):
			return false
	if _arm in ["wall", "mutable"] or HIGH_RANKS.has(_arm):
		var edge := RealmOutline.Edge.new()
		edge.first = RealmSweep.Point.new(156, 106)
		edge.last = RealmSweep.Point.new(156, 233)
		return floor.geometry().add_segment(&"screen", 0, edge, WorldExploration.SEALED_BLOCKER,
			_arm not in ["mutable", "mutable-five"])
	return true


func _assemble_spatial(floor: WorldExploration, enemy: WorldEnemy.Rules) -> bool:
	var first := RealmSweep.Point.new(122, 128)
	var tip := RealmSweep.Point.new(331 if _arm == "spatial-tie" else 345, 128)
	if _arm == "spatial-adaptive":
		first.x = 87
		tip = RealmSweep.Point.new(162, 155)
	if not _encounter.place_enemy(&"first", enemy, first):
		return false
	if _arm in ["spatial-split", "spatial-mutable"]:
		enemy.radius = 3.0
		var angle := RicochetShard.SPLINTER_ANGLE
		tip = RealmSweep.Point.new(310.0 - 25.0 * cos(angle), 128.0 - 25.0 * sin(angle))
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(312, 100)
		wall.last = RealmSweep.Point.new(312, 155)
		if not floor.geometry().add_segment(&"screen", 0, wall, WorldExploration.SEALED_BLOCKER, _arm == "spatial-split"):
			return false
	return _encounter.place_enemy(&"tip", enemy, tip)


static func _learn(queue: RunRewardQueue, rank: int, power: StringName = ID) -> bool:
	for step: int in range(1, 64):
		if queue.rank(power) == rank:
			return true
		var offer := queue.read_offer(queue.earn(step))
		if offer.options.has(power) and queue.select(offer.ordinal, power) != RunRewardQueue.Selection.APPLIED:
			return false
	return queue.rank(power) == rank


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect(tick):
		_finish(false, "closed-tick")
		return
	if _arm == "spatial-late" and tick == 2 and not _learn(_powers, 5, P15):
		_finish(false, "late-rank")
		return
	var view := _encounter.view_for(PLAYER)
	var packet := RecipientView.pack_encounter(view, _encounter.movement_state(PLAYER, 1, tick + 1),
		REALM, _encounter.party_statuses(), null)
	var recipient := RecipientView.read(packet)
	if recipient == null or recipient.encounter == null:
		_finish(false, "recipient")
		return
	for cue: StarterCombat.Cue in recipient.encounter.cues:
		if cue.id == RicochetShard.SPLINTER:
			_splinters.append([tick, snappedf(cue.position.x, 0.001), snappedf(cue.position.y, 0.001)])
			continue
		if cue.id != ID:
			continue
		_positions.append([tick, snappedf(cue.position.x, 0.001), snappedf(cue.position.y, 0.001),
			snappedf(cue.heading.x, 0.000001), snappedf(cue.heading.y, 0.000001)])
		if _reflected == 0 and cue.heading.x < 0.0:
			_reflected = tick
	_display.display(recipient.encounter)
	var capture_ticks := [5, 10, 12] if _arm == "rank-five" else [5, 10]
	if SPATIAL_RANKS.has(_arm):
		capture_ticks = [5, 22, 26]
	if tick in capture_ticks and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if SPATIAL_RANKS.has(_arm):
		if tick == 29:
			_spatial_hp = _encounter._kernel.actor_vitals(&"tip").hp.native_at_scale(2)
			_finish(_spatial_verdict() and (_capture.is_empty() or _captures == capture_ticks), "complete")
	elif tick == 17:
		if HIGH_RANKS.has(_arm):
			_return_hp = _encounter._kernel.actor_vitals(&"return").hp.native_at_scale(0)
			if HIGH_RANKS[_arm] == 5:
				_offset_hp = _encounter._kernel.actor_vitals(&"offset").hp.native_at_scale(0)
		_finish(_verdict() and (_capture.is_empty() or _captures == capture_ticks), "complete")


func _collect(tick: int) -> bool:
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("family") not in [ID, RicochetShard.SPLINTER]:
			continue
		if not outcome.damage or outcome.owner != PLAYER or outcome.pushed:
			return false
		var hits := _splinter_contacts if outcome.family == RicochetShard.SPLINTER else _contacts
		hits.append([outcome.target, outcome.at, tick])
	return true


func _spatial_verdict() -> bool:
	var reached := _contacts.map(func(sample: Array) -> StringName: return sample[0])
	if _arm == "spatial-split":
		return (_spatial_hp == 29125 and _reflected == 21 and _splinter_contacts.size() == 1
			and _splinter_contacts[0][0] == &"tip")
	if _arm == "spatial-mutable":
		return _spatial_hp == 30000 and _reflected == 0 and _splinters.is_empty()
	if _arm == "spatial-adaptive":
		return (_spatial_hp == 29000 and reached == [&"first", &"tip"] and not _positions.is_empty()
			and is_equal_approx(_positions[0][4], 0.258819))
	var expected := 28750 if _arm == "spatial-edge" else (29000 if _arm in ["spatial-range", "spatial-tie"] else 30000)
	return _spatial_hp == expected and reached == ([&"first"] if expected == 30000 else [&"first", &"tip"])


func _verdict() -> bool:
	var reached := _contacts.map(func(sample: Array) -> StringName: return sample[0])
	if _arm == "unlearned":
		return reached.is_empty() and _positions.is_empty() and _splinters.is_empty()
	if _arm == "mutable-five":
		return (_reflected == 0 and reached == [&"first", &"second"]
			and _return_hp == 300 and _offset_hp == 300 and _splinters.is_empty() and _splinter_contacts.is_empty())
	if _arm == "wall" or HIGH_RANKS.has(_arm):
		if (_reflected != 9 or reached != [&"first", &"second", &"return"]
				or _positions[8] != [9, 154.0, 174.0, -0.894427, 0.447214]):
			return false
		if _arm == "rank-five":
			return (_return_hp == 282 and _offset_hp == 293 and not _splinters.is_empty()
				and _splinters[0] == [9, 154.0, 174.0] and _splinter_contacts.size() == 1
				and _splinter_contacts[0][0] == &"offset")
		return (_splinters.is_empty() and _splinter_contacts.is_empty()
			and (_arm == "wall" or _return_hp == (285 if _arm == "rank-three" else 282)))
	return _reflected == 0 and reached == [&"first", &"second"]


func _save(tick: int) -> void:
	if get_viewport().get_texture().get_image().save_png(_capture.path_join("ricochet-%d.png" % tick)) == OK:
		_captures.append(tick)


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "stage": stage, "arm": _arm,
		"reflected": _reflected, "positions": _positions, "contacts": _contacts}
	if HIGH_RANKS.has(_arm):
		receipt.merge({"splinters": _splinters, "splinter_contacts": _splinter_contacts,
			"return_hp": _return_hp, "offset_hp": _offset_hp})
	if SPATIAL_RANKS.has(_arm):
		receipt.merge({"spatial_rank": _powers.rank(P15) if _powers != null else -1, "tip_hp": _spatial_hp,
			"splinters": _splinters, "splinter_contacts": _splinter_contacts})
	print("C10_RICOCHET ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
