class_name MomentumCharge
extends RefCounted
## A personal distance meter and the already-paid waves it releases.

const ID := &"P17"
const METER := &"P17.meter"
const SLOT := 12
const DISTANCE_SCALE := 1024
const GRACE := 30
const DECAY := DISTANCE_SCALE >> 1
const REACH := 144.0
const STEP := 18.0
const RADIUS := 7.0
const RESERVE_CAP := 18 * DISTANCE_SCALE
const FLOW_TICKS := 120
const FLOW_GAIN := 0.10
const FLOW_LIMIT := 2
const CAPACITY_BY_RANK := [0, 60, 48, 48, 42, 42]
const DAMAGE_BY_RANK := [0, 18, 22, 22, 26, 26]

class Wave:
	var at: RealmSweep.Point
	var heading: RealmSweep.Point
	var delivery: CombatDelivery
	var remaining := REACH

var _actor: StringName
var _powers: RunRewardQueue
var _kernel: CombatKernel
var _floor: RealmGeometry
var _hostiles: int
var _blockers: int
var _stock: int
var _full: bool
var _reserve: int
var _last_moved: int
var _last_sample: int
var _waves: Array[Wave] = []
var _flow_releases: Dictionary[int, int] = {}
var _flow_life: int
var _flow_ends: Array[int] = []


func _init(actor: StringName, powers: RunRewardQueue, kernel: CombatKernel, floor: RealmGeometry,
		hostiles: int, blockers: int) -> void:
	_actor = actor
	_powers = powers
	_kernel = kernel
	_floor = floor
	_hostiles = hostiles
	_blockers = blockers


func _rank() -> int:
	return _powers.rank(ID) if _powers.active_form(ID) == ID else 0


func enter_arena(floor: RealmGeometry) -> void:
	_floor = floor
	_waves.clear()
	_flow_releases.clear()


static func _capacity(rank: int) -> int:
	return CAPACITY_BY_RANK[rank] * DISTANCE_SCALE


## The run samples only around a settled voluntary control step. Null poses
## represent elapsed time with no eligible movement.
func sample_walk(tick: int, before: RealmSweep.Point, after: RealmSweep.Point) -> bool:
	if tick <= _last_sample:
		return false
	var rank := _rank()
	if rank == 0 or (_full and rank < 3):
		_last_sample = tick
		return true
	var distance := 0.0
	if before != null and after != null:
		distance = sqrt((after.x - before.x) ** 2 + (after.y - before.y) ** 2)
		if not is_finite(distance):
			return false
	var elapsed := tick - int(distance > 0.0) - maxi(_last_sample, _last_moved + GRACE)
	_last_sample = tick
	var cap := _capacity(rank)
	_stock = mini(_stock, cap)
	if elapsed > 0 and not _full:
		_stock = maxi(0, _stock - mini(elapsed, cap) * DECAY)
	if distance > 0.0:
		_last_moved = tick
		var sample_limit := cap + (RESERVE_CAP if rank >= 3 else 0)
		_stock += floori(minf(distance, float(sample_limit) / DISTANCE_SCALE) * DISTANCE_SCALE)
		if rank >= 3:
			_reserve = mini(RESERVE_CAP, _reserve + maxi(0, _stock - cap))
	_stock = mini(_stock, cap)
	_full = _stock == cap
	return true


## The weapon owner calls after it commits the original activation, once.
func after_weapon(tick: int, actor: CombatantState, start: RealmSweep.Point, heading: RealmSweep.Point) -> bool:
	var rank := _rank()
	if rank == 0 or not _full:
		return true
	var action := CombatAction.new()
	action.source = actor.id
	action.source_life = actor.life
	action.family = ID
	action.origin = CombatOrigin.new()
	action.origin.owner = actor.owner
	action.origin.provenance = actor.provenance
	action.origin.source_slot = SLOT
	action.origin.activation = tick
	action.origin.committed_at = CombatInstant.at_tick(tick)
	var part := CombatAction.Component.new()
	part.kind = CombatAction.Damage.MAGICAL
	part.base = _powers.prepared_base_damage(DAMAGE_BY_RANK[rank])
	action.components = [part]
	var delivery := CombatDelivery.activate(_kernel, action, _floor.realm_id, 0, true)
	if delivery == null:
		return false
	var wave := Wave.new()
	wave.delivery = delivery
	wave.at = start
	wave.heading = heading
	_waves.append(wave)
	if rank == 5:
		_flow_releases[tick] = actor.life
	_full = false
	_stock = _reserve
	_reserve = 0
	if _stock > 0:
		_last_moved = tick
	return true


func advance(tick: int) -> bool:
	# Keep the release eligible through the last sweep's closed contacts.
	for activation: int in _flow_releases.keys():
		if tick - activation >= ceili(REACH / STEP):
			_flow_releases.erase(activation)
	for index: int in range(_waves.size() - 1, -1, -1):
		var wave := _waves[index]
		var travel := minf(STEP, wave.remaining)
		var finish := RealmSweep.Point.new(wave.at.x + wave.heading.x * travel, wave.at.y + wave.heading.y * travel)
		var sweep := wave.delivery.plan_sweep(_floor, wave.at, finish, RADIUS, _hostiles, _blockers)
		if sweep == null:
			return false
		for contact: RealmGeometry.Contact in sweep.contacts:
			var target := _kernel.actor_vitals(contact.entity)
			if target == null or target.hp.sign_value <= 0 or target.realm != _floor.realm_id:
				continue
			if wave.delivery.admit(tick, contact, target.life, true) not in [CombatDelivery.Result.ADMITTED, CombatDelivery.Result.CADENCE]:
				return false
		wave.remaining -= travel
		wave.at = finish
		if wave.remaining <= 0.0 or sweep.blocker != null:
			if not wave.delivery.finish():
				return false
			_waves.remove_at(index)
	return true


func observe(group: CombatKernel.WaveResult) -> void:
	if _flow_releases.is_empty():
		return
	for hit: CombatKernel.Hit in group.hits:
		if (hit.family != ID or hit.source != _actor or hit.origin.owner != _actor or hit.origin.source_slot != SLOT
				or hit.parent != 0 or not hit.dealt_hostile_damage()
				or _flow_releases.get(hit.origin.activation) != hit.source_life):
			continue
		_flow_releases.erase(hit.origin.activation)
		var actor := _kernel.actor_vitals(_actor)
		if actor == null or actor.life != hit.source_life or actor.hp.sign_value <= 0:
			continue
		if _flow_life != actor.life:
			_flow_ends.clear()
			_flow_life = actor.life
		while not _flow_ends.is_empty() and _flow_ends[0] <= group.due.tick:
			_flow_ends.pop_front()
		if _flow_ends.size() == FLOW_LIMIT:
			_flow_ends.pop_front()
		_flow_ends.append(mini(group.due.tick, RunAuthority.MAX_TICK - FLOW_TICKS) + FLOW_TICKS)


func movement_gain(tick: int) -> float:
	if _flow_ends.is_empty() or _flow_ends.back() < tick:
		return 0.0
	var actor := _kernel.actor_vitals(_actor)
	if actor == null or actor.hp.sign_value <= 0 or actor.life != _flow_life:
		return 0.0
	var active := 0
	for end: int in _flow_ends:
		if tick <= end:
			active += 1
	return active * FLOW_GAIN


func cues(tick: int) -> Array[StarterCombat.Cue]:
	var result: Array[StarterCombat.Cue] = []
	for wave: Wave in _waves:
		var cue := StarterCombat.Cue.new()
		cue.id = ID
		cue.position = wave.at
		cue.heading = wave.heading
		cue.reach = RADIUS
		cue.impact = tick
		cue.ends = tick
		result.append(cue)
	return result


func meter(tick: int) -> StarterCombat.Cue:
	var rank := _rank()
	if rank == 0 or _stock == 0:
		return null
	var at := _floor.circle_center(_actor, 0)
	var actor := _kernel.actor_vitals(_actor)
	if at == null or actor == null or actor.hp.sign_value <= 0 or actor.realm != _floor.realm_id:
		return null
	var cue := StarterCombat.Cue.new()
	cue.id = METER
	cue.position = at
	cue.reach = _floor.circle_radius(_actor, 0) + 5.0
	cue.radius = 1.0 if _full else float(_stock) / _capacity(rank)
	cue.impact = tick
	cue.ends = tick
	return cue
