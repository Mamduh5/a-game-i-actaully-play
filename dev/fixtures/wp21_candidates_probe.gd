extends "res://dev/fixtures/wp21_rune_entry_probe.gd"
## Operate native candidate preparation and inspect the queue it creates.

const CHOSEN: Array[StringName] = [
	&"P01", &"P02", &"P03", &"P04", &"P05", &"P06", &"P07", &"P08", &"P09", &"P10",
]
const EXTENDED := "wp21-owned-power"


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	var editor := (await _open_editor(shell, "wp21-candidates")) as RunProgressionPanel
	if editor == null or editor._candidates.size() != CHOSEN.size():
		_fail("ten slots")
		return
	var options := _items(editor._candidates[0])
	if options.size() != 13 or &"P14" in options or not _all_blank(editor._candidates):
		_fail("fresh eligibility")
		return
	await _capture("wildcards.png")
	if not (await _choose(editor._candidates[0], 1)):
		_fail("normal dropdown")
		return
	var second := editor._candidates[1]
	if not second.is_item_disabled(1) or second.is_item_disabled(0):
		_fail("duplicate selection limit")
		return
	second.set_item_disabled(1, false)
	second.select(1)
	second.item_selected.emit(1)
	var save := editor.find_child("ApplyCandidates", true, false) as Button
	_click(save.get_global_rect().get_center())
	await get_tree().process_frame
	if not editor.visible or not editor._feedback.text.contains("once"):
		_fail("duplicate save accepted")
		return
	_press(KEY_ESCAPE)
	await get_tree().process_frame
	var menu := shell.get_node("%ChooseCandidates") as Button
	if editor.visible or not menu.has_focus():
		_fail("escape")
		return
	_click(menu.get_global_rect().get_center())
	await get_tree().process_frame
	if not _all_blank(editor._candidates):
		_fail("unsaved changes survived")
		return
	for index: int in CHOSEN.size():
		var slot := editor._candidates[index]
		if not (await _choose(slot, _items(slot).find(CHOSEN[index]))):
			_fail("full pool")
			return
	await _capture("filled.png")
	save = editor.find_child("ApplyCandidates", true, false) as Button
	_click(save.get_global_rect().get_center())
	await get_tree().process_frame
	if editor.visible or shell._candidate_pool != CHOSEN:
		_fail("save")
		return
	var start := shell.get_node("%StartSolo") as Button
	_click(start.get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null or editor.is_visible_in_tree():
		_fail("start")
		return
	var seat: StarterEncounter.Seat = run.authority._seats[SoloStarterRun.SEAT]
	var queue: RunRewardQueue = seat.mines._rewards
	if queue._preparation.candidates() != CHOSEN or not queue.ranks().is_empty():
		_fail("prepared pool changed or granted powers early")
		return
	# Feed controlled earning instants through the real seat's reward queue.
	var seen: Dictionary[StringName, bool] = {}
	for tick: int in range(1, 5):
		var offer := queue.read_offer(queue.earn(tick))
		if offer == null or offer.options.size() != RunRewardQueue.ORDINARY_OPTIONS:
			_fail("offer")
			return
		for id: StringName in offer.options:
			if id not in CHOSEN or offer.options[id] != 1:
				_fail("off-pool card")
				return
			seen[id] = true
	if seen.size() != CHOSEN.size() or not queue.ranks().is_empty():
		_fail("offer coverage")
		return
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._solo != null or shell._candidate_pool != CHOSEN or not menu.is_visible_in_tree():
		_fail("return to preparation")
		return
	shell.queue_free()
	await get_tree().process_frame
	if not _seed_ownership():
		_fail("fixture ownership receipt")
		return
	var owned := SHELL.instantiate()
	get_tree().root.add_child(owned)
	await get_tree().process_frame
	editor = (await _open_editor(owned, EXTENDED)) as RunProgressionPanel
	if editor == null or &"P14" not in _items(editor._candidates[0]) or not _all_blank(editor._candidates):
		_fail("personal ownership")
		return
	await _capture("owned.png")
	print("WP21_CANDIDATES ", JSON.stringify({"passed": _captures_ok, "starter_options": options.size() - 1,
		"filled": CHOSEN, "seen": seen.size(), "ranks_at_entry": 0, "duplicate_refused": true,
		"cancel_preserved_pool": true, "owned_tether_available": true}))
	get_tree().quit(0 if _captures_ok else 1)


func _open_editor(shell: Node, id: String) -> RunProgressionPanel:
	var name_field := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	name_field.text = id
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	var menu := shell.get_node("%ChooseCandidates") as Button
	if not menu.visible:
		return null
	_click(menu.get_global_rect().get_center())
	await get_tree().process_frame
	var editor := shell.get_node("CandidateEditor") as RunProgressionPanel
	return editor if editor.visible else null


static func _all_blank(slots: Array[OptionButton]) -> bool:
	for slot: OptionButton in slots:
		if slot.get_selected_metadata() != &"":
			return false
	return true


static func _seed_ownership() -> bool:
	var store := ProfileStore.new()
	if store.open(EXTENDED) != ProfileStore.OpenResult.OPENED:
		return false
	var catalog: DefinitionCatalog = preload("res://src/catalog/starter_roster.tres").compile()
	var progression := ProfileProgression.open(store, catalog)
	var mutation := ProfileMutation.new()
	mutation.id = "fixture/owned-tether"
	mutation.rules = "wp21-candidates-fixture"
	mutation.catalog = String(catalog.revision)
	mutation.claims = [progression.discovery_claim(&"P14"), progression.ownership_claim(&"P14")]
	var receipt := store.commit_confirmed(mutation)
	return store.close() and receipt.status == ProfileStore.CommitResult.COMMITTED


func _fail(stage: String) -> void:
	print("WP21_CANDIDATES ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
