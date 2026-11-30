class_name GeometryOfImpact
extends RefCounted
## Personal P13 evidence from two paid starter-weapon impacts. Consume only
## contacts with positive normal travel on an actually displaced hostile.

const DISCOVERY := &"P13"
const WEAPONS := [&"W01", &"W02", &"W03"]
const MINIMUM_APPROACH := CombatCreatureContact.MIN_NORMAL_APPROACH

var _owner: StringName
var _weapon: StringName
var _first: Dictionary = {}
var _qualified: bool


func _init(owner: StringName, weapon: StringName) -> void:
	_owner = owner
	_weapon = weapon


static func is_starter_contact(hit: CombatKernel.Hit) -> bool:
	return (hit != null and hit.accepted and hit.hostile and hit.parent == 0
		and hit.stage == CombatAction.Stage.PRIMARY and hit.family in WEAPONS
		and hit.origin != null and hit.origin.provenance == CombatOrigin.Provenance.SEAT
		and hit.origin.owner == hit.source and hit.origin.source_slot == 0)


func observe(hit: CombatKernel.Hit, due: CombatInstant) -> Dictionary:
	if (_qualified or not is_starter_contact(hit) or hit.source != _owner or hit.family != _weapon
			or hit.source_life <= 0 or hit.target.is_empty() or hit.target_life <= 0
			or not hit.origin.valid_for(due) or (_first.size() > 0 and (
				hit.target == _first.target or hit.origin.activation == _first.activation))):
		return {}
	var motion := hit.displacement
	if motion == null or (motion.start.x == motion.finish.x and motion.start.y == motion.finish.y):
		return {}
	for stop: RealmGeometry.Contact in motion.stopped_by:
		if stop.proof == null or stop.proof.outcome != RealmCircleTime.Result.HIT:
			continue
		var approach := stop.normal_approach * stop.proof.earliest
		if not is_finite(approach) or approach < MINIMUM_APPROACH:
			continue
		var fact := {"target": hit.target, "target_life": hit.target_life, "source_life": hit.source_life,
			"activation": hit.origin.activation, "at": due.tick, "solid": stop.entity, "shape": stop.shape,
			"approach": approach}
		if _first.is_empty():
			_first = fact
			return {}
		_qualified = true
		return {"discovery": DISCOVERY, "owner": _owner, "source": _weapon, "source_slot": 0,
			"first": _first.duplicate(), "second": fact}
	return {}
