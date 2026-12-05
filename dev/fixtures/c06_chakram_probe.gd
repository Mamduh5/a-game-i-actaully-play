extends Node2D
## Real starter encounter input and scoped views for both flight stages.

const SEAT := &"player"
const RUN := &"c06-chakram"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const P15 := StarterCombatRules.SPATIAL_REACH
const RANKS := {"rank-base": 0, "rank-range": 1, "rank-adaptive": 3, "rank-edge": 5,
	"rank-late": 0, "rank-tie": 5, "rank-cover": 5}

var _floor: WorldExploration
var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _cells: Array[Vector2i] = [Vector2i.ZERO]
var _capture: String
var _blocked: bool
var _saved := true
var _launches: Array[int] = []
var _hits: Array[Array] = []
var _samples: Array[Array] = []
var _arm: String
var _ranks: RunRewardQueue
var _rear_hp: Array[int] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if (args.size() != 2 or (args[0] not in ["open", "screens"] and not RANKS.has(args[0]))
			or not DirAccess.dir_exists_absolute(args[1])):
		_finish(false)
		return
	_arm = args[0]
	_blocked = _arm == "screens"
	_capture = args[1] if DisplayServer.get_name() != "headless" else ""
	if not _assemble():
		_finish(false)
		return
	_display.position = Vector2(216, 110)
	_display.scale = Vector2(2, 2)
	if RANKS.has(_arm):
		_display.position = Vector2(40, 74)
		_display.scale = Vector2(1.7, 1.7)
	add_child(_display)
	_render_floor()
	var title := Label.new()
	title.position = Vector2(216, 38)
	title.add_theme_font_size_override("font_size", 30)
	title.text = "Chakram / Two obstructions" if _blocked else "Chakram / Return to a moving owner"
	add_child(title)


func _assemble() -> bool:
	var layout := WorldTopology.generate(SEED)
	_floor = WorldExploration.create(layout, [SEAT])
	if (_floor == null or (_blocked and not _screen(&"outbound", 178))
			or (_arm == "rank-cover" and not _screen(&"cutoff", 349))):
		return false
	if layout.contains_cell(Vector2i.RIGHT):
		_cells.append(Vector2i.RIGHT)
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var owned: Dictionary[StringName, bool] = {&"W07": true}
	if RANKS.has(_arm):
		slots[0] = P15
		owned[P15] = true
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W07", [&"", &""], slots, owned)
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	_ranks = build.powers
	if RANKS.has(_arm) and not _learn(RANKS[_arm], 0):
		return false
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
	_encounter = StarterEncounter.assemble(setup, SEAT, _floor, {SEAT: build})
	var target := WorldEnemy.Rules.new()
	target.faction = &"fixture"
	target.family = &"fixture/target"
	target.hp = Quantity.from_count(100)
	target.damage = Quantity.from_count(1)
	target.radius = 8.0
	target.sight = 10.0
	target.attack_range = 10.0
	target.attack_radius = 8.0
	target.windup_ticks = 1
	target.recovery_ticks = 1
	var front := RealmSweep.Point.new(130, 128)
	var rear := RealmSweep.Point.new(205, 128)
	if RANKS.has(_arm):
		rear.x = 336 if _arm == "rank-tie" else 357
	if _arm == "rank-adaptive":
		front.x = 90
		rear = RealmSweep.Point.new(162, 155)
	return (_encounter != null and _encounter.place_enemy(&"front", target, front)
		and _encounter.place_enemy(&"rear", target, rear))


func _learn(wanted: int, tick: int) -> bool:
	for attempt: int in 32:
		if _ranks.rank(P15) == wanted:
			return true
		var offer := _ranks.read_offer(_ranks.earn(tick))
		if offer == null:
			return false
		if offer.options.has(P15) and _ranks.select(offer.ordinal, P15) != RunRewardQueue.Selection.APPLIED:
			return false
	return _ranks.rank(P15) == wanted


func _screen(id: StringName, x: float) -> bool:
	var edge := RealmOutline.Edge.new()
	edge.first = RealmSweep.Point.new(x, 102)
	edge.last = RealmSweep.Point.new(x, 186)
	return _floor.geometry().add_segment(id, 0, edge, WorldExploration.BLOCKER, false)


func _render_floor() -> void:
	_display.prepare(_cells, _floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if _blocked and tick == 13:
		if not _screen(&"return", 100):
			_finish(false)
			return
		_render_floor()
	if _blocked and tick == 19:
		if not _floor.geometry().remove_mutable(&"return", 0):
			_finish(false)
			return
		_render_floor()
	if tick in [47, 61]:
		var command := PlayerCommand.new(PlayerCommand.MOVE_AXES, 0, 1 if tick == 47 else 0)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, tick, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false)
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false)
		return
	if _arm == "rank-late" and tick == 2 and not _learn(5, tick):
		_finish(false)
		return
	var sampled_rear := false
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("weapon") == &"W07":
			_launches.append(tick)
		if outcome.get("family") == &"W07" and outcome["damage"]:
			_hits.append([outcome["at"], outcome["target"]])
			sampled_rear = sampled_rear or (RANKS.has(_arm) and outcome.target == &"rear")
	if sampled_rear:
		_rear_hp.append(_encounter._kernel.actor_vitals(&"rear").hp.native_at_scale(0))
	var state := _encounter.movement_state(SEAT, 1, tick)
	if tick == 1 and not _replica.install_scope(REALM, state):
		_finish(false)
		return
	var body := RecipientView.pack_encounter(_encounter.view_for(SEAT), state, REALM, _encounter.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var packet := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, body))
	if _replica.receive_frame(NativeSessionFrame.read(packet, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		_finish(false)
		return
	var view := _replica.encounter_view(SEAT, tick)
	if view == null:
		_finish(false)
		return
	_display.display(view)
	if RANKS.has(_arm):
		_step_ranked(tick, view)
		return
	var expected_samples := [5, 11, 14, 20] if _blocked else [9, 26, 49, 55]
	if tick in expected_samples:
		if not _sample(view, tick):
			_finish(false)
			return
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 65:
		var expected := [[6, &"front"], [14, &"front"]] if _blocked else [
			[6, &"front"], [13, &"rear"], [37, &"rear"], [44, &"front"]]
		_finish(_saved and _hits == expected and _launches == [1] and view.cues.is_empty() and view.player.at.y > 150)


func _step_ranked(tick: int, view: StarterEncounter.View) -> void:
	if tick in [9, 29, 49]:
		var blade: StarterCombat.Cue
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == &"W07":
				blade = cue
		if blade != null:
			_samples.append([tick, snappedf(blade.position.x, 0.001), snappedf(blade.position.y, 0.001),
				snappedf(blade.heading.x, 0.001), snappedf(blade.heading.y, 0.001), blade.radius])
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == 70:
		var expected: Array[int] = []
		if _arm == "rank-range":
			expected = [76]
		elif _arm == "rank-tie":
			expected = [88, 76]
		elif _arm == "rank-edge":
			expected = [85, 73]
		var hits_match := _rear_hp == expected
		if _arm == "rank-adaptive":
			hits_match = (not _samples.is_empty() and _samples[0][4] == 0.259 and _hits.size() >= 2
				and _hits[0][1] == &"front" and _hits[1][1] == &"rear" and _rear_hp[0] == 88)
		_finish(_saved and hits_match and _launches == [1] and view.cues.is_empty()
			and view.player.at.y > 150)


func _sample(view: StarterEncounter.View, tick: int) -> bool:
	if view.cues.is_empty():
		if _blocked and tick == 14:
			_samples.append([tick, "behind cover"])
			return true
		_samples.append([tick, "finished"])
		return tick == (20 if _blocked else 55)
	if view.cues.size() != 1 or view.cues[0].id != &"W07" or view.cues[0].radius != 6.0:
		return false
	var blade := view.cues[0]
	_samples.append([tick, snappedf(view.player.at.y, 0.001), snappedf(blade.position.x, 0.001),
		snappedf(blade.position.y, 0.001), snappedf(blade.heading.x, 0.001), snappedf(blade.heading.y, 0.001)])
	if tick == 26 or (_blocked and tick == 11):
		return blade.heading.x == -1.0 and is_equal_approx(blade.position.x, 172.0 if _blocked else 322.0)
	if tick == 49:
		return blade.heading.y > 0.0 and blade.position.y > 128.0 and view.player.at.y > blade.position.y
	return tick < (20 if _blocked else 55)


func _save(tick: int) -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("chakram-%d.png" % tick)) == OK and _saved


func _finish(passed: bool) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "blocked": _blocked, "launches": _launches, "hits": _hits, "samples": _samples}
	if RANKS.has(_arm):
		receipt.merge({"arm": _arm, "rank": _ranks.rank(P15) if _ranks != null else -1, "rear_hp": _rear_hp})
	print("C06_CHAKRAM ", JSON.stringify(receipt, "", true, true))
	get_tree().quit(0 if passed else 1)
