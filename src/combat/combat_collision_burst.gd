class_name CombatCollisionBurst
extends RefCounted
## One earned P11. The kernel supplies the settled displacement and real receiving shapes.

const ID := &"P11"
const RADIUS := 36.0
const SPEED_CAP := 32.0
const SOLID_RADIUS_BONUS := 8.0

class Contact:
	var at: RealmSweep.Point
	var sight_from: RealmSweep.Point
	var speed: float
	var solid: bool

var actor: StringName
var last_active_rank: int
var rewards: RunRewardQueue
var hostiles: int
var first: Quantity
var second: Quantity


func damage(rank: int, contact: Contact) -> Quantity:
	var base := first if rank == 1 else second
	if rank < 3:
		return base
	var rate := 100 if rank == 3 else 200
	var bonus := roundi(minf(contact.speed, SPEED_CAP) * rate)
	var result := base.multiply(Quantity.from_count(10_000 + bonus, 4))
	if result != null and rank >= 5 and contact.solid:
		result = result.multiply(Quantity.from_count(125, 2))
	return result


static func measure(hit: CombatKernel.Hit, geometry: RealmGeometry, requested: RealmSweep.Point) -> Contact:
	var moved := hit.displacement
	var dx := requested.x - moved.start.x
	var dy := requested.y - moved.start.y
	var result := Contact.new()
	if hit.creature_contacts != null and not hit.creature_contacts.first.is_empty():
		for entry: CombatCreatureContact.Contact in hit.creature_contacts.first:
			var speed := dx * entry.normal.x + dy * entry.normal.y
			if speed <= result.speed:
				continue
			result.speed = speed
			var radius := geometry.circle_radius(hit.target, entry.mover_shape)
			result.at = RealmSweep.Point.new(entry.mover_position.x + radius * entry.normal.x,
				entry.mover_position.y + radius * entry.normal.y)
			result.sight_from = result.at
	else:
		for blocker: RealmGeometry.Contact in moved.stopped_by:
			if (blocker.normal_approach <= result.speed
					or blocker.normal_approach * blocker.proof.earliest < CombatCreatureContact.MIN_NORMAL_APPROACH):
				continue
			var center := geometry.circle_center(hit.target, blocker.mover_shape)
			var toward := geometry.blocker_direction(blocker.entity, blocker.shape, center)
			var length := sqrt(toward.x * toward.x + toward.y * toward.y)
			if length <= 0.0:
				continue
			var nx := toward.x / length
			var ny := toward.y / length
			var obstacle_radius := maxf(0.0, geometry.circle_radius(blocker.entity, blocker.shape))
			result.at = RealmSweep.Point.new(center.x + toward.x - nx * obstacle_radius,
				center.y + toward.y - ny * obstacle_radius)
			# Start on the incident side of the surface for the solid-cover query.
			var scratch := PackedByteArray()
			scratch.resize(8)
			result.sight_from = RealmSweep.Point.new(
				RealmBounds.adjacent(result.at.x, nx < 0, scratch) if nx != 0 else result.at.x,
				RealmBounds.adjacent(result.at.y, ny < 0, scratch) if ny != 0 else result.at.y)
			result.speed = blocker.normal_approach
			result.solid = true
	return result if result.at != null else null
