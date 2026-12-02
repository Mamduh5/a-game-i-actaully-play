extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Controlled Collapse boundary with normal shell input for every movement and interaction.

var _run: SoloStarterRun


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var name_input := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	var start := shell.get_node("%StartSolo") as Button
	name_input.text = PROFILE_ID
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	_click(start.get_global_rect().get_center())
	_run = shell._solo as SoloStarterRun
	if _run == null:
		_fail("start solo")
		return
	var rear := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[1])
	if rear == Vector2.INF:
		_fail("opening foe")
		return
	_move(_run, rear)
	if not await _until(_run, _run.opening_encounter_cleared, 300):
		_fail("clear opening")
		return
	var view := _run.authority.view_for(PLAYER)
	var current := _run._floor.module_at(view.player.at)
	var route := _run._floor.route(current, WorldTopology.GATEWAY)
	if route.size() < 2:
		_fail("overworld route")
		return
	var gate := _point(_run._floor.module_center(WorldTopology.GATEWAY))
	var before_gate := _point(_run._floor.module_center(route[-2]))
	var direction := (before_gate - gate).normalized()
	var far := gate + direction * 52
	var near := gate + direction * 19
	for index: int in route.size() - 1:
		if not await _walk_to(_point(_run._floor.module_center(route[index]))):
			_fail("walk %s" % route[index])
			return
	if not await _walk_to(near) or not await _interact(gate):
		_fail("walk approach and early interaction")
		return
	var early := _run.authority.view_for(PLAYER)
	if early.gateway != null or early.realm != WorldTopology.OVERWORLD or not await _walk_to(far):
		_fail("early gate fence")
		return
	if not _stage_collapse_clock(RunParty.COLLAPSE_TICK - 1):
		_fail("controlled clock")
		return
	if not await _until(_run, func() -> bool: return _run.authority.view_for(PLAYER).gateway != null, 4):
		_fail("Collapse reveal")
		return
	var reveal := _run.authority.view_for(PLAYER)
	if (reveal.tick != RunParty.COLLAPSE_TICK or not _run._collapse_map.visible
			or _point(reveal.gateway) != gate or _run._collapse_map._links.size() != 3):
		_fail("revealed map")
		return
	await _capture("collapse.png")
	if not await _interact(gate) or _run.authority.view_for(PLAYER).realm != WorldTopology.OVERWORLD:
		_fail("out of reach refusal")
		return
	if not await _walk_to(near):
		_fail("gate approach after Collapse")
		return
	await _capture("gateway.png")
	var before := _run.authority.view_for(PLAYER)
	if not await _interact(gate):
		_fail("gateway interaction")
		return
	var entry := _run.authority.view_for(PLAYER)
	var prep := entry.preparation
	if (entry.realm != RunSetup.FINAL_REALM or entry.epoch != 2 or prep == null or prep.entered_at != entry.tick
			or prep.remaining_ticks != 600 or entry.gateway != null or _run._collapse_map.visible
			or entry.player.hp.compare(before.player.hp) != 0 or not entry.threats.is_empty()
			or _point(entry.player.at) != Vector2(128, 128)):
		_fail("settled arrival")
		return
	var inputs := _run.authority.closed_input_frame()
	var interactions: Array = inputs.get("accepted", []).filter(func(intent: Dictionary) -> bool:
		return intent.get("action") == PlayerCommand.INTERACT and intent.get("realm") == before.realm)
	if (inputs.get("run") != _run._setup.run_id or inputs.get("epoch") != before.epoch or inputs.get("tick") != entry.tick
			or interactions.size() != 1 or interactions[0].get("seat") != PLAYER
			or inputs.get("watermarks", {}).get(PLAYER, [0])[0] < interactions[0].get("sequence", 0)):
		_fail("original gateway input boundary")
		return
	print("WP21_ADMISSION_FRAME ", JSON.stringify({"passed": true, "input_epoch": inputs["epoch"],
		"published_epoch": entry.epoch, "tick": entry.tick, "command": interactions[0]["action"],
		"realm": interactions[0]["realm"], "sequence": str(interactions[0]["sequence"])}))
	await _capture("preparation.png")
	if not await _walk_to(Vector2(158, 128)):
		_fail("arena movement")
		return
	var remaining: Array[int] = []
	for tick: int in range(prep.ready_at - 1, prep.ready_at + 2):
		if not await _until(_run, func() -> bool: return _run.authority.next_tick() > tick, 610):
			_fail("preparation deadline")
			return
		var sample := _run.authority.view_for(PLAYER)
		if sample.tick != tick or sample.preparation == null:
			_fail("preparation sample")
			return
		remaining.append(sample.preparation.remaining_ticks)
	await _capture("ready.png")
	var arena_at := _position()
	_click(_run._end.get_global_rect().get_center())
	_run = null
	await get_tree().process_frame
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var passed: bool = (_captures_ok and shell._solo == null and remaining == [1, 0, 0]
		and balance in [6, 9, 12] and arena_at.distance_to(Vector2(158, 128)) < 0.01)
	print("WP25_LIVE_GATE ", JSON.stringify({"passed": passed, "reveal_tick": reveal.tick, "early_refused": true,
		"far_refused": true, "entry_tick": prep.entered_at, "deadline": prep.ready_at, "remaining": remaining,
		"epoch": entry.epoch, "arena_position": [arena_at.x, arena_at.y], "balance": balance,
		"gateway": [gate.x, gate.y], "walked_modules": route}))
	get_tree().quit(0 if passed else 1)


func _stage_collapse_clock(tick: int) -> bool:
	var encounter := _run.authority
	if (encounter.has_unpublished_tick() or encounter._kernel.pending_count() != 0
			or encounter._kernel.advance_survival(CombatInstant.at_tick(tick)).result != CombatKernel.Result.CLOSED):
		return false
	encounter._closed_tick = tick
	encounter._party._tick = tick
	encounter._activity._tick = tick
	var seat: StarterEncounter.Seat = encounter._seats[PLAYER]
	seat.combat._last_tick = tick
	seat.orbit._last_tick = tick
	seat.familiar._last_tick = tick
	seat.mines._last_tick = tick
	seat.lance._last_tick = tick
	seat.shard._last_tick = tick
	seat.tether._last_tick = tick
	return true


func _walk_to(destination: Vector2) -> bool:
	for _step: int in 5:
		var here := _position()
		if here.distance_to(destination) < 0.15:
			return true
		var waypoint := here + (destination - here).limit_length(72)
		_move(_run, waypoint)
		if not await _until(_run, func() -> bool: return _position().distance_to(waypoint) < 0.15, 110):
			return false
	return _position().distance_to(destination) < 0.15


func _interact(at: Vector2) -> bool:
	var cursor := InputEventMouseMotion.new()
	cursor.position = _run._stage.to_global(at)
	get_viewport().push_input(cursor, true)
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_E
		key.pressed = pressed
		get_viewport().push_input(key, true)
	var encounter := _run.authority
	var tick := encounter.next_tick()
	if not await _until(_run, func() -> bool: return encounter.next_tick() > tick, 4):
		return false
	for accepted: Dictionary in encounter.closed_result().accepted:
		if accepted.action == PlayerCommand.INTERACT:
			return true
	return false


func _position() -> Vector2:
	return _point(_run.authority.view_for(PLAYER).player.at)


static func _point(at: RealmSweep.Point) -> Vector2:
	return Vector2(at.x, at.y)


func _read_back() -> void:
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold profile")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var closed := profile.close()
	var passed := balance in [6, 9, 12] and clear and closed
	print("WP25_LIVE_GATE_READ ", JSON.stringify({"passed": passed, "balance": balance, "clear": clear}))
	get_tree().quit(0 if passed else 1)


func _fail(stage: String) -> void:
	if is_instance_valid(_run):
		var encounter := _run.authority
		print("WP25_LIVE_GATE_FAULT ", JSON.stringify({"stage": stage, "next_tick": encounter.next_tick(),
			"fault": encounter.fault(), "view": str(_position()) if encounter.view_for(PLAYER) != null else "pending"}))
	else:
		print("WP25_LIVE_GATE_FAULT ", JSON.stringify({"stage": stage}))
	get_tree().quit(1)
