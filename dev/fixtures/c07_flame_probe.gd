extends Node2D
## Compare the same native Sword delivery with and without Flame equipped.

const SEAT := &"player"
const TARGET := &"target"
const WITNESS := &"witness"
const RUN := &"c07-flame"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const SAMPLES := [1, 61, 121, 181, 191]

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _equipped: bool
var _alchemist: bool
var _catalytic: Array[int] = []
var _sustained: bool
var _paired: bool
var _ground_probe: bool
var _bloodfire: bool
var _capture: String
var _captured := true
var _strikes: Array[int] = []
var _burn_ticks: Array[int] = []
var _shocks: Array[int] = []
var _field_ticks: Array[int] = []
var _observations: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 2 or args[0] not in ["flame", "plain", "shock", "flame-cadence", "bloodfire", "field-control",
			"catalytic", "catalytic-single"]
			or not DirAccess.dir_exists_absolute(args[1])):
		_finish(false)
		return
	_equipped = args[0] != "plain"
	_alchemist = args[0] in ["catalytic", "catalytic-single"]
	_sustained = _alchemist or args[0] in ["shock", "flame-cadence"]
	_paired = args[0] in ["shock", "catalytic"]
	_ground_probe = args[0] in ["bloodfire", "field-control"]
	_bloodfire = args[0] == "bloodfire"
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false)
		return
	_display.position = Vector2(320, 112)
	_display.scale = Vector2(2, 2)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(320, 38)
	title.add_theme_font_size_override("font_size", 30)
	title.text = "Sword with Flame" if _equipped else "Sword with empty rune slots"
	if _alchemist:
		title.text = "Catalytic Reaction" if _paired else "Alchemist with Flame alone"
	elif _paired:
		title.text = "Thermal Shock"
	elif _ground_probe:
		title.text = "Bloodfire" if _bloodfire else "Flame alone"
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var build := StarterEncounter.Build.new()
	var rune: StringName = &"R04" if _equipped else &""
	var second: StringName = &"R05" if _paired else (&"R01" if _bloodfire else &"")
	var hero: StringName = &"H08" if _alchemist else &"H01"
	build.preparation = RunPreparation.select(catalog, hero, &"W01", [rune, second], slots,
		{&"R04": true, &"R05": true, &"H08": _alchemist})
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
	target.hp = Quantity.from_count(40 if _ground_probe else (300 if _sustained else 100))
	target.damage = Quantity.from_count(1)
	target.radius = 8.0
	target.sight = 10.0
	target.attack_range = 10.0
	target.attack_radius = 8.0
	target.windup_ticks = 1
	target.recovery_ticks = 1
	if _encounter == null or not _encounter.place_enemy(TARGET, target, RealmSweep.Point.new(120, 128)):
		return false
	if not _ground_probe:
		return true
	target.hp = Quantity.from_count(100)
	return _encounter.place_enemy(WITNESS, target, RealmSweep.Point.new(146, 128))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	var move_tick := 62 if _ground_probe else (182 if _sustained else 2)
	if tick == move_tick:
		var move := PlayerCommand.new(PlayerCommand.MOVE_TO, 46 if _ground_probe else 62, 128 if _ground_probe else 215)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, move.action, move)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false)
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false)
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if (outcome.get("target") == WITNESS and outcome.get("damage") and outcome.get("owner") == SEAT
				and outcome.get("family") == StarterCombatRules.BLOODFIRE):
			_field_ticks.append(outcome.at)
		if outcome.get("target") == TARGET and outcome.get("damage") and outcome.get("owner") == SEAT:
			if outcome.get("family") == &"W01":
				_strikes.append(outcome.at)
			elif outcome.get("family") == StarterCombatRules.CATALYTIC_REACTION:
				_catalytic.append(outcome.at)
			elif outcome.get("family") == CombatBurn.FAMILY:
				_burn_ticks.append(outcome.at)
			elif outcome.get("family") == StarterCombatRules.THERMAL_SHOCK:
				_shocks.append(outcome.at)
	var view := _read_view(tick)
	if view == null:
		_finish(false)
		return
	_display.display(view)
	if _ground_probe:
		if tick in [61, 90, 91, 121, 151, 152] and not _observe_field(tick, view):
			_finish(false)
		elif tick == 153:
			_finish(_captured and _strikes == [1, 61] and _field_ticks == ([91, 121, 151] if _bloodfire else [])
				and _encounter.movement_acknowledgement(SEAT) == 1)
		return
	if tick in SAMPLES and not _observe(tick, view):
		_finish(false)
		return
	if tick == (237 if _sustained else 192):
		var expected := [61, 121, 181] if _equipped else []
		var strikes := [1, 61, 121, 181] if _sustained else [1]
		var next_event := _encounter._kernel.next_due()
		_finish(_captured and _strikes == strikes and _burn_ticks == expected
			and _shocks == ([61, 181] if _paired else [])
			and _catalytic == ([61, 121, 181] if _alchemist and _paired else [])
			and _encounter.movement_acknowledgement(SEAT) == 1 and view.player.at.y >= 210
			and (next_event != null and next_event.tick == 241 if _sustained else next_event == null))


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
	if view.others.size() != 1 or view.others[0].id != TARGET:
		return false
	var target := view.others[0]
	var hp: int = target.hp.native_at_scale(0)
	var burning := false
	var shock := false
	var catalytic := false
	for cue: StarterCombat.Cue in view.cues:
		if is_equal_approx(cue.position.x, target.at.x) and is_equal_approx(cue.position.y, target.at.y):
			burning = burning or cue.id == CombatBurn.FAMILY
			shock = shock or cue.id == StarterCombatRules.THERMAL_SHOCK
			catalytic = catalytic or cue.id == StarterCombatRules.CATALYTIC_REACTION
	if not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	var expected_hp := {61: 73, 121: 65, 181: 57, 191: 57}
	if _sustained:
		expected_hp = {1: 280, 61: 253, 121: 225, 181: 197, 191: 197}
		var damage := 12 * (int(tick >= 61) + int(tick >= 181)) if _paired else 0
		if _alchemist:
			if _paired:
				damage += 15 * (int(tick >= 61) + int(tick >= 121) + int(tick >= 181))
			_observations.append([tick, hp, burning, target.chilled, shock, catalytic])
		else:
			_observations.append([tick, hp, burning, target.chilled, shock])
		if catalytic != (_alchemist and _paired and tick in [61, 121, 181]):
			return false
		return (hp == expected_hp[tick] - damage and burning == (tick in [61, 121, 181])
			and target.chilled == _paired and shock == (_paired and tick in [61, 181]))
	_observations.append([tick, hp, burning])
	return hp == (expected_hp.get(tick, 80) if _equipped else 80) and burning == (_equipped and tick in [61, 121, 181])


func _observe_field(tick: int, view: StarterEncounter.View) -> bool:
	if view.others.size() != 1 or view.others[0].id != WITNESS:
		return false
	var hp: int = view.others[0].hp.native_at_scale(0)
	var fields: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombatRules.BLOODFIRE:
			fields.append([cue.position.x, cue.position.y, cue.reach, cue.impact, cue.ends])
	_observations.append([tick, hp, fields])
	if tick in [91, 152] and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	var expected_hp := {91: 95, 121: 90, 151: 85, 152: 85}
	var expected_fields := [[120.0, 128.0, 28.0, 61, 151]] if _bloodfire and tick < 151 else []
	return hp == (expected_hp.get(tick, 100) if _bloodfire else 100) and fields == expected_fields


func _save(tick: int) -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("flame-%d.png" % tick)) == OK and _captured


func _finish(passed: bool) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "equipped": _equipped, "strikes": _strikes,
		"burn_ticks": _burn_ticks, "observations": _observations}
	if _alchemist:
		receipt["catalytic"] = _catalytic
	if _sustained:
		receipt["shocks"] = _shocks
		receipt["paired"] = _paired
	if _ground_probe:
		receipt["field_ticks"] = _field_ticks
	print("C07_FLAME ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
