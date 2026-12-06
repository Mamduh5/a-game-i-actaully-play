extends "res://dev/fixtures/c05_transmutation_peer_probe.gd"
## Verify the original paid formation expiry through the authenticated recipient.

const CAST_TICK := 2
const RANK_TICK := 30
const END_TICK := 321
const DISCLOSED_CELLS: Array[Vector2i] = [Vector2i.ZERO]
const MEMBERS := 3
const BASE_EXPIRY := CAST_TICK + LivingFormation.LIFETIME
const RANKED_EXPIRY := 317

var _floor_facts: Array[Array] = []
var _scopes: Array[Array] = []
var _expiry: int
var _revision := -1
var _guest_fenced := false


func _ready() -> void:
	super._ready()
	if _caster == GUEST:
		_ack_ticks.assign([1, _motion_tick])


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_FORMATION_ARM")
	_caster = StringName(OS.get_environment("AGIP_FORMATION_CASTER"))
	_capture = OS.get_environment("AGIP_FORMATION_CAPTURE")
	_capture_name = "formation-lifetime"
	_expiry = RANKED_EXPIRY if _arm == "ranked" else BASE_EXPIRY
	_motion_tick = _expiry + 1
	_rank = 5 if _arm == "ranked" else 0
	_sample_ticks = [0, 1, 2, 3, 29, 30, 31, 120, 181, 182, 183, 316, 317, 318, END_TICK]
	_capture_ticks = [181, 182, 317]
	return _arm in ["unlearned", "ranked", "late"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Living Formation / %s / %s caster" % [_arm, _caster]


func _hero_for(seat: StringName) -> StringName:
	return LivingFormation.HERO if seat == _caster else &"H01"


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _start_for(seat: StringName) -> RealmSweep.Point:
	return RealmSweep.Point.new(62, 128) if seat == _caster else RealmSweep.Point.new(225, 195)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 28, 128)


func _place_targets(_enemy: WorldEnemy.Rules) -> bool:
	return true


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion and _arm == "late" and _encounter.next_tick() == RANK_TICK:
		if not _learn_late(_encounter._seats[_caster].powers):
			_finish(false)
			return
	super._physics_process(delta)


func _learn_late(queue: RunRewardQueue) -> bool:
	for _attempt: int in 20:
		if queue.rank(POWER) == 5:
			return true
		var offer := queue.read_offer(queue.earn(RANK_TICK))
		if offer == null or (offer.options.has(POWER) and queue.select(offer.ordinal, POWER) != RunRewardQueue.Selection.APPLIED):
			return false
	return queue.rank(POWER) == 5


func _publish_scope() -> bool:
	var state := _encounter.movement_state(GUEST, _baseline, 1)
	return _send_terrain_scope(state) and _publish_sample(0)


func _before_publish_tick(tick: int) -> bool:
	var state := _encounter.movement_state(GUEST, _baseline, tick + 1)
	if state.revision == _revision:
		return true
	_baseline += 1
	state.baseline = _baseline
	# WP12 can replay the static edges. The changing circular members stay authoritative.
	state.permits_prediction = _encounter._floor.formation_span(_caster).is_empty()
	return _send_terrain_scope(state)


func _send_terrain_scope(state: MovementSnapshot) -> bool:
	var reset := MovementBaseline.new()
	reset.realm = OUTSIDE
	reset.state = state
	for edge: RealmOutline.Edge in StarterEncounterView.section_edges(DISCLOSED_CELLS, _encounter._geometry):
		var known := GuestMovement.Blocker.new()
		known.first = edge.first
		known.last = edge.last
		reset.blockers.append(known)
	if (not _bridge.bind(1, _connection, EPOCH, RUN, EPOCH, OUTSIDE, GUEST, _baseline)
			or not _send(Kinds.BASELINE, reset.pack())):
		return false
	_revision = state.revision
	_scopes.append(_terrain_fact(state, reset.blockers.size()))
	return true


func _receive_view(peer: ENetPacketPeer, frame: NativeSessionFrame, body: PackedByteArray) -> bool:
	if not super._receive_view(peer, frame, body):
		return false
	var snapshot := RecipientView.read(body)
	if snapshot == null:
		return false
	if snapshot.tick in [0, CAST_TICK, _expiry]:
		var state := _movement.confirmed_scope().state
		_scopes.append(_terrain_fact(state, _movement._known.size()))
		if snapshot.tick == CAST_TICK:
			_guest_fenced = _movement.issue(_caster_motion()).is_empty()
			return _guest_fenced
	if snapshot.tick == _expiry and _caster == GUEST:
		return _send_motion(peer, 2, _caster_motion())
	return true


static func _terrain_fact(state: MovementSnapshot, blockers: int) -> Array:
	return [state.tick, state.baseline, state.revision, state.permits_prediction, blockers]


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var active := tick >= CAST_TICK and tick < _expiry
	var visible: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == LivingFormation.ID:
			if cue.reach != LivingFormation.RADIUS or cue.impact != CAST_TICK or cue.ends != _expiry:
				return false
			visible.append([cue.position.x, cue.position.y, cue.impact, cue.ends])
	if active == visible.is_empty():
		return false
	if _role == "host":
		var span := _encounter._floor.formation_span(_caster)
		var solids := 0
		for member: StringName in LivingFormation.ids(_caster, CAST_TICK):
			if _encounter._geometry.circle_center(member, 0) != null:
				solids += 1
		var powers := _encounter._seats[_caster].powers
		_floor_facts.append([tick, solids, span, powers.rank(POWER)])
		if solids != (MEMBERS if active else 0) or span != ([CAST_TICK, _expiry] if active else []):
			return false
	_observations.append([tick, visible])
	return true


func _host_verdict() -> bool:
	var final_rank := 0 if _arm == "unlearned" else 5
	return (_encounter.next_tick() == END_TICK + 1 and _casts == [CAST_TICK]
		and _floor_facts.size() == _sample_ticks.size() and _floor_facts.back()[3] == final_rank
		and _scopes.size() == 3 and _encounter.movement_state(_caster, _baseline, END_TICK + 1).position.x < 62.0)


func _print_receipt(passed: bool) -> void:
	print("C10_FORMATION_PEER ", JSON.stringify({"passed": passed, "role": _role, "caster": _caster,
		"arm": _arm, "casts": _casts, "acks": _acks, "floor": _floor_facts, "scopes": _scopes,
		"guest_fenced": _guest_fenced, "observations": _observations}))
