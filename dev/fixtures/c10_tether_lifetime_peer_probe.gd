extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Observe paid link geometry and damage through the authenticated guest view.

const TETHER := ArcaneTether.FAMILY
const ENDPOINT := &"endpoint"
const SCREEN := &"tether-test-cover"
const SCREEN_ON := 124
const SCREEN_OFF := 147

var _arm: String
var _upgrade_after_cast: bool
var _hits: Array[Array] = []
var _queue: RunRewardQueue


func _configure_case() -> bool:
	_caster = StringName(OS.get_environment("AGIP_LINGERING_CASTER"))
	_capture = OS.get_environment("AGIP_LINGERING_CAPTURE")
	_arm = OS.get_environment("AGIP_TETHER_LIFETIME_ARM")
	_rank = 0 if _arm == "base" else 4
	_upgrade_after_cast = _arm == "late-rank"
	_capture_name = "tether-lifetime"
	match _arm:
		"base":
			_sample_ticks = range(138)
			_capture_ticks = [84, 97, 125]
		"extended":
			_sample_ticks = range(176)
			_capture_ticks = [151, 165]
		"screen":
			_sample_ticks = range(176)
			_capture_ticks = [120, 138, 151, 165]
		"late-rank":
			_sample_ticks = range(282)
			_capture_ticks = [84, 97, 125, 272]
		_:
			return false
	return _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Arcane Tether / %s / %s caster" % [_arm, _caster]


func _fill_caster_slots(slots: Array[StringName], power: StringName) -> void:
	super._fill_caster_slots(slots, power)
	slots[1] = TETHER


func _fixture_unlocks(hero: StringName, power: StringName) -> Dictionary[StringName, bool]:
	var unlocked := super._fixture_unlocks(hero, power)
	unlocked[TETHER] = true
	return unlocked


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.radius = 2.0
	enemy.sight = 3.0
	enemy.attack_range = 3.0
	enemy.attack_radius = 2.0
	return (_encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(170, 128))
		and _encounter.place_enemy(ENDPOINT, enemy, RealmSweep.Point.new(218, 128)))


func _select_rank(queue: RunRewardQueue) -> bool:
	_queue = queue
	return _learn(TETHER, 1, 0) and (_upgrade_after_cast or _learn(POWER, _rank, 0))


func _learn(power: StringName, wanted: int, tick: int) -> bool:
	for _attempt: int in 40:
		if _queue.rank(power) == wanted:
			return true
		var offer := _queue.read_offer(_queue.earn(tick))
		if offer == null or (offer.options.has(power)
				and _queue.select(offer.ordinal, power) != RunRewardQueue.Selection.APPLIED):
			return false
	return _queue.rank(power) == wanted


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion:
		var tick := _encounter.next_tick()
		if _upgrade_after_cast and tick == 30 and not _learn(POWER, _rank, tick):
			_finish(false)
			return
		if _arm == "screen" and not _change_cover(tick):
			_finish(false)
			return
	super._physics_process(delta)


func _change_cover(tick: int) -> bool:
	if tick == SCREEN_ON:
		var edge := RealmOutline.Edge.new()
		edge.first = RealmSweep.Point.new(194, 121)
		edge.last = RealmSweep.Point.new(194, 135)
		return _encounter._geometry.add_segment(SCREEN, 0, edge, WorldExploration.SEALED_BLOCKER, false)
	if tick == SCREEN_OFF:
		return _encounter._geometry.remove_mutable(SCREEN, 0)
	return true


func _collect_combat() -> bool:
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster or hit.family != TETHER or hit.target not in [TARGET, ENDPOINT] or hit.eliminated:
			return false
		_hits.append([hit.at, hit.target])
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var hp := {}
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id in [TARGET, ENDPOINT]:
			hp[fighter.id] = fighter.hp.native_at_scale(0)
	if hp.size() != 2 or view.tethers.size() > 1:
		return false
	var geometry: Array = []
	if not view.tethers.is_empty():
		for point: RealmSweep.Point in view.tethers[0]:
			geometry.append([point.x, point.y])
	_observations.append([tick, hp[TARGET], hp[ENDPOINT], geometry])
	return true


func _host_verdict() -> bool:
	var last: int = _sample_ticks.back()
	var mover := _encounter.movement_state(_caster, _baseline, last + 1)
	return (_encounter.next_tick() == last + 1 and _observations.size() == _sample_ticks.size()
		and _queue.rank(POWER) == _rank and mover.position.y == 215.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


func _print_receipt(passed: bool) -> void:
	print("C10_TETHER_LIFETIME_PEER ", JSON.stringify({"passed": passed, "role": _role, "caster": _caster,
		"arm": _arm, "rank": _rank, "hits": _hits, "acks": _acks, "observations": _observations}))
