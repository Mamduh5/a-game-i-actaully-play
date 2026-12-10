class_name CombatKernel
extends RefCounted
## Run-owned combat admission. All waves at one due instant publish together.

enum Result { IDLE, WAITING, CLOSED, INTERRUPTED, YIELDED, STORAGE_WAIT }
enum Terminal { ACTIVE, VICTORY, DEFEAT }
enum BarrierEnd { EXPIRED, REPLACED, CLAMPED, DECAYED, REMOVED }
enum BarrierAdjustment { CAP, DECAY, REMOVE }
enum ActivationOutcome { PAID, LETHAL, REJECTED, SUPPRESSED }
enum StatusApplication { SKIPPED, APPLIED, FAULT }

class ActorVitals:
	var realm: StringName
	var life: int
	var realm_visit: int
	var hp: Quantity
	var maximum: Quantity

class ArenaArrival:
	var actor: StringName
	var life: int
	var alive: bool
	var source: RealmGeometry
	var at: RealmSweep.Point

class ArenaTransfer:
	var _arena: RealmGeometry
	var _arena_draft: RealmGeometry
	var _blockers: int
	var _boundary: CombatInstant
	var _revisions: Dictionary[RealmGeometry, int] = {}
	var _departures: Dictionary[RealmGeometry, RealmGeometry] = {}
	var _players: Dictionary[StringName, CombatantState] = {}
	var _companions: Dictionary[StringName, CombatantState] = {}

	func destination() -> RealmGeometry:
		return _arena

	func _departure_from(source: RealmGeometry) -> RealmGeometry:
		if not _departures.has(source):
			_revisions[source] = source.revision
			_departures[source] = source.fork()
		return _departures[source]

class LayerReceipt:
	var id: StringName
	var generation: int
	var absorbed: Quantity
	var hostile_depletion: bool

class EndedBarrier:
	var target: StringName
	var life: int
	var id: StringName
	var generation: int
	var reason: BarrierEnd
	var remaining: Quantity

class BarrierChange:
	var removed: Quantity
	var remaining: Quantity
	var ended: EndedBarrier

class ComponentReceipt:
	var kind: CombatAction.Damage
	var incoming: Quantity
	var adjustment: Quantity
	var hp_removed: Quantity
	var hostile_hp_removed: Quantity
	var overkill: Quantity
	var barriers: Array[LayerReceipt] = []

class RecoveryReceipt:
	var id: StringName
	var recipient: StringName
	var life: int
	var eligible_hp_removed: Quantity
	var offered: Quantity
	var restored: Quantity
	var eligible_excess: QuantityLayerLedger.Pool
	var discarded: Quantity

class ActivationReceipt:
	var origin: CombatOrigin
	var source: StringName
	var life: int
	var outcome: ActivationOutcome
	var hp_paid := Quantity.from_count(0)
	var death_statuses: Dictionary[StringName, int] = {}

class Hit:
	var wake_duration: int
	var wake_radius: float
	var contact_position: RealmSweep.Point
	var flashfire_at: RealmSweep.Point
	var flashfire_radius: float
	var burst: CombatCollisionBurst.Contact
	var burst_radius: float
	var bloom_at: RealmSweep.Point
	var bloom_radius: float
	var convergence_center: RealmSweep.Point
	var reprisal_at: RealmSweep.Point
	var reprisal_radius: float
	var arc_start: RealmSweep.Point
	var arc_end: RealmSweep.Point
	var origin: CombatOrigin
	var source: StringName
	var source_life: int
	var family: StringName
	var stage: CombatAction.Stage
	var target: StringName
	var target_life: int
	var shape: int
	var accepted: bool
	var hostile: bool
	var eliminated: bool
	var wave: int
	var event: int
	var parent: int
	var reaction: StringName
	var environmental_source: StringName
	var neutral_cause: StringName
	var status_consumed: bool
	var fracture_before: int
	var exposure_before: int
	var fracture_applied: bool
	var inward_center: RealmSweep.Point
	var displacement: RealmGeometry.Displacement
	var creature_contacts: CombatCreatureContact
	var hp_restored: Quantity
	var damage_recovery: Array[RecoveryReceipt] = []
	var granted_barrier: StringName
	var before_statuses: Dictionary[StringName, int] = {}
	var death_statuses: Dictionary[StringName, int] = {}
	var components: Array[ComponentReceipt] = []

	func dealt_hostile_damage() -> bool:
		if not accepted or not hostile:
			return false
		for component: ComponentReceipt in components:
			if component.hostile_hp_removed.sign_value > 0:
				return true
			for barrier: LayerReceipt in component.barriers:
				if barrier.absorbed.sign_value > 0:
					return true
		return false

class WaveResult:
	var result: Result
	var due: CombatInstant
	var hits: Array[Hit] = []
	var mine_echoes: Array[WeaponEchoStrike] = []
	var eliminations: Array[Hit] = []
	var ended_barriers: Array[EndedBarrier] = []
	var activations: Array[ActivationReceipt] = []
	var fault: StringName
	var terminal: Terminal
	var waves: int
	var fault_wave: int

class Commitment:
	var penetrations: int
	var flashfire_spent: bool
	var currents: Dictionary[StringName, Array] = {}
	var armed_mine: CombatMineCharge
	var mine_center: RealmSweep.Point
	var mine_trigger_radius: float
	var mine_blast_radius: float
	var mine_echo_rank: int
	var mine_echo_visit: int
	var mine_reference_radius: float
	var mine_targets: int
	var action: CombatAction
	var shockwave: CombatAction
	var realm: StringName
	var parts: Dictionary[int, bool] = {}
	var payment_pending: bool

class WeaponEchoPayment:
	var action: CombatAction
	var realm: StringName
	var visit: int
	var parent_hit_tick: int

class Impact:
	var lance: Commitment
	var tether: Commitment
	var bloom_step := -1
	var flashfire: Commitment
	var pre_parent_burn: bool
	var contact_position: RealmSweep.Point
	var pre_parent_bleed: CombatBleedLedger.Prestate
	var pre_parent_chill: bool
	var rime_action: CombatAction
	var arc_start: RealmSweep.Point
	var arc_end: RealmSweep.Point
	var action: CombatAction
	var stage: CombatAction.Stage
	var origin: CombatOrigin
	var root_occurrence: String
	var target: StringName
	var target_life: int
	var target_visit: int
	var shape: int
	var hostile: bool
	var activation: String
	var parent: int
	var reaction: StringName
	var environmental_source: StringName
	var neutral_cause: StringName
	var resisted_displacement: bool
	var inherited_statuses: Dictionary[StringName, int] = {}
	var inherited_fracture: int
	var inherited_exposure: int
	var uses_inherited_statuses: bool
	var ancestry: Ancestry

class EnvironmentalContact:
	var placement: StringName
	var contact: RealmGeometry.Contact
	var origin: CombatOrigin
	var neutral_cause: StringName
	var collapse_damage_tier: int
	var kind: CombatAction.Damage
	var amount: Quantity
	var displacement: RealmSweep.Point
	var resisted_displacement: bool
	var kinetic: bool

class MineEntry:
	var held: Commitment
	var proof: RealmCircleTime.Contact
	var entrant: StringName
	var life: int
	var visit: int
	var realm: StringName

class Ancestry:
	var key: String
	var wave_state: String
	var previous: Ancestry

class Posting:
	var rupture_stacks: int
	var glacial_damage: Quantity
	var glacial_position: RealmSweep.Point
	var cinder_offer: CombatBurn.Transfer
	var rime_chilled: bool
	var flashfire_burned: bool
	var before_bleed: CombatBleedLedger.Prestate
	var burn_before: bool
	var chill_before: bool
	var applied_elemental_pair: bool
	var catalytic_damage: Quantity
	var impact: Impact
	var hit: Hit

class BarrierCredit:
	var first_hit: Hit
	var rule: CombatAction.BarrierConversion
	var hp := Quantity.from_count(0)

class ReactionClaim:
	var arc_start: RealmSweep.Point
	var arc_end: RealmSweep.Point
	var contact_position: RealmSweep.Point
	var bloom_step := -1
	var rule: CombatFollowUp
	var posting: Posting
	var actor: CombatantState
	var target: CombatantState
	var shape: int
	var pull_center: RealmSweep.Point
	var pull_distance: float

class Group:
	var vital_exchange_ranks: Dictionary[StringName, int] = {}
	var reprisal_ranks: Dictionary[StringName, int] = {}
	var fracture_ranks: Dictionary[StringName, int] = {}
	var bloodfire_ranks: Dictionary[StringName, int] = {}
	var expired_bloodfire: Array[BloodfireField] = []
	var expired_wakes: Array[Wake] = []
	var expired_transmutations: Array[CombatTransmutation] = []
	var expired_tethers: Array[CombatTether.Expiry] = []
	var convergence_ranks: Dictionary[StringName, int] = {}
	var convergence_windows: Dictionary[StringName, CombatSourceWindow] = {}
	var burst_ranks: Dictionary[StringName, int] = {}
	var death_bloom_ranks: Dictionary[StringName, int] = {}
	var death_bloom_spatial_ranks: Dictionary[StringName, int] = {}
	var penetrations: Dictionary[Commitment, int] = {}
	var spent_flashfire: Dictionary[Commitment, bool] = {}
	var currents: Dictionary[Commitment, Dictionary] = {}
	var detonations: Array[CombatMineCharge] = []
	var echoes: Array[Echo] = []
	var wakes: Array[Wake] = []
	var bloodfire: Array[BloodfireField] = []
	var transmutations: Array[CombatTransmutation] = []
	var bleeds: Dictionary[StringName, CombatBleedLedger] = {}
	var burns: Dictionary[StringName, Dictionary] = {}
	var burn_expiry_settled: bool
	var bleed_expiry_settled: bool
	var root: CombatRootQueue.Wave
	var pending: Array[Impact] = []
	var actors: Dictionary[StringName, CombatantState]
	var touched: Dictionary[StringName, bool] = {}
	var original_images: Dictionary[StringName, Array] = {}
	var displaced_poses: Dictionary[StringName, Dictionary] = {}
	var geometry: Dictionary[StringName, RealmGeometry] = {}
	var revisions: Dictionary[StringName, int] = {}
	var activation_outcomes: Dictionary[String, ActivationOutcome] = {}
	var receipt: WaveResult

class Echo:
	var realm: StringName
	var center: RealmSweep.Point
	var action: CombatAction
	var origin: CombatOrigin
	var radius: float
	var targets: int
	var due: CombatInstant
	var last_advanced: int

class EchoCue:
	var center: RealmSweep.Point
	var radius: float
	var due: int

class BloodfireRule:
	var damage: Quantity
	var radius: float
	var duration: int
	var period: int
	var hostile_mask: int
	var rewards: RunRewardQueue

class FieldCue:
	var center: RealmSweep.Point
	var radius: float
	var began: int
	var ends: int

class BloodfireField:
	var rule: BloodfireRule
	var source: StringName
	var source_life: int
	var realm: StringName
	var center: RealmSweep.Point
	var origin: CombatOrigin
	var cadence: CombatDeliverySchedule
	var began: int
	var ends: int
	var resonance_visit := -1

	func copy() -> BloodfireField:
		var result := BloodfireField.new()
		result.rule = rule
		result.source = source
		result.source_life = source_life
		result.realm = realm
		result.center = center
		result.origin = origin
		result.cadence = cadence.copy()
		result.began = began
		result.ends = ends
		result.resonance_visit = resonance_visit
		return result

class Wake:
	var realm: StringName
	var start: RealmSweep.Point
	var finish: RealmSweep.Point
	var action: CombatAction
	var origin: CombatOrigin
	var cadence: CombatDeliverySchedule
	var resonance_visit := -1

	func copy() -> Wake:
		var result := Wake.new()
		result.realm = realm
		result.start = start
		result.finish = finish
		result.action = action
		result.origin = origin
		result.cadence = cadence.copy()
		result.resonance_visit = resonance_visit
		return result

class GlacialImpactRule:
	var max_damage: Quantity
	var full_strength: float
	var min_approach_distance: float

class VitalExchangeBinding:
	const SURGE_DURATION := 120
	const SURGE_COOLDOWN := 600
	const CRITICAL_HP_DIVISOR := 4
	const SURGE_PERCENT_POINTS := 15
	var rewards: RunRewardQueue
	var first: CombatAction.DamageRecovery
	var second: CombatAction.DamageRecovery

	static func observe_loss(group: Group, before: CombatantState, after: CombatantState) -> bool:
		if (not after.is_alive() or not after.controller.is_empty() or after.provenance != CombatOrigin.Provenance.SEAT
				or group.vital_exchange_ranks.get(after.owner, 0) < 5 or before.hp == after.hp):
			return true
		var threshold := QuantityFraction.create(after.max_hp, Quantity.from_count(CRITICAL_HP_DIVISOR))
		if threshold == null:
			return false
		var prior := before.hp.error.certify_after(before.hp.amount, threshold)
		var current := after.hp.error.certify_after(after.hp.amount, threshold)
		if prior == QuantityErrorBounds.Sign.UNKNOWN or current == QuantityErrorBounds.Sign.UNKNOWN:
			return false
		if prior != QuantityErrorBounds.Sign.ABOVE or current == QuantityErrorBounds.Sign.ABOVE:
			return true
		if after.last_recovery_surge != null:
			var elapsed := group.receipt.due.completed_ticks_since(after.last_recovery_surge)
			if elapsed < 0:
				return false
			if elapsed < SURGE_COOLDOWN:
				return true
		after.last_recovery_surge = group.receipt.due
		return true

	func for_health(rank: int, actor: CombatantState, now: CombatInstant) -> CombatAction.DamageRecovery:
		if rank < 3:
			return first if rank == 1 else second
		var missing := actor.max_hp.subtract(actor.hp.amount)
		if missing == null:
			return null
		var extra := QuantityFraction.from_amount(Quantity.from_count(15 if rank == 3 else 20, 2))
		# At half health and below, the full conversion bonus applies.
		if missing.compare(actor.hp.amount) < 0:
			var fraction := QuantityFraction.create(missing, actor.max_hp)
			if fraction == null:
				return null
			var weight := fraction.plus(fraction)
			extra = extra.times(weight) if weight != null else null
		var result := second.copy()
		result.rate = second.rate.plus(extra) if extra != null else null
		if rank >= 5 and actor.last_recovery_surge != null and result.rate != null:
			var elapsed := now.completed_ticks_since(actor.last_recovery_surge)
			if elapsed < 0:
				return null
			if elapsed < SURGE_DURATION:
				result.rate = result.rate.plus(QuantityFraction.from_amount(Quantity.from_count(SURGE_PERCENT_POINTS, 2)))
		return result if result.rate != null else null

class ReprisalRule:
	const RADIUS_STEP := 8.0
	const MAX_WRATH_HITS := 4
	const DECAY_TICKS := 120
	const WRATH_LOSS_LIMIT := 50
	const WRATH_RATE_BP := 100
	const WRATH_RANK_FOUR_RATE_BP := 150

	var rewards: RunRewardQueue
	var first: Quantity
	var second: Quantity
	var radius: float
	var cooldown: int
	var hostiles: int

	func radius_for_hit(owner: CombatantState, due: CombatInstant, rank: int) -> float:
		if rank < 5:
			return radius
		if owner.last_wrath_hit != null:
			var elapsed := due.completed_ticks_since(owner.last_wrath_hit)
			if elapsed < 0:
				return -1.0
			@warning_ignore("integer_division")
			owner.wrath_hits = maxi(0, owner.wrath_hits - elapsed / DECAY_TICKS)
		owner.wrath_hits = mini(MAX_WRATH_HITS, owner.wrath_hits + 1)
		owner.last_wrath_hit = due
		return radius + (owner.wrath_hits - 1) * RADIUS_STEP

	func damage_for(hit: Hit, rank: int) -> Quantity:
		if rank < 3:
			return first if rank == 1 else second
		var limit := Quantity.from_count(WRATH_LOSS_LIMIT)
		var loss := Quantity.from_count(0)
		for component: ComponentReceipt in hit.components:
			var debits: Array[Quantity] = [component.hostile_hp_removed]
			for layer: LayerReceipt in component.barriers:
				debits.append(layer.absorbed)
			for debit: Quantity in debits:
				if debit.compare(limit) >= 0:
					loss = limit
					break
				loss = loss.add(debit)
				if loss == null:
					return null
				if loss.compare(limit) >= 0:
					loss = limit
					break
			if loss == limit:
				break
		var rate := WRATH_RATE_BP if rank == 3 else WRATH_RANK_FOUR_RATE_BP
		var bonus := loss.multiply(Quantity.from_count(rate, 4))
		var multiplier := Quantity.from_count(1).add(bonus) if bonus != null else null
		return second.multiply(multiplier) if multiplier != null else null

var _wakes: Array[Wake] = []
var _forced_creature_masks: Dictionary[StringName, int] = {}
var _impact_discovery_masks: Dictionary[StringName, int] = {}
var _formation_impact_owners: Dictionary[StringName, bool] = {}
var _cinder_transfer_shares: Dictionary[StringName, int] = {}
var _glacial_rules: Dictionary[StringName, GlacialImpactRule] = {}
var _vital_exchange: Dictionary[StringName, VitalExchangeBinding] = {}
var _reprisal_rules: Dictionary[StringName, ReprisalRule] = {}
var _fracture_queues: Dictionary[StringName, RunRewardQueue] = {}
var _convergence_rules: Dictionary[StringName, CombatConvergence] = {}
var _convergence_windows: Dictionary[StringName, CombatSourceWindow] = {}
var _burst_rules: Dictionary[StringName, CombatCollisionBurst] = {}
var _death_bloom_rules: Dictionary[StringName, CombatDeathBloom] = {}
var _catalytic_damage: Dictionary[StringName, Quantity] = {}
var _bloodfire_rules: Dictionary[StringName, BloodfireRule] = {}
var _bloodfire: Array[BloodfireField] = []
var _transmutations: Array[CombatTransmutation] = []
var _echoes: Array[Echo] = []
var _actors: Dictionary[StringName, CombatantState] = {}
var _bleeds: Dictionary[StringName, CombatBleedLedger] = {}
var _burns: Dictionary[StringName, Dictionary] = {}
var _actions: Dictionary[String, Commitment] = {}
var _weapon_echo_payments: Dictionary[String, WeaponEchoPayment] = {}
var _claimed_weapon_echo_parents: Dictionary[String, bool] = {}
var _last_published_group: WaveResult
var _hp_activations: Dictionary[String, Commitment] = {}
var _latest_activation: Dictionary[String, int] = {}
var _impacts: Dictionary[String, Impact] = {}
var _mine_entries: Dictionary[String, MineEntry] = {}
var _tether_expiries: Dictionary[String, CombatTether.Expiry] = {}
var _queue := CombatRootQueue.new()
var _closed: CombatInstant
var _fault: StringName
var _fault_wave: int
var _group: Group
var _geometry: Dictionary[StringName, RealmGeometry] = {}
var _environment_serial: int
var _blocker_masks: Dictionary[StringName, int] = {}
var _arena: RealmGeometry
var _retired_actors: Dictionary[StringName, bool] = {}
var _retired_companions: Dictionary[StringName, CombatantState] = {}
var _creator: StringName
var _eligible: Array[StringName] = []
var _terminal: Terminal
var _physical_mitigation := Quantity.from_count(100)
var _magical_mitigation := Quantity.from_count(100)

var terminal: Terminal:
	get: return _terminal


func add_actor(actor: CombatantState) -> bool:
	if (not _accepting() or actor == null or not actor.is_valid() or _actors.has(actor.id)
			or (_arena != null and (actor.realm != _arena.realm_id or _retired_actors.has(actor.id)))):
		return false
	_actors[actor.id] = actor.copy()
	return true


func actor_snapshot(id: StringName) -> CombatantState:
	var actor: CombatantState = _actors.get(id)
	return actor.copy() if actor != null else null


## Payment, the companion life and its body enter the same open boundary.
func deploy_companion(action: CombatAction, companion: CombatantState, at: RealmSweep.Point,
		radius: float, category: int) -> bool:
	var source := _activation_source(action)
	if (source == null or source.provenance != CombatOrigin.Provenance.SEAT or not source.controller.is_empty()
			or action.hp_cost != null or companion == null or not companion.is_valid()
			or companion.provenance != source.provenance or companion.owner != source.owner
			or companion.controller != source.id or companion.realm != source.realm or _actors.has(companion.id)):
		return false
	if _retired_actors.has(companion.id):
		var previous: CombatantState = _retired_companions.get(companion.id)
		if (previous == null or previous.controller != source.id or previous.owner != source.owner
				or companion.life - 1 != previous.life):
			return false
	var floor: RealmGeometry = _geometry.get(source.realm)
	var paid := source.copy()
	if floor == null or not paid.pay_activation(action) or not floor.add_circle(companion.id, 0, at, radius, category):
		return false
	_actors[paid.id] = paid
	_actors[companion.id] = companion.copy()
	_retired_companions.erase(companion.id)
	_retired_actors.erase(companion.id)
	_latest_activation[action.origin.activation_stream_key()] = action.origin.activation
	return true


## Despawn an exact controlled life without manufacturing an elimination.
func retire_companion(id: StringName, controller: StringName, life: int) -> bool:
	var actor: CombatantState = _actors.get(id)
	if (not _accepting() or controller.is_empty() or actor == null or actor.controller != controller
			or actor.provenance != CombatOrigin.Provenance.SEAT or actor.life != life):
		return false
	var floor: RealmGeometry = _geometry.get(actor.realm)
	if floor == null or floor.circle_center(id, 0) == null:
		return false
	var staged := floor.fork()
	for slot: int in staged.circle_slots(id):
		if not staged.remove_mutable(id, slot):
			return false
	floor.adopt(staged)
	_actors.erase(id)
	_bleeds.erase(id)
	_burns.erase(id)
	return true


func bind_vital_exchange(actor: StringName, rewards: RunRewardQueue, tuning: StarterCombatRules) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or rewards == null or rewards.bound_seat != source.owner
			or tuning == null or _vital_exchange.has(source.owner)):
		return false
	var binding := VitalExchangeBinding.new()
	binding.rewards = rewards
	binding.first = tuning.vital_exchange(1)
	binding.second = tuning.vital_exchange(2)
	if not binding.first.is_valid() or not binding.second.is_valid():
		return false
	_vital_exchange[source.owner] = binding
	return true


func bind_fracture(actor: StringName, rewards: RunRewardQueue) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or rewards == null or rewards.bound_seat != source.owner
			or _fracture_queues.has(source.owner)):
		return false
	_fracture_queues[source.owner] = rewards
	return true


func bind_convergence(actor: StringName, rewards: RunRewardQueue, weapon: StringName, hostiles: int) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or rewards == null or rewards.bound_seat != source.owner
			or weapon.is_empty() or hostiles <= 0 or _convergence_rules.has(source.owner)):
		return false
	_convergence_rules[source.owner] = CombatConvergence.new(rewards, weapon, hostiles)
	return true


func bind_collision_burst(actor: StringName, rewards: RunRewardQueue, hostiles: int) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or rewards == null or rewards.bound_seat != source.owner
			or hostiles <= 0 or _burst_rules.has(source.owner)):
		return false
	var rule := CombatCollisionBurst.new()
	rule.actor = actor
	rule.rewards = rewards
	rule.hostiles = hostiles
	rule.first = rewards.prepared_base_damage(12)
	rule.second = rewards.prepared_base_damage(16)
	if rule.first == null or rule.second == null:
		return false
	_burst_rules[source.owner] = rule
	return true


func bind_death_bloom(actor: StringName, rewards: RunRewardQueue, hostiles: int) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or rewards == null or rewards.bound_seat != source.owner
			or hostiles <= 0 or _death_bloom_rules.has(source.owner)):
		return false
	var rule := CombatDeathBloom.create(actor, rewards, hostiles)
	if rule == null:
		return false
	_death_bloom_rules[source.owner] = rule
	return true


func bind_reprisal(actor: StringName, rewards: RunRewardQueue, tuning: StarterCombatRules, hostiles: int) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or rewards == null or rewards.bound_seat != source.owner
			or tuning == null or _reprisal_rules.has(source.owner) or hostiles <= 0
			or tuning.reprisal_rank_one_damage <= 0 or tuning.reprisal_rank_two_damage < tuning.reprisal_rank_one_damage
			or not is_finite(tuning.reprisal_radius) or tuning.reprisal_radius <= 0.0
			or tuning.reprisal_cooldown <= 0 or tuning.reprisal_cooldown > RunAuthority.MAX_TICK):
		return false
	var rule := ReprisalRule.new()
	rule.rewards = rewards
	rule.first = rewards.prepared_base_damage(tuning.reprisal_rank_one_damage)
	rule.second = rewards.prepared_base_damage(tuning.reprisal_rank_two_damage)
	if rule.first == null or rule.second == null:
		return false
	rule.radius = tuning.reprisal_radius
	rule.cooldown = tuning.reprisal_cooldown
	rule.hostiles = hostiles
	_reprisal_rules[source.owner] = rule
	return true


func equip_forced_creature_contacts(actor: StringName, hostile_mask: int) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or hostile_mask <= 0 or _forced_creature_masks.has(source.owner)):
		return false
	_forced_creature_masks[source.owner] = hostile_mask
	return true


func bind_impact_discovery(actor: StringName, hostile_mask: int) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or hostile_mask <= 0 or _impact_discovery_masks.has(source.owner)):
		return false
	_impact_discovery_masks[source.owner] = hostile_mask
	return true


func bind_formation_impacts(actor: StringName) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or _formation_impact_owners.has(source.owner)):
		return false
	_formation_impact_owners[source.owner] = true
	return true


func equip_glacial_impact(actor: StringName, tuning: StarterCombatRules) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or _glacial_rules.has(source.owner) or tuning == null):
		return false
	var rule := GlacialImpactRule.new()
	rule.max_damage = Quantity.from_count(tuning.glacial_max_damage)
	rule.full_strength = tuning.glacial_full_strength
	rule.min_approach_distance = tuning.glacial_min_approach_distance
	_glacial_rules[source.owner] = rule
	return true


func equip_cinder_transfer(actor: StringName, share_basis_points: int) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or not _forced_creature_masks.has(source.owner)
			or _cinder_transfer_shares.has(source.owner) or share_basis_points <= 0
			or share_basis_points >= RunPreparation.BASIS_POINTS):
		return false
	_cinder_transfer_shares[source.owner] = share_basis_points
	return true


func equip_catalytic_reaction(actor: StringName, damage: Quantity) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or not source.controller.is_empty() or damage == null or damage.sign_value <= 0
			or _catalytic_damage.has(source.owner)):
		return false
	_catalytic_damage[source.owner] = damage
	return true


func equip_bloodfire(actor: StringName, tuning: StarterCombatRules, hostiles: int, rewards: RunRewardQueue = null) -> bool:
	var source: CombatantState = _actors.get(actor)
	if (not _accepting() or source == null or source.provenance != CombatOrigin.Provenance.SEAT
			or (rewards != null and rewards.bound_seat != actor)):
		return false
	if _bloodfire_rules.has(source.owner):
		return false
	var rule := BloodfireRule.new()
	rule.damage = Quantity.from_count(tuning.bloodfire_damage)
	rule.radius = tuning.bloodfire_radius
	rule.duration = tuning.bloodfire_duration
	rule.period = tuning.bloodfire_period
	rule.hostile_mask = hostiles
	rule.rewards = rewards
	_bloodfire_rules[source.owner] = rule
	return true


func bloodfire_cues(actor: StringName, realm: StringName) -> Array[FieldCue]:
	var result: Array[FieldCue] = []
	var source: CombatantState = _actors.get(actor)
	if source == null or not _bloodfire_rules.has(source.owner):
		return result
	for field: BloodfireField in _bloodfire:
		if field.realm == realm and field.origin.owner == source.owner:
			var cue := FieldCue.new()
			cue.center = PlayerControlState.copy_point(field.center)
			cue.radius = field.rule.radius
			cue.began = field.began
			cue.ends = field.ends
			result.append(cue)
	return result


func place_transmutation(action: CombatAction, center: RealmSweep.Point, hostiles: int, duration: int,
		resonance: bool = false) -> bool:
	var source := _activation_source(action)
	if (source == null or not source.controller.is_empty() or not _catalytic_damage.has(source.owner)
			or action.family != CombatTransmutation.ID
			or action.hp_cost != null or center == null or not is_finite(center.x) or not is_finite(center.y)
			or hostiles <= 0 or has_transmutation(source.owner)
			or (resonance and action.components.size() != 1)):
		return false
	var placed := CombatTransmutation.new()
	placed.action = action.copy()
	placed.realm = source.realm
	placed.center = PlayerControlState.copy_point(center)
	placed.hostiles = hostiles
	if resonance:
		placed.resonance_visit = source.realm_visit
	placed.cadence = CombatDeliverySchedule.create(action.origin.committed_at, duration, CombatTransmutation.PERIOD)
	if placed.cadence == null:
		return false
	placed.ends = action.origin.committed_at.tick + duration
	var commitment := commit(action)
	if commitment.is_empty() or not finish_delivery(commitment):
		return false
	_transmutations.append(placed)
	return true


func has_transmutation(owner: StringName) -> bool:
	return _transmutations.any(func(field: CombatTransmutation) -> bool: return field.action.origin.owner == owner)


func transmutation_cues(actor: StringName, realm: StringName, mark_cues: Array[FieldCue]) -> Array[FieldCue]:
	var result: Array[FieldCue] = []
	for field: CombatTransmutation in _transmutations:
		if field.action.source != actor or field.realm != realm:
			continue
		var cue := FieldCue.new()
		cue.center = field.center
		cue.radius = CombatTransmutation.RADIUS
		cue.began = field.action.origin.committed_at.tick
		cue.ends = field.ends
		result.append(cue)
		for id: StringName in field.marks:
			var primary: CombatantState = _actors.get(id)
			var at := _geometry[realm].circle_center(id, 0)
			if primary != null and primary.is_alive() and primary.life == field.marks[id][0] and at != null:
				var mark := FieldCue.new()
				mark.center = at
				mark.radius = _geometry[realm].circle_radius(id, 0)
				mark.began = cue.began
				mark.ends = cue.ends
				mark_cues.append(mark)
	return result


## Sample the published life and health for spatial decisions and readback.
func actor_vitals(id: StringName) -> ActorVitals:
	var actor: CombatantState = _actors.get(id)
	if actor == null:
		return null
	var result := ActorVitals.new()
	result.realm = actor.realm
	result.life = actor.life
	result.realm_visit = actor.realm_visit
	result.hp = actor.hp.amount
	result.maximum = actor.max_hp
	return result


## Only the published status on a living opponent can support the fact.
func sustained_weapon_bleed(actor: StringName, now: CombatInstant, ticks: int, minimum_hp: Quantity) -> Dictionary:
	var source: CombatantState = _actors.get(actor)
	if (_group != null or _bleeds.is_empty() or source == null or not source.is_alive()
			or source.provenance != CombatOrigin.Provenance.SEAT or source.owner != actor
			or now == null or ticks <= 0 or minimum_hp == null or minimum_hp.sign_value <= 0):
		return {}
	var selected: CombatantState
	var began: CombatInstant
	var elapsed: int
	for id: StringName in _bleeds:
		var target := _actors[id]
		if (target.realm != source.realm or target.provenance != CombatOrigin.Provenance.SPAWN
				or not target.is_alive() or target.max_hp.compare(minimum_hp) < 0
				or (selected != null and String(selected.id) <= String(id))):
			continue
		var start := _bleeds[id].weapon_bleed_since(actor, now)
		var age := now.completed_ticks_since(start)
		if age >= ticks:
			selected = target
			began = start
			elapsed = age
	if selected == null:
		return {}
	return {"target": selected.id, "target_life": selected.life, "source_life": source.life,
		"began": began.tick, "verified_at": now.tick, "elapsed": elapsed}


## Called once before the seat's automatic attack decisions on this step.
func advance_tempo(id: StringName, tick: int, basis_points: int, prepared_bonus: int, weapon_period: int) -> bool:
	var actor: CombatantState = _actors.get(id)
	if not _accepting() or actor == null or basis_points <= 0 or basis_points >= RunPreparation.BASIS_POINTS:
		return false
	actor.advance_tempo(tick, basis_points, prepared_bonus, weapon_period)
	return true


func voluntary_movement_multiplier(id: StringName, tick: int) -> float:
	var actor: CombatantState = _actors.get(id)
	if actor == null:
		return NAN
	if actor.chill == null:
		return 1.0
	var resistance := Quantity.from_count(actor.slow_resistance_basis_points, 4)
	var slow := actor.chill.strongest_at(CombatInstant.at_tick(tick), resistance)
	var units: Variant = slow.native_at_scale(8) if slow != null else null
	if not units is int:
		return NAN
	return maxf(0.20, 1.0 - float(units) / 100_000_000.0)


func is_chilled(id: StringName, tick: int) -> bool:
	var actor: CombatantState = _actors.get(id)
	return (actor != null and actor.is_alive() and actor.chill != null
		and actor.chill.is_active(CombatInstant.at_tick(tick)))


## Absolute HP changes at the closed run boundary. No hit or recovery is emitted.
func change_max_hp(id: StringName, life: int, maximum: Quantity) -> bool:
	var actor: CombatantState = _actors.get(id)
	return _accepting() and actor != null and actor.life == life and actor.change_max_hp(maximum)


## Loss of input control fences new commitments by this seat and its summons.
## Already committed effects still follow their original continuation rule.
func set_player_control(id: StringName, life: int, enabled: bool) -> bool:
	var actor: CombatantState = _actors.get(id)
	if not _accepting() or not _is_player_life(actor, life):
		return false
	actor.accepts_new_actions = enabled
	return true


func revive_player(id: StringName, life: int, now: CombatInstant,
		hp_fraction: Quantity, protection_ticks: int) -> bool:
	var actor: CombatantState = _actors.get(id)
	if (not _accepting() or not _is_player_life(actor, life) or actor.is_alive() or life == Quantity.INT_MAX
			or actor.max_hp == null or now == null or hp_fraction == null or hp_fraction.sign_value <= 0
			or hp_fraction.compare(Quantity.from_count(1)) > 0 or protection_ticks <= 0):
		return false
	if _closed != null and _closed.order_against(now) not in [RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]:
		return false
	var protection := now.after_ticks(protection_ticks)
	var restored := actor.max_hp.multiply(hp_fraction)
	if protection == null or restored == null or restored.sign_value <= 0:
		return false
	actor.life += 1
	actor.hp = QuantityLayerLedger.Pool.new(restored, QuantityErrorBounds.new())
	actor.chill = null
	actor.thermal_shock_ready.clear()
	actor.revival_protected_until = protection
	actor.last_wrath_hit = null
	actor.wrath_hits = 0
	actor.last_recovery_surge = null
	actor.end_rates(CombatAction.Damage.PHYSICAL | CombatAction.Damage.MAGICAL)
	return true


## Restore an authored enemy life at a closed boundary. Work already in
## flight keeps the old activation and can never hit this new life by replay.
func reanimate_spawn(id: StringName, life: int, now: CombatInstant, fraction: Quantity) -> bool:
	var actor: CombatantState = _actors.get(id)
	if (not _accepting() or actor == null or actor.provenance != CombatOrigin.Provenance.SPAWN
			or actor.life != life or actor.is_alive() or life == Quantity.INT_MAX or actor.max_hp == null
			or _closed == null or _closed.order_against(now) != RealmCircleTime.Order.SAME
			or fraction == null or fraction.sign_value <= 0 or fraction.compare(Quantity.from_count(1)) > 0):
		return false
	var restored := actor.max_hp.multiply(fraction)
	if restored == null or restored.sign_value <= 0:
		return false
	actor.life += 1
	actor.hp = QuantityLayerLedger.Pool.new(restored, QuantityErrorBounds.new())
	actor.chill = null
	actor.thermal_shock_ready.clear()
	actor.statuses.clear()
	actor.fracture = null
	actor.barriers.clear()
	actor.end_rates(CombatAction.Damage.PHYSICAL | CombatAction.Damage.MAGICAL)
	return true


## Move the physical player and its unchanged life between realized realms.
## Previously admitted contacts still refer to the old visit.
func transfer_player(id: StringName, life: int, from: RealmGeometry, destination: RealmGeometry,
		at: RealmSweep.Point) -> bool:
	var actor: CombatantState = _actors.get(id)
	if (not _accepting() or not _is_player_life(actor, life) or not actor.is_alive()
			or actor.realm_visit == Quantity.INT_MAX or from == null or destination == null or at == null
			or actor.realm != from.realm_id or from == destination or _geometry.get(from.realm_id) != from
			or _geometry.get(destination.realm_id) != destination):
		return false
	var radius := from.circle_radius(id, 0)
	var category := from.circle_category(id, 0)
	if radius <= 0.0 or category <= 0:
		return false
	var clearance := destination.certify_circle_snapshot(destination.realm_id, at, radius,
		_blocker_masks[destination.realm_id])
	if clearance == null or not clearance.contacts.is_empty() or not clearance.unresolved.is_empty():
		return false
	var departure := from.fork()
	var arrival := destination.fork()
	if not departure.remove_mutable(id, 0) or not arrival.add_circle(id, 0, at, radius, category):
		return false
	from.adopt(departure)
	destination.adopt(arrival)
	actor.realm = destination.realm_id
	actor.realm_visit += 1
	return true


## Draft all arrivals before changing either side of the gateway.
func stage_arena(now: CombatInstant, arena: RealmGeometry, blockers: int,
		arrivals: Array[ArenaArrival]) -> ArenaTransfer:
	if (not _accepting() or _arena != null or _closed == null or now == null
			or _closed.order_against(now) != RealmCircleTime.Order.SAME
			or arena == null or arena.realm_id != RunSetup.FINAL_REALM or _geometry.has(arena.realm_id)
			or blockers <= 0 or arrivals.is_empty() or arrivals.size() > RunSetup.MAX_SEATS):
		return null
	var transfer := ArenaTransfer.new()
	transfer._arena = arena
	transfer._arena_draft = arena.fork()
	transfer._revisions[arena] = arena.revision
	transfer._blockers = blockers
	transfer._boundary = now
	for move: ArenaArrival in arrivals:
		if move == null or move.source == null or move.at == null or transfer._players.has(move.actor):
			return null
		var actor: CombatantState = _actors.get(move.actor)
		var source := move.source
		if (not _is_player_life(actor, move.life) or actor.is_alive() != move.alive
				or actor.realm_visit == Quantity.INT_MAX or actor.realm != source.realm_id
				or _geometry.get(source.realm_id) != source):
			return null
		var departure := transfer._departure_from(source)
		if not _draft_arena_body(move.actor, source, departure, transfer._arena_draft, move.at, blockers):
			return null
		transfer._players[move.actor] = actor
	for companion: CombatantState in _actors.values():
		if companion.provenance != CombatOrigin.Provenance.SEAT or not transfer._players.has(companion.controller):
			continue
		var source: RealmGeometry = _geometry.get(companion.realm)
		if source == null or source.circle_center(companion.id, 0) == null:
			return null
		var departure := transfer._departure_from(source)
		for slot: int in source.circle_slots(companion.id):
			if not departure.remove_mutable(companion.id, slot):
				return null
		transfer._companions[companion.id] = companion
	return transfer


static func _draft_arena_body(id: StringName, source: RealmGeometry, departure: RealmGeometry,
		arrival: RealmGeometry, at: RealmSweep.Point, blockers: int) -> bool:
	var anchor := source.circle_center(id, 0)
	if anchor == null:
		return false
	for slot: int in source.circle_slots(id):
		var start := source.circle_center(id, slot)
		var finish := RealmSweep.Point.new(at.x + (start.x - anchor.x), at.y + (start.y - anchor.y))
		var radius := source.circle_radius(id, slot)
		var clear := arrival.certify_circle_snapshot(arrival.realm_id, finish, radius, blockers, id)
		if (clear == null or not clear.contacts.is_empty() or not clear.unresolved.is_empty()
				or not departure.remove_mutable(id, slot)
				or not arrival.add_circle(id, slot, finish, radius, source.circle_category(id, slot))):
			return false
	return true


## Retire old spatial work without resolving hits or expiry reactions.
## Character-owned health, cooldowns and attached status clocks carry over.
func enter_arena(transfer: ArenaTransfer, now: CombatInstant) -> bool:
	if (transfer == null or now == null or not _accepting() or _arena != null or _closed == null
			or transfer._boundary == null or transfer._players.is_empty()
			or _closed.order_against(now) != RealmCircleTime.Order.SAME
			or transfer._boundary.order_against(now) != RealmCircleTime.Order.SAME):
		return false
	for floor: RealmGeometry in transfer._revisions:
		if floor.revision != transfer._revisions[floor]:
			return false
	for id: StringName in transfer._players:
		if _actors.get(id) != transfer._players[id]:
			return false
	for id: StringName in transfer._companions:
		if _actors.get(id) != transfer._companions[id]:
			return false
	var carried: Dictionary[StringName, CombatBleedLedger] = {}
	var carried_burns: Dictionary[StringName, Dictionary] = {}
	for id: StringName in transfer._players:
		if _bleeds.has(id):
			carried[id] = _bleeds[id]
		if _burns.has(id):
			carried_burns[id] = _burns[id]
	for source: RealmGeometry in transfer._departures:
		source.adopt(transfer._departures[source])
	_arena = transfer._arena
	_arena.adopt(transfer._arena_draft)
	for id: StringName in _actors:
		if not transfer._players.has(id):
			_retired_actors[id] = true
	_retired_companions = transfer._companions.duplicate()
	_actors = transfer._players.duplicate()
	for actor: CombatantState in _actors.values():
		actor.realm = _arena.realm_id
		actor.realm_visit += 1
	_geometry = {_arena.realm_id: _arena}
	_blocker_masks = {_arena.realm_id: transfer._blockers}
	_retire_combat_work()
	_bleeds = carried
	_burns = carried_burns
	return true


func arena_started() -> bool:
	return _arena != null


static func _is_player_life(actor: CombatantState, life: int) -> bool:
	return (actor != null and actor.life == life and actor.provenance == CombatOrigin.Provenance.SEAT
		and actor.controller.is_empty())


## Called by the run at the closed boundary when the authored change is due.
func adjust_barrier(id: StringName, life: int, layer_id: StringName, generation: int,
		kind: BarrierAdjustment, amount: Quantity = null) -> BarrierChange:
	var actor: CombatantState = _actors.get(id)
	if not _accepting() or actor == null or actor.life != life or kind not in BarrierAdjustment.values():
		return null
	if (kind == BarrierAdjustment.REMOVE and amount != null
			or kind != BarrierAdjustment.REMOVE and (amount == null or amount.sign_value < 0)):
		return null
	for layer: CombatantState.Barrier in actor.barriers:
		if layer.id != layer_id or layer.generation != generation:
			continue
		var after: QuantityLayerLedger.Pool
		var reason := BarrierEnd.REMOVED
		match kind:
			BarrierAdjustment.CAP:
				reason = BarrierEnd.CLAMPED
				after = CombatantState.cap_pool(layer.pool, amount)
			BarrierAdjustment.DECAY:
				reason = BarrierEnd.DECAYED
				var debit := QuantityThresholdDebit.resolve(layer.pool.amount, layer.pool.error,
					QuantityFraction.from_amount(amount), amount)
				if debit != null:
					after = QuantityLayerLedger.Pool.new(debit.remaining, debit.error)
			BarrierAdjustment.REMOVE:
				after = QuantityLayerLedger.Pool.new(Quantity.from_count(0), QuantityErrorBounds.new())
		if after == null:
			return null
		var change := BarrierChange.new()
		change.removed = layer.pool.amount.subtract(after.amount)
		if change.removed == null:
			return null
		change.remaining = after.amount
		if change.remaining.sign_value == 0:
			change.ended = _barrier_end(actor, layer, reason)
			actor.barriers.erase(layer)
			actor.end_rates(layer.mask)
		else:
			layer.pool = after
		return change
	return null


func set_defense(id: StringName, life: int, kind: CombatAction.Damage, defense: CombatantState.Defense) -> bool:
	var actor: CombatantState = _actors.get(id)
	if (not _accepting() or actor == null or actor.life != life or defense == null or not defense.is_valid()):
		return false
	match kind:
		CombatAction.Damage.PHYSICAL: actor.physical = defense.copy()
		CombatAction.Damage.MAGICAL: actor.magical = defense.copy()
		_: return false
	return true


func attach_geometry(geometry: RealmGeometry, blocker_mask: int) -> bool:
	if not _accepting() or _arena != null or geometry == null or geometry.realm_id.is_empty() or blocker_mask <= 0:
		return false
	_geometry[geometry.realm_id] = geometry
	_blocker_masks[geometry.realm_id] = blocker_mask
	return true


## The run owns the roster and current survival eligibility (including grace).
func configure_terminal(creator: StringName, eligible: Array[StringName]) -> bool:
	if not _accepting() or not _actors.has(creator) or creator in eligible:
		return false
	for id: StringName in eligible:
		if not _actors.has(id):
			return false
	_creator = creator
	_eligible = eligible.duplicate()
	return true


## The roster owner can close an ordinary wipe after its causal group or idle
## grace boundary. An already decided Creator outcome keeps precedence.
func end_party_defeat() -> bool:
	if not _accepting():
		return false
	_terminal = Terminal.DEFEAT
	_retire_combat_work()
	return true


## Ordinary costs settle now. An HP-priced activation returns a provisional
## key and settles at its own instant, before the group's contacts.
func commit(action: CombatAction) -> String:
	var source := _activation_source(action)
	if source == null:
		return ""
	var origin := action.origin
	var held := _hold(action, source.realm)
	var key := origin.occurrence_key()
	if action.hp_cost != null:
		if _queue.admit(origin, origin.committed_at) != CombatRootQueue.Result.ACCEPTED:
			return ""
		held.payment_pending = true
		_hp_activations[key] = held
	elif not source.pay_activation(action):
		return ""
	_actions[key] = held
	_latest_activation[origin.activation_stream_key()] = origin.activation
	return key


## Only a published, paid weapon hit can reserve this later activation.
func schedule_weapon_echo(action: CombatAction, parent: Hit, realm: StringName) -> String:
	if (not _accepting() or action == null or not action.is_valid() or not WeaponEchoStrike.is_copy(action)
			or action.hp_cost != null or action.continuation != CombatAction.Continuation.COMMITTED
			or _last_published_group == null or not parent in _last_published_group.hits
			or _last_published_group.due.order_against(_closed) != RealmCircleTime.Order.SAME
			or _last_published_group.due.tick > RunAuthority.MAX_TICK - WeaponEchoStrike.DELAY
			or not WeaponEchoStrike.is_parent_hit(parent, action)):
		return ""
	var source: CombatantState = _actors.get(action.source)
	if not _is_player_life(source, action.source_life) or source.realm != realm or source.owner != action.origin.owner:
		return ""
	# All direct contacts from one activation share this claim.
	var parent_claim := "%s/%d" % [parent.origin.activation_stream_key(), parent.origin.activation]
	var key := action.origin.occurrence_key()
	if _claimed_weapon_echo_parents.has(parent_claim) or _weapon_echo_payments.has(key):
		return ""
	var waiting := WeaponEchoPayment.new()
	waiting.action = action.copy()
	waiting.realm = realm
	waiting.visit = source.realm_visit
	waiting.parent_hit_tick = _last_published_group.due.tick
	_weapon_echo_payments[key] = waiting
	_claimed_weapon_echo_parents[parent_claim] = true
	return key


## The geometry owner releases a due copy against current cover. The original
## life can still spend its captured ordinary costs after death or lost control.
func release_weapon_echo(key: String, actor: StringName, realm: StringName, tick: int,
		wave_center: RealmSweep.Point = null) -> String:
	var waiting: WeaponEchoPayment = _weapon_echo_payments.get(key)
	if not _accepting() or waiting == null or waiting.realm != realm or waiting.action.source != actor:
		return ""
	if wave_center != null and (waiting.action.shockwave == null or not is_finite(wave_center.x)
			or not is_finite(wave_center.y)):
		return ""
	var parent_tick := waiting.parent_hit_tick
	if tick < parent_tick + ceili(WeaponEchoStrike.DELAY / 2.0) or tick > parent_tick + WeaponEchoStrike.DELAY:
		return ""
	var now := CombatInstant.at_tick(tick)
	if now == null or (_closed != null and _closed.order_against(now) != RealmCircleTime.Order.BEFORE):
		return ""
	_weapon_echo_payments.erase(key)
	var source: CombatantState = _actors.get(actor)
	if (not _is_player_life(source, waiting.action.source_life) or source.realm != realm
			or source.realm_visit != waiting.visit):
		return ""
	waiting.action.origin.committed_at = now
	if wave_center != null:
		waiting.action.shockwave.center = PlayerControlState.copy_point(wave_center)
	if not source.pay_activation(waiting.action):
		return ""
	_actions[key] = _hold(waiting.action, realm)
	return key


func discard_weapon_echo(key: String) -> void:
	_weapon_echo_payments.erase(key)


## Some authored deliveries pay only for a particular eligible target. Stage
## the payment, then publish it only when that one contact is admitted.
func commit_for_target(action: CombatAction, realm: StringName, start_tick: int, contact: RealmGeometry.Contact,
		target_life: int, hostile: bool) -> CombatRootQueue.Result:
	var source := _activation_source(action)
	if source == null or action.hp_cost != null or source.realm != realm or contact == null:
		return CombatRootQueue.Result.INVALID
	var target: CombatantState = _actors.get(contact.entity)
	if target == null or not target.is_alive() or target.life != target_life or target.realm != realm:
		return CombatRootQueue.Result.INVALID
	var draft := source.copy()
	if not draft.pay_activation(action):
		return CombatRootQueue.Result.INVALID
	var origin := action.origin
	var key := origin.occurrence_key()
	_actions[key] = _hold(action, realm)
	var admitted := admit_contact(key, 1, realm, start_tick, contact, target_life, hostile)
	_actions.erase(key)
	if admitted == CombatRootQueue.Result.ACCEPTED:
		_actors[draft.id] = draft
		_latest_activation[origin.activation_stream_key()] = origin.activation
	return admitted


func _activation_source(action: CombatAction) -> CombatantState:
	if not _accepting() or action == null or not action.is_valid() or WeaponEchoStrike.is_copy(action):
		return null
	var source: CombatantState = _actors.get(action.source)
	var controller := _controller(_actors, source) if source != null else null
	var origin := action.origin
	if (source == null or source.life != action.source_life or not source.is_alive()
			or controller == null or not controller.is_alive() or not controller.accepts_new_actions
			or source.owner != origin.owner or source.provenance != origin.provenance
			or (_closed != null and _closed.order_against(origin.committed_at) != RealmCircleTime.Order.BEFORE)
			or origin.activation <= int(_latest_activation.get(origin.activation_stream_key(), 0))):
		return null
	return source


func _hold(action: CombatAction, realm: StringName) -> Commitment:
	var held := Commitment.new()
	held.action = action.copy()
	held.action.fracture_duration = CombatFracture.DURATION
	if action.origin.provenance == CombatOrigin.Provenance.SEAT and action.family in CombatFracture.PRIMARY_FAMILIES:
		var powers: RunRewardQueue = _fracture_queues.get(action.origin.owner)
		if powers != null:
			held.action.fracture_duration = StarterCombatRules.lingering_duration(CombatFracture.DURATION,
				powers.rank(StarterCombatRules.LINGERING_ESSENCE))
	held.realm = realm
	if action.shockwave != null:
		held.action.shockwave = null
		held.shockwave = held.action.copy()
		held.shockwave.components[0].base = action.shockwave.base
		held.shockwave.push_center = PlayerControlState.copy_point(action.shockwave.center)
		held.shockwave.radial_distance = action.shockwave.distance
		held.shockwave.displacement = null
		held.shockwave.radial_pull = false
	return held


## The delivery owner retires its commitment when it can produce no further
## contacts. Already admitted impacts keep the frozen action.
func finish_delivery(key: String) -> bool:
	return _accepting() and _actions.erase(key)


## The closing delivery supplies the endpoints it owns at natural expiry.
## Admit the paid origin once and evaluate contact after the ordinary waves.
func stage_tether_expiry(key: String, now: CombatInstant, expiry: CombatTether.Expiry) -> bool:
	var held: Commitment = _actions.get(key)
	if (not _accepting() or held == null or expiry == null or now == null or held.payment_pending
			or expiry.first == null or expiry.last == null or held.realm != expiry.realm
			or held.action.family != ArcaneTether.FAMILY or held.action.origin.delivery_part != 0
			or held.action.origin.provenance != CombatOrigin.Provenance.SEAT
			or held.action.origin.source_slot != ArcaneTether.SLOT or held.action.components.size() != 1
			or held.action.components[0].kind != CombatAction.Damage.MAGICAL
			or held.action.origin.committed_at.order_against(now) != RealmCircleTime.Order.BEFORE
			or (_closed != null and _closed.order_against(now) != RealmCircleTime.Order.BEFORE)):
		return false
	var part := held.action.components[0].copy()
	part.base = CombatBurn.scaled_resonance(part.base, now.completed_ticks_since(held.action.origin.committed_at))
	if part.base == null or _queue.admit(held.action.origin, now) != CombatRootQueue.Result.ACCEPTED:
		return false
	expiry.action = CombatAction.new()
	expiry.action.source = held.action.source
	expiry.action.source_life = held.action.source_life
	expiry.action.family = CombatBurn.FINAL_RESONANCE
	expiry.action.origin = held.action.origin.copy()
	expiry.action.components = [part]
	_tether_expiries[key] = expiry
	return true


static func _outer_edge_action(action: CombatAction) -> CombatAction:
	var amplified := action.copy()
	var multiplier := Quantity.from_count(StarterCombatRules.OUTER_EDGE_PERCENT, 2)
	for component: CombatAction.Component in amplified.components:
		component.base = component.base.multiply(multiplier)
	return amplified


func bind_mine(key: String, mine: CombatMineCharge, center: RealmSweep.Point, trigger_radius: float,
		blast_radius: float, targets: int, reference_radius: float = 0.0, echo_rank: int = 0) -> bool:
	var held: Commitment = _actions.get(key)
	if (not _accepting() or held == null or held.action.family != &"P03" or held.action.components.size() != 1
			or center == null or not is_finite(center.x) or not is_finite(center.y) or not is_finite(trigger_radius)
			or not is_finite(blast_radius) or trigger_radius <= 0 or blast_radius < trigger_radius or targets <= 0
			or not is_finite(reference_radius) or reference_radius < 0.0
			or echo_rank < 0 or echo_rank > 5
			or (reference_radius > 0.0) != held.action.outer_edge
			or (held.action.outer_edge and (reference_radius < trigger_radius or reference_radius >= blast_radius))
			or held.armed_mine != null or not held.parts.is_empty() or mine == null or mine.end_reason != CombatMineCharge.End.LIVE):
		return false
	if echo_rank > 0 and held.action.origin.source_slot not in [RunicMines.FIRST_SLOT, RunicMines.FIRST_SLOT + 1]:
		return false
	held.armed_mine = mine
	held.mine_center = PlayerControlState.copy_point(center)
	held.mine_trigger_radius = trigger_radius
	held.mine_blast_radius = blast_radius
	held.mine_echo_rank = echo_rank
	if echo_rank > 0:
		var source: CombatantState = _actors.get(held.action.source)
		held.mine_echo_visit = source.realm_visit if source != null else -1
	held.mine_reference_radius = reference_radius
	held.mine_targets = targets
	return true


## Register a prospective entry. A preceding combat group can eliminate the
## entrant before this instant, leaving the mine for another eligible crossing.
func offer_mine_entry(key: String, part: int, start_tick: int, contact: RealmGeometry.Contact) -> bool:
	if contact == null:
		return false
	var at := CombatInstant.at_contact(start_tick, contact.proof)
	var held: Commitment = _actions.get(key)
	var entrant: CombatantState = _actors.get(contact.entity)
	if (not _accepting() or held == null or held.armed_mine == null or part < 1 or held.parts.has(part)
			or entrant == null or not entrant.is_alive() or entrant.realm != held.realm or at == null
			or (_closed != null and _closed.order_against(at) != RealmCircleTime.Order.BEFORE)):
		return false
	var origin := held.action.origin.copy()
	origin.delivery_part = part
	var entry := MineEntry.new()
	entry.held = held
	entry.entrant = entrant.id
	entry.life = entrant.life
	entry.visit = entrant.realm_visit
	entry.realm = held.realm
	entry.proof = contact.proof.copy()
	if _queue.admit(origin, at) != CombatRootQueue.Result.ACCEPTED:
		return false
	held.parts[part] = true
	_mine_entries[origin.occurrence_key()] = entry
	return true


func _resolve_mine_entry(group: Group, origin: CombatOrigin, entry: MineEntry) -> bool:
	var held := entry.held
	var entrant := group.actors[entry.entrant]
	if (held.armed_mine.end_reason != CombatMineCharge.End.LIVE or held.armed_mine in group.detonations
			or not entrant.is_alive() or entrant.life != entry.life or entrant.realm_visit != entry.visit or entrant.realm != entry.realm):
		return true
	var geometry := _geometry[held.realm]
	var inside := geometry.certify_disk_at(held.realm, held.mine_center, held.mine_trigger_radius,
		entry.proof, held.mine_targets, held.action.source)
	if inside == null or not inside.unresolved.is_empty():
		return false
	var eligible := false
	for contact: RealmGeometry.Contact in inside.contacts:
		if contact.entity == entrant.id:
			eligible = true
			break
	if not eligible:
		return true
	var blast := geometry.certify_disk_at(held.realm, held.mine_center, held.mine_blast_radius,
		entry.proof, held.mine_targets, held.action.source)
	var potency := held.armed_mine.potency_at(group.receipt.due)
	if blast == null or not blast.unresolved.is_empty() or potency == null:
		return false
	var action := held.action.copy()
	action.components[0].base = potency
	if held.mine_echo_rank > 0 and group.receipt.due.tick <= RunAuthority.MAX_TICK - WeaponEchoStrike.DELAY - 12:
		var source: CombatantState = group.actors.get(action.source)
		if source != null and source.life == action.source_life and source.realm == held.realm and source.realm_visit == held.mine_echo_visit:
			var echo := WeaponEchoStrike.capture(action, held.mine_center, null, held.mine_blast_radius,
				held.mine_echo_rank, group.receipt.due.tick)
			echo.edge_reference = held.mine_reference_radius
			group.receipt.mine_echoes.append(echo)
	var interior: Dictionary[StringName, bool] = {}
	var edge_action := action
	if held.mine_reference_radius > 0.0:
		var reference := geometry.certify_disk_at(held.realm, held.mine_center, held.mine_reference_radius,
			entry.proof, held.mine_targets, held.action.source)
		if reference == null or not reference.unresolved.is_empty():
			return false
		for contact: RealmGeometry.Contact in reference.contacts:
			interior[contact.entity] = true
		edge_action = _outer_edge_action(action)
	group.detonations.append(held.armed_mine)
	var seen: Dictionary[StringName, bool] = {}
	for contact: RealmGeometry.Contact in blast.contacts:
		var target: CombatantState = group.actors.get(contact.entity)
		if target == null or target.realm != held.realm or not target.is_alive() or seen.has(target.id):
			continue
		seen[target.id] = true
		var impact := Impact.new()
		impact.action = action if interior.has(target.id) else edge_action
		impact.origin = origin
		impact.root_occurrence = origin.occurrence_key()
		impact.target = target.id
		impact.target_life = target.life
		impact.target_visit = target.realm_visit
		impact.shape = contact.shape
		impact.hostile = true
		group.pending.append(impact)
	return true


func admit_contact(key: String, part: int, realm: StringName, start_tick: int, contact: RealmGeometry.Contact,
		target_life: int, hostile: bool, position: RealmSweep.Point = null,
		travel_heading: RealmSweep.Point = null, stage: CombatAction.Stage = CombatAction.Stage.PRIMARY,
		added_coverage: bool = false, ricochet_phase: int = 0) -> CombatRootQueue.Result:
	var held: Commitment = _actions.get(key)
	if (not _accepting() or held == null or part <= 0 or held.realm != realm
			or contact == null or contact.shape < 0):
		return CombatRootQueue.Result.INVALID
	var actor: CombatantState = _actors.get(contact.entity)
	if actor == null or actor.realm != realm or actor.life != target_life:
		return CombatRootQueue.Result.INVALID
	if held.parts.has(part):
		return CombatRootQueue.Result.REPEATED
	var payload := held.action
	if stage != CombatAction.Stage.PRIMARY:
		if stage != CombatAction.Stage.SHOCKWAVE or held.shockwave == null:
			return CombatRootQueue.Result.INVALID
		payload = held.shockwave
	if ricochet_phase != 0:
		if (stage != CombatAction.Stage.PRIMARY or ricochet_phase < 1
				or ricochet_phase > payload.ricochet_damage.size()
				or payload.ricochet_damage[ricochet_phase - 1] == null):
			return CombatRootQueue.Result.INVALID
		payload = payload.copy()
		payload.components[0].base = payload.ricochet_damage[ricochet_phase - 1]
		if ricochet_phase == RicochetShard.SPLINTER_PHASE:
			payload.family = RicochetShard.SPLINTER
	if added_coverage:
		if not hostile or not payload.outer_edge:
			return CombatRootQueue.Result.INVALID
		payload = _outer_edge_action(payload)
	if held.action.continuation == CombatAction.Continuation.LIVE_CONTROLLER:
		var source: CombatantState = _actors.get(held.action.source)
		if source == null or source.life != held.action.source_life or not _live_controller(_actors, source):
			return CombatRootQueue.Result.INVALID
	var due := CombatInstant.at_contact(start_tick, contact.proof)
	if held.armed_mine != null:
		return CombatRootQueue.Result.INVALID
	if due != null and _closed != null and _closed.order_against(due) != RealmCircleTime.Order.BEFORE:
		return CombatRootQueue.Result.CLOSED_INSTANT
	if held.payment_pending and (due == null
			or due.order_against(held.action.origin.committed_at) != RealmCircleTime.Order.SAME):
		return CombatRootQueue.Result.INVALID
	var impact := Impact.new()
	impact.contact_position = PlayerControlState.copy_point(position) if position != null else null
	impact.action = payload
	impact.stage = stage
	if travel_heading != null and payload.displacement != null:
		var axis := PlayerControlState.direction(RealmSweep.Point.new(0.0, 0.0), travel_heading, RealmSweep.Point.new(0.0, 0.0))
		var authored := payload.displacement
		var distance := sqrt(authored.x * authored.x + authored.y * authored.y)
		if (axis.x == 0.0 and axis.y == 0.0) or not is_finite(axis.x) or not is_finite(axis.y) or not is_finite(distance):
			return CombatRootQueue.Result.INVALID
		impact.action = payload.copy()
		impact.action.displacement = RealmSweep.Point.new(axis.x * distance, axis.y * distance)
	if held.action.ascending_pierce:
		impact.lance = held
	if held.action.resonant_interval > 0:
		impact.tether = held
	if payload.flashfire_damage != null:
		impact.flashfire = held
	impact.origin = held.action.origin.copy()
	impact.origin.delivery_part = part
	impact.root_occurrence = impact.origin.occurrence_key()
	impact.target = actor.id
	impact.target_life = target_life
	impact.target_visit = actor.realm_visit
	impact.shape = contact.shape
	impact.hostile = hostile
	if held.payment_pending:
		impact.activation = key
	var result := _queue.admit(impact.origin, due)
	if result == CombatRootQueue.Result.ACCEPTED:
		held.parts[part] = true
		_impacts[impact.origin.occurrence_key()] = impact
	return result


## The world supplies already settled, eligible object contacts. Give each
## contact its own scheduled root while retaining its original credit.
func admit_environment(geometry: RealmGeometry, due: CombatInstant,
		contacts: Array[EnvironmentalContact]) -> bool:
	if (not _accepting() or geometry == null or _geometry.get(geometry.realm_id) != geometry
			or due == null or (_closed != null and _closed.order_against(due) != RealmCircleTime.Order.BEFORE)
			or contacts.size() > Quantity.INT_MAX - _environment_serial):
		return false
	var roots: Array[CombatOrigin] = []
	var admitted: Dictionary[String, Impact] = {}
	var serial := _environment_serial
	for effect: EnvironmentalContact in contacts:
		if not _valid_environment_contact(geometry, due, effect):
			return false
		var root := CombatOrigin.new()
		serial += 1
		root.provenance = CombatOrigin.Provenance.ENVIRONMENT
		root.owner = StringName(JSON.stringify([geometry.realm_id, effect.placement]))
		root.activation = serial
		root.committed_at = due
		var impact := _environment_impact(root, _actors[effect.contact.entity], effect)
		roots.append(root)
		admitted[root.occurrence_key()] = impact
	if not _queue.admit_batch(roots, due):
		return false
	_impacts.merge(admitted)
	_environment_serial = serial
	return true


func _valid_environment_contact(geometry: RealmGeometry, due: CombatInstant, effect: EnvironmentalContact) -> bool:
	if (effect == null or effect.placement.is_empty() or effect.contact == null or effect.contact.proof == null
			or effect.contact.proof.outcome != RealmCircleTime.Result.HIT
			or effect.amount == null or effect.amount.sign_value < 0 or effect.kind not in CombatAction.Damage.values()
			or effect.collapse_damage_tier < 0 or (effect.collapse_damage_tier > 0 and effect.origin != null)
			or (effect.origin == null) == effect.neutral_cause.is_empty()
			or (effect.origin != null and (effect.origin.provenance == CombatOrigin.Provenance.ENVIRONMENT
				or not effect.origin.valid_for(due)))
			or (effect.resisted_displacement and not effect.kinetic)
			or (effect.amount.sign_value == 0 and effect.displacement == null)
			or (effect.displacement != null and (not is_finite(effect.displacement.x)
				or not is_finite(effect.displacement.y)))):
		return false
	var target: CombatantState = _actors.get(effect.contact.entity)
	if (target == null or target.realm != geometry.realm_id or not target.is_alive()
			or effect.contact.category <= 0
			or geometry.circle_category(target.id, effect.contact.shape) != effect.contact.category):
		return false
	if not effect.kinetic:
		return true
	var endpoint := RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 1.0, 1.0)
	var start := due.tick - int(effect.contact.proof.order_against(endpoint) == RealmCircleTime.Order.SAME)
	var observed := CombatInstant.at_contact(start, effect.contact.proof)
	return observed != null and observed.order_against(due) == RealmCircleTime.Order.SAME


static func _environment_impact(root: CombatOrigin, target: CombatantState, effect: EnvironmentalContact) -> Impact:
	var impact := Impact.new()
	impact.origin = effect.origin.copy() if effect.origin != null else root.copy()
	impact.root_occurrence = root.occurrence_key()
	impact.environmental_source = effect.placement
	impact.neutral_cause = effect.neutral_cause
	impact.target = target.id
	impact.target_life = target.life
	impact.target_visit = target.realm_visit
	impact.shape = effect.contact.shape
	impact.hostile = true
	impact.resisted_displacement = effect.resisted_displacement
	var action := CombatAction.new()
	action.origin = impact.origin.copy()
	if effect.origin != null:
		action.source = effect.origin.owner
		action.source_life = effect.origin.owner_life
	action.family = &"object_impact" if effect.kinetic else &"object_reaction"
	action.ground_only = true
	if effect.displacement != null:
		action.displacement = PlayerControlState.copy_point(effect.displacement)
	if effect.amount.sign_value > 0:
		var component := CombatAction.Component.new()
		component.kind = effect.kind
		component.base = effect.amount
		component.collapse_damage_tier = effect.collapse_damage_tier
		action.components.append(component)
	impact.action = action
	return impact


func pending_count() -> int:
	return (_queue.pending_count() + _bleeds.size() + _burns.size() + _wakes.size()
		+ _echoes.size() + _bloodfire.size() + _transmutations.size())


func closed_actor_ledger_image(tick: int) -> PackedByteArray:
	if (_group != null or not _fault.is_empty() or _closed == null
			or _closed.order_against(CombatInstant.at_tick(tick)) != RealmCircleTime.Order.SAME):
		return PackedByteArray()
	var ids: Array[StringName] = _actors.keys()
	ids.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	var actors: Array[Array] = []
	for id: StringName in ids:
		actors.append(_actors[id].recovery_ledger_image())
	return var_to_bytes(actors)


## The fixed-step owner can drain older sub-tick impacts before it admits
## actions at the next integer boundary.
func next_due() -> CombatInstant:
	if _group != null:
		return _group.root.due
	var wave := _next_wave()
	return wave.due if wave != null else null


func _next_wave() -> CombatRootQueue.Wave:
	var roots := _queue.earliest_wave()
	if ((_bleeds.is_empty() and _burns.is_empty() and _wakes.is_empty() and _echoes.is_empty()
			and _bloodfire.is_empty() and _transmutations.is_empty())
			or (roots == null and _queue.pending_count() > 0)):
		return roots
	var times: Array[CombatInstant] = []
	for echo: Echo in _echoes:
		times.append(echo.due)
	if roots != null:
		times.append(roots.due)
	for ledger: CombatBleedLedger in _bleeds.values():
		times.append_array(ledger.deadlines())
	for owners: Dictionary in _burns.values():
		for burn: CombatBurn in owners.values():
			times.append(burn.deadline())
	for wake: Wake in _wakes:
		var next := wake.cadence.next_event()
		times.append(next.instant if next != null else null)
	for field: BloodfireField in _bloodfire:
		var next := field.cadence.next_event()
		times.append(next.instant if next != null else null)
	for field: CombatTransmutation in _transmutations:
		var next := field.cadence.next_event()
		times.append(next.instant if next != null else null)
	var first: CombatInstant
	for due: CombatInstant in times:
		if due == null:
			return null
		if first == null or due.order_against(first) == RealmCircleTime.Order.BEFORE:
			first = due
	for due: CombatInstant in times:
		if first.order_against(due) not in [RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.SAME]:
			return null
	if first == null or (roots != null and first.order_against(roots.due) == RealmCircleTime.Order.SAME):
		return roots
	var wave := CombatRootQueue.Wave.new()
	wave.due = first
	return wave


## Close an idle survival deadline after the run has admitted all work through it.
## Impacts at the deadline get their full causal group before expiry.
func advance_survival(through: CombatInstant) -> WaveResult:
	if not _fault.is_empty():
		return _result(Result.INTERRUPTED)
	if (not _accepting() or through == null
			or (_closed != null and _closed.order_against(through) != RealmCircleTime.Order.BEFORE)):
		return _result(Result.WAITING)
	if pending_count() > 0:
		var next := _next_wave()
		if next == null:
			return _interrupt(&"due_order")
		if next.due.order_against(through) != RealmCircleTime.Order.AFTER:
			return _result(Result.WAITING)
	var draft := Group.new()
	draft.actors = _actors.duplicate()
	draft.receipt = _result(Result.CLOSED)
	draft.receipt.due = through
	if not _expire_barriers(draft, true):
		return _interrupt(&"barrier_time")
	_actors = draft.actors
	_closed = through
	return draft.receipt


## A native earning owner can park a draft between waves or before publication.
func resolve_next(through: CombatInstant, wave_budget: int = 8, authority: RunAuthority = null) -> WaveResult:
	if not _fault.is_empty():
		return _result(Result.INTERRUPTED)
	if _group == null:
		if authority != null and not authority.can_open_earning_group():
			return _result(Result.STORAGE_WAIT)
		var unavailable := _open_group(through)
		if unavailable != null:
			return unavailable
	var remaining := maxi(1, wave_budget)
	while true:
		if authority != null and not authority.can_open_earning_group():
			return _result(Result.STORAGE_WAIT)
		# The previous slice can finish its last wave and park before publishing.
		if _group.pending.is_empty() and _group.receipt.waves > 0:
			if not _group.burn_expiry_settled:
				if not _group.burns.is_empty() and not _advance_burns(_group, true):
					return _interrupt(&"burn_expiry")
				_group.burn_expiry_settled = true
			if _group.pending.is_empty():
				if not _group.expired_bloodfire.is_empty() and not _resonate_bloodfire(_group):
					return _interrupt(&"bloodfire_resonance")
				if not _group.expired_wakes.is_empty() and not _resonate_wakes(_group):
					return _interrupt(&"wake_resonance")
				if not _group.expired_transmutations.is_empty() and not _resonate_transmutations(_group):
					return _interrupt(&"transmutation_resonance")
				if not _group.expired_tethers.is_empty() and not _resonate_tethers(_group):
					return _interrupt(&"tether_resonance")
			if _group.pending.is_empty() and not _group.bleed_expiry_settled:
				if not _group.bleeds.is_empty() and not _advance_bleeds(_group, true):
					return _interrupt(&"bleed_expiry")
				_group.bleed_expiry_settled = true
			if _group.pending.is_empty():
				return _publish_group()
		if remaining == 0:
			break
		var failure := _resolve_wave(_group)
		if not failure.is_empty():
			return _interrupt(failure)
		remaining -= 1
	return _result(Result.YIELDED)


func _open_group(through: CombatInstant) -> WaveResult:
	if pending_count() == 0:
		return _result(Result.IDLE)
	var wave := _next_wave()
	if wave == null:
		return _interrupt(&"due_order")
	match wave.due.order_against(through):
		RealmCircleTime.Order.AFTER: return _result(Result.WAITING)
		RealmCircleTime.Order.UNRESOLVED: return _interrupt(&"frontier_order")
	_group = Group.new()
	_group.root = wave
	_group.actors = _actors.duplicate()
	_group.receipt = _result(Result.CLOSED)
	_group.receipt.due = wave.due
	for owner: StringName in _vital_exchange:
		var binding := _vital_exchange[owner]
		var rank := binding.rewards.rank(StarterCombatRules.VITAL_EXCHANGE)
		if rank > 0:
			_group.vital_exchange_ranks[owner] = rank
	for owner: StringName in _reprisal_rules:
		var rank := _reprisal_rules[owner].rewards.rank(StarterCombatRules.REPRISAL_PULSE)
		if rank > 0:
			_group.reprisal_ranks[owner] = rank
	for owner: StringName in _fracture_queues:
		var rank := _fracture_queues[owner].rank(CombatFracture.ID)
		if rank > 0:
			_group.fracture_ranks[owner] = rank
	for owner: StringName in _bloodfire_rules:
		var rule := _bloodfire_rules[owner]
		if rule.rewards != null:
			_group.bloodfire_ranks[owner] = rule.rewards.rank(StarterCombatRules.LINGERING_ESSENCE)
	for owner: StringName in _convergence_rules:
		var rank := _convergence_rules[owner].rank()
		if rank > 0:
			_group.convergence_ranks[owner] = rank
	_group.convergence_windows = _convergence_windows.duplicate()
	for owner: StringName in _burst_rules:
		var rule := _burst_rules[owner]
		_group.burst_ranks[owner] = rule.rewards.rank(CombatCollisionBurst.ID) if _actors[rule.actor].is_alive() else rule.last_active_rank
	for owner: StringName in _death_bloom_rules:
		var rule := _death_bloom_rules[owner]
		var actor: CombatantState = _actors.get(rule.actor)
		if actor != null:
			var living := actor.is_alive()
			_group.death_bloom_ranks[owner] = rule.sample_rank(living)
			_group.death_bloom_spatial_ranks[owner] = rule.sample_spatial_rank(living)
	for id: StringName in _bleeds:
		_group.bleeds[id] = _bleeds[id].copy()
	for id: StringName in _burns:
		var owners: Dictionary[String, CombatBurn] = {}
		for owner: String in _burns[id]:
			owners[owner] = _burns[id][owner].copy()
		_group.burns[id] = owners
	for wake: Wake in _wakes:
		_group.wakes.append(wake.copy())
	for field: BloodfireField in _bloodfire:
		_group.bloodfire.append(field.copy())
	for field: CombatTransmutation in _transmutations:
		_group.transmutations.append(field.copy())
	_group.echoes = _echoes.duplicate()
	if not _expire_barriers(_group, false):
		return _interrupt(&"barrier_time")
	for realm: StringName in _geometry:
		_group.revisions[realm] = _geometry[realm].revision
	var offers: Array[CombatOrigin] = []
	for origin: CombatOrigin in wave.origins:
		if _hp_activations.has(origin.occurrence_key()):
			offers.append(origin)
	# Each payment root is due at its commitment, so only priority and
	# canonical provenance can distinguish competing claims at this instant.
	offers.sort_custom(func(left: CombatOrigin, right: CombatOrigin) -> bool:
		return left.priority > right.priority if left.priority != right.priority else left.canonical_before(right))
	for offer: CombatOrigin in offers:
		var key := offer.occurrence_key()
		var paid := _settle_hp_activation(_group, _hp_activations[key])
		if paid == null:
			return _interrupt(&"hp_payment")
		_group.activation_outcomes[key] = paid.outcome
		_group.receipt.activations.append(paid)
	for origin: CombatOrigin in wave.origins:
		var impact: Impact = _impacts.get(origin.occurrence_key())
		var tether: CombatTether.Expiry = _tether_expiries.get(origin.occurrence_key())
		if tether != null:
			_group.expired_tethers.append(tether)
		var entry: MineEntry = _mine_entries.get(origin.occurrence_key())
		if entry != null and not _resolve_mine_entry(_group, origin, entry):
			return _interrupt(&"mine_entry")
		if impact == null or (not impact.activation.is_empty()
				and _group.activation_outcomes[impact.activation] != ActivationOutcome.PAID):
			continue
		if impact.action.continuation == CombatAction.Continuation.LIVE_CONTROLLER:
			var source: CombatantState = _group.actors.get(impact.action.source)
			if source == null or source.life != impact.action.source_life or not _live_controller(_group.actors, source):
				continue
		_group.pending.append(impact)
	if not _advance_bleeds(_group, false):
		return _interrupt(&"bleed_cadence")
	if not _group.burns.is_empty() and not _advance_burns(_group, false):
		return _interrupt(&"burn_cadence")
	if not _advance_wakes(_group):
		return _interrupt(&"wake_geometry_or_cadence")
	if not _group.bloodfire.is_empty() and not _advance_bloodfire(_group):
		return _interrupt(&"bloodfire_geometry_or_cadence")
	if not _group.transmutations.is_empty() and not _advance_transmutation(_group):
		return _interrupt(&"transmutation_geometry_or_cadence")
	if not _deliver_echoes(_group):
		return _interrupt(&"echo_geometry")
	return null


## Ticks join the input wave. Expiry follows every application at that instant.
static func _advance_bleeds(group: Group, expiring: bool) -> bool:
	for id: StringName in group.bleeds.keys():
		var ledger := group.bleeds[id]
		var target := group.actors[id]
		if not target.is_alive():
			group.bleeds.erase(id)
			continue
		for owner: String in ledger.owners():
			var tick := ledger.due_for_owner(owner, group.receipt.due)
			if tick == null or (tick.event.kind == CombatDeliverySchedule.Kind.NATURAL_EXPIRY) != expiring:
				continue
			if expiring:
				if not _resonate_bleed(group, tick, target):
					return false
				if not ledger.settle(tick):
					return false
				continue
			for stack: CombatBleedLedger.Stack in tick.stacks:
				if target.chill != null and stack.frozen_wounds_cap_basis_points > 0:
					var resistance := Quantity.from_count(target.slow_resistance_basis_points, 4)
					var slow := target.chill.strongest_at(tick.event.instant, resistance, stack.origin)
					if slow == null:
						return false
					var cap := Quantity.from_count(stack.frozen_wounds_cap_basis_points, 4)
					var bonus := slow if slow.compare(cap) <= 0 else cap
					# The ledger gives this tick a detached copy of the stack.
					stack.offense.base = stack.offense.base.multiply(Quantity.from_count(1).add(bonus))
				group.pending.append(_bleed_impact(stack, target, &"R01.bleed", [stack.offense]))
			if not ledger.settle(tick):
				return false
		if ledger.owners().is_empty():
			group.bleeds.erase(id)
	return true


static func _resonate_bleed(group: Group, expiry: CombatBleedLedger.Tick, target: CombatantState) -> bool:
	var parts: Array[CombatAction.Component] = []
	var original: CombatBleedLedger.Stack
	for stack: CombatBleedLedger.Stack in expiry.stacks:
		if not stack.can_resonate(group.actors.get(stack.source), target):
			continue
		var age := expiry.event.instant.completed_ticks_since(stack.resonance_from)
		stack.offense.base = CombatBurn.scaled_resonance(stack.offense.base, age)
		if stack.offense.base == null:
			return false
		if stack.offense.base.sign_value > 0:
			if original == null:
				original = stack
			parts.append(stack.offense)
	if original != null:
		group.pending.append(_bleed_impact(original, target, CombatBurn.FINAL_RESONANCE, parts))
	return true


static func _bleed_impact(stack: CombatBleedLedger.Stack, target: CombatantState,
		family: StringName, parts: Array[CombatAction.Component]) -> Impact:
	var impact := Impact.new()
	impact.action = CombatAction.new()
	impact.action.source = stack.source
	impact.action.source_life = stack.source_life
	impact.action.origin = stack.origin
	impact.action.family = family
	impact.action.components = parts
	impact.origin = stack.origin
	impact.root_occurrence = stack.id
	impact.target = target.id
	impact.target_life = target.life
	impact.target_visit = target.realm_visit
	impact.hostile = true
	return impact


static func _advance_burns(group: Group, expiring: bool) -> bool:
	var now := group.receipt.due
	for id: StringName in group.burns.keys():
		var target := group.actors[id]
		if not target.is_alive():
			group.burns.erase(id)
			continue
		var owners := group.burns[id]
		for owner: String in owners.keys():
			var burn: CombatBurn = owners[owner]
			if target.life != burn.target_life():
				owners.erase(owner)
				continue
			var deadline := burn.deadline()
			if deadline == null:
				return false
			match deadline.order_against(now):
				RealmCircleTime.Order.AFTER: continue
				RealmCircleTime.Order.BEFORE, RealmCircleTime.Order.UNRESOLVED: return false
			var due := burn.due_through(now)
			if due == null:
				return false
			var expiry := due.due.kind == CombatDeliverySchedule.Kind.NATURAL_EXPIRY
			if expiry != expiring:
				continue
			if not burn.settle(due):
				return false
			var family := CombatBurn.FAMILY
			var damage := due.unmitigated
			if expiry:
				owners.erase(owner)
				if not burn.can_resonate(group.actors.get(due.source), target):
					continue
				damage = burn.resonance_damage(now)
				if damage == null:
					return false
				if damage.sign_value == 0:
					continue
				family = CombatBurn.FINAL_RESONANCE
			var impact := Impact.new()
			impact.action = CombatAction.new()
			impact.action.source = due.source
			impact.action.source_life = due.source_life
			impact.action.origin = due.origin
			impact.action.family = family
			var component := CombatAction.Component.new()
			component.kind = CombatAction.Damage.MAGICAL
			component.base = damage
			impact.action.components = [component]
			impact.origin = due.origin
			impact.root_occurrence = due.origin.occurrence_key()
			impact.target = id
			impact.target_life = target.life
			impact.target_visit = target.realm_visit
			impact.hostile = true
			group.pending.append(impact)
		if owners.is_empty():
			group.burns.erase(id)
	return true


func _advance_wakes(group: Group) -> bool:
	for index: int in range(group.wakes.size() - 1, -1, -1):
		var wake := group.wakes[index]
		var due := wake.cadence.due_through(group.receipt.due)
		if due == null:
			continue
		if (due.kind == CombatDeliverySchedule.Kind.TICK
				and not _pulse_wake(group, wake, &"RP02.blood_wake", Quantity.from_count(wake.action.wake_damage))):
			return false
		if not wake.cadence.settle(due):
			return false
		var expiry := wake.cadence.due_through(group.receipt.due)
		if expiry != null and not wake.cadence.settle(expiry):
			return false
		if wake.cadence.end_reason == CombatDeliverySchedule.End.NATURAL:
			if wake.resonance_visit >= 0:
				group.expired_wakes.append(wake)
			group.wakes.remove_at(index)
	return true


func _resonate_wakes(group: Group) -> bool:
	for wake: Wake in group.expired_wakes:
		var source: CombatantState = group.actors.get(wake.action.source)
		if (source == null or not source.is_alive() or source.realm != wake.realm
				or source.life != wake.action.source_life or source.realm_visit != wake.resonance_visit):
			continue
		var damage := CombatBurn.scaled_resonance(Quantity.from_count(wake.action.wake_damage), wake.action.wake_duration)
		if damage == null or not _pulse_wake(group, wake, CombatBurn.FINAL_RESONANCE, damage):
			return false
	group.expired_wakes.clear()
	return true


func _pulse_wake(group: Group, wake: Wake, family: StringName, amount: Quantity) -> bool:
	var geometry: RealmGeometry = group.geometry.get(wake.realm, _geometry[wake.realm])
	var coverage := geometry.certify_frozen_path(wake.realm, wake.start, wake.finish,
		wake.action.wake_radius, wake.action.wake_targets, wake.action.source)
	if coverage == null or not coverage.unresolved.is_empty():
		return false
	var action := CombatAction.new()
	action.family = family
	action.source = wake.action.source
	action.source_life = wake.action.source_life
	var part := CombatAction.Component.new()
	part.base = amount
	action.components = [part]
	var reached: Dictionary[StringName, bool] = {}
	for contact: RealmGeometry.Contact in coverage.contacts:
		var target: CombatantState = group.actors.get(contact.entity)
		if target == null or not target.is_alive() or target.realm != wake.realm or reached.has(target.id):
			continue
		reached[target.id] = true
		var impact := Impact.new()
		impact.action = action
		impact.origin = wake.origin
		impact.root_occurrence = wake.origin.occurrence_key()
		impact.reaction = family
		impact.target = target.id
		impact.target_life = target.life
		impact.target_visit = target.realm_visit
		impact.shape = contact.shape
		impact.hostile = true
		group.pending.append(impact)
	return true


func _advance_bloodfire(group: Group) -> bool:
	for index: int in range(group.bloodfire.size() - 1, -1, -1):
		var field := group.bloodfire[index]
		var due := field.cadence.due_through(group.receipt.due)
		if due == null:
			continue
		if (due.kind == CombatDeliverySchedule.Kind.TICK
				and not _pulse_bloodfire(group, field, StarterCombatRules.BLOODFIRE, field.rule.damage)):
			return false
		if not field.cadence.settle(due):
			return false
		var expiry := field.cadence.due_through(group.receipt.due)
		if expiry != null and not field.cadence.settle(expiry):
			return false
		if field.cadence.end_reason == CombatDeliverySchedule.End.NATURAL:
			if field.resonance_visit >= 0:
				group.expired_bloodfire.append(field)
			group.bloodfire.remove_at(index)
	return true


## Final contacts run after ordinary impacts and status expiry at the boundary.
func _resonate_bloodfire(group: Group) -> bool:
	for field: BloodfireField in group.expired_bloodfire:
		var source: CombatantState = group.actors.get(field.source)
		if (source == null or not source.is_alive() or source.realm != field.realm
				or source.life != field.source_life or source.realm_visit != field.resonance_visit):
			continue
		var damage := CombatBurn.scaled_resonance(field.rule.damage, field.ends - field.began)
		if damage == null or not _pulse_bloodfire(group, field, CombatBurn.FINAL_RESONANCE, damage):
			return false
	group.expired_bloodfire.clear()
	return true


func _pulse_bloodfire(group: Group, field: BloodfireField, family: StringName, amount: Quantity) -> bool:
	var geometry: RealmGeometry = group.geometry.get(field.realm, _geometry[field.realm])
	var coverage := geometry.certify_circle_snapshot(field.realm, field.center, field.rule.radius,
		field.rule.hostile_mask, field.source)
	if coverage == null or not coverage.unresolved.is_empty():
		return false
	var reached: Dictionary[StringName, bool] = {}
	var action := CombatAction.new()
	action.family = family
	action.source = field.source
	action.source_life = field.source_life
	action.ground_only = true
	var damage := CombatAction.Component.new()
	damage.kind = CombatAction.Damage.MAGICAL
	damage.base = amount
	action.components = [damage]
	for contact: RealmGeometry.Contact in coverage.contacts:
		var target: CombatantState = group.actors.get(contact.entity)
		if target == null or not target.is_alive() or target.realm != field.realm or reached.has(target.id):
			continue
		var at := geometry.circle_center(target.id, contact.shape)
		var sight := geometry.certify_frozen_path(field.realm, field.center, at, 0.0,
			_blocker_masks[field.realm], field.source)
		if sight == null or not sight.unresolved.is_empty():
			return false
		if not sight.contacts.is_empty():
			continue
		reached[target.id] = true
		var impact := Impact.new()
		impact.action = action
		impact.origin = field.origin
		impact.root_occurrence = field.origin.occurrence_key()
		impact.reaction = StarterCombatRules.BLOODFIRE
		impact.target = target.id
		impact.target_life = target.life
		impact.target_visit = target.realm_visit
		impact.shape = contact.shape
		impact.hostile = true
		group.pending.append(impact)
	return true


func _advance_transmutation(group: Group) -> bool:
	for index: int in range(group.transmutations.size() - 1, -1, -1):
		var field := group.transmutations[index]
		var due := field.cadence.due_through(group.receipt.due)
		if due == null:
			continue
		if due.kind == CombatDeliverySchedule.Kind.TICK and not _pulse_transmutation(group, field):
			return false
		if not field.cadence.settle(due):
			return false
		var expiry := field.cadence.due_through(group.receipt.due)
		if expiry != null and not field.cadence.settle(expiry):
			return false
		if field.cadence.end_reason == CombatDeliverySchedule.End.NATURAL:
			if field.resonance_visit >= 0:
				group.expired_transmutations.append(field)
			group.transmutations.remove_at(index)
	return true


func _resonate_transmutations(group: Group) -> bool:
	for field: CombatTransmutation in group.expired_transmutations:
		var source: CombatantState = group.actors.get(field.action.source)
		if (source == null or not source.is_alive() or source.life != field.action.source_life
				or source.realm != field.realm or source.realm_visit != field.resonance_visit):
			continue
		if not _pulse_transmutation(group, field, true):
			return false
	group.expired_transmutations.clear()
	return true


func _resonate_tethers(group: Group) -> bool:
	for expiry: CombatTether.Expiry in group.expired_tethers:
		var action := expiry.action
		var source: CombatantState = group.actors.get(action.source)
		if (source == null or not source.is_alive() or source.life != action.source_life
				or source.realm != expiry.realm or source.realm_visit != expiry.owner_visit):
			continue
		var floor: RealmGeometry = group.geometry.get(expiry.realm, _geometry[expiry.realm])
		var first := expiry.first.position(group.actors.get(expiry.first.actor), floor)
		var last := expiry.last.position(group.actors.get(expiry.last.actor), floor)
		var pulse := CombatTether.trace_pulse(floor, first, last, expiry.reach, expiry.width,
			expiry.targets, expiry.blockers, expiry.reference_reach, expiry.reference_width)
		if pulse == null:
			return false
		var outer := _outer_edge_action(action) if pulse._compares_edge else action
		var reached: Dictionary[StringName, bool] = {}
		for contact: RealmGeometry.Contact in pulse.contacts:
			var target: CombatantState = group.actors.get(contact.entity)
			if (target == null or not target.is_alive() or target.realm != expiry.realm
					or reached.has(target.id)):
				continue
			reached[target.id] = true
			var impact := Impact.new()
			impact.action = action if pulse._interior.has(target.id) else outer
			impact.origin = action.origin
			impact.root_occurrence = action.origin.occurrence_key()
			impact.target = target.id
			impact.target_life = target.life
			impact.target_visit = target.realm_visit
			impact.shape = contact.shape
			impact.hostile = true
			group.pending.append(impact)
	group.expired_tethers.clear()
	return true


func _pulse_transmutation(group: Group, field: CombatTransmutation, resonance: bool = false) -> bool:
	var floor: RealmGeometry = _geometry[field.realm]
	if resonance:
		floor = group.geometry.get(field.realm, floor)
	var coverage := floor.certify_circle_snapshot(field.realm, field.center, CombatTransmutation.RADIUS,
		field.hostiles, field.action.source)
	if coverage == null or not coverage.unresolved.is_empty():
		return false
	var reached: Dictionary[StringName, int] = {}
	for contact: RealmGeometry.Contact in coverage.contacts:
		var target: CombatantState = group.actors.get(contact.entity)
		if (target == null or not target.is_alive() or target.realm != field.realm or reached.has(target.id)
				or target.provenance != CombatOrigin.Provenance.SPAWN):
			continue
		var at := floor.circle_center(target.id, contact.shape)
		var sight := floor.certify_frozen_path(field.realm, field.center, at, 0.0, _blocker_masks[field.realm])
		if sight == null or not sight.unresolved.is_empty():
			return false
		if sight.contacts.is_empty():
			reached[target.id] = contact.shape
			if not resonance:
				field.mark(target)
	var targets := reached.keys()
	targets.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	if targets.size() == 1:
		return _transmutation_isolated(group, field, group.actors[targets[0]], reached[targets[0]], resonance)
	return resonance or _propagate_transmutation(group, field, targets)


static func _transmutation_isolated(group: Group, field: CombatTransmutation, target: CombatantState,
		shape: int, resonance: bool) -> bool:
	var now := group.receipt.due
	var origin := field.action.origin
	if (_transmutation_burn(group, target, origin, true) == null
			or target.chill == null or not target.chill.owned_at(origin, now, true)):
		return true
	if resonance:
		var mark: Array = field.marks.get(target.id, [])
		if mark.is_empty() or mark[0] != target.life:
			return true
	var impact := Impact.new()
	impact.action = field.action
	if resonance:
		var part := field.action.components[0].copy()
		part.base = CombatBurn.scaled_resonance(part.base, now.completed_ticks_since(origin.committed_at))
		if part.base == null:
			return false
		impact.action = CombatAction.new()
		impact.action.source = field.action.source
		impact.action.source_life = field.action.source_life
		impact.action.family = CombatBurn.FINAL_RESONANCE
		impact.action.components = [part]
	impact.origin = origin
	impact.root_occurrence = origin.occurrence_key()
	impact.target = target.id
	impact.target_life = target.life
	impact.target_visit = target.realm_visit
	impact.shape = shape
	impact.hostile = true
	group.pending.append(impact)
	return true


static func _propagate_transmutation(group: Group, field: CombatTransmutation, targets: Array[StringName]) -> bool:
	var now := group.receipt.due
	var origin := field.action.origin
	var burn_offer: CombatBurn.Transfer
	var chill_offer: CombatChillLedger.Transfer
	# Observe donors before applying either offer to any receiver.
	for id: StringName in targets:
		var donor := group.actors[id]
		if burn_offer == null and not field.received(donor, CombatTransmutation.COPIED_BURN):
			var burn := _transmutation_burn(group, donor, origin, true)
			if burn != null:
				var offer := burn.bounded_transfer(now, CombatTransmutation.TRANSFER_SHARE)
				if offer != null and offer.duration >= offer.period:
					if offer.potency == null:
						return false
					offer.growth = Quantity.from_count(0)
					offer.cap = Quantity.from_count(1)
					burn_offer = offer if offer.potency.sign_value > 0 else null
		if chill_offer == null and donor.chill != null and not field.received(donor, CombatTransmutation.COPIED_CHILL):
			chill_offer = donor.chill.bounded_transfer(origin, now, CombatTransmutation.TRANSFER_SHARE)
	for id: StringName in targets:
		if burn_offer == null and chill_offer == null:
			break
		var target := group.actors[id]
		var transfer := Hit.new()
		transfer.accepted = true
		transfer.target = id
		transfer.target_life = target.life
		transfer.source = field.action.source
		transfer.source_life = field.action.source_life
		transfer.origin = origin
		if (burn_offer != null and not field.received(target, CombatTransmutation.COPIED_BURN)
				and _transmutation_burn(group, target, origin) == null):
			var burn := CombatBurn.ignite_transfer(transfer, now, burn_offer)
			if burn == null:
				return false
			var owners: Dictionary = group.burns.get(id, {})
			owners[_burn_owner(origin.provenance, origin.owner)] = burn
			group.burns[id] = owners
			field.remember_transfer(target, CombatTransmutation.COPIED_BURN)
			burn_offer = null
		if (chill_offer != null and not field.received(target, CombatTransmutation.COPIED_CHILL)
				and (target.chill == null or not target.chill.owned_at(origin, now))):
			var edited := _edit_actor(group, id)
			if edited.chill == null:
				edited.chill = CombatChillLedger.create(id, target.life)
			if not edited.chill.apply(transfer, now, chill_offer.potency, chill_offer.duration):
				return false
			field.remember_transfer(target, CombatTransmutation.COPIED_CHILL)
			chill_offer = null
	return true


static func _transmutation_burn(group: Group, target: CombatantState, origin: CombatOrigin,
		already_active: bool = false) -> CombatBurn:
	var owner := _burn_owner(origin.provenance, origin.owner)
	var burn: CombatBurn = group.burns.get(target.id, {}).get(owner)
	return burn if burn != null and burn.target_life() == target.life and burn.active_for(origin, group.receipt.due, already_active) else null


## One extra logical step per tick of overlap. A retry cannot move the same
## pending repetition twice, and reaching the current boundary fires it there.
func compress_schedules(actor_id: StringName, realm: StringName, tick: int, center: RealmSweep.Point, radius: float) -> bool:
	var source: CombatantState = _actors.get(actor_id)
	var now := CombatInstant.at_tick(tick)
	if (not _accepting() or source == null or not _geometry.has(realm) or center == null or now == null
			or not is_finite(center.x) or not is_finite(center.y) or not is_finite(radius) or radius <= 0.0
			or (_closed != null and _closed.order_against(now) != RealmCircleTime.Order.BEFORE)):
		return false
	for echo: Echo in _echoes:
		if (echo.origin.owner != source.owner or echo.origin.provenance != source.provenance
				or echo.realm != realm or echo.last_advanced >= tick or echo.due.tick <= tick):
			continue
		if (echo.center.x - center.x) ** 2 + (echo.center.y - center.y) ** 2 <= radius ** 2:
			echo.due = CombatInstant.at_tick(echo.due.tick - 1)
			echo.last_advanced = tick
	for id: StringName in _bleeds:
		var target := _actors[id]
		if target.realm != realm:
			continue
		var point := _geometry[realm].circle_center(id, 0)
		if point != null and (point.x - center.x) ** 2 + (point.y - center.y) ** 2 <= radius ** 2:
			_bleeds[id].compress_owner(source.provenance, source.owner, tick)
	var owner := _burn_owner(source.provenance, source.owner)
	for id: StringName in _burns:
		var burn: CombatBurn = _burns[id].get(owner)
		if burn == null or _actors[id].realm != realm:
			continue
		var point := _geometry[realm].circle_center(id, 0)
		if point != null and (point.x - center.x) ** 2 + (point.y - center.y) ** 2 <= radius ** 2:
			burn.compress(tick)
	return true


func echo_cues(actor_id: StringName, realm: StringName) -> Array[EchoCue]:
	var result: Array[EchoCue] = []
	var source: CombatantState = _actors.get(actor_id)
	if source == null:
		return result
	for echo: Echo in _echoes:
		if echo.origin.owner == source.owner and echo.origin.provenance == source.provenance and echo.realm == realm:
			var cue := EchoCue.new()
			cue.center = PlayerControlState.copy_point(echo.center)
			cue.radius = echo.radius
			cue.due = echo.due.tick
			result.append(cue)
	return result


func _schedule_echo(group: Group, posting: Posting) -> bool:
	var parent := posting.impact.action
	var hit := posting.hit
	if parent.echo_delay == 0 or not hit.hostile:
		return true
	var realm := group.actors[hit.target].realm
	var geometry: RealmGeometry = group.geometry.get(realm, _geometry.get(realm))
	var center := posting.impact.contact_position
	if center == null and geometry != null:
		center = geometry.circle_center(hit.target, hit.shape)
	var at := group.receipt.due
	var boundary := at.order_against(CombatInstant.at_tick(at.tick))
	if boundary not in [RealmCircleTime.Order.SAME, RealmCircleTime.Order.AFTER]:
		return false
	var start := at.tick + int(boundary == RealmCircleTime.Order.AFTER)
	if center == null or start > RunAuthority.MAX_TICK - parent.echo_delay:
		return false
	var echo := Echo.new()
	echo.realm = realm
	echo.center = PlayerControlState.copy_point(center)
	echo.origin = hit.origin.copy()
	echo.targets = parent.echo_targets
	echo.radius = parent.echo_radius
	echo.due = CombatInstant.at_tick(start + parent.echo_delay)
	echo.last_advanced = start
	echo.action = CombatAction.new()
	echo.action.source = hit.source
	echo.action.source_life = hit.source_life
	echo.action.family = StarterCombatRules.TEMPORAL_ECHO
	for original: CombatAction.Component in parent.components:
		var part := original.copy()
		part.base = original.base.multiply(Quantity.from_count(25, 2))
		if part.base == null:
			return false
		echo.action.components.append(part)
	group.echoes.append(echo)
	return true


func _deliver_echoes(group: Group) -> bool:
	for index: int in range(group.echoes.size() - 1, -1, -1):
		var echo := group.echoes[index]
		if echo.due.order_against(group.receipt.due) != RealmCircleTime.Order.SAME:
			continue
		var contacts := _geometry[echo.realm].certify_circle_snapshot(echo.realm, echo.center, echo.radius, echo.targets)
		if contacts == null or not contacts.unresolved.is_empty():
			return false
		var seen: Dictionary[StringName, bool] = {}
		for contact: RealmGeometry.Contact in contacts.contacts:
			var target: CombatantState = group.actors.get(contact.entity)
			if target == null or not target.is_alive() or target.realm != echo.realm or seen.has(target.id):
				continue
			seen[target.id] = true
			var impact := Impact.new()
			impact.action = echo.action
			impact.origin = echo.origin
			impact.root_occurrence = echo.origin.occurrence_key()
			impact.reaction = echo.action.family
			impact.target = target.id
			impact.target_life = target.life
			impact.target_visit = target.realm_visit
			impact.shape = contact.shape
			impact.hostile = true
			group.pending.append(impact)
		group.echoes.remove_at(index)
	return true


static func _live_controller(actors: Dictionary[StringName, CombatantState], source: CombatantState) -> bool:
	var controller := _controller(actors, source)
	return source.is_alive() and controller != null and controller.is_alive()


static func _controller(actors: Dictionary[StringName, CombatantState], source: CombatantState) -> CombatantState:
	if source.controller.is_empty():
		return source
	var controller: CombatantState = actors.get(source.controller)
	if (controller == null or not controller.controller.is_empty()
			or controller.owner != source.owner or controller.provenance != source.provenance):
		return null
	return controller


static func _settle_hp_activation(group: Group, held: Commitment) -> ActivationReceipt:
	var action := held.action
	var receipt := ActivationReceipt.new()
	receipt.origin = action.origin.copy()
	receipt.source = action.source
	receipt.life = action.source_life
	receipt.outcome = ActivationOutcome.REJECTED
	var actor: CombatantState = group.actors.get(action.source)
	if actor == null or actor.life != action.source_life or not _live_controller(group.actors, actor):
		return receipt
	var draft := actor.copy()
	if not draft.pay_activation(action):
		return receipt
	var cost := action.hp_cost
	var debit := QuantityThresholdDebit.resolve(draft.hp.amount, draft.hp.error, QuantityFraction.from_amount(cost), cost)
	if debit == null:
		return null
	var lethal := debit.remaining.sign_value == 0
	if lethal and action.automatic_hp_cost and actor.revival_protected_until != null:
		var protection := group.receipt.due.order_against(actor.revival_protected_until)
		if protection == RealmCircleTime.Order.UNRESOLVED:
			return null
		if protection == RealmCircleTime.Order.BEFORE:
			receipt.outcome = ActivationOutcome.SUPPRESSED
			return receipt
	group.actors[actor.id] = draft
	group.touched[actor.id] = true
	draft.hp = QuantityLayerLedger.Pool.new(debit.remaining, debit.error)
	if not VitalExchangeBinding.observe_loss(group, actor, draft):
		return null
	receipt.hp_paid = debit.debit
	receipt.outcome = ActivationOutcome.LETHAL if lethal else ActivationOutcome.PAID
	if lethal:
		receipt.death_statuses = draft.statuses.duplicate()
		if group.bleeds.has(actor.id):
			receipt.death_statuses[&"R01"] = group.bleeds[actor.id].stack_count()
		draft.end_rates(CombatAction.Damage.PHYSICAL | CombatAction.Damage.MAGICAL)
	return receipt


func _resolve_wave(group: Group) -> StringName:
	var per_target: Dictionary[StringName, Array] = {}
	for impact: Impact in group.pending:
		if not per_target.has(impact.target):
			per_target[impact.target] = []
		if not _insert_claim(per_target[impact.target], impact):
			return &"claim_order"
	var postings: Array[Posting] = []
	group.receipt.waves += 1
	var targets := per_target.keys()
	targets.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	for id: StringName in targets:
		var before := group.actors[id]
		var after := before.copy()
		var fracture: CombatFracture.Modifiers
		if before.fracture != null:
			fracture = before.fracture.modifiers_at(group.receipt.due)
			if fracture == null:
				return &"fracture_order"
		for impact: Impact in per_target[id]:
			var count := 0
			if impact.lance != null:
				count = group.penetrations.get(impact.lance, impact.lance.penetrations)
			if impact.tether != null:
				if not group.currents.has(impact.tether):
					group.currents[impact.tether] = impact.tether.currents.duplicate()
				var prior: Array = group.currents[impact.tether].get(id, [])
				if (not prior.is_empty() and prior[0] == before.life and prior[1] == before.realm_visit
						and group.receipt.due.tick - int(prior[2]) == impact.action.resonant_interval):
					count = mini(int(prior[3]) + 1, 4)
			var hit := _draft_hit(impact, before, after, group.receipt.due, count, fracture)
			if hit == null:
				return &"numeric_posting"
			hit.wave = group.receipt.waves
			hit.event = group.receipt.hits.size() + 1
			group.receipt.hits.append(hit)
			if hit.accepted:
				if impact.lance != null:
					group.penetrations[impact.lance] = mini(count + 1, 4)
				if impact.tether != null:
					group.currents[impact.tether][id] = [before.life, before.realm_visit, group.receipt.due.tick, count]
				var posting := Posting.new()
				if group.bleeds.has(id):
					posting.before_bleed = group.bleeds[id].capture(group.receipt.due)
				if impact.action.conductive_rime_damage != null or impact.rime_action != null:
					posting.rime_chilled = _rime_prestate(group, impact, before)
				if impact.flashfire != null:
					posting.flashfire_burned = _flashfire_prestate(group, impact)
				if (hit.origin.provenance == CombatOrigin.Provenance.SEAT
						and (impact.action.burn != null or impact.action.chill != null)):
					posting.catalytic_damage = _catalytic_damage.get(hit.origin.owner)
				if impact.action.thermal_shock_damage > 0 or posting.catalytic_damage != null:
					var now := group.receipt.due
					var prior := _owned_burn(group, impact)
					posting.burn_before = prior != null and prior.active_for(hit.origin, now, true)
					posting.chill_before = before.chill != null and before.chill.owned_at(hit.origin, now, true)
				if (not _cinder_transfer_shares.is_empty() and hit.hostile
						and hit.origin.provenance == CombatOrigin.Provenance.SEAT
						and (impact.action.displacement != null or impact.action.push_center != null)):
					var share: int = _cinder_transfer_shares.get(hit.origin.owner, 0)
					if share > 0:
						var donor := _owned_burn(group, impact)
						if donor != null and donor.active_for(hit.origin, group.receipt.due, true):
							posting.cinder_offer = donor.bounded_transfer(group.receipt.due, share)
				posting.hit = hit
				posting.impact = impact
				postings.append(posting)
		if not VitalExchangeBinding.observe_loss(group, before, after):
			return &"recovery_surge_threshold"
		group.actors[id] = after
		group.touched[id] = true
	for posting: Posting in postings:
		var hit := posting.hit
		var impact := posting.impact
		if impact.reaction != &"R02.lightning" or impact.action.rupture_per_stack <= 0 or not group.bleeds.has(hit.target):
			continue
		var eligible := CombatRuneGate.lightning_prestate(group.receipt.hits[hit.parent - 1], hit,
			impact.pre_parent_bleed, posting.before_bleed)
		var ledger := group.bleeds[hit.target]
		posting.rupture_stacks = ledger.consume(hit.origin, eligible, group.receipt.due, ledger.stack_count()).size()
		if ledger.owners().is_empty():
			group.bleeds.erase(hit.target)
	_apply_statuses(group, postings)
	for posting: Posting in postings:
		if not group.fracture_ranks.is_empty() and not _apply_fracture(group, posting):
			return &"fracture_application"
		if not _schedule_echo(group, posting):
			return &"echo_schedule"
		var hit := posting.hit
		var burn := posting.impact.action.burn
		var chill := posting.impact.action.chill
		if (burn != null or chill != null) and hit.dealt_hostile_damage() and group.actors[hit.target].is_alive():
			if burn != null:
				var applied := _apply_burn(group, hit, burn)
				if applied == StatusApplication.FAULT:
					return &"burn_application"
				posting.applied_elemental_pair = applied == StatusApplication.APPLIED and posting.chill_before
			if chill != null:
				if not _apply_chill(group, hit, chill):
					return &"chill_application"
				posting.applied_elemental_pair = posting.applied_elemental_pair or posting.burn_before
		var application := posting.impact.action.bleed
		if application == null or not hit.hostile or not group.actors[hit.target].is_alive():
			continue
		if not group.bleeds.has(hit.target):
			group.bleeds[hit.target] = CombatBleedLedger.create(hit.target, hit.target_life)
		if not group.bleeds[hit.target].apply(hit, group.receipt.due, application,
				group.actors.get(hit.source), group.actors[hit.target]):
			return &"bleed_application"
	if not _displace(group, postings):
		return &"displacement"
	if not _cinder_transfer_shares.is_empty() and not _apply_cinder_transfers(group, postings):
		return &"cinder_transfer"
	if not _recover(group, postings):
		return &"recovery"
	for posting: Posting in postings:
		if posting.hit.eliminated:
			group.convergence_windows.erase(posting.hit.target)
			posting.hit.death_statuses = group.actors[posting.hit.target].statuses.duplicate()
			if group.bleeds.has(posting.hit.target):
				posting.hit.death_statuses[&"R01"] = group.bleeds[posting.hit.target].stack_count()
			group.receipt.eliminations.append(posting.hit)
			if not _bloodfire_rules.is_empty() and not _schedule_bloodfire(group, posting):
				return &"bloodfire_schedule"
			if not _earn_elimination_barrier(group, posting.hit):
				return &"elimination_barrier"
	group.pending.clear()
	return _queue_descendants(group, postings)


static func _rime_prestate(group: Group, impact: Impact, target: CombatantState) -> bool:
	if impact.rime_action != null:
		var parent := group.receipt.hits[impact.parent - 1]
		if parent.target == impact.target and parent.target_life == impact.target_life:
			return impact.pre_parent_chill
	return target.chill != null and target.chill.owned_at(impact.origin, group.receipt.due)


static func _owned_burn(group: Group, impact: Impact) -> CombatBurn:
	var owner := _burn_owner(impact.origin.provenance, impact.origin.owner)
	var burn: CombatBurn = group.burns.get(impact.target, {}).get(owner)
	return burn if burn != null and burn.target_life() == impact.target_life else null


func _schedule_bloodfire(group: Group, posting: Posting) -> bool:
	var hit := posting.hit
	if (not hit.hostile or hit.origin.provenance != CombatOrigin.Provenance.SEAT
			or hit.family == StarterCombatRules.BLOODFIRE or posting.impact.reaction == StarterCombatRules.BLOODFIRE):
		return true
	var rule: BloodfireRule = _bloodfire_rules.get(hit.origin.owner)
	if rule == null or posting.before_bleed == null or not posting.before_bleed.has_owner(hit.origin):
		return true
	var now := group.receipt.due
	var rank: int = group.bloodfire_ranks.get(hit.origin.owner, 0)
	var authored_duration := StarterCombatRules.lingering_duration(rule.duration, rank)
	var duration := mini(authored_duration, RunAuthority.MAX_TICK - now.tick)
	if duration <= 0:
		return true
	var bleed: CombatBleedLedger = group.bleeds.get(hit.target)
	var burn := _owned_burn(group, posting.impact)
	if bleed == null or not bleed.capture(now).has_owner(hit.origin) or burn == null or not burn.active_for(hit.origin, now, true):
		return true
	var target := group.actors[hit.target]
	var geometry: RealmGeometry = group.geometry.get(target.realm, _geometry.get(target.realm))
	var center := geometry.circle_center(target.id, 0) if geometry != null else null
	if center == null:
		return false
	var field := BloodfireField.new()
	field.rule = rule
	field.source = hit.source
	field.source_life = hit.source_life
	field.realm = target.realm
	field.center = PlayerControlState.copy_point(center)
	field.origin = hit.origin.copy()
	field.cadence = CombatDeliverySchedule.create(now, duration, rule.period)
	if field.cadence == null:
		return false
	field.began = now.tick
	field.ends = now.tick + duration
	var source: CombatantState = group.actors.get(hit.source)
	if (rank >= 5 and duration == authored_duration and source != null and source.is_alive()
			and source.life == field.source_life and source.realm == field.realm):
		field.resonance_visit = source.realm_visit
	group.bloodfire.append(field)
	return true


static func _flashfire_prestate(group: Group, impact: Impact) -> bool:
	var burn := _owned_burn(group, impact)
	if burn == null or not burn.active_for(impact.origin, group.receipt.due):
		return false
	if impact.reaction == &"R02.lightning":
		var parent := group.receipt.hits[impact.parent - 1]
		if parent.target == impact.target and parent.target_life == impact.target_life:
			return impact.pre_parent_burn
	return true


static func _apply_fracture(group: Group, posting: Posting) -> bool:
	var hit := posting.hit
	if (not hit.hostile or hit.origin.provenance != CombatOrigin.Provenance.SEAT or hit.parent != 0
			or hit.family not in CombatFracture.PRIMARY_FAMILIES):
		return true
	var rank: int = group.fracture_ranks.get(hit.origin.owner, 0)
	var target := group.actors[hit.target]
	if rank == 0 or not target.is_alive() or target.provenance != CombatOrigin.Provenance.SPAWN:
		return true
	for part: ComponentReceipt in hit.components:
		var defense := target.physical if part.kind == CombatAction.Damage.PHYSICAL else target.magical
		if defense.immune:
			continue
		if target.fracture == null:
			target.fracture = CombatFracture.new()
		hit.fracture_applied = target.fracture.apply(hit.origin.owner, rank, group.receipt.due,
			posting.impact.action.fracture_duration)
		return hit.fracture_applied
	return true


static func _apply_chill(group: Group, hit: Hit, application: CombatChillLedger.Application) -> bool:
	var target := group.actors[hit.target]
	if target.chill == null:
		target.chill = CombatChillLedger.create(target.id, target.life)
	return target.chill.apply(hit, group.receipt.due, Quantity.from_count(application.basis_points, 4), application.duration)


static func _apply_burn(group: Group, hit: Hit, application: CombatBurn.Application) -> StatusApplication:
	var now := group.receipt.due
	var owner := _burn_owner(hit.origin.provenance, hit.origin.owner)
	if not group.burns.has(hit.target):
		var empty: Dictionary[String, CombatBurn] = {}
		group.burns[hit.target] = empty
	var owners := group.burns[hit.target]
	var prior: CombatBurn = owners.get(owner)
	if prior != null and prior.target_life() == hit.target_life and prior.active_for(hit.origin, now):
		return StatusApplication.APPLIED if prior.refresh(hit, now, application.duration) else StatusApplication.FAULT
	var potency := QuantityFormula.amplified_damage(application.offense.base, application.offense.categories)
	if potency == null or potency.sign_value < 0:
		return StatusApplication.FAULT
	if potency.sign_value == 0:
		if owners.is_empty():
			group.burns.erase(hit.target)
		return StatusApplication.SKIPPED
	var burn := CombatBurn.ignite(hit, now, potency, application.duration, application.period,
		application.growth, application.cap)
	if burn == null:
		return StatusApplication.FAULT
	if application.final_resonance:
		burn.bind_resonance(group.actors.get(hit.source), group.actors[hit.target])
	owners[owner] = burn
	return StatusApplication.APPLIED


static func _burn_owner(provenance: CombatOrigin.Provenance, owner: StringName) -> String:
	return "%d/%s" % [provenance, owner]


static func _apply_cinder_transfers(group: Group, postings: Array[Posting]) -> bool:
	var now := group.receipt.due
	for posting: Posting in postings:
		var offer := posting.cinder_offer
		var evidence := posting.hit.creature_contacts
		if offer == null or evidence == null or not evidence.certified or evidence.first.is_empty():
			continue
		if offer.potency == null:
			return false
		if offer.potency.sign_value == 0:
			continue
		var cause := posting.hit
		var owner := _burn_owner(cause.origin.provenance, cause.origin.owner)
		for contact: CombatCreatureContact.Contact in evidence.first:
			var target := group.actors[contact.creature]
			var owners: Dictionary = group.burns.get(target.id, {})
			var prior: CombatBurn = owners.get(owner)
			if prior != null and prior.target_life() == target.life and prior.active_for(cause.origin, now):
				prior.transfer(cause.origin, now, offer.duration, offer.potency)
				continue
			if offer.duration < offer.period:
				continue
			var application := Hit.new()
			application.accepted = true
			application.target = target.id
			application.target_life = target.life
			application.source = cause.source
			application.source_life = cause.source_life
			application.origin = cause.origin
			var burn := CombatBurn.ignite_transfer(application, now, offer)
			if burn == null:
				return false
			owners[owner] = burn
			group.burns[target.id] = owners
	return true


func _publish_group() -> WaveResult:
	var group := _group
	for realm: StringName in group.revisions:
		if _geometry[realm].revision != group.revisions[realm]:
			return _interrupt(&"geometry_changed")
	if not _expire_barriers(group, true):
		return _interrupt(&"barrier_time")
	if not group.root.origins.is_empty() and not _queue.close(group.root):
		return _interrupt(&"stale_wave")
	for realm: StringName in group.geometry:
		_geometry[realm].adopt(group.geometry[realm])
	_actors = group.actors
	for owner: StringName in group.burst_ranks:
		_burst_rules[owner].last_active_rank = group.burst_ranks[owner]
	for owner: StringName in group.death_bloom_ranks:
		_death_bloom_rules[owner].record_closed_rank(group.death_bloom_ranks[owner], group.death_bloom_spatial_ranks[owner])
	_bleeds = group.bleeds
	_burns = group.burns
	_wakes = group.wakes
	_bloodfire = group.bloodfire
	_transmutations = group.transmutations
	_convergence_windows = group.convergence_windows
	_echoes = group.echoes
	for lance: Commitment in group.penetrations:
		lance.penetrations = group.penetrations[lance]
	for activation: Commitment in group.spent_flashfire:
		activation.flashfire_spent = true
	for tether: Commitment in group.currents:
		tether.currents.assign(group.currents[tether])
	for origin: CombatOrigin in group.root.origins:
		_impacts.erase(origin.occurrence_key())
		_mine_entries.erase(origin.occurrence_key())
		_tether_expiries.erase(origin.occurrence_key())
	for charge: CombatMineCharge in group.detonations:
		charge.detonate(group.receipt.due)
	for key: String in group.activation_outcomes:
		var held := _hp_activations[key]
		if group.activation_outcomes[key] == ActivationOutcome.PAID:
			held.payment_pending = false
		else:
			_actions.erase(key)
		_hp_activations.erase(key)
	_closed = group.root.due
	_group = null
	_last_published_group = group.receipt
	_claimed_weapon_echo_parents.clear()
	_terminal = _evaluate_terminal()
	group.receipt.terminal = _terminal
	if _terminal != Terminal.ACTIVE:
		_retire_combat_work()
	return group.receipt


func _retire_combat_work() -> void:
	_bleeds.clear()
	_burns.clear()
	_wakes.clear()
	_bloodfire.clear()
	_transmutations.clear()
	_convergence_windows.clear()
	_echoes.clear()
	_queue = CombatRootQueue.new()
	_impacts.clear()
	_mine_entries.clear()
	_tether_expiries.clear()
	_actions.clear()
	_weapon_echo_payments.clear()
	_claimed_weapon_echo_parents.clear()
	_last_published_group = null
	_hp_activations.clear()


static func _expire_barriers(group: Group, at_deadline: bool) -> bool:
	var ids: Array[StringName] = []
	for id: StringName in group.actors:
		if not group.actors[id].barriers.is_empty():
			ids.append(id)
	ids.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	for id: StringName in ids:
		var actor := group.actors[id]
		# Walk the original list so copy-on-write and removal cannot skip a layer.
		for barrier: CombatantState.Barrier in actor.barriers.duplicate():
			if barrier.expires == null:
				continue
			var order := barrier.expires.order_against(group.receipt.due)
			if order == RealmCircleTime.Order.UNRESOLVED:
				return false
			if order == RealmCircleTime.Order.BEFORE or (at_deadline and order == RealmCircleTime.Order.SAME):
				var draft := _edit_actor(group, id)
				for layer: CombatantState.Barrier in draft.barriers:
					if layer.id == barrier.id:
						group.receipt.ended_barriers.append(_barrier_end(draft, layer, BarrierEnd.EXPIRED))
						draft.barriers.erase(layer)
						draft.end_rates(layer.mask)
						break
	return true


func _evaluate_terminal() -> Terminal:
	if _creator.is_empty():
		return Terminal.ACTIVE
	if not _actors[_creator].is_alive():
		return Terminal.VICTORY
	for id: StringName in _eligible:
		if _actors[id].is_alive():
			return Terminal.ACTIVE
	return Terminal.DEFEAT


func _accepting() -> bool:
	return _fault.is_empty() and _group == null and _terminal == Terminal.ACTIVE


static func _apply_statuses(group: Group, postings: Array[Posting]) -> void:
	# Make all finite claims against the captured wave before adding statuses.
	for posting: Posting in postings:
		var hit := posting.hit
		var status := posting.impact.action.consume_status
		var target := group.actors[hit.target]
		if status.is_empty() or not hit.before_statuses.has(status) or not target.statuses.has(status):
			continue
		if target.statuses[status] > 1:
			target.statuses[status] -= 1
		else:
			target.statuses.erase(status)
		hit.status_consumed = true
	for posting: Posting in postings:
		var action := posting.impact.action
		var target := group.actors[posting.hit.target]
		if (target.is_alive() and not action.add_status.is_empty()
				and (action.consume_status.is_empty() or posting.hit.status_consumed)):
			target.statuses[action.add_status] = maxi(int(target.statuses.get(action.add_status, 0)), action.status_units)


func _displace(group: Group, postings: Array[Posting]) -> bool:
	for posting: Posting in postings:
		var action := posting.impact.action
		var offset := action.displacement
		var hit := posting.hit
		var target := group.actors[hit.target]
		if (offset == null and action.push_center == null) or not target.is_alive() or target.displacement_resistance == 1.0:
			continue
		var realm := target.realm
		if not group.geometry.has(realm):
			if not _geometry.has(realm) or _geometry[realm].revision != group.revisions[realm]:
				return false
			group.geometry[realm] = _geometry[realm].fork()
		var geometry := group.geometry[realm]
		var start := geometry.circle_center(target.id, hit.shape)
		if start == null:
			return false
		var scale := 1.0 if posting.impact.resisted_displacement else 1.0 - target.displacement_resistance
		var finish: RealmSweep.Point
		if action.push_center != null:
			var center := action.push_center
			var axis := PlayerControlState.direction(center, start, RealmSweep.Point.new(0, 0))
			if axis.x == 0.0 and axis.y == 0.0:
				continue
			if action.radial_pull:
				var distance := sqrt((start.x - center.x) ** 2 + (start.y - center.y) ** 2)
				var portion := minf(1.0, action.radial_distance * scale / distance)
				finish = RealmSweep.Point.new(lerpf(start.x, center.x, portion), lerpf(start.y, center.y, portion))
			else:
				offset = RealmSweep.Point.new(axis.x * action.radial_distance, axis.y * action.radial_distance)
		if finish == null:
			finish = RealmSweep.Point.new(start.x + offset.x * scale, start.y + offset.y * scale)
		var glacial := _glacial_rule(hit, target, group.receipt.due) if not _glacial_rules.is_empty() else null
		var minimum_approach := glacial.min_approach_distance if glacial != null else 0.0
		var discovery_mask: int = _impact_discovery_masks.get(hit.origin.owner, 0)
		if (discovery_mask != 0 and target.provenance == CombatOrigin.Provenance.SPAWN
				and GeometryOfImpact.is_starter_contact(hit) and geometry.circle_category(target.id, hit.shape) & discovery_mask):
			minimum_approach = (GeometryOfImpact.MINIMUM_APPROACH if minimum_approach == 0.0
				else minf(minimum_approach, GeometryOfImpact.MINIMUM_APPROACH))
		var creature_mask := 0
		var burst := false
		if (hit.hostile and hit.origin.provenance == CombatOrigin.Provenance.SEAT
				and target.provenance == CombatOrigin.Provenance.SPAWN):
			if _formation_impact_owners.has(hit.origin.owner):
				minimum_approach = (LivingFormation.RESONANCE_MIN_APPROACH if minimum_approach == 0.0
					else minf(minimum_approach, LivingFormation.RESONANCE_MIN_APPROACH))
			creature_mask = _forced_creature_masks.get(hit.origin.owner, 0)
			if group.burst_ranks.get(hit.origin.owner, 0) > 0:
				var mask := _burst_rules[hit.origin.owner].hostiles
				burst = (geometry.circle_category(target.id, hit.shape) & mask) != 0
				if burst:
					creature_mask |= mask
					minimum_approach = CombatCreatureContact.MIN_NORMAL_APPROACH if minimum_approach == 0.0 else minf(
						minimum_approach, CombatCreatureContact.MIN_NORMAL_APPROACH)
		var member_starts: Dictionary[int, RealmSweep.Point] = {}
		if creature_mask != 0:
			member_starts = CombatCreatureContact.capture(geometry, target.id, creature_mask)
		hit.displacement = geometry.displace_body(target.id, hit.shape, finish, _blocker_masks[realm], minimum_approach)
		if hit.displacement == null:
			return false
		if not member_starts.is_empty():
			hit.creature_contacts = CombatCreatureContact.certify(geometry, target.id, member_starts, creature_mask, group.actors)
		var settled := hit.displacement.finish
		if settled.x != start.x or settled.y != start.y:
			if action.radial_pull and action.push_center != null and target.provenance == CombatOrigin.Provenance.SPAWN:
				hit.inward_center = PlayerControlState.copy_point(action.push_center)
			if burst:
				if hit.creature_contacts == null or not hit.creature_contacts.certified:
					return false
				hit.burst = CombatCollisionBurst.measure(hit, geometry, finish)
			if glacial != null and not _measure_glacial_impact(group, posting, target, glacial, finish):
				return false
			if hit.hostile and action.wake_targets > 0 and posting.before_bleed != null and posting.before_bleed.has_owner(hit.origin):
				var wake := Wake.new()
				wake.realm = realm
				wake.start = PlayerControlState.copy_point(start)
				wake.finish = PlayerControlState.copy_point(settled)
				wake.action = action
				wake.origin = hit.origin.copy()
				wake.cadence = CombatDeliverySchedule.create(group.receipt.due, action.wake_duration, action.wake_period)
				if wake.cadence == null:
					return false
				var source: CombatantState = group.actors.get(action.source)
				if (action.wake_final_resonance and source != null and source.is_alive()
						and source.life == action.source_life and source.realm == realm):
					wake.resonance_visit = source.realm_visit
				group.wakes.append(wake)
				hit.wake_duration = action.wake_duration
				hit.wake_radius = action.wake_radius
			var poses: Dictionary = group.displaced_poses.get_or_add(target.id, {})
			poses[hit.shape] = [settled.x, settled.y]
		elif action.family == StarterWeapon.WHIP_RETRACTION:
			hit.displacement = null
	return true


func _glacial_rule(hit: Hit, target: CombatantState, due: CombatInstant) -> GlacialImpactRule:
	if (hit.hostile and hit.origin.provenance == CombatOrigin.Provenance.SEAT
			and target.chill != null and target.chill.owned_at(hit.origin, due, true)):
		return _glacial_rules.get(hit.origin.owner)
	return null


static func _measure_glacial_impact(group: Group, posting: Posting, target: CombatantState,
		rule: GlacialImpactRule, requested: RealmSweep.Point) -> bool:
	var hit := posting.hit
	var solid_speed := 0.0
	for blocker: RealmGeometry.Contact in hit.displacement.stopped_by:
		if blocker.normal_approach * blocker.proof.earliest >= rule.min_approach_distance:
			solid_speed = maxf(solid_speed, blocker.normal_approach)
	var strongest := (0.5 * target.effective_mass * solid_speed) * solid_speed
	var position := hit.displacement.finish
	var evidence := hit.creature_contacts
	if evidence != null and evidence.certified:
		var step_x := requested.x - hit.displacement.start.x
		var step_y := requested.y - hit.displacement.start.y
		for contact: CombatCreatureContact.Contact in evidence.first:
			if contact.approach_distance < rule.min_approach_distance:
				continue
			var receiver := group.actors[contact.creature]
			var lighter := minf(target.effective_mass, receiver.effective_mass)
			var heavier := maxf(target.effective_mass, receiver.effective_mass)
			var reduced_mass := lighter / (1.0 + lighter / heavier)
			# The settled sweep certifies contact. The normal speed uses the
			# resisted one-tick motion before clipping, just as for a solid.
			var speed := step_x * contact.normal.x + step_y * contact.normal.y
			var strength := (0.5 * reduced_mass * speed) * speed
			if strength > strongest:
				strongest = strength
				position = contact.mover_position
	var fraction := minf(strongest / rule.full_strength, 1.0)
	var weight := roundi(fraction * RunPreparation.BASIS_POINTS)
	if weight == 0:
		return true
	posting.glacial_damage = rule.max_damage.multiply(Quantity.from_count(weight, 4))
	posting.glacial_position = position
	return posting.glacial_damage != null


func _recover(group: Group, postings: Array[Posting]) -> bool:
	var converted: Dictionary[String, BarrierCredit] = {}
	for posting: Posting in postings:
		var action := posting.impact.action
		var hit := posting.hit
		var source: CombatantState = group.actors.get(hit.source)
		if source == null or source.life != hit.source_life:
			continue
		var passive_rank := 0
		if hit.hostile and hit.origin.provenance == CombatOrigin.Provenance.SEAT:
			passive_rank = group.vital_exchange_ranks.get(hit.origin.owner, 0)
		if not action.damage_recovery.is_empty() or passive_rank > 0:
			var owner := _controller(group.actors, source)
			if owner != null and owner.is_alive() and owner.max_hp != null:
				if owner.owner != hit.origin.owner:
					passive_rank = 0
				if not _recover_from_damage(_edit_actor(group, owner.id), posting, passive_rank, group.receipt.due):
					return false
		if not source.is_alive():
			continue
		if action.restore_source != null:
			posting.hit.hp_restored = Quantity.from_count(0)
			if source.max_hp != null:
				var flat := action.restore_source
				var actor := _edit_actor(group, source.id)
				var direct := QuantityLayerLedger.recovery(QuantityFraction.from_amount(flat), flat, actor.hp, actor.max_hp, false)
				if direct == null:
					return false
				actor.hp = direct.hp
				posting.hit.hp_restored = direct.hp_restored
		if action.barrier_for_source != null:
			if not _grant_barrier(group, _edit_actor(group, source.id), posting.hit, action.barrier_for_source):
				return false
		if action.converted_barrier != null:
			var key := action.origin.occurrence_key()
			var credit: BarrierCredit = converted.get(key)
			if credit == null:
				credit = BarrierCredit.new()
				credit.first_hit = posting.hit
				credit.rule = action.converted_barrier
				converted[key] = credit
			for component: ComponentReceipt in posting.hit.components:
				credit.hp = credit.hp.add(component.hostile_hp_removed)
				if credit.hp == null:
					return false
	for credit: BarrierCredit in converted.values():
		if credit.hp.sign_value == 0:
			continue
		var grant := credit.rule.grant.copy()
		var capacity := credit.hp.multiply(credit.rule.rate)
		if capacity == null:
			return false
		if capacity.compare(grant.capacity) < 0:
			grant.capacity = capacity
		if not _grant_barrier(group, _edit_actor(group, credit.first_hit.source), credit.first_hit, grant):
			return false
	return true


static func _earn_elimination_barrier(group: Group, hit: Hit) -> bool:
	if not hit.hostile or hit.origin.provenance != CombatOrigin.Provenance.SEAT:
		return true
	var source: CombatantState = group.actors.get(hit.source)
	var owner := _controller(group.actors, source) if source != null else null
	if owner == null or not owner.is_alive() or owner.owner != hit.origin.owner or owner.barrier_on_elimination == null:
		return true
	return _grant_barrier(group, _edit_actor(group, owner.id), hit, owner.barrier_on_elimination)


func _recover_from_damage(actor: CombatantState, posting: Posting, passive_rank: int, now: CombatInstant) -> bool:
	var hit := posting.hit
	var action := posting.impact.action
	var eligible := Quantity.from_count(0)
	for component: ComponentReceipt in hit.components:
		eligible = eligible.add(component.hostile_hp_removed)
		if eligible == null:
			return false
	for rule: CombatAction.DamageRecovery in action.damage_recovery:
		if not _post_recovery(actor, hit, eligible, rule):
			return false
	if passive_rank == 0 or eligible.sign_value == 0:
		return true
	var passive := _vital_exchange[actor.owner].for_health(passive_rank, actor, now)
	return passive != null and _post_recovery(actor, hit, eligible, passive)


static func _post_recovery(actor: CombatantState, hit: Hit, eligible: Quantity, rule: CombatAction.DamageRecovery) -> bool:
	var raw := QuantityFormula.source_limited_recovery(eligible, rule.rate, rule.limit, rule.amplification)
	if raw == null:
		return false
	var nominal := Quantity.quantize_ratio(raw.numerator, raw.divisor)
	var draft := QuantityLayerLedger.recovery(raw, nominal, actor.hp, actor.max_hp, rule.admits_excess)
	if draft == null:
		return false
	actor.hp = draft.hp
	var receipt := RecoveryReceipt.new()
	receipt.id = rule.id
	receipt.recipient = actor.id
	receipt.life = actor.life
	receipt.eligible_hp_removed = eligible
	receipt.offered = draft.offered
	receipt.restored = draft.hp_restored
	receipt.eligible_excess = draft.eligible_excess
	receipt.discarded = draft.discarded
	hit.damage_recovery.append(receipt)
	return true


static func _grant_barrier(group: Group, actor: CombatantState, hit: Hit, grant: CombatAction.BarrierGrant) -> bool:
	var prior: CombatantState.Barrier
	for barrier: CombatantState.Barrier in actor.barriers:
		if barrier.id == grant.id:
			prior = barrier
			break
	var prior_pool := prior.pool if prior != null else null
	var prior_expiry := prior.expires if prior != null else null
	var layer := actor.grant_barrier(grant, group.receipt.due)
	if layer == null:
		return false
	if layer != prior:
		if prior != null:
			group.receipt.ended_barriers.append(_barrier_end(actor, prior, BarrierEnd.REPLACED))
		hit.granted_barrier = grant.id
	elif layer.pool != prior_pool or layer.expires != prior_expiry:
		hit.granted_barrier = grant.id
	return true


static func _barrier_end(actor: CombatantState, layer: CombatantState.Barrier, reason: BarrierEnd) -> EndedBarrier:
	var receipt := EndedBarrier.new()
	receipt.target = actor.id
	receipt.life = actor.life
	receipt.id = layer.id
	receipt.generation = layer.generation
	receipt.reason = reason
	receipt.remaining = layer.pool.amount
	return receipt


static func _edit_actor(group: Group, id: StringName) -> CombatantState:
	if not group.touched.has(id):
		group.actors[id] = group.actors[id].copy()
		group.touched[id] = true
	return group.actors[id]


func _queue_descendants(group: Group, postings: Array[Posting]) -> StringName:
	var claims: Array[ReactionClaim] = []
	var flashes := _flashfire_winners(group, postings)
	for posting: Posting in postings:
		var source: CombatantState = group.actors.get(posting.hit.source)
		var target := group.actors[posting.hit.target]
		if source != null and (source.life != posting.hit.source_life or source.realm != target.realm):
			source = null
		if source != null:
			if not group.convergence_ranks.is_empty() and not _queue_convergence(group, claims, posting, source, target):
				return &"convergence_geometry"
			if (posting.impact.action.retraction_distance > 0.0
					and not _queue_retraction(group, claims, posting, source, target)):
				return &"retraction_geometry"
			if posting.rupture_stacks > 0 and target.is_alive():
				var damage := Quantity.from_count(posting.impact.action.rupture_per_stack)
				_queue_damage_reaction(claims, posting, source, target, &"RP01.thunder_rupture",
					damage.multiply(Quantity.from_count(posting.rupture_stacks)))
			if posting.glacial_damage != null:
				_queue_damage_reaction(claims, posting, source, target, StarterCombatRules.GLACIAL_IMPACT,
					posting.glacial_damage, posting.hit.shape, CombatAction.Damage.PHYSICAL)
			if posting.applied_elemental_pair and target.is_alive():
				if posting.catalytic_damage != null:
					_queue_damage_reaction(claims, posting, source, target, StarterCombatRules.CATALYTIC_REACTION,
						posting.catalytic_damage)
				if (posting.impact.action.thermal_shock_damage > 0
						and not _queue_thermal_shock(group, claims, posting, source, target)):
					return &"thermal_shock_cooldown"
			var activation := posting.impact.flashfire
			if activation != null and flashes.get(activation) == posting:
				if not _queue_flashfire(group, claims, posting, source):
					return &"flashfire_geometry"
			if ((posting.hit.hostile and posting.impact.action.lightning_damage != null)
					or (posting.impact.rime_action != null and posting.rime_chilled and posting.hit.dealt_hostile_damage())):
				var arc_failure := _queue_lightning(group, claims, posting, source)
				if not arc_failure.is_empty():
					return arc_failure
			var attacker_failure := _gather_claims(group, claims, source, target, posting, false)
			if not attacker_failure.is_empty():
				return attacker_failure
		if posting.hit.burst != null and not _queue_collision_burst(group, claims, posting, target.realm):
			return &"collision_burst_geometry"
		if group.reprisal_ranks.has(target.owner) and not _queue_reprisal(group, claims, posting, target):
			return &"reprisal"
		if posting.hit.eliminated and not _queue_death_bloom(group, claims, posting, target):
			return &"death_bloom_geometry"
		var failure := _gather_claims(group, claims, target, source, posting, true)
		if not failure.is_empty():
			return failure
	if not claims.is_empty() and 5 in group.death_bloom_ranks.values() and not _queue_bloom_convergence(group, claims):
		return &"bloom_convergence_geometry"
	for claim: ReactionClaim in claims:
		var failure := _choose_descendant(group, claim)
		if not failure.is_empty():
			return failure
	return &"causal_cycle" if _has_repeated_continuation(group) else &""


func _queue_convergence(group: Group, claims: Array[ReactionClaim], posting: Posting, source: CombatantState,
		target: CombatantState) -> bool:
	var hit := posting.hit
	var rank: int = group.convergence_ranks.get(hit.origin.owner, 0)
	if (rank == 0 or hit.origin.provenance != CombatOrigin.Provenance.SEAT
			or target.provenance != CombatOrigin.Provenance.SPAWN or not target.is_alive()):
		return true
	var binding := _convergence_rules[hit.origin.owner]
	if not binding.compatible(hit):
		return true
	var window: CombatSourceWindow = group.convergence_windows.get(target.id)
	if window == null or not window.for_life(target.id, target.life):
		window = CombatSourceWindow.create(target.id, target.life, CombatConvergence.WINDOW,
			CombatConvergence.COOLDOWN, CombatConvergence.THIRD_WINDOW)
	else:
		window = window.copy()
	group.convergence_windows[target.id] = window
	var matched := window.observe(group.receipt, hit, true, rank == 5)
	if matched == null:
		return true
	var third := matched.third != null
	_queue_damage_reaction(claims, posting, source, target, CombatConvergence.ID, binding.damage(rank, third))
	return third or rank < 3 or _queue_convergent_shock(group, claims, posting, source, target, binding, rank)


func _queue_convergent_shock(group: Group, claims: Array[ReactionClaim], posting: Posting, source: CombatantState,
		primary: CombatantState, binding: CombatConvergence, rank: int) -> bool:
	var realm := primary.realm
	var floor: RealmGeometry = group.geometry.get(realm, _geometry.get(realm))
	if floor == null or _geometry[realm].revision != group.revisions[realm]:
		return false
	var center := floor.circle_center(primary.id, posting.hit.shape)
	if center == null:
		return false
	var area := floor.certify_circle_snapshot(realm, center, CombatConvergence.SHOCK_RADIUS, binding.hostiles, primary.id)
	if area == null or not area.unresolved.is_empty():
		return false
	var damage := binding.shock_damage(rank)
	var reached: Dictionary[StringName, bool] = {}
	for contact: RealmGeometry.Contact in area.contacts:
		var target: CombatantState = group.actors.get(contact.entity)
		if (target == null or target == primary or target.realm != realm or not target.is_alive()
				or target.provenance != CombatOrigin.Provenance.SPAWN or reached.has(target.id)):
			continue
		var at := floor.circle_center(target.id, contact.shape)
		var sight := floor.certify_frozen_path(realm, center, at, 0.0, _blocker_masks[realm], primary.id)
		if sight == null or not sight.unresolved.is_empty():
			return false
		if sight.contacts.is_empty():
			_queue_damage_reaction(claims, posting, source, target, CombatConvergence.SHOCK, damage, contact.shape)
			reached[target.id] = true
	posting.hit.convergence_center = center
	return true


func _queue_retraction(group: Group, claims: Array[ReactionClaim], posting: Posting,
		source: CombatantState, target: CombatantState) -> bool:
	var hit := posting.hit
	if not hit.dealt_hostile_damage() or not target.is_alive() or target.displacement_resistance == 1.0:
		return true
	var floor: RealmGeometry = group.geometry.get(source.realm, _geometry.get(source.realm))
	if floor == null or _geometry[source.realm].revision != group.revisions[source.realm]:
		return false
	var center := floor.circle_center(source.id, 0)
	var from := floor.circle_center(target.id, hit.shape)
	if center == null or from == null or (center.x == from.x and center.y == from.y):
		return true
	var path := floor.certify_frozen_path(source.realm, from, center, 0.0, _blocker_masks[source.realm], hit.target)
	if path == null or not path.unresolved.is_empty():
		return false
	if not path.contacts.is_empty():
		return true
	var distance := posting.impact.action.retraction_distance / maxf(target.effective_mass, 1.0)
	if distance <= 0.0:
		return true
	var rule := CombatFollowUp.new()
	rule.id = StarterWeapon.WHIP_RETRACTION
	rule.family = rule.id
	var claim := ReactionClaim.new()
	claim.rule = rule
	claim.posting = posting
	claim.actor = source
	claim.target = target
	claim.shape = hit.shape
	claim.pull_center = center
	claim.pull_distance = distance
	claims.append(claim)
	return true


static func _queue_thermal_shock(group: Group, claims: Array[ReactionClaim], posting: Posting,
		source: CombatantState, target: CombatantState) -> bool:
	var origin := posting.hit.origin
	var owner := _burn_owner(origin.provenance, origin.owner)
	var now := group.receipt.due
	var ready: CombatInstant = target.thermal_shock_ready.get(owner)
	if ready != null:
		match now.order_against(ready):
			RealmCircleTime.Order.BEFORE: return true
			RealmCircleTime.Order.UNRESOLVED: return false
	var action := posting.impact.action
	var next_ready := now.after_ticks(action.thermal_shock_cooldown_ticks)
	if next_ready == null:
		return false
	target.thermal_shock_ready[owner] = next_ready
	_queue_damage_reaction(claims, posting, source, target, StarterCombatRules.THERMAL_SHOCK,
		Quantity.from_count(action.thermal_shock_damage))
	return true


func _queue_reprisal(group: Group, claims: Array[ReactionClaim], posting: Posting, owner: CombatantState) -> bool:
	var hit := posting.hit
	if (owner.provenance != CombatOrigin.Provenance.SEAT or not owner.controller.is_empty()
			or hit.source == owner.id or hit.origin.provenance != CombatOrigin.Provenance.SPAWN
			or not hit.dealt_hostile_damage() or hit.family in [&"R01.bleed", CombatBurn.FAMILY, CombatBurn.FINAL_RESONANCE,
				&"RP02.blood_wake", StarterCombatRules.BLOODFIRE]):
		return true
	var rule := _reprisal_rules[owner.owner]
	var due := group.receipt.due
	var rank := group.reprisal_ranks[owner.owner]
	var radius := rule.radius_for_hit(owner, due, rank)
	if radius < 0.0:
		return false
	if owner.last_reprisal != null:
		var elapsed := due.completed_ticks_since(owner.last_reprisal)
		if elapsed < 0:
			return false
		if elapsed < rule.cooldown:
			return true
	var realm := owner.realm
	var geometry: RealmGeometry = group.geometry.get(realm, _geometry.get(realm))
	if geometry == null or _geometry[realm].revision != group.revisions[realm]:
		return false
	var center := geometry.circle_center(owner.id, 0)
	var area := geometry.certify_circle_snapshot(realm, center, radius, rule.hostiles, owner.id)
	if area == null or not area.unresolved.is_empty():
		return false
	var damage := rule.damage_for(hit, rank)
	if damage == null:
		return false
	var reached: Dictionary[StringName, bool] = {}
	for contact: RealmGeometry.Contact in area.contacts:
		var target: CombatantState = group.actors.get(contact.entity)
		if (target == null or target.realm != realm or not target.is_alive()
				or target.provenance != CombatOrigin.Provenance.SPAWN or reached.has(target.id)):
			continue
		var at := geometry.circle_center(target.id, contact.shape)
		var sight := geometry.certify_frozen_path(realm, center, at, 0.0, _blocker_masks[realm], owner.id)
		if sight == null or not sight.unresolved.is_empty():
			return false
		if sight.contacts.is_empty():
			reached[target.id] = true
			_queue_damage_reaction(claims, posting, owner, target, StarterCombatRules.REPRISAL_PULSE, damage, contact.shape)
	owner.last_reprisal = due
	hit.reprisal_at = center
	hit.reprisal_radius = radius
	return true


func _queue_collision_burst(group: Group, claims: Array[ReactionClaim], posting: Posting, realm: StringName) -> bool:
	var hit := posting.hit
	var burst := hit.burst
	var rule := _burst_rules[hit.origin.owner]
	var source := group.actors[rule.actor]
	var rank := group.burst_ranks[hit.origin.owner]
	var radius := CombatCollisionBurst.RADIUS
	if burst.solid and rank >= 5:
		radius += CombatCollisionBurst.SOLID_RADIUS_BONUS
	var damage := rule.damage(rank, burst)
	var floor := group.geometry[realm]
	var area := floor.certify_circle_snapshot(realm, burst.at, radius, rule.hostiles)
	if damage == null or area == null or not area.unresolved.is_empty():
		return false
	var reached: Dictionary[StringName, bool] = {}
	for contact: RealmGeometry.Contact in area.contacts:
		var target: CombatantState = group.actors.get(contact.entity)
		if (target == null or target.realm != realm or not target.is_alive()
				or target.provenance != CombatOrigin.Provenance.SPAWN or reached.has(target.id)):
			continue
		var at := floor.circle_center(target.id, contact.shape)
		var sight := floor.certify_frozen_path(realm, burst.sight_from, at, 0.0, _blocker_masks[realm], target.id)
		if sight == null or not sight.unresolved.is_empty():
			return false
		if sight.contacts.is_empty():
			_queue_damage_reaction(claims, posting, source, target, CombatCollisionBurst.ID, damage,
				contact.shape, CombatAction.Damage.PHYSICAL)
			reached[target.id] = true
	hit.burst_radius = radius
	return true


func _queue_death_bloom(group: Group, claims: Array[ReactionClaim], posting: Posting, victim: CombatantState) -> bool:
	var hit := posting.hit
	if not hit.hostile or hit.origin.provenance != CombatOrigin.Provenance.SEAT or victim.provenance != CombatOrigin.Provenance.SPAWN:
		return true
	var rank: int = group.death_bloom_ranks.get(hit.origin.owner, 0)
	if rank <= 0:
		return true
	var rule := _death_bloom_rules[hit.origin.owner]
	var realm := victim.realm
	var floor: RealmGeometry = group.geometry.get(realm, _geometry.get(realm))
	if floor == null or _geometry[realm].revision != group.revisions[realm]:
		return false
	if (floor.circle_category(victim.id, 0) & rule.hostiles) == 0:
		return true
	var center := floor.circle_center(victim.id, 0)
	var step := mini(posting.impact.bloom_step + 1, maxi(CombatDeathBloom.MAX_CASCADE_STEP, CombatDeathBloom.MAX_RADIUS_STEP))
	var authored_radius := CombatDeathBloom.radius_at(rank, step)
	var spatial_rank: int = group.death_bloom_spatial_ranks.get(hit.origin.owner, 0)
	var radius := StarterCombatRules.expanded_distance(authored_radius, spatial_rank)
	var damage := rule.damage_at(rank, step)
	if damage == null:
		return false
	var reached: Dictionary[StringName, RealmGeometry.Contact] = {}
	if not _sample_bloom_contacts(group, floor, victim, center, radius, rule.hostiles, reached):
		return false
	var reference: Dictionary[StringName, RealmGeometry.Contact] = {}
	var edge_damage := damage
	if spatial_rank == 5 and not reached.is_empty():
		if not _sample_bloom_contacts(group, floor, victim, center, authored_radius, rule.hostiles, reference):
			return false
		edge_damage = damage.multiply(Quantity.from_count(StarterCombatRules.OUTER_EDGE_PERCENT, 2))
		if edge_damage == null:
			return false
	var source := group.actors[rule.actor]
	for id: StringName in reached:
		var contact_damage := damage if reference.has(id) else edge_damage
		var claim := _queue_damage_reaction(claims, posting, source, group.actors[id], CombatDeathBloom.ID,
			contact_damage, reached[id].shape)
		claim.bloom_step = step
	hit.bloom_at = center
	hit.bloom_radius = radius
	return true


func _sample_bloom_contacts(group: Group, floor: RealmGeometry, victim: CombatantState, center: RealmSweep.Point,
		radius: float, hostiles: int, reached: Dictionary[StringName, RealmGeometry.Contact]) -> bool:
	var realm := victim.realm
	var area := floor.certify_circle_snapshot(realm, center, radius, hostiles, victim.id)
	if area == null or not area.unresolved.is_empty():
		return false
	for contact: RealmGeometry.Contact in area.contacts:
		var target: CombatantState = group.actors.get(contact.entity)
		if (target == null or not target.is_alive() or target.realm != realm
				or target.provenance != CombatOrigin.Provenance.SPAWN or reached.has(target.id)):
			continue
		var at := floor.circle_center(target.id, contact.shape)
		var sight := floor.certify_frozen_path(realm, center, at, 0.0, _blocker_masks[realm], victim.id)
		if sight == null or not sight.unresolved.is_empty():
			return false
		if sight.contacts.is_empty():
			reached[target.id] = contact
	return true


func _queue_bloom_convergence(group: Group, claims: Array[ReactionClaim]) -> bool:
	var first: Dictionary[Array, ReactionClaim] = {}
	var completed: Dictionary[Array, bool] = {}
	var extra: Array[ReactionClaim] = []
	var geometry_test := RealmCircleTime.new()
	for bloom: ReactionClaim in claims:
		var cause := bloom.posting.hit
		if bloom.rule.id != CombatDeathBloom.ID or group.death_bloom_ranks.get(cause.origin.owner, 0) != 5:
			continue
		var key := [cause.origin.owner, bloom.target.id]
		if completed.has(key):
			continue
		var realm := bloom.target.realm
		var floor: RealmGeometry = group.geometry.get(realm, _geometry.get(realm))
		var at := floor.circle_center(bloom.target.id, 0)
		if at == null:
			continue
		var overlap := geometry_test.measure(cause.bloom_at, cause.bloom_at, cause.bloom_radius, at, at, 0.0)
		if overlap.outcome == RealmCircleTime.Result.UNRESOLVED:
			return false
		if overlap.outcome != RealmCircleTime.Result.HIT:
			continue
		var path := floor.certify_frozen_path(realm, cause.bloom_at, at, 0.0, _blocker_masks[realm], cause.target)
		if path == null or not path.unresolved.is_empty():
			return false
		if not path.contacts.is_empty():
			continue
		var earlier: ReactionClaim = first.get(key)
		if earlier == null:
			first[key] = bloom
			continue
		var damage := _death_bloom_rules[cause.origin.owner].convergence_damage()
		if damage == null:
			return false
		var impact := _queue_damage_reaction(extra, bloom.posting, bloom.actor, bloom.target,
			CombatDeathBloom.CONVERGENCE, damage, 0)
		impact.rule.family = CombatDeathBloom.ID
		impact.rule.priority = -1
		impact.bloom_step = maxi(earlier.bloom_step, bloom.bloom_step)
		impact.contact_position = at
		completed[key] = true
	claims.append_array(extra)
	return true


static func _queue_damage_reaction(claims: Array[ReactionClaim], posting: Posting, source: CombatantState,
		target: CombatantState, id: StringName, damage: Quantity, shape: int = -1,
		kind: CombatAction.Damage = CombatAction.Damage.MAGICAL) -> ReactionClaim:
	var rule := CombatFollowUp.new()
	rule.id = id
	rule.family = rule.id
	rule.component = CombatAction.Component.new()
	rule.component.kind = kind
	rule.component.base = damage
	var claim := ReactionClaim.new()
	claim.rule = rule
	claim.posting = posting
	claim.actor = source
	claim.target = target
	claim.shape = posting.hit.shape if shape < 0 else shape
	claims.append(claim)
	return claim


static func _flashfire_winners(group: Group, postings: Array[Posting]) -> Dictionary[Commitment, Posting]:
	var winners: Dictionary[Commitment, Posting] = {}
	for posting: Posting in postings:
		var impact := posting.impact
		var activation := impact.flashfire
		if (activation == null or activation.flashfire_spent or group.spent_flashfire.has(activation)
				or impact.reaction != &"R02.lightning" or not posting.flashfire_burned or not posting.hit.dealt_hostile_damage()):
			continue
		var previous: Posting = winners.get(activation)
		# Claims share a commitment, so the earlier delivery part has PR12 precedence.
		if previous == null or impact.origin.delivery_part < previous.impact.origin.delivery_part:
			winners[activation] = posting
	return winners


func _queue_flashfire(group: Group, claims: Array[ReactionClaim], posting: Posting, source: CombatantState) -> bool:
	var activation := posting.impact.flashfire
	var action := activation.action
	var hit := posting.hit
	var geometry: RealmGeometry = group.geometry.get(source.realm, _geometry.get(source.realm))
	if geometry == null or _geometry[source.realm].revision != group.revisions[source.realm]:
		return false
	var center := geometry.circle_center(hit.target, hit.shape)
	var area := geometry.certify_circle_snapshot(source.realm, center, action.flashfire_radius,
		action.lightning_targets, source.id)
	if area == null or not area.unresolved.is_empty():
		return false
	var reached: Dictionary[StringName, bool] = {}
	for contact: RealmGeometry.Contact in area.contacts:
		var target: CombatantState = group.actors.get(contact.entity)
		if target == null or target.realm != source.realm or not target.is_alive() or reached.has(target.id):
			continue
		var at := geometry.circle_center(target.id, contact.shape)
		var sight := geometry.certify_frozen_path(source.realm, center, at, 0.0, _blocker_masks[source.realm], hit.target)
		if sight == null or not sight.unresolved.is_empty():
			return false
		if sight.contacts.is_empty():
			reached[target.id] = true
			_queue_damage_reaction(claims, posting, source, target, StarterCombatRules.FLASHFIRE,
				action.flashfire_damage, contact.shape)
	group.spent_flashfire[activation] = true
	hit.flashfire_at = center
	hit.flashfire_radius = action.flashfire_radius
	return true


func _queue_lightning(group: Group, claims: Array[ReactionClaim], posting: Posting, source: CombatantState) -> StringName:
	var rime := posting.impact.rime_action != null
	var action := posting.impact.rime_action if rime else posting.impact.action
	var hit := posting.hit
	var preceding_target := group.receipt.hits[hit.parent - 1].target if rime else &""
	var geometry: RealmGeometry = group.geometry.get(source.realm, _geometry.get(source.realm))
	if geometry == null or _geometry[source.realm].revision != group.revisions[source.realm]:
		return &"reaction_geometry"
	var motion := hit.displacement
	var center := motion.start if motion != null else geometry.circle_center(hit.target, hit.shape)
	if center == null:
		return &"reaction_geometry"
	var starts: Array[RealmSweep.Point] = [center]
	if not rime and action.storm_relay and motion != null and (motion.finish.x != center.x or motion.finish.y != center.y):
		starts.append(motion.finish)
	for i: int in starts.size():
		var at := starts[i]
		var contacts := geometry.certify_circle_snapshot(source.realm, at, action.lightning_reach, action.lightning_targets, hit.target)
		if contacts == null or not contacts.unresolved.is_empty():
			return &"reaction_geometry"
		var selected: RealmGeometry.Contact
		var best := INF
		for contact: RealmGeometry.Contact in contacts.contacts:
			var other: CombatantState = group.actors.get(contact.entity)
			if (other == null or not other.is_alive() or other.realm != source.realm or other.id == source.id
					or other.id == preceding_target):
				continue
			var pose := geometry.circle_center(other.id, contact.shape)
			if pose == null:
				continue
			var distance := (pose.x - at.x) ** 2 + (pose.y - at.y) ** 2
			# Snapshot enumeration is canonical. Keep the first clear shape at a tied distance.
			if distance >= best:
				continue
			var sight := geometry.certify_frozen_path(source.realm, at, pose, 0.0, _blocker_masks[source.realm], hit.target)
			if sight == null or not sight.unresolved.is_empty():
				return &"reaction_geometry"
			if sight.contacts.is_empty():
				selected = contact
				best = distance
		if selected == null:
			continue
		var damage := action.conductive_rime_damage if rime else action.lightning_damage
		if action.lightning_reference_reach > 0.0:
			match _lightning_reference_contact(geometry, at, hit.target, selected.entity,
					action.lightning_reference_reach, action.lightning_targets):
				RealmCircleTime.Result.UNRESOLVED:
					return &"reaction_geometry"
				RealmCircleTime.Result.MISS:
					damage = damage.multiply(Quantity.from_count(StarterCombatRules.OUTER_EDGE_PERCENT, 2))
					if damage == null:
						return &"reaction_numeric"
		var rule := CombatFollowUp.new()
		rule.id = &"R02.lightning" if i == 0 else &"RP03.storm_relay"
		if rime:
			rule.id = StarterCombatRules.CONDUCTIVE_RIME
		rule.family = rule.id
		rule.component = CombatAction.Component.new()
		rule.component.kind = CombatAction.Damage.MAGICAL
		rule.component.base = damage
		var claim := ReactionClaim.new()
		claim.rule = rule
		claim.posting = posting
		claim.actor = source
		claim.target = group.actors[selected.entity]
		claim.shape = selected.shape
		claim.arc_start = at
		claim.arc_end = geometry.circle_center(selected.entity, selected.shape)
		claims.append(claim)
	return &""


func _lightning_reference_contact(geometry: RealmGeometry, start: RealmSweep.Point, excluded: StringName,
		target: StringName, reach: float, mask: int) -> RealmCircleTime.Result:
	var contacts := geometry.certify_circle_snapshot(geometry.realm_id, start, reach, mask, excluded)
	if contacts == null or not contacts.unresolved.is_empty():
		return RealmCircleTime.Result.UNRESOLVED
	for contact: RealmGeometry.Contact in contacts.contacts:
		if contact.entity != target:
			continue
		var point := geometry.circle_center(target, contact.shape)
		if point == null:
			continue
		var sight := geometry.certify_frozen_path(geometry.realm_id, start, point, 0.0, _blocker_masks[geometry.realm_id], excluded)
		if sight == null or not sight.unresolved.is_empty():
			return RealmCircleTime.Result.UNRESOLVED
		if sight.contacts.is_empty():
			return RealmCircleTime.Result.HIT
	return RealmCircleTime.Result.MISS


func _gather_claims(group: Group, claims: Array[ReactionClaim], actor: CombatantState, counterpart: CombatantState,
		posting: Posting, defending: bool) -> StringName:
	for rule: CombatFollowUp in actor.follow_ups:
		if not _reaction_matches(rule, posting, actor.is_alive(), defending):
			continue
		var balance: Quantity = actor.resources.get(rule.resource)
		if rule.cost != null and (balance == null or balance.compare(rule.cost) < 0):
			continue
		var target: CombatantState = counterpart if rule.fresh_target.is_empty() else group.actors.get(rule.fresh_target)
		if target == null or not target.is_alive() or target.realm != actor.realm:
			continue
		var claim := ReactionClaim.new()
		claim.rule = rule
		claim.posting = posting
		claim.actor = actor
		claim.target = target
		claim.shape = posting.hit.shape if target.id == posting.hit.target else 0
		if not rule.fresh_target.is_empty():
			var shape := _fresh_shape(group, claim)
			if shape == -2:
				return &"reaction_geometry"
			if shape == -1:
				continue
			claim.shape = shape
		var index := claims.size()
		for earlier: int in claims.size():
			var existing := claims[earlier]
			if rule.resource.is_empty() or rule.resource != existing.rule.resource or actor.id != existing.actor.id:
				continue
			match _reaction_order(claim, existing):
				RealmCircleTime.Order.BEFORE: index = mini(index, earlier)
				RealmCircleTime.Order.UNRESOLVED: return &"reaction_order"
		claims.insert(index, claim)
	return &""


## A fresh recipient is chosen by the authored eligible target rule. Use the
## updated realm image to certify reach before charging it or admitting a hit.
func _fresh_shape(group: Group, claim: ReactionClaim) -> int:
	var realm := claim.actor.realm
	var geometry: RealmGeometry = group.geometry.get(realm, _geometry.get(realm))
	if geometry == null or _geometry[realm].revision != group.revisions[realm]:
		return -2
	var hit := claim.posting.hit
	var centered_on_impact := claim.rule.cause in [CombatFollowUp.Cause.KILL, CombatFollowUp.Cause.SOLID_IMPACT]
	var center_id := hit.target if centered_on_impact else claim.actor.id
	var center_shape := hit.shape if center_id == hit.target else 0
	var center := geometry.circle_center(center_id, center_shape)
	if center == null:
		return -2
	var reached := geometry.certify_circle_sweep(realm, center, center, claim.rule.reach, claim.rule.collision_mask, center_id)
	if reached == null:
		return -2
	for contact: RealmGeometry.Contact in reached.unresolved:
		if contact.entity == claim.target.id:
			return -2
	var first := -1
	for contact: RealmGeometry.Contact in reached.contacts:
		if contact.entity == claim.target.id and (first < 0 or contact.shape < first):
			first = contact.shape
	return first


static func _reaction_order(first: ReactionClaim, second: ReactionClaim) -> RealmCircleTime.Order:
	if first.rule.priority != second.rule.priority:
		return RealmCircleTime.Order.BEFORE if first.rule.priority > second.rule.priority else RealmCircleTime.Order.AFTER
	var origin := first.posting.hit.origin
	var other := second.posting.hit.origin
	var order := origin.committed_at.order_against(other.committed_at)
	if order != RealmCircleTime.Order.SAME:
		return order
	if origin.canonical_before(other):
		return RealmCircleTime.Order.BEFORE
	if other.canonical_before(origin):
		return RealmCircleTime.Order.AFTER
	if first.posting.hit.event != second.posting.hit.event:
		return RealmCircleTime.Order.BEFORE if first.posting.hit.event < second.posting.hit.event else RealmCircleTime.Order.AFTER
	return RealmCircleTime.Order.BEFORE if String(first.rule.id) < String(second.rule.id) else RealmCircleTime.Order.AFTER


static func _reaction_matches(rule: CombatFollowUp, posting: Posting, alive: bool, defending: bool) -> bool:
	if not defending:
		match rule.cause:
			CombatFollowUp.Cause.PAID_HIT: return alive and posting.hit.family not in [
				&"R01.bleed", CombatBurn.FAMILY, CombatBurn.FINAL_RESONANCE, &"RP02.blood_wake", StarterCombatRules.BLOODFIRE,
				StarterCombatRules.TEMPORAL_ECHO, StarterCombatRules.GLACIAL_IMPACT, StarterWeapon.WHIP_RETRACTION,
				StarterCombatRules.CATALYTIC_REACTION, CombatCollisionBurst.ID]
			CombatFollowUp.Cause.KILL: return posting.hit.eliminated
			CombatFollowUp.Cause.SOLID_IMPACT:
				return posting.hit.displacement != null and not posting.hit.displacement.stopped_by.is_empty()
		return false
	if rule.cause == CombatFollowUp.Cause.OWN_DEATH:
		return posting.hit.eliminated
	if not posting.impact.hostile:
		return false
	for component: ComponentReceipt in posting.hit.components:
		if (rule.cause in [CombatFollowUp.Cause.HOSTILE_HP, CombatFollowUp.Cause.HOSTILE_DAMAGE]
				and component.hostile_hp_removed.sign_value > 0):
			return true
		for barrier: LayerReceipt in component.barriers:
			if rule.cause == CombatFollowUp.Cause.HOSTILE_DAMAGE and barrier.absorbed.sign_value > 0:
				return true
			if rule.cause == CombatFollowUp.Cause.HOSTILE_LAYER and barrier.id == rule.layer and barrier.hostile_depletion:
				return true
	return false


static func _choose_descendant(group: Group, claim: ReactionClaim) -> StringName:
	var rule := claim.rule
	var balance: Quantity = group.actors[claim.actor.id].resources.get(rule.resource)
	if rule.cost != null and (balance == null or balance.compare(rule.cost) < 0):
		return &""
	var receipt := claim.posting.hit
	var cause := claim.posting.impact
	if rule.cost != null:
		var remainder := balance.subtract(rule.cost)
		if remainder == null:
			return &"reaction_payment"
		_edit_actor(group, claim.actor.id).resources[rule.resource] = remainder
	var action := CombatAction.new()
	# A credited burst can outlive the attacker's original life or realm visit.
	var keeps_source := claim.bloom_step >= 0 or rule.id == CombatCollisionBurst.ID
	action.source = receipt.source if keeps_source else claim.actor.id
	action.source_life = receipt.source_life if keeps_source else claim.actor.life
	action.family = rule.family
	if rule.id == &"R02.lightning":
		action.rupture_per_stack = cause.action.rupture_per_stack
	action.origin = receipt.origin.copy()
	action.origin.owner = claim.actor.owner
	action.origin.provenance = claim.actor.provenance
	action.origin.priority = rule.priority
	if claim.pull_center == null:
		action.components = [rule.component]
	else:
		action.push_center = claim.pull_center
		action.radial_distance = claim.pull_distance
		action.radial_pull = true
	action.restore_source = rule.restore_source
	action.damage_recovery = rule.damage_recovery
	action.consume_status = rule.consume_status
	var child := Impact.new()
	child.bloom_step = claim.bloom_step
	child.contact_position = claim.contact_position
	if rule.id == StarterCombatRules.GLACIAL_IMPACT:
		child.contact_position = claim.posting.glacial_position
	if rule.id == &"R02.lightning":
		child.pre_parent_bleed = claim.posting.before_bleed
		child.flashfire = cause.flashfire
		child.pre_parent_burn = claim.posting.flashfire_burned
		if cause.action.conductive_rime_damage != null:
			child.pre_parent_chill = claim.posting.rime_chilled
			child.rime_action = cause.action
	child.action = action
	child.origin = action.origin
	child.root_occurrence = cause.root_occurrence
	child.target = claim.target.id
	child.target_life = claim.target.life
	child.target_visit = claim.target.realm_visit
	child.shape = claim.shape
	child.hostile = cause.hostile
	child.parent = receipt.event
	child.reaction = rule.id
	child.arc_start = claim.arc_start
	child.arc_end = claim.arc_end
	child.ancestry = Ancestry.new()
	child.ancestry.previous = cause.ancestry
	if rule.inherit_parent_statuses and child.target == receipt.target:
		child.uses_inherited_statuses = true
		child.inherited_statuses = receipt.before_statuses.duplicate()
		child.inherited_fracture = receipt.fracture_before
		child.inherited_exposure = receipt.exposure_before
	child.ancestry.key = JSON.stringify([child.action.source, child.action.source_life, child.reaction,
		child.target, child.target_life, child.shape, child.hostile, child.root_occurrence,
		child.uses_inherited_statuses, child.inherited_statuses, child.inherited_fracture,
		child.inherited_exposure], "", true)
	group.pending.append(child)
	return &""


## Compare the next wave only after all its competing debits settle. A sibling
## can change a pool, a pose or the next wave even when this branch is free.
func _has_repeated_continuation(group: Group) -> bool:
	if group.pending.is_empty():
		return false
	var parents: Array[int] = []
	for impact: Impact in group.pending:
		parents.append(impact.parent)
	parents.sort()
	var frontier: Array[Array] = []
	for impact: Impact in group.pending:
		frontier.append([impact.ancestry.key, parents.bsearch(impact.parent)])
	var actors: Dictionary[StringName, Array] = {}
	for id: StringName in group.touched:
		if not group.original_images.has(id):
			group.original_images[id] = _life_image(_actors[id])
		var image := _life_image(group.actors[id])
		if image != group.original_images[id]:
			actors[id] = image
	var state := JSON.stringify([actors, group.displaced_poses, frontier], "", true, true)
	for impact: Impact in group.pending:
		var continuation := impact.ancestry
		continuation.wave_state = state
		var ancestor := continuation.previous
		while ancestor != null:
			if continuation.key == ancestor.key and state == ancestor.wave_state:
				return true
			ancestor = ancestor.previous
	return false


static func _life_image(actor: CombatantState) -> Array:
	var layers: Array[Array] = []
	for barrier: CombatantState.Barrier in actor.barriers:
		layers.append([barrier.id, barrier.mask, QuantityCodec.encode(barrier.pool.amount).hex_encode(),
			barrier.pool.error.snapshot().hex_encode()])
	var resources: Dictionary[StringName, String] = {}
	for id: StringName in actor.resources:
		resources[id] = QuantityCodec.encode(actor.resources[id]).hex_encode()
	return [actor.life, actor.realm, QuantityCodec.encode(actor.hp.amount).hex_encode(),
		actor.hp.error.snapshot().hex_encode(), layers, actor.statuses, resources, actor.rate_phases()]


static func _insert_claim(ordered: Array, impact: Impact) -> bool:
	# Validate every comparison on the particular finite claim. Different
	# targets neither exchange pools nor require a PR12 precedence.
	var index := ordered.size()
	for i: int in ordered.size():
		var existing: Impact = ordered[i]
		match impact.origin.claim_order(existing.origin):
			RealmCircleTime.Order.BEFORE: index = mini(index, i)
			RealmCircleTime.Order.UNRESOLVED: return false
			RealmCircleTime.Order.SAME:
				if (impact.parent < existing.parent or (impact.parent == existing.parent
						and String(impact.reaction) < String(existing.reaction))):
					index = mini(index, i)
	ordered.insert(index, impact)
	return true


func _draft_hit(impact: Impact, before: CombatantState, after: CombatantState, now: CombatInstant,
		penetrations: int, fracture: CombatFracture.Modifiers) -> Hit:
	var hit := Hit.new()
	hit.origin = impact.origin.copy()
	hit.family = impact.action.family
	hit.stage = impact.stage
	hit.source = impact.action.source
	hit.source_life = impact.action.source_life
	hit.target = impact.target
	hit.target_life = impact.target_life
	hit.shape = impact.shape
	hit.hostile = impact.hostile
	hit.parent = impact.parent
	hit.reaction = impact.reaction
	hit.environmental_source = impact.environmental_source
	hit.neutral_cause = impact.neutral_cause
	hit.contact_position = impact.contact_position
	hit.arc_start = impact.arc_start
	hit.arc_end = impact.arc_end
	if before.life != impact.target_life or before.realm_visit != impact.target_visit or not before.is_alive():
		return hit
	hit.before_statuses = impact.inherited_statuses.duplicate() if impact.uses_inherited_statuses else before.statuses.duplicate()
	if impact.uses_inherited_statuses:
		hit.fracture_before = impact.inherited_fracture
		hit.exposure_before = impact.inherited_exposure
	elif fracture != null:
		hit.fracture_before = fracture.reduction
		hit.exposure_before = fracture.exposure
	hit.accepted = not before.prevents_hit and (not impact.action.ground_only or before.ground_reachable)
	if not hit.accepted:
		return hit
	if impact.hostile and before.revival_protected_until != null:
		match now.order_against(before.revival_protected_until):
			RealmCircleTime.Order.UNRESOLVED: return null
			RealmCircleTime.Order.BEFORE:
				if not impact.environmental_source.is_empty():
					hit.accepted = false
				return hit
	var lived_before_posting := after.is_alive()
	for component: CombatAction.Component in impact.action.components:
		var uses_physical := component.kind == CombatAction.Damage.PHYSICAL
		var defense := before.physical if uses_physical else before.magical
		var mitigation := _physical_mitigation if uses_physical else _magical_mitigation
		var base := component.base
		if penetrations > 0:
			base = base.multiply(Quantity.from_count(100 + 25 * penetrations, 2))
		var reduction := defense.reduction
		if hit.fracture_before > 0:
			reduction = reduction.add(Quantity.from_count(hit.fracture_before, 4))
		var vulnerability := defense.vulnerability
		if hit.exposure_before > 0 and hit.hostile and hit.origin.provenance == CombatOrigin.Provenance.SEAT:
			vulnerability = vulnerability.multiply(Quantity.from_count(10_000 + hit.exposure_before, 4))
		var raw := QuantityFormula.damage_component(base, component.categories, defense.rating, reduction,
			component.penetration, mitigation, vulnerability, defense.immune)
		if raw != null and raw.numerator.sign_value > 0 and component.world_damage_tick >= 0:
			var factor := QuantityFormula.world_time_factor(Quantity.from_count(component.world_damage_tick),
				false, RunParty.LOGICAL_HZ)
			raw = raw.times(factor) if factor != null else null
		elif raw != null and raw.numerator.sign_value > 0 and component.collapse_damage_tier > 0:
			var factor := QuantityFormula.collapse_tier_factor(component.collapse_damage_tier, false)
			raw = raw.times(factor) if factor != null else null
		if raw == null or raw.numerator.sign_value < 0:
			return null
		var posted := _post_component(after, component.kind, raw, impact.hostile)
		if posted == null:
			return null
		hit.components.append(posted)
	hit.eliminated = lived_before_posting and not after.is_alive()
	return hit


static func _post_component(actor: CombatantState, kind: CombatAction.Damage, raw: QuantityFraction,
		hostile: bool) -> ComponentReceipt:
	var nominal := actor.post_rate(kind, raw)
	if nominal == null:
		return null
	var eligible: Array[CombatantState.Barrier] = []
	var layers: Array[QuantityLayerLedger.Pool] = []
	for barrier: CombatantState.Barrier in actor.barriers:
		if barrier.mask & kind:
			var insertion := eligible.size()
			if barrier.expires != null:
				for index: int in eligible.size():
					var previous := eligible[index].expires
					var order := barrier.expires.order_against(previous) if previous != null else RealmCircleTime.Order.BEFORE
					if order == RealmCircleTime.Order.UNRESOLVED:
						return null
					if order == RealmCircleTime.Order.BEFORE:
						insertion = index
						break
			eligible.insert(insertion, barrier)
			layers.insert(insertion, barrier.pool)
	var draft := QuantityLayerLedger.draft(raw, nominal, layers, actor.hp, hostile)
	if draft == null:
		return null
	var posted := ComponentReceipt.new()
	posted.kind = kind
	posted.incoming = draft.incoming
	posted.adjustment = draft.adjustment
	posted.hp_removed = draft.hp.spent
	posted.hostile_hp_removed = draft.eligible_hostile_hp
	posted.overkill = draft.overkill
	actor.hp = draft.hp.after
	var lost_mask := 0
	for index: int in eligible.size():
		var barrier := eligible[index]
		var debit := draft.layers[index]
		var receipt := LayerReceipt.new()
		receipt.id = barrier.id
		receipt.generation = barrier.generation
		receipt.absorbed = debit.spent
		receipt.hostile_depletion = debit.hostile_depletion
		posted.barriers.append(receipt)
		barrier.pool = debit.after
		if barrier.pool.amount.sign_value == 0:
			lost_mask |= barrier.mask
			actor.barriers.erase(barrier)
	if not actor.is_alive():
		lost_mask = CombatAction.Damage.PHYSICAL | CombatAction.Damage.MAGICAL
	if lost_mask != 0:
		actor.end_rates(lost_mask)
	return posted


func _interrupt(cause: StringName) -> WaveResult:
	_fault = cause
	if _group != null:
		_fault_wave = _group.receipt.waves
		_group = null
	return _result(Result.INTERRUPTED)


func _result(kind: Result) -> WaveResult:
	var outcome := WaveResult.new()
	outcome.result = kind
	outcome.fault = _fault
	outcome.fault_wave = _fault_wave
	return outcome
