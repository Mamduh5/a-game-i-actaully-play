extends Node2D
## Use the normal movement and automatic attack entry. One labeled control
## stages an authoritative hostile shove while the player stands still.

const PLAYER := &"player"
const FRONT := &"front"
const REAR := &"rear"
const RUN := &"c10-momentum-charge"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const ID := MomentumCharge.ID
const MILESTONES := {"reserve": 3, "rank-four": 4, "flow": 5}
const ARMS := ["rank-one", "rank-two", "idle", "blocked", "forced", "decay", "unlearned",
	"reserve", "rank-four", "flow"]

var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _arm: String
var _capture: String
var _scopes: Array[Array] = []
var _wave_hits: Array[Array] = []
var _sword_hits: Array[int] = []
var _first_full: int
var _wave_at: int
var _captured_meter := false
var _captured_wave := false
var _release_charge: float
var _later_motion: Array = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ARMS or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_capture = args[1] if DisplayServer.get_name() != "headless" else ""
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [PLAYER])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(164, 12)
	_display.scale = Vector2(2.5, 2.5)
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
	var rank: int = MILESTONES.get(_arm, 2 if _arm == "rank-two" else 1)
	if build.powers == null or (_arm != "unlearned" and not _learn(build.powers, rank)):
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
	enemy.family = &"fixture/momentum-charge"
	enemy.hp = Quantity.from_count(100)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 6.0
	enemy.sight = 3.0
	enemy.attack_range = 3.0
	enemy.attack_radius = 6.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	if (_encounter == null or not _encounter.place_enemy(FRONT, enemy, RealmSweep.Point.new(135, 219))
			or not _encounter.place_enemy(REAR, enemy, RealmSweep.Point.new(188, 230))):
		return false
	if _arm != "blocked":
		return true
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(35, 142)
	wall.last = RealmSweep.Point.new(90, 142)
	return floor.geometry().add_segment(&"screen", 0, wall, WorldExploration.SEALED_BLOCKER, true)


static func _learn(queue: RunRewardQueue, rank: int) -> bool:
	for at: int in range(1, 20):
		if queue.rank(ID) == rank:
			return true
		var offer := queue.read_offer(queue.earn(at))
		if offer.options.has(ID) and queue.select(offer.ordinal, ID) != RunRewardQueue.Selection.APPLIED:
			return false
	return false


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _stage(tick) or not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect(tick):
		_finish(false, "closed-tick")
		return
	var view := _encounter.view_for(PLAYER)
	var motion := _encounter.movement_state(PLAYER, 1, tick + 1)
	var packet := RecipientView.pack_encounter(view, motion, REALM, _encounter.party_statuses(), null)
	var recipient := RecipientView.read(packet)
	if recipient == null or recipient.encounter == null:
		_finish(false, "recipient")
		return
	view = recipient.encounter
	_display.display(view)
	var charge := 0.0
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == MomentumCharge.METER:
			charge = cue.radius
			if charge == 1.0 and _first_full == 0:
				_first_full = tick
		if cue.id == ID and _wave_at == 0:
			_wave_at = tick
			if not _capture.is_empty():
				RenderingServer.frame_post_draw.connect(_save.bind("wave.png"), CONNECT_ONE_SHOT)
	if tick in [30, 39, 60, 115]:
		_scopes.append([tick, snappedf(view.player.at.y, 0.001), snappedf(charge, 0.0001)])
	if tick == 39 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind("meter.png"), CONNECT_ONE_SHOT)
	if MILESTONES.has(_arm):
		if tick == _wave_at:
			_release_charge = charge
		if tick in [69, 75]:
			_later_motion.append([tick, snappedf(view.player.at.x, 0.001), snappedf(motion.speed, 0.001)])
	if tick == 121:
		_finish(_verdict() and (_capture.is_empty() or (_captured_meter and (_wave_at == 0 or _captured_wave))), "complete")


func _stage(tick: int) -> bool:
	if tick == 1 and _arm not in ["idle", "forced"]:
		var motion := PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 159 if _arm == "decay" else 207)
		var intent := RunIntent.new(RUN, 1, REALM, PLAYER, tick, 1, motion.action, motion)
		return _encounter.submit(PLAYER, intent) == RunAuthority.Admission.QUEUED
	if tick == 70 and MILESTONES.has(_arm):
		var motion := PlayerCommand.new(PlayerCommand.MOVE_TO, 20, 207)
		var intent := RunIntent.new(RUN, 1, REALM, PLAYER, tick, 2, motion.action, motion)
		return _encounter.submit(PLAYER, intent) == RunAuthority.Admission.QUEUED
	if tick != 2 or _arm != "forced":
		return true
	var action := CombatAction.new()
	action.source = FRONT
	action.source_life = 1
	action.family = &"fixture/forced-move"
	action.displacement = RealmSweep.Point.new(0, 79)
	action.origin = CombatOrigin.new()
	action.origin.provenance = CombatOrigin.Provenance.SPAWN
	action.origin.owner = FRONT
	action.origin.activation = 1
	action.origin.committed_at = CombatInstant.at_tick(tick)
	var part := CombatAction.Component.new()
	part.base = Quantity.from_count(1)
	action.components = [part]
	var floor := _encounter._geometry
	var contacts := floor.certify_circle_snapshot(REALM, floor.circle_center(PLAYER, 0), 0.0, StarterEncounter.PLAYER_BODY)
	return (contacts != null and contacts.contacts.size() == 1
		and _encounter._kernel.commit_for_target(action, REALM, tick, contacts.contacts[0], 1, true) == CombatRootQueue.Result.ACCEPTED)


func _collect(tick: int) -> bool:
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("family") == &"W01" and outcome.get("damage"):
			_sword_hits.append(tick)
		elif outcome.get("family") == ID:
			if not outcome.damage or outcome.owner != PLAYER or outcome.pushed:
				return false
			_wave_hits.append([outcome.target, outcome.at, tick])
	return true


func _verdict() -> bool:
	var rear_hp: int = _encounter._kernel.actor_vitals(REAR).hp.native_at_scale(0)
	if MILESTONES.has(_arm):
		var targets := _wave_hits.map(func(hit: Array) -> StringName: return hit[0])
		var capacity := 48.0 if _arm == "reserve" else 42.0
		var boost := 1.10 if _arm == "flow" else 1.0
		return (targets == [FRONT, REAR] and _first_full > 0 and _first_full < _wave_at
			and not _sword_hits.is_empty() and _wave_at == _sword_hits[0]
			and rear_hp == (78 if _arm == "reserve" else 74)
			and absf(_release_charge - 18.0 / capacity) < 0.0001 and _later_motion.size() == 2
			and absf(_later_motion[0][2] - 100.0 * boost) < 0.001
			and absf(_later_motion[1][1] - (62.0 - 10.0 * boost)) < 0.001)
	if _arm in ["rank-one", "rank-two"]:
		var targets := _wave_hits.map(func(hit: Array) -> StringName: return hit[0])
		return (_sword_hits.size() == 2 and targets == [FRONT, REAR] and _first_full > 0
			and _first_full < _sword_hits[0] and _wave_at == _sword_hits[0]
			and rear_hp == (82 if _arm == "rank-one" else 78) and _scopes[1][2] == 1.0)
	if not _wave_hits.is_empty() or _first_full != 0 or _wave_at != 0 or rear_hp != 100:
		return false
	match _arm:
		"forced", "unlearned": return _scopes[2][1] == 207.0 and not _sword_hits.is_empty()
		"decay": return _scopes[1][2] > _scopes[2][2] and _scopes[2][2] > 0.0 and _scopes[3][2] == 0.0
	return _scopes[2][1] == 128.0 and _sword_hits.is_empty()


func _save(name: String) -> void:
	if get_viewport().get_texture().get_image().save_png(_capture.path_join(name)) != OK:
		return
	if name == "meter.png":
		_captured_meter = true
	else:
		_captured_wave = true


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "arm": _arm, "stage": stage, "full": _first_full,
		"wave": _wave_at, "samples": _scopes, "wave_hits": _wave_hits, "sword_hits": _sword_hits}
	if MILESTONES.has(_arm):
		receipt["release_charge"] = snappedf(_release_charge, 0.0001)
		receipt["motion"] = _later_motion
	print("C10_MOMENTUM_CHARGE ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
