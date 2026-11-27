class_name WorldObjectMotion
extends RefCounted
## Creature contact uses the same exact sweep and momentum as route solids.
## Creature bodies do not become persistent navigation blockers.

const MINIMUM_APPROACH := 8.0
const CONTACT_GAP := 0.25
const RESTITUTION := 0.2


static func advance(world: WorldExploration, id: StringName, body: WorldMomentum, seconds: float,
		creatures: int, recipients: Dictionary[StringName, WorldMomentum]) -> WorldExploration.SolidMotion:
	if creatures == 0:
		return world.push_route_solid(id, body, seconds, MINIMUM_APPROACH, CONTACT_GAP, recipients, RESTITUTION)
	var geometry := world.geometry()
	var blockers := WorldExploration.BLOCKER | creatures
	var start := geometry.circle_center(id, 0)
	var velocity := body.velocity()
	if start == null or velocity == null:
		return null
	var requested := RealmSweep.Point.new(start.x + velocity.x * seconds, start.y + velocity.y * seconds)
	var near := geometry.certify_circle_snapshot(geometry.realm_id, start,
		geometry.circle_radius(id, 0) + CONTACT_GAP, blockers, id)
	var draft := geometry.fork().displace_circle(id, 0, requested, blockers)
	if near == null or draft == null:
		return null
	var settled := world.move_route_solid(id, draft.finish)
	if settled == null:
		return null
	body.refresh_contacts(near)
	if settled.motion.finish.x != draft.finish.x or settled.motion.finish.y != draft.finish.y:
		return settled
	settled.motion.stopped_by = draft.stopped_by
	for hit: RealmGeometry.Contact in draft.stopped_by:
		if hit.proof.latest == 0.0:
			continue
		var center := RealmSweep.Point.new(lerpf(start.x, requested.x, hit.proof.earliest),
			lerpf(start.y, requested.y, hit.proof.earliest))
		var normal := geometry.blocker_direction(hit.entity, hit.shape, center)
		var impact := body.contact(hit.entity, hit.shape, normal, MINIMUM_APPROACH, recipients.get(hit.entity))
		if impact == null:
			continue
		var receipt := WorldExploration.SolidImpact.new()
		receipt.contact = hit
		receipt.impact = impact
		settled.impacts.append(receipt)
	var pair := _isolated_pair(settled.impacts, draft.stopped_by)
	if pair != null:
		pair.transferred = body.transfer(pair.impact, id, 0, RESTITUTION)
	return settled


## Several certified contacts can describe a single body. A second body or
## a wall at that instant still requires more than the isolated-pair rule.
static func _isolated_pair(impacts: Array[WorldExploration.SolidImpact],
		stops: Array[RealmGeometry.Contact]) -> WorldExploration.SolidImpact:
	if impacts.is_empty():
		return null
	var strongest := impacts[0]
	for hit: RealmGeometry.Contact in stops:
		if hit.entity != strongest.contact.entity:
			return null
	for hit: WorldExploration.SolidImpact in impacts:
		if prefers(hit.impact, hit.contact.shape, strongest.impact, strongest.contact.shape):
			strongest = hit
	return strongest


static func prefers(candidate: WorldMomentum.Impact, shape: int, prior: WorldMomentum.Impact, prior_shape: int) -> bool:
	return candidate.strength > prior.strength or (candidate.strength == prior.strength and shape < prior_shape)
