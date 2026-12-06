extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Authenticated witness for natural expiry of the original weapon Burn.

const FINAL_TICK := 332
const EXPIRY_TICK := 316
const SAMPLE_TICKS := [0, 1, 61, 121, 181, 182, 241, 301, 311, EXPIRY_TICK, 321, 327, FINAL_TICK]

var _final_hits: Array[int] = []


func _configure_case() -> bool:
	var rank := OS.get_environment("AGIP_LINGERING_RANK")
	_rank = rank.to_int()
	_caster = StringName(OS.get_environment("AGIP_LINGERING_CASTER"))
	_capture = OS.get_environment("AGIP_LINGERING_CAPTURE")
	_sample_ticks = SAMPLE_TICKS
	_capture_ticks = [311, EXPIRY_TICK, 327]
	_capture_name = "weapon-burn-finale"
	return rank in ["0", "4", "5"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Weapon Burn, Lingering Essence rank %d (%s caster)" % [_rank, _caster]


func _runes_for(seat: StringName) -> Array[StringName]:
	return [&"R04" if seat == _caster else &"", &""]


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster or hit.target != TARGET or hit.eliminated:
			return false
		match hit.family:
			&"W01": _strikes.append(hit.at)
			CombatBurn.FAMILY: _pulses.append(hit.at)
			CombatBurn.FINAL_RESONANCE: _final_hits.append(hit.at)
			_: return false
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var burn_cue := -1
	var final_cue := -1
	for cue: StarterCombat.Cue in view.cues:
		if cue.id not in [CombatBurn.FAMILY, CombatBurn.FINAL_RESONANCE]:
			continue
		if (cue.position.x != 120.0 or cue.position.y != 128.0 or cue.reach != 8.0
				or cue.ends != cue.impact + 10):
			return false
		if cue.id == CombatBurn.FAMILY and burn_cue == -1:
			burn_cue = cue.impact
		elif cue.id == CombatBurn.FINAL_RESONANCE and final_cue == -1:
			final_cue = cue.impact
		else:
			return false
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == TARGET:
			_observations.append([tick, fighter.hp.native_at_scale(6), burn_cue, final_cue])
			return not fighter.chilled
	return false


func _expected_pulses() -> Array[int]:
	return [61, 121, 181] if _rank == 0 else [61, 121, 181, 241, 301]


func _host_verdict() -> bool:
	var mover := _encounter.movement_state(_caster, _baseline, FINAL_TICK + 1)
	return (_encounter.next_tick() == FINAL_TICK + 1 and _strikes == [1] and _pulses == _expected_pulses()
		and _final_hits == ([EXPIRY_TICK] if _rank == 5 else []) and _observations.size() == SAMPLE_TICKS.size()
		and mover.position.y == 215.0 and mover.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	var result := {"role": _role, "rank": _rank, "caster": _caster, "passed": passed,
		"strikes": _strikes, "acks": _acks, "burns": _pulses, "final_hits": _final_hits,
		"observations": _observations}
	print("C10_WEAPON_BURN_FINALE_PEER ", JSON.stringify(result))
