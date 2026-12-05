class_name CombatDelivery
extends RefCounted
## One paid commitment and its certified contacts. Target cadence belongs to
## the delivery, so leaving a field or refreshing it cannot reset the clock.

enum Result { ADMITTED, CADENCE, CLOSED, INVALID, UNRESOLVED }
enum PulseResult { INVALID, PAID, DECLINED }

class SweepPlan:
	var revision: int
	var blocker: RealmGeometry.Contact
	var contacts: Array[RealmGeometry.Contact] = []
	var finish: RealmSweep.Point

class PulseStart:
	var result: PulseResult
	var delivery: CombatDelivery

var _kernel: CombatKernel
var _commitment: String
var _realm: StringName
var _source: StringName
var _target_interval: int
var _once_per_target: bool
var _last_contact: Dictionary[String, CombatInstant] = {}
var _next_part := 1


static func activate(kernel: CombatKernel, action: CombatAction, realm: StringName,
		target_interval: int = 0, once_per_target: bool = false) -> CombatDelivery:
	if kernel == null or action == null or action.hp_cost != null or realm.is_empty() or target_interval < 0:
		return null
	var actor := kernel.actor_snapshot(action.source)
	if actor == null or actor.realm != realm:
		return null
	return _commit_delivery(kernel, action, realm, target_interval, once_per_target)


static func _commit_delivery(kernel: CombatKernel, action: CombatAction, realm: StringName,
		target_interval: int, once_per_target: bool) -> CombatDelivery:
	return _from_commitment(kernel, kernel.commit(action), action.source, realm, target_interval, once_per_target)


static func release_weapon_echo(kernel: CombatKernel, commitment: String, actor: StringName, realm: StringName,
		tick: int, target_interval: int = 0, wave_center: RealmSweep.Point = null) -> CombatDelivery:
	if target_interval < 0:
		return null
	var key := kernel.release_weapon_echo(commitment, actor, realm, tick, wave_center)
	return _from_commitment(kernel, key, actor, realm, target_interval, target_interval == 0)


static func _from_commitment(kernel: CombatKernel, key: String, source: StringName, realm: StringName,
		target_interval: int, once_per_target: bool) -> CombatDelivery:
	if key.is_empty():
		return null
	var result := CombatDelivery.new()
	result._kernel = kernel
	result._realm = realm
	result._source = source
	result._commitment = key
	result._target_interval = target_interval
	result._once_per_target = once_per_target
	return result


## Called at the run's open payment boundary for a separate priced interval.
## Contacts from earlier paid intervals survive a later payment refusal.
static func activate_pulse(schedule: CombatDeliverySchedule, due: CombatDeliverySchedule.Due,
		kernel: CombatKernel, action: CombatAction, realm: StringName) -> PulseStart:
	var started := PulseStart.new()
	if (schedule == null or not schedule.awaits(due) or due.kind != CombatDeliverySchedule.Kind.TICK
			or kernel == null or action == null or action.hp_cost != null or not action.is_valid() or realm.is_empty()
			or due.instant.order_against(action.origin.committed_at) != RealmCircleTime.Order.SAME):
		return started
	var source := kernel.actor_snapshot(action.source)
	if (source == null or source.realm != realm or source.life != action.source_life
			or source.owner != action.origin.owner or source.provenance != action.origin.provenance):
		return started
	started.delivery = _commit_delivery(kernel, action, realm, 0, false)
	if started.delivery == null:
		schedule.end_early(CombatDeliverySchedule.End.PAYMENT_DECLINED)
		started.result = PulseResult.DECLINED
	else:
		schedule.settle(due)
		started.result = PulseResult.PAID
	return started


## Authoritative delivery submits a separate sweep for each realized interval.
## Interception wins an equal-time contact and unresolved shape order fails
## before any contact or target cadence is posted.
func plan_sweep(geometry: RealmGeometry, start: RealmSweep.Point, finish: RealmSweep.Point,
		radius: float, target_mask: int, blocker_mask: int = 0, clip_to_blocker: bool = false,
		blocker_priority: Callable = Callable()) -> SweepPlan:
	if (_commitment.is_empty() or geometry == null or geometry.realm_id != _realm
			or target_mask <= 0 or blocker_mask < 0):
		return null
	var plan := SweepPlan.new()
	plan.revision = geometry.revision
	plan.finish = finish
	if blocker_mask > 0:
		var blockers := geometry.certify_circle_sweep(_realm, start, finish, radius, blocker_mask, _source)
		if blockers == null or not blockers.unresolved.is_empty():
			return null
		for candidate: RealmGeometry.Contact in blockers.contacts:
			if plan.blocker == null:
				plan.blocker = candidate
				continue
			match _blocker_order(candidate, plan.blocker, blocker_priority):
				RealmCircleTime.Order.BEFORE: plan.blocker = candidate
				RealmCircleTime.Order.UNRESOLVED: return null
		if clip_to_blocker and plan.blocker != null:
			plan.finish = geometry.clipped_sweep_finish(start, finish, plan.blocker, radius, blocker_mask, _source)
			if plan.finish == null:
				return null
	var targets := geometry.certify_circle_sweep(_realm, start, finish, radius, target_mask, _source)
	if targets == null or not targets.unresolved.is_empty():
		return null
	for target: RealmGeometry.Contact in targets.contacts:
		if plan.blocker != null:
			match target.proof.order_against(plan.blocker.proof):
				RealmCircleTime.Order.SAME, RealmCircleTime.Order.AFTER: continue
				RealmCircleTime.Order.UNRESOLVED: return null
		if not insert_ordered_contact(plan.contacts, target):
			return null
	return plan


## An instantaneous area samples the shapes already settled in this realm.
func plan_snapshot(geometry: RealmGeometry, center: RealmSweep.Point, radius: float, targets: int) -> RealmGeometry.SweepCandidates:
	if _commitment.is_empty() or geometry == null or geometry.realm_id != _realm:
		return null
	var path := geometry.certify_circle_snapshot(_realm, center, radius, targets, _source)
	return path if path != null and path.unresolved.is_empty() else null


## Compare lawful contact with the original travel deadline. The delivered
## proof can belong to a suffix of the overall projectile step on this tick.
static func travel_range_order(proof: RealmCircleTime.Contact, remaining: float, advance_distance: float,
		first: float = 0.0, last: float = 1.0) -> RealmCircleTime.Order:
	if remaining <= 0.0:
		return RealmCircleTime.Order.AFTER
	if remaining > advance_distance:
		return RealmCircleTime.Order.BEFORE
	var clock := proof if first == 0.0 and last == 1.0 else proof.in_tick_interval(first, last)
	return clock.order_against_fraction(remaining, advance_distance) if clock != null else RealmCircleTime.Order.UNRESOLVED


func admit(start_tick: int, contact: RealmGeometry.Contact, target_life: int, hostile: bool,
		phase: int = 0, position: RealmSweep.Point = null, travel_heading: RealmSweep.Point = null,
		stage: CombatAction.Stage = CombatAction.Stage.PRIMARY, added_coverage: bool = false,
		ricochet_phase: int = 0) -> Result:
	if _commitment.is_empty():
		return Result.CLOSED
	if contact == null or contact.entity.is_empty() or target_life <= 0 or phase < 0 or _next_part == Quantity.INT_MAX:
		return Result.INVALID
	var due := CombatInstant.at_contact(start_tick, contact.proof)
	if due == null:
		return Result.UNRESOLVED
	var key := "%d:%s/%d/%d" % [contact.entity.length(), contact.entity, target_life, phase]
	if stage != CombatAction.Stage.PRIMARY:
		key += "/%d" % stage
	var prior: CombatInstant = _last_contact.get(key)
	if prior != null:
		var order := prior.order_against(due)
		if order == RealmCircleTime.Order.UNRESOLVED:
			return Result.UNRESOLVED
		if _once_per_target or order != RealmCircleTime.Order.BEFORE:
			return Result.CADENCE
		if _target_interval > 0:
			var ready := prior.after_ticks(_target_interval)
			if ready == null:
				return Result.CADENCE
			match ready.order_against(due):
				RealmCircleTime.Order.AFTER: return Result.CADENCE
				RealmCircleTime.Order.UNRESOLVED: return Result.UNRESOLVED
	match _kernel.admit_contact(_commitment, _next_part, _realm, start_tick, contact, target_life,
			hostile, position, travel_heading, stage, added_coverage, ricochet_phase):
		CombatRootQueue.Result.ACCEPTED:
			_next_part += 1
			_last_contact[key] = due
			return Result.ADMITTED
		CombatRootQueue.Result.CLOSED_INSTANT:
			return Result.CLOSED
		_:
			return Result.INVALID


func finish() -> bool:
	if _commitment.is_empty() or not _kernel.finish_delivery(_commitment):
		return false
	_commitment = ""
	return true


func bind_mine(charge: CombatMineCharge, center: RealmSweep.Point, trigger_radius: float, blast_radius: float,
		targets: int, reference_radius: float = 0.0, echo_rank: int = 0) -> bool:
	return _kernel.bind_mine(_commitment, charge, center, trigger_radius, blast_radius, targets, reference_radius,
		echo_rank)


func offer_mine_entry(tick: int, contact: RealmGeometry.Contact) -> bool:
	if _next_part == Quantity.INT_MAX or not _kernel.offer_mine_entry(_commitment, _next_part, tick, contact):
		return false
	_next_part += 1
	return true


static func insert_ordered_contact(ordered: Array[RealmGeometry.Contact], candidate: RealmGeometry.Contact) -> bool:
	var lower := 0
	var upper := ordered.size()
	while lower < upper:
		var middle := (lower + upper) >> 1
		match _contact_order(candidate, ordered[middle]):
			RealmCircleTime.Order.BEFORE: upper = middle
			RealmCircleTime.Order.SAME, RealmCircleTime.Order.AFTER: lower = middle + 1
			RealmCircleTime.Order.UNRESOLVED: return false
	ordered.insert(lower, candidate)
	return true


static func _contact_order(left: RealmGeometry.Contact, right: RealmGeometry.Contact) -> RealmCircleTime.Order:
	var order := left.proof.order_against(right.proof)
	if order != RealmCircleTime.Order.SAME:
		return order
	if left.entity != right.entity:
		return RealmCircleTime.Order.BEFORE if String(left.entity) < String(right.entity) else RealmCircleTime.Order.AFTER
	if left.shape != right.shape:
		return RealmCircleTime.Order.BEFORE if left.shape < right.shape else RealmCircleTime.Order.AFTER
	return RealmCircleTime.Order.SAME


static func _blocker_order(left: RealmGeometry.Contact, right: RealmGeometry.Contact,
		priority: Callable) -> RealmCircleTime.Order:
	var order := left.proof.order_against(right.proof)
	if order == RealmCircleTime.Order.SAME and priority.is_valid():
		var first: int = priority.call(left)
		var second: int = priority.call(right)
		if first != second:
			return RealmCircleTime.Order.BEFORE if first < second else RealmCircleTime.Order.AFTER
	return _contact_order(left, right) if order == RealmCircleTime.Order.SAME else order


static func nearest_known_hostile(kernel: CombatKernel, geometry: RealmGeometry, origin: RealmSweep.Point, reach: float,
		candidates: Array[PlayerTargeting.Candidate], speed: float = 0.0, sharpsight_rank: int = 0) -> RealmSweep.Point:
	var settled := settled_known_hostiles(kernel, geometry, candidates)
	var id := PlayerTargeting.new().attack_target(origin, reach, settled)
	if id.is_empty():
		return null
	return Sharpsight.aim(origin, geometry.circle_center(id, 0), id, candidates, speed, reach, sharpsight_rank)


static func settled_known_hostiles(kernel: CombatKernel, geometry: RealmGeometry,
		candidates: Array[PlayerTargeting.Candidate]) -> Array[PlayerTargeting.Candidate]:
	var visible: Array[PlayerTargeting.Candidate] = []
	for entry: PlayerTargeting.Candidate in candidates:
		if entry == null or entry.kind != PlayerTargeting.Kind.HOSTILE or not entry.known or not entry.compatible:
			continue
		var actor := kernel.actor_snapshot(entry.id)
		if actor == null or actor.realm != geometry.realm_id or not actor.is_alive():
			continue
		var settled := PlayerTargeting.Candidate.new()
		settled.id = entry.id
		settled.position = geometry.circle_center(entry.id, 0)
		settled.known = true
		settled.compatible = true
		if (settled.position != null and entry.position != null and settled.position.x == entry.position.x
				and settled.position.y == entry.position.y):
			settled.velocity = entry.velocity
			settled.previous_velocity = entry.previous_velocity
		visible.append(settled)
	return visible
