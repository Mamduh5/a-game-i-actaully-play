extends "res://dev/fixtures/c08_spinning_blade_echo_probe.gd"
## Observe the original orbit's Lightning child on both authenticated recipients.

const SECONDARY := &"arc-target"
const ARC := &"R02.lightning"

var _arcs: Array[int] = []


func _case_title() -> String:
	return "Spinning Blade Lightning / %s caster" % _caster


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster:
		runes[0] = &"R02"
	return runes


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	return super._place_targets(enemy) and _encounter.place_enemy(SECONDARY, enemy, RealmSweep.Point.new(152, 128))


func _collect_combat() -> bool:
	if not super._collect_combat():
		return false
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if hit.get("damage", false) and hit.family == ARC:
			if hit.owner != _caster or hit.target != SECONDARY:
				print("C08_UNEXPECTED_ARC ", JSON.stringify(hit))
				return false
			_arcs.append(hit.at)
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	if not super._observe(view, tick):
		return false
	var arcs: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == ARC:
			arcs.append([cue.impact, cue.position.x, cue.position.y, cue.heading.x, cue.heading.y, cue.reach])
	_observations.back().append(arcs)
	return true


func _host_verdict() -> bool:
	return super._host_verdict() and _arcs == [1, LAUNCH]


func _print_receipt(passed: bool) -> void:
	print("C08_BLADE_LIGHTNING_PEER ", JSON.stringify({"passed": passed, "arm": _arm, "caster": _caster,
		"role": _role, "sweeps": _sweeps, "arcs": _arcs, "acks": _acks, "observations": _observations}))
