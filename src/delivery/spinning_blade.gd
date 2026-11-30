class_name SpinningBlade
extends RefCounted
## P01 samples its authored orbit on fixed simulation steps and sweeps between samples.

const ID := &"P01"
const SLOT := 9
const REACH := 42.0
const RADIUS := 5.0
const TURN := 240
const STEP := 4
const PHASE_SCALE := RunPreparation.BASIS_POINTS
const FULL_TURN := TURN * PHASE_SCALE
const CONTACT_INTERVAL := 24
const MOMENTUM_CAP := 4
const RETENTION := 60
const DECAY_INTERVAL := 30

var _owner: StringName
var _kernel: CombatKernel
var _geometry: RealmGeometry
var _rewards: RunRewardQueue
var _combat: StarterCombat
var _hostiles: int
var _blockers: int
var _delivery: CombatDelivery
var _life := 0
var _phase := 0
var _start_cycle := true
var _previous: Array[RealmSweep.Point] = []
var _visible: Array[RealmSweep.Point] = []
var _ready_at: Dictionary[StringName, CombatInstant] = {}
var _target_lives: Dictionary[StringName, int] = {}
var _stacks := 0
var _last_hit := -1
var _decay_at := 0
var _last_tick := 0


func _init(owner: StringName, kernel: CombatKernel, geometry: RealmGeometry, rewards: RunRewardQueue,
		combat: StarterCombat, hostiles: int, blockers: int) -> void:
	_owner = owner
	_kernel = kernel
	_geometry = geometry
	_rewards = rewards
	_combat = combat
	_hostiles = hostiles
	_blockers = blockers


func positions() -> Array[RealmSweep.Point]:
	var result: Array[RealmSweep.Point] = []
	for point: RealmSweep.Point in _visible:
		result.append(PlayerControlState.copy_point(point))
	return result


func enter_arena(geometry: RealmGeometry) -> void:
	_geometry = geometry
	_delivery = null
	_previous.clear()
	_visible.clear()
	_ready_at.clear()
	_target_lives.clear()


func observe(group: CombatKernel.WaveResult) -> void:
	if group == null or group.due == null or _rewards.rank(ID) < 5 or group.due.tick <= _last_hit:
		return
	for hit: CombatKernel.Hit in group.hits:
		if (hit.source == _owner and hit.family == ID and hit.source_life == _life and hit.parent == 0
				and hit.origin.source_slot == SLOT and hit.dealt_hostile_damage()):
			_stacks = mini(_stacks + 1, MOMENTUM_CAP)
			_last_hit = group.due.tick
			_decay_at = _last_hit + RETENTION + 1
			return


func advance(tick: int, prices: Dictionary[StringName, Quantity] = {}, tempo_bonus: int = 0,
		peak_damage: Quantity = null) -> bool:
	if tick <= 0 or tick != _last_tick + 1 or tempo_bonus < 0:
		return false
	_last_tick = tick
	var rank := _rewards.rank(ID)
	if rank == 0 and _life == 0:
		return true
	var actor := _kernel.actor_snapshot(_owner)
	if actor == null:
		return false
	if rank == 0 or not actor.is_alive() or actor.life != _life:
		if not _restart_life():
			return false
		if rank == 0 or not actor.is_alive():
			return true
		_life = actor.life
	var center := _geometry.circle_center(_owner, 0)
	if center == null:
		return false
	if _start_cycle:
		if _delivery != null and not _delivery.finish():
			return false
		_delivery = null
		if actor.accepts_new_actions:
			var action := _combat.spinning_blade_action(actor, tick, rank, prices, peak_damage)
			_delivery = CombatDelivery.activate(_kernel, action, _geometry.realm_id)
		_start_cycle = false
		_prune(CombatInstant.at_tick(tick))
	if _stacks > 0 and tick >= _decay_at:
		_stacks -= 1
		_decay_at += DECAY_INTERVAL
	var momentum := _stacks if rank == 5 else 0
	var next_phase := _phase + (STEP + momentum) * PHASE_SCALE + STEP * tempo_bonus
	var count := 2 if rank >= 3 else 1
	var ends: Array[RealmSweep.Point] = []
	var ordered: Array[RealmGeometry.Contact] = []
	_visible.clear()
	for blade: int in count:
		var shift := blade * (FULL_TURN >> 1)
		var start := _previous[blade] if blade < _previous.size() else _point(center, _phase + shift)
		var finish := _point(center, next_phase + shift)
		ends.append(finish)
		if _delivery == null:
			continue
		var radial := _geometry.certify_frozen_path(_geometry.realm_id, center, finish, RADIUS, _blockers, _owner)
		if radial == null or not radial.unresolved.is_empty():
			return false
		if radial.contacts.is_empty():
			_visible.append(finish)
		var plan := _delivery.plan_sweep(_geometry, start, finish, RADIUS, _hostiles, _blockers)
		if plan == null:
			return false
		for contact: RealmGeometry.Contact in plan.contacts:
			if not CombatDelivery.insert_ordered_contact(ordered, contact):
				return false
	for contact: RealmGeometry.Contact in ordered:
		if not _admit(tick, center, contact):
			return false
	_previous = ends
	_start_cycle = next_phase >= FULL_TURN
	_phase = next_phase % FULL_TURN
	return true


func _admit(tick: int, center: RealmSweep.Point, contact: RealmGeometry.Contact) -> bool:
	var target := _kernel.actor_vitals(contact.entity)
	if target == null or target.realm != _geometry.realm_id or target.hp.sign_value <= 0:
		return true
	var due := CombatInstant.at_contact(tick, contact.proof)
	if due == null:
		return false
	if _target_lives.get(contact.entity, 0) == target.life:
		var order := due.order_against(_ready_at[contact.entity])
		if order == RealmCircleTime.Order.UNRESOLVED:
			return false
		if order == RealmCircleTime.Order.BEFORE:
			return true
	var at := _geometry.circle_center(contact.entity, contact.shape)
	if at == null:
		return false
	var sight := _geometry.certify_frozen_path(_geometry.realm_id, center, at, 0, _blockers, _owner)
	if sight == null or not sight.unresolved.is_empty():
		return false
	if not sight.contacts.is_empty():
		return true
	var next := due.after_ticks(CONTACT_INTERVAL)
	if next == null or _delivery.admit(tick, contact, target.life, true) != CombatDelivery.Result.ADMITTED:
		return false
	_ready_at[contact.entity] = next
	_target_lives[contact.entity] = target.life
	return true


func _prune(now: CombatInstant) -> void:
	for target: StringName in _ready_at.keys():
		if _ready_at[target].order_against(now) in [RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]:
			_ready_at.erase(target)
			_target_lives.erase(target)


func _restart_life() -> bool:
	if _delivery != null and not _delivery.finish():
		return false
	_delivery = null
	_life = 0
	_phase = 0
	_start_cycle = true
	_stacks = 0
	_last_hit = -1
	_previous.clear()
	_visible.clear()
	# A new owner life cannot bypass a surviving target life's contact interval.
	return true


static func _point(center: RealmSweep.Point, phase: int) -> RealmSweep.Point:
	var angle := TAU * (float(phase % FULL_TURN) / PHASE_SCALE) / TURN
	return RealmSweep.Point.new(center.x + REACH * cos(angle), center.y + REACH * sin(angle))
