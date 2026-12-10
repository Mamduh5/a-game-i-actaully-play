class_name CombatTether
extends RefCounted
## A linked delivery samples its current endpoints without resetting its clock.

class Endpoint:
	var actor: StringName
	var slot: int
	var life := 1
	var anchor: RealmSweep.Point

	func copy() -> Endpoint:
		var result := Endpoint.new()
		result.actor = actor
		result.slot = slot
		result.life = life
		if anchor != null:
			result.anchor = RealmSweep.Point.new(anchor.x, anchor.y)
		return result

	func position(state: CombatantState, floor: RealmGeometry) -> RealmSweep.Point:
		if actor.is_empty():
			return anchor if anchor != null and is_finite(anchor.x) and is_finite(anchor.y) else null
		if (anchor != null or state == null or state.id != actor or state.life != life
				or state.realm != floor.realm_id or not state.is_alive()):
			return null
		return floor.circle_center(actor, slot)

class Expiry:
	var first: Endpoint
	var last: Endpoint
	var realm: StringName
	var owner_visit: int
	var reach: float
	var width: float
	var targets: int
	var blockers: int
	var reference_reach: float
	var reference_width: float
	var action: CombatAction

class Pulse:
	var _tether: CombatTether
	var _geometry: RealmGeometry
	var _revision: int
	var _endpoint_revision: int
	var instant: CombatDeliverySchedule.Due
	var blocker: RealmGeometry.Contact
	var contacts: Array[RealmGeometry.Contact] = []
	var first: RealmSweep.Point
	var last: RealmSweep.Point
	var _compares_edge: bool
	var _interior: Dictionary[StringName, bool] = {}
	var _expiry: Expiry

var _realm: StringName
var _kernel: CombatKernel
var _delivery: CombatDelivery
var _clock: CombatDeliverySchedule
var _ends: Array[Endpoint] = []
var _remaining_reconnections: int
var _reach: float
var _endpoint_revision: int
var _resonance_visit := -1


func endpoint_position(index: int, geometry: RealmGeometry) -> RealmSweep.Point:
	return _position(_ends[index], _kernel, geometry) if index >= 0 and index < _ends.size() and geometry.realm_id == _realm else null


func next_due() -> CombatInstant:
	var event := _clock.next_event()
	return event.instant if event != null else null


func anchored(index: int) -> bool:
	return index >= 0 and index < _ends.size() and _ends[index].anchor != null


static func activate(kernel: CombatKernel, action: CombatAction, geometry: RealmGeometry, first: Endpoint,
		last: Endpoint, duration: int, period: int, max_reach: float, reconnections: int,
		resonate: bool = false) -> CombatTether:
	if (kernel == null or action == null or action.origin == null or geometry == null or reconnections < 0
			or not is_finite(max_reach) or max_reach <= 0.0
			or not _valid_link(_position(first, kernel, geometry), _position(last, kernel, geometry), max_reach)):
		return null
	var clock := CombatDeliverySchedule.create(action.origin.committed_at, duration, period)
	if clock == null:
		return null
	var delivery := CombatDelivery.activate(kernel, action, geometry.realm_id, period)
	if delivery == null:
		return null
	var tether := CombatTether.new()
	tether._kernel = kernel
	tether._realm = geometry.realm_id
	tether._ends = [first.copy(), last.copy()]
	tether._remaining_reconnections = reconnections
	tether._reach = max_reach
	tether._clock = clock
	tether._delivery = delivery
	if resonate:
		tether._resonance_visit = kernel.actor_snapshot(action.source).realm_visit
	return tether


func reconnect(index: int, replacement: Endpoint, geometry: RealmGeometry, now: CombatInstant) -> bool:
	if (index < 0 or index >= _ends.size() or _remaining_reconnections <= 0 or not _clock.active_at(now)
			or geometry == null or geometry.realm_id != _realm or _position(_ends[index], _kernel, geometry) != null
			or not _valid_link(_position(replacement, _kernel, geometry), _position(_ends[1 - index], _kernel, geometry), _reach)):
		return false
	_ends[index] = replacement.copy()
	_remaining_reconnections -= 1
	_endpoint_revision += 1
	return true


## The fixed-step owner supplies settled geometry. This produces actual
## link intersections for a due interval, with one suppression for obstruction.
func due_through(geometry: RealmGeometry, through: CombatInstant, width: float, targets: int, blockers: int,
		reference_reach: float = 0.0, reference_width: float = 0.0) -> Pulse:
	if (geometry == null or geometry.realm_id != _realm or targets <= 0 or blockers < 0
			or not is_finite(width) or width < 0.0 or not is_finite(reference_reach) or not is_finite(reference_width)
			or reference_reach < 0.0 or reference_reach > _reach or reference_width < 0.0 or reference_width > width):
		return null
	var event := _clock.due_through(through)
	if event == null:
		return null
	var pulse: Pulse
	if event.kind != CombatDeliverySchedule.Kind.NATURAL_EXPIRY:
		pulse = trace_pulse(geometry, _position(_ends[0], _kernel, geometry), _position(_ends[1], _kernel, geometry),
			_reach, width, targets, blockers, reference_reach, reference_width)
		if pulse == null:
			return null
	else:
		pulse = Pulse.new()
		if _resonance_visit >= 0:
			var expiry := Expiry.new()
			expiry.first = _ends[0].copy()
			expiry.last = _ends[1].copy()
			expiry.realm = _realm
			expiry.owner_visit = _resonance_visit
			expiry.reach = _reach
			expiry.width = width
			expiry.targets = targets
			expiry.blockers = blockers
			expiry.reference_reach = reference_reach
			expiry.reference_width = reference_width
			pulse._expiry = expiry
	pulse._tether = self
	pulse._geometry = geometry
	pulse._revision = geometry.revision
	pulse._endpoint_revision = _endpoint_revision
	pulse.instant = event
	return pulse


static func trace_pulse(geometry: RealmGeometry, first: RealmSweep.Point, last: RealmSweep.Point, reach: float,
		width: float, targets: int, blockers: int, reference_reach: float, reference_width: float) -> Pulse:
	var pulse := Pulse.new()
	if not _valid_link(first, last, reach):
		return pulse
	pulse.first = first
	pulse.last = last
	var crossed := sample_segment(geometry, first, last, width, targets, blockers)
	if crossed == null:
		return null
	pulse.blocker = crossed.blocker
	pulse.contacts = crossed.contacts
	pulse._compares_edge = reference_reach > 0.0
	if not pulse.contacts.is_empty() and pulse._compares_edge and _valid_link(first, last, reference_reach):
		var reference := sample_segment(geometry, first, last, reference_width, targets, blockers)
		if reference == null:
			return null
		for contact: RealmGeometry.Contact in reference.contacts:
			pulse._interior[contact.entity] = true
	return pulse


static func sample_segment(geometry: RealmGeometry, first: RealmSweep.Point, last: RealmSweep.Point,
		width: float, targets: int, blockers: int) -> RealmGeometry.SweepCandidates:
	if blockers > 0:
		var obstruction := geometry.certify_frozen_path(geometry.realm_id, first, last, width * 0.5, blockers)
		if obstruction == null or not obstruction.unresolved.is_empty():
			return null
		if not obstruction.contacts.is_empty():
			var blocked := RealmGeometry.SweepCandidates.new()
			blocked.blocker = obstruction.contacts[0]
			return blocked
	var crossed := geometry.certify_frozen_path(geometry.realm_id, first, last, width * 0.5, targets)
	if crossed == null or not crossed.unresolved.is_empty():
		return null
	crossed.contacts.sort_custom(RealmGeometry._compare_shape_ids)
	return crossed


func settle(pulse: Pulse) -> bool:
	if not _awaits(pulse):
		return false
	if pulse.instant.kind == CombatDeliverySchedule.Kind.NATURAL_EXPIRY:
		if (pulse._expiry != null
				and not _kernel.stage_tether_expiry(_delivery._commitment, pulse.instant.instant, pulse._expiry)):
			return false
		if not _delivery.finish():
			return false
	return _clock.settle(pulse.instant)


func admit(pulse: Pulse, contact: RealmGeometry.Contact, target_life: int, hostile: bool) -> CombatDelivery.Result:
	if not _awaits(pulse):
		return CombatDelivery.Result.INVALID
	return admit_pulse(_delivery, pulse.instant.instant, pulse, contact, target_life, hostile)


static func admit_pulse(delivery: CombatDelivery, at: CombatInstant, pulse: Pulse, contact: RealmGeometry.Contact,
		target_life: int, hostile: bool) -> CombatDelivery.Result:
	if contact not in pulse.contacts:
		return CombatDelivery.Result.INVALID
	# The spatial fraction locates a target along the link. All intersections
	# become simultaneous contacts at the actual interval's certified time.
	var timed := RealmGeometry.Contact.new()
	timed.entity = contact.entity
	timed.shape = contact.shape
	timed.proof = at.proof_snapshot()
	timed.time = timed.proof.earliest
	var added := hostile and pulse._compares_edge and not pulse._interior.has(contact.entity)
	return delivery.admit(at.tick, timed, target_life, hostile, 0, null, null, CombatAction.Stage.PRIMARY, added)


func _awaits(pulse: Pulse) -> bool:
	return (pulse != null and pulse._tether == self and pulse._geometry != null
		and pulse._geometry.revision == pulse._revision and pulse._endpoint_revision == _endpoint_revision
		and _clock.awaits(pulse.instant))


static func _position(end: Endpoint, kernel: CombatKernel, geometry: RealmGeometry) -> RealmSweep.Point:
	if end == null:
		return null
	return end.position(kernel.actor_snapshot(end.actor) if not end.actor.is_empty() else null, geometry)


static func _valid_link(first: RealmSweep.Point, last: RealmSweep.Point, reach: float) -> bool:
	if first == null or last == null:
		return false
	var dx := (last.x - first.x) / reach
	var dy := (last.y - first.y) / reach
	return (dx != 0.0 or dy != 0.0) and dx * dx + dy * dy <= 1.0
