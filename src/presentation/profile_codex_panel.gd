class_name ProfileCodexPanel
extends PanelContainer
## Passive inspection for the opened profile. Recipe inputs come only from
## the progression projection for that profile's earned knowledge.

signal back_requested

const EQUIPMENT_TABS: Array[CatalogEntry.Kind] = [
	CatalogEntry.Kind.HERO, CatalogEntry.Kind.WEAPON, CatalogEntry.Kind.RUNE, CatalogEntry.Kind.POWER,
]

@onready var _tabs: TabBar = %CodexTabs
@onready var _entries: ItemList = %CodexEntries
@onready var _title: Label = %CodexEntry
@onready var _status: Label = %CodexKnowledge
@onready var _requirements: Label = %CodexRequirements
@onready var _back: Button = %BackFromCodex
@onready var _record_navigation: HBoxContainer = %RecordNavigation
@onready var _newer: Button = %NewerRecords
@onready var _older: Button = %OlderRecords
var _progression: ProfileProgression
var _catalog: DefinitionCatalog
var _names: Dictionary[StringName, String]
var _record_profile: ProfileStore
var _record_tab: int
var _record_history: Array[int] = [0]
var _older_records: int
var _records: Array[Dictionary] = []


func _ready() -> void:
	for title: String in ["Heroes", "Weapons", "Runes", "Powers", "Recipes"]:
		_tabs.add_tab(title)
	_record_tab = _tabs.tab_count
	_tabs.add_tab("Records")
	_tabs.set_tab_hidden(_record_tab, true)
	_tabs.tab_changed.connect(_populate)
	_entries.item_selected.connect(_inspect)
	_back.pressed.connect(back_requested.emit)
	_newer.pressed.connect(_change_record_page.bind(false))
	_older.pressed.connect(_change_record_page.bind(true))


## A separate instance serves the live encounter and leaves the ground visible.
func configure_recipe_sidebar() -> void:
	set_anchor_and_offset(SIDE_LEFT, 0.56, 0)
	set_anchor_and_offset(SIDE_RIGHT, 0.97, 0)
	set_anchor_and_offset(SIDE_TOP, 0.14, 0)
	set_anchor_and_offset(SIDE_BOTTOM, 0.76, 0)
	$Content/Header/Title.text = "Known recipes"
	_back.text = "Close"
	_tabs.current_tab = EQUIPMENT_TABS.size()
	_tabs.hide()
	_entries.custom_minimum_size.x = 165


func show_profile(progression: ProfileProgression, catalog: DefinitionCatalog,
		display_names: Dictionary[StringName, String], record_profile: ProfileStore = null) -> bool:
	if progression == null or not progression.ready() or catalog == null or not catalog.is_valid():
		return false
	_progression = progression
	_catalog = catalog
	_names = display_names
	_record_profile = record_profile
	_record_history.assign([0])
	_tabs.set_tab_hidden(_record_tab, _record_profile == null)
	_populate(_tabs.current_tab)
	show()
	if _tabs.visible:
		_tabs.grab_focus()
	else:
		_fit_recipe_sidebar()
		if _entries.visible:
			_entries.grab_focus()
		else:
			_back.grab_focus()
	return true


func refresh_recipe_sidebar() -> void:
	if _tabs.visible or _progression == null:
		return
	var selected := _entries.get_selected_items()
	var id: StringName = &"" if selected.is_empty() else _entries.get_item_metadata(selected[0])
	_populate(_tabs.current_tab, id)
	_fit_recipe_sidebar()


func _fit_recipe_sidebar() -> void:
	_entries.visible = _entries.item_count > 0
	set_anchor_and_offset(SIDE_BOTTOM, 0.76 if _entries.visible else 0.36, 0)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back_requested.emit()


func _populate(tab: int, keep_selected: StringName = &"") -> void:
	if _progression == null:
		return
	_entries.clear()
	_set_inspection("", "")
	_record_navigation.hide()
	if tab == _record_tab:
		_populate_records()
		return
	if _record_profile != null:
		$Content/Header/Title.text = "Codex"
	var recipes := tab == EQUIPMENT_TABS.size()
	if recipes:
		for kind: CatalogEntry.Kind in [CatalogEntry.Kind.EVOLUTION, CatalogEntry.Kind.FUSION]:
			for id: StringName in _catalog.ids_of_kind(kind):
				var recipe := _progression.recipe(id)
				if recipe != null:
					_add_entry(id, _recipe_title(recipe, kind))
	else:
		for id: StringName in _catalog.ids_of_kind(EQUIPMENT_TABS[tab]):
			if not _access_text(id).is_empty():
				_add_entry(id, _display(id))
	if _entries.item_count == 0:
		_set_inspection("No recipes discovered." if recipes else "No entries discovered.", "")
		return
	var selected := 0
	if not keep_selected.is_empty():
		for index: int in _entries.item_count:
			if _entries.get_item_metadata(index) == keep_selected:
				selected = index
				break
	_entries.select(selected)
	_inspect(selected)


func _add_entry(id: StringName, title: String) -> void:
	var index := _entries.add_item(title)
	_entries.set_item_metadata(index, id)


func _inspect(index: int) -> void:
	if _tabs.current_tab == _record_tab:
		_inspect_record(_records[index])
		return
	var id: StringName = _entries.get_item_metadata(index)
	if _tabs.current_tab != EQUIPMENT_TABS.size():
		var access := _access_text(id)
		_set_inspection(_display(id) if not access.is_empty() else "", access)
		return
	var recipe := _progression.recipe(id)
	if recipe == null:
		_set_inspection("", "")
		return
	var kind := _progression.definition(id).kind
	var stage: String
	match recipe.stage:
		ProfileProgression.Knowledge.RUMORED: stage = "Rumored"
		ProfileProgression.Knowledge.PARTIAL: stage = "Partially identified"
		ProfileProgression.Knowledge.IDENTIFIED: stage = "Recipe identified"
		ProfileProgression.Knowledge.VERIFIED: stage = "Personally verified"
	_set_inspection(_recipe_title(recipe, kind), stage, _recipe_requirements(recipe))


func _populate_records() -> void:
	var first_victory := RunVictoryPayout.foundational_challenges_available(_record_profile)
	$Content/Header/Title.text = "Codex · First victory earned" if first_victory else "Codex"
	var page := RunVictoryPayout.victory_page(_record_profile, _record_history.back())
	_records = page["records"]
	_older_records = page["older"]
	_newer.disabled = _record_history.size() == 1
	_older.disabled = _older_records == 0
	_record_navigation.visible = not (_newer.disabled and _older.disabled)
	for record: Dictionary in _records:
		var elapsed := RunClockDisplay.elapsed(record["world_ticks"] + record["arena_ticks"])
		_entries.add_item("%s · %s" % [_display(record["hero"]), elapsed])
	if _records.is_empty():
		_set_inspection("No settled victories on this page." if _record_navigation.visible
			else "No victory records yet.", "")
	else:
		_entries.select(0)
		_inspect_record(_records.front())


func _change_record_page(older: bool) -> void:
	if _tabs.current_tab != _record_tab:
		return
	if older and _older_records > 0:
		_record_history.append(_older_records)
	elif not older and _record_history.size() > 1:
		_record_history.pop_back()
	else:
		return
	_populate(_record_tab)
	if _entries.item_count > 0:
		_entries.grab_focus()
	else:
		_tabs.grab_focus()


func _inspect_record(record: Dictionary) -> void:
	var title := "%s · %s" % [_display(record["hero"]), _display(record["weapon"])]
	var mode := "Normal Mode" if record["challenge"] == &"normal" else String(record["challenge"])
	var outcome := "Solo victory" if record["party_size"] == 1 else "Co-op victory · %d players" % record["party_size"]
	var status := "%s · %s · Level %d" % [outcome, mode, record["level"]]
	var details := PackedStringArray([
		"World time · %s" % RunClockDisplay.elapsed(record["world_ticks"]),
		"Final arena time · %s" % RunClockDisplay.elapsed(record["arena_ticks"]),
	])
	var runes := PackedStringArray()
	for rune: StringName in record["runes"]:
		if not rune.is_empty():
			runes.append(_display(rune))
	if not runes.is_empty():
		details.append("Runes · " + ", ".join(runes))
	for power: Array in record["powers"]:
		var line := "%s · Rank %d" % [_display(power[0]), power[1]]
		if not power[2].is_empty() and power[2] != power[0]:
			line += " · " + _display(power[2])
		details.append(line)
	_append_record_bonuses(details, record["upgrades"], "Permanent upgrades")
	_append_record_bonuses(details, record["overflow"], "Run bonuses")
	_set_inspection(title, status, "\n".join(details))


static func _append_record_bonuses(lines: PackedStringArray, bonuses: Dictionary, title: String) -> void:
	if bonuses.is_empty():
		return
	var names: PackedStringArray = []
	var stats := bonuses.keys()
	stats.sort()
	for id: StringName in stats:
		var stat := StringName(String(id).trim_prefix("overflow."))
		if stat == &"max_hp":
			stat = &"maximum_hp"
		var label: String = ProfileUpgradePanel.LABELS.get(stat, String(stat).capitalize())
		names.append("%s +%.2f%%" % [label, float(bonuses[id]) / 100.0])
	lines.append("%s · %s" % [title, ", ".join(names)])


func _access_text(id: StringName) -> String:
	match _progression.access_to(id):
		ProfileProgression.Access.STARTER: return "Starter"
		ProfileProgression.Access.OWNED: return "Owned"
		ProfileProgression.Access.DISCOVERED:
			if _progression.definition(id).eligibility == CatalogEntry.Eligibility.DISCOVERY:
				return "Discovered"
			return "Discovered · Ownership required"
	return ""


func _recipe_title(recipe: ProfileProgression.Recipe, kind: CatalogEntry.Kind) -> String:
	if recipe.stage >= ProfileProgression.Knowledge.IDENTIFIED:
		return _display(recipe.id)
	return "Fusion research" if kind == CatalogEntry.Kind.FUSION else "Evolution research"


func _recipe_requirements(recipe: ProfileProgression.Recipe) -> String:
	if not recipe.base.is_empty():
		return "Rank 5 · %s\nCatalyst · %s" % [_display(recipe.base), _display(recipe.catalyst)]
	var requirements: PackedStringArray = []
	if not recipe.components.is_empty():
		requirements.append("Components · " + " + ".join(_display_list(recipe.components)))
	if not recipe.runes.is_empty():
		requirements.append("Equipped runes · " + " + ".join(_display_list(recipe.runes)))
	return "\n".join(requirements)


func _display_list(ids: Array[StringName]) -> PackedStringArray:
	var names: PackedStringArray = []
	for id: StringName in ids:
		names.append(_display(id))
	return names


func _display(id: StringName) -> String:
	return _names.get(id, String(id))


func _set_inspection(title: String, status: String, requirements: String = "") -> void:
	_title.text = title
	_status.text = status
	_requirements.text = requirements
