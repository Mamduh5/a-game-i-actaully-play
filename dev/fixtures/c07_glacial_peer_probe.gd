extends "res://dev/fixtures/wp25_native_passage_probe.gd"
## Exercise the approved Glacial lane on an authenticated host and guest.

const Lane := preload("res://dev/fixtures/c07_glacial_probe.gd")
const Roster := preload("res://src/catalog/starter_roster.tres")
const SampleTicks := [0, 1, 61, 121, 125]
const LastTick := 125

var _encounter: StarterEncounter
var _caster: StringName
var _arm: String
var _capture: String
var _display: StarterEncounterView
var _captured := false
var _acknowledged := false
var _views: Array[Array] = []
var _strikes: Array[int] = []
var _reactions: Array[int] = []


func _ready() -> void:
	_caster = StringName(OS.get_environment("AGIP_GLACIAL_CASTER"))
	_arm = OS.get_environment("AGIP_GLACIAL_ARM")
	_capture = OS.get_environment("AGIP_GLACIAL_CAPTURE")
	super._ready()
	if not is_processing():
		return
	if _caster not in [HOST, GUEST] or _arm not in ["creature", "tangent", "solid", "force"]:
		_finish(false)
		return
	if _role == "guest" and DisplayServer.get_name() != "headless":
		var floor := WorldExploration.create(WorldTopology.generate(Lane.SEED), [GUEST])
		if floor == null or not Lane.add_lane_cover(floor, _arm):
			_finish(false)
			return
		_display = StarterEncounterView.new()
		_display.position = Vector2(270, 40)
		_display.scale = Vector2(2.5, 2.5)
		add_child(_display)
		_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
		var title := Label.new()
		title.position = Vector2(408, 48)
		title.add_theme_font_size_override("font_size", 24)
		title.text = "Glacial Impact · %s caster · %s" % [String(_caster).capitalize(), _arm.capitalize()]
		add_child(title)


func _start_run() -> bool:
	var catalog := Roster.compile()
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = RUN
	setup.authority_id = HOST
	setup.seed = Lane.SEED
	setup.epoch = EPOCH
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: OUTSIDE, GUEST: OUTSIDE}
	var floor := WorldExploration.create(WorldTopology.generate(Lane.SEED), [HOST, GUEST])
	_encounter = Lane.assemble_lane(floor, setup, _caster, catalog, _arm) if floor != null else null
	if _encounter == null:
		return false
	_bridge = HostMovementBridge.new(_encounter)
	return true


func _publish_scope() -> bool:
	var baseline := MovementBaseline.new()
	baseline.realm = OUTSIDE
	baseline.state = _encounter.movement_state(GUEST, _baseline, 1)
	return (_bridge.bind(1, _connection, EPOCH, RUN, EPOCH, OUTSIDE, GUEST, _baseline)
		and _send(Kinds.BASELINE, baseline.pack()) and _publish_sample(0))


func _queue_command(command: NativeSessionHost.Command) -> bool:
	if _received_motion or _bridge.submit(_encounter, command) != Queued:
		return false
	_received_motion = true
	return true


func _advance_host() -> bool:
	return true


func _physics_process(_delta: float) -> void:
	if _role != "host" or not _received_motion or _encounter.next_tick() > LastTick:
		return
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _record_combat():
		_finish(false)
		return
	if tick == 1:
		var movement := _encounter.movement_state(GUEST, _baseline, tick + 1)
		if movement.acknowledged != 1 or not _send(Kinds.STATE, movement.pack()):
			_finish(false)
			return
	if tick in SampleTicks and not _publish_sample(tick):
		_finish(false)


func _record_combat() -> bool:
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if not outcome.get("damage", false):
			continue
		if outcome.owner != _caster or outcome.target != Lane.TARGET:
			return false
		match outcome.family:
			&"W01": _strikes.append(outcome.at)
			Lane.REACTION: _reactions.append(outcome.at)
			_: return false
	return true


func _publish_sample(tick: int) -> bool:
	var view := _encounter.view_for(GUEST)
	var state := _encounter.movement_state(GUEST, _baseline, tick + 1)
	return (_record_view(view, tick)
		and _send(Kinds.VIEW, RecipientView.pack_encounter(view, state, OUTSIDE, _encounter.party_statuses(), null)))


func _receive_view(peer: ENetPacketPeer, frame: NativeSessionFrame, _body: PackedByteArray) -> bool:
	if _replica.receive_frame(frame) != GuestReplica.Acceptance.APPLIED:
		return false
	var view := _replica.encounter_view(GUEST, RunAuthority.MAX_TICK)
	if (view == null or _views.size() >= SampleTicks.size() or view.tick != SampleTicks[_views.size()]
			or not _record_view(view, view.tick)):
		return false
	if _display != null:
		_display.display(view)
		if view.tick == 61:
			RenderingServer.frame_post_draw.connect(_save_frame, CONNECT_ONE_SHOT)
	if view.tick == 0:
		# A real authenticated stationary input preserves the certified lane.
		var packet := _movement.issue(PlayerCommand.new(PlayerCommand.MOVE_AXES))
		return not packet.is_empty() and _link.send(peer, SEQUENCED, EPOCH, 1, packet) == OK
	if view.tick != LastTick:
		return true
	_frames[RELIABLE] = true
	return (_acknowledged and (_display == null or _captured)
		and _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) == OK)


func _finish_guest_move(_peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	_acknowledged = scope.state.tick == 1 and scope.state.acknowledged == 1
	_frames[SEQUENCED] = _acknowledged
	return _acknowledged


func _record_view(view: StarterEncounter.View, tick: int) -> bool:
	var target: StarterEncounter.Fighter
	var receiver: Array = []
	var cues: Array[Array] = []
	for actor: StarterEncounter.Fighter in view.others:
		if actor.id == Lane.TARGET:
			target = actor
		elif actor.id == Lane.RECEIVER:
			receiver = [actor.at.x, actor.at.y, actor.hp.native_at_scale(2), actor.chilled]
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == Lane.REACTION:
			cues.append([snappedf(cue.position.x, 0.000001), snappedf(cue.position.y, 0.000001)])
	if target == null:
		return false
	_views.append([tick, snappedf(target.at.x, 0.000001), target.hp.native_at_scale(2),
		target.chilled, cues, receiver])
	return true


func _save_frame() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("glacial-61.png")) == OK


func _host_verdict() -> bool:
	return (_encounter.next_tick() == LastTick + 1 and _strikes == Lane.STRIKES
		and _reactions == ([61] if Lane.IMPACT_DAMAGE.has(_arm) else []))


func _finish(passed: bool) -> void:
	set_physics_process(false)
	print("C07_GLACIAL_PEER ", JSON.stringify({"role": _role, "arm": _arm, "caster": _caster,
		"passed": passed, "views": _views, "strikes": _strikes, "reactions": _reactions}))
	super._finish(passed)
