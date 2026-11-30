extends Node2D
## Three ordinary Sword activations against a controlled enemy with a fixed stance.

const SEAT := &"player"
const TARGET := &"foe"
const RECEIVER := &"receiver"
const RUN := &"c07-glacial"
const REALM := WorldTopology.OVERWORLD
const REACTION := &"RP09.glacial_impact"
const SEED := 3207
const STRIKES := [1, 61, 121]
const FINAL_POSITIONS := {"solid": [120, 131, 131], "half": [110, 119, 119],
	"force": [120, 131, 131], "first": [111, 111, 111], "open": [120, 140, 160],
	"creature": [120, 140, 160], "tangent": [120, 140, 160]}
const RECEIVER_MODES := ["creature", "tangent"]
const IMPACT_DAMAGE := {"solid": 600, "half": 150, "creature": 300}

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _mode: String
var _capture: String
var _captured := false
var _strikes: Array[int] = []
var _reactions: Array[int] = []
var _samples: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not FINAL_POSITIONS.has(args[0]) or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(270, 40)
	_display.scale = Vector2(2.5, 2.5)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(440, 48)
	title.add_theme_font_size_override("font_size", 24)
	title.text = "Glacial Impact  /  " + _mode.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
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
	_encounter = assemble_lane(floor, setup, SEAT, catalog, _mode)
	return _encounter != null


static func add_lane_cover(floor: WorldExploration, mode: String) -> bool:
	if mode == "open" or mode in RECEIVER_MODES:
		return true
	var x := 139.0
	if mode == "half":
		x = 127.0
	elif mode == "first":
		x = 119.0
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(x, 100)
	wall.last = RealmSweep.Point.new(x, 156)
	return floor.geometry().add_segment(&"fixture-wall", 0, wall, WorldExploration.SEALED_BLOCKER, true)


static func assemble_lane(floor: WorldExploration, setup: RunSetup, caster: StringName,
		catalog: DefinitionCatalog, mode: String) -> StarterEncounter:
	if not add_lane_cover(floor, mode):
		return null
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	for seat: StringName in setup.initial_realms:
		var cast := seat == caster
		var runes: Array[StringName] = [&"R03" if cast else &"", &"R05" if cast and mode != "force" else &""]
		var build := StarterEncounter.Build.new()
		build.preparation = RunPreparation.select(catalog, &"H01", &"W01", runes, slots, {&"R05": true})
		build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(setup.seed), seat)
		build.start = RealmSweep.Point.new(70, 128 if cast else 220)
		build.maximum_hp = Quantity.from_count(100)
		builds[seat] = build
	var encounter := StarterEncounter.assemble(setup, setup.authority_id, floor, builds)
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"foes"
	enemy.family = &"fixture/foe"
	enemy.hp = Quantity.from_count(100)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.displacement_resistance = 0.5 if mode == "half" else 0.0
	enemy.sight = 240.0
	enemy.attack_range = 10.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 6
	enemy.recovery_ticks = 30
	if encounter == null or not encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(100, 128)):
		return null
	if mode in RECEIVER_MODES and not encounter.place_enemy(RECEIVER, enemy,
			RealmSweep.Point.new(155, 144 if mode == "tangent" else 128)):
		return null
	return encounter


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("target") == TARGET and outcome.get("damage"):
			match outcome.get("family"):
				&"W01": _strikes.append(outcome.at)
				REACTION: _reactions.append(outcome.at)
	var view := _read_view(tick)
	var has_receiver := _mode in RECEIVER_MODES
	if view == null or view.others.size() != (2 if has_receiver else 1) or view.others[0].id != TARGET:
		_finish(false, "visible enemy")
		return
	if has_receiver:
		var receiver := view.others[1]
		var y := 144.0 if _mode == "tangent" else 128.0
		if (receiver.id != RECEIVER or receiver.at.x != 155.0 or receiver.at.y != y
				or receiver.hp.native_at_scale(0) != 100 or receiver.chilled):
			_finish(false, "receiver changed")
			return
	_display.display(view)
	if tick in STRIKES and not _observe(tick, view):
		_finish(false, "impact sample")
		return
	if tick == 125:
		var expected := [61] if IMPACT_DAMAGE.has(_mode) else []
		_finish(_strikes == STRIKES and _reactions == expected and (_capture.is_empty() or _captured), "complete")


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


func _observe(tick: int, view: StarterEncounter.View) -> bool:
	var index := STRIKES.find(tick)
	var enemy := view.others[0]
	var hp: Variant = enemy.hp.native_at_scale(2)
	var x := snappedf(enemy.at.x, 0.000001)
	var cues: Array[float] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == REACTION:
			cues.append(snappedf(cue.position.x, 0.000001))
	var damage: int = IMPACT_DAMAGE.get(_mode, 0) if index > 0 else 0
	var impact_x := 139.0 if _mode == "creature" else x
	var expected_cues := [impact_x] if index == 1 and damage > 0 else []
	_samples.append([tick, x, hp, enemy.chilled, cues])
	if not _capture.is_empty() and tick == 61:
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	return (x == FINAL_POSITIONS[_mode][index] and hp == 10_000 - (index + 1) * 2000 - damage
		and enemy.chilled == (_mode != "force") and cues == expected_cues)


func _save() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("glacial-61.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C07_GLACIAL ", JSON.stringify({"passed": passed, "stage": stage, "mode": _mode,
		"strikes": _strikes, "reactions": _reactions, "samples": _samples}))
	get_tree().quit(0 if passed else 1)
