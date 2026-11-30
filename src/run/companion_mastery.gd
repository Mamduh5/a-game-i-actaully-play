class_name CompanionMastery
extends RefCounted
## One H06 eligibility fact per personal run. A paid Familiar volley can
## contribute one previously uncounted opponent.

const DISCOVERY := &"H06"
const REQUIRED := 3

var _owner: StringName
var _finishers: Array[Dictionary] = []


func _init(owner: StringName) -> void:
	_owner = owner


## The encounter calls this for closed hits against actual hostile creatures.
func observe(hit: CombatKernel.Hit, due: CombatInstant) -> Dictionary:
	if (_finishers.size() >= REQUIRED or hit == null or not hit.eliminated
			or hit.family != SketchFamiliar.FAMILY or hit.stage != CombatAction.Stage.PRIMARY or hit.parent != 0
			or hit.source != _owner or hit.source_life <= 0 or hit.target.is_empty() or hit.target_life <= 0
			or hit.origin == null or hit.origin.provenance != CombatOrigin.Provenance.SEAT
			or hit.origin.owner != _owner or hit.origin.source_slot != SketchFamiliar.SLOT
			or not hit.origin.valid_for(due) or not hit.dealt_hostile_damage()):
		return {}
	var origin := hit.origin
	for prior: Dictionary in _finishers:
		if prior.target == hit.target or prior.activation == origin.activation:
			return {}
	_finishers.append({"target": hit.target, "target_life": hit.target_life, "source_life": hit.source_life,
		"activation": origin.activation, "committed": origin.committed_at.tick, "contact_tick": due.tick})
	if _finishers.size() < REQUIRED:
		return {}
	return {"discovery": DISCOVERY, "owner": _owner, "source": SketchFamiliar.FAMILY,
		"source_slot": SketchFamiliar.SLOT, "finishers": _finishers.duplicate(true)}
