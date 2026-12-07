extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Earn the two wall impacts in the ordinary solo opening using visible cues.

const POWER := GeometryOfImpact.DISCOVERY
const SWORD := &"W01"
const FORCE := &"R03"
const MARK := "WP21_P13_CAREER "
const SWORD_DAMAGE := 20
const SWORD_REACH := 75.0
const CELL := float(WorldTopology.MODULE_SIZE)
const PRICE := 30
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
	if store == null or progression == null:
		_fail("open the ordinary profile")
		return
	if "purchase" in OS.get_cmdline_user_args():
		await _purchase(shell, store)
		return
	if "learn" in OS.get_cmdline_user_args():
		await _learn(shell, store)
		return
	if (progression.access_to(POWER) != ProfileProgression.Access.LOCKED
			or not _select(shell.get_node("%WeaponChoice"), SWORD)
			or not _select(shell.get_node("%FirstRune"), FORCE)):
		_fail("fresh profile with ordinary Sword and Force")
		return
	get_tree().physics_frame.connect(_observe)
	for attempt: int in range(1, 9):
		_fact.clear()
		_weapon_hits.clear()
		_closed_tick = -1
		if not _start(shell):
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
		if not await _leave(shell):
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
	var selected: StarterEncounter.Fighter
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
			var stance := target + inward * (24.0 if retreats else SWORD_REACH - 12.0)
			if not retreats and gap > 24.0 and inward.dot(at - target) < 18.0:
				var sign_along := signf(tangent.dot(at - foot))
				stance = foot + tangent * (102.0 * (1.0 if sign_along == 0.0 else sign_along)) + inward * 19.0
			var rank := gap * (0.9 if retreats else 2.0) + at.distance_to(stance)
			if foe.id == WildbornQuills.THORNBACK:
				rank -= 42.0
			if rank < best:
				best = rank
				goal = stance
				selected = foe
	if goal.is_finite():
		if selected.id != view.selected and at.distance_to(_point(selected.at)) < SWORD_REACH:
			_target(_run._stage.to_global(_point(selected.at)))
		return goal.clamp(center - Vector2.ONE * 112.0, center + Vector2.ONE * 112.0)
	var side := 1.0 if step % 200 < 100 else -1.0
	return patrol + at.direction_to(patrol).orthogonal() * (36.0 * side)


static func _approach(core: Vector2, attempt: int) -> Array[Vector2]:
	var direction := Vector2(WildbornBites.approach_from(RealmSweep.Point.new(core.x, core.y)))
	var flank := direction.orthogonal() * (1.0 if attempt % 2 == 1 else -1.0)
	return [core, core + direction * 106.0, core + direction * 161.0,
		core + direction * 185.0 + flank * 12.0]


func _target(screen: Vector2) -> void:
	if not get_viewport().get_visible_rect().grow(-12.0).has_point(screen):
		return
	var cursor := InputEventMouseMotion.new()
	cursor.position = screen
	get_viewport().push_input(cursor, true)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	get_viewport().push_input(key, true)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	get_viewport().push_input(release, true)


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
	var marker := args.find("read-solo")
	var store := ProfileStore.new()
	if marker < 0 or marker + 1 >= args.size() or store.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold original profile")
		return
	var run_id := StringName(args[marker + 1])
	var catalog := REPLAY_ROSTER.compile()
	var progression := ProfileProgression.open(store, catalog)
	var before := store.checkpoint()
	var proof := SoloStarterRun.replay_discoveries(store, catalog, run_id)
	var facts: Array = proof.get("discoveries", [])
	facts = facts.filter(func(fact: Dictionary) -> bool: return fact.get("discovery") == POWER)
	var receipt := store.lookup_claim(progression.discovery_claim(POWER))
	var access := ProfileProgression.Access.OWNED if "owned" in args else ProfileProgression.Access.DISCOVERED
	if (facts.size() != 1 or not _valid_fact(facts[0]) or store.checkpoint() != before
			or progression.access_to(POWER) != access
			or receipt.status != ProfileStore.CommitResult.COMMITTED):
		_fail("cold exact discovery and unchanged frontier")
		return
	_finish(store, {"run": run_id, "fact": facts[0], "tick": proof["tick"], "digest": receipt.digest,
		"access": int(access), "balance": _balance(store)})


func _purchase(shell: Node, store: ProfileStore) -> void:
	var opening := _balance(store)
	if (shell._shop.equipment_access(POWER) != ProfileProgression.Access.DISCOVERED
			or not await _candidate(shell, false)
			or not _select(shell.get_node("%WeaponChoice"), SWORD)):
		_fail("discovery is visible ahead of preparation access")
		return
	var panel := await _equipment(shell)
	if panel == null or panel._offer.price.native_at_scale(0) != PRICE:
		_fail("authored Ricochet Shard offer")
		return
	if opening < PRICE:
		var before := store.checkpoint()
		_click(panel._buy.get_global_rect().get_center())
		if not panel._buy.disabled or before != store.checkpoint():
			_fail("insufficient common blocks the purchase")
			return
	_click(panel._back.get_global_rect().get_center())
	var funded := opening
	while funded < PRICE:
		if not _start(shell) or not await _until(_run, func() -> bool: return _run._reward_button.visible, 110):
			_fail("earn common with the ordinary opening")
			return
		if not await _leave(shell) or _balance(store) != funded + 3:
			_fail("ordinary earned common settlement")
			return
		funded = _balance(store)
	panel = await _equipment(shell)
	if panel == null or panel._buy.disabled:
		_fail("purchase after ordinary earnings")
		return
	var generation: int = store.checkpoint().generation
	_click(panel._buy.get_global_rect().get_center())
	await get_tree().process_frame
	_click(panel._buy.get_global_rect().get_center())
	if (shell._shop.equipment_access(POWER) != ProfileProgression.Access.OWNED or not panel._buy.disabled
			or _balance(store) != funded - PRICE or store.checkpoint().generation != generation + 1):
		_fail("one personal permanent purchase")
		return
	await _capture("ricochet-owned.png")
	_finish(store, {"opening": opening, "funded": funded, "price": PRICE, "balance": _balance(store)})


func _learn(shell: Node, store: ProfileStore) -> void:
	if (shell._shop.equipment_access(POWER) != ProfileProgression.Access.OWNED or not await _candidate(shell, true)
			or not _select(shell.get_node("%WeaponChoice"), SWORD)):
		_fail("nominate the cold-owned Ricochet Shard")
		return
	var opening := _balance(store)
	for attempt: int in range(1, 18):
		if not _start(shell):
			_fail("start with the original nomination")
			return
		var queue := _run.authority._seats[PLAYER].powers
		if (queue.rank(POWER) != 0 or queue._preparation.candidates()[0] != POWER
				or not await _until(_run, func() -> bool: return _run._reward_button.visible, 110)):
			_fail("earn an offer with the unlearned nomination")
			return
		var offer := _run.authority.reward_offer(PLAYER, 1)
		if offer != null and offer.options.get(POWER) == 1:
			var earned_at := offer.earned_at
			_click(_run._reward_button.get_global_rect().get_center())
			await get_tree().process_frame
			var button := _button(_run._reward_panel, "%s %s Rank 1" % [REPLAY_ROSTER.display_names[POWER], char(183)])
			if button == null or not button.is_visible_in_tree():
				_fail("visible Ricochet Shard choice")
				return
			_click(button.get_global_rect().get_center())
			if not await _until(_run, func() -> bool: return queue.rank(POWER) == 1, 45):
				_fail("earned Ricochet Shard rank selection")
				return
			var target := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[1])
			if target.is_finite():
				_move(_run, target - Vector2(44.0, 0.0))
			if not await _until(_run, func() -> bool: return _hit_with(_run.authority, POWER), 130):
				_fail("learned Ricochet Shard actually hits a hostile")
				return
			var hit_tick: int = _run.authority.closed_result()["tick"]
			await _capture("ricochet-hit.png")
			if not await _leave(shell):
				_fail("ordinary return from the learned run")
				return
			_finish(store, {"opening": opening, "rank": 1, "earned_at": earned_at,
				"hit_tick": hit_tick, "attempt": attempt, "balance": _balance(store)})
			return
		if not await _leave(shell):
			_fail("return after an ordinary candidate draw")
			return
	_fail("ordinary offers did not present Ricochet Shard")


func _equipment(shell: Node) -> ProfileUpgradePanel:
	_click(shell.get_node("%OpenEquipment").get_global_rect().get_center())
	await get_tree().process_frame
	var panel := shell._upgrade_panel as ProfileUpgradePanel
	for index: int in panel._branches.item_count:
		if panel._branches.get_item_metadata(index) == POWER:
			panel._branches.select(index)
			panel._branches.item_selected.emit(index)
			return panel if panel.visible and panel._offer != null else null
	return null


func _candidate(shell: Node, nominate: bool) -> bool:
	_click(shell.get_node("%ChooseCandidates").get_global_rect().get_center())
	await get_tree().process_frame
	var editor := shell._candidate_editor as RunProgressionPanel
	if not editor.visible or editor._candidates.is_empty() or _select(editor._candidates[0], POWER) != nominate:
		return false
	var id := "ApplyCandidates" if nominate else "CancelCandidates"
	_click(editor.find_child(id, true, false).get_global_rect().get_center())
	return not editor.visible


func _start(shell: Node) -> bool:
	_click(shell.get_node("%StartSolo").get_global_rect().get_center())
	_run = shell._solo as SoloStarterRun
	return _run != null


func _leave(shell: Node) -> bool:
	_click(_run._end.get_global_rect().get_center())
	_run = null
	await get_tree().process_frame
	return shell._solo == null


static func _balance(store: ProfileStore) -> int:
	return store.balance(ProfileShop.COMMON).native_at_scale(0)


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
