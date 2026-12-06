extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Compare the same paid Wake at Lingering Essence ranks four and five.

const WAKE := &"RP02.blood_wake"
const EXPIRY := 139
const END_TICK := 150

var _final: Array[int] = []


func _configure_case() -> bool:
	var rank := OS.get_environment("AGIP_WAKE_RANK")
	_rank = rank.to_int()
	_caster = StringName(OS.get_environment("AGIP_WAKE_CASTER"))
	_capture = OS.get_environment("AGIP_WAKE_CAPTURE")
	_motion_tick = 62
	_capture_name = "blood-wake"
	_capture_ticks = [136, EXPIRY]
	_sample_ticks = [0, 1, 61, 62, 76, 91, 106, 121, 136, 138, EXPIRY, 140, END_TICK]
	return rank in ["0", "4", "5"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Blood Wake / Lingering Essence %d / %s caster" % [_rank, _caster]


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster:
		runes.assign([&"R01", &"R03"])
	return runes


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 28, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(400)
	enemy.radius = 6
	return _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(94, 128))


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster or hit.target != TARGET or hit.eliminated:
			return false
		match hit.family:
			&"W01": _strikes.append(hit.at)
			WAKE: _pulses.append(hit.at)
			CombatBurn.FINAL_RESONANCE: _final.append(hit.at)
			&"R01.bleed": pass
			_: return false
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var wake: Array[Array] = []
	var final: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		match cue.id:
			WAKE: wake.append([cue.position.x, cue.position.y, cue.reach, cue.radius, cue.impact, cue.ends])
			CombatBurn.FINAL_RESONANCE: final.append([cue.position.x, cue.position.y, cue.impact, cue.ends])
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == TARGET:
			var hp := Quantity.round_ratio(fighter.hp, Quantity.from_count(1), 2)
			_observations.append([tick, hp.native_at_scale(2), wake, final])
			return true
	return false


func _host_verdict() -> bool:
	return (_encounter.next_tick() == END_TICK + 1 and _observations.size() == _sample_ticks.size()
		and _strikes == [1, 61] and _pulses == ([76, 91, 106] if _rank == 0 else [76, 91, 106, 121, 136])
		and _final == ([EXPIRY] if _rank == 5 else []))


func _print_receipt(passed: bool) -> void:
	print("C10_BLOOD_WAKE_PEER ", JSON.stringify({"passed": passed, "role": _role, "caster": _caster,
		"rank": _rank, "strikes": _strikes, "pulses": _pulses, "resonance": _final,
		"acks": _acks, "observations": _observations}))
