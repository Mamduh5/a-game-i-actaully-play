extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Earn the two wall impacts in the ordinary solo opening using visible cues.

const POWER := GeometryOfImpact.DISCOVERY
const SWORD := &"W01"
const FORCE := &"R03"
const MARK := "WP21_P13_CAREER "
const SWORD_DAMAGE := 20
const SWORD_REACH := 75.0
const CELL := float(WorldTopology.MODULE_SIZE)
const Pilot := preload("res://dev/fixtures/c27_wildborn_pounce_probe.gd")

var _run: SoloStarterRun
var _closed_tick: int
var _fact: Dictionary
var _weapon_hits: Array[Dictionary] = []


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE_ID
	_click(shell.get_node("%OpenProfile").get_global_rect().get_center())
	await get_tree().process_frame
	var store: ProfileStore = shell._profile
	var progression: ProfileProgression = shell._progression
	if (store == null or progression.access_to(POWER) != ProfileProgression.Access.LOCKED
			or not _select(shell.get_node("%WeaponChoice"), SWORD)
			or not _select(shell.get_node("%FirstRune"), FORCE)):
		_fail("fresh profile with ordinary Sword and Force")
		return
	get_tree().physics_frame.connect(_observe)
	for attempt: int in range(1, 6):
		_fact.clear()
		_weapon_hits.clear()
		_closed_tick = -1
		_click(shell.get_node("%StartSolo").get_global_rect().get_center())
		_run = shell._solo as SoloStarterRun
		if _run == null:
			_fail("start from ordinary preparation")
			return
		var opening := _run._stage._view
		if opening == null:
			await get_tree().physics_frame
			opening = _run._stage._view
		if opening == null:
			_fail("ordinary visible opening")
			return
		var core := (_point(opening.player.at) / CELL).floor() * CELL + Vector2.ONE * CELL * 0.5
		var routes: Array[Vector2] = _approach(core, attempt)
		var moved := await _fight(routes)
		var run_id: StringName = _run._setup.run_id
		var tick: int = _fact.get("second", {}).get("at", 0)
		var digest := ""
		if not _fact.is_empty():
			var receipt := store.lookup_claim(progression.discovery_claim(POWER))
			if (not moved or not _valid_fact(_fact) or receipt.status != ProfileStore.CommitResult.COMMITTED
					or store.verified_frontier(String(run_id)).get("tick") != tick
					or progression.access_to(POWER) != ProfileProgression.Access.DISCOVERED):
				_fail("original personal settlement")
				return
			digest = receipt.digest
			await _capture("geometry-of-impact.png")
		var first := _run.authority._seats[PLAYER].impact_mastery._first as Dictionary
		print("WP21_P13_ATTEMPT ", JSON.stringify({"attempt": attempt, "run": run_id, "core": core, "first": first,
			"tick": _closed_tick, "force_hits": _weapon_hits, "fact": _fact, "moved": moved}))
		_click(_run._end.get_global_rect().get_center())
		_run = null
		await get_tree().process_frame
		if shell._solo != null:
			_fail("ordinary return")
			return
		if not digest.is_empty():
			_finish(store, {"run": run_id, "tick": tick, "fact": _fact, "digest": digest, "attempt": attempt})
			return
	_fail("no run earned two distinct genuine wall impacts")


func _fight(routes: Array[Vector2]) -> bool:
	var route := 0
	for step: int in 1100:
		await get_tree().physics_frame
		var view := _run._stage._view
		if not _fact.is_empty() or view.defeated or not _run.authority.fault().is_empty():
			break
		if step % 6 != 0:
			continue
		var at := _point(view.player.at)
		var goal := routes[route]
		if route + 1 < routes.size():
			if at.distance_to(goal) < 13.0:
				route += 1
		else:
			var stance := _combat_stance(view, at, routes.back(), step)
			if stance.is_finite():
				goal = stance
		if Pilot._threat_horizon(view, at) > view.tick:
			goal = Pilot._escape(_run, view, at, goal)
		var screen := _run._stage.to_global(at.move_toward(goal, 103.0))
		if get_viewport().get_visible_rect().grow(-14.0).has_point(screen) and screen.y > 80.0:
			_click(screen, MOUSE_BUTTON_RIGHT)
	return route > 0


func _combat_stance(view: StarterEncounter.View, at: Vector2, patrol: Vector2, step: int) -> Vector2:
	var center := (at / CELL).floor() * CELL + Vector2.ONE * CELL * 0.5
	var best := INF
	var goal := Vector2.INF
	for foe: StarterEncounter.Fighter in view.others:
		if not foe.enemy or foe.hp.compare(Quantity.from_count(SWORD_DAMAGE)) <= 0:
			continue
		var target := _point(foe.at)
		var retreats := foe.id in [WildbornQuills.THORNBACK, WildbornQuills.QUILLSTORM]
		for edge: RealmOutline.Edge in _run._stage._edges:
			var first := _point(edge.first)
			var last := _point(edge.last)
			var foot := Geometry2D.get_closest_point_to_segment(target, first, last)
			var tangent := first.direction_to(last)
			var inward := tangent.orthogonal()
			if inward.dot(center - foot) < 0.0:
				inward = -inward
			var gap := inward.dot(target - foot) - foe.radius
			if gap < 0.3 or gap > 82.0 or foot.distance_to(first) < 8.0 or foot.distance_to(last) < 8.0:
				continue
			var stance := target + inward * (30.0 if retreats else SWORD_REACH - 12.0)
			if not retreats and gap > 24.0 and inward.dot(at - target) < 18.0:
				var sign_along := signf(tangent.dot(at - foot))
				stance = foot + tangent * (102.0 * (1.0 if sign_along == 0.0 else sign_along)) + inward * 19.0
			var rank := gap * (0.9 if retreats else 2.0) + at.distance_to(stance)
			if rank < best:
				best = rank
				goal = stance
	if goal.is_finite():
		return goal.clamp(center - Vector2.ONE * 112.0, center + Vector2.ONE * 112.0)
	var side := 1.0 if step % 200 < 100 else -1.0
	return patrol + at.direction_to(patrol).orthogonal() * (36.0 * side)


static func _approach(core: Vector2, attempt: int) -> Array[Vector2]:
	var direction := Vector2(WildbornBites.approach_from(RealmSweep.Point.new(core.x, core.y)))
	var flank := direction.orthogonal() * (1.0 if attempt % 2 == 1 else -1.0)
	return [core, core + direction * 106.0, core + direction * 151.0,
		core + direction * 228.0 + flank * 20.0, core + direction * 267.0 + flank * 25.0]


func _observe() -> void:
	if not is_instance_valid(_run):
		return
	var closed := _run.authority.closed_result()
	var tick: int = closed["tick"]
	if tick == _closed_tick:
		return
	_closed_tick = tick
	for outcome: Dictionary in closed["outcomes"]:
		if outcome.get("family") == SWORD and outcome.get("owner") == PLAYER and outcome.get("damage"):
			var who: StringName = outcome["target"]
			var at := _foe_at(_run.authority, who)
			_weapon_hits.append({"tick": tick, "target": who, "pushed": outcome.get("pushed"), "at": at})
		var fact: Variant = outcome.get("discovery")
		if fact is Dictionary and fact.get("discovery") == POWER:
			_fact = fact


func _read_back() -> void:
	var args := OS.get_cmdline_user_args()
	var store := ProfileStore.new()
	if args.size() != 2 or store.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold original profile")
		return
	var catalog := REPLAY_ROSTER.compile()
	var progression := ProfileProgression.open(store, catalog)
	var before := store.checkpoint()
	var proof := SoloStarterRun.replay_discoveries(store, catalog, StringName(args[1]))
	var facts: Array = proof.get("discoveries", [])
	facts = facts.filter(func(fact: Dictionary) -> bool: return fact.get("discovery") == POWER)
	var receipt := store.lookup_claim(progression.discovery_claim(POWER))
	if (facts.size() != 1 or not _valid_fact(facts[0]) or store.checkpoint() != before
			or progression.access_to(POWER) != ProfileProgression.Access.DISCOVERED
			or receipt.status != ProfileStore.CommitResult.COMMITTED):
		_fail("cold exact discovery and unchanged frontier")
		return
	_finish(store, {"run": args[1], "fact": facts[0], "tick": proof["tick"], "digest": receipt.digest})


static func _valid_fact(fact: Dictionary) -> bool:
	var first: Dictionary = fact.get("first", {})
	var second: Dictionary = fact.get("second", {})
	return (fact.get("owner") == PLAYER and fact.get("source") == SWORD and fact.get("source_slot") == 0
		and not first.is_empty() and not second.is_empty() and first.target != second.target
		and first.activation < second.activation and first.at < second.at
		and first.approach >= GeometryOfImpact.MINIMUM_APPROACH
		and second.approach >= GeometryOfImpact.MINIMUM_APPROACH)


static func _select(control: OptionButton, id: StringName) -> bool:
	for index: int in control.item_count:
		if control.get_item_metadata(index) == id and not control.is_item_disabled(index):
			control.select(index)
			control.item_selected.emit(index)
			return true
	return false


static func _point(point: RealmSweep.Point) -> Vector2:
	return Vector2(point.x, point.y)


func _finish(store: ProfileStore, row: Dictionary) -> void:
	row["passed"] = (ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
		and _captures_ok and store.close())
	print(MARK, JSON.stringify(row))
	get_tree().quit(0 if row["passed"] else 1)
