extends "res://dev/fixtures/c08_spinning_blade_echo_probe.gd"
## Compare the original Blade's equipped statuses with its copied chord.

const OPENING := &"opening-target"
const COPY_TARGET := &"copy-target"
const BLEED := &"R01.bleed"
const COPY_READY_TICK := 19
const COPY_TICK := LAUNCH + WeaponEchoStrike.DELAY
const COPY_CLEAR_TICK := COPY_TICK + 1
const PULSE_TICKS := [66, 126, 186]
const SAMPLES := [0, 1, 5, 6, 7, 19, 29, 30, 31, 65, 66, 67, 89, 90, 95, 125, 126, 127, 185, 186, 187, 190]

var _partner: StringName
var _opening_hits: Array[int] = []
var _burns: Array[int] = []
var _bleeds: Array[int] = []


func _configure_case() -> bool:
	if not super._configure_case() or _arm != "clear":
		return false
	_partner = StringName(OS.get_environment("AGIP_BLADE_STATUS_PARTNER"))
	_sample_ticks = SAMPLES
	_capture_name = "blade-status"
	_capture_ticks = [LAUNCH, COPY_TICK, 66, 126]
	return _partner in [&"R01", &"R05", &"none"]


func _case_title() -> String:
	var runes := {&"R01": "Flame and Bleed", &"R05": "Flame and Frost", &"none": "no runes"}
	return "Spinning Blade / %s / %s caster" % [runes[_partner], _caster]


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster and _partner != &"none":
		runes.assign([&"R04", _partner])
	return runes


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(1)
	enemy.radius = 3.0
	# Spend the initial Sword activation facing away from the later sample targets.
	if not _encounter.place_enemy(OPENING, enemy, RealmSweep.Point.new(28, 128)):
		return false
	enemy.hp = Quantity.from_count(400)
	return (_encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(174, 128))
		and _encounter.place_enemy(COPY_TARGET, enemy, RealmSweep.Point.new(174, 111)))


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion and not _stage_targets(_encounter.next_tick()):
		_finish(false)
		return
	super._physics_process(delta)


func _stage_targets(tick: int) -> bool:
	match tick:
		LAUNCH:
			return _encounter._geometry.commit_circle_pose(TARGET, 0, RealmSweep.Point.new(104, 128))
		COPY_READY_TICK:
			return (_encounter._geometry.commit_circle_pose(TARGET, 0, RealmSweep.Point.new(174, 128))
				and _encounter._geometry.commit_circle_pose(COPY_TARGET, 0, RealmSweep.Point.new(104, 128)))
		COPY_CLEAR_TICK:
			return _encounter._geometry.commit_circle_pose(COPY_TARGET, 0, RealmSweep.Point.new(174, 111))
	return true


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster:
			print("C08 Blade status unexpected owner ", hit)
			return false
		if hit.family == &"W01" and hit.target == OPENING and hit.eliminated:
			_opening_hits.append(hit.at)
		elif hit.family == BLADE and ((hit.target == TARGET and hit.at == LAUNCH)
				or (hit.target == COPY_TARGET and hit.at == COPY_TICK)):
			_sweeps.append(hit.at)
		elif hit.target == TARGET and hit.family == CombatBurn.FAMILY:
			_burns.append(hit.at)
		elif hit.target == TARGET and hit.family == BLEED:
			_bleeds.append(hit.at)
		else:
			print("C08 Blade status unexpected contact ", hit)
			return false
	return true


func _before_publish_tick(tick: int) -> bool:
	var kernel := _encounter._kernel
	if (kernel._burns.has(COPY_TARGET) or kernel._bleeds.has(COPY_TARGET) or kernel.is_chilled(COPY_TARGET, tick)):
		return false
	if tick != LAUNCH:
		return true
	var burns: Dictionary = kernel._burns.get(TARGET, {})
	var bleed: CombatBleedLedger = kernel._bleeds.get(TARGET)
	if _partner == &"none":
		return burns.is_empty() and bleed == null and not kernel.is_chilled(TARGET, tick)
	var origin := CombatOrigin.new()
	origin.owner = _caster
	var burn: CombatBurn = burns.get(CombatKernel._burn_owner(origin.provenance, _caster))
	var matches := (burns.size() == 1 and burn != null and burn._origin.source_slot == SpinningBlade.SLOT
		and ((bleed != null and bleed.stack_count() == 1 and bleed.capture(CombatInstant.at_tick(tick)).has_owner(origin))
			if _partner == &"R01" else bleed == null)
		and kernel.is_chilled(TARGET, tick) == (_partner == &"R05"))
	if not matches:
		print("C08 Blade status opening mismatch ", burns.keys(), " bleed=", bleed.stack_count() if bleed != null else 0,
			" chilled=", kernel.is_chilled(TARGET, tick), " slot=", burn._origin.source_slot if burn != null else -1)
	return matches


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	if not super._observe(view, tick):
		return false
	var original: Array = []
	var copy: Array = []
	var burn_cues: Array[int] = []
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == TARGET:
			original = [fighter.hp.native_at_scale(0), fighter.chilled]
		elif fighter.id == COPY_TARGET:
			copy = [fighter.hp.native_at_scale(0), fighter.chilled]
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == CombatBurn.FAMILY:
			burn_cues.append(cue.impact)
	_observations.back().append_array([original, copy, burn_cues])
	return not original.is_empty() and not copy.is_empty()


func _host_verdict() -> bool:
	return (_encounter.next_tick() == SAMPLES.back() + 1 and _observations.size() == SAMPLES.size()
		and _opening_hits == [1] and _sweeps == [LAUNCH, COPY_TICK]
		and _burns == (PULSE_TICKS if _partner != &"none" else [])
		and _bleeds == (PULSE_TICKS if _partner == &"R01" else []))


func _print_receipt(passed: bool) -> void:
	print("C08_BLADE_STATUS_PEER ", JSON.stringify({"passed": passed, "caster": _caster,
		"role": _role, "partner": _partner, "opening": _opening_hits, "sweeps": _sweeps, "burns": _burns,
		"bleeds": _bleeds, "acks": _acks, "observations": _observations}))
