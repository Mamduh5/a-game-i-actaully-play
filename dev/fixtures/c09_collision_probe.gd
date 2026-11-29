extends Node2D
## Earn P11, then resolve two normal Sword activations against a fixed lane.

const SEAT := &"player"
const TARGET := &"foe"
const RECEIVER := &"receiver"
const RUN := &"c09-collision"
const REALM := WorldTopology.OVERWORLD
const REACTION := CombatCollisionBurst.ID
const SEED := 3207

const RANKS := {"solid": 5, "creature": 5, "tangent": 5, "open": 5, "resisted": 5, "unearned": 0, "base": 1}
const CREATURE_MODES := ["creature", "tangent"]

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _mode: String
var _capture: String
var _captured := false
var _strikes: Array[int] = []
var _reactions: Array[Array] = []
var _samples: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not RANKS.has(args[0]) or not DirAccess.dir_exists_absolute(args[1]):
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
	title.text = "Collision Burst  /  " + _mode.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	if _mode in ["solid", "resisted", "unearned", "base"]:
		var x := 127.0 if _mode == "resisted" else 139.0
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(x, 100)
		wall.last = RealmSweep.Point.new(x, 156)
		if not floor.geometry().add_segment(&"fixture-wall", 0, wall, WorldExploration.SEALED_BLOCKER, true):
			return false
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = REACTION
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"R03", &""], slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	for tick: int in 30:
		if build.powers.rank(REACTION) == RANKS[_mode]:
			break
		var offer := build.powers.read_offer(build.powers.earn(tick))
		if offer.options.has(REACTION) and build.powers.select(offer.ordinal, REACTION) != RunRewardQueue.Selection.APPLIED:
			return false
	if build.powers.rank(REACTION) != RANKS[_mode]:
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
	enemy.faction = &"foes"
	enemy.family = &"fixture/foe"
	enemy.hp = Quantity.from_count(100)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.displacement_resistance = 0.5 if _mode == "resisted" else 0.0
	enemy.sight = 240.0
	enemy.attack_range = 10.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 6
	enemy.recovery_ticks = 30
	if _encounter == null or not _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(100, 128)):
		return false
	return _mode not in CREATURE_MODES or _encounter.place_enemy(RECEIVER, enemy,
		RealmSweep.Point.new(155, 144 if _mode == "tangent" else 128))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if not outcome.get("damage"):
			continue
		if outcome.family == &"W01" and outcome.target == TARGET:
			_strikes.append(outcome.at)
		if outcome.family == REACTION:
			_reactions.append([outcome.at, outcome.owner, outcome.target])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient view")
		return
	_display.display(view)
	if tick in [1, 61]:
		var rings: Array[Array] = []
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == REACTION:
				rings.append([snappedf(cue.position.x, 0.000001), cue.position.y, cue.reach])
		var fighter := view.others[0]
		if fighter.id != TARGET:
			_finish(false, "target")
			return
		_samples.append([tick, snappedf(fighter.at.x, 0.000001), fighter.hp.native_at_scale(2), rings])
		if tick == 61 and not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 65:
		var x := 140.0
		var hp := 6000
		var rings: Array[Array] = []
		var expected: Array[Array] = []
		match _mode:
			"solid", "base", "unearned":
				x = 131.0
				if _mode != "unearned":
					hp -= 2800 if _mode == "solid" else 1200
					rings.append([139.0, 128.0, 44.0 if _mode == "solid" else 36.0])
			"creature":
				hp -= 2240
				rings.append([147.0, 128.0, 36.0])
			"resisted":
				x = 119.0
				hp -= 2400
				rings.append([127.0, 128.0, 44.0])
		if not rings.is_empty():
			expected.append([61, SEAT, TARGET])
		if _mode == "creature":
			expected.append([61, SEAT, RECEIVER])
		var first_x := 110.0 if _mode == "resisted" else 120.0
		_finish(_strikes == [1, 61] and _reactions == expected
			and _samples == [[1, first_x, 8000, []], [61, x, hp, rings]]
			and (_capture.is_empty() or _captured), "complete")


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


func _save() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("collision-61.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C09_COLLISION ", JSON.stringify({"passed": passed, "stage": stage, "mode": _mode,
		"strikes": _strikes, "reactions": _reactions, "samples": _samples}))
	get_tree().quit(0 if passed else 1)
