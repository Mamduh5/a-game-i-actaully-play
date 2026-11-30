class_name RelentlessRhythm
extends RefCounted
## One personal W06 eligibility fact. The earliest eligible activation bounds
## both the commitments and the successful contacts in the rolling window.

const REQUIRED := 4
const WINDOW_TICKS := 90
const POWER_FAMILIES := [SpinningBlade.ID, SketchFamiliar.FAMILY, RunicMines.FAMILY, SpectralLance.FAMILY, ArcaneTether.FAMILY]

var _owner: StringName
var _weapon: StringName
var _life: int
var _qualified := false
var _attacks: Array[Dictionary] = []


func _init(owner: StringName, weapon: StringName) -> void:
	_owner = owner
	_weapon = weapon


## Called on chronologically closed combat groups, for confirmed encounter enemies.
func observe(hit: CombatKernel.Hit, due: CombatInstant) -> Dictionary:
	if (_qualified or hit == null or hit.origin == null or not hit.accepted or not hit.hostile
			or hit.parent != 0 or hit.source != _owner or hit.source_life < 1
			or hit.target.is_empty() or hit.target_life < 1
			or hit.origin.owner != _owner or hit.origin.provenance != CombatOrigin.Provenance.SEAT
			or (hit.family == _weapon and hit.origin.source_slot != 0)
			or (hit.family == SpinningBlade.ID and hit.origin.source_slot != SpinningBlade.SLOT)
			or (hit.family != _weapon and hit.family not in POWER_FAMILIES) or not hit.dealt_hostile_damage()
			or hit.source_life < _life or not hit.origin.valid_for(due)):
		return {}
	if hit.source_life != _life:
		_attacks.clear()
		_life = hit.source_life
	var start := hit.origin.committed_at.tick
	if not _within_window(start, due):
		return {}
	for i: int in range(_attacks.size() - 1, -1, -1):
		var attack := _attacks[i]
		if not _within_window(attack.committed, due):
			_attacks.remove_at(i)
		elif attack.family == hit.family and attack.activation == hit.origin.activation:
			return {}
	# Simultaneously placed sibling mines and multi-part weapon deliveries
	# share the family's activation number even when their slots differ.
	_attacks.append({"family": hit.family, "activation": hit.origin.activation, "committed": start,
		"contact_tick": due.tick, "slot": hit.origin.source_slot, "target": hit.target, "target_life": hit.target_life})
	if _attacks.size() < REQUIRED:
		return {}
	_qualified = true
	return {"discovery": &"W06", "owner": _owner, "source_life": _life, "attacks": _attacks.duplicate(true)}


static func _within_window(start: int, due: CombatInstant) -> bool:
	var elapsed := due.tick - start
	if elapsed != WINDOW_TICKS:
		return elapsed >= 0 and elapsed < WINDOW_TICKS
	return due.order_against(CombatInstant.at_tick(due.tick)) == RealmCircleTime.Order.SAME
