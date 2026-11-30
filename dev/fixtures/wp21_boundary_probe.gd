extends Node2D
## Observe one personal discovery from repeated ordinary area attacks at the closed frontier.

const SEAT := &"player"
const RUN := &"wp21-beyond-boundary"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const ARMS := ["sword-open", "sword-screen", "staff-open", "staff-screen", "staff-outside", "staff-no-placement"]

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _weapon: StringName
var _arm: String
var _capture: String
var _captured := 0
var _contacts: Array[Array] = []
var _facts: Array[Dictionary] = []
var _visible: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ARMS or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_weapon = &"W01" if _arm.begins_with("sword") else &"W03"
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(234, 72)
	_display.scale = Vector2(2.0, 2.0)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(344, 40)
	title.add_theme_font_size_override("font_size", 24)
	title.text = "Beyond the Boundary · " + _arm.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", _weapon, [&"", &""], slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if build.powers == null:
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
	enemy.family = &"fixture/area"
	enemy.hp = Quantity.from_count(100)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.sight = 180.0
	enemy.attack_range = 30.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 20
	enemy.recovery_ticks = 80
	var rear_x := 185.0 if _arm == "staff-outside" else 142.0
	if (_encounter == null or not _encounter.place_enemy(&"front", enemy, RealmSweep.Point.new(105, 128))
			or not _encounter.place_enemy(&"left", enemy, RealmSweep.Point.new(119, 114))
			or not _encounter.place_enemy(&"rear", enemy, RealmSweep.Point.new(rear_x, 133))):
		return false
	if _arm.ends_with("screen") or _arm == "staff-no-placement":
		var wall_x := 88.0 if _arm == "staff-no-placement" else 130.0
		var screen := RealmOutline.Edge.new()
		screen.first = RealmSweep.Point.new(wall_x, 70)
		screen.last = RealmSweep.Point.new(wall_x, 185)
		return floor.geometry().add_segment(&"screen", 0, screen, WorldExploration.SEALED_BLOCKER, true)
	return true


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("family") == _weapon and outcome.get("damage") and outcome.get("owner") == SEAT:
			_contacts.append([outcome.target, outcome.at])
		if outcome.has("discovery") and outcome.discovery.discovery == BeyondTheBoundary.DISCOVERY:
			_facts.append(outcome.discovery)
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient_view")
		return
	_display.display(view)
	if tick in [2, 26, 99]:
		var hp: Dictionary[StringName, int] = {}
		for fighter: StarterEncounter.Fighter in view.others:
			hp[fighter.id] = fighter.hp.native_at_scale(0)
		_visible.append([tick, hp])
	if tick in [2, 26] and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 99:
		_finish(_verify() and (_capture.is_empty() or _captured == 2), "complete")


func _verify() -> bool:
	var hp: Dictionary = _visible.back()[1]
	if _arm == "staff-no-placement":
		return _contacts.is_empty() and _facts.is_empty() and hp.is_empty()
	var qualifies := _arm.ends_with("open") or _arm == "staff-screen"
	var count := 3 if qualifies else 2
	var first := 1 if _weapon == &"W01" else 25
	var second := 61 if _weapon == &"W01" else 97
	if _contacts.size() != count * 2 or _facts.size() != int(qualifies):
		return false
	var expected: Array[StringName] = [&"front", &"left"]
	if qualifies:
		expected.append(&"rear")
	for target: StringName in expected:
		if not _contacts.has([target, first]) or not _contacts.has([target, second]):
			return false
	for target: StringName in expected:
		if target == &"rear" and _arm == "staff-screen":
			if hp.has(target):
				return false
			continue
		if hp.get(target) != (60 if _weapon == &"W01" else 52):
			return false
	if not qualifies:
		return hp.get(&"rear") == 100 if _arm == "staff-outside" else not hp.has(&"rear")
	var fact := _facts[0]
	return (fact.discovery == BeyondTheBoundary.DISCOVERY and fact.owner == SEAT and fact.source == _weapon
		and fact.activation == 1 and fact.at == first and fact.source_slot == 0 and fact.source_life == 1
		and fact.targets == {&"front": 1, &"left": 1, &"rear": 1})


func _read_view(tick: int) -> StarterEncounter.View:
	var state := _encounter.movement_state(SEAT, 1, tick)
	if tick == 1 and not _replica.install_scope(REALM, state):
		return null
	var body := RecipientView.pack_encounter(_encounter.view_for(SEAT), state, REALM, _encounter.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var packet := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, body))
	if _replica.receive_frame(NativeSessionFrame.read(packet, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		return null
	return _replica.encounter_view(SEAT, tick)


func _save(tick: int) -> void:
	if get_viewport().get_texture().get_image().save_png(_capture.path_join("area-%d.png" % tick)) == OK:
		_captured += 1


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("WP21_BEYOND_BOUNDARY ", JSON.stringify({"passed": passed, "stage": stage, "arm": _arm,
		"contacts": _contacts, "facts": _facts, "visible": _visible}))
	get_tree().quit(0 if passed else 1)
