extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Drive a controlled Creator through the normal room and original profile binding.

const TerminalProbe := preload("res://dev/fixtures/wp23_terminal_victory_probe.gd")
const HOST := SharedStarterOpening.HOST
const GUEST := SharedStarterOpening.GUEST
const CREATOR := &"fixture/creator"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() in [5, 6] and args[0] == "cold":
		_cold(args[1], args[2], args[3], args[4], args[5] if args.size() == 6 else "")
		return
	super._ready()


func _after_host_play(authority: StarterEncounter) -> bool:
	var store: ProfileStore = _app._profile
	var run := _panel.ready_binding().run_id
	var check_opening := OS.get_environment("AGIP_WP24_OPENING_WITNESS") == "1"
	if check_opening:
		var original := ProfileOrdinarySession.original_opening(store, String(run),
			String(SoloStarterRun.RULES), String(_app._catalog.revision), 1)
		if original.is_empty() or not authority.matches_shared_opening(original.image):
			return _failed("verify the original shared opening before the arena")
		print("WP24_OPENING_LIVE ", JSON.stringify({"run": run, "operation": original.operation,
			"digest": ProfileMutation.sha256(original.image), "tick": original.tick, "epoch": original.epoch}))
	var floor := authority._floor
	var gate := floor.module_center(WorldTopology.GATEWAY)
	var opening_tick := RunParty.COLLAPSE_TICK
	var waiting_at := authority.next_tick()
	var pending_projectile := authority._objects != null and authority._objects.has_projectile_steps()
	if not await _until(func() -> bool:
			return (authority._kernel.pending_count() == 0
				and (authority._objects == null or not authority._objects.has_projectile_steps())), 2500):
		return _failed("quiet opening boundary")
	print("WP23_VICTORY_STAGED_CLOCK ", JSON.stringify({"entry_tick": waiting_at,
		"settled_tick": authority.next_tick(), "pending_projectile": pending_projectile}))
	if (not floor.geometry().commit_circle_pose(HOST, 0, gate)
			or not TerminalProbe._stage_collapse(authority, opening_tick - 1)):
		return _failed("stage the authored gateway")
	_play._local_sequence += 1
	var command := PlayerCommand.new(PlayerCommand.INTERACT, gate.x, gate.y)
	var intent := RunIntent.new(run, 1, WorldTopology.OVERWORLD, HOST, opening_tick,
		_play._local_sequence, command.action, command)
	var admitted := authority.submit(HOST, intent)
	if (admitted != RunAuthority.Admission.QUEUED or not await _until(func() -> bool:
			return _play._view.realm == RunSetup.FINAL_REALM, 5000)):
		print("WP23_VICTORY_GATEWAY_CUT ", JSON.stringify({"run": run, "admission": admitted,
			"fault": authority.fault(), "activity_fault": authority._activity.fault(),
			"closed": authority.next_tick() - 1, "party": authority.party_statuses(),
			"outcomes": authority.closed_result().get("outcomes", [])}))
		return _failed("enter the final arena through the normal gateway")
	if not await _until(func() -> bool:
		var preparation := authority.arena_preparation(authority._progression)
		return (preparation != null and preparation.remaining_ticks == 0
			and authority.next_tick() % SharedStarterPlay.SNAPSHOT_PERIOD != 0), 18000):
		return _failed("wait for preparation and an off-cadence terminal tick")
	var arena := authority._geometry
	var tick := authority.next_tick()
	var armed := (TerminalProbe._spawn(authority, arena, CREATOR, 155, 5)
		and authority.configure_creator_victory(CREATOR, _app._profile, Quantity.from_count(70),
			Quantity.from_count(5), ProfileShop.COMMON, Quantity.from_count(100))
		and TerminalProbe._strike(authority._kernel, arena, HOST, CREATOR, tick))
	if not armed:
		return _failed("arm and defeat the controlled Creator")
	if not await _until(func() -> bool: return authority._party.terminal == CombatKernel.Terminal.VICTORY, 4000):
		return _failed("settle victory")
	var frontier := store.verified_frontier(String(run))
	var operation := RunVictoryPayout.receipt_id(String(run))
	var receipt := store.lookup(operation)
	var rare: int = store.balance(ProfileShop.RARE).native_at_scale(0)
	if (frontier.get("operation") != operation or frontier.get("tick") != tick
			or receipt.status != ProfileStore.CommitResult.COMMITTED or rare != 5
			or not _report_context(store, String(run), "host")
			or ProfileOrdinarySession.reopen_status(store) != ProfileOrdinarySession.ReopenStatus.CLEAR):
		return _failed("verify committed issuer frontier before displaying victory")
	print("WP23_VICTORY_AUTHORITY ", JSON.stringify({"run": run, "tick": tick, "epoch": frontier.epoch,
		"receipt": operation, "rare": rare, "level": authority._progression.level(), "status": _play._status.text}))
	if not _write("victory-cut", str(tick)):
		return false
	if not _shows_victory() or not await _capture("host-victory.png"):
		return _failed("present the settled host victory")
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("guest-victory")), 12000):
		return _failed("the original guest presents victory and confirms the payout")
	var keys: Array = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join("guest-victory")))
	if keys.size() != 3 or not await _until(func() -> bool: return _acknowledged(store, keys, operation), 5000):
		return _failed("the original issuer confirms receipt of the award")
	print("WP23_VICTORY_ACK ", JSON.stringify({"keys": keys, "issuer": operation}))
	return authority.next_tick() == tick + 1


func _before_guest_exit() -> bool:
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("victory-cut")), 23000):
		return _failed("authority victory cut arrived")
	if not await _until(_shows_victory, 4000):
		print("WP23_VICTORY_MISSED ", JSON.stringify({"tick": _play._view.tick, "status": _play._status.text}))
		return false
	var tick := FileAccess.get_file_as_string(_folder.path_join("victory-cut")).to_int()
	var scope := _play._movement.confirmed_scope()
	if (_play._view.tick != tick or _play._view.realm != RunSetup.FINAL_REALM or scope == null
			or scope.state.tick != tick or scope.state.epoch != _play._view.epoch
			or _play._panel.visible or _play._reward.visible or _play._router.is_processing_input()
			or not await _capture("guest-victory.png")):
		return _failed("matching terminal view and final movement baseline")
	var baseline := scope.state.baseline
	var request := PackedByteArray()
	request.resize(16)
	if not _play._room.send_game(ReplicationMessage.pack(ReplicationMessage.Kind.RESYNC, request), true):
		return _failed("ask the authenticated authority for a full baseline")
	if not await _until(func() -> bool:
		var current := _play._movement.confirmed_scope()
		return current != null and current.state.baseline > baseline and current.state.tick == tick and _shows_victory(), 5000):
		return _failed("same settled victory after resync")
	var store: ProfileStore = _app._profile
	if not await _until(func() -> bool: return store.balance(ProfileShop.RARE).native_at_scale(0) == 5, 5500):
		return _failed("original recipient applied the rare payout")
	var run := String(_panel.ready_binding().run_id)
	var keys := _victory_keys(store.grant_binding(run, store.identity()), RunVictoryPayout.receipt_id(run))
	if (keys.size() != 3 or not await _until(func() -> bool: return _applied(store, keys), 5000)
			or not _report_context(store, run, "guest") or not _write("guest-victory", JSON.stringify(keys))):
		return false
	print("WP23_VICTORY_GUEST ", JSON.stringify({"tick": tick, "epoch": _play._view.epoch, "keys": keys,
		"baseline": baseline, "resync_baseline": _play._movement.confirmed_scope().state.baseline,
		"rare": store.balance(ProfileShop.RARE).native_at_scale(0)}))
	return await _until(func() -> bool: return _play._host_finished, 8500) and _shows_victory()


func _shows_victory() -> bool:
	return _play._view.terminal == CombatKernel.Terminal.VICTORY and _play._status.text.ends_with("\nVictory")


func _failed(step: String) -> bool:
	print("WP23_VICTORY_FAILED ", step, " ", _play._status.text)
	return false


static func _victory_keys(binding: ProfileGrant.Binding, operation: String) -> Array[String]:
	var keys: Array[String] = []
	if binding == null:
		return keys
	var fields := binding.fields()
	for account: String in [ProfileShop.COMMON, ProfileShop.RARE]:
		keys.append(ProfileGrant._identity([fields[4], fields[0], operation, str(ProfileGrant.Kind.CURRENCY),
			account, fields[3], fields[5]]))
	keys.append(ProfileGrant._identity([fields[4], fields[0], operation, str(ProfileGrant.Kind.VICTORY_CONTEXT),
		ProfileGrant.VICTORY_CONTEXT_ID, fields[3], fields[5]]))
	return keys


static func _acknowledged(store: ProfileStore, keys: Array, operation: String) -> bool:
	for key: String in keys:
		var grant := store.grant(key)
		var acknowledgement: Variant = grant.get("ack_op")
		if grant.get("issue_op") != operation or not acknowledgement is String or acknowledgement.is_empty():
			return false
		if store.lookup(acknowledgement).status != ProfileStore.CommitResult.COMMITTED:
			return false
	return true


static func _applied(store: ProfileStore, keys: Array) -> bool:
	for key: String in keys:
		if store.lookup("apply/" + key).status != ProfileStore.CommitResult.COMMITTED:
			return false
	return true


static func _report_context(store: ProfileStore, run: String, role: String) -> bool:
	var context := RunVictoryPayout.shared_victory_context(store, run)
	print("WP21_SHARED_VICTORY_CONTEXT ", JSON.stringify({"profile": store.identity(), "run": run,
		"role": role, "record": context}))
	return (context.get("party_size") == 2 and context.get("challenge") == &"normal"
		and context.get("hero") == (&"H01" if role == "host" else &"H03")
		and context.get("weapon") == (&"W01" if role == "host" else &"W02")
		and context.get("world_ticks") == RunParty.COLLAPSE_TICK and context.get("arena_ticks", 0) >= 600
		and context.get("powers") is Array and context["powers"].size() == 1
		and context["powers"][0][1] == 1)


func _cold(profile: String, run: String, recipient: String, role: String, capture_root: String) -> void:
	_app = SHELL.instantiate()
	get_tree().root.add_child(_app)
	await get_tree().process_frame
	_app.get_node("%ProfileName").text = profile
	_press(_app.get_node("%OpenProfile"))
	await get_tree().process_frame
	var store: ProfileStore = _app._profile
	if store == null:
		get_tree().quit(1)
		return
	var operation := RunVictoryPayout.receipt_id(run)
	var keys := _victory_keys(store.grant_binding(run, recipient), operation)
	var common: int = store.balance(ProfileShop.COMMON).native_at_scale(0)
	var rare: int = store.balance(ProfileShop.RARE).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := keys.size() == 3 and common >= 170 and rare == 5 and clear
	passed = passed and _report_context(store, run, role)
	if role == "host":
		passed = passed and _acknowledged(store, keys, operation) and store.verified_frontier(run).get("operation") == operation
		if passed and OS.get_environment("AGIP_WP24_OPENING_WITNESS") == "1":
			passed = await _verify_cold_opening(store, run, recipient)
	else:
		passed = passed and _applied(store, keys)
	if not capture_root.is_empty():
		passed = passed and await _inspect_cold_record(store, run, role, capture_root)
	print("WP23_VICTORY_COLD ", JSON.stringify({"profile": profile, "role": role,
		"keys": keys, "common": common, "rare": rare, "clear": clear, "passed": passed}))
	_app.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if passed and store.open_connection_id() == 0 else 1)


func _inspect_cold_record(store: ProfileStore, run: String, role: String, capture_root: String) -> bool:
	var context := RunVictoryPayout.shared_victory_context(store, run)
	var head := store.checkpoint()
	_press(_app.get_node("%OpenCodex"))
	await get_tree().process_frame
	var panel: ProfileCodexPanel = _app.get_node("ProfileCodex")
	if not panel.visible:
		return false
	var tab := panel._tabs.get_tab_rect(panel._record_tab)
	for pressed: bool in [true, false]:
		var input := InputEventMouseButton.new()
		input.position = panel._tabs.get_global_transform() * tab.get_center()
		input.global_position = input.position
		input.pressed = pressed
		input.button_index = MOUSE_BUTTON_LEFT
		get_viewport().push_input(input, true)
	await get_tree().process_frame
	var names := SoloStarterRun.DISPLAY_NAMES.display_names
	var power: Array = context["powers"][0]
	var world := RunClockDisplay.elapsed(context["world_ticks"])
	var arena := RunClockDisplay.elapsed(context["arena_ticks"])
	var title := "%s · %s" % [names[context["hero"]], names[context["weapon"]]]
	var status := "Co-op victory · 2 players · Normal Mode · Level %d" % context["level"]
	var details := "World time · %s\nFinal arena time · %s\n%s · Rank 1" % [world, arena, names[power[0]]]
	var first_victory: bool = panel.get_node("Content/Header/Title").text == "Codex · First victory earned"
	var passed := (panel._entries.item_count == 1 and panel._title.text == title and panel._status.text == status
		and panel._requirements.text == details and first_victory)
	await RenderingServer.frame_post_draw
	var captured := (get_viewport().get_texture().get_image().save_png(
		capture_root.path_join(role + "-cold-codex.png")) == OK)
	_press(panel._back)
	await get_tree().process_frame
	var unchanged := head == store.checkpoint()
	passed = passed and captured and not panel.visible and _app.get_node("Layout").visible and unchanged
	print("WP21_SHARED_CODEX_RECORD ", JSON.stringify({"role": role, "profile": store.identity(),
		"count": panel._entries.item_count, "title": panel._title.text, "status": panel._status.text,
		"details": panel._requirements.text, "first_victory": first_victory, "unchanged": unchanged, "passed": passed}))
	return passed


func _verify_cold_opening(store: ProfileStore, run: String, guest: String) -> bool:
	var catalog := preload("res://src/catalog/starter_roster.tres").compile()
	var generation: int = store.checkpoint().generation
	var protector := ProfileWindowsProtection.new(get_tree())
	var custody := ProfileIdentityCustody.bind(store, protector.protect, protector.unprotect)
	if custody == null:
		return false
	var identity := await custody.open_identity(0, 0, false)
	if identity == null:
		return false
	var original := ProfileOrdinarySession.original_opening(store, run,
		String(SoloStarterRun.RULES), String(catalog.revision), 1)
	var terminal := store.verified_frontier(run)
	var rebuilt := SharedStarterOpening.rebuild_for_replay(store, catalog, StringName(run), guest, identity.signing_key())
	if original.is_empty() or rebuilt == null:
		return false
	var closed: bool = (rebuilt.next_tick() == 1 and rebuilt.matches_shared_opening(original.image)
		and rebuilt.view_for(HOST) == null and not rebuilt.begin_ordinary_session(store) and not rebuilt.close_tick())
	var preserved: bool = store.verified_frontier(run) == terminal and store.checkpoint().generation == generation
	print("WP24_OPENING_COLD ", JSON.stringify({"run": run, "operation": original.operation,
		"digest": ProfileMutation.sha256(original.image), "tick": original.tick, "epoch": original.epoch,
		"terminal": terminal.operation, "terminal_epoch": terminal.epoch, "terminal_tick": terminal.tick,
		"closed": closed, "preserved": preserved}))
	return closed and preserved and terminal.epoch == 2 and terminal.tick > original.tick
