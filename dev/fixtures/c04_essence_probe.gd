extends Node2D
## Compare paid Familiar volleys after ordinary Sword hits on a still target.

const SEAT := &"player"
const TARGET := &"target"
const RUN := &"c04-essence"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207

var _encounter: StarterEncounter
var _display := StarterEncounterView.new()
var _mode: String
var _capture: String
var _captured := false
var _sword: Array[int] = []
var _launches: Array[int] = []
var _dart_visible := false
var _contacts: Array[int] = []
var _damage: Array[int] = []
var _previous_hp := Quantity.from_count(400)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["summoner", "plain", "covered"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(233, 22)
	_display.scale = Vector2(2.0, 2.0)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = SketchFamiliar.FAMILY
	var build := StarterEncounter.Build.new()
	var hero := &"H01" if _mode == "plain" else SharedEssence.HERO
	build.preparation = RunPreparation.select(catalog, hero, &"W01", [&"", &""], slots, {hero: true})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if build.powers == null:
		return false
	for tick: int in range(20):
		if build.powers.rank(SketchFamiliar.FAMILY) == 1:
			break
		var offer := build.powers.read_offer(build.powers.earn(tick))
		if offer.options.has(SketchFamiliar.FAMILY) and build.powers.select(offer.ordinal, SketchFamiliar.FAMILY) != RunRewardQueue.Selection.APPLIED:
			return false
	if build.powers.rank(SketchFamiliar.FAMILY) != 1:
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
	if _encounter == null or not _encounter.place_enemy(TARGET, _enemy_rules(), RealmSweep.Point.new(126, 128)):
		return false
	if _mode == "covered":
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(94, 102)
		wall.last = RealmSweep.Point.new(94, 154)
		return floor.geometry().add_segment(&"cover", 0, wall, WorldExploration.SEALED_BLOCKER, true)
	return true


func _enemy_rules() -> WorldEnemy.Rules:
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"duelists"
	enemy.family = &"fixture/essence"
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(16)
	enemy.radius = 10.0
	enemy.sight = 5.0
	enemy.attack_range = 5.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 18
	enemy.recovery_ticks = 300
	return enemy


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	var view := _encounter.view_for(SEAT)
	_display.display(view)
	# This stationary rank-one fixture has one short flight and a clear gap between volleys.
	if not view.darts.is_empty() and not _dart_visible:
		_launches.append(tick)
	_dart_visible = not view.darts.is_empty()
	var hp := _encounter._kernel.actor_snapshot(TARGET).hp.amount
	var posted := _previous_hp.subtract(hp)
	var dart := false
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if not outcome.get("damage") or outcome.get("target") != TARGET:
			continue
		if outcome.family == &"W01":
			_sword.append(tick)
			posted = posted.subtract(Quantity.from_count(20))
		elif outcome.family == SketchFamiliar.FAMILY:
			dart = true
			_contacts.append(tick)
	if dart:
		_damage.append(posted.native_at_scale(1))
	_previous_hp = hp
	if tick == 62 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 115:
		var ok := _sword == [1, 61]
		match _mode:
			"covered": ok = _sword.is_empty() and _launches.is_empty() and _contacts.is_empty() and hp.compare(Quantity.from_count(400)) == 0
			"plain": ok = ok and _damage == [80, 80] and _launches == [1, 61]
			"summoner": ok = ok and _damage == [80, 84] and _launches == [1, 59, 114] and view.manual_ready
		_finish(ok and (_capture.is_empty() or _captured), "complete")


func _save() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("essence-62.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C04_ESSENCE ", JSON.stringify({"passed": passed, "stage": stage, "arm": _mode,
		"sword": _sword, "launches": _launches, "contacts": _contacts, "damage_tenths": _damage}))
	get_tree().quit(0 if passed else 1)
