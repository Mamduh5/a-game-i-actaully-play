extends Node2D
## Compare closed results from one base Spectral Lance through a controlled lane.

const SEAT := &"player"
const FRONT := &"front"
const REAR := &"rear"
const RUN := &"wp21-piercing-mastery"
const REALM := WorldTopology.OVERWORLD
const LANCE := SpectralLance.FAMILY
const SEED := 3207
const ARMS := ["aligned", "screened", "off-axis", "unlearned"]

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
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
	title.text = "Piercing Mastery · " + _arm.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = LANCE
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if build.powers == null or not _select_lance(build.powers):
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
	enemy.family = &"fixture/piercing_mastery"
	enemy.hp = Quantity.from_count(100)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.sight = 180.0
	enemy.attack_range = 30.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 20
	enemy.recovery_ticks = 80
	var rear_y := 174.0 if _arm == "off-axis" else 128.0
	if (_encounter == null or not _encounter.place_enemy(FRONT, enemy, RealmSweep.Point.new(170, 128))
			or not _encounter.place_enemy(REAR, enemy, RealmSweep.Point.new(210, rear_y))):
		return false
	if _arm == "screened":
		var screen := RealmOutline.Edge.new()
		screen.first = RealmSweep.Point.new(189, 99)
		screen.last = RealmSweep.Point.new(189, 157)
		return floor.geometry().add_segment(&"screen", 0, screen, WorldExploration.SEALED_BLOCKER, true)
	return true


func _select_lance(queue: RunRewardQueue) -> bool:
	if _arm == "unlearned":
		return queue.rank(LANCE) == 0
	for tick: int in 20:
		var offer := queue.read_offer(queue.earn(tick))
		if offer == null:
			return false
		if offer.options.has(LANCE):
			return queue.select(offer.ordinal, LANCE) == RunRewardQueue.Selection.APPLIED
	return false


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("family") == LANCE and outcome.get("damage") and outcome.get("owner") == SEAT:
			_contacts.append([outcome.target, outcome.at])
			if outcome.has("discovery"):
				_facts.append(outcome.discovery)
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient_view")
		return
	_display.display(view)
	if tick in [6, 11, 21]:
		var hp: Dictionary[StringName, int] = {}
		for fighter: StarterEncounter.Fighter in view.others:
			hp[fighter.id] = fighter.hp.native_at_scale(0)
		_visible.append([tick, hp, view.lances.size()])
	if tick in [6, 11] and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 21:
		_finish(_verify(view) and (_capture.is_empty() or _captured == 2), "complete")


func _verify(view: StarterEncounter.View) -> bool:
	var length := {"aligned": 2, "screened": 1, "off-axis": 1, "unlearned": 0}
	var count: int = length[_arm]
	var hp: Dictionary = _visible.back()[1]
	if (_contacts.size() != count or _facts.size() != int(_arm == "aligned")
			or hp.get(FRONT) != (100 if count == 0 else 88) or not view.lances.is_empty()):
		return false
	if _arm == "screened" and hp.has(REAR):
		return false
	if _arm != "screened" and hp.get(REAR) != (88 if count == 2 else 100):
		return false
	if count > 0 and _contacts[0][0] != FRONT:
		return false
	if count < 2:
		return true
	var result := _facts[0]
	return (_contacts[1][0] == REAR and _contacts[1][1] > _contacts[0][1]
		and result.discovery == PiercingMastery.DISCOVERY and result.owner == SEAT and result.source == LANCE
		and result.activation == 1 and result.first == [FRONT, 1, _contacts[0][1]]
		and result.second == [REAR, 1, _contacts[1][1]])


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
	if get_viewport().get_texture().get_image().save_png(_capture.path_join("piercing-%d.png" % tick)) == OK:
		_captured += 1


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("WP21_PIERCING_MASTERY ", JSON.stringify({"passed": passed, "stage": stage, "arm": _arm,
		"contacts": _contacts, "facts": _facts, "visible": _visible}))
	get_tree().quit(0 if passed else 1)
