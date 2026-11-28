class_name WorldObjectMotion
extends RefCounted
## Creature contact uses the same exact sweep and momentum as route solids.
## Creature bodies do not become persistent navigation blockers.

const MINIMUM_APPROACH := 8.0
const CONTACT_GAP := 0.25
const RESTITUTION := 0.2


static func advance(world: WorldExploration, id: StringName, body: WorldMomentum, seconds: float,
		creatures: int, recipients: Dictionary[StringName, WorldMomentum]) -> WorldExploration.SolidMotion:
	return world.push_route_solid(id, body, seconds, MINIMUM_APPROACH, CONTACT_GAP, recipients, RESTITUTION, creatures)
