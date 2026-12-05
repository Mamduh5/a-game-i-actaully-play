class_name CombatReturningFlight
extends RefCounted
## An already paid outward and return flight. Each step uses actual geometry
## and the return samples its current realm-local anchor.

enum Phase { OUTWARD, RETURNING, FINISHED }

class Step:
	var _flight: CombatReturningFlight
	var _geometry: RealmGeometry
	var _ordinal: int
	var phase: Phase
	var next_phase: Phase
	var start: RealmSweep.Point
	var desired: RealmSweep.Point
	var return_anchor: RealmSweep.Point
	var catch_radius: float
	var finish: RealmSweep.Point
	var sweep: CombatDelivery.SweepPlan
	var heading: RealmSweep.Point

var _delivery: CombatDelivery
var _position: RealmSweep.Point
var _outward_end: RealmSweep.Point
var _heading: RealmSweep.Point
var _phase: Phase
var _ordinal: int
var _max_steps: int
var _turn_limit: float

var phase: Phase:
	get: return _phase

var completed_steps: int:
	get: return _ordinal


static func create(kernel: CombatKernel, action: CombatAction, realm: StringName,
		launch: RealmSweep.Point, outward_end: RealmSweep.Point, max_steps: int,
		turn_limit: float = 0.0, echo_commitment: String = "", release_tick: int = 0) -> CombatReturningFlight:
	if (not _finite(launch) or not _finite(outward_end) or max_steps <= 0
			or not is_finite(turn_limit) or turn_limit < 0.0 or turn_limit > PI):
		return null
	if launch.x == outward_end.x and launch.y == outward_end.y:
		return null
	var delivery := (CombatDelivery.activate(kernel, action, realm, 0, true) if echo_commitment.is_empty()
		else CombatDelivery.release_weapon_echo(kernel, echo_commitment, action.source, realm, release_tick))
	if delivery == null:
		return null
	var flight := CombatReturningFlight.new()
	flight._delivery = delivery
	flight._position = RealmSweep.Point.new(launch.x, launch.y)
	flight._outward_end = PlayerControlState.copy_point(outward_end)
	flight._heading = PlayerControlState.direction(launch, outward_end, RealmSweep.Point.new(1.0, 0.0))
	flight._max_steps = max_steps
	flight._turn_limit = turn_limit
	return flight


func plan(geometry: RealmGeometry, return_anchor: RealmSweep.Point, distance: float,
		radius: float, targets: int, blockers: int, catch_radius: float = 0.0) -> Step:
	var step := propose(return_anchor, distance, catch_radius)
	if step == null:
		return null
	step._geometry = geometry
	step.sweep = _delivery.plan_sweep(geometry, step.start, step.desired, radius, targets, blockers, true)
	if step.sweep == null:
		return null
	step.finish = step.sweep.finish
	if step.sweep.blocker != null:
		step.next_phase = _intercepted_phase()
	if _phase == Phase.RETURNING and catch_radius > 0.0 and not _clip_catch(step, step.desired, step.return_anchor, radius, catch_radius):
		return null
	if _ordinal + 1 == _max_steps:
		step.next_phase = Phase.FINISHED
	return step


## One steering decision for the whole interval. Contact certification can
## resample a suffix without turning the blade again.
func propose(return_anchor: RealmSweep.Point, distance: float, catch_radius: float) -> Step:
	if (_phase == Phase.FINISHED or not is_finite(distance) or distance <= 0.0
			or not is_finite(catch_radius) or catch_radius < 0.0):
		return null
	var goal := _outward_end if _phase == Phase.OUTWARD else return_anchor
	if not _finite(goal):
		return null
	var desired := _advance_toward(_position, goal, distance)
	if desired == null:
		return null
	var heading := PlayerControlState.direction(_position, desired, _heading)
	if _phase == Phase.RETURNING and _turn_limit > 0.0:
		var cross := _heading.x * heading.y - _heading.y * heading.x
		var dot := _heading.x * heading.x + _heading.y * heading.y
		var turn := atan2(cross, dot)
		if absf(turn) > _turn_limit:
			var angle := atan2(_heading.y, _heading.x) + clampf(turn, -_turn_limit, _turn_limit)
			heading = RealmSweep.Point.new(cos(angle), sin(angle))
			desired = RealmSweep.Point.new(_position.x + heading.x * distance, _position.y + heading.y * distance)
	var step := Step.new()
	step._flight = self
	step._ordinal = _ordinal
	step.phase = _phase
	step.start = PlayerControlState.copy_point(_position)
	step.desired = desired
	if return_anchor != null:
		step.return_anchor = PlayerControlState.copy_point(return_anchor)
	step.catch_radius = catch_radius
	step.heading = heading
	var arrived := desired.x == goal.x and desired.y == goal.y
	step.next_phase = _intercepted_phase() if arrived else _phase
	if _ordinal + 1 == _max_steps:
		step.next_phase = Phase.FINISHED
	return step


func _clip_catch(step: Step, desired: RealmSweep.Point, anchor: RealmSweep.Point, radius: float,
		catch_radius: float) -> bool:
	var proof := RealmCircleTime.new().measure(_position, desired, radius, anchor, anchor, catch_radius)
	if proof == null or proof.outcome == RealmCircleTime.Result.UNRESOLVED:
		return false
	if proof.outcome == RealmCircleTime.Result.MISS:
		return true
	if step.sweep.blocker != null:
		match proof.order_against(step.sweep.blocker.proof):
			RealmCircleTime.Order.SAME, RealmCircleTime.Order.AFTER: return true
			RealmCircleTime.Order.UNRESOLVED: return false
	var before: Array[RealmGeometry.Contact] = []
	for target: RealmGeometry.Contact in step.sweep.contacts:
		match target.proof.order_against(proof):
			RealmCircleTime.Order.BEFORE: before.append(target)
			RealmCircleTime.Order.UNRESOLVED: return false
	step.finish = RealmSweep.Point.new(lerpf(_position.x, desired.x, proof.earliest),
		lerpf(_position.y, desired.y, proof.earliest))
	step.sweep.finish = step.finish
	step.sweep.contacts = before
	step.sweep.blocker = null
	step.next_phase = Phase.FINISHED
	return true


func admit(step: Step, start_tick: int, contact: RealmGeometry.Contact, life: int,
		hostile: bool, added_coverage: bool = false) -> CombatDelivery.Result:
	if not _awaits(step) or contact not in step.sweep.contacts:
		return CombatDelivery.Result.INVALID
	return _delivery.admit(start_tick, contact, life, hostile, int(step.phase), null,
		step.heading if _turn_limit > 0.0 else null, CombatAction.Stage.PRIMARY, added_coverage)


func settle(step: Step) -> bool:
	if not _awaits(step):
		return false
	return _complete(step, step.finish, step.next_phase)


func plan_interval(step: Step, geometry: RealmGeometry, start: RealmSweep.Point, finish: RealmSweep.Point,
		radius: float, targets: int, blockers: int, blocker_priority: Callable) -> CombatDelivery.SweepPlan:
	return (_delivery.plan_sweep(geometry, start, finish, radius, targets, blockers, true, blocker_priority)
		if _owns_step(step) else null)


func admit_interval(step: Step, tick: int, contact: RealmGeometry.Contact, life: int,
		hostile: bool, added_coverage: bool = false) -> CombatDelivery.Result:
	if not _owns_step(step):
		return CombatDelivery.Result.INVALID
	return _delivery.admit(tick, contact, life, hostile, int(step.phase), null, step.heading,
		CombatAction.Stage.PRIMARY, added_coverage)


func settle_interval(step: Step, finish: RealmSweep.Point, blocked: bool, caught: bool) -> bool:
	if not _owns_step(step) or not _finite(finish):
		return false
	var next := _intercepted_phase() if blocked else step.next_phase
	if caught or _ordinal + 1 == _max_steps:
		next = Phase.FINISHED
	return _complete(step, finish, next)


func _complete(step: Step, finish: RealmSweep.Point, next: Phase) -> bool:
	if next == Phase.FINISHED and not _delivery.finish():
		return false
	_position = PlayerControlState.copy_point(finish)
	_heading = PlayerControlState.copy_point(step.heading)
	if step.phase == Phase.OUTWARD and next == Phase.RETURNING:
		_heading = RealmSweep.Point.new(-_heading.x, -_heading.y)
	_phase = next
	_ordinal += 1
	return true


func cancel() -> bool:
	if _phase == Phase.FINISHED or not _delivery.finish():
		return false
	_phase = Phase.FINISHED
	return true


func position() -> RealmSweep.Point:
	return PlayerControlState.copy_point(_position)


func heading() -> RealmSweep.Point:
	return PlayerControlState.copy_point(_heading)


func _awaits(step: Step) -> bool:
	return (_owns_step(step)
		and step._geometry != null and step.sweep != null and step._geometry.revision == step.sweep.revision)


func _owns_step(step: Step) -> bool:
	return step != null and step._flight == self and step._ordinal == _ordinal and step.phase == _phase


func _intercepted_phase() -> Phase:
	return Phase.RETURNING if _phase == Phase.OUTWARD else Phase.FINISHED


static func _advance_toward(start: RealmSweep.Point, goal: RealmSweep.Point, distance: float) -> RealmSweep.Point:
	var dx := goal.x - start.x
	var dy := goal.y - start.y
	var largest := maxf(absf(dx), absf(dy))
	if largest == 0.0:
		return RealmSweep.Point.new(goal.x, goal.y)
	if not is_finite(largest):
		return null
	var unit_x := dx / largest
	var unit_y := dy / largest
	var scale := distance / sqrt(unit_x * unit_x + unit_y * unit_y)
	if scale >= largest:
		return RealmSweep.Point.new(goal.x, goal.y)
	return RealmSweep.Point.new(start.x + scale * unit_x, start.y + scale * unit_y)


static func _finite(point: RealmSweep.Point) -> bool:
	return point != null and is_finite(point.x) and is_finite(point.y)
