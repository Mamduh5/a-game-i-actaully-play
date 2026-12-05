extends Node2D
## Observe real Sword and familiar damage and the same-tick reaction from
## the closed host encounter, then check its visibility through the codec.

const SEAT := &"player"
const TARGET := &"target"
const NEARBY := &"nearby"
const RUN := &"c10-converging-strikes"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const ID := CombatConvergence.ID
const ARMS := ["rank-one", "rank-two", "sword-only", "unlearned", "covered"]
const HIGH_RANKS := {"rank-three": 3, "rank-four": 4, "rank-five": 5}

var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _arm: String
var _capture: String
var _saved := false
var _sword: Array[int] = []
var _darts: Array[int] = []
var _bursts: Array[int] = []
var _shocks: Array[int] = []
var _manual: Array[int] = []
var _cue: bool
var _shock_cue: bool
var _hp: int
var _nearby_hp: int


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or (args[0] not in ARMS and not HIGH_RANKS.has(args[0])) or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_capture = args[1] if DisplayServer.get_name() != "headless" else ""
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(195, 27)
	_display.scale = Vector2(2.3, 2.3)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _assemble(floor: WorldExploration) -> bool:
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = ID
	slots[1] = SketchFamiliar.FAMILY
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {ID: true})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	var rank := 0 if _arm == "unlearned" else (2 if _arm == "rank-two" else 1)
	rank = HIGH_RANKS.get(_arm, rank)
	if (build.powers == null or not _learn(build.powers, ID, rank)
			or not _learn(build.powers, SketchFamiliar.FAMILY, 0 if _arm == "sword-only" else 1)):
		return false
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
	enemy.family = &"fixture/converging-strikes"
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 10.0
	enemy.sight = 5.0
	enemy.attack_range = 5.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	if _encounter == null or not _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(126, 128)):
		return false
	if HIGH_RANKS.has(_arm):
		enemy.radius = 4.0
		return _encounter.place_enemy(NEARBY, enemy, RealmSweep.Point.new(165, 128))
	if _arm != "covered":
		return true
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(94, 102)
	wall.last = RealmSweep.Point.new(94, 154)
	return floor.geometry().add_segment(&"cover", 0, wall, WorldExploration.SEALED_BLOCKER, true)


static func _learn(queue: RunRewardQueue, id: StringName, rank: int) -> bool:
	for tick: int in range(20):
		if queue.rank(id) == rank:
			return true
		var offer := queue.read_offer(queue.earn(tick))
		if offer.options.has(id) and queue.select(offer.ordinal, id) != RunRewardQueue.Selection.APPLIED:
			return false
	return queue.rank(id) == rank


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if _arm == "rank-five" and tick == 10:
		var cast := PlayerCommand.new(PlayerCommand.MANUAL, 126, 128)
		if _encounter.submit(SEAT, RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, cast.action, cast)) != RunAuthority.Admission.QUEUED:
			_finish(false, "cast")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect(tick):
		_finish(false, "closed-tick")
		return
	var view := _encounter.view_for(SEAT)
	if tick == 7:
		var movement := _encounter.movement_state(SEAT, 1, tick + 1)
		var packet := RecipientView.pack_encounter(view, movement, REALM, _encounter.party_statuses(), null)
		var scope := RecipientView.read(packet)
		if scope == null or scope.encounter == null:
			_finish(false, "recipient")
			return
		view = scope.encounter
		_cue = view.cues.any(func(cue: StarterCombat.Cue) -> bool:
			return cue.id == ID and cue.position.x == 126 and cue.position.y == 128)
		_shock_cue = view.cues.any(func(cue: StarterCombat.Cue) -> bool:
			return (cue.id == CombatConvergence.SHOCK and cue.position.x == 126 and cue.position.y == 128
				and cue.reach == CombatConvergence.SHOCK_RADIUS))
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	_display.display(view)
	if tick == 130:
		_hp = _encounter._kernel.actor_vitals(TARGET).hp.native_at_scale(0)
		if HIGH_RANKS.has(_arm):
			_nearby_hp = _encounter._kernel.actor_vitals(NEARBY).hp.native_at_scale(0)
		_finish(_verdict() and (_capture.is_empty() or _saved), "complete")


func _collect(tick: int) -> bool:
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if not outcome.get("damage", false):
			continue
		if outcome.owner == SEAT and outcome.target == NEARBY and outcome.family == CombatConvergence.SHOCK:
			_shocks.append(tick)
			continue
		if outcome.owner != SEAT or outcome.target != TARGET:
			return false
		match outcome.family:
			&"W01": _sword.append(tick)
			SketchFamiliar.FAMILY: _darts.append(tick)
			ID: _bursts.append(tick)
			StarterCombatRules.SIPHON: _manual.append(tick)
	return true


func _verdict() -> bool:
	if _shock_cue != HIGH_RANKS.has(_arm):
		return false
	if _arm == "covered":
		return _sword.is_empty() and _darts.is_empty() and _bursts.is_empty() and not _cue and _hp == 400
	if _sword != [1, 61, 121]:
		return false
	if _arm == "sword-only":
		return _darts.is_empty() and _bursts.is_empty() and not _cue and _hp == 340
	if _darts != [5, 67, 127]:
		return false
	if _arm == "unlearned":
		return _bursts.is_empty() and not _cue and _hp == 316
	if HIGH_RANKS.has(_arm):
		if not _cue or _shocks != [5, 127] or _nearby_hp != (384 if _arm == "rank-three" else 380):
			return false
		if _arm == "rank-five":
			return _manual == [10] and _bursts == [5, 10, 127] and _hp == 222
		return _bursts == [5, 127] and _hp == (284 if _arm == "rank-three" else 276)
	return _bursts == [5, 127] and _cue and _hp == (292 if _arm == "rank-one" else 284)


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("convergence-7.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "stage": stage, "arm": _arm,
		"sword": _sword, "darts": _darts, "bursts": _bursts, "cue": _cue, "hp": _hp}
	if HIGH_RANKS.has(_arm):
		receipt.merge({"shocks": _shocks, "shock_cue": _shock_cue, "nearby_hp": _nearby_hp, "manual": _manual})
	print("C10_CONVERGING_STRIKES ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
