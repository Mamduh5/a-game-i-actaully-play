extends Node2D
## Normal H09 manual input against the authoritative floor and a serialized recipient view.

const SEAT := &"player"
const REALM := WorldTopology.OVERWORLD
const RUN := &"c05-formation"
const ARMS := ["formation", "occupied", "occluded", "far", "rescue", "recast", "resonance",
	"rank-1", "rank-2", "rank-3", "rank-4", "rank-5", "rank-late"]
const P16 := StarterCombatRules.LINGERING_ESSENCE

var _arm: String
var _capture: String
var _saved := false
var _encounter: StarterEncounter
var _floor: WorldExploration
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _label := Label.new()
var _inputs: Array = []
var _samples: Array = []
var _sequence: int
var _pulse_tick: int
var _pulse_targets: Array[StringName] = []
var _ranks: RunRewardQueue
var _ranked := false
var _expiry := 181
var _restored := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ARMS or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_ranked = _arm.begins_with("rank-")
	if _ranked:
		_expiry = 1 + [180, 225, 270, 270, 315, 315][_arm.trim_prefix("rank-").to_int()]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	_floor = WorldExploration.create(WorldTopology.generate(3207), [SEAT])
	if _floor == null or not _assemble():
		_finish(false, "assembly")
		return
	_display.position = Vector2(165, 10)
	_display.scale = Vector2(2.6, 2.6)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], _floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	_label.position = Vector2(250, 38)
	_label.add_theme_font_size_override("font_size", 24)
	add_child(_label)


func _assemble() -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var owned: Dictionary[StringName, bool] = {LivingFormation.HERO: true}
	if _ranked:
		slots[0] = P16
		owned[P16] = true
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, LivingFormation.HERO, &"W01", [&"", &""], slots, owned)
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(3207), SEAT)
	_ranks = build.powers
	if _ranked and not _learn(_arm.trim_prefix("rank-").to_int(), 0):
		return false
	build.start = RealmSweep.Point.new(62, 153)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = RUN
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = 3207
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	_encounter = StarterEncounter.assemble(setup, SEAT, _floor, {SEAT: build})
	if _encounter == null:
		return false
	if _arm == "resonance":
		return _place_resonance_attackers()
	if _arm == "rescue":
		return _floor.reserve_route_approach(&"pending_rescue", RealmSweep.Point.new(190, 101))
	if _arm == "occluded":
		var edge := RealmOutline.Edge.new()
		edge.first = RealmSweep.Point.new(110, 70)
		edge.last = RealmSweep.Point.new(110, 180)
		return _floor.geometry().add_segment(&"screen", 0, edge, WorldExploration.SEALED_BLOCKER, true)
	return true


func _learn(wanted: int, tick: int) -> bool:
	for attempt: int in 32:
		if _ranks.rank(P16) == wanted:
			return true
		var offer := _ranks.read_offer(_ranks.earn(tick))
		if offer == null:
			return false
		if offer.options.has(P16) and _ranks.select(offer.ordinal, P16) != RunRewardQueue.Selection.APPLIED:
			return false
	return _ranks.rank(P16) == wanted


func _place_resonance_attackers() -> bool:
	var foe := WorldEnemy.Rules.new()
	foe.faction = &"ridge"
	foe.foes = [WorldEnemy.PARTY]
	foe.family = &"fixture/resonance_strike"
	foe.hp = Quantity.from_count(100)
	foe.damage = Quantity.from_count(4)
	foe.radius = 3.0
	foe.sight = 220.0
	foe.attack_range = 210.0
	foe.attack_radius = 20.0
	foe.windup_ticks = 8
	foe.recovery_ticks = 78
	foe.shield_interceptable = true
	return (_encounter.place_enemy(&"near", foe, RealmSweep.Point.new(241, 141))
		and _encounter.place_enemy(&"mid", foe, RealmSweep.Point.new(241, 148))
		and _encounter.place_enemy(&"far", foe, RealmSweep.Point.new(241, 155)))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if _arm == "resonance":
		_step_resonance(tick)
		return
	if tick == 1 or (_arm == "recast" and tick in [2, 121, 122]):
		var x := 190
		var y := 133
		if _arm == "occupied" or tick == 121:
			x = 90
			y = 137
		elif _arm == "far":
			x = 450
		elif tick == 122:
			x = 85
			y = 76
		_sequence += 1
		var command := PlayerCommand.new(PlayerCommand.MANUAL, x, y)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, _sequence, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "input")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "closure")
		return
	if _arm == "rank-late" and tick == 2 and not _learn(5, tick):
		_finish(false, "late rank")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.has("manual"):
			_inputs.append([tick, outcome.manual])
	var view := _read_view(tick)
	if view == null:
		_finish(false, "view")
		return
	_display.display(view)
	var visible := view.cues.filter(func(cue: StarterCombat.Cue) -> bool: return cue.id == LivingFormation.ID)
	var span := _floor.formation_span(SEAT)
	var solids := 0
	if not span.is_empty():
		for id: StringName in LivingFormation.ids(SEAT, span[0]):
			if _floor.geometry().circle_center(id, 0) != null:
				solids += 1
	if tick in [1, 2, 8, 120, 121, 122, 180, 181, 301, 302] or (_ranked and tick in [_expiry - 1, _expiry]):
		_samples.append([tick, solids, visible.size(), view.manual_ready])
	_label.text = "Living Formation  /  %d standing" % solids
	var active := _ranked or _arm in ["formation", "recast"]
	var expected := 3 if active and tick < (302 if _arm == "recast" else _expiry) else 0
	if solids != expected or (expected == 0 and not visible.is_empty()) or (expected == 3 and visible.is_empty()):
		_finish(false, "lifetime or cue")
		return
	if _ranked and expected > 0 and (span != [1, _expiry]
			or visible.any(func(cue: StarterCombat.Cue) -> bool: return cue.ends != _expiry)):
		_finish(false, "paid expiry")
		return
	if _ranked and tick == _expiry - 1:
		var saved := _floor.checkpoint()
		var restored := WorldExploration.restore(saved, [SEAT])
		_restored = (restored != null and restored.checkpoint() == saved and restored.expire_formations(_expiry - 1)
			and restored.formation_span(SEAT) == span and restored.expire_formations(_expiry)
			and restored.formation_span(SEAT).is_empty())
		if not _restored:
			_finish(false, "restore")
			return
	var capture_tick := 181 if _ranked and _expiry > 181 else 8
	if tick == capture_tick and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == (302 if _arm == "recast" else (_expiry if active else 12)):
		var expected_inputs: Array = [[1, active]]
		if _arm == "recast":
			expected_inputs.append_array([[2, false], [121, false], [122, true]])
		_finish(_inputs == expected_inputs and (_capture.is_empty() or _saved), "complete")


func _step_resonance(tick: int) -> void:
	var command: PlayerCommand
	if tick == 2:
		command = PlayerCommand.new(PlayerCommand.MANUAL, 190, 133)
	elif tick == 3:
		command = PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 181)
	if command != null:
		_sequence += 1
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, _sequence, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "resonance input")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "resonance closure")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if (outcome.get("family") == &"object_reaction" and outcome.get("owner") == SEAT
				and outcome.get("damage") and not outcome.get("pushed")):
			_pulse_targets.append(outcome.target)
	var view := _read_view(tick)
	if view == null:
		_finish(false, "resonance view")
		return
	_display.display(view)
	_label.text = "Structural Resonance"
	if _pulse_tick == 0:
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == LivingFormation.RESONANCE:
				_pulse_tick = cue.impact
				if not _capture.is_empty():
					RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
				break
	if tick == 24:
		var pulse_member := LivingFormation.ids(SEAT, 2)[1]
		var hp: int = _encounter._kernel.actor_vitals(SEAT).hp.native_at_scale(0)
		var durability := _floor._durability.get(pulse_member) as Quantity
		_finish(_pulse_tick == 10 and _pulse_targets.size() == 3 and hp == 100
			and durability != null and durability.native_at_scale(0) == 28 and (_capture.is_empty() or _saved),
			"resonance complete")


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
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("formation.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	if _arm == "resonance":
		print("C05_RESONANCE ", JSON.stringify({"passed": passed, "stage": stage, "pulse_tick": _pulse_tick,
			"targets": _pulse_targets, "commands": _sequence}))
		get_tree().quit(0 if passed else 1)
		return
	var receipt := {"passed": passed, "stage": stage, "arm": _arm, "inputs": _inputs, "samples": _samples}
	if _ranked:
		receipt.merge({"rank": _ranks.rank(P16) if _ranks != null else -1, "expiry": _expiry, "restored": _restored})
	print("C05_FORMATION ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
