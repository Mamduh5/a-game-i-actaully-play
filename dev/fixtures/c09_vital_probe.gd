extends Node2D
## One ordinary enemy strike, followed by an owned Sword hit and Bleed tick.

const SEAT := &"player"
const TARGET := &"duelist"
const RUN := &"c09-vital-exchange"
const REALM := WorldTopology.OVERWORLD
const P07 := &"P07"
const SEED := 3207
const RANKS := {"plain": 0, "one": 1, "two": 2, "three": 3, "four": 4, "critical": 3,
	"surge": 5, "above": 5, "no-surge": 4, "wrath-surge": 5}

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _title := Label.new()
var _mode: String
var _rank: int
var _capture: String
var _captured := false
var _strikes: Array[int] = []
var _wounds: Array[int] = []
var _bleeds: Array[int] = []
var _retaliations: Array[int] = []
var _samples: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not RANKS.has(args[0]) or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_rank = RANKS[_mode]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(265, 42)
	_display.scale = Vector2(2.5, 2.5)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	_title.position = Vector2(386, 48)
	_title.add_theme_font_size_override("font_size", 24)
	add_child(_title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P07
	var wrath_rank := 5 if _mode == "wrath-surge" else 0
	if wrath_rank > 0:
		slots[1] = StarterCombatRules.REPRISAL_PULSE
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"R01", &""], slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	var wrath := StarterCombatRules.REPRISAL_PULSE
	for tick: int in range(40):
		if build.powers.rank(P07) == _rank and build.powers.rank(wrath) == wrath_rank:
			break
		var offer := build.powers.read_offer(build.powers.earn(tick))
		if offer == null:
			return false
		var pick: StringName
		if build.powers.rank(P07) < _rank and offer.options.has(P07):
			pick = P07
		elif build.powers.rank(wrath) < wrath_rank and offer.options.has(wrath):
			pick = wrath
		if not pick.is_empty() and build.powers.select(offer.ordinal, pick) != RunRewardQueue.Selection.APPLIED:
			return false
	if build.powers.rank(P07) != _rank or build.powers.rank(wrath) != wrath_rank:
		return false
	for family: StringName in build.powers.ranks():
		if family != P07 and family != wrath:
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
	enemy.faction = &"duelists"
	enemy.foes = [WorldEnemy.PARTY]
	enemy.family = &"fixture/duelist"
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(70 if _mode == "critical" else 20)
	if _mode in ["surge", "no-surge", "above", "wrath-surge"]:
		enemy.damage = Quantity.from_count(74 if _mode == "above" else 75)
	enemy.radius = 8.0
	enemy.sight = 240.0
	enemy.attack_range = 45.0
	enemy.attack_radius = 12.0
	enemy.windup_ticks = 6
	enemy.recovery_ticks = 300
	return _encounter != null and _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(100, 128))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("damage"):
			match outcome.get("family"):
				StarterCombatRules.REPRISAL_PULSE: _retaliations.append(outcome.at)
				&"W01": _strikes.append(outcome.at)
				&"R01.bleed": _bleeds.append(outcome.at)
				&"fixture/duelist": _wounds.append(outcome.at)
	var view := _read_view(tick)
	if view == null or view.others.size() != 1 or view.others[0].id != TARGET:
		_finish(false, "view")
		return
	_display.display(view)
	var scale := 4 if _rank >= 3 else 2
	var hp: Variant = view.player.hp.native_at_scale(scale)
	_title.text = "Vital Exchange  /  Rank %d  ·  HP %.2f" % [_rank, float(hp) / pow(10, scale)]
	if tick in [1, 7, 60, 61, 70]:
		_samples.append([tick, hp, view.others[0].hp.native_at_scale(0)])
		var expected := 10000 if tick < 7 else 8000
		if _rank >= 3:
			expected = 1000000 if tick < 7 else (300000 if _mode == "critical" else 800000)
			if tick >= 7 and _mode in ["surge", "no-surge", "above", "wrath-surge"]:
				expected = 260000 if _mode == "above" else 250000
			if tick >= 7 and _mode == "wrath-surge":
				expected = 355000
			if tick >= 61:
				expected = {"three": 847922, "four": 852348, "critical": 369000,
					"wrath-surge": 470000, "surge": 365000, "no-surge": 330500, "above": 340500}[_mode]
		elif tick >= 61:
			expected += 23 * [0, 10, 15][_rank]
		if _mode == "wrath-surge":
			var expected_target := 380 if tick < 7 else (359 if tick < 61 else 336)
			if view.others[0].hp.native_at_scale(0) != expected_target:
				_finish(false, "retaliation damage")
				return
		if hp != expected:
			_finish(false, "hp")
			return
		if not _capture.is_empty() and tick == 61:
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 70:
		_finish(_strikes == [1, 61] and _bleeds == [61] and _wounds == [7]
			and (_retaliations == [7] if _mode == "wrath-surge" else _retaliations.is_empty())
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
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("vital-61.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C09_VITAL ", JSON.stringify({"passed": passed, "stage": stage, "mode": _mode, "rank": _rank,
		"wounds": _wounds, "strikes": _strikes, "bleeds": _bleeds, "samples": _samples}))
	get_tree().quit(0 if passed else 1)
