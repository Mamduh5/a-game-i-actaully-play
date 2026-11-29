class_name CombatFracture
extends RefCounted
## Owned stocks on one target life. The shared cap only limits mitigation.

const ID := &"P08"
const MAX_STACKS := 3
const SHARED_CAP := 3000
const DURATION := 180
const PRIMARY_FAMILIES: Array[StringName] = [
	&"W01", &"W02", &"W03", &"W04", &"W05", &"W06", &"W07", &"W08", &"W09",
	&"P01", &"P02", &"P03", &"P04", &"P14",
]

class Stock:
	var stacks: int
	var per_stack: int
	var expires: CombatInstant

var _owned: Dictionary[StringName, Stock] = {}


func copy() -> CombatFracture:
	var result := CombatFracture.new()
	# A refresh replaces the owner's immutable stock.
	result._owned = _owned.duplicate()
	return result


func apply(owner: StringName, rank: int, now: CombatInstant) -> bool:
	if owner.is_empty() or rank < 1 or now == null:
		return false
	var stacks := stacks_at(owner, now)
	var expiry := now.after_ticks(mini(DURATION, RunAuthority.MAX_TICK - now.tick))
	if stacks < 0 or expiry == null:
		return false
	var stock := Stock.new()
	stock.stacks = mini(stacks + 1, MAX_STACKS)
	stock.per_stack = 500 if rank == 1 else 750
	stock.expires = expiry
	_owned[owner] = stock
	return true


func stacks_at(owner: StringName, now: CombatInstant) -> int:
	var stock: Stock = _owned.get(owner)
	if stock == null:
		return 0
	match now.order_against(stock.expires):
		RealmCircleTime.Order.UNRESOLVED: return -1
		RealmCircleTime.Order.AFTER: return 0
		_: return stock.stacks


func reduction_at(now: CombatInstant) -> int:
	var reduction := 0
	for owner: StringName in _owned:
		var stacks := stacks_at(owner, now)
		if stacks < 0:
			return -1
		reduction += stacks * _owned[owner].per_stack
	return mini(reduction, SHARED_CAP)
