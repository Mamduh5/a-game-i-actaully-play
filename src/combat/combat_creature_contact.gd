class_name CombatCreatureContact
extends RefCounted
## Evidence of new contact along one settled forced step. The receiving bodies
## are frozen at their current poses during this part of the combat group.

const MIN_NORMAL_APPROACH := 1.0 / 64.0

class Contact:
	var creature: StringName
	var life: int
	var realm_visit: int
	var mover_shape: int
	var creature_shape: int
	var time: RealmCircleTime.Contact
	var normal: RealmSweep.Point
	var mover_position: RealmSweep.Point
	var approach_distance: float

var certified: bool
var first: Array[Contact] = []


static func capture(geometry: RealmGeometry, mover: StringName, mask: int) -> Dictionary[int, RealmSweep.Point]:
	var starts: Dictionary[int, RealmSweep.Point] = {}
	for slot: int in geometry.circle_slots(mover):
		if (geometry.circle_category(mover, slot) & mask) != 0:
			starts[slot] = geometry.circle_center(mover, slot)
	return starts


static func certify(geometry: RealmGeometry, mover: StringName, starts: Dictionary[int, RealmSweep.Point],
		mask: int, actors: Dictionary[StringName, CombatantState]) -> CombatCreatureContact:
	var result := CombatCreatureContact.new()
	var standing: Dictionary[StringName, bool] = {}
	var approached: Array[Contact] = []
	var realm := geometry.realm_id
	var certifier := RealmCircleTime.new()
	var moved := false
	for slot: int in starts:
		var start := starts[slot]
		var finish := geometry.circle_center(mover, slot)
		var radius := geometry.circle_radius(mover, slot)
		var path := geometry.certify_frozen_path(realm, start, finish, radius, mask, mover)
		if path == null:
			return result
		moved = moved or start.x != finish.x or start.y != finish.y
		for contact: RealmGeometry.Contact in path.unresolved:
			if _eligible(actors.get(contact.entity), realm) and geometry.circle_radius(contact.entity, contact.shape) >= 0.0:
				return result
		for contact: RealmGeometry.Contact in path.contacts:
			var creature: CombatantState = actors.get(contact.entity)
			if not _eligible(creature, realm):
				continue
			var center := geometry.circle_center(contact.entity, contact.shape)
			if center == null:
				continue
			if contact.proof.latest == 0.0:
				standing[contact.entity] = true
				continue
			var target_radius := geometry.circle_radius(contact.entity, contact.shape)
			if not certifier.certifies_circle_approach(contact.proof, start, finish, radius, center,
					target_radius, MIN_NORMAL_APPROACH):
				continue
			var evidence := _measure(contact, creature, slot, start, finish, center)
			if evidence != null:
				approached.append(evidence)
	if not moved:
		return null
	var nearest: Contact
	var tied: Dictionary[StringName, Contact] = {}
	for contact: Contact in approached:
		if standing.has(contact.creature):
			continue
		if nearest != null:
			match contact.time.order_against(nearest.time):
				RealmCircleTime.Order.UNRESOLVED: return result
				RealmCircleTime.Order.AFTER: continue
				RealmCircleTime.Order.SAME:
					var known: Contact = tied.get(contact.creature)
					if known == null or contact.approach_distance > known.approach_distance:
						tied[contact.creature] = contact
					continue
		nearest = contact
		tied.clear()
		tied[contact.creature] = contact
	var creatures := tied.keys()
	creatures.sort_custom(func(left: StringName, right: StringName) -> bool:
		return String(left) < String(right)
	)
	for creature: StringName in creatures:
		result.first.append(tied[creature])
	result.certified = true
	return result


static func _eligible(creature: CombatantState, realm: StringName) -> bool:
	return (creature != null and creature.realm == realm and creature.is_alive()
		and creature.provenance == CombatOrigin.Provenance.SPAWN)


static func _measure(contact: RealmGeometry.Contact, creature: CombatantState, slot: int,
		start: RealmSweep.Point, finish: RealmSweep.Point, center: RealmSweep.Point) -> Contact:
	var time := contact.proof.earliest
	var dx := finish.x - start.x
	var dy := finish.y - start.y
	var nx := (center.x - start.x) - dx * time
	var ny := (center.y - start.y) - dy * time
	var length := sqrt(nx * nx + ny * ny)
	if length <= 0.0 or not is_finite(length):
		return null
	nx /= length
	ny /= length
	var approach := (dx * nx + dy * ny) * time
	if not is_finite(approach):
		return null
	var result := Contact.new()
	result.creature = creature.id
	result.life = creature.life
	result.realm_visit = creature.realm_visit
	result.mover_shape = slot
	result.creature_shape = contact.shape
	result.time = contact.proof
	result.normal = RealmSweep.Point.new(nx, ny)
	result.mover_position = RealmSweep.Point.new(start.x + dx * time, start.y + dy * time)
	result.approach_distance = approach
	return result
