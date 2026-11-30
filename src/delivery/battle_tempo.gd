class_name BattleTempo
extends RefCounted
## One personal pool. A closed encounter step can earn one beat; an attack
## clock only receives credit while it is recovering from a paid activation.

const ID := &"P05"
const MAX_STACKS := 4
const DURATION := 90
const AUTOMATIC_COOLDOWNS := [&"main_weapon", &"P02", &"P04"]

var _life: int
var _last_hit := -1
var _stacks: int


## Remainder from rounding the prepared period up to a whole step. Keep it
## when adding a second rate category contribution to a clock in progress.
static func rounding_credit(period: int, prepared_bonus: int) -> int:
	var rate := RunPreparation.BASIS_POINTS + prepared_bonus
	return ((period % rate) * prepared_bonus) % rate


func observe(hit: CombatKernel.Hit, owner: StringName, weapon: StringName, life: int, tick: int) -> void:
	if (hit == null or hit.origin == null or hit.source != owner or hit.origin.owner != owner
			or hit.origin.provenance != CombatOrigin.Provenance.SEAT or hit.source_life != life
			or hit.parent != 0 or not hit.dealt_hostile_damage()
			or (hit.family == weapon and hit.origin.source_slot != 0)
			or (hit.family != weapon and hit.family not in [StarterWeapon.WHIP_RETRACTION, &"P01", &"P02", &"P03", &"P04"])):
		return
	if life != _life or tick - _last_hit > DURATION:
		_stacks = 0
	elif tick <= _last_hit:
		return
	_life = life
	_last_hit = tick
	_stacks = mini(_stacks + 1, MAX_STACKS)


func bonus(tick: int, life: int, rank: int) -> int:
	if rank < 1 or life != _life or tick <= _last_hit or tick - _last_hit > DURATION:
		return 0
	return _stacks * (500 if rank == 1 else 750)
