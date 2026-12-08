class_name WorldObjectField
extends RefCounted
## Fixed-step realm ownership for C24 placements and finite contents.
## Delivery, discovery and pickup calls come from the host simulation.

const SECONDS_PER_TICK := 1.0 / 60.0
const TICK_RETENTION := 0.96
const ENERGY_PER_DAMAGE := 480.0
const MAX_IMPACT_DAMAGE := 48
const OBJECT_CUE := &"world_object"
const CURRENCY_CUE := &"released_currency"
const CACHE_CLUE_CUE := &"cache_clue"

class Placement:
	var profile: WorldObjectProfile
	var momentum: WorldMomentum
	var known: bool
	var last_motion_tick: int = -1
	var broken_at: RealmSweep.Point
	var debits: Dictionary[String, bool] = {}

class WaveImpulse:
	var object: StringName
	var at: CombatInstant
	var force: RealmSweep.Point
	var origin: CombatOrigin

class ContactDamage:
	var contact: RealmGeometry.Contact
	var kind: CombatAction.Damage
	var amount: Quantity
	var origin: CombatOrigin
	var neutral_cause: StringName
	var formation: bool

class DamageClaim:
	var target: StringName
	var kind: CombatAction.Damage
	var amount: Quantity
	var origin: CombatOrigin
	var neutral_cause: StringName
	var reaction_source: StringName
	var delivery_key: String
	var formation: bool

class Reaction:
	var object: StringName
	var center: RealmSweep.Point
	var began: CombatInstant
	var due: CombatInstant
	var radius: float
	var kind: CombatAction.Damage
	var amount: Quantity
	var force: float
	var origin: CombatOrigin
	var neutral_cause: StringName

class EffectContact:
	var reaction: Reaction
	var contact: RealmGeometry.Contact
	var impulse: RealmSweep.Point

class Collision:
	var mover: StringName
	var contact: RealmGeometry.Contact
	var impact: WorldMomentum.Impact
	var transferred: bool
	var creature_transfer: bool

class Movement:
	var route: WorldExploration.SolidMotion
	var collisions: Array[Collision] = []

class MotionContact:
	var mover: StringName
	var contact: RealmGeometry.Contact


class ProjectileStep:
	var tick: int
	var start: RealmSweep.Point
	var finish: RealmSweep.Point
	var action: CombatAction
	var delivery: CombatDelivery
	var flight: CombatReturningFlight
	var flight_step: CombatReturningFlight.Step
	var radius: float
	var targets: int
	var hostiles: int
	var blockers: int
	var advance_distance: float
	var reference_remaining: float
	var reached: Dictionary[StringName, int] = {}
	var exhausts: bool
	var ended: bool


class ProjectileContact:
	var step: ProjectileStep
	var contact: RealmGeometry.Contact
	var life: int
	var stop: RealmSweep.Point
	var caught: bool
	var added_coverage: bool


class MotionInterval:
	var geometry_revision: int
	var due: CombatInstant
	var contacts: Array[MotionContact] = []
	var projectile_due: CombatInstant
	var projectiles: Array[ProjectileContact] = []
	var _field: WorldObjectField
	var _tick: int
	var _first: float
	var _last: float
	var _versions: Dictionary[StringName, Array] = {}
	var _paths: RealmGeometry
	var _movers: Array[StringName] = []
	var _route_stops: Array[StringName] = []
	var _creature_contact: Callable

	func append_contact(mover: StringName, contact: RealmGeometry.Contact, at: CombatInstant) -> bool:
		if at == null or at.order_against(at) != RealmCircleTime.Order.SAME:
			return false
		var order := at.order_against(due) if due != null else RealmCircleTime.Order.BEFORE
		if order == RealmCircleTime.Order.UNRESOLVED:
			return false
		if order == RealmCircleTime.Order.AFTER:
			return true
		if order == RealmCircleTime.Order.BEFORE:
			due = at
			contacts.clear()
		var member := MotionContact.new()
		member.mover = mover
		member.contact = contact
		contacts.append(member)
		return true


class LiveMotion:
	var halted: Dictionary[StringName, int] = {}
	var movers: Dictionary[StringName, bool] = {}


## One certified instant can contain direct deliveries and kinetic impacts.
class ContactGroup:
	var at: CombatInstant
	var hits: Array[ContactDamage] = []
	var collisions: Array[Collision] = []


class ContactClaims:
	var at: CombatInstant
	var durability: Array[DamageClaim] = []


class ContactStep:
	var _field: WorldObjectField
	var _realm: StringName
	var _start_tick: int
	var _groups: Array[ContactGroup] = []
	var _cursor: int

	func next_due() -> CombatInstant:
		return _groups[_cursor].at if _cursor < _groups.size() else null

	## A refused group stays pending while the caller services earlier events.
	func settle_next() -> Resolution:
		if _cursor >= _groups.size():
			return null
		var group := _groups[_cursor]
		var result := _field.settle_contacts(_realm, group.at, _start_tick, group.hits, group.collisions)
		if result != null:
			_cursor += 1
		return result

	func _group_for(contact: RealmGeometry.Contact) -> ContactGroup:
		if contact == null:
			return null
		var at := CombatInstant.at_contact(_start_tick, contact.proof)
		# Settlement rechecks the exact instant even when a group contains only one contact.
		if at == null or at.order_against(at) != RealmCircleTime.Order.SAME:
			return null
		var lower := 0
		var upper := _groups.size()
		while lower < upper:
			var mid := lower + ((upper - lower) >> 1)
			match at.order_against(_groups[mid].at):
				RealmCircleTime.Order.SAME: return _groups[mid]
				RealmCircleTime.Order.BEFORE: upper = mid
				RealmCircleTime.Order.AFTER: lower = mid + 1
				_: return null
		var group := ContactGroup.new()
		group.at = at
		_groups.insert(lower, group)
		return group


class CreatureImpact:
	var collision: Collision
	var damage: Quantity

class Resolution:
	var damage: Array[WorldExploration.SolidDamage] = []
	var unsettled: Array[StringName] = []
	var creature_effects: Array[EffectContact] = []
	var creature_impacts: Array[CreatureImpact] = []

const Contents = WorldExploration.ContainerContents

var _world: WorldExploration
var _catalog: WorldObjectCatalog
var _creature_mask: int
var _placed: Dictionary[StringName, Placement] = {}
var _pending: Dictionary[StringName, Reaction] = {}
var _latest: CombatInstant
var _delivery_at: CombatInstant
var _reaction_at: CombatInstant
var _wave_impulses: Array[WaveImpulse] = []
var _strike_at: CombatInstant
var _strike_contacts: Array[ContactDamage] = []
var _projectile_steps: Array[ProjectileStep] = []
var _has_movable := false


static func create(world: WorldExploration, catalog: WorldObjectCatalog,
		creature_mask: int = 0) -> WorldObjectField:
	if (world == null or catalog == null or not catalog.is_valid()
			or creature_mask < 0 or (creature_mask & WorldExploration.BLOCKER) != 0):
		return null
	var result := WorldObjectField.new()
	result._world = world
	result._catalog = catalog
	result._creature_mask = creature_mask
	return result


## The placement ID is stable within this run and realm, including after destruction.
func place(id: StringName, profile_id: StringName, center: RealmSweep.Point, reveal_cache: bool = false) -> bool:
	if id.is_empty() or _placed.has(id) or center == null:
		return false
	var profile := _catalog.lookup(profile_id)
	if profile == null or not profile.is_valid() or (reveal_cache and profile.kind != WorldObjectProfile.Kind.SEALED_CACHE):
		return false
	var members: Array[RealmSweep.Point] = []
	if profile.end_offset > 0.0:
		members = [RealmSweep.Point.new(center.x - profile.end_offset, center.y),
			RealmSweep.Point.new(center.x + profile.end_offset, center.y)]
	var geometry := _world.geometry()
	var occupied_mask := _creature_mask | LivingGuardian.BODY if reveal_cache else _creature_mask
	if occupied_mask != 0:
		var centers: Array[RealmSweep.Point] = [center]
		centers.append_array(members)
		for at: RealmSweep.Point in centers:
			var proof := geometry.certify_circle_snapshot(geometry.realm_id, at, profile.radius, occupied_mask)
			if proof == null or not proof.contacts.is_empty() or not proof.unresolved.is_empty():
				return false
	if not _world.place_route_solid(id, center, profile.radius, Quantity.from_count(profile.durability), false, members):
		return false
	var placement := Placement.new()
	placement.profile = profile.duplicate() as WorldObjectProfile
	placement.known = reveal_cache or profile.kind != WorldObjectProfile.Kind.SEALED_CACHE
	if profile.movable():
		placement.momentum = WorldMomentum.create(profile.mass, profile.resistance)
		_has_movable = true
	_placed[id] = placement
	return true


func can_place_buried_cache(id: StringName, profile_id: StringName, center: RealmSweep.Point) -> bool:
	var profile := _catalog.lookup(profile_id)
	return (not _placed.has(id) and profile != null and profile.kind == WorldObjectProfile.Kind.SEALED_CACHE
		and _world.place_route_solid(id, center, profile.radius, null, false, [], true))


func uses_geometry(geometry: RealmGeometry) -> bool:
	return _world != null and _world.geometry() == geometry


func has_movable_placements() -> bool:
	return _has_movable


func offer_projectile(step: ProjectileStep) -> bool:
	if (step == null or step.ended or step.tick <= 0 or step.start == null or step.finish == null
			or step.action == null or (step.delivery == null and (step.flight == null or step.flight_step == null))
			or not is_finite(step.radius) or step.radius < 0.0 or step.targets <= 0 or step.blockers <= 0
			or (_projectile_steps.size() > 0 and _projectile_steps[0].tick != step.tick)):
		return false
	_projectile_steps.append(step)
	return true


func has_projectile_steps() -> bool:
	return not _projectile_steps.is_empty()


func has_placements() -> bool:
	return not _placed.is_empty()


## The clue owner calls this after satisfying the authored discovery condition.
func discover(id: StringName) -> bool:
	var placement: Placement = _placed.get(id)
	if placement == null or placement.known or placement.broken_at != null:
		return false
	placement.known = true
	return true


func attack_candidates(damage_mask: int) -> Array[PlayerTargeting.Candidate]:
	var result: Array[PlayerTargeting.Candidate] = []
	var ids := _placed.keys()
	ids.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	var geometry := _world.geometry()
	for id: StringName in ids:
		var placement := _placed[id]
		if not placement.known or placement.broken_at != null:
			continue
		for slot: int in geometry.circle_slots(id):
			var candidate := PlayerTargeting.Candidate.new()
			candidate.id = id
			candidate.kind = placement.profile.target_kind()
			candidate.position = geometry.circle_center(id, slot)
			candidate.pick_radius = geometry.circle_radius(id, slot)
			candidate.known = true
			candidate.compatible = (placement.profile.damage_mask & damage_mask) != 0
			result.append(candidate)
	return result


func accepts_strike(contact: RealmGeometry.Contact, kind: CombatAction.Damage) -> bool:
	return contact != null and _object_member(contact) and can_target(contact.entity, kind)


func has_faction_targets(hostile_to_formation: bool) -> bool:
	return has_placements() or (hostile_to_formation and _world.has_formation_members())


func accepts_faction_strike(contact: RealmGeometry.Contact, kind: CombatAction.Damage, hostile: bool) -> bool:
	return accepts_strike(contact, kind) or (hostile and is_formation_contact(contact))


func can_target(id: StringName, kind: CombatAction.Damage) -> bool:
	var placement := _live(id)
	return placement != null and placement.profile.accepts(kind)


## The delivery owner calls this only after its normal activation has paid.
## Stationary samples belong to the opening instant of their contact tick.
func stage_paid_strike(action: CombatAction, contacts: Array[RealmGeometry.Contact], contact_tick: int = -1,
		hostile_to_formation: bool = false) -> bool:
	if contacts.is_empty():
		return true
	if (action == null or action.origin == null or action.components.size() != 1
			or (hostile_to_formation and action.origin.provenance != CombatOrigin.Provenance.SPAWN)):
		return false
	var at := CombatInstant.at_tick(contact_tick) if contact_tick >= 0 else action.origin.committed_at
	if (not _can_advance(at) or not action.origin.valid_for(at)
			or (_strike_at != null and at.order_against(_strike_at) != RealmCircleTime.Order.SAME)):
		return false
	var component := action.components[0]
	var amount := QuantityFormula.amplified_damage(component.base, component.categories)
	if amount == null or amount.sign_value < 0:
		return false
	if amount.sign_value == 0:
		return true
	var staged: Array[ContactDamage] = []
	for contact: RealmGeometry.Contact in contacts:
		if not accepts_faction_strike(contact, component.kind, hostile_to_formation):
			return false
		var due := CombatInstant.at_contact(at.tick, contact.proof)
		if due == null or due.order_against(at) != RealmCircleTime.Order.SAME:
			return false
		var hit := ContactDamage.new()
		hit.contact = contact.copy()
		hit.kind = component.kind
		hit.amount = amount
		hit.origin = action.origin.copy()
		hit.formation = hostile_to_formation and is_formation_contact(contact)
		staged.append(hit)
	_strike_at = at
	_strike_contacts.append_array(staged)
	return true


## The ending sweep, opening strikes and already-due reactions share one
## durability wave. Only newly triggered reactions see the changed geometry.
func settle_contact_boundary(at: CombatInstant, gathered: ContactClaims) -> Resolution:
	var due := next_reaction()
	var reacts := due != null and due.order_against(at) == RealmCircleTime.Order.SAME
	if _strike_contacts.is_empty() and (gathered == null or gathered.durability.is_empty()):
		return settle_reactions(at) if reacts else Resolution.new()
	if ((_strike_at != null and _strike_at.order_against(at) != RealmCircleTime.Order.SAME)
			or (gathered != null and gathered.at.order_against(at) != RealmCircleTime.Order.SAME)):
		return null
	var claims: Array[DamageClaim] = []
	if gathered != null:
		claims.append_array(gathered.durability)
	var prepared := _prepare_contacts(_world.geometry().realm_id, at, at.tick, _strike_contacts, [], claims)
	if prepared == null:
		return null
	var reactions: Array[StringName] = []
	if reacts and not _sample_due_reactions(at, claims, prepared, reactions):
		return null
	var result := _post_contact_group(at, claims, prepared)
	if result != null:
		if reacts:
			_commit_reactions(at, reactions)
		_strike_at = null
		_strike_contacts.clear()
	return result


## A qualified pickup consumes a physical stock once. The host owns the
## collector's liveness and any subsequent inventory or durable currency post.
func take_contents(id: StringName, actor: StringName, shape: int, reach: float) -> Contents:
	return _world.take_container_contents(id, actor, shape, reach, _creature_mask, _catalog.revision)


func reachable_contents(actor: StringName, shape: int, reach: float) -> Array[Contents]:
	return _world.reachable_container_contents(actor, shape, reach, _creature_mask, _catalog.revision)


func released_currency_positions() -> Array[RealmSweep.Point]:
	return _world.released_stock_positions(&"ordinary_currency", _catalog.revision)


## Collect the complete interval before posting its first group. The caller
## can reuse the sampled contact records and interleave other due work using
## next_due(). An unresolved comparison refuses the plan before any debit.
func plan_contact_step(start_tick: int, hits: Array[ContactDamage], collisions: Array[Collision]) -> ContactStep:
	if start_tick < 0 or start_tick >= RunAuthority.MAX_TICK:
		return null
	var step := ContactStep.new()
	step._field = self
	step._realm = _world.geometry().realm_id
	step._start_tick = start_tick
	for hit: ContactDamage in hits:
		var group := step._group_for(hit.contact) if hit != null else null
		if group == null:
			return null
		var held := ContactDamage.new()
		held.contact = hit.contact.copy()
		held.kind = hit.kind
		held.amount = hit.amount
		held.origin = hit.origin.copy() if hit.origin != null else null
		held.neutral_cause = hit.neutral_cause
		group.hits.append(held)
	for collision: Collision in collisions:
		var group := step._group_for(collision.contact) if collision != null else null
		if group == null or collision.impact == null or collision.impact.participants.has(null):
			return null
		var held := Collision.new()
		held.mover = collision.mover
		held.contact = collision.contact.copy()
		held.impact = collision.impact.receipt_copy()
		held.transferred = collision.transferred
		group.collisions.append(held)
	return step


## The fixed-step owner submits one certified group of weapon and kinetic
## contacts per logical instant. Targeting alone supplies no durability damage.
func settle_contacts(realm: StringName, at: CombatInstant, start_tick: int, hits: Array[ContactDamage],
		collisions: Array[Collision] = []) -> Resolution:
	var claims: Array[DamageClaim] = []
	var prepared := _prepare_contacts(realm, at, start_tick, hits, collisions, claims)
	return _post_contact_group(at, claims, prepared) if prepared != null else null


func _prepare_contacts(realm: StringName, at: CombatInstant, start_tick: int, hits: Array[ContactDamage],
		collisions: Array[Collision], claims: Array[DamageClaim]) -> Resolution:
	if (realm != _world.geometry().realm_id or not _can_advance(at)
			or (_delivery_at != null and _delivery_at.order_against(at) != RealmCircleTime.Order.BEFORE)
			or (_reaction_at != null and _reaction_at.order_against(at) == RealmCircleTime.Order.SAME)):
		return null
	var seen: Dictionary[String, bool] = {}
	var deliveries: Dictionary[String, ContactDamage] = {}
	var result := Resolution.new()
	for hit: ContactDamage in hits:
		if (hit == null or hit.contact == null or hit.contact.entity.is_empty() or hit.contact.shape < 0
				or hit.kind not in CombatAction.Damage.values() or hit.amount == null or hit.amount.sign_value <= 0
				or not _valid_cause(hit.origin, hit.neutral_cause, at)):
			return null
		var contact_time := CombatInstant.at_contact(start_tick, hit.contact.proof)
		if contact_time == null or contact_time.order_against(at) != RealmCircleTime.Order.SAME:
			return null
		var formation := (hit.formation and hit.origin != null
			and hit.origin.provenance == CombatOrigin.Provenance.SPAWN and is_formation_contact(hit.contact))
		if not formation and not _object_member(hit.contact):
			continue
		var claim := _damage(hit.contact.entity, hit.kind, hit.amount, hit.origin, hit.neutral_cause)
		claim.formation = formation
		var cause := hit.origin.occurrence_key() if hit.origin != null else "neutral/%s" % hit.neutral_cause
		claim.delivery_key = "%s/%d" % [cause, claim.kind]
		var key := "%d:%s/%s" % [claim.target.length(), claim.target, claim.delivery_key]
		var member := "hit/%s/%d" % [key, hit.contact.shape]
		if seen.has(member):
			return null
		seen[member] = true
		var prior: ContactDamage = deliveries.get(key)
		if prior != null:
			if prior.amount.compare(hit.amount) != 0:
				return null
			continue
		deliveries[key] = hit
		claims.append(claim)
	var self_impacts: Dictionary[StringName, Collision] = {}
	var target_impacts: Dictionary[String, Collision] = {}
	for collision: Collision in collisions:
		if not _gather_collision(collision, at, start_tick, seen, self_impacts, target_impacts):
			return null
	var impact_ids := target_impacts.keys()
	impact_ids.sort()
	for id: String in impact_ids:
		var collision := target_impacts[id]
		var amount := _impact_damage(collision.impact.strength)
		var formation := is_formation_contact(collision.contact)
		if formation or _object_member(collision.contact):
			var claim := _kinetic_debit(collision.contact.entity, collision, amount)
			claim.formation = formation
			claims.append(claim)
			continue
		var posted := CreatureImpact.new()
		posted.collision = collision
		posted.damage = Quantity.from_count(amount)
		result.creature_impacts.append(posted)
	for collision: Collision in self_impacts.values():
		var profile := _placed[collision.mover].profile
		var amount := _impact_damage(collision.impact.strength)
		if profile.break_impact > 0.0 and collision.impact.strength >= profile.break_impact:
			amount = profile.durability
		if amount > 0:
			claims.append(_kinetic_debit(collision.mover, collision, amount))
	return result


func _post_contact_group(at: CombatInstant, claims: Array[DamageClaim], result: Resolution) -> Resolution:
	if not _orderable(claims):
		return null
	_delivery_at = at
	_latest = at
	_post(at, claims, result)
	return result


func apply_impulse(id: StringName, force: RealmSweep.Point, at: CombatInstant,
		origin: CombatOrigin, neutral_cause: StringName = &"") -> bool:
	var placement := _live(id)
	if (placement == null or placement.momentum == null or not _can_advance(at)
			or not _valid_cause(origin, neutral_cause, at)
			or not placement.momentum.apply_impulse(force, origin, neutral_cause)):
		return false
	_latest = at
	return true


## All seats sample the same settled footprints. Only the first exposed
## member of each movable placement consumes this activation's contact.
func sample_wave(center: RealmSweep.Point, contacts: RealmGeometry.SweepCandidates, tick: int,
		distance: float, origin: CombatOrigin, reached: Dictionary[StringName, bool], inward: bool = false) -> bool:
	var geometry := _world.geometry()
	if (center == null or origin == null or not is_finite(distance) or distance <= 0.0 or contacts == null
			or contacts.revision != geometry.revision or not contacts.unresolved.is_empty()):
		return false
	for contact: RealmGeometry.Contact in contacts.contacts:
		var placement := _live(contact.entity)
		if placement == null or placement.momentum == null or reached.has(contact.entity):
			continue
		var member := geometry.circle_center(contact.entity, contact.shape)
		var sight := geometry.certify_frozen_path(geometry.realm_id, center, member, 0.0,
			WorldExploration.BLOCKER, contact.entity)
		if sight == null or not sight.unresolved.is_empty():
			return false
		if not sight.contacts.is_empty():
			continue
		var at := CombatInstant.at_contact(tick, contact.proof)
		if at == null or not origin.valid_for(at):
			return false
		var dx := member.x - center.x
		var dy := member.y - center.y
		var length := sqrt(dx * dx + dy * dy)
		if length == 0.0:
			continue
		# In free motion this phase cannot pull a member past the center.
		# Its mass and resistance still govern the actual displacement.
		var travel := minf(distance, length * placement.profile.mass) if inward else distance
		var speed := travel * (1.0 - TICK_RETENTION) / SECONDS_PER_TICK
		if inward:
			speed = -speed
		var pulse := WaveImpulse.new()
		pulse.object = contact.entity
		pulse.at = at
		pulse.force = RealmSweep.Point.new(speed * dx / length, speed * dy / length)
		pulse.origin = origin
		_wave_impulses.append(pulse)
		reached[contact.entity] = true
	return true


func has_wave_impulses() -> bool:
	return not _wave_impulses.is_empty()


func next_wave_impulse() -> CombatInstant:
	var first: CombatInstant
	for pulse: WaveImpulse in _wave_impulses:
		var order := pulse.at.order_against(first if first != null else pulse.at)
		if order == RealmCircleTime.Order.UNRESOLVED:
			return null
		if first == null or order == RealmCircleTime.Order.BEFORE:
			first = pulse.at
	return first.after_ticks(0) if first != null else null


func settle_wave_impulses(through: CombatInstant) -> bool:
	if _wave_impulses.is_empty():
		return true
	_wave_impulses.sort_custom(func(a: WaveImpulse, b: WaveImpulse) -> bool:
		var order := a.at.order_against(b.at)
		if order == RealmCircleTime.Order.SAME:
			return a.origin.canonical_before(b.origin) if a.object == b.object else String(a.object) < String(b.object)
		return order == RealmCircleTime.Order.BEFORE)
	# An incomparable pair cannot be ordered by the sort predicate.
	for index: int in range(1, _wave_impulses.size()):
		if _wave_impulses[index - 1].at.order_against(_wave_impulses[index].at) not in [
				RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]:
			return false
	var posted := 0
	for pulse: WaveImpulse in _wave_impulses:
		match pulse.at.order_against(through):
			RealmCircleTime.Order.AFTER: break
			RealmCircleTime.Order.UNRESOLVED: return false
		if _live(pulse.object) != null and not apply_impulse(pulse.object, pulse.force, pulse.at, pulse.origin):
			return false
		posted += 1
	if posted > 0:
		_wave_impulses = _wave_impulses.slice(posted)
	return true


## Propose the first physical contact over an interval of linear motion.
## All movers read the same start poses. The detached targets must all be
## staged before sweeping any mover. Navigation and response own publication.
func plan_motion_interval(tick: int, first: float, last: float, step: LiveMotion = null,
		creature_contact: Callable = Callable(), kernel: CombatKernel = null) -> MotionInterval:
	if not (0.0 <= first and first < last and last <= 1.0):
		return null
	var start := CombatInstant.at_contact(tick, RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, first, first))
	if not _can_advance(start):
		return null
	var geometry := _world.geometry()
	var result := MotionInterval.new()
	result.geometry_revision = geometry.revision
	result._field = self
	result._tick = tick
	result._first = first
	result._last = last
	result._creature_contact = creature_contact
	var movers: Dictionary[StringName, RealmSweep.Point] = {}
	var seconds := SECONDS_PER_TICK * (last - first)
	var ids := _placed.keys()
	ids.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	for id: StringName in ids:
		var placement := _live(id)
		if placement == null or placement.momentum == null or tick <= placement.last_motion_tick:
			continue
		var velocity := placement.momentum.velocity()
		if velocity == null:
			return null
		result._versions[id] = [placement.momentum, placement.momentum.revision]
		if ((step == null or step.halted.get(id, -1) != placement.momentum.revision)
				and (velocity.x != 0.0 or velocity.y != 0.0)):
			movers[id] = RealmSweep.Point.new(velocity.x * seconds, velocity.y * seconds)
			result._movers.append(id)
	if movers.is_empty():
		return result if _plan_projectiles(result, geometry, kernel) else null
	var draft := geometry.fork()
	result._paths = draft
	for id: StringName in movers:
		var offset := movers[id]
		var slots := geometry.circle_slots(id)
		if slots.is_empty():
			return null
		for slot: int in slots:
			var center := geometry.circle_center(id, slot)
			var finish := RealmSweep.Point.new(center.x + offset.x, center.y + offset.y)
			if not draft.stage_circle_motion(id, slot, finish):
				return null
	for id: StringName in movers:
		var paths := _motion_contacts(result, draft, id)
		if paths == null or not paths.unresolved.is_empty():
			return null
		for contact: RealmGeometry.Contact in paths.contacts:
			contact.proof = contact.proof.in_tick_interval(first, last)
			if contact.proof == null:
				return null
			contact.time = contact.proof.earliest
			if not result.append_contact(id, contact, CombatInstant.at_contact(tick, contact.proof)):
				return null
	if step != null:
		_limit_live_routes(result)
	return result if _plan_projectiles(result, draft, kernel) else null


## Reuse the staged blocker paths used by physical contacts. Any earlier
## event discards this proposal and the next suffix samples the new shapes.
func _plan_projectiles(plan: MotionInterval, geometry: RealmGeometry, kernel: CombatKernel, opening: bool = false) -> bool:
	for step: ProjectileStep in _projectile_steps:
		if step.ended:
			continue
		if step.tick != plan._tick or kernel == null:
			return false
		var start := _projectile_point(step, plan._first)
		var finish := start if opening else _projectile_point(step, plan._last)
		var path := (step.flight.plan_interval(step.flight_step, geometry, start, finish,
			step.radius, step.targets, step.blockers, _projectile_blocker_priority) if step.flight != null else
			step.delivery.plan_sweep(geometry, start, finish, step.radius, step.targets, step.blockers,
				false, _projectile_blocker_priority))
		if path == null:
			return false
		var obstruction := path.blocker
		var stop := path.finish
		var caught := false
		if step.flight != null and step.flight_step.phase == CombatReturningFlight.Phase.RETURNING:
			var catch_radius := step.flight_step.catch_radius
			var anchor := step.flight_step.return_anchor
			if catch_radius > 0.0:
				var proof := RealmCircleTime.new().measure(start, finish, step.radius, anchor, anchor, catch_radius)
				if proof == null or proof.outcome == RealmCircleTime.Result.UNRESOLVED:
					return false
				if proof.outcome == RealmCircleTime.Result.HIT:
					var order := proof.order_against(obstruction.proof) if obstruction != null else RealmCircleTime.Order.BEFORE
					if order == RealmCircleTime.Order.UNRESOLVED:
						return false
					if order == RealmCircleTime.Order.BEFORE:
						obstruction = RealmGeometry.Contact.new()
						obstruction.proof = proof
						stop = RealmSweep.Point.new(lerpf(start.x, finish.x, proof.earliest),
							lerpf(start.y, finish.y, proof.earliest))
						caught = true
		for candidate: RealmGeometry.Contact in path.contacts:
			if caught:
				var order := candidate.proof.order_against(obstruction.proof)
				if order == RealmCircleTime.Order.UNRESOLVED:
					return false
				if order != RealmCircleTime.Order.BEFORE:
					continue
			var actor := kernel.actor_snapshot(candidate.entity)
			if (actor == null or actor.realm != geometry.realm_id or not actor.is_alive()
					or step.reached.get(candidate.entity, 0) == actor.life
					or (step.flight == null and actor.prevents_hit)):
				continue
			var added_coverage := false
			if (step.action.outer_edge and (candidate.category & step.hostiles) != 0
					and (step.flight == null or step.flight_step.phase == CombatReturningFlight.Phase.OUTWARD)):
				match CombatDelivery.travel_range_order(candidate.proof,
						step.reference_remaining, step.advance_distance, plan._first, plan._last):
					RealmCircleTime.Order.UNRESOLVED: return false
					RealmCircleTime.Order.AFTER: added_coverage = true
			if not _queue_projectile_contact(plan, step, candidate, actor.life, null, false, added_coverage):
				return false
			if step.flight == null:
				obstruction = null
				break
		if obstruction != null and not _queue_projectile_contact(plan, step, obstruction, 0, stop, caught):
			return false
	return true


func _queue_projectile_contact(plan: MotionInterval, step: ProjectileStep, contact: RealmGeometry.Contact,
		life: int, stop: RealmSweep.Point, caught: bool, added_coverage: bool = false) -> bool:
	contact.proof = contact.proof.in_tick_interval(plan._first, plan._last)
	var due := CombatInstant.at_contact(plan._tick, contact.proof)
	if due == null or due.order_against(due) != RealmCircleTime.Order.SAME:
		return false
	contact.time = contact.proof.earliest
	var order := due.order_against(plan.projectile_due) if plan.projectile_due != null else RealmCircleTime.Order.BEFORE
	if order == RealmCircleTime.Order.UNRESOLVED:
		return false
	if order == RealmCircleTime.Order.AFTER:
		return true
	if order == RealmCircleTime.Order.BEFORE:
		plan.projectile_due = due
		plan.projectiles.clear()
	var hit := ProjectileContact.new()
	hit.step = step
	hit.contact = contact
	hit.life = life
	hit.stop = stop
	hit.caught = caught
	hit.added_coverage = added_coverage
	plan.projectiles.append(hit)
	return true


## Opening contacts join the current combat group before travel continues.
func gather_opening_projectiles(at: CombatInstant, kernel: CombatKernel, group: ContactClaims) -> bool:
	var plan := MotionInterval.new()
	plan._field = self
	plan._tick = at.tick
	plan._last = 1.0
	return (_plan_projectiles(plan, _world.geometry(), kernel, true)
		and (plan.projectile_due == null or settle_projectile_contacts(plan, at, group)))


func _projectile_blocker_priority(contact: RealmGeometry.Contact) -> int:
	return int(accepts_strike(contact, CombatAction.Damage.PHYSICAL))


static func _projectile_point(step: ProjectileStep, fraction: float) -> RealmSweep.Point:
	return RealmSweep.Point.new(lerpf(step.start.x, step.finish.x, fraction),
		lerpf(step.start.y, step.finish.y, fraction))


func settle_projectile_contacts(plan: MotionInterval, due: CombatInstant, group: ContactClaims) -> bool:
	if (plan._field != self or plan.projectile_due == null or plan.projectile_due.order_against(due) != RealmCircleTime.Order.SAME
			or group.at.order_against(due) != RealmCircleTime.Order.SAME):
		return false
	var hits: Array[ContactDamage] = []
	for arrival: ProjectileContact in plan.projectiles:
		var step := arrival.step
		var contact := arrival.contact
		if step.ended or not _projectile_steps.has(step):
			return false
		if arrival.life > 0:
			if step.flight != null:
				if step.reached.get(contact.entity, 0) == arrival.life:
					continue
				var result := step.flight.admit_interval(step.flight_step, plan._tick, contact, arrival.life,
					(contact.category & step.hostiles) != 0, arrival.added_coverage)
				if result not in [CombatDelivery.Result.ADMITTED, CombatDelivery.Result.CADENCE]:
					return false
				step.reached[contact.entity] = arrival.life
				continue
			var position := _projectile_point(step, contact.time)
			if step.delivery.admit(plan._tick, contact, arrival.life, (contact.category & step.hostiles) != 0,
					0, position, null, CombatAction.Stage.PRIMARY, arrival.added_coverage) != CombatDelivery.Result.ADMITTED:
				return false
		elif (not arrival.caught and not WeaponEchoStrike.is_copy(step.action)
				and accepts_strike(contact, CombatAction.Damage.PHYSICAL)):
			var component := step.action.components[0]
			var amount := QuantityFormula.amplified_damage(component.base, component.categories)
			if amount == null or amount.sign_value < 0:
				return false
			if amount.sign_value > 0:
				var hit := ContactDamage.new()
				hit.contact = contact
				hit.kind = component.kind
				hit.amount = amount
				hit.origin = step.action.origin.copy()
				if step.flight != null:
					hit.origin.delivery_part = int(step.flight_step.phase)
				hits.append(hit)
		if step.flight != null:
			if not step.flight.settle_interval(step.flight_step, arrival.stop, not arrival.caught, arrival.caught):
				return false
		elif not step.delivery.finish():
			return false
		step.ended = true
	return hits.is_empty() or _prepare_contacts(_world.geometry().realm_id, due, plan._tick, hits, [], group.durability) != null


func finish_projectile_interval(tick: int) -> bool:
	for step: ProjectileStep in _projectile_steps:
		if step.tick != tick:
			return false
		if step.ended:
			continue
		if step.flight != null:
			if not step.flight.settle_interval(step.flight_step, step.finish, false, false):
				return false
		elif step.exhausts:
			if not step.delivery.finish():
				return false
			step.ended = true
	_projectile_steps.clear()
	return true


func _motion_contacts(plan: MotionInterval, geometry: RealmGeometry, id: StringName) -> RealmGeometry.SweepCandidates:
	var paths := geometry.certify_staged_body(id, WorldExploration.BLOCKER | _creature_mask)
	if paths != null and plan._creature_contact.is_valid():
		var compatible := func(contact: RealmGeometry.Contact) -> bool:
			return (contact.category & _creature_mask) == 0 or plan._creature_contact.call(contact.entity)
		paths.contacts.assign(paths.contacts.filter(compatible))
		paths.unresolved.assign(paths.unresolved.filter(compatible))
	return paths


## A protected route can stop motion before the first geometric collision.
## Keep a stable maximal cohort that can continue beyond that boundary.
func _limit_live_routes(plan: MotionInterval) -> void:
	var limit := plan._last
	if plan.due != null and plan.due.tick == plan._tick:
		limit = plan.due.proof_snapshot().earliest
	if limit <= plan._first or _route_accepts_prefix(plan, limit, plan._movers):
		return
	var safe := plan._first
	var blocked := limit
	for attempt: int in 24:
		var split := (safe + blocked) * 0.5
		if split == safe or split == blocked:
			break
		if _route_accepts_prefix(plan, split, plan._movers):
			safe = split
		else:
			blocked = split
	var continuing: Array[StringName] = []
	for id: StringName in plan._movers:
		continuing.append(id)
		if not _route_accepts_prefix(plan, blocked, continuing):
			continuing.pop_back()
			plan._route_stops.append(id)
	plan.due = _motion_instant(plan._tick, safe)
	plan.contacts.clear()


func _route_accepts_prefix(plan: MotionInterval, through: float, movers: Array[StringName]) -> bool:
	var paths := _motion_prefix(plan, through)
	return paths != null and _world.prepare_solid_prefix(plan.geometry_revision, paths, movers) != null


## Commit a common contact-free prefix. The selected event must be settled
## separately, using the exact cohort retained by the interval.
func commit_motion_prefix(plan: MotionInterval, through: float) -> bool:
	if (plan == null or plan._field != self or not (plan._first < through and through <= plan._last)
			or _world.geometry().revision != plan.geometry_revision):
		return false
	var start := CombatInstant.at_contact(plan._tick,
		RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, plan._first, plan._first))
	var at := CombatInstant.at_contact(plan._tick,
		RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, through, through))
	if (not _can_advance(start) or not _can_advance(at)
			or (plan.due != null and at.order_against(plan.due) != RealmCircleTime.Order.BEFORE)):
		return false
	if not _current_motion(plan):
		return false
	if not plan._movers.is_empty():
		var prefix := plan._paths.motion_prefix((through - plan._first) / (plan._last - plan._first))
		if prefix == null:
			return false
		for id: StringName in plan._movers:
			var proof := _motion_contacts(plan, prefix, id)
			if proof == null or not proof.contacts.is_empty() or not proof.unresolved.is_empty():
				return false
		if not _world.publish_solid_prefix(plan.geometry_revision, prefix, plan._movers):
			return false
	_latest = at
	return true


func _current_motion(plan: MotionInterval) -> bool:
	if plan == null or plan._field != self or _world.geometry().revision != plan.geometry_revision:
		return false
	for id: StringName in plan._versions:
		var body := _live(id)
		var stamp: Array = plan._versions[id]
		if body == null or body.momentum != stamp[0] or body.momentum.revision != stamp[1]:
			return false
	return true


## Advance the retained paths to the selected event. At physical contact the
## exact occurrence survives a conservative retreat of the stored coordinates.
func settle_motion_boundary(plan: MotionInterval, through: float, due: CombatInstant,
		contact_due: bool, step: LiveMotion, creatures: Dictionary[StringName, WorldMomentum] = {},
		gathered: ContactClaims = null) -> Resolution:
	if (not _current_motion(plan) or not _can_advance(due) or through < plan._first or through > plan._last
			or (contact_due and plan.due.order_against(due) != RealmCircleTime.Order.SAME)):
		return null
	var result := Resolution.new()
	if plan._movers.is_empty():
		return result
	var lower := plan._first
	var upper := through
	var scratch := PackedByteArray()
	scratch.resize(8)
	if contact_due and upper > lower:
		var endpoint := _motion_instant(plan._tick, upper)
		if endpoint.order_against(due) == RealmCircleTime.Order.SAME:
			upper = maxf(lower, RealmBounds.adjacent(upper, false, scratch))
	var path := _motion_prefix(plan, upper)
	var at_limit := _world.prepare_solid_prefix(plan.geometry_revision, path, plan._movers) if path != null else null
	var prepared := at_limit if _contact_free(plan, path) else null
	if prepared == null and upper > lower:
		for attempt: int in 55:
			var fraction := (lower + upper) * 0.5
			if fraction == lower or fraction == upper:
				break
			var draft := _motion_prefix(plan, fraction)
			var accepted := _world.prepare_solid_prefix(plan.geometry_revision, draft, plan._movers) if draft != null else null
			if accepted != null and _contact_free(plan, draft):
				prepared = accepted
				lower = fraction
			else:
				upper = fraction
	for id: StringName in plan._movers:
		var body := _live(id)
		var near := _world.solid_contact_neighborhood(id, WorldObjectMotion.CONTACT_GAP, _creature_mask)
		if near == null:
			return null
		body.momentum.refresh_contacts(near)
		if through > plan._first:
			step.movers[id] = true
	if prepared != null and not _world.commit_solid_prefix(plan.geometry_revision, prepared):
		return null
	if contact_due and not plan._route_stops.is_empty():
		for id: StringName in plan._route_stops:
			step.halted[id] = _live(id).momentum.revision
		return result
	if not contact_due:
		# A rounded endpoint can be farther than the certified safe prefix.
		# The next proposal reads the committed poses at the event boundary.
		return result
	return _settle_motion_contacts(plan, due, step, creatures, gathered)


static func _motion_instant(tick: int, fraction: float) -> CombatInstant:
	return CombatInstant.at_contact(tick, RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, fraction, fraction))


func _motion_prefix(plan: MotionInterval, through: float) -> RealmGeometry:
	return plan._paths.motion_prefix((through - plan._first) / (plan._last - plan._first))


func _contact_free(plan: MotionInterval, prefix: RealmGeometry) -> bool:
	if prefix == null:
		return false
	for id: StringName in plan._movers:
		var proof := _motion_contacts(plan, prefix, id)
		if proof == null or not proof.contacts.is_empty() or not proof.unresolved.is_empty():
			return false
	return true


func _settle_motion_contacts(plan: MotionInterval, due: CombatInstant, step: LiveMotion,
		creatures: Dictionary[StringName, WorldMomentum], gathered: ContactClaims) -> Resolution:
	var neighbors: Dictionary[StringName, Dictionary] = {}
	var groups: Dictionary[String, WorldExploration.SolidContacts] = {}
	var movers: Dictionary[String, StringName] = {}
	var geometry := _world.geometry()
	for member: MotionContact in plan.contacts:
		var mover := member.mover
		var contact := member.contact
		neighbors.get_or_add(mover, {})[contact.entity] = true
		neighbors.get_or_add(contact.entity, {})[mover] = true
		# A pair of moving solids has two directed proofs. Its stable
		# orientation owns the impulse and shared damage debit.
		if contact.entity in plan._movers and String(contact.entity) < String(mover):
			continue
		var key := "%d:%s/%s" % [mover.length(), mover, RealmSpatialIndex.shape_key(contact.entity, contact.shape)]
		var group: WorldExploration.SolidContacts = groups.get(key)
		if group == null:
			group = WorldExploration.SolidContacts.new()
			groups[key] = group
			movers[key] = mover
		group.hits[contact.mover_shape] = contact
		group.normals[contact.mover_shape] = geometry.blocker_direction(
			contact.entity, contact.shape, geometry.circle_center(mover, contact.mover_shape))
	var collisions: Array[Collision] = []
	var transfers: Dictionary[StringName, Collision] = {}
	if due.order_against(_motion_instant(plan._tick, plan._first)) == RealmCircleTime.Order.AFTER:
		for key: String in groups:
			var group := groups[key]
			var mover := movers[key]
			var first: RealmGeometry.Contact = group.hits.values()[0]
			var receiver := _live(first.entity)
			var receiver_body: WorldMomentum = receiver.momentum if receiver != null else creatures.get(first.entity)
			var impact := _live(mover).momentum.contact_members(first.entity, first.shape, group.normals,
				WorldObjectMotion.MINIMUM_APPROACH, receiver_body)
			if impact == null:
				continue
			var collision := Collision.new()
			collision.mover = mover
			collision.contact = group.hits[impact.mover_shape]
			collision.impact = impact
			collisions.append(collision)
			if neighbors[mover].size() != 1 or neighbors[first.entity].size() != 1 or receiver_body == null:
				continue
			var prior: Collision = transfers.get(mover)
			if prior == null or WorldMomentum.prefers_impact(impact, first.shape, prior.impact, prior.contact.shape):
				transfers[mover] = collision
	var released: Dictionary[StringName, bool] = {}
	for mover: StringName in transfers:
		var selected := transfers[mover]
		if creatures.has(selected.contact.entity):
			selected.creature_transfer = true
			continue
		selected.transferred = _live(mover).momentum.transfer(selected.impact, mover,
			selected.contact.mover_shape, WorldObjectMotion.RESTITUTION)
		if selected.transferred:
			released[mover] = true
			released[selected.contact.entity] = true
	for id: StringName in neighbors:
		if id in plan._movers and not released.has(id):
			step.halted[id] = _live(id).momentum.revision
	if collisions.is_empty():
		return Resolution.new()
	if gathered != null:
		return _prepare_contacts(geometry.realm_id, due, plan._tick, [], collisions, gathered.durability)
	return settle_contacts(geometry.realm_id, due, plan._tick, [], collisions)


## Send the resisted share through the combat owner's checked displacement.
## The world calls this only for an eligible creature, after cause selection.
static func transfer_to_creature(packet: CreatureImpact) -> RealmSweep.Point:
	var collision := packet.collision
	var impact := collision.impact
	if not collision.creature_transfer or collision.transferred:
		return null
	collision.transferred = impact._mover.transfer(impact, collision.mover, collision.contact.mover_shape,
		WorldObjectMotion.RESTITUTION)
	if not collision.transferred:
		return null
	var velocity := impact._receiver.velocity()
	return RealmSweep.Point.new(velocity.x * SECONDS_PER_TICK, velocity.y * SECONDS_PER_TICK)


func finish_live_motion(tick: int, step: LiveMotion) -> void:
	for id: StringName in step.movers:
		var body := _live(id)
		if body != null:
			body.last_motion_tick = tick
			body.momentum.attenuate(TICK_RETENTION)


## The step owner can inspect the proposed contacts before resolving earlier work.
## Resample from the current geometry and momentum after a causal change.
## Contact times refer to the whole tick even when the preview covers only a suffix.
func preview_movable(id: StringName, tick: int, first: float = 0.0, last: float = 1.0) -> WorldExploration.SolidMotion:
	if not (0.0 <= first and first < last and last <= 1.0):
		return null
	var start := CombatInstant.at_contact(tick, RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, first, first))
	if start == null:
		return null
	var placement := _movable_for_step(id, tick, start)
	if placement == null:
		return null
	var seconds := SECONDS_PER_TICK * (last - first)
	var preview := _world.preview_route_solid_push(id, placement.momentum, seconds, _creature_mask)
	if preview != null and (first != 0.0 or last != 1.0):
		for contact: RealmGeometry.Contact in preview.motion.stopped_by:
			var proof := contact.proof.in_tick_interval(first, last)
			if proof == null:
				return null
			contact.proof = proof
			contact.time = proof.earliest
	return preview


## Advance one fixed interval from settled actor poses. The step owner
## groups these collisions by their certified instants before posting damage.
func advance_movable(id: StringName, tick: int,
		actors: Dictionary[StringName, WorldMomentum] = {}) -> Movement:
	var placement := _movable_for_step(id, tick)
	if placement == null:
		return null
	var bodies: Dictionary[StringName, WorldMomentum] = actors.duplicate()
	for other: StringName in _placed:
		var target := _live(other)
		if target != null and target.momentum != null:
			bodies[other] = target.momentum
	var route := WorldObjectMotion.advance(_world, id, placement.momentum, SECONDS_PER_TICK,
		_creature_mask, bodies)
	if route == null:
		return null
	placement.last_motion_tick = tick
	placement.momentum.attenuate(TICK_RETENTION)
	var result := Movement.new()
	result.route = route
	for entry: WorldExploration.SolidImpact in route.impacts:
		var collision := Collision.new()
		collision.mover = id
		collision.contact = entry.contact
		collision.impact = entry.impact
		collision.transferred = entry.transferred
		result.collisions.append(collision)
	return result


func _movable_for_step(id: StringName, tick: int, start: CombatInstant = null) -> Placement:
	if tick < 0 or tick >= RunAuthority.MAX_TICK:
		return null
	var placement := _live(id)
	var boundary := CombatInstant.at_tick(tick) if start == null else start
	if (placement == null or placement.momentum == null or tick <= placement.last_motion_tick
			or not _can_advance(boundary) or not _can_advance(CombatInstant.at_tick(tick + 1))):
		return null
	return placement


func _gather_collision(collision: Collision, at: CombatInstant, start_tick: int,
		seen: Dictionary[String, bool], self_impacts: Dictionary[StringName, Collision],
		target_impacts: Dictionary[String, Collision]) -> bool:
	if (collision == null or collision.contact == null or collision.impact == null or collision.mover.is_empty()
			or collision.contact.entity.is_empty() or collision.contact.entity == collision.mover
			or collision.contact.shape < 0 or not is_finite(collision.impact.strength)
			or collision.impact.strength <= 0.0 or not is_finite(collision.impact.approach_speed)
			or collision.impact.approach_speed < WorldObjectMotion.MINIMUM_APPROACH
			or not _valid_cause(collision.impact.primary, collision.impact.neutral_cause, at)):
		return false
	var proof := collision.contact.proof
	var time := CombatInstant.at_contact(start_tick, proof)
	if time == null or proof.latest == 0.0 or time.order_against(at) != RealmCircleTime.Order.SAME:
		return false
	var mover := _live(collision.mover)
	var mover_category := _world.geometry().circle_category(collision.mover, 0)
	if (mover == null and (mover_category & _creature_mask) == 0) or (mover != null and mover.momentum == null):
		return false
	var target := collision.contact
	var key := "impact/%d:%s/%d:%s/%d" % [collision.mover.length(), collision.mover, target.entity.length(),
		target.entity, target.shape]
	if seen.has(key):
		return false
	seen[key] = true
	if mover != null:
		var previous: Collision = self_impacts.get(collision.mover)
		if (previous == null or collision.impact.strength > previous.impact.strength
				or (collision.impact.strength == previous.impact.strength
					and String(target.entity) < String(previous.contact.entity))):
			self_impacts[collision.mover] = collision
	if ((mover != null and is_formation_contact(target))
			or (_object_member(target) and _impact_damage(collision.impact.strength) > 0)
			or ((target.category & _creature_mask) != 0
				and (_impact_damage(collision.impact.strength) > 0 or collision.creature_transfer))):
		# This group has already proved one common contact instant. Debit
		# the body once at its strongest contact, using the slot for a tie.
		var pair := "%d:%s/%s" % [collision.mover.length(), collision.mover, target.entity]
		var strongest: Collision = target_impacts.get(pair)
		if (strongest == null or WorldMomentum.prefers_impact(collision.impact, target.shape,
				strongest.impact, strongest.contact.shape)):
			target_impacts[pair] = collision
	return true


static func _impact_damage(strength: float) -> int:
	return floori(minf(strength / ENERGY_PER_DAMAGE, float(MAX_IMPACT_DAMAGE)))


static func _kinetic_debit(target: StringName, collision: Collision, amount: int) -> DamageClaim:
	var claim := _damage(target, CombatAction.Damage.PHYSICAL, Quantity.from_count(amount),
		collision.impact.primary, collision.impact.neutral_cause)
	claim.reaction_source = StringName("kinetic/%s" % collision.mover)
	return claim


func pending_count() -> int:
	return _pending.size()


func next_reaction() -> CombatInstant:
	var first: CombatInstant
	for event: Reaction in _pending.values():
		if first == null or event.due.order_against(first) == RealmCircleTime.Order.BEFORE:
			first = event.due
	for event: Reaction in _pending.values():
		if event.due.order_against(first) == RealmCircleTime.Order.UNRESOLVED:
			return null
	return first


func warnings() -> Array[Reaction]:
	var result: Array[Reaction] = []
	var ids := _pending.keys()
	ids.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	for id: StringName in ids:
		var event := _pending[id]
		if event.began.order_against(event.due) == RealmCircleTime.Order.BEFORE:
			result.append(_copy_reaction(event))
	return result


## Sample the current realm at the exact due instant. Simultaneously due
## effects share pre-wave geometry. A genuine chain adds another finite wave.
func settle_reactions(at: CombatInstant) -> Resolution:
	var due := next_reaction()
	if (due == null or at == null or due.order_against(at) != RealmCircleTime.Order.SAME
			or not _can_advance(at)):
		return null
	var claims: Array[DamageClaim] = []
	var settled: Array[StringName] = []
	var result := Resolution.new()
	if not _sample_due_reactions(at, claims, result, settled) or not _orderable(claims):
		return null
	_commit_reactions(at, settled)
	_post(at, claims, result)
	return result


func _sample_due_reactions(at: CombatInstant, claims: Array[DamageClaim], result: Resolution,
		settled: Array[StringName]) -> bool:
	var ids := _pending.keys()
	ids.sort()
	for id: StringName in ids:
		var event := _pending[id]
		if event.due.order_against(at) != RealmCircleTime.Order.SAME:
			continue
		if not _sample_reaction(event, claims, result):
			return false
		settled.append(id)
	return true


func _commit_reactions(at: CombatInstant, settled: Array[StringName]) -> void:
	for id: StringName in settled:
		_pending.erase(id)
	_reaction_at = at
	_latest = at


func _sample_reaction(event: Reaction, claims: Array[DamageClaim], result: Resolution) -> bool:
	var geometry := _world.geometry()
	var mask := WorldExploration.BLOCKER | _creature_mask
	var proof := geometry.certify_circle_snapshot(geometry.realm_id, event.center, event.radius, mask)
	if proof == null or not proof.unresolved.is_empty():
		return false
	proof.contacts.sort_custom(RealmGeometry._compare_shape_ids)
	var reached: Dictionary[StringName, bool] = {}
	for contact: RealmGeometry.Contact in proof.contacts:
		if reached.has(contact.entity):
			continue
		var damageable := _object_member(contact)
		var creature := (contact.category & _creature_mask) != 0
		if not damageable and not creature:
			continue
		var position := geometry.circle_center(contact.entity, contact.shape)
		var sight := geometry.certify_frozen_path(geometry.realm_id, event.center, position,
			0.0, WorldExploration.BLOCKER, contact.entity)
		if sight == null or not sight.unresolved.is_empty():
			return false
		if not sight.contacts.is_empty():
			continue
		reached[contact.entity] = true
		if damageable and event.amount.sign_value > 0:
			var claim := _damage(contact.entity, event.kind, event.amount, event.origin, event.neutral_cause)
			claim.reaction_source = event.object
			claims.append(claim)
		elif creature:
			var effect := EffectContact.new()
			effect.reaction = _copy_reaction(event)
			effect.contact = contact
			var dx := position.x - event.center.x
			var dy := position.y - event.center.y
			var length := sqrt(dx * dx + dy * dy)
			effect.impulse = RealmSweep.Point.new(dx * event.force / length, dy * event.force / length) if length > 0.0 else RealmSweep.Point.new(0.0, 0.0)
			result.creature_effects.append(effect)
	return true


func _post(at: CombatInstant, claims: Array[DamageClaim], result: Resolution) -> void:
	claims.sort_custom(_claim_before)
	for claim: DamageClaim in claims:
		if claim.formation:
			_post_formation_impact(at, claim, result)
			continue
		var placement := _live(claim.target)
		if (placement == null or not placement.profile.accepts(claim.kind)
				or placement.debits.has(claim.delivery_key)):
			continue
		var center := _world.geometry().circle_center(claim.target, 0)
		var profile := placement.profile
		var due := at.after_ticks(profile.warning_ticks)
		if center == null or due == null:
			result.unsettled.append(claim.target)
			continue
		var stocked := not profile.contents.is_empty()
		var paid := _world.damage_route_solid(claim.target, claim.amount, claim.origin, claim.neutral_cause,
			profile if stocked else null, _catalog.revision if stocked else 0)
		if paid == null:
			result.unsettled.append(claim.target)
			continue
		result.damage.append(paid)
		if paid.destroyed:
			placement.broken_at = center
			placement.debits.clear()
			if profile.effect_radius > 0.0:
				_schedule_reaction(claim.target, placement, paid, at, due)
		elif not claim.delivery_key.is_empty():
			placement.debits[claim.delivery_key] = true


func _post_formation_impact(at: CombatInstant, claim: DamageClaim, result: Resolution) -> void:
	if _world.formation_owner(claim.target).is_empty():
		return
	if claim.amount.sign_value > 0:
		var paid := _world.damage_route_solid(claim.target, claim.amount, claim.origin, claim.neutral_cause)
		if paid == null:
			result.unsettled.append(claim.target)
			return
		result.damage.append(paid)
	_world.charge_formation(claim.target, at)


func _schedule_reaction(id: StringName, placement: Placement, paid: WorldExploration.SolidDamage,
		at: CombatInstant, due: CombatInstant) -> void:
	var profile := placement.profile
	var event := Reaction.new()
	event.object = id
	event.center = placement.broken_at
	event.began = at
	event.due = due
	event.radius = profile.effect_radius
	event.kind = profile.effect_kind
	event.amount = Quantity.from_count(profile.effect_damage)
	event.force = profile.effect_push
	event.origin = paid.origin.copy() if paid.origin != null else null
	event.neutral_cause = paid.neutral_cause
	_pending[id] = event


func _can_advance(at: CombatInstant) -> bool:
	if at == null or at.after_ticks(0) == null:
		return false
	if _latest != null and _latest.order_against(at) not in [RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]:
		return false
	if _pending.is_empty():
		return true
	var next := next_reaction()
	return next != null and at.order_against(next) in [RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]


func _live(id: StringName) -> Placement:
	var placement: Placement = _placed.get(id)
	return placement if placement != null and placement.known and placement.broken_at == null else null


func _object_member(contact: RealmGeometry.Contact) -> bool:
	var category := _world.geometry().circle_category(contact.entity, contact.shape)
	return (category & contact.category & WorldExploration.BLOCKER) != 0 and _live(contact.entity) != null


func is_formation_contact(contact: RealmGeometry.Contact) -> bool:
	return (contact != null and contact.shape == 0 and not _world.formation_owner(contact.entity).is_empty()
		and (contact.category & _world.geometry().circle_category(contact.entity, 0) & WorldExploration.BLOCKER) != 0)


static func _damage(target: StringName, kind: CombatAction.Damage, amount: Quantity,
		origin: CombatOrigin, neutral_cause: StringName) -> DamageClaim:
	var claim := DamageClaim.new()
	claim.target = target
	claim.kind = kind
	claim.amount = amount
	claim.origin = origin
	claim.neutral_cause = neutral_cause
	return claim


static func _valid_cause(origin: CombatOrigin, neutral_cause: StringName, at: CombatInstant) -> bool:
	if origin == null:
		return not neutral_cause.is_empty()
	return (neutral_cause.is_empty() and origin.provenance != CombatOrigin.Provenance.ENVIRONMENT
		and origin.valid_for(at))


static func _orderable(claims: Array[DamageClaim]) -> bool:
	for index: int in claims.size():
		var left := claims[index]
		if left.origin == null:
			continue
		for other: int in range(index + 1, claims.size()):
			var right := claims[other]
			if (left.target == right.target and right.origin != null
					and left.origin.claim_order(right.origin) == RealmCircleTime.Order.UNRESOLVED):
				return false
	return true


static func _claim_before(left: DamageClaim, right: DamageClaim) -> bool:
	if left.target != right.target:
		return String(left.target) < String(right.target)
	if left.origin != null and right.origin != null:
		var order := left.origin.claim_order(right.origin)
		if order != RealmCircleTime.Order.SAME:
			return order == RealmCircleTime.Order.BEFORE
	elif (left.origin == null) != (right.origin == null):
		var left_priority := left.origin.priority if left.origin != null else 0
		var right_priority := right.origin.priority if right.origin != null else 0
		return left_priority > right_priority if left_priority != right_priority else left.origin != null
	elif left.neutral_cause != right.neutral_cause:
		return String(left.neutral_cause) < String(right.neutral_cause)
	if left.reaction_source != right.reaction_source:
		return String(left.reaction_source) < String(right.reaction_source)
	return left.kind < right.kind


static func _copy_reaction(event: Reaction) -> Reaction:
	var snapshot := Reaction.new()
	snapshot.object = event.object
	snapshot.center = RealmSweep.Point.new(event.center.x, event.center.y)
	snapshot.began = event.began
	snapshot.due = event.due
	snapshot.radius = event.radius
	snapshot.kind = event.kind
	snapshot.amount = event.amount
	snapshot.force = event.force
	snapshot.origin = event.origin.copy() if event.origin != null else null
	snapshot.neutral_cause = event.neutral_cause
	return snapshot
