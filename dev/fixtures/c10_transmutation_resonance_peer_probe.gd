extends "res://dev/fixtures/c05_transmutation_peer_probe.gd"
## The ordinary last Transmutation pulse and its later expiry wave are separate.

const EXPIRY := 212
const AFTER := 224
const LAST := 230
const FIELD_PULSES := [32, 62, 92, 122, 152, 182, EXPIRY]


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_TRANSMUTATION_CASE")
	_caster = StringName(OS.get_environment("AGIP_TRANSMUTATION_CASTER"))
	_capture = OS.get_environment("AGIP_TRANSMUTATION_CAPTURE")
	_capture_name = "transmutation-resonance"
	_capture_ticks = [207, EXPIRY, AFTER]
	_sample_ticks = [0, 1, 2, 32, 60, 61, 62, 92, 122, 152, 182, 207, EXPIRY - 1, EXPIRY, EXPIRY + 1, AFTER, LAST]
	_motion_tick = 3
	_rank = 5 if _arm == "fifth" else 4
	return _arm in ["fifth", "fourth", "late"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Transmutation / Lingering Essence %s / %s caster" % [_arm, _caster]


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion:
		var tick := _encounter.next_tick()
		if tick == 3 and _arm == "late":
			_rank = 5
			if not _select_rank(_encounter._seats[_caster].powers):
				_finish(false)
				return
		if tick in [61, 62]:
			# Bring the existing body within reach for one paid sword refresh.
			var x := 83.0 if tick == 61 else 120.0
			if not _encounter._geometry.commit_circle_pose(DONOR, 0, RealmSweep.Point.new(x, 128)):
				_finish(false)
				return
	super._physics_process(delta)


func _collect_combat() -> bool:
	if not super._collect_combat():
		return false
	for hit: Dictionary in _encounter.closed_result().outcomes:
		if hit.get("damage", false) and hit.get("family") == CombatBurn.FINAL_RESONANCE:
			_resonances.append(hit.at)
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var field_ends := -1
	var resonance := -1
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == CombatTransmutation.ID:
			field_ends = cue.ends
		elif cue.id == CombatBurn.FINAL_RESONANCE:
			if resonance >= 0 or cue.position.x != 120.0 or cue.position.y != 128.0 or cue.ends != EXPIRY + 10:
				return false
			resonance = cue.impact
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == DONOR:
			var hp: Variant = fighter.hp.native_at_scale(12)
			if not hp is int:
				return false
			_observations.append([tick, hp, fighter.chilled, field_ends, resonance])
			return true
	return false


func _host_verdict() -> bool:
	return (_encounter.next_tick() == LAST + 1 and _casts == [2] and _strikes == [1, 61]
		and _pulses == FIELD_PULSES and _resonances == ([EXPIRY] if _arm == "fifth" else [])
		and _observations.size() == _sample_ticks.size())


func _print_receipt(passed: bool) -> void:
	print("C10_TRANSMUTATION_RESONANCE ", JSON.stringify({"passed": passed, "role": _role, "caster": _caster,
		"arm": _arm, "casts": _casts, "strikes": _strikes, "pulses": _pulses, "burns": _burns,
		"resonances": _resonances, "observations": _observations, "acks": _acks}))
