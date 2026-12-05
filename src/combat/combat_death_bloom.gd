class_name CombatDeathBloom
extends RefCounted
## One seat's Death Bloom tuning and last active rank.

const ID := &"P09"
const CONVERGENCE := &"P09.convergence"
const RADIUS := 40.0
const MAX_CASCADE_STEP := 3
const MAX_RADIUS_STEP := 4
const RADIUS_STEP_THREE := 4.0
const RADIUS_STEP_FOUR := 6.0
const DAMAGE_FIRST := 12
const DAMAGE_SECOND := 16
const STEP_PERCENT := 25
const CONVERGENCE_PERCENT := 50

var actor: StringName
var hostiles: int
var _rewards: RunRewardQueue
var _first: Quantity
var _second: Quantity
var _active_rank: int
var _active_spatial_rank: int


static func create(owner_actor: StringName, rewards: RunRewardQueue, hostile_mask: int) -> CombatDeathBloom:
	var rule := CombatDeathBloom.new()
	rule.actor = owner_actor
	rule.hostiles = hostile_mask
	rule._rewards = rewards
	rule._first = rewards.prepared_base_damage(DAMAGE_FIRST)
	rule._second = rewards.prepared_base_damage(DAMAGE_SECOND)
	return rule if rule._first != null and rule._second != null else null


func sample_rank(living: bool) -> int:
	return _rewards.rank(ID) if living else _active_rank


func sample_spatial_rank(living: bool) -> int:
	return _rewards.rank(StarterCombatRules.SPATIAL_REACH) if living else _active_spatial_rank


func record_closed_rank(rank: int, spatial_rank: int) -> void:
	_active_rank = rank
	_active_spatial_rank = spatial_rank


func damage_at(rank: int, step: int) -> Quantity:
	var base := _first if rank == 1 else _second
	return base.multiply(Quantity.from_count(100 + STEP_PERCENT * mini(step, MAX_CASCADE_STEP), 2))


func convergence_damage() -> Quantity:
	return _second.multiply(Quantity.from_count(CONVERGENCE_PERCENT, 2))


static func radius_at(rank: int, step: int) -> float:
	if rank < 3:
		return RADIUS
	var increment := RADIUS_STEP_FOUR if rank >= 4 else RADIUS_STEP_THREE
	return RADIUS + increment * mini(step, MAX_RADIUS_STEP)
