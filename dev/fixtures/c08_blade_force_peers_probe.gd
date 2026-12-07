extends "res://dev/fixtures/c08_spinning_blade_echo_probe.gd"
## Compare actual Blade displacement and the unmodified Echo on both peers.

var _pushed: Array[int] = []


func _case_title() -> String:
	return "Spinning Blade Force / %s caster" % _caster


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster:
		runes[0] = &"R03"
	return runes


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.displacement_resistance = 1.0 if _arm == "screen" else 0.0
	return super._place_targets(enemy)


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion and _encounter.next_tick() in [LAUNCH, 21]:
		# Restore the same real sweep geometry after the opening Sword and before the delayed copy.
		if not _encounter._geometry.commit_circle_pose(TARGET, 0, RealmSweep.Point.new(104, 128)):
			_finish(false)
			return
	super._physics_process(delta)


func _collect_combat() -> bool:
	if not super._collect_combat():
		return false
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if hit.get("damage", false) and hit.family == BLADE and hit.pushed:
			_pushed.append(hit.at)
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	if not super._observe(view, tick):
		return false
	var pose: Array[float] = []
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == TARGET:
			pose.assign([snappedf(fighter.at.x, 0.001), snappedf(fighter.at.y, 0.001)])
			break
	_observations.back().append(pose)
	return true


func _host_verdict() -> bool:
	return super._host_verdict() and _pushed == ([LAUNCH] if _arm == "clear" else [])


func _print_receipt(passed: bool) -> void:
	print("C08_BLADE_FORCE_PEER ", JSON.stringify({"passed": passed, "arm": _arm, "caster": _caster,
		"role": _role, "sweeps": _sweeps, "pushed": _pushed, "acks": _acks, "observations": _observations}))
