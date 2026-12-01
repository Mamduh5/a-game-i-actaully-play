class_name WorldObjectField
extends RefCounted
## Fixed-step realm ownership for C24 placements and finite contents.
## Delivery, discovery and pickup calls come from the host simulation.

const SECONDS_PER_TICK := 1.0 / 60.0
const TICK_RETENTION := 0.96
const ENERGY_PER_DAMAGE := 480.0
const MAX_IMPACT_DAMAGE := 48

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

class DamageClaim:
	var target: StringName
	var kind: CombatAction.Damage
	var amount: Quantity
	var origin: CombatOrigin
	var neutral_cause: StringName
	var reaction_source: StringName
	var delivery_key: String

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

class Movement:
	var route: WorldExploration.SolidMotion
	var collisions: Array[Collision] = []

## One certified instant can contain direct deliveries and kinetic impacts.
class ContactGroup:
	var at: CombatInstant
	var hits: Array[ContactDamage] = []
	var collisions: Array[Collision] = []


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
func place(id: StringName, profile_id: StringName, center: RealmSweep.Point) -> bool:
	if id.is_empty() or _placed.has(id) or center == null:
		return false
	var profile := _catalog.lookup(profile_id)
	if profile == null or not profile.is_valid():
		return false
	var members: Array[RealmSweep.Point] = []
	if profile.end_offset > 0.0:
		members = [RealmSweep.Point.new(center.x - profile.end_offset, center.y),
			RealmSweep.Point.new(center.x + profile.end_offset, center.y)]
	var geometry := _world.geometry()
	if _creature_mask != 0:
		var centers: Array[RealmSweep.Point] = [center]
		centers.append_array(members)
		for at: RealmSweep.Point in centers:
			var proof := geometry.certify_circle_snapshot(geometry.realm_id, at, profile.radius, _creature_mask)
			if proof == null or not proof.contacts.is_empty() or not proof.unresolved.is_empty():
				return false
	if not _world.place_route_solid(id, center, profile.radius, Quantity.from_count(profile.durability), false, members):
		return false
	var placement := Placement.new()
	placement.profile = profile.duplicate() as WorldObjectProfile
	placement.known = profile.kind != WorldObjectProfile.Kind.SEALED_CACHE
	if profile.movable():
		placement.momentum = WorldMomentum.create(profile.mass, profile.resistance)
		_has_movable = true
	_placed[id] = placement
	return true


func uses_geometry(geometry: RealmGeometry) -> bool:
	return _world != null and _world.geometry() == geometry


func has_movable_placements() -> bool:
	return _has_movable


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
	ids.sort()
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


## A qualified pickup consumes a physical stock once. The host owns the
## collector's liveness and any subsequent inventory or durable currency post.
func take_contents(id: StringName, actor: StringName, shape: int, reach: float) -> Contents:
	return _world.take_container_contents(id, actor, shape, reach, _creature_mask, _catalog.revision)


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
	if (realm != _world.geometry().realm_id or not _can_advance(at)
			or (_delivery_at != null and _delivery_at.order_against(at) != RealmCircleTime.Order.BEFORE)
			or (_reaction_at != null and _reaction_at.order_against(at) == RealmCircleTime.Order.SAME)):
		return null
	var claims: Array[DamageClaim] = []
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
		if not _object_member(hit.contact):
			continue
		var claim := _damage(hit.contact.entity, hit.kind, hit.amount, hit.origin, hit.neutral_cause)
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
		if _object_member(collision.contact):
			claims.append(_kinetic_debit(collision.contact.entity, collision, amount))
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
		distance: float, origin: CombatOrigin, reached: Dictionary[StringName, bool]) -> bool:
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
		# The sum of the attenuated free steps gives the authored distance
		# for unit mass and zero resistance.
		var speed := distance * (1.0 - TICK_RETENTION) / SECONDS_PER_TICK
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
	if _impact_damage(collision.impact.strength) > 0 and (_object_member(target) or (target.category & _creature_mask) != 0):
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
	ids.sort()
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
	var ids := _pending.keys()
	ids.sort()
	for id: StringName in ids:
		var event := _pending[id]
		if event.due.order_against(at) != RealmCircleTime.Order.SAME:
			continue
		if not _sample_reaction(event, claims, result):
			return null
		settled.append(id)
	if not _orderable(claims):
		return null
	for id: StringName in settled:
		_pending.erase(id)
	_reaction_at = at
	_latest = at
	_post(at, claims, result)
	return result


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
	return not neutral_cause.is_empty() if origin == null else neutral_cause.is_empty() and origin.valid_for(at)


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
