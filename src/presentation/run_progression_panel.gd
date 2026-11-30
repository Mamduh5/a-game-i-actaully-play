class_name RunProgressionPanel
extends PanelContainer
## Ordinary GUI controls for preparing a seat and choosing a frozen reward.
## The run owner binds these requests and decides when to publish the result.

signal preparation_requested(preparation: RunPreparation)
signal candidates_saved(candidates: Array[StringName])
signal choice_requested(ordinal: int, id: StringName)
signal compensation_requested(ordinal: int)
signal offer_requested(ordinal: int)
signal dismissed

var _catalog: DefinitionCatalog
var _unlocked: Dictionary[StringName, bool] = {}
var _names: Dictionary[StringName, String] = {}
var _content: VBoxContainer
var _feedback: Label
var _hero: OptionButton
var _weapon: OptionButton
var _runes: Array[OptionButton] = []
var _candidates: Array[OptionButton] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = 320.0
	var margins := MarginContainer.new()
	for direction: String in ["left", "right", "top", "bottom"]:
		margins.add_theme_constant_override("margin_" + direction, 14)
	add_child(margins)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 8)
	margins.add_child(_content)


func show_preparation(catalog: DefinitionCatalog, unlocked: Dictionary[StringName, bool],
		display_names: Dictionary[StringName, String]) -> void:
	_catalog = catalog
	_unlocked = unlocked.duplicate()
	_names = display_names.duplicate()
	_clear("Prepare for the run")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 280.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var fields := VBoxContainer.new()
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(fields)
	_hero = _picker(fields, "Hero", CatalogEntry.Kind.HERO)
	_weapon = _picker(fields, "Weapon", CatalogEntry.Kind.WEAPON)
	for slot: int in RunPreparation.RUNE_SLOTS:
		_runes.append(_picker(fields, "Rune %d" % (slot + 1), CatalogEntry.Kind.RUNE, "Empty"))
	for slot: int in RunPreparation.CANDIDATE_SLOTS:
		_candidates.append(_picker(fields, "Candidate %d" % (slot + 1), CatalogEntry.Kind.POWER, "Wildcard"))
	var confirm := Button.new()
	confirm.text = "Confirm preparation"
	confirm.disabled = _hero.item_count == 0 or _weapon.item_count == 0
	confirm.pressed.connect(_request_preparation)
	_content.add_child(confirm)
	_add_feedback()
	show()


func edit_candidates(catalog: DefinitionCatalog, unlocked: Dictionary[StringName, bool],
		display_names: Dictionary[StringName, String], current: Array[StringName]) -> void:
	_catalog = catalog
	_unlocked = unlocked.duplicate()
	_names = display_names.duplicate()
	_clear("Candidate powers", 26)
	var hint := Label.new()
	hint.text = "Choose powers you want to see in rewards. Wildcards leave room for other eligible powers."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var slots := GridContainer.new()
	slots.columns = 2
	slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots.add_theme_constant_override("h_separation", 18)
	slots.add_theme_constant_override("v_separation", 8)
	scroll.add_child(slots)
	for index: int in RunPreparation.CANDIDATE_SLOTS:
		var picker := _picker(slots, "Slot %d" % (index + 1), CatalogEntry.Kind.POWER, "Wildcard")
		picker.custom_minimum_size.y = 36.0
		for option: int in picker.item_count:
			if picker.get_item_metadata(option) == current[index]:
				picker.select(option)
				break
		picker.item_selected.connect(_update_candidate_limits)
		_candidates.append(picker)
	_add_feedback()
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 10)
	_content.add_child(actions)
	var back := Button.new()
	back.name = "CancelCandidates"
	back.text = "Cancel"
	back.pressed.connect(dismissed.emit)
	actions.add_child(back)
	var apply := Button.new()
	apply.name = "ApplyCandidates"
	apply.text = "Save choices"
	apply.pressed.connect(_save_candidates)
	actions.add_child(apply)
	_update_candidate_limits()
	show()
	_candidates[0].grab_focus()


func _update_candidate_limits(_index: int = 0) -> void:
	var selections := _candidate_choices()
	for picker: OptionButton in _candidates:
		for option: int in range(1, picker.item_count):
			var id: StringName = picker.get_item_metadata(option)
			picker.set_item_disabled(option, option != picker.selected and id in selections)
	show_feedback("")


func _save_candidates() -> void:
	var choices := _candidate_choices()
	var seen: Dictionary[StringName, bool] = {}
	for id: StringName in choices:
		if id.is_empty():
			continue
		if seen.has(id):
			show_feedback("Choose each power once or leave a slot as Wildcard.")
			return
		seen[id] = true
	candidates_saved.emit(choices)


func _candidate_choices() -> Array[StringName]:
	var choices: Array[StringName] = []
	for slot: OptionButton in _candidates:
		choices.append(slot.get_selected_metadata())
	return choices


func show_offer(offer: RunRewardQueue.Offer, display_names: Dictionary[StringName, String],
		pending: Array[int] = []) -> void:
	if offer == null:
		return
	_names = display_names.duplicate()
	_clear("Reward %d" % offer.ordinal if pending.is_empty() else "Power reward")
	if pending.size() > 1:
		var picker := OptionButton.new()
		for ordinal: int in pending:
			picker.add_item("Reward %d" % ordinal)
		picker.select(pending.find(offer.ordinal))
		picker.item_selected.connect(func(index: int) -> void: offer_requested.emit(pending[index]))
		_content.add_child(picker)
	var first: Button
	for id: StringName in offer.options:
		var option := Button.new()
		option.text = _option_text(offer, id)
		option.pressed.connect(choice_requested.emit.bind(offer.ordinal, id))
		_content.add_child(option)
		if first == null:
			first = option
	if offer.options.is_empty():
		var compensation := Button.new()
		compensation.text = "Claim compensation"
		compensation.pressed.connect(compensation_requested.emit.bind(offer.ordinal))
		_content.add_child(compensation)
		first = compensation
	var later := Button.new()
	later.text = "Choose later"
	later.pressed.connect(dismissed.emit)
	_content.add_child(later)
	_add_feedback()
	show()
	first.grab_focus()


func show_feedback(message: String) -> void:
	if _feedback != null:
		_feedback.text = message
		_feedback.visible = not message.is_empty()


func _clear(title: String, font_size: int = 20) -> void:
	for old: Node in _content.get_children():
		_content.remove_child(old)
		old.queue_free()
	_runes.clear()
	_candidates.clear()
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", font_size)
	_content.add_child(heading)


func _add_feedback() -> void:
	_feedback = Label.new()
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.hide()
	_content.add_child(_feedback)


func _picker(parent: Container, label: String, kind: CatalogEntry.Kind, blank: String = "") -> OptionButton:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	var title := Label.new()
	title.custom_minimum_size.x = 100.0
	title.text = label
	row.add_child(title)
	var picker := OptionButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(picker)
	if not blank.is_empty():
		picker.add_item(blank)
		picker.set_item_metadata(0, &"")
	for id: StringName in RunPreparation.available(_catalog, kind, _unlocked):
		picker.add_item(_display(id))
		picker.set_item_metadata(picker.item_count - 1, id)
	if picker.item_count > 0:
		picker.select(0)
	return picker


func _request_preparation() -> void:
	var runes: Array[StringName] = []
	for slot: OptionButton in _runes:
		runes.append(slot.get_selected_metadata())
	var result := RunPreparation.select(_catalog, _hero.get_selected_metadata(), _weapon.get_selected_metadata(),
		runes, _candidate_choices(), _unlocked)
	if result == null:
		show_feedback("Choose different runes and powers for the filled slots.")
		return
	preparation_requested.emit(result)


func _option_text(offer: RunRewardQueue.Offer, id: StringName) -> String:
	if id == offer.evolution:
		return "%s · Evolution" % _display(id)
	if id == offer.fusion:
		return "%s · Fusion" % _display(id)
	match offer.kind:
		RunRewardQueue.Kind.POWER: return "%s · Rank %d" % [_display(id), offer.options[id]]
		RunRewardQueue.Kind.OVERFLOW:
			var step: int = RunRewardQueue.OVERFLOW_STEPS[offer.options[id] - 1]
			return "%s +%s%%" % [_display(id), String.num(step / 100.0, 2)]
		RunRewardQueue.Kind.UTILITY: return "1 Trade Shard"
	return _display(id)


func _display(id: StringName) -> String:
	match id:
		&"overflow.damage": return "Damage"
		&"overflow.max_hp": return "Maximum HP"
		&"overflow.physical_defense": return "Physical defense"
	return _names.get(id, String(id))
