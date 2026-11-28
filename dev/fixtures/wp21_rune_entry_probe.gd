extends "res://dev/fixtures/wp23_solo_entry_probe.gd"
## Verify the actual profile screen and the effect of a frozen rune selection.


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var input := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	var start := shell.get_node("%StartSolo") as Button
	var first := shell.get_node("%FirstRune") as OptionButton
	var second := shell.get_node("%SecondRune") as OptionButton
	input.text = "wp21-runes"
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	if (not first.is_visible_in_tree() or not second.is_visible_in_tree()
			or _items(first) != [&"", &"R01", &"R02", &"R03"] or _items(first) != _items(second)
			or first.get_selected_metadata() != &"" or second.get_selected_metadata() != &""):
		_fail("profile rune choices")
		return
	await _capture("empty.png")
	var force := _items(second).find(&"R03")
	if not (await _choose(second, force)):
		_fail("second-slot dropdown input")
		return
	if not first.is_item_disabled(force):
		_fail("duplicate was available in first slot")
		return
	_click(start.get_global_rect().get_center())
	var single := shell._solo as SoloStarterRun
	if single == null:
		_fail("single rune in second slot")
		return
	var single_seat: StarterEncounter.Seat = single.authority._seats[SoloStarterRun.SEAT]
	if not single_seat.combat._force_equipped or single_seat.combat._bleed_equipped or single_seat.combat._lightning_equipped:
		_fail("single frozen rune")
		return
	_click(single._end.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._solo != null or second.get_selected_metadata() != &"R03":
		_fail("return retains selection")
		return
	# Force a duplicate through the test driver as an opposing control.
	first.set_item_disabled(force, false)
	first.select(force)
	first.item_selected.emit(force)
	var generation: int = shell._profile.checkpoint().generation
	_click(start.get_global_rect().get_center())
	var status := shell.get_node("%ProfileStatus") as Label
	if (shell._solo != null or shell._starting != null or shell._profile.checkpoint().generation != generation
			or not status.text.contains("different runes")):
		_fail("duplicate reached the run boundary")
		return
	await _capture("duplicate.png")
	var bleed := _items(first).find(&"R01")
	if not (await _choose(first, bleed, "choices.png")):
		_fail("first-slot dropdown input")
		return
	if status.text.contains("different runes") or not second.is_item_disabled(bleed):
		_fail("selection did not recover")
		return
	await _capture("equipped.png")
	_click(start.get_global_rect().get_center())
	var paired := shell._solo as SoloStarterRun
	if paired == null or not (await _reached_combat(paired)):
		_fail("paired rune gameplay")
		return
	await _capture("combat.png")
	_click(paired._end.get_global_rect().get_center())
	await get_tree().process_frame
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clean := ProfileOrdinarySession.reopen_status(shell._profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := _captures_ok and shell._solo == null and clean and balance == 3
	print("WP21_RUNES ", JSON.stringify({"passed": passed, "empty_slots": true, "single_force": true,
		"duplicate_refused": true, "bleed_and_force_hit": true, "balance": balance}))
	get_tree().quit(0 if passed else 1)


func _reached_combat(run: SoloStarterRun) -> bool:
	const SECOND := &"starter/second"
	var authority := run.authority
	var view := authority.view_for(SoloStarterRun.SEAT)
	var target: RealmSweep.Point
	for foe: StarterEncounter.Fighter in view.others:
		if foe.id == SECOND:
			target = foe.at
	if target == null:
		return false
	_click(run._stage.to_global(Vector2(target.x, target.y)), MOUSE_BUTTON_RIGHT)
	var deadline := authority.next_tick() + 155
	while authority.next_tick() < deadline and authority.fault().is_empty():
		await get_tree().physics_frame
		for outcome: Dictionary in authority.closed_result().get("outcomes", []):
			if outcome.get("family") == &"W01" and outcome.get("target") == SECOND:
				var bleed: CombatBleedLedger = authority._kernel._bleeds.get(SECOND)
				return (outcome.get("pushed", false) and bleed != null and bleed.stack_count() == 1
					and authority.movement_acknowledgement(SoloStarterRun.SEAT) >= 1)
	return false


static func _items(slot: OptionButton) -> Array[StringName]:
	var ids: Array[StringName] = []
	for index: int in slot.item_count:
		ids.append(slot.get_item_metadata(index))
	return ids


func _choose(slot: OptionButton, index: int, capture: String = "") -> bool:
	_click(slot.get_global_rect().get_center())
	await get_tree().process_frame
	var menu := slot.get_popup()
	if not menu.visible:
		return false
	if not capture.is_empty():
		await _capture(capture)
	for attempt: int in slot.item_count + 1:
		if menu.get_focused_item() == index:
			_press(KEY_ENTER)
			await get_tree().process_frame
			return not menu.visible and slot.selected == index
		_press(KEY_DOWN)
		await get_tree().process_frame
	return false


static func _press(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()


func _fail(stage: String) -> void:
	print("WP21_RUNES ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
