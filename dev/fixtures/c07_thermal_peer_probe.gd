extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Real Sword contacts and scoped reaction cues across the two native seats.

const SHOCK := StarterCombatRules.THERMAL_SHOCK

var _arm: String
var _sword_hits: Array[Array] = []
var _shocks: Array[int] = []
var _foreign_prestate: Array[bool] = []


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_THERMAL_ARM")
	_caster = StringName(OS.get_environment("AGIP_THERMAL_CASTER"))
	_capture = OS.get_environment("AGIP_THERMAL_CAPTURE")
	_capture_name = "thermal"
	if _arm == "foreign":
		_sample_ticks = [0, 1, 2, 12, 16]
		_capture_ticks = [1, 12]
	else:
		_motion_tick = 182
		_sample_ticks = [0, 1, 61, 70, 71, 121, 180, 181, 190, 191, 238]
		_capture_ticks = [61, 121, 181]
	return _arm in ["paired", "flame", "foreign"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Thermal Shock · %s · %s caster" % [_arm, _caster]


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster:
		runes.assign([&"R04", &""] if _arm == "flame" else [&"R04", &"R05"])
	elif _arm == "foreign":
		runes[0] = &"R05"
	return runes


func _start_for(seat: StringName) -> RealmSweep.Point:
	if _arm == "foreign":
		# At x=196 the caster is one unit out of Sword reach. The second
		# tick's accepted movement advances into range of the primed target.
		return RealmSweep.Point.new(196 if seat == _caster else 62, 128)
	return super._start_for(seat)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 192, 128) if _arm == "foreign" else super._caster_motion()


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.target != TARGET or hit.eliminated:
			return false
		if hit.family == &"W01":
			_sword_hits.append([hit.at, String(hit.owner)])
		elif hit.owner == _caster and hit.family == CombatBurn.FAMILY:
			_pulses.append(hit.at)
		elif hit.owner == _caster and hit.family == SHOCK:
			_shocks.append(hit.at)
		else:
			return false
	if _arm == "foreign" and _encounter.next_tick() == 2:
		var target := _encounter._kernel.actor_snapshot(TARGET)
		if target == null or target.chill == null:
			return false
		var at := CombatInstant.at_tick(1)
		var origin := CombatOrigin.new()
		origin.owner = _other_seat()
		var foreign_owned := target.chill.owned_at(origin, at)
		origin.owner = _caster
		_foreign_prestate = [foreign_owned, target.chill.owned_at(origin, at), _encounter._kernel._burns.has(TARGET)]
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var ring_starts: Dictionary[StringName, int] = {CombatBurn.FAMILY: -1, SHOCK: -1}
	for cue: StarterCombat.Cue in view.cues:
		if cue.id not in ring_starts:
			continue
		if (cue.position.x != 120.0 or cue.position.y != 128.0 or cue.reach != 8.0
				or cue.ends != cue.impact + 10 or ring_starts[cue.id] >= 0):
			return false
		ring_starts[cue.id] = cue.impact
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == TARGET:
			_observations.append([tick, fighter.hp.native_at_scale(0), fighter.chilled,
				ring_starts[CombatBurn.FAMILY], ring_starts[SHOCK]])
			return true
	return false


func _host_verdict() -> bool:
	var final_tick := int(_sample_ticks.back())
	var mover := _encounter.movement_state(_caster, _baseline, final_tick + 1)
	if (_encounter.next_tick() != final_tick + 1 or _observations.size() != _sample_ticks.size()
			or mover.acknowledged != (2 if _caster == GUEST else 1)):
		return false
	if _arm == "foreign":
		return (_sword_hits == [[1, String(_other_seat())], [2, String(_caster)]] and _foreign_prestate == [true, false, false]
			and _shocks.is_empty() and _pulses.is_empty() and mover.position.x == 192.0)
	return (_sword_hits == [[1, String(_caster)], [61, String(_caster)], [121, String(_caster)], [181, String(_caster)]]
		and _pulses == [61, 121, 181] and _shocks == ([61, 181] if _arm == "paired" else [])
		and mover.position.y == 215.0)


func _other_seat() -> StringName:
	return GUEST if _caster == HOST else HOST


func _print_receipt(passed: bool) -> void:
	print("C07_THERMAL_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"sword_hits": _sword_hits, "burns": _pulses, "shocks": _shocks, "foreign_prestate": _foreign_prestate,
		"acks": _acks, "observations": _observations}))
