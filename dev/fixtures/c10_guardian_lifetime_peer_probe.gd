extends "res://dev/fixtures/c05_transmutation_peer_probe.gd"
## Observe the paid Guardian through its inclusive expiry in both native views.

const CAST_TICK := 2
const LEARN_TICK := 30
const BASE_EXPIRY := 302
const RANKED_EXPIRY := 527
const END_TICK := 540

var _expiry: int
var _authority_presence: Array[Array] = []


func _ready() -> void:
	super._ready()
	if _role in ["host", "guest"]:
		_deadline = Time.get_ticks_msec() + 45_000


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_GUARDIAN_LIFETIME_ARM")
	_caster = StringName(OS.get_environment("AGIP_LINGERING_CASTER"))
	_capture = OS.get_environment("AGIP_LINGERING_CAPTURE")
	_capture_name = "guardian-lifetime"
	_rank = 5 if _arm == "ranked" else 0
	_expiry = RANKED_EXPIRY if _arm == "ranked" else BASE_EXPIRY
	_motion_tick = 534
	_capture_ticks = [_expiry - 5, _expiry + 5]
	_sample_ticks = [0, 1, CAST_TICK, LEARN_TICK, _expiry - 5, _expiry, _expiry + 1, _expiry + 5, END_TICK]
	return _arm in ["unlearned", "ranked", "late"] and _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Manifest Guardian / %s / %s caster" % [_arm, _caster]


func _hero_for(seat: StringName) -> StringName:
	return SharedEssence.HERO if seat == _caster else StarterCombatRules.UNDYING


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _start_for(seat: StringName) -> RealmSweep.Point:
	return RealmSweep.Point.new(90, 128) if seat == _caster else RealmSweep.Point.new(225, 195)


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 70, 128)


func _place_targets(_enemy: WorldEnemy.Rules) -> bool:
	return true


func _physics_process(delta: float) -> void:
	if (_role == "host" and _received_motion and _arm == "late"
			and _encounter.next_tick() == LEARN_TICK and not _learn_after_placement()):
		_finish(false)
		return
	super._physics_process(delta)


func _learn_after_placement() -> bool:
	var queue := _encounter._seats[_caster].powers
	for _attempt: int in range(32):
		if queue.rank(POWER) == 5:
			return true
		var offer := queue.read_offer(queue.earn(LEARN_TICK))
		if offer == null or (offer.options.has(POWER) and queue.select(offer.ordinal, POWER) != RunRewardQueue.Selection.APPLIED):
			return false
	return queue.rank(POWER) == 5


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var active := CAST_TICK <= tick and tick <= _expiry
	var visible_ends: Array[int] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == LivingGuardian.MANUAL:
			visible_ends.append(cue.ends)
	if visible_ends != ([_expiry] if active else []):
		return false
	if _role == "host":
		var seat := _encounter._seats[_caster]
		var actor: StringName = seat.guardian.actor_id
		var has_vitals := _encounter._kernel.actor_vitals(actor) != null
		var has_body := _encounter._geometry.circle_center(actor, 0) != null
		var has_shield := _encounter._geometry.circle_center(actor, 1) != null
		_authority_presence.append([tick, has_vitals, has_body, has_shield, seat.powers.rank(POWER)])
		if has_vitals != active or has_body != active or (not active and has_shield):
			return false
	_observations.append([tick, visible_ends])
	return true


func _host_verdict() -> bool:
	var final_rank := 0 if _arm == "unlearned" else 5
	return (_encounter.next_tick() == END_TICK + 1 and _casts == [CAST_TICK]
		and _authority_presence.size() == _sample_ticks.size()
		and _authority_presence.back()[4] == final_rank)


func _print_receipt(passed: bool) -> void:
	print("C10_GUARDIAN_LIFETIME_PEER ", JSON.stringify({"passed": passed, "role": _role, "caster": _caster,
		"arm": _arm, "casts": _casts, "acks": _acks, "authority_presence": _authority_presence,
		"observations": _observations}))
