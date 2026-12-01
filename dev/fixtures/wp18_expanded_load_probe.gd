extends Node2D
## A controlled party uses the encounter while two unseen realms keep fighting.

const SEED := 3207
const RUN := &"wp18-expanded-load"
const REALM := WorldTopology.OVERWORLD
const REMOTE := [&"silent_garden", &"inverted_archive"]
const HOST := &"host"
const ALLY := &"ally"
const LAST_TICK := 120
const CHECKPOINTS := [1, 30, 60, 90, LAST_TICK]
const HOST_PICKS := {&"P01": 3, &"P02": 3, &"P05": 5}
const ALLY_PICKS := {&"P02": 3, &"P04": 3, &"P06": 5}

var _encounter: StarterEncounter
var _floor: WorldExploration
var _view: StarterEncounterView
var _load: String
var _capture: String
var _steps: Array[int] = []
var _views: Array[int] = []
var _frames: Array[int] = []
var _last_frame: int
var _history: Array[Dictionary] = []
var _world: Array[Dictionary] = []
var _accepted := 0
var _damage: Dictionary[String, int] = {}
var _families: Dictionary[StringName, int] = {}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["quiet", "dense"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_load = args[0]
	_capture = args[1]
	if not _assemble():
		_finish(false, "assembly")
		return
	if DisplayServer.get_name() != "headless":
		_view = StarterEncounterView.new()
		_view.position = Vector2(246, 36)
		_view.scale = Vector2(1.8, 1.8)
		add_child(_view)
		_view.prepare([Vector2i.ZERO], _floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
		RenderingServer.frame_post_draw.connect(_sample_frame)


func _assemble() -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var host_runes: Array[StringName] = [&"R03", &""]
	var ally_runes: Array[StringName] = [&"R04", &"R05"]
	var builds: Dictionary[StringName, StarterEncounter.Build] = {
		HOST: _build(catalog, HOST, &"W05", host_runes, HOST_PICKS, Vector2(72, 88)),
		ALLY: _build(catalog, ALLY, &"W09", ally_runes, ALLY_PICKS, Vector2(77, 190)),
	}
	if builds[HOST] == null or builds[ALLY] == null:
		return false
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = RUN
	setup.authority_id = HOST
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: REALM, ALLY: REALM}
	_floor = WorldExploration.create(WorldTopology.generate(SEED), [HOST, ALLY])
	_encounter = StarterEncounter.assemble(setup, HOST, _floor, builds)
	if _encounter == null or not _populate(REALM, Vector2(129, 80)):
		return false
	for realm: StringName in REMOTE:
		var layout := WorldTopology.generate_optional(SEED, realm)
		if layout == null:
			return false
		var room := WorldExploration.create(layout, [HOST, ALLY])
		var entry := layout.center(WorldTopology.ENTRY)
		if (room == null or not _encounter._activity.register_realm(room)
				or not _populate(realm, Vector2(entry.x - 58, entry.y + 28))):
			return false
	return true


static func _build(catalog: DefinitionCatalog, seat: StringName, weapon: StringName, runes: Array[StringName],
		picks: Dictionary, start: Vector2) -> StarterEncounter.Build:
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var unlocked: Dictionary[StringName, bool] = {weapon: true, &"R04": true, &"R05": true}
	var index := 0
	for id: StringName in picks:
		slots[index] = id
		index += 1
		unlocked[id] = true
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", weapon, runes, slots, unlocked)
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), seat)
	if build.powers == null:
		return null
	for id: StringName in picks:
		if not _learn(build.powers, id, picks[id]):
			return null
	build.start = RealmSweep.Point.new(start.x, start.y)
	build.maximum_hp = Quantity.from_count(2000)
	return build


static func _learn(queue: RunRewardQueue, id: StringName, rank: int) -> bool:
	for _draw: int in 60:
		if queue.rank(id) == rank:
			return true
		var offer := queue.read_offer(queue.earn(0))
		if offer == null:
			return false
		if offer.options.has(id) and queue.select(offer.ordinal, id) != RunRewardQueue.Selection.APPLIED:
			return false
	return queue.rank(id) == rank


func _populate(realm: StringName, first: Vector2) -> bool:
	var side := 4 if _load == "dense" else 2
	var profiles := [_rules(&"fixture-a", &"fixture-b"), _rules(&"fixture-b", &"fixture-a")]
	var row_step := 31 if realm == REALM else 18
	for column: int in side:
		for row: int in side:
			var id := StringName("%s/%d/%d" % [realm, column, row])
			var at := RealmSweep.Point.new(first.x + 24 * column, first.y + row_step * row)
			var rules: WorldEnemy.Rules = profiles[(column + row) % profiles.size()]
			var placed := (_encounter.place_enemy(id, rules, at) if realm == REALM
				else _encounter._activity.introduce_enemy(id, realm, rules, at))
			if not placed:
				return false
	return true


static func _rules(faction: StringName, opponent: StringName) -> WorldEnemy.Rules:
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = faction
	enemy.foes = [opponent]
	enemy.family = faction
	enemy.hp = Quantity.from_count(5000)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 4.0
	enemy.sight = 72.0
	enemy.attack_range = 46.0
	enemy.attack_radius = 6.0
	enemy.windup_ticks = 2
	enemy.recovery_ticks = 2
	return enemy


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick in [1, 31, 61, 91] and not _move(tick):
		_finish(false, "inputs")
		return
	var began := Time.get_ticks_usec()
	var closed := _encounter.close_tick()
	_steps.append(Time.get_ticks_usec() - began)
	if not closed or not _encounter.fault().is_empty() or _encounter.next_tick() != tick + 1:
		_finish(false, "authority")
		return
	_observe_authority(tick)
	if _view != null:
		began = Time.get_ticks_usec()
		_view.display(_encounter.view_for(HOST))
		_views.append(Time.get_ticks_usec() - began)
	if tick != LAST_TICK:
		return
	set_physics_process(false)
	if _view != null:
		RenderingServer.frame_post_draw.connect(_capture_and_finish, CONNECT_ONE_SHOT)
	else:
		_finish(true, "complete")


func _move(tick: int) -> bool:
	var seq := floori(float(tick - 1) / 30) + 1
	var advance := seq % 2 == 0
	var near := PlayerCommand.new(PlayerCommand.MOVE_TO, 90 if advance else 72, 100 if advance else 88)
	var far := PlayerCommand.new(PlayerCommand.MOVE_TO, 94 if advance else 77, 174 if advance else 190)
	return (_encounter.submit(HOST, RunIntent.new(RUN, 1, REALM, HOST, tick, seq, near.action, near)) == RunAuthority.Admission.QUEUED
		and _encounter.submit(ALLY, RunIntent.new(RUN, 1, REALM, ALLY, tick, seq, far.action, far)) == RunAuthority.Admission.QUEUED)


func _observe_authority(tick: int) -> void:
	var receipt := _encounter.closed_result()
	_history.append(receipt)
	_accepted += receipt["accepted"].size()
	for hit: Dictionary in receipt["outcomes"]:
		if not hit.get("damage", false):
			continue
		var id := String(hit.target)
		var realm := id.get_slice("/", 0) if "/" in id else String(REALM)
		_damage[realm] = _damage.get(realm, 0) + 1
		if hit.owner in [HOST, ALLY]:
			_families[hit.family] = _families.get(hit.family, 0) + 1
	if tick in CHECKPOINTS:
		_world.append(_encounter._activity.snapshot())


func _sample_frame() -> void:
	var now := Time.get_ticks_usec()
	if _last_frame > 0:
		_frames.append(now - _last_frame)
	_last_frame = now


func _capture_and_finish() -> void:
	var captured := get_viewport().get_texture().get_image().save_png(_capture.path_join("party.png")) == OK
	_finish(captured, "capture" if not captured else "complete")


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var expected := 50 if _load == "dense" else 14
	var ready := passed and _accepted == 8 and _world.size() == CHECKPOINTS.size()
	if ready:
		for checkpoint: Dictionary in _world:
			ready = ready and checkpoint.get("actors", {}).size() == expected
	var report := {"load": _load, "ticks": _steps.size(), "accepted": _accepted, "damage_by_realm": _damage,
		"player_families": _families, "bodies": expected}
	if ready:
		ready = (_damage.has(String(REALM)) and _damage.has(String(REMOTE[0])) and _damage.has(String(REMOTE[1]))
			and _families.has(&"W05") and _families.has(&"W09") and _families.has(&"P02") and _families.has(&"P04"))
	if ready:
		var trace := JSON.stringify([_history, _world], "", true, true)
		report["trace_sha256"] = trace.sha256_text()
		var facts := FileAccess.open(_capture.path_join("trace.json"), FileAccess.WRITE)
		var sample := FileAccess.open(_capture.path_join("timing.json"), FileAccess.WRITE)
		ready = facts != null and sample != null
		if ready:
			facts.store_string(trace)
			sample.store_string(JSON.stringify({"step_usec": _steps, "view_usec": _views, "frame_usec": _frames}))
	report["passed"] = ready
	report["stage"] = stage
	print("WP18_EXPANDED_LOAD ", JSON.stringify(report))
	get_tree().quit(0 if ready else 1)
