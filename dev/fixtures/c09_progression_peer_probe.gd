extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Closed P08 and P12 outcomes observed through the authenticated guest view.

const FRACTURE := CombatFracture.ID
const REPRISAL := StarterCombatRules.REPRISAL_PULSE
const DUELIST := &"fixture/duelist"
const EXPOSURE_ARMS := ["single-owner", "two-owners", "rank-four"]
const REPRISAL_ARMS := ["hostile-barrier", "self-payment"]

var _arm: String
var _manual_queued := false
var _contacts: Array[Array] = []
var _stocks: Array[Array] = []
var _caster_ward: Array[Array] = []


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_C09_ARM")
	_caster = StringName(OS.get_environment("AGIP_C09_CASTER"))
	_capture = OS.get_environment("AGIP_C09_CAPTURE")
	_capture_name = "c09-peer"
	_rank = 4 if _arm == "rank-four" else 5
	_sample_ticks = [0, 1, 61, 121, 181, 190] if _exposure() else [0, 1, 18, 19, 23]
	_capture_ticks = [121, 181] if _exposure() else [1, 19]
	return (_arm in EXPOSURE_ARMS or _arm in REPRISAL_ARMS) and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "%s / %s" % [_arm.capitalize(), _caster.capitalize()]


func _exposure() -> bool:
	return _arm in EXPOSURE_ARMS


func _prepared_power() -> StringName:
	return FRACTURE if _exposure() else REPRISAL


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _hero_for(seat: StringName) -> StringName:
	return &"H07" if seat == _caster and _arm == "self-payment" else &"H01"


func _start_for(seat: StringName) -> RealmSweep.Point:
	if seat == _caster:
		return RealmSweep.Point.new(70, 128)
	return RealmSweep.Point.new(166, 128) if _exposure() else RealmSweep.Point.new(96, 226)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 70, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(400)
	if _exposure():
		if _arm == "two-owners":
			var teammate := GUEST if _caster == HOST else HOST
			if not _select_rank(_encounter._seats[teammate].powers):
				return false
		var armor := CombatantState.Defense.new()
		armor.rating = Quantity.from_count(100)
		return (_encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(118, 128))
			and _encounter._kernel.set_defense(TARGET, 1, CombatAction.Damage.PHYSICAL, armor))
	enemy.family = DUELIST
	enemy.damage = Quantity.from_count(16)
	enemy.windup_ticks = 18
	enemy.recovery_ticks = 300
	enemy.attack_range = 48.0
	if _arm == "hostile-barrier":
		enemy.foes = [WorldEnemy.PARTY]
		enemy.sight = 240.0
	return _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(102, 128))


func _physics_process(delta: float) -> void:
	if not _exposure() and _role == "host" and _received_motion and not _manual_queued:
		var manual := PlayerCommand.new(PlayerCommand.MANUAL, 102, 128)
		var intent := RunIntent.new(RUN, EPOCH, OUTSIDE, _caster, 1, 1, manual.action, manual)
		intent.reliable = true
		_manual_queued = _encounter.submit(_caster, intent) == Queued
		if not _manual_queued:
			_finish(false)
			return
	super._physics_process(delta)


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if hit.get("damage", false):
			_contacts.append([hit.at, hit.family, hit.owner, hit.target])
	return true


func _publish_sample(tick: int) -> bool:
	if _exposure():
		var target := _encounter._kernel.actor_snapshot(TARGET)
		var instant := CombatInstant.at_tick(tick)
		if target == null:
			return false
		var stock := target.fracture
		var modifiers := stock.modifiers_at(instant) if stock != null else CombatFracture.Modifiers.new()
		if modifiers == null:
			return false
		_stocks.append([tick, stock.stacks_at(HOST, instant) if stock != null else 0,
			stock.stacks_at(GUEST, instant) if stock != null else 0, modifiers.reduction, modifiers.exposure])
	else:
		var caster_view := _encounter.view_for(_caster)
		if caster_view == null:
			return false
		_caster_ward.append([tick, caster_view.barrier.native_at_scale(0)])
	return super._publish_sample(tick)


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var fighters: Dictionary[StringName, StarterEncounter.Fighter] = {view.player.id: view.player}
	for fighter: StarterEncounter.Fighter in view.others:
		fighters[fighter.id] = fighter
	if not fighters.has_all([HOST, GUEST, TARGET]):
		return false
	var pulse := view.cues.any(func(cue: StarterCombat.Cue) -> bool: return cue.id == REPRISAL)
	_observations.append([tick, fighters[TARGET].hp.native_at_scale(6), fighters[_caster].hp.native_at_scale(0),
		view.barrier.native_at_scale(0), pulse])
	return true


func _host_verdict() -> bool:
	var last := int(_sample_ticks.back())
	var mover := _encounter.movement_state(_caster, _baseline, last + 1)
	return (_encounter.next_tick() == last + 1 and _observations.size() == _sample_ticks.size()
		and mover.position.x == 70.0 and mover.position.y == 128.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("C09_PROGRESSION_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm,
		"caster": _caster, "rank": _rank, "acks": _acks, "contacts": _contacts, "stocks": _stocks,
		"caster_ward": _caster_ward, "observations": _observations}))
