extends Node2D
## Compare a Bow shot at a pursuing enemy with and without the offered power.

const SEAT := &"player"
const TARGET := &"pursuer"
const LURE := &"lure"
const RUN := &"c08-sharpsight"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const EXTENDED_MODES := ["extended", "short-window", "extended-dodge"]
const ADAPTIVE_MODES := ["adaptive", "rank-two", "adaptive-dodge"] + EXTENDED_MODES

var _floor: WorldExploration
var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _mode: String
var _capture: String
var _captured := false
var _rank: int
var _committed_heading: RealmSweep.Point
var _launches: Array[int] = []
var _hits: Array[int] = []
var _samples: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 2 or (args[0] not in ["lead", "plain", "dodge"] and args[0] not in ADAPTIVE_MODES)
			or not DirAccess.dir_exists_absolute(args[1])):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	_floor = WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if _floor == null or not _assemble():
		_finish(false, "assembly")
		return
	_display.position = Vector2(284, 48)
	_display.scale = Vector2(2.5, 2.5)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], _floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(450, 48)
	title.add_theme_font_size_override("font_size", 24)
	title.text = "Sharpsight  /  " + _mode.capitalize()
	add_child(title)


func _assemble() -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = Sharpsight.ID
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W02", [&"", &""], slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	var wanted := 0 if _mode == "plain" else 1
	if _mode in ADAPTIVE_MODES:
		wanted = 2 if _mode == "rank-two" else 3
	if _mode in ["extended", "extended-dodge"]:
		wanted = 4
	for slot: int in range(20):
		if build.powers.rank(Sharpsight.ID) >= wanted:
			break
		var offer := build.powers.read_offer(build.powers.earn(slot))
		if offer.options.has(Sharpsight.ID):
			if build.powers.select(offer.ordinal, Sharpsight.ID) != RunRewardQueue.Selection.APPLIED:
				return false
	_rank = build.powers.rank(Sharpsight.ID)
	if _rank != wanted:
		return false
	build.start = RealmSweep.Point.new(72, 128)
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
	_encounter = StarterEncounter.assemble(setup, SEAT, _floor, {SEAT: build})
	if _encounter == null:
		return false
	var lure := _rules(LURE)
	var pursuer := _rules(TARGET)
	pursuer.foes = [LURE]
	if _mode not in ADAPTIVE_MODES:
		pursuer.stride = 1.4
	return (_encounter.place_enemy(TARGET, pursuer, RealmSweep.Point.new(196, 40))
		and _encounter.place_enemy(LURE, lure, RealmSweep.Point.new(196, 232)))


static func _rules(faction: StringName) -> WorldEnemy.Rules:
	var result := WorldEnemy.Rules.new()
	result.faction = faction
	result.family = &"fixture/sharpsight"
	result.hp = Quantity.from_count(100)
	result.damage = Quantity.from_count(1)
	result.radius = 8.0
	result.sight = 240.0
	result.attack_range = 10.0
	result.attack_radius = 8.0
	result.windup_ticks = 6
	result.recovery_ticks = 30
	return result


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 1:
		var select := PlayerCommand.new(PlayerCommand.TARGET, 196, 40)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, select.action, select)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "target")
			return
	if tick == 62 and _mode == "dodge":
		if not _floor.geometry().commit_circle_pose(LURE, 0, RealmSweep.Point.new(196, 22)):
			_finish(false, "turn")
			return
	if _mode in ADAPTIVE_MODES and tick >= 59 and not _place_accelerating_target(tick):
		_finish(false, "controlled movement")
		return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("weapon") == &"W02":
			_launches.append(tick)
		if outcome.get("target") == TARGET and outcome.get("family") == &"W02" and outcome.get("damage"):
			_hits.append(outcome.at)
	var view := _read_view(tick)
	if view == null:
		_finish(false, "view")
		return
	_display.display(view)
	if not _observe(tick, view):
		_finish(false, "sample")
		return
	if tick == 83:
		if _mode in ADAPTIVE_MODES:
			var late_hits := _hits.filter(func(at: int) -> bool: return at > 61)
			var expected_late := 1 if _mode in ["adaptive", "extended"] else 0
			_finish(_launches == [1, 61] and late_hits.size() == expected_late
				and (_capture.is_empty() or _captured), "complete")
			return
		var expected_hits := 1 if _mode == "lead" else 0
		_finish(_launches == [1, 61] and _hits.size() == expected_hits
			and (_hits.is_empty() or _hits[0] > 61) and (_capture.is_empty() or _captured), "complete")


func _place_accelerating_target(tick: int) -> bool:
	var y := 128.0
	match tick:
		59: y = 126.5
		60: y = 127.0
		_:
			var elapsed := tick - 61
			var span := mini(elapsed, 12 if _mode in EXTENDED_MODES else 8)
			y += -3.0 * elapsed if _mode in ["adaptive-dodge", "extended-dodge"] else elapsed + 0.25 * span * (span + 1)
	return _floor.geometry().commit_circle_pose(TARGET, 0, RealmSweep.Point.new(196, y))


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
	var arrow: StarterCombat.Cue
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == &"W02":
			arrow = cue
			break
	if tick == 61:
		if arrow == null:
			return false
		_committed_heading = arrow.heading
		if (_rank == 0 and arrow.heading.y >= 0.0) or (_rank > 0 and arrow.heading.y <= 0.05):
			return false
	if _committed_heading != null and arrow != null:
		if arrow.heading.x != _committed_heading.x or arrow.heading.y != _committed_heading.y:
			return false
	if tick in [1, 61, 65, 83]:
		for fighter: StarterEncounter.Fighter in view.others:
			if fighter.id == TARGET:
				var vector: Array = [] if arrow == null else [
					snappedf(arrow.heading.x, 0.000001), snappedf(arrow.heading.y, 0.000001)]
				_samples.append([tick, snappedf(fighter.at.y, 0.000001), fighter.hp.native_at_scale(0), vector])
				if not _capture.is_empty() and tick == 65:
					RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
				return true
		return false
	return true


func _save() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("sharpsight-65.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C08_SHARPSIGHT ", JSON.stringify({"passed": passed, "stage": stage, "mode": _mode, "rank": _rank,
		"launches": _launches, "hits": _hits, "samples": _samples}))
	get_tree().quit(0 if passed else 1)
