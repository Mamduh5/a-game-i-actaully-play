class_name WorldExploration
extends RefCounted
## Shared fog and mutable module state within one realm.

const EXPLORATION_CELL := 32
const SEALED_BLOCKER := 1
const VAULTABLE_BLOCKER := 1 << 12
const BLOCKER := SEALED_BLOCKER | VAULTABLE_BLOCKER
const STARTER_RADIUS := 14.0

class SolidMotion:
	var motion: RealmGeometry.Displacement
	var route_limited: bool
	var impacts: Array[SolidImpact] = []

class SolidMotionDraft:
	var result: SolidMotion
	var geometry: RealmGeometry
	var footprint: RealmBounds

class SolidImpact:
	var contact: RealmGeometry.Contact
	var impact: WorldMomentum.Impact
	var transferred: bool

class SolidContacts:
	var hits: Dictionary[int, RealmGeometry.Contact] = {}
	var normals: Dictionary[int, RealmSweep.Point] = {}

class SolidPrefix:
	var geometry: RealmGeometry
	var footprint: RealmBounds

class ContainerContents:
	var placement: StringName
	var item: StringName
	var amount: Quantity
	var revision: int
	var center: RealmSweep.Point

class ReleasedContainer:
	var profile: StringName
	var revision: int
	var item: StringName
	var count: int
	var center: RealmSweep.Point
	var taken: bool

class SolidDamage:
	var solid: StringName
	var paid: Quantity
	var remaining: Quantity
	var destroyed: bool
	var origin: CombatOrigin
	var neutral_cause: StringName

class FormationMember:
	var owner: StringName
	var owner_life: int
	var placed: int
	var charge: int
	var pulse_tick: int

class FormationPulse:
	var member: StringName
	var center: RealmSweep.Point
	var origin: CombatOrigin

var _layout: WorldTopology
var _geometry: RealmGeometry
var _seats: Array[StringName]
var _explored: Dictionary[Vector2i, bool] = {}
var _present: Dictionary[StringName, Vector2i] = {}
var _shortcut_open := false
var _routes: WorldRouteGraph
var _enemy_routes: Dictionary[float, WorldRouteGraph] = {}
var _formation_spans: Dictionary[StringName, Array] = {}
var _formation_members: Dictionary[StringName, FormationMember] = {}
var _route_solids: Dictionary[StringName, float] = {}
var _released_containers: Dictionary[StringName, ReleasedContainer] = {}
var _durability: Dictionary[StringName, Quantity] = {}


static func create(layout: WorldTopology, seats: Array[StringName]) -> WorldExploration:
	if layout == null or seats.is_empty() or &"" in seats:
		return null
	var result := WorldExploration.new()
	result._layout = layout
	result._seats = seats.duplicate()
	result._geometry = layout.realize(SEALED_BLOCKER)
	return result if layout.has_clearance(result._geometry, BLOCKER, STARTER_RADIUS) else null


## Pass a committed living seat pose from the fixed-step owner. Other actors
## have no accepted seat and realm changes clear local visibility.
func observe_seat(seat: StringName, realm: StringName, point: RealmSweep.Point) -> bool:
	if seat not in _seats:
		return false
	if realm != _layout.realm or point == null:
		_present.erase(seat)
		return false
	if not is_finite(point.x) or not is_finite(point.y) or absf(point.x) > 1000000 or absf(point.y) > 1000000:
		return false
	var cell := Vector2i(floori(point.x / EXPLORATION_CELL), floori(point.y / EXPLORATION_CELL))
	if not _contains(cell):
		_present.erase(seat)
		return false
	_explored[cell] = true
	_present[seat] = cell
	return true


func view(seat: StringName) -> Dictionary:
	if seat not in _seats:
		return {}
	var visible: Array[Vector2i] = []
	if _present.has(seat):
		visible.append(_present[seat])
	return {"visible": visible, "explored": _explored_cells()}


func geometry() -> RealmGeometry:
	return _geometry


func module_at(point: RealmSweep.Point) -> StringName:
	return _layout.module_at(point)


func spawn_region(at: RealmSweep.Point) -> StringName:
	return _layout.primary_region_at(at) if _layout.realm == WorldTopology.OVERWORLD else &""


func module_center(id: StringName) -> RealmSweep.Point:
	return _layout.center(id)


func collapse_connections() -> Array[RealmSweep.Point]:
	var connections: Array[RealmSweep.Point] = []
	if _layout.realm == WorldTopology.OVERWORLD:
		for index: int in WorldTopology.REGIONS.size():
			connections.append(_layout.center(StringName("transition_%d" % index)))
	return connections


func early_observatory_center() -> RealmSweep.Point:
	return _layout.center(WorldTopology.OBSERVATORY) if _layout.has_early_observatory() else null


func layout_seed() -> int:
	return _layout.seed


func route(origin: StringName, destination: StringName) -> Array[StringName]:
	return _layout.route(origin, destination, _shortcut_open)


func physical_route(origin: StringName, destination: StringName) -> Array[RealmSweep.Point]:
	if not _ensure_routes():
		return []
	return _routes.route(_geometry, origin, destination)


## Enemy footprints need clearance to their actual destination. Larger
## creatures can still use the portion of the map that admits their shape.
func enemy_waypoint(origin: RealmSweep.Point, destination: RealmSweep.Point, radius: float) -> RealmSweep.Point:
	if module_at(origin).is_empty() or module_at(destination).is_empty() or radius <= 0.0 or not is_finite(radius):
		return null
	var direct := _geometry.certify_frozen_path(_layout.realm, origin, destination, radius, BLOCKER)
	if direct != null and direct.contacts.is_empty() and direct.unresolved.is_empty():
		return RealmSweep.Point.new(destination.x, destination.y)
	var navigation: WorldRouteGraph = _enemy_routes.get(radius)
	if navigation == null:
		navigation = WorldRouteGraph.create(_layout, _geometry, BLOCKER, radius, false)
		if navigation == null:
			return null
		_enemy_routes[radius] = navigation
	return navigation.waypoint(_geometry, origin, destination)


## The run reserves reachable occupied or rescue positions by stable ID.
func reserve_route_approach(id: StringName, point: RealmSweep.Point, exclusive: bool = false) -> bool:
	return _ensure_routes() and _routes.reserve_approach(_geometry, id, point, exclusive)


func release_route_approach(id: StringName) -> bool:
	return _routes != null and _routes.release_approach(id)


func can_escape_warning(warning: WorldPressureHazard.Warning, actor: StringName, slot: int,
		travel_budget: float) -> bool:
	return (warning != null and _ensure_routes() and _routes.can_escape(_geometry,
		_geometry.circle_center(actor, slot), warning.center, warning.radius, travel_budget))


## A gameplay placement owns its footprint; ordinary actor shapes do not
## participate unless included in the realm's navigation blocker mask.
func place_route_solid(id: StringName, center: RealmSweep.Point, radius: float, durability: Quantity = null,
		vaultable: bool = false, members: Array[RealmSweep.Point] = [], preview: bool = false) -> bool:
	if (id.is_empty() or _route_solids.has(id) or _released_containers.has(id) or not _geometry.circle_slots(id).is_empty()
			or not is_finite(radius) or radius <= 0.0
			or (durability != null and durability.sign_value <= 0) or not _ensure_routes()):
		return false
	var centers: Array[RealmSweep.Point] = [center]
	centers.append_array(members)
	var draft := _geometry.fork()
	var category := VAULTABLE_BLOCKER if vaultable else SEALED_BLOCKER
	for slot: int in centers.size():
		var at := centers[slot]
		if (at == null or not is_finite(at.x) or not is_finite(at.y)
				or absf(at.x) > 1000000.0 or absf(at.y) > 1000000.0 or _layout.module_at(at).is_empty()):
			return false
		var placement := _geometry.certify_circle_snapshot(_layout.realm, at, radius, BLOCKER)
		if (placement == null or not placement.contacts.is_empty() or not placement.unresolved.is_empty()
				or not draft.add_circle(id, slot, at, radius, category)):
			return false
	if not _routes.settle(_geometry, draft, WorldRouteGraph.footprint_bounds(centers, centers, radius), [], Callable(), preview):
		return false
	if preview:
		return true
	_route_solids[id] = radius
	if durability != null:
		_durability[id] = durability
	return true


## Replace three independently damageable structures on a single route revision.
## The old formation stays live until the new geometry and activation both qualify.
func settle_formation(owner: StringName, tick: int, centers: Array[RealmSweep.Point],
		occupied: Array[RealmSweep.Point], commit: Callable = Callable(), owner_life: int = 1,
		duration: int = LivingFormation.LIFETIME) -> bool:
	if (owner not in _seats or owner_life <= 0 or tick <= 0
			or (not centers.is_empty() and (not LivingFormation.supports_lifetime(duration)
				or tick > RunAuthority.MAX_TICK - duration))):
		return false
	var previous: Array[StringName] = []
	if _formation_spans.has(owner):
		var span := _formation_spans[owner]
		if tick <= int(span[0]) or (centers.is_empty() and tick < int(span[1])):
			return false
		previous = LivingFormation.ids(owner, span[0])
	var next: Array[StringName] = []
	if not centers.is_empty():
		if centers.size() != LivingFormation.OFFSETS.size() or not commit.is_valid():
			return false
		next = LivingFormation.ids(owner, tick)
	var radius := LivingFormation.RADIUS
	var occupied_mask := StarterEncounter.PLAYER_BODY | WorldActivity.ACTORS
	var durability := Quantity.from_count(LivingFormation.DURABILITY)
	if not _ensure_routes():
		return false
	var draft := _geometry.fork()
	var affected: Array[RealmSweep.Point] = []
	for id: StringName in previous:
		if not _route_solids.has(id):
			continue
		var old := draft.circle_center(id, 0)
		if (old == null or _route_solids[id] != radius or draft.circle_slots(id).size() != 1
				or not draft.remove_mutable(id, 0)):
			return false
		affected.append(old)
	for i: int in next.size():
		var at := centers[i]
		if (at == null or not is_finite(at.x) or not is_finite(at.y) or next[i].is_empty()
				or absf(at.x) > 1000000.0 or absf(at.y) > 1000000.0 or _layout.module_at(at).is_empty()
				or _route_solids.has(next[i]) or not draft.circle_slots(next[i]).is_empty()):
			return false
		var clear := draft.certify_circle_snapshot(_layout.realm, at, radius, BLOCKER | occupied_mask)
		if (clear == null or not clear.contacts.is_empty() or not clear.unresolved.is_empty()
				or not draft.add_circle(next[i], 0, at, radius, SEALED_BLOCKER)):
			return false
		affected.append(at)
	if not affected.is_empty() and not _routes.settle(_geometry, draft, WorldRouteGraph.footprint_bounds(affected, affected, radius), occupied, commit):
		return false
	if centers.is_empty():
		_formation_spans.erase(owner)
	else:
		_formation_spans[owner] = [tick, tick + duration]
	for id: StringName in previous:
		_route_solids.erase(id)
		_durability.erase(id)
		_formation_members.erase(id)
	for id: StringName in next:
		_route_solids[id] = radius
		_durability[id] = durability
		var member := FormationMember.new()
		member.owner = owner
		member.owner_life = owner_life
		member.placed = tick
		_formation_members[id] = member
	return true


func formation_span(owner: StringName) -> Array:
	return _formation_spans[owner].duplicate() if _formation_spans.has(owner) else []


func formation_owner(id: StringName) -> StringName:
	var member: FormationMember = _formation_members.get(id)
	return member.owner if member != null else &""


func has_formation_members() -> bool:
	return not _formation_members.is_empty()


## The delivery owner supplies an already certified, settled impact.
func charge_formation(id: StringName, at: CombatInstant) -> void:
	var member: FormationMember = _formation_members.get(id)
	if member == null or at == null or at.tick < member.placed or member.pulse_tick != 0:
		return
	member.charge += 1
	if member.charge == LivingFormation.RESONANCE_THRESHOLD:
		member.charge = 0
		member.pulse_tick = at.tick + 1


func take_formation_pulses(tick: int) -> Array[FormationPulse]:
	var result: Array[FormationPulse] = []
	var ids := _formation_members.keys()
	ids.sort()
	for id: StringName in ids:
		var member := _formation_members[id]
		if member.pulse_tick != tick:
			continue
		var pulse := FormationPulse.new()
		pulse.member = id
		pulse.center = _geometry.circle_center(id, 0)
		pulse.origin = CombatOrigin.new()
		pulse.origin.owner = member.owner
		pulse.origin.owner_life = member.owner_life
		pulse.origin.source_slot = LivingFormation.RESONANCE_SLOT
		pulse.origin.activation = tick
		pulse.origin.delivery_part = LivingFormation.ids(member.owner, member.placed).find(id)
		pulse.origin.committed_at = CombatInstant.at_tick(tick)
		member.pulse_tick = 0
		result.append(pulse)
	return result


func expire_formations(tick: int) -> bool:
	if _formation_spans.is_empty():
		return true
	for owner: StringName in _formation_spans.keys():
		if tick >= int(_formation_spans[owner][1]) and not settle_formation(owner, tick, [], []):
			return false
	return true


func remove_route_solid(id: StringName) -> bool:
	if not _route_solids.has(id) or not _ensure_routes():
		return false
	var centers := _solid_centers(_geometry, id)
	var footprint := WorldRouteGraph.footprint_bounds(centers, centers, _route_solids[id])
	var draft := _geometry.fork()
	for slot: int in centers.size():
		if not draft.remove_mutable(id, slot):
			return false
	if not _routes.settle(_geometry, draft, footprint):
		return false
	_route_solids.erase(id)
	_durability.erase(id)
	_formation_members.erase(id)
	return true


## Apply an authored durability debit. Only a destructive debit changes the
## colliders. Secondary reactions can use the same causal receipt.
func damage_route_solid(id: StringName, damage: Quantity, origin: CombatOrigin, neutral_cause: StringName = &"",
		stock_profile: WorldObjectProfile = null, stock_revision: int = 0) -> SolidDamage:
	var current: Quantity = _durability.get(id)
	if (current == null or damage == null or damage.sign_value <= 0 or stock_revision < 0
			or (stock_profile == null) != (stock_revision == 0)
			or (stock_profile != null and (stock_profile.contents.is_empty() or stock_profile.contents_amount <= 0))
			or (origin == null and neutral_cause.is_empty())
			or (origin != null and (not neutral_cause.is_empty() or not origin.valid_for(origin.committed_at)))):
		return null
	var receipt := SolidDamage.new()
	receipt.solid = id
	receipt.origin = origin.copy() if origin != null else null
	receipt.neutral_cause = neutral_cause
	receipt.destroyed = damage.compare(current) >= 0
	if receipt.destroyed:
		var center := _geometry.circle_center(id, 0)
		if center == null or not remove_route_solid(id):
			return null
		if stock_profile != null:
			var stock := ReleasedContainer.new()
			stock.profile = stock_profile.id
			stock.item = stock_profile.contents
			stock.count = stock_profile.contents_amount
			stock.revision = stock_revision
			stock.center = center
			_released_containers[id] = stock
		receipt.paid = current
		receipt.remaining = Quantity.from_count(0)
	else:
		receipt.remaining = current.subtract(damage)
		if receipt.remaining == null:
			return null
		_durability[id] = receipt.remaining
		receipt.paid = damage
	return receipt


func move_route_solid(id: StringName, requested: RealmSweep.Point, physical_blockers: int = 0) -> SolidMotion:
	var planned := _draft_solid_motion(id, requested, physical_blockers)
	if (planned == null or (planned.geometry.revision != _geometry.revision
			and not _routes.settle(_geometry, planned.geometry, planned.footprint))):
		return null
	planned.result.motion.revision = _geometry.revision
	return planned.result


## Publish the already certified paths as one change to the route and index.
## Other staged actors are left under their own motion owner.
func publish_solid_prefix(geometry_revision: int, paths: RealmGeometry, movers: Array[StringName]) -> bool:
	var prepared := prepare_solid_prefix(geometry_revision, paths, movers)
	return prepared != null and commit_solid_prefix(geometry_revision, prepared)


func prepare_solid_prefix(geometry_revision: int, paths: RealmGeometry,
		movers: Array[StringName]) -> SolidPrefix:
	if paths == null or paths.realm_id != _layout.realm or _geometry.revision != geometry_revision:
		return null
	var starts: Array[RealmSweep.Point] = []
	var finishes: Array[RealmSweep.Point] = []
	var radii := PackedFloat64Array()
	var result := SolidPrefix.new()
	result.geometry = _geometry.fork()
	for id: StringName in movers:
		if not _route_solids.has(id):
			return null
		var slots := _geometry.circle_slots(id)
		if slots.is_empty():
			return null
		for slot: int in slots:
			var start := _geometry.circle_center(id, slot)
			var finish := paths.circle_motion_end(id, slot)
			if finish == null:
				return null
			if start.x == finish.x and start.y == finish.y:
				continue
			if not result.geometry.commit_circle_pose(id, slot, finish):
				return null
			starts.append(start)
			finishes.append(finish)
			radii.append(_geometry.circle_radius(id, slot))
	if starts.is_empty():
		return result
	result.footprint = WorldRouteGraph.motion_bounds(starts, finishes, radii)
	return result if (_ensure_routes() and result.footprint != null
		and _routes.preserves_motion(_geometry, starts, finishes, radii)) else null


func commit_solid_prefix(geometry_revision: int, prefix: SolidPrefix) -> bool:
	return (_geometry.revision == geometry_revision and (prefix.footprint == null
		or _routes.settle(_geometry, prefix.geometry, prefix.footprint)))


## Sample the allowed prefix and first geometric contacts at the current
## revision. Only the later push can publish motion or transfer momentum.
func preview_route_solid_push(id: StringName, momentum: WorldMomentum, seconds: float,
		physical_blockers: int = 0) -> SolidMotion:
	if momentum == null or not is_finite(seconds) or seconds <= 0.0:
		return null
	var center := _geometry.circle_center(id, 0)
	var velocity := momentum.velocity()
	if center == null or velocity == null:
		return null
	var planned := _draft_solid_motion(id, _push_destination(center, velocity, seconds), physical_blockers)
	if planned == null:
		return null
	planned.result.motion.revision = _geometry.revision
	return planned.result


func _draft_solid_motion(id: StringName, requested: RealmSweep.Point, physical_blockers: int) -> SolidMotionDraft:
	if not _route_solids.has(id) or requested == null or physical_blockers < 0 or not _ensure_routes():
		return null
	var starts := _solid_centers(_geometry, id)
	var draft := _geometry.fork()
	var displaced := draft.displace_body(id, 0, requested, BLOCKER | physical_blockers)
	if displaced == null:
		return null
	var radius := _route_solids[id]
	var finishes := _solid_centers(draft, id)
	var allowed := _routes.limit_motion(_geometry, starts, finishes, radius)
	if allowed.is_empty():
		return null
	var result := SolidMotion.new()
	result.motion = displaced
	if allowed != finishes:
		draft = _geometry.fork()
		for slot: int in starts.size():
			if (starts[slot].x != allowed[slot].x or starts[slot].y != allowed[slot].y):
				var prefix := draft.displace_circle(id, slot, allowed[slot], BLOCKER | physical_blockers)
				if prefix == null or prefix.finish.x != allowed[slot].x or prefix.finish.y != allowed[slot].y:
					return null
		result.route_limited = true
		displaced.finish = allowed[0]
		displaced.stopped_by.clear()
	var planned := SolidMotionDraft.new()
	planned.result = result
	planned.geometry = draft
	if draft.revision != _geometry.revision:
		planned.footprint = WorldRouteGraph.footprint_bounds(starts, allowed, radius)
	return planned


static func _push_destination(center: RealmSweep.Point, velocity: RealmSweep.Point, seconds: float) -> RealmSweep.Point:
	return RealmSweep.Point.new(center.x + velocity.x * seconds, center.y + velocity.y * seconds)


## Advance authored momentum through the normal clearance and physical
## collision path. A positive separation distance defines a new episode.
func push_route_solid(id: StringName, momentum: WorldMomentum, seconds: float,
		minimum_approach: float, separation_distance: float,
		recipients: Dictionary[StringName, WorldMomentum] = {}, restitution: float = 0.0,
		physical_blockers: int = 0) -> SolidMotion:
	if (not _route_solids.has(id) or momentum == null or physical_blockers < 0 or not is_finite(seconds) or seconds <= 0.0
			or not is_finite(minimum_approach) or minimum_approach <= 0.0
			or not is_finite(separation_distance) or separation_distance <= 0.0
			or not is_finite(restitution) or restitution < 0.0 or restitution > 1.0):
		return null
	var centers := _solid_centers(_geometry, id)
	var velocity := momentum.velocity()
	if centers.is_empty() or velocity == null:
		return null
	var near := solid_contact_neighborhood(id, separation_distance, physical_blockers)
	if near == null:
		return null
	var requested := _push_destination(centers[0], velocity, seconds)
	var settled := move_route_solid(id, requested, physical_blockers)
	if settled == null:
		return null
	# Use the same representable translation as the certified anchor sweep.
	var dx := requested.x - centers[0].x
	var dy := requested.y - centers[0].y
	momentum.refresh_contacts(near)
	var contacts: Dictionary[StringName, SolidContacts] = {}
	for hit: RealmGeometry.Contact in settled.motion.stopped_by:
		if hit.proof.latest == 0.0:
			continue
		var at := hit.proof.earliest
		var member := centers[hit.mover_shape]
		var finish := requested if centers.size() == 1 else RealmSweep.Point.new(member.x + dx, member.y + dy)
		var center := RealmSweep.Point.new(lerpf(member.x, finish.x, at), lerpf(member.y, finish.y, at))
		var key := RealmSpatialIndex.shape_key(hit.entity, hit.shape)
		var group: SolidContacts = contacts.get(key)
		if group == null:
			group = SolidContacts.new()
			contacts[key] = group
		group.hits[hit.mover_shape] = hit
		group.normals[hit.mover_shape] = _geometry.blocker_direction(hit.entity, hit.shape, center)
	for group: SolidContacts in contacts.values():
		var first: RealmGeometry.Contact = group.hits.values()[0]
		var impulse := momentum.contact_members(first.entity, first.shape, group.normals, minimum_approach,
			recipients.get(first.entity))
		if impulse != null:
			var impact := SolidImpact.new()
			impact.contact = group.hits[impulse.mover_shape]
			impact.impact = impulse
			settled.impacts.append(impact)
	var pair := _isolated_impact(settled)
	if pair != null:
		pair.transferred = momentum.transfer(pair.impact, id, pair.contact.mover_shape, restitution)
	return settled


func solid_contact_neighborhood(id: StringName, separation: float, creatures: int) -> RealmGeometry.SweepCandidates:
	var near := RealmGeometry.SweepCandidates.new()
	var radius := float(_route_solids[id]) + separation
	for center: RealmSweep.Point in _solid_centers(_geometry, id):
		var probe := _geometry.certify_circle_snapshot(_layout.realm, center, radius, BLOCKER | creatures, id)
		if probe == null:
			return null
		near.contacts.append_array(probe.contacts)
		near.unresolved.append_array(probe.unresolved)
	return near


static func _solid_centers(geometry: RealmGeometry, id: StringName) -> Array[RealmSweep.Point]:
	var centers: Array[RealmSweep.Point] = []
	for slot: int in geometry.circle_slots(id):
		centers.append(geometry.circle_center(id, slot))
	return centers


static func _isolated_impact(settled: SolidMotion) -> SolidImpact:
	if settled.impacts.is_empty():
		return null
	var strongest := settled.impacts[0]
	for hit: RealmGeometry.Contact in settled.motion.stopped_by:
		if hit.entity != strongest.contact.entity:
			return null
	for hit: SolidImpact in settled.impacts:
		if WorldMomentum.prefers_impact(hit.impact, hit.contact.shape, strongest.impact, strongest.contact.shape):
			strongest = hit
	return strongest


func _ensure_routes() -> bool:
	if _routes == null:
		_routes = WorldRouteGraph.create(_layout, _geometry, BLOCKER, STARTER_RADIUS)
	return _routes != null


## The module interaction rule owns eligibility. Commit the local obstruction
## and persistent flag together so the next world query sees them both.
func open_shortcut() -> bool:
	if _shortcut_open or not _geometry.remove_mutable(WorldTopology.SHORTCUT_DOOR, 0):
		return false
	_shortcut_open = true
	return true


## Gameplay uses the admitted interact command and the actor's settled pose.
## The caller owns liveness and input authorization.
func interact_shortcut(command: PlayerCommand, realm: StringName, actor: StringName, slot: int, reach: float) -> bool:
	if (_shortcut_open or command == null or not command.valid() or command.action != PlayerCommand.INTERACT
			or realm != _layout.realm or not is_finite(reach) or reach <= 0.0):
		return false
	var ends: Array[StringName] = _layout.manifest()["shortcut"]
	var start := _geometry.circle_center(actor, slot)
	if start == null or ends.size() != 2:
		return false
	var first := _layout.center(ends[0])
	var last := _layout.center(ends[1])
	var handle := RealmSweep.Point.new((first.x + last.x) * 0.5, (first.y + last.y) * 0.5)
	var dx := handle.x - start.x
	var dy := handle.y - start.y
	if dx * dx + dy * dy > reach * reach:
		return false
	var sight := _geometry.certify_frozen_path(realm, start, handle, 0.0, BLOCKER, actor)
	if sight == null or not sight.unresolved.is_empty():
		return false
	for contact: RealmGeometry.Contact in sight.contacts:
		if contact.entity != WorldTopology.SHORTCUT_DOOR:
			return false
	return open_shortcut()


## Share the spent flag between fields and retire it only after witnessing
## an eligible collector within unobstructed reach of the broken container.
func take_container_contents(id: StringName, actor: StringName, shape: int, reach: float,
		creatures: int, revision: int) -> ContainerContents:
	var result := _container_contents(id, actor, shape, reach, creatures, revision)
	return result if result != null and consume_container_contents(result) else null


func reachable_container_contents(actor: StringName, shape: int, reach: float, creatures: int,
		revision: int) -> Array[ContainerContents]:
	var result: Array[ContainerContents] = []
	var ids := _released_containers.keys()
	ids.sort()
	for id: StringName in ids:
		var contents := _container_contents(id, actor, shape, reach, creatures, revision)
		if contents != null:
			result.append(contents)
	return result


func released_stock_positions(item: StringName, revision: int) -> Array[RealmSweep.Point]:
	var result: Array[RealmSweep.Point] = []
	var ids := _released_containers.keys()
	ids.sort()
	for id: StringName in ids:
		var stock := _released_containers[id]
		if not stock.taken and stock.item == item and stock.revision == revision:
			result.append(PlayerControlState.copy_point(stock.center))
	return result


## Project the already-settled pickup onto the same physical release.
func consume_container_contents(contents: ContainerContents) -> bool:
	if contents == null or contents.center == null or contents.amount == null:
		return false
	var stock: ReleasedContainer = _released_containers.get(contents.placement)
	if (stock == null or stock.taken or stock.revision != contents.revision or stock.item != contents.item
			or stock.center.x != contents.center.x or stock.center.y != contents.center.y
			or contents.amount.compare(Quantity.from_count(stock.count)) != 0):
		return false
	stock.taken = true
	return true


func _container_contents(id: StringName, actor: StringName, shape: int, reach: float,
		creatures: int, revision: int) -> ContainerContents:
	var stock: ReleasedContainer = _released_containers.get(id)
	if (stock == null or stock.taken or stock.revision != revision or not is_finite(reach) or reach <= 0.0
			or actor.is_empty() or shape < 0 or (_geometry.circle_category(actor, shape) & creatures) == 0):
		return null
	var position := _geometry.circle_center(actor, shape)
	var dx := position.x - stock.center.x
	var dy := position.y - stock.center.y
	if dx * dx + dy * dy > reach * reach:
		return null
	var proof := _geometry.certify_frozen_path(_layout.realm, position, stock.center, 0.0, BLOCKER, actor)
	if proof == null or not proof.contacts.is_empty() or not proof.unresolved.is_empty():
		return null
	var result := ContainerContents.new()
	result.placement = id
	result.item = stock.item
	result.amount = Quantity.from_count(stock.count)
	result.revision = stock.revision
	result.center = PlayerControlState.copy_point(stock.center)
	return result


func checkpoint() -> Dictionary:
	var result := {"layout": _layout.manifest(), "explored": _explored_cells(), "shortcut_open": _shortcut_open}
	if not _released_containers.is_empty():
		var ids := _released_containers.keys()
		ids.sort()
		var stocks: Array[Dictionary] = []
		for id: StringName in ids:
			var stock := _released_containers[id]
			stocks.append({"id": id, "profile": stock.profile, "revision": stock.revision,
				"x": stock.center.x, "y": stock.center.y, "taken": stock.taken, "item": stock.item, "count": stock.count})
		result["released_containers"] = stocks
	if not _route_solids.is_empty():
		var ids := _route_solids.keys()
		ids.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
		var solids: Array[Dictionary] = []
		for id: StringName in ids:
			var centers := _solid_centers(_geometry, id)
			if centers.is_empty():
				return {}
			var center := centers[0]
			var solid := {"id": id, "x": center.x, "y": center.y, "radius": _route_solids[id]}
			var formation: FormationMember = _formation_members.get(id)
			if formation != null:
				solid["formation_owner"] = formation.owner
				if formation.owner_life != 1 or formation.charge != 0 or formation.pulse_tick != 0:
					solid["resonance"] = [formation.owner_life, formation.charge, formation.pulse_tick]
			if centers.size() > 1:
				var members: Array[Array] = []
				for slot: int in range(1, centers.size()):
					members.append([centers[slot].x, centers[slot].y])
				solid["members"] = members
			if _geometry.circle_category(id, 0) == VAULTABLE_BLOCKER:
				solid["vaultable"] = true
			if _durability.has(id):
				solid["durability"] = QuantityCodec.encode(_durability[id])
			solids.append(solid)
		result["solids"] = solids
	if not _formation_spans.is_empty():
		result["formations"] = _formation_spans.duplicate(true)
	return result


static func restore(saved: Dictionary, seats: Array[StringName],
		catalog: WorldObjectCatalog = null) -> WorldExploration:
	if not saved.get("layout") is Dictionary or not saved.get("explored") is Array or not saved.get("shortcut_open") is bool:
		return null
	var layout := WorldTopology.restore(saved["layout"])
	var reopened := create(layout, seats)
	if reopened == null:
		return null
	for cell: Variant in saved["explored"]:
		if not cell is Vector2i or reopened._explored.has(cell) or not reopened._contains(cell):
			return null
		reopened._explored[cell] = true
	if saved["shortcut_open"] and not reopened.open_shortcut():
		return null
	var solids: Variant = saved.get("solids", [])
	if not solids is Array:
		return null
	var formations: Dictionary[StringName, FormationMember] = {}
	for solid: Variant in solids:
		if (not solid is Dictionary or not solid.get("id") is StringName or not solid.get("x") is float
				or not solid.get("y") is float or not solid.get("radius") is float
				or not solid.get("vaultable", false) is bool or not solid.get("members", []) is Array):
			return null
		if solid.has("formation_owner"):
			if not solid.formation_owner is StringName or solid.formation_owner not in seats:
				return null
			var state: Variant = solid.get("resonance", [1, 0, 0])
			if (not state is Array or state.size() != 3 or not state[0] is int or state[0] < 1
					or not state[1] is int or state[1] < 0 or state[1] >= LivingFormation.RESONANCE_THRESHOLD
					or not state[2] is int or state[2] < 0 or (state[2] > 0 and state[1] != 0)):
				return null
			var member := FormationMember.new()
			member.owner = solid.formation_owner
			member.owner_life = state[0]
			member.charge = state[1]
			member.pulse_tick = state[2]
			formations[solid.id] = member
		elif solid.has("resonance"):
			return null
		var center := RealmSweep.Point.new(solid["x"], solid["y"])
		var members: Array[RealmSweep.Point] = []
		for pair: Variant in solid.get("members", []):
			if not pair is Array or pair.size() != 2 or not pair[0] is float or not pair[1] is float:
				return null
			members.append(RealmSweep.Point.new(pair[0], pair[1]))
		var durability: Quantity
		if solid.has("durability"):
			if not solid["durability"] is PackedByteArray:
				return null
			durability = QuantityCodec.decode(solid["durability"])
			if durability == null:
				return null
		if not reopened.place_route_solid(solid["id"], center, solid["radius"], durability, solid.get("vaultable", false), members):
			return null
	var stocks: Variant = saved.get("released_containers", [])
	if not stocks is Array:
		return null
	if not stocks.is_empty() and catalog == null:
		catalog = load("res://src/world/objects/world_objects.tres") as WorldObjectCatalog
	if not stocks.is_empty() and (catalog == null or not catalog.is_valid()):
		return null
	for row: Variant in stocks:
		if (not row is Dictionary or row.size() != 8 or not row.get("id") is StringName
				or row.id.is_empty() or not row.get("profile") is StringName or row.profile.is_empty()
				or not row.get("revision") is int or row.revision != catalog.revision or not row.get("taken") is bool
				or not row.get("item") is StringName or not row.get("count") is int
				or not row.get("x") is float or not row.get("y") is float
				or reopened._route_solids.has(row.id) or reopened._released_containers.has(row.id)):
			return null
		var profile := catalog.lookup(row.profile)
		if profile == null or profile.contents.is_empty() or profile.contents != row.item or profile.contents_amount != row.count:
			return null
		var stock := ReleasedContainer.new()
		stock.item = profile.contents
		stock.count = profile.contents_amount
		stock.center = RealmSweep.Point.new(row.x, row.y)
		if layout.module_at(stock.center).is_empty():
			return null
		stock.profile = row.profile
		stock.revision = row.revision
		stock.taken = row.taken
		reopened._released_containers[row.id] = stock
	var spans: Variant = saved.get("formations", {})
	if not spans is Dictionary:
		return null
	var formation_maximum := Quantity.from_count(LivingFormation.DURABILITY)
	for owner: Variant in spans:
		var row: Variant = spans[owner]
		if (not owner is StringName or owner not in seats or not row is Array or row.size() != 2
				or not row[0] is int or not row[1] is int or row[0] <= 0 or row[1] <= row[0]
				or row[1] > RunAuthority.MAX_TICK or not LivingFormation.supports_lifetime(row[1] - row[0])):
			return null
		for id: StringName in LivingFormation.ids(owner, row[0]):
			var remaining: Quantity = reopened._durability.get(id)
			var member: FormationMember = formations.get(id)
			if (reopened._route_solids.has(id) and (reopened._route_solids[id] != LivingFormation.RADIUS
					or remaining == null or remaining.compare(formation_maximum) > 0
					or reopened.geometry().circle_slots(id).size() != 1
					or reopened.geometry().circle_category(id, 0) != SEALED_BLOCKER
					or member == null or member.owner != owner)):
				return null
			if member != null:
				member.placed = row[0]
				if member.pulse_tick != 0 and (member.pulse_tick <= row[0] or member.pulse_tick > row[1]):
					return null
				reopened._formation_members[id] = member
				formations.erase(id)
		reopened._formation_spans[owner] = row.duplicate()
	if not formations.is_empty():
		return null
	return reopened


func _contains(cell: Vector2i) -> bool:
	const MODULE_CELLS := float(WorldTopology.MODULE_SIZE) / EXPLORATION_CELL
	return _layout.contains_cell(Vector2i(floori(cell.x / MODULE_CELLS), floori(cell.y / MODULE_CELLS)))


func _explored_cells() -> Array[Vector2i]:
	var result := _explored.keys()
	result.sort()
	return result
