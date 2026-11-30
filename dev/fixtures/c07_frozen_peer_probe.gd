extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Keep the exact fractional HP values in the recipient receipt.

const RESISTANCE := {"paired": 0, "half": 5000, "immune": 10000, "bleed": 0}
var _arm: String


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_FROZEN_ARM")
	_caster = StringName(OS.get_environment("AGIP_FROZEN_CASTER"))
	_capture = OS.get_environment("AGIP_FROZEN_CAPTURE")
	_capture_name = "frozen"
	_capture_ticks = [121, 181]
	_sample_ticks = [0, 1, 61, 120, 121, 122, 180, 181, 182, LAST_TICK]
	_bleed = true
	_target_slow_resistance = RESISTANCE.get(_arm, 0)
	return RESISTANCE.has(_arm) and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Frozen Wounds · %s · %s caster" % [_arm, _caster]


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes := super._runes_for(seat)
	if seat == _caster and _arm != "bleed":
		runes[1] = &"R05"
	return runes


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == TARGET:
			var hundredths: Variant = fighter.hp.native_at_scale(2)
			if not hundredths is int:
				return false
			_observations.append([tick, hundredths, fighter.chilled])
			return true
	return false


func _print_receipt(passed: bool) -> void:
	print("C07_FROZEN_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"strikes": _strikes, "bleeds": _pulses, "bleed_stacks": _bleed_stacks,
		"acks": _acks, "observations": _observations}))
