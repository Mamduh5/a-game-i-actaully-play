class_name PiercingMastery
extends RefCounted
## One Piercing Mastery eligibility fact per seat in the starter encounter.
## The career award owner separately commits it before exposing discovery.

const DISCOVERY := &"W04"

var _owner: StringName
var _activation: int
var _slot: int
var _source_life: int
var _first_target: StringName
var _first_life: int
var _first_tick: int
var _qualified := false


func _init(owner: StringName) -> void:
	_owner = owner


## Spectral Lance allows one existing base flight at a time. Preserve the
## first reached creature while qualifying contacts settle on later ticks.
func observe(hit: CombatKernel.Hit, tick: int) -> Dictionary:
	if (_qualified or hit == null or not hit.accepted or not hit.hostile or hit.parent != 0
			or hit.family != SpectralLance.FAMILY or hit.source != _owner or hit.origin == null
			or hit.origin.provenance != CombatOrigin.Provenance.SEAT or hit.origin.owner != _owner
			or hit.origin.activation <= 0 or hit.origin.activation < _activation
			or hit.origin.committed_at == null or tick < hit.origin.committed_at.tick or tick < _first_tick
			or hit.source_life <= 0 or hit.target.is_empty() or hit.target_life <= 0):
		return {}
	var origin := hit.origin
	if origin.activation > _activation:
		_activation = origin.activation
		_slot = origin.source_slot
		_source_life = hit.source_life
		_first_target = hit.target
		_first_life = hit.target_life
		_first_tick = tick
		return {}
	if origin.source_slot != _slot or hit.source_life != _source_life or hit.target == _first_target:
		return {}
	_qualified = true
	return {"discovery": DISCOVERY, "owner": _owner, "source": SpectralLance.FAMILY,
		"activation": _activation, "source_slot": _slot, "source_life": _source_life,
		"first": [_first_target, _first_life, _first_tick], "second": [hit.target, hit.target_life, tick]}
