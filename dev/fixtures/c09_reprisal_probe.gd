extends Node2D
## One warned enemy strike after an ordinary Siphon provides a personal ward.

const SEAT := &"player"
const TARGET := &"duelist"
const RUN := &"c09-reprisal"
const REALM := WorldTopology.OVERWORLD
const P12 := StarterCombatRules.REPRISAL_PULSE
const SEED := 3207
const IMPACT := 19
const SERIES := ["series", "series-four", "rested"]
const EDGE := &"outer"
const RANKS := {"plain": 0, "one": 1, "two": 2, "evade": 1,
	"three": 3, "four": 4, "mixed": 3, "capped": 3, "wrath-evade": 3, "series": 5, "series-four": 4, "rested": 5}

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display: StarterEncounterView
var _mode: String
var _rank: int
var _capture: String
var _captured: bool
var _strikes: Array[int] = []
var _retaliation: Array[int] = []
var _sample: Array = []
var _outer_hits: Array[int] = []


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
	_display = StarterEncounterView.new()
	_display.position = Vector2(275, 36)
	_display.scale = Vector2(2.5, 2.5)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(435, 49)
	title.add_theme_font_size_override("font_size", 24)
	title.text = "Reprisal Pulse  /  " + _mode.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P12
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if build.powers == null:
		return false
	for tick: int in range(20):
		if build.powers.rank(P12) == _rank:
			break
		var offer := build.powers.read_offer(build.powers.earn(tick))
		if offer.options.has(P12) and build.powers.select(offer.ordinal, P12) != RunRewardQueue.Selection.APPLIED:
			return false
	if build.powers.rank(P12) != _rank:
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
	enemy.damage = Quantity.from_count(16)
	if _mode == "mixed":
		enemy.damage = Quantity.from_count(25)
	elif _mode == "capped":
		enemy.damage = Quantity.from_count(80)
	enemy.radius = 8.0
	enemy.sight = 240.0
	enemy.attack_range = 48.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = IMPACT - 1
	enemy.recovery_ticks = 300
	if _encounter == null:
		return false
	if _mode in SERIES:
		enemy.recovery_ticks = 162 if _mode == "rested" else 12
		var outer := enemy.copy()
		outer.foes.clear()
		outer.radius = 3.0
		if not _encounter.place_enemy(EDGE, outer, RealmSweep.Point.new(70, 190)):
			return false
	return _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(102, 128))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 1 and not _submit(tick, PlayerCommand.new(PlayerCommand.MANUAL, 102, 128)):
		_finish(false, "manual")
		return
	if tick == 2 and _mode.ends_with("evade") and not _submit(tick, PlayerCommand.new(PlayerCommand.MOVE_AXES, 0, -1)):
		_finish(false, "evade input")
		return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("damage"):
			match outcome.get("family"):
				&"fixture/duelist": _strikes.append(outcome.at)
				P12:
					if outcome.get("target") == EDGE:
						_outer_hits.append(outcome.at)
					else:
						_retaliation.append(outcome.at)
	var view := _read_view(tick)
	if _mode in SERIES:
		_observe_series(tick, view)
		return
	if view == null or view.others.size() != 1 or view.others[0].id != TARGET:
		_finish(false, "view")
		return
	_display.display(view)
	if tick == IMPACT:
		var pulse := view.cues.any(func(cue: StarterCombat.Cue) -> bool: return cue.id == P12)
		_sample = [view.player.hp.native_at_scale(0), view.barrier.native_at_scale(0),
			view.others[0].hp.native_at_scale(2 if _rank >= 3 else 0), pulse]
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == IMPACT + 2:
		var eligible := not _mode.ends_with("evade")
		var triggers := eligible and _rank > 0
		var expected_damage: int = [0, 8, 12][mini(_rank, 2)] if triggers else 0
		var expected := [100, 1 if eligible else 17, 356 - expected_damage, triggers]
		match _mode:
			"three": expected = [100, 1, 34208, true]
			"four": expected = [100, 1, 34112, true]
			"mixed": expected = [92, 0, 34100, true]
			"capped": expected = [37, 0, 33800, true]
			"wrath-evade": expected = [100, 17, 35600, false]
		_finish(_sample == expected and _strikes == ([IMPACT] if eligible else [])
			and _retaliation == ([IMPACT] if triggers else []) and (_capture.is_empty() or _captured), "complete")


func _observe_series(tick: int, view: StarterEncounter.View) -> void:
	if view == null or view.others.size() != 2:
		_finish(false, "series view")
		return
	_display.display(view)
	var last := 199 if _mode == "rested" else 79
	if tick in _retaliation:
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == P12:
				_sample.append([tick, cue.reach])
	if tick == last and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == last + 2:
		var expected_strikes := [19, 199] if _mode == "rested" else [19, 49, 79]
		var radius := 64.0 if _mode == "series" else 48.0
		var expected_outer := [79] if _mode == "series" else []
		_finish(_strikes == expected_strikes and _retaliation == [19, last] and _outer_hits == expected_outer
			and _sample == [[19, 48.0], [last, radius]] and (_capture.is_empty() or _captured), "series complete")


func _submit(tick: int, command: PlayerCommand) -> bool:
	var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, tick, command.action, command)
	return _encounter.submit(SEAT, intent) == RunAuthority.Admission.QUEUED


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


func _save(tick: int = IMPACT) -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("reprisal-%d.png" % tick)) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "stage": stage, "mode": _mode,
		"strikes": _strikes, "retaliation": _retaliation, "sample": _sample}
	if _mode in SERIES:
		receipt["outer_hits"] = _outer_hits
	print("C09_REPRISAL ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
