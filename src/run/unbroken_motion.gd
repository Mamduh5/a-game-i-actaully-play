class_name UnbrokenMotion
extends RefCounted
## One personal P17 fact from closed weapon contacts and held-strike evasions.

const ID := &"P17"
const WINDOW := 180
const TRAVEL := 48 * WorldActivity.GROUND_DISTANCE_SCALE
const REQUIRED := 2

var _owner: StringName
var _weapon: StringName
var _strikes: Array[Dictionary] = []
var _evasions: Array[WorldEnemy.GroundEvasion] = []
var _qualified := false


func _init(owner: StringName, weapon: StringName) -> void:
	_owner = owner
	_weapon = weapon


func observe_hit(hit: CombatKernel.Hit, due: CombatInstant) -> void:
	if (_qualified or hit.origin == null or hit.family != _weapon or hit.source != _owner or hit.parent != 0
			or hit.stage != CombatAction.Stage.PRIMARY or hit.origin.provenance != CombatOrigin.Provenance.SEAT
			or hit.origin.owner != _owner or hit.origin.source_slot != 0 or hit.source_life <= 0
			or not hit.origin.valid_for(due) or not hit.dealt_hostile_damage()):
		return
	for strike: Dictionary in _strikes:
		if strike.life == hit.source_life and strike.activation == hit.origin.activation:
			return
	_strikes.append({"activation": hit.origin.activation, "life": hit.source_life,
		"committed": hit.origin.committed_at.tick, "contact": due.tick, "target": hit.target})


func observe_evasion(evasion: WorldEnemy.GroundEvasion) -> void:
	if (_qualified or evasion.seat != _owner or evasion.after <= evasion.before
			or evasion.committed >= evasion.released):
		return
	for previous: WorldEnemy.GroundEvasion in _evasions:
		if (previous.attacker == evasion.attacker and previous.attacker_life == evasion.attacker_life
				and previous.activation == evasion.activation):
			return
	_evasions.append(evasion)


func claim(tick: int, life: int) -> Dictionary:
	if _qualified or life <= 0:
		return {}
	var earliest := tick - WINDOW
	for index: int in range(_strikes.size() - 1, -1, -1):
		if _strikes[index].life != life or _strikes[index].committed < earliest:
			_strikes.remove_at(index)
	for index: int in range(_evasions.size() - 1, -1, -1):
		if _evasions[index].life != life or _evasions[index].committed < earliest:
			_evasions.remove_at(index)
	if _strikes.size() < REQUIRED or _evasions.size() < REQUIRED:
		return {}
	var spans := _evasions.duplicate()
	spans.sort_custom(func(left: WorldEnemy.GroundEvasion, right: WorldEnemy.GroundEvasion) -> bool:
		return left.before < right.before)
	var distance := 0
	var covered_through := 0
	for evasion: WorldEnemy.GroundEvasion in spans:
		distance += maxi(0, evasion.after - maxi(covered_through, evasion.before))
		covered_through = maxi(covered_through, evasion.after)
	if distance < TRAVEL:
		return {}
	var records: Array[Dictionary] = []
	for evasion: WorldEnemy.GroundEvasion in _evasions:
		records.append({"attacker": evasion.attacker, "attacker_life": evasion.attacker_life,
			"activation": evasion.activation, "committed": evasion.committed, "released": evasion.released,
			"distance": evasion.after - evasion.before})
	_qualified = true
	return {"discovery": ID, "owner": _owner, "life": life, "verified_at": tick, "distance": distance,
		"strikes": _strikes.duplicate(true), "evasions": records}
