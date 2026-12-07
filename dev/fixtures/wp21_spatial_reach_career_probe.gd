extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Earn the authored Staff discovery, buy Spatial Reach, and use an expanded sigil.

const POWER := BeyondTheBoundary.DISCOVERY
const STAFF := &"W03"
const PRICE := 30
const BASE_RADIUS := 65.0

var _run: SoloStarterRun
var _fact: Dictionary
var _observed_tick: int
var _cast: Vector2


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE_ID
	_press(shell.get_node("%OpenProfile"))
	await get_tree().process_frame
	if shell._profile == null:
		_fail("profile entry")
	elif "purchase" in OS.get_cmdline_user_args():
		await _purchase(shell)
	elif "learn" in OS.get_cmdline_user_args():
		await _learn(shell)
	else:
		await _discover(shell)


func _discover(shell: Node) -> void:
	var store: ProfileStore = shell._profile
	var progression: ProfileProgression = shell._progression
	if _balance(store) != 0 or progression.access_to(POWER) != ProfileProgression.Access.LOCKED:
		_fail("fresh locked profile")
		return
	if not _select(shell.get_node("%WeaponChoice"), STAFF):
		_fail("ordinary Staff preparation")
		return
	get_tree().physics_frame.connect(_observe)
	for attempt: int in range(1, 7):
		_fact.clear()
		_observed_tick = 0
		_run = _start(shell)
		if _run == null:
			_fail("start the ordinary Staff run")
			return
		var core := _run._floor.module_center(WorldTopology.ANCHORS[0])
		var center := Vector2(core.x, core.y)
		var direction := Vector2(_run._wildborn_direction)
		var positions: Array[Vector2] = [center, center + direction * 138.0, center + direction * 205.0,
			center + direction * 246.0]
		var index := 0
		var max_visible := 0
		var casts := 0
		for step: int in 650:
			if not _fact.is_empty():
				break
			var view := _run.authority.view_for(PLAYER)
			if view == null or view.defeated or not _run.authority.fault().is_empty():
				break
			var at := Vector2(view.player.at.x, view.player.at.y)
			if step % 6 == 0:
				if index + 1 < positions.size() and at.distance_to(positions[index]) < 13.0:
					index += 1
				var points: Array[Vector2] = []
				for foe: StarterEncounter.Fighter in view.others:
					if foe.enemy and foe.hp.sign_value > 0 and foe.id in _run._wildborn_members:
						points.append(Vector2(foe.at.x, foe.at.y))
				max_visible = maxi(max_visible, points.size())
				var aim := _aim_at_group(points)
				if aim.is_finite() and view.manual_ready:
					_cast = aim
					_click(_run._stage.to_global(aim))
					casts += 1
				_move(_run, positions[index])
			await get_tree().physics_frame
		if not _fact.is_empty():
			var run := _run._setup.run_id
			var tick: int = _fact["at"]
			var frontier := store.verified_frontier(String(run))
			if (_fact.get("source") != STAFF or _fact.get("targets", {}).size() != 3
					or frontier.get("tick") != tick
					or progression.access_to(POWER) != ProfileProgression.Access.DISCOVERED):
				_fail("durable ordinary discovery")
				return
			await _capture("beyond-boundary.png")
			if not await _leave(shell):
				_fail("return after discovery")
				return
			_finish("WP21_P15_DISCOVER ", {"run": run, "fact": _fact, "tick": tick, "attempt": attempt,
				"balance": _balance(store), "aim": [_cast.x, _cast.y]}, store)
			return
		print("WP21_P15_ATTEMPT ", JSON.stringify({"attempt": attempt, "route": index, "visible": max_visible,
			"casts": casts, "tick": _run.authority.next_tick(), "fault": _run.authority.fault()}))
		if not await _leave(shell):
			_fail("return after missed grouping")
			return
	_fail("ordinary Staff sigil never reached three enemies")


func _aim_at_group(points: Array[Vector2]) -> Vector2:
	var viewport := get_viewport().get_visible_rect().grow(-12.0)
	var best := 54.0
	var chosen := Vector2.INF
	for first: int in points.size():
		for second: int in range(first + 1, points.size()):
			for third: int in range(second + 1, points.size()):
				var center := (points[first] + points[second] + points[third]) / 3.0
				var reach := maxf(center.distance_to(points[first]),
					maxf(center.distance_to(points[second]), center.distance_to(points[third])))
				var screen := _run._stage.to_global(center)
				if reach < best and viewport.has_point(screen) and screen.y > 80.0:
					chosen = center
					best = reach
	return chosen


func _observe() -> void:
	if not is_instance_valid(_run) or not _fact.is_empty():
		return
	var closed := _run.authority.closed_result()
	var tick: int = closed["tick"]
	if tick == _observed_tick:
		return
	_observed_tick = tick
	for outcome: Dictionary in closed["outcomes"]:
		var discovery: Variant = outcome.get("discovery")
		if discovery is Dictionary and discovery.get("discovery") == POWER:
			_fact = discovery
			return


func _purchase(shell: Node) -> void:
	var store: ProfileStore = shell._profile
	var shop: ProfileShop = shell._shop
	var opening := _balance(store)
	if shop.equipment_access(POWER) != ProfileProgression.Access.DISCOVERED or not await _candidate(shell, false):
		_fail("cold discovery without preparation access")
		return
	var panel := await _equipment(shell)
	if panel == null or panel._offer.price.native_at_scale(0) != PRICE:
		_fail("authored Spatial Reach offer")
		return
	if opening < PRICE:
		var before := store.checkpoint()
		_press(panel._buy)
		if not panel._buy.disabled or before != store.checkpoint():
			_fail("shortfall changed purchase state")
			return
		await _capture("insufficient.png")
	_press(panel._back)
	var funded := opening
	while funded < PRICE:
		_run = _start(shell)
		if _run == null or not await _until(_run, func() -> bool: return _run._reward_button.visible, 130):
			_fail("earn common through the opening battle")
			return
		if not await _leave(shell) or _balance(store) != funded + 3:
			_fail("settle ordinary funding")
			return
		funded = _balance(store)
	panel = await _equipment(shell)
	if panel == null or panel._buy.disabled:
		_fail("funded Spatial Reach")
		return
	var generation: int = store.checkpoint().generation
	_press(panel._buy)
	await get_tree().process_frame
	_press(panel._buy)
	if (shop.equipment_access(POWER) != ProfileProgression.Access.OWNED or not panel._buy.disabled
			or _balance(store) != funded - PRICE or store.checkpoint().generation != generation + 1):
		_fail("one exact personal purchase")
		return
	await _capture("owned.png")
	_finish("WP21_P15_PURCHASE ", {"opening": opening, "funded": funded, "price": PRICE,
		"balance": _balance(store), "generation": generation + 1}, store)


func _learn(shell: Node) -> void:
	var store: ProfileStore = shell._profile
	if (shell._shop.equipment_access(POWER) != ProfileProgression.Access.OWNED or not await _candidate(shell, true)
			or not _select(shell.get_node("%WeaponChoice"), STAFF)):
		_fail("nominate the cold-owned power and Staff")
		return
	var opening := _balance(store)
	for attempt: int in range(1, 20):
		_run = _start(shell)
		if _run == null:
			_fail("start with the owned nomination")
			return
		var view := _run.authority.view_for(PLAYER)
		var queue := _run.authority._seats[PLAYER].powers
		if view == null or queue.rank(POWER) != 0 or queue._preparation.candidates()[0] != POWER:
			_fail("preparation preserves rank zero and nomination")
			return
		var front := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[0])
		if not front.is_finite():
			_fail("visible original starter")
			return
		_click(_run._stage.to_global(front))
		if not await _until(_run, func() -> bool: return _run._reward_button.visible, 100):
			_fail("ordinary unlearned Staff earns the opening offer")
			return
		var offer := _run.authority.reward_offer(PLAYER, 1)
		if offer != null and offer.options.get(POWER) == 1:
			var learned := await _learned_sigil(queue)
			if learned.is_empty() or not await _leave(shell):
				_fail("place the expanded Staff sigil")
				return
			learned["attempt"] = attempt
			learned["opening"] = opening
			learned["earned"] = offer.earned_at
			_finish("WP21_P15_LEARN ", learned, store)
			return
		if not await _leave(shell):
			_fail("return after an ordinary candidate draw")
			return
	_fail("ordinary candidate draws did not present Spatial Reach")


func _learned_sigil(queue: RunRewardQueue) -> Dictionary:
	_press(_run._reward_button)
	await get_tree().process_frame
	var card := _button(_run._reward_panel, "Spatial Reach %s Rank 1" % char(183))
	if card == null:
		print("WP21_P15_LEARN_DIAGNOSTIC missing rank-one card")
		return {}
	_press(card)
	if not await _until(_run, func() -> bool: return queue.rank(POWER) == 1, 45):
		print("WP21_P15_LEARN_DIAGNOSTIC choice was not applied")
		return {}
	var core := _run._floor.module_center(WorldTopology.ANCHORS[0])
	var center := Vector2(core.x, core.y)
	var expected := StarterCombatRules.expanded_distance(BASE_RADIUS, 1)
	for step: int in 220:
		await get_tree().physics_frame
		var view := _run.authority.view_for(PLAYER)
		if view == null or view.defeated or not _run.authority.fault().is_empty():
			return {}
		for cue: StarterCombat.Cue in view.cues:
			if cue.id == STAFF and cue.reach > BASE_RADIUS and is_equal_approx(cue.reach, expected):
				await _capture("expanded-sigil.png")
				return {"rank": queue.rank(POWER), "radius": cue.reach, "base": BASE_RADIUS, "impact": cue.impact}
		if step % 10 == 0:
			var rear := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[1])
			var at := Vector2(view.player.at.x, view.player.at.y)
			var next_group := center + Vector2(_run._followup_direction) * 145.0
			var goal := at.move_toward(rear, 40.0) if rear.is_finite() else next_group
			_move(_run, goal)
	print("WP21_P15_LEARN_DIAGNOSTIC expanded automatic sigil did not appear at tick ",
		_run.authority.next_tick())
	return {}


func _read_back() -> void:
	var args := OS.get_cmdline_user_args()
	var store := ProfileStore.new()
	if args.size() != 3 or store.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold profile and discovery run")
		return
	var catalog := REPLAY_ROSTER.compile()
	var progression := ProfileProgression.open(store, catalog)
	var before := store.checkpoint()
	var proof := SoloStarterRun.replay_discoveries(store, catalog, StringName(args[1]))
	var facts: Array = proof.get("discoveries", [])
	facts = facts.filter(func(fact: Dictionary) -> bool: return fact.get("discovery") == POWER)
	var expected := ProfileProgression.Access.DISCOVERED if args[2] == "discover" else ProfileProgression.Access.OWNED
	var receipt := store.lookup_claim(progression.discovery_claim(POWER))
	if (facts.size() != 1 or receipt.status != ProfileStore.CommitResult.COMMITTED or store.checkpoint() != before
			or expected != progression.access_to(POWER)):
		_fail("cold unchanged replay and personal access")
		return
	_finish("WP21_P15_COLD ", {"fact": facts.front(), "tick": proof["tick"], "digest": receipt.digest,
		"access": int(expected), "balance": _balance(store)}, store)


func _equipment(shell: Node) -> ProfileUpgradePanel:
	_press(shell.get_node("%OpenEquipment"))
	await get_tree().process_frame
	var panel: ProfileUpgradePanel = shell._upgrade_panel
	for index: int in panel._branches.item_count:
		if panel._branches.get_item_metadata(index) == POWER:
			panel._branches.select(index)
			panel._branches.item_selected.emit(index)
			return panel if panel.visible and panel._offer != null else null
	return null


func _candidate(shell: Node, nominate: bool) -> bool:
	_press(shell.get_node("%ChooseCandidates"))
	await get_tree().process_frame
	var editor: RunProgressionPanel = shell._candidate_editor
	if not editor.visible or editor._candidates.is_empty():
		return false
	var present := _select(editor._candidates[0], POWER)
	if present != nominate:
		return false
	var action := "ApplyCandidates" if nominate else "CancelCandidates"
	_press(editor.find_child(action, true, false))
	return not editor.visible


static func _select(control: OptionButton, id: StringName) -> bool:
	for index: int in control.item_count:
		if control.get_item_metadata(index) == id and not control.is_item_disabled(index):
			control.select(index)
			control.item_selected.emit(index)
			return true
	return false


func _start(shell: Node) -> SoloStarterRun:
	_press(shell.get_node("%StartSolo"))
	return shell._solo as SoloStarterRun


func _leave(shell: Node) -> bool:
	_press(_run._end)
	_run = null
	await get_tree().process_frame
	return shell._solo == null


func _press(button: Button) -> void:
	_click(button.get_global_rect().get_center())


static func _balance(store: ProfileStore) -> int:
	return store.balance(ProfileShop.COMMON).native_at_scale(0)


func _finish(marker: String, data: Dictionary, store: ProfileStore) -> void:
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	data["passed"] = clear and _captures_ok and store.close()
	print(marker, JSON.stringify(data))
	get_tree().quit(0 if data["passed"] else 1)
