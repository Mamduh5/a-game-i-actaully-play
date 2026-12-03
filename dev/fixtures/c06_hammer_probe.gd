extends Node2D
## Exercise Warhammer through a real encounter and its scoped guest view.

const SEAT := &"player"
const REALM := WorldTopology.OVERWORLD
const RUN := &"c06-hammer"
const SEED := 3207
const FRONT := &"front"
const RIM := &"rim"
const ABOVE := &"above"
const CRATE := &"crate"
const RECEIVER := &"receiver"
const CRATE_START_Y := 182.0

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _stage := StarterEncounterView.new()
var _mode: String
var _capture_dir: String
var _saved := true
var _launches: Array[int] = []
var _hits: Array[Array] = []
var _radii: Array[float] = []
var _object_steps: Array[Array] = []
var _impacts: Array[Array] = []
var _visible_crate := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["plain", "force", "screen", "miss",
			"pillar", "pillar-cover", "pillar-tip-cover", "pillar-force", "crate-contact", "crate-cover"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_capture_dir = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_stage.position = Vector2(320, 112)
	_stage.scale = Vector2(2, 2)
	add_child(_stage)
	_stage.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(320, 38)
	title.add_theme_font_size_override("font_size", 30)
	title.text = {"plain": "Warhammer / Crushing Shockwave", "force": "Warhammer / Equipped Force",
		"screen": "Warhammer / Stone screen", "miss": "Warhammer / Committed miss",
		"pillar": "Warhammer / Fallen Pillar", "pillar-cover": "Fallen Pillar / Cover",
		"pillar-tip-cover": "Fallen Pillar / Covered tip", "pillar-force": "Fallen Pillar / Equipped Force",
		"crate-contact": "Warhammer / Crate impact", "crate-cover": "Warhammer / Crate behind cover"}[_mode]
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	if _mode == "screen":
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(155, 96)
		wall.last = RealmSweep.Point.new(155, 182)
		if not floor.geometry().add_segment(&"screen", 0, wall, WorldExploration.BLOCKER, false):
			return false
	if _mode in ["pillar-cover", "pillar-tip-cover"]:
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(110, 156)
		wall.last = RealmSweep.Point.new(122 if _mode == "pillar-tip-cover" else 193, 156)
		if not floor.geometry().add_segment(&"screen", 0, wall, WorldExploration.BLOCKER, false):
			return false
	if _mode == "crate-cover":
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(96, 156)
		wall.last = RealmSweep.Point.new(118, 156)
		if not floor.geometry().add_segment(&"screen", 0, wall, WorldExploration.BLOCKER, false):
			return false
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	var rune := &"R03" if _mode in ["force", "pillar-force"] else &""
	build.preparation = RunPreparation.select(catalog, &"H01", &"W05", [rune, &""], slots, {&"W05": true})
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
	var above := target.copy()
	above.ground_reachable = false
	if _mode.begins_with("crate"):
		var receiver := target.copy()
		receiver.effective_mass = 8.0
		receiver.displacement_resistance = 1.0
		if (_encounter == null or not _encounter.place_enemy(RECEIVER, receiver, RealmSweep.Point.new(107, 199.2))
				or not _encounter.place_object(CRATE, &"loose_crate", RealmSweep.Point.new(107, CRATE_START_Y))):
			return false
	return (_encounter != null and _encounter.place_enemy(FRONT, target, RealmSweep.Point.new(117, 128))
		and _encounter.place_enemy(RIM, target, RealmSweep.Point.new(185, 128))
		and _encounter.place_enemy(ABOVE, above, RealmSweep.Point.new(111, 112))
		and (not _mode.begins_with("pillar") or _encounter.place_object(&"pillar", &"fallen_pillar",
			RealmSweep.Point.new(150, 185))))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 2:
		var move := PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 185)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, move.action, move)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "move")
			return
		if _mode == "miss" and not _encounter._geometry.commit_circle_pose(FRONT, 0, RealmSweep.Point.new(235, 128)):
			_finish(false, "opposing sample")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("weapon") == &"W05":
			_launches.append(tick)
		if outcome.get("family") == &"W05":
			_hits.append([tick, outcome.stage, outcome.target, outcome.damage, outcome.pushed])
		if outcome.get("family") == &"object_impact":
			_impacts.append([tick, outcome.owner, outcome.target, outcome.damage])
	var object := CRATE if _mode.begins_with("crate") else &"pillar"
	if _mode.begins_with("crate") or _mode.begins_with("pillar"):
		var at := _encounter._geometry.circle_center(object, 0)
		if at == null:
			_finish(false, "object pose")
			return
		_object_steps.append([tick, at.x, at.y])
	var view := _scoped_view(tick)
	if view == null:
		_finish(false, "scope")
		return
	for cue: StarterCombat.Cue in view.cues:
		if cue.id in [&"W05", StarterWeapon.HAMMER_FRONT] and (cue.position.x != 107.0 or cue.position.y != 128.0):
			_finish(false, "anchor")
			return
		if cue.id == StarterWeapon.HAMMER_FRONT:
			_radii.append(cue.reach)
		if cue.id == WorldObjectField.OBJECT_CUE and _mode.begins_with("crate") and cue.position.y > CRATE_START_Y:
			_visible_crate = true
	_stage.display(view)
	if tick in [9, 19, 23, 30] and not _capture_dir.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 33:
		_finish(_verify(view), "settlement")


func _scoped_view(tick: int) -> StarterEncounter.View:
	var state := _encounter.movement_state(SEAT, 1, tick)
	if tick == 1 and not _replica.install_scope(REALM, state):
		return null
	var bytes := RecipientView.pack_encounter(_encounter.view_for(SEAT), state, REALM, _encounter.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var frame := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, bytes))
	if _replica.receive_frame(NativeSessionFrame.read(frame, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		return null
	return _replica.encounter_view(SEAT, tick)


func _verify(view: StarterEncounter.View) -> bool:
	if _mode.begins_with("crate"):
		return _verify_crate(view)
	var forced := _mode in ["force", "pillar-force"]
	var missed := _mode == "miss"
	var screened := _mode == "screen"
	var expected: Array[Array] = []
	if not missed:
		expected.append([19, "impact", FRONT, true, forced])
		expected.append([23 if forced else 21, "shockwave", FRONT, true, true])
	if not screened:
		expected.append([27, "shockwave", RIM, true, true])
	return (_saved and _verify_object() and _launches == [1] and _hits == expected
		and _sample(FRONT) == ([235.0, 100] if missed else [177.0 if forced else 137.0, 64])
		and _sample(RIM) == ([185.0, 100] if screened else [225.0 if forced else 205.0, 92])
		and _sample(ABOVE) == [111.0, 100] and view.player.at.y > 177.0
		and _encounter.movement_acknowledgement(SEAT) == 1 and _finished_cues(view)
		and _radii == [10.0, 20.0, 30.0, 40.0, 50.0, 60.0, 70.0, 80.0, 90.0, 100.0, 110.0])


func _verify_crate(view: StarterEncounter.View) -> bool:
	if (not _saved or _launches != [1] or _object_steps.size() != 33
			or _encounter.movement_acknowledgement(SEAT) != 1 or view.player.at.y <= 177.0):
		return false
	var y: float = _object_steps.back()[2]
	var body := _encounter._objects._placed[CRATE].momentum
	if _mode == "crate-cover":
		return (body._influences.is_empty() and _impacts.is_empty() and not _visible_crate
			and _object_steps.all(func(row: Array) -> bool: return row[2] == CRATE_START_Y)
			and _sample(RECEIVER)[1] == 100)
	if body._influences.size() != 1 or _impacts.size() != 1:
		return false
	var entry: WorldMomentum.Influence = body._influences.values()[0]
	return (y > CRATE_START_Y and _visible_crate and _impacts[0].slice(1) == [SEAT, RECEIVER, true]
		and entry.origin.owner == SEAT and entry.origin.activation == 1 and entry.origin.committed_at.tick == 1
		and _hits.all(func(row: Array) -> bool: return row[2] != RECEIVER) and _sample(RECEIVER)[1] == 99)


func _verify_object() -> bool:
	if _object_steps.is_empty():
		return not _mode.begins_with("pillar")
	var body := _encounter._objects._placed[&"pillar"].momentum
	if _mode == "pillar-cover":
		return body._influences.is_empty() and _object_steps.all(func(row: Array) -> bool:
			return row[1] == 150.0 and row[2] == 185.0)
	var dx := 43.0 if _mode == "pillar-tip-cover" else 21.0
	var first_step := 25 if _mode == "pillar-tip-cover" else 24
	if body._influences.size() != 1 or _object_steps[first_step - 2] != [first_step - 1, 150.0, 185.0]:
		return false
	var entry: WorldMomentum.Influence = body._influences.values()[0]
	var speed := (40.0 if _mode == "pillar-force" else 20.0) * (1.0 - WorldObjectField.TICK_RETENTION)
	var scale := speed * 0.48 / (9.5 * sqrt(dx * dx + 57.0 * 57.0))
	var radius := float((first_step - 21) * 10)
	var reached := RealmCircleTime.new().measure_expanding_front(RealmSweep.Point.new(107, 128),
		radius, radius + 10.0, RealmSweep.Point.new(107.0 + dx, 185.0), 22.0)
	if reached.outcome != RealmCircleTime.Result.HIT:
		return false
	var first := _object_steps[first_step - 1]
	var next := _object_steps[first_step]
	var remaining := 1.0 - reached.latest
	return (entry.origin.owner == SEAT and entry.origin.activation == 1 and
		absf(first[1] - (150.0 + scale * dx * remaining)) < 0.000001 and
		absf(first[2] - (185.0 + scale * 57.0 * remaining)) < 0.000001 and
		absf(next[1] - (first[1] + scale * dx * WorldObjectField.TICK_RETENTION)) < 0.000001 and
		absf(next[2] - (first[2] + scale * 57.0 * WorldObjectField.TICK_RETENTION)) < 0.000001 and
		_object_steps.back()[1] > next[1])


func _finished_cues(view: StarterEncounter.View) -> bool:
	if not _mode.begins_with("pillar"):
		return view.cues.is_empty()
	return view.cues.all(func(cue: StarterCombat.Cue) -> bool: return cue.id == WorldObjectField.OBJECT_CUE)


func _sample(id: StringName) -> Array:
	var x := _encounter._geometry.circle_center(id, 0).x
	var hp: int = _encounter._kernel.actor_vitals(id).hp.native_at_scale(0)
	return [x, hp]


func _save(tick: int) -> void:
	var path := _capture_dir.path_join("hammer-%d.png" % tick)
	_saved = get_viewport().get_texture().get_image().save_png(path) == OK and _saved


func _finish(passed: bool, step: String) -> void:
	set_physics_process(false)
	var samples := {}
	if _encounter != null and step == "settlement":
		samples = {FRONT: _sample(FRONT), RIM: _sample(RIM), ABOVE: _sample(ABOVE)}
	if not _object_steps.is_empty():
		if _mode.begins_with("crate"):
			samples["crate_steps"] = _object_steps
			samples["receiver"] = _sample(RECEIVER)
			samples["impacts"] = _impacts
			samples["visible_crate"] = _visible_crate
		else:
			samples["pillar_steps"] = _object_steps
	print("C06_HAMMER ", JSON.stringify({"passed": passed, "step": step, "mode": _mode,
		"launches": _launches, "hits": _hits, "radii": _radii, "samples": samples}))
	get_tree().quit(0 if passed else 1)
