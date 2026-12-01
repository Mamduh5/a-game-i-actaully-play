extends Node2D
## The normal starter encounter settles movement, weapon hits and hostile releases.

const SEAT := &"player"
const TARGET := &"striker"
const RUN := &"wp21-unbroken-motion"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const HEROES := {
	"undying": &"H01", "acrobat": &"H02", "conductor": &"H03", "vault": &"H02",
	"stationary": &"H01", "safe": &"H01", "covered": &"H01", "no-hit": &"H01",
}

var _arm: String
var _capture: String
var _display := StarterEncounterView.new()
var _encounter: StarterEncounter
var _geometry: RealmGeometry
var _strikes: Array[int] = []
var _incoming: Array[int] = []
var _facts: Array[Dictionary] = []
var _poses: Array[Array] = []
var _captures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not HEROES.has(args[0]) or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	if DisplayServer.get_name() != "headless":
		_capture = args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(225, 28)
	_display.scale = Vector2(2, 2)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], _geometry, [], Vector2(-200, -200), Vector2(-200, -200))


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(roster.compile(), HEROES[_arm], &"W01", [&"", &""], slots, {})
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
	setup.catalog_revision = build.preparation.catalog_revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	_geometry = floor.geometry()
	_encounter = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
	var foe := WorldEnemy.Rules.new()
	foe.faction = &"fixture"
	foe.family = &"fixture/committed_strike"
	if _arm != "safe":
		foe.foes = [WorldEnemy.PARTY]
	foe.hp = Quantity.from_count(400)
	foe.damage = Quantity.from_count(4)
	foe.radius = 8.0
	foe.sight = 150.0
	foe.attack_range = 140.0
	foe.attack_radius = 22.0
	foe.windup_ticks = 30
	foe.recovery_ticks = 30
	foe.ground_only = true
	var x := 160.0 if _arm == "no-hit" else 116.0
	return _encounter != null and _encounter.place_enemy(TARGET, foe, RealmSweep.Point.new(x, 128))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if (not _arrange_cover(tick) or not _submit(tick)
			or not _encounter.close_tick() or not _encounter.fault().is_empty()):
		_finish(false, "tick")
		return
	for row: Dictionary in _encounter.closed_result().outcomes:
		var fact: Variant = row.get("discovery")
		if fact is Dictionary and fact.get("discovery") == UnbrokenMotion.ID:
			_facts.append(fact)
		if not row.get("damage", false):
			continue
		if row.get("owner") == SEAT and row.get("family") == &"W01":
			_strikes.append(tick)
		elif row.get("target") == SEAT and row.get("owner") == TARGET:
			_incoming.append(tick)
	var view := _encounter.view_for(SEAT)
	if tick in [1, 31, 61, 91]:
		_poses.append([tick, snappedf(view.player.at.y, 0.001)])
	_display.display(view)
	if not _capture.is_empty() and tick in [18, 91]:
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 110:
		_finish(_verdict() and (_capture.is_empty() or _captures == 2), "complete")


func _submit(tick: int) -> bool:
	if _arm == "stationary" or tick not in [2, 62]:
		return true
	var action := PlayerCommand.MANUAL if _arm == "vault" and tick == 2 else PlayerCommand.MOVE_TO
	var command := PlayerCommand.new(action, 62, 174 if tick == 2 else 128)
	var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1 if tick == 2 else 2, action, command)
	return _encounter.submit(SEAT, intent) == RunAuthority.Admission.QUEUED


func _arrange_cover(tick: int) -> bool:
	if _arm != "covered":
		return true
	if tick in [30, 90]:
		var panel := RealmOutline.Edge.new()
		panel.first = RealmSweep.Point.new(90, 105)
		panel.last = RealmSweep.Point.new(90, 178)
		return _geometry.add_segment(&"screen", 0, panel, WorldExploration.SEALED_BLOCKER, false)
	return tick not in [32, 92] or _geometry.remove_mutable(&"screen", 0)


func _verdict() -> bool:
	var tracker := _encounter._seats[SEAT].unbroken_motion
	if _arm in ["undying", "acrobat", "conductor"]:
		return (_facts.size() == 1 and _facts[0].verified_at == 91 and _facts[0].owner == SEAT
			and _facts[0].evasions.size() == 2 and _facts[0].strikes.size() == 2
			and _facts[0].distance >= 90 * WorldActivity.GROUND_DISTANCE_SCALE
			and _strikes == [1, 61] and _incoming.is_empty() and tracker == null)
	if not _facts.is_empty() or tracker == null:
		return false
	if _arm == "stationary":
		return _strikes == [1, 61] and _incoming == [31, 91] and tracker._evasions.is_empty()
	if _arm == "no-hit":
		return _strikes.is_empty() and _incoming.is_empty() and tracker._evasions.size() == 2
	if _arm == "vault":
		return _strikes == [1, 69] and _poses[1][1] == 192.0 and _incoming.is_empty() and tracker._evasions.size() == 1
	return _strikes == [1, 61] and _incoming.is_empty() and tracker._evasions.is_empty()


func _save(tick: int) -> void:
	if get_viewport().get_texture().get_image().save_png(_capture.path_join("motion-%d.png" % tick)) == OK:
		_captures += 1


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var evasions := -1
	if _encounter != null:
		var tracker := _encounter._seats[SEAT].unbroken_motion
		evasions = tracker._evasions.size() if tracker != null else _facts[0].evasions.size()
	print("WP21_UNBROKEN_MOTION ", JSON.stringify({"passed": passed, "stage": stage, "arm": _arm,
		"facts": _facts, "strikes": _strikes, "incoming": _incoming, "poses": _poses, "evasions": evasions}))
	get_tree().quit(0 if passed else 1)
