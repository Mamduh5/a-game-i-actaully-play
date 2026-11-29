extends Node2D
## Compare the paid Sword sector and its delayed spectral copy against live geometry.

const SEAT := &"player"
const TARGET := &"first"
const RUN := &"c08-echo-strike"
const REALM := WorldTopology.OVERWORLD
const P10 := StarterCombat.ECHO_STRIKE
const SEED := 3207
const RANKS := {"plain": 0, "sword": 1, "pair": 1, "moved": 1, "newcomer": 1, "late-wall": 1, "covered": 1, "compressed": 1}

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _mode: String
var _rank: int
var _capture: String
var _captured: bool
var _hits: Array = []
var _cue_ticks: Array[int] = []
var _floor: WorldExploration
var _samples: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not RANKS.has(args[0]) or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_rank = RANKS[_mode]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	_floor = WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if _floor == null or not _assemble(_floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(233, 22)
	_display.scale = Vector2(2.0, 2.0)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], _floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(355, 36)
	title.add_theme_font_size_override("font_size", 22)
	title.text = "Echo Strike  /  " + _mode.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P10
	var build := StarterEncounter.Build.new()
	var hero := &"H04" if _mode == "compressed" else &"H01"
	build.preparation = RunPreparation.select(catalog, hero, &"W01", [&"", &""], slots, {hero: true})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if build.powers == null:
		return false
	for tick: int in range(20):
		if build.powers.rank(P10) == _rank:
			break
		var offer := build.powers.read_offer(build.powers.earn(tick))
		if offer.options.has(P10) and build.powers.select(offer.ordinal, P10) != RunRewardQueue.Selection.APPLIED:
			return false
	if build.powers.rank(P10) != _rank:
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
	enemy.family = &"fixture/armored"
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(16)
	enemy.radius = 10.0
	enemy.sight = 5.0
	enemy.attack_range = 5.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 18
	enemy.recovery_ticks = 300
	if _encounter == null or not _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(120, 128)):
		return false
	if _mode in ["pair", "newcomer"]:
		var y := 150 if _mode == "pair" else 213
		if not _encounter.place_enemy(&"second", enemy, RealmSweep.Point.new(118, y)):
			return false
	return _mode != "covered" or _add_wall()


func _add_wall() -> bool:
	var wall := RealmOutline.Edge.new()
	wall.first = RealmSweep.Point.new(96, 100)
	wall.last = RealmSweep.Point.new(96, 165)
	return _floor.geometry().add_segment(&"cover", 0, wall, WorldExploration.SEALED_BLOCKER, true)


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 2 and _mode == "compressed":
		var command := PlayerCommand.new(PlayerCommand.MANUAL, 70, 128)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "manual")
			return
	if tick == 10:
		if _mode == "late-wall" and not _add_wall():
			_finish(false, "wall")
			return
		if _mode in ["moved", "newcomer"]:
			if not _move(TARGET, 120, 213) or (_mode == "newcomer" and not _move(&"second", 118, 144)):
				_finish(false, "motion")
				return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("family") == &"W01":
			_hits.append([tick, String(outcome.target)])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient")
		return
	_display.display(view)
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.ECHO_SWORD and cue.impact == tick:
			_cue_ticks.append(tick)
	var due := 13 if _mode == "compressed" else 25
	if tick in [1, due]:
		_samples.append([tick, _hp(TARGET), _hp(&"second") if _mode in ["pair","newcomer"] else -1])
	if tick == due + 1 and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 28:
		var expected: Array = [] if _mode == "covered" else [[1, "first"]]
		if _mode == "pair":
			expected.append([1, "second"])
		if _mode in ["sword", "pair", "compressed"]:
			expected.append([due, "first"])
		if _mode in ["pair", "newcomer"]:
			expected.append([due, "second"])
		var cues: Array = [] if _mode in ["covered", "plain"] else [due]
		var first_hp := 400 if _mode == "covered" else (370 if _mode in ["sword", "pair", "compressed"] else 380)
		var second_hp := 370 if _mode == "pair" else 390
		var damage_ok: bool = _samples[1][1] == first_hp and (_mode not in ["pair","newcomer"] or _samples[1][2] == second_hp)
		_finish(_hits == expected and _cue_ticks == cues and damage_ok and (_capture.is_empty() or _captured), "complete")


func _hp(id: StringName) -> int:
	return _encounter._kernel.actor_snapshot(id).hp.amount.native_at_scale(0)


func _move(id: StringName, x: int, y: int) -> bool:
	var result := _floor.geometry().displace_circle(id, 0, RealmSweep.Point.new(x, y), WorldExploration.BLOCKER)
	return result != null and result.finish.x == x and result.finish.y == y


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
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("echo.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C08_ECHO ", JSON.stringify({"passed": passed, "stage": stage, "arm": _mode,
		"hits": _hits, "cue_ticks": _cue_ticks, "hp": _samples}))
	get_tree().quit(0 if passed else 1)
