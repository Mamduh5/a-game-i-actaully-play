extends "res://dev/fixtures/wp23_solo_entry_probe.gd"
## Open the production Codex with viewport input and two isolated profiles.

const FRESH := "wp21-codex-fresh"
const ESTABLISHED := "wp21-codex-established"


func _exercise() -> void:
	if "live-recipes" in OS.get_cmdline_user_args():
		await _live_recipes()
		return
	var fresh := SHELL.instantiate()
	get_tree().root.add_child(fresh)
	await get_tree().process_frame
	if not (await _open_view(fresh, FRESH)):
		_fail("fresh entry")
		return
	var panel := fresh.get_node("ProfileCodex") as ProfileCodexPanel
	await _select_tab(panel._tabs, 4)
	if panel._entries.item_count != 0 or panel._title.text != "No recipes discovered.":
		_fail("unknown recipes shown")
		return
	await _capture("recipes.png")
	await _select_tab(panel._tabs, 2)
	if _rune_ids(panel._entries) != [&"R01", &"R02", &"R03"] or panel._status.text != "Starter":
		_fail("unknown runes shown")
		return
	_click(panel._back.get_global_rect().get_center())
	await get_tree().process_frame
	if panel.visible or not fresh.get_node("%StartSolo").is_visible_in_tree():
		_fail("back did not restore preparation")
		return
	fresh.queue_free()
	await get_tree().process_frame
	if not _establish_profile():
		_fail("established receipt")
		return
	var established := SHELL.instantiate()
	get_tree().root.add_child(established)
	await get_tree().process_frame
	if not (await _open_view(established, ESTABLISHED)):
		_fail("established entry")
		return
	panel = established.get_node("ProfileCodex") as ProfileCodexPanel
	var profile: ProfileStore = established._profile
	var generation: int = profile.checkpoint().generation
	await _select_tab(panel._tabs, 2)
	if _rune_ids(panel._entries) != [&"R01", &"R02", &"R03", &"R04", &"R05"]:
		_fail("earned runes absent")
		return
	_click(panel._entries.get_global_position() + Vector2(18.0, 19.0))
	for row: int in 3:
		_press(KEY_DOWN)
		await get_tree().process_frame
	if panel._title.text != "Flame" or panel._status.text != "Discovered · Ownership required":
		_fail("discovery was treated as ownership")
		return
	await _capture("discovered.png")
	_press(KEY_DOWN)
	await get_tree().process_frame
	if panel._title.text != "Frost" or panel._status.text != "Owned":
		_fail("ownership was not shown")
		return
	await _capture("owned.png")
	_press(KEY_ESCAPE)
	await get_tree().process_frame
	var rune := established.get_node("%FirstRune") as OptionButton
	var available: Array[StringName] = []
	for option: int in rune.item_count:
		available.append(rune.get_item_metadata(option))
	var saved := profile.checkpoint()
	var menu := established.get_node("%OpenCodex") as Button
	var passed: bool = (_captures_ok and not panel.visible and rune.is_visible_in_tree()
		and menu.has_focus() and established._starting == null
		and saved.generation == generation and rune.get_selected_metadata() == &""
		and available == [&"", &"R01", &"R02", &"R03", &"R05"])
	await _capture("preparation.png")
	passed = passed and _captures_ok
	print("WP21_CODEX ", JSON.stringify({"passed": passed, "unknown_recipes": 0,
		"fresh_runes": 3, "established_runes": 5, "discovered_flame": true, "owned_frost": true,
		"prepared_options": available, "generation_unchanged": saved.generation == generation}))
	get_tree().quit(0 if passed else 1)


func _live_recipes() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var profile_name := shell.get_node("%ProfileName") as LineEdit
	profile_name.text = "wp21-live-recipes"
	_click((shell.get_node("%OpenProfile") as Button).get_global_rect().get_center())
	await get_tree().process_frame
	_click((shell.get_node("%StartSolo") as Button).get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null:
		_fail("solo preparation")
		return
	var generation: int = shell._profile.checkpoint().generation
	var tick := run.authority.next_tick()
	_click(run._recipes_button.get_global_rect().get_center())
	await get_tree().process_frame
	var panel := run._recipes
	if (panel == null or not panel.is_visible_in_tree() or panel._entries.visible or panel._tabs.visible
			or panel._title.text != "No recipes discovered." or panel._requirements.text != ""):
		_fail("personal recipe visibility")
		return
	var seat := SoloStarterRun.SEAT
	var serial := run._sequence
	var inside := panel.get_global_rect().get_center()
	_click(inside)
	_click(inside, MOUSE_BUTTON_RIGHT)
	for frame: int in 3:
		await get_tree().physics_frame
	if run._sequence != serial or run.authority.next_tick() <= tick or not run.authority.view_for(seat).manual_ready:
		_fail("panel clicks or clock")
		return
	await _capture("live-recipes.png")
	var from := run.authority.view_for(seat).player.at
	var ground := run._stage.to_global(Vector2(from.x - 50.0, from.y))
	if panel.get_global_rect().has_point(ground):
		_fail("ground covered")
		return
	_click(ground, MOUSE_BUTTON_RIGHT)
	for frame: int in 8:
		await get_tree().physics_frame
	if (run.authority.movement_acknowledgement(seat) <= 0 or run.authority.view_for(seat).player.at.x >= from.x
			or not panel.visible or shell._profile.checkpoint().generation != generation):
		_fail("ground movement or stored knowledge")
		return
	_click(panel._back.get_global_rect().get_center())
	await get_tree().process_frame
	if panel.visible or not run._recipes_button.has_focus():
		_fail("return to run")
		return
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var passed: bool = shell._solo == null and _captures_ok and (shell.get_node("%StartSolo") as Button).is_visible_in_tree()
	print("WP21_LIVE_RECIPES ", JSON.stringify({"passed": passed, "unknown_recipes": 0,
		"clock_advanced": true, "panel_commands": 0, "ground_moved": true, "inspection_writes": 0}))
	get_tree().quit(0 if passed else 1)


func _open_view(shell: Node, id: String) -> bool:
	var menu := shell.get_node("%OpenCodex") as Button
	if menu.is_visible_in_tree():
		return false
	var name_field := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	name_field.text = id
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	if not menu.is_visible_in_tree():
		return false
	_click(menu.get_global_rect().get_center())
	await get_tree().process_frame
	return shell.get_node("ProfileCodex").is_visible_in_tree() and not menu.is_visible_in_tree()


func _select_tab(tabs: TabBar, index: int) -> void:
	_click(tabs.get_global_position() + tabs.get_tab_rect(index).get_center())
	await get_tree().process_frame


static func _rune_ids(list: ItemList) -> Array[StringName]:
	var ids: Array[StringName] = []
	for index: int in list.item_count:
		ids.append(list.get_item_metadata(index))
	return ids


static func _establish_profile() -> bool:
	var store := ProfileStore.new()
	if store.open(ESTABLISHED) != ProfileStore.OpenResult.OPENED:
		return false
	var catalog: DefinitionCatalog = preload("res://src/catalog/starter_roster.tres").compile()
	var progression := ProfileProgression.open(store, catalog)
	var mutation := ProfileMutation.new()
	mutation.id = "fixture/codex-discovery-and-ownership"
	mutation.rules = "wp21-codex-fixture"
	mutation.catalog = String(catalog.revision)
	mutation.claims = [progression.discovery_claim(&"R04"), progression.discovery_claim(&"R05"),
		progression.ownership_claim(&"R05")]
	var receipt := store.commit_confirmed(mutation)
	return store.close() and receipt.status == ProfileStore.CommitResult.COMMITTED


static func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func _fail(stage: String) -> void:
	print("WP21_CODEX ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
