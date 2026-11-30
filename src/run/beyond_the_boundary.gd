class_name BeyondTheBoundary
extends RefCounted
## Sword cleaves and Staff sigils settle their entire area at one combat instant.
## Discard this accumulator when that instant closes.

const DISCOVERY := &"P15"
const DISTINCT_ENEMIES := 3

var _targets_by_attack: Dictionary[String, Dictionary] = {}


func observe(hit: CombatKernel.Hit, due: CombatInstant) -> Dictionary:
	if hit.family not in [&"W01", &"W03"] or hit.parent != 0 or hit.stage != CombatAction.Stage.PRIMARY:
		return {}
	var origin := hit.origin
	if (origin == null or not origin.valid_for(due) or origin.provenance != CombatOrigin.Provenance.SEAT
			or origin.source_slot != 0 or origin.owner != hit.source or hit.source_life <= 0
			or hit.target_life <= 0 or hit.target.is_empty() or not hit.dealt_hostile_damage()):
		return {}
	# Each target receives its own delivery part of the same area activation.
	var key := "%s/%d/%s/%d" % [origin.activation_stream_key(), origin.activation, hit.family, hit.source_life]
	var targets: Dictionary = _targets_by_attack.get_or_add(key, {})
	if targets.has(hit.target) or targets.size() >= DISTINCT_ENEMIES:
		return {}
	targets[hit.target] = hit.target_life
	if targets.size() < DISTINCT_ENEMIES:
		return {}
	return {"discovery": DISCOVERY, "owner": hit.source, "source": hit.family,
		"source_life": hit.source_life, "source_slot": origin.source_slot, "activation": origin.activation,
		"at": due.tick, "targets": targets.duplicate()}
