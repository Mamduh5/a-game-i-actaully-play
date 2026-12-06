extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Compare the first paid mine's deadline on the authority and remote display.

const PLACE := Vector2(62, 128)
const RETREAT := Vector2(62, 215)
const BASE_EXPIRY := 151
const RANK_FOUR_EXPIRY := 254

var _arm: String
var _expiry: int
var _entry: int
var _retune: bool
var _queue: RunRewardQueue
var _hit_ticks: Array[int] = []


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_MINE_DURATION_CASE")
	_caster = StringName(OS.get_environment("AGIP_LINGERING_CASTER"))
	_capture = OS.get_environment("AGIP_LINGERING_CAPTURE")
	_retune = _arm == "learn-after-placement"
	_rank = 0 if _arm == "base-deadline" else 4
	_expiry = BASE_EXPIRY if _rank == 0 or _retune else RANK_FOUR_EXPIRY
	_entry = _expiry if _arm.ends_with("deadline") else _expiry + 1
	_sample_ticks = [0, 1, _expiry - 1, _expiry, _expiry + 1, _expiry + 4]
	_capture_ticks = [_expiry - 1, _expiry + 1]
	_capture_name = "mine-duration"
	return _caster in [HOST, GUEST] and _arm in [
		"base-deadline", "rank-four-deadline", "rank-four-late", "learn-after-placement"]


func _case_title() -> String:
	return "Runic Mine / %s / %s caster" % [_arm, _caster]


func _fill_caster_slots(slots: Array[StringName], power: StringName) -> void:
	super._fill_caster_slots(slots, power)
	slots[1] = RunicMines.FAMILY


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _select_rank(queue: RunRewardQueue) -> bool:
	_queue = queue
	for _attempt: int in 20:
		var offer := queue.read_offer(queue.earn(0))
		if offer == null:
			return false
		if offer.options.has(RunicMines.FAMILY):
			return (queue.select(offer.ordinal, RunicMines.FAMILY) == RunRewardQueue.Selection.APPLIED
				and (_retune or super._select_rank(queue)))
	return false


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.radius = 2.0
	enemy.sight = 3.0
	enemy.attack_range = 3.0
	enemy.attack_radius = 2.0
	return _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(170, 128))


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, RETREAT.x, RETREAT.y)


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion:
		var tick := _encounter.next_tick()
		if _retune and tick == 30 and not _learn_lingering(tick):
			_finish(false)
			return
		if tick == _entry:
			var motion := _encounter._geometry.displace_circle(TARGET, 0,
				RealmSweep.Point.new(PLACE.x, PLACE.y), WorldExploration.BLOCKER)
			if motion == null or motion.finish.x != PLACE.x or motion.finish.y != PLACE.y:
				_finish(false)
				return
	super._physics_process(delta)


func _learn_lingering(tick: int) -> bool:
	for _attempt: int in 30:
		if _queue.rank(POWER) == _rank:
			return true
		var offer := _queue.read_offer(_queue.earn(tick))
		if offer == null or (offer.options.has(POWER)
				and _queue.select(offer.ordinal, POWER) != RunRewardQueue.Selection.APPLIED):
			return false
	return _queue.rank(POWER) == _rank


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if hit.get("damage", false):
			if hit.owner != _caster or hit.target != TARGET or hit.family != RunicMines.FAMILY or hit.eliminated:
				return false
			_hit_ticks.append(hit.at)
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var original := view.mines.any(func(at: RealmSweep.Point) -> bool: return at.x == PLACE.x and at.y == PLACE.y)
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id != TARGET:
			continue
		var hp: int = fighter.hp.native_at_scale(0)
		_observations.append([tick, original, view.mines.size(), hp])
		return (original == (tick > 0 and tick < mini(_entry, _expiry + 1))
			and hp == (184 if _entry == _expiry and tick >= _entry else 200))
	return false


func _host_verdict() -> bool:
	var last: int = _sample_ticks.back()
	var moved := _encounter.movement_state(_caster, _baseline, last + 1)
	return (_encounter.next_tick() == last + 1 and _observations.size() == _sample_ticks.size()
		and _hit_ticks == ([_expiry] if _entry == _expiry else []) and _queue.rank(POWER) == _rank
		and moved.position.y == RETREAT.y and moved.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("C10_MINE_DURATION_PEER ", JSON.stringify({"role": _role, "rank": _rank, "caster": _caster,
		"arm": _arm, "passed": passed, "hits": _hit_ticks, "acks": _acks, "observations": _observations}))
