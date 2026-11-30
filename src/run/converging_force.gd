class_name ConvergingForce
extends RefCounted
## Personal W08 ability-path eligibility. A paid Singularity pulls immediately;
## the delayed reversal is a separate delivery in the outward direction.

const DISCOVERY := &"W08"

var _owner: StringName
var _qualified := false
var _activation := -1
var _life: int
var _center: Array[float] = []
var _first: Array = []


func _init(owner: StringName) -> void:
	_owner = owner


func observe(hit: CombatKernel.Hit, tick: int) -> Dictionary:
	if (_qualified or hit == null or not hit.accepted or not hit.hostile or hit.parent != 0
			or hit.family != StarterCombatRules.SINGULARITY or hit.source != _owner or hit.origin == null
			or hit.origin.owner != _owner or hit.origin.provenance != CombatOrigin.Provenance.SEAT
			or hit.origin.source_slot != StarterCombat.GRAVITY_PULL_SLOT or hit.origin.committed_at == null
			or hit.origin.committed_at.tick != tick or hit.origin.activation != tick or tick < _activation
			or hit.source_life <= 0 or hit.target.is_empty() or hit.target_life <= 0
			or hit.inward_center == null or hit.displacement == null):
		return {}
	var moved := hit.displacement
	var at := hit.inward_center
	if ((moved.start.x == moved.finish.x and moved.start.y == moved.finish.y)
			or moved.finish.x < minf(moved.start.x, at.x) or moved.finish.x > maxf(moved.start.x, at.x)
			or moved.finish.y < minf(moved.start.y, at.y) or moved.finish.y > maxf(moved.start.y, at.y)):
		return {}
	var center: Array[float] = [hit.inward_center.x, hit.inward_center.y]
	var body := [hit.target, hit.target_life, moved.start.x, moved.start.y, moved.finish.x, moved.finish.y]
	if tick > _activation:
		_activation = tick
		_life = hit.source_life
		_center = center
		_first = body
		return {}
	if hit.source_life != _life or _center != center or _first[0] == hit.target:
		return {}
	_qualified = true
	return {"discovery": DISCOVERY, "owner": _owner, "source": hit.family, "source_life": _life,
		"source_slot": hit.origin.source_slot, "activation": _activation, "center": center,
		"first": _first.duplicate(), "second": body}
