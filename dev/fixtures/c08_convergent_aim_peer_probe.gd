extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Scripted enemy paths with one authenticated caster and one observing seat.

const NEAR := &"near"
const FAR := &"far"
const LAUNCH := 9
const SCREEN_X := 120.0
const SCREEN_TOP := 141.0
const SCREEN_BOTTOM := 146.0
const SAMPLE_TICKS := [0, 1, 8, 9, 10, 12, 15, 16, 17, 18, 19, 31, 35]
const ARMS := ["split", "screened", "dodge", "rank-four"]

var _arm: String
var _headings: Array[Array] = []
var _hits: Array[Array] = []
var _visible_targets: Array[StringName] = []
var _paid_source: Array = []


func _ready() -> void:
	super._ready()
	if _display != null and _arm == "screened":
		var screen := Line2D.new()
		screen.width = 2.0
		screen.default_color = Color("#8da99f")
		screen.points = PackedVector2Array([Vector2(SCREEN_X, SCREEN_TOP), Vector2(SCREEN_X, SCREEN_BOTTOM)])
		_display.add_child(screen)


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_CONVERGENT_ARM")
	_caster = StringName(OS.get_environment("AGIP_CONVERGENT_CASTER"))
	_capture = OS.get_environment("AGIP_CONVERGENT_CAPTURE")
	_capture_name = "quills"
	_rank = 4 if _arm == "rank-four" else 5
	_sample_ticks = SAMPLE_TICKS
	_capture_ticks = [12, 19]
	return _arm in ARMS and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Convergent Aim · %s · %s caster" % [_arm, _caster]


func _prepared_power() -> StringName:
	return Sharpsight.ID


func _fill_caster_slots(slots: Array[StringName], power: StringName) -> void:
	super._fill_caster_slots(slots, power)
	slots[1] = SketchFamiliar.FAMILY


func _select_rank(queue: RunRewardQueue) -> bool:
	return _learn(queue, Sharpsight.ID, _rank, 0)


func _runes_for(_seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	return runes


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(100)
	enemy.sight = 8.0
	enemy.attack_range = 8.0
	return (_encounter.place_enemy(NEAR, enemy, RealmSweep.Point.new(145, 124))
		and _encounter.place_enemy(FAR, enemy, RealmSweep.Point.new(165, 137)))


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion:
		var tick := _encounter.next_tick()
		if tick == _motion_tick and _caster == GUEST and not _motion_queued:
			return
		if tick <= SAMPLE_TICKS.back() and not _stage_enemy_motion(tick):
			_finish(false)
			return
	super._physics_process(delta)


func _stage_enemy_motion(tick: int) -> bool:
	var geometry := _encounter._geometry
	var far_y := 136.0 + tick
	if _arm == "dodge" and tick > LAUNCH:
		far_y = 145.0 - 3.0 * (tick - LAUNCH)
	if (not geometry.commit_circle_pose(NEAR, 0, RealmSweep.Point.new(145, 125 - tick))
			or not geometry.commit_circle_pose(FAR, 0, RealmSweep.Point.new(165, far_y))):
		return false
	if tick != LAUNCH:
		return true
	if _arm == "screened":
		var edge := RealmOutline.Edge.new()
		edge.first = RealmSweep.Point.new(SCREEN_X, SCREEN_TOP)
		edge.last = RealmSweep.Point.new(SCREEN_X, SCREEN_BOTTOM)
		if not geometry.add_segment(&"lead-screen", 0, edge, WorldExploration.SEALED_BLOCKER, true):
			return false
	return _learn(_encounter._seats[_caster].powers, SketchFamiliar.FAMILY, 3, tick)


static func _learn(queue: RunRewardQueue, id: StringName, rank: int, tick: int) -> bool:
	for _draw: int in 40:
		if queue.rank(id) == rank:
			return true
		var offer := queue.read_offer(queue.earn(tick))
		if offer == null:
			return false
		if offer.options.has(id) and queue.select(offer.ordinal, id) != RunRewardQueue.Selection.APPLIED:
			return false
	return queue.rank(id) == rank


func _collect_combat() -> bool:
	var tick := _encounter.next_tick() - 1
	var familiar: SketchFamiliar = _encounter._seats[_caster].familiar
	if tick == LAUNCH and not _record_launch(familiar):
		return false
	if tick > LAUNCH:
		for volley: SketchFamiliar.Volley in familiar._volleys:
			for dart: SketchFamiliar.Dart in volley.darts:
				if dart.phase >= _headings.size() or _heading(dart) != _headings[dart.phase]:
					return false
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster or hit.family != SketchFamiliar.FAMILY or hit.target not in [NEAR, FAR] or hit.eliminated:
			return false
		_hits.append([tick, hit.target])
	return true


func _record_launch(familiar: SketchFamiliar) -> bool:
	if familiar._volleys.size() != 1:
		return false
	var volley := familiar._volleys[0]
	var paid: CombatKernel.Commitment = _encounter._kernel._actions.get(volley.delivery._commitment)
	if paid == null or paid.action.family != SketchFamiliar.FAMILY:
		return false
	var origin := paid.action.origin
	_paid_source = [origin.owner, origin.source_slot, origin.activation]
	for fighter: StarterEncounter.Fighter in _encounter.view_for(_caster).others:
		if fighter.id in [NEAR, FAR]:
			_visible_targets.append(fighter.id)
	_visible_targets.sort()
	for dart: SketchFamiliar.Dart in volley.darts:
		_headings.append(_heading(dart))
	return _headings.size() == 2


static func _heading(dart: SketchFamiliar.Dart) -> Array:
	return [snappedf(dart.direction.x, 0.000001), snappedf(dart.direction.y, 0.000001)]


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var hp := {}
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id in [NEAR, FAR]:
			hp[String(fighter.id)] = fighter.hp.native_at_scale(0)
	var darts: Array[Array] = []
	for point: RealmSweep.Point in view.darts:
		darts.append([snappedf(point.x, 0.001), snappedf(point.y, 0.001)])
	_observations.append([tick, darts, hp])
	return true


func _host_verdict() -> bool:
	var last := int(SAMPLE_TICKS.back())
	var mover := _encounter.movement_state(_caster, _baseline, last + 1)
	return (_encounter.next_tick() == last + 1 and _paid_source == [_caster, SketchFamiliar.SLOT, LAUNCH]
		and _visible_targets == [FAR, NEAR] and _observations.size() == SAMPLE_TICKS.size()
		and mover.position.x == 62.0 and mover.position.y == 128.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("C08_CONVERGENT_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"rank": _rank, "paid_source": _paid_source, "visible_targets": _visible_targets, "headings": _headings,
		"hits": _hits, "acks": _acks, "observations": _observations}))
