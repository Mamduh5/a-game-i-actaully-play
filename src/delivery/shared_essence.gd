class_name SharedEssence
extends RefCounted
## Personal H06 stock. Independent expiries are in chronological order.

const HERO := &"H06"
const CAPACITY := 5
const BONUS_PER_STACK := 500
const LIFETIME := 180

var _owner: StringName
var _weapon: StringName
var _life: int
var _expiries: Array[int] = []
var _last_group: CombatInstant


func _init(owner: StringName, weapon: StringName) -> void:
	_owner = owner
	_weapon = weapon


func observe(group: CombatKernel.WaveResult) -> void:
	if (group == null or group.result != CombatKernel.Result.CLOSED or group.due == null
			or (_last_group != null and _last_group.order_against(group.due) != RealmCircleTime.Order.BEFORE)):
		return
	_last_group = group.due
	for hit: CombatKernel.Hit in group.hits:
		if (hit.source != _owner or hit.family != _weapon or hit.parent != 0 or hit.origin == null
				or hit.origin.provenance != CombatOrigin.Provenance.SEAT or hit.origin.owner != _owner
				or hit.origin.source_slot != 0 or hit.source_life < 1 or hit.source_life < _life
				or not hit.dealt_hostile_damage()):
			continue
		if hit.source_life != _life:
			_life = hit.source_life
			_expiries.clear()
		while not _expiries.is_empty() and (_expiries[0] < group.due.tick or _expiries.size() >= CAPACITY):
			_expiries.pop_front()
		_expiries.append(group.due.tick + mini(LIFETIME, RunAuthority.MAX_TICK - group.due.tick))


## Sample for the current life at its next automatic attack step.
func bonus_at(tick: int, life: int) -> int:
	if life != _life:
		return 0
	var stacks := 0
	for expiry: int in _expiries:
		if tick <= expiry:
			stacks += 1
	return stacks * BONUS_PER_STACK
