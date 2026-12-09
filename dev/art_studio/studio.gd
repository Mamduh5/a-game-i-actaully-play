extends Control
const Library := preload("library.gd")
const Slot := preload("slot.gd")
const COURT := preload("res://dev/fixtures/kite_weir/kite_weir.tscn")
const Pilot := preload("res://dev/fixtures/kite_weir/pilot.gd")
const MOTION := ["Idle", "Walk", "Attack", "Ability", "Hit", "Defeat", "Painting", "Travel circle", "Transitions", "Repeat attack", "Cross-step attack", "Passive", "Reverse travel circle"]
const PIXELS := [60,75,90,175]
const RATES := [0.25,0.5,1.0,2.0]
const MATRIX_AXES := ["family","concept"]
const SLOT_NAMES := ["A","B","C","D","E"]
var library := Library.new()
var asset: Dictionary
var visible_assets: Array[Dictionary] = []
var slots: Array[Slot] = []
var stack := VBoxContainer.new()
var groups := OptionButton.new()
var assets := OptionButton.new()
var target := OptionButton.new()
var display: HBoxContainer
var matrix_filters: HBoxContainer
var matrix_axis := OptionButton.new()
var matrix_subject := OptionButton.new()
var court_button: Button
var timeline_controls: Array[Control] = []
var motion := OptionButton.new()
var study_view := OptionButton.new()
var direction := OptionButton.new()
var aim := OptionButton.new()
var scenery := OptionButton.new()
var scale_select := OptionButton.new()
var weapon := OptionButton.new()
var light := OptionButton.new()
var speed := OptionButton.new()
var feedback := LineEdit.new()
var reject_button: Button
var status := Label.new()
var history_dialog := AcceptDialog.new()
var history_text := TextEdit.new()
var decisions := HBoxContainer.new()
var pilot: Pilot
var journal := ""
var evidence := ""
var capture_pending := false


func _ready() -> void:
	get_window().title = "Art Studio  |  Expressive Illustrated Fantasy"
	journal = OS.get_environment("AGIP_ART_JOURNAL")
	if journal.is_empty():
		journal = ProjectSettings.globalize_path("user://art-studio/decisions")
	evidence = OS.get_environment("AGIP_ART_EVIDENCE")
	if evidence.is_empty():
		evidence = ProjectSettings.globalize_path("user://art-studio/captures")
	var background := ColorRect.new()
	background.color = Color("#18232b")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stack)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.offset_left = 18
	stack.offset_right = -18
	stack.offset_top = 12
	stack.offset_bottom = -12
	stack.add_theme_constant_override("separation", 9)
	var browse := row()
	var title := Label.new()
	title.text = "Art Studio"
	title.add_theme_font_size_override("font_size", 27)
	browse.add_child(title)
	library.discover()
	if library.assets.is_empty():
		title.text = "Asset registry unavailable  ·  %s" % ", ".join(library.errors)
		return
	var categories: Array = ["All assets", "Production library"]
	for entry: Dictionary in library.assets:
		if not categories.has(entry.category):
			categories.append(entry.category)
	options(browse, groups, categories, func(_i: int) -> void: filter_assets())
	browse.add_child(assets)
	assets.item_selected.connect(show_asset)
	spacer(browse)
	court_button = button(browse, "Open combat court", open_court)
	button(browse, "Capture PNG", capture)
	matrix_filters = row()
	options(matrix_filters,matrix_axis,["Same proportion","Same concept"],func(i: int) -> void: show_matrix(i,0))
	matrix_filters.add_child(matrix_subject)
	matrix_subject.item_selected.connect(func(i: int) -> void: show_matrix(matrix_axis.selected,i))
	display = row()
	display.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var timeline := row()
	options(timeline,target,[],switch_target)
	button(timeline,"Play / pause",toggle_play)
	button(timeline,"Replay",func() -> void: transport("replay"))
	button(timeline,"−1 frame",func() -> void: transport("back"))
	button(timeline,"+1 frame",func() -> void: transport("step"))
	options(timeline,speed,["¼ speed","½ speed","1× speed","2× speed"],func(i: int) -> void: set_value("rate",RATES[i]))
	speed.select(2)
	for control: Control in timeline.get_children():
		if control!=target:
			timeline_controls.append(control)
	var controls := row()
	options(controls,motion,MOTION,func(i: int) -> void: set_value("motion",i))
	options(controls,study_view,Library.STUDY_VIEWS,func(i: int) -> void: set_value("study_view",i))
	options(controls,direction,["South","South-east","East","North-east","North","North-west","West","South-west"],func(i: int) -> void: set_value("heading",i))
	options(controls,aim,["Aim with travel","Aim S","Aim SE","Aim E","Aim NE","Aim N","Aim NW","Aim W","Aim SW"],func(i: int) -> void: set_value("aim_heading",i-1))
	options(controls,scale_select,["60 px","75 px","90 px","Close-up"],func(i: int) -> void: set_value("pixels",PIXELS[i]))
	options(controls,weapon,["Sword","Bow","Staff"],func(i: int) -> void: set_value("weapon",i))
	options(controls,scenery,["Plain","Kite Weir"],func(i: int) -> void: set_value("on_court",i==1))
	options(controls,light,["Neutral","Daylight","Night"],func(i: int) -> void: set_value("lighting",i))
	spacer(controls)
	button(controls,"Revision history",show_history)
	stack.add_child(decisions)
	feedback.placeholder_text = "Owner feedback"
	feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	decisions.add_child(feedback)
	for i: int in SLOT_NAMES.size():
		button(decisions,"Select " + SLOT_NAMES[i],save_choice.bind("select",i))
	reject_button = button(decisions,"Reject all",save_choice.bind("reject-all",-1))
	button(decisions,"Refine",func() -> void: save_choice("refine",target.selected-1))
	stack.add_child(status)
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(history_dialog)
	history_dialog.title = "Candidate revisions and owner feedback"
	history_dialog.add_child(history_text)
	history_text.editable = false
	history_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	filter_assets()


func row() -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	stack.add_child(box)
	return box


func spacer(box: Container) -> void:
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(space)


func options(box: Container, picker: OptionButton, labels: Array, use: Callable) -> void:
	box.add_child(picker)
	for label: String in labels:
		picker.add_item(label)
	picker.item_selected.connect(use)


func button(box: Container, label: String, use: Callable) -> Button:
	var control := Button.new()
	control.text = label
	control.pressed.connect(use)
	box.add_child(control)
	return control


func filter_assets() -> void:
	assets.clear()
	visible_assets.clear()
	var category := groups.get_item_text(groups.selected)
	for entry: Dictionary in library.assets:
		if groups.selected == 0 or (groups.selected == 1 and entry.stage in ["production","landed"]) or (groups.selected > 1 and category == entry.category):
			assets.add_item("%s  ·  %s" % [entry.title,entry.asset])
			visible_assets.append(entry)
	show_asset(0)


func show_asset(index: int) -> void:
	asset = visible_assets[index]
	feedback.clear()
	matrix_filters.visible = asset.has("matrix")
	reject_button.text = "Reject shown" if matrix_filters.visible else "Reject all"
	if matrix_filters.visible:
		show_matrix(0,0)
	else:
		_show_candidates(asset.candidates,3)
	decisions.visible = asset.stage == "study"
	var events := library.history(journal,asset.asset)
	if events.is_empty():
		status.text = asset.get("acceptance","%s  ·  %s  ·  %d revisions" % [asset.category,asset.stage,asset.candidates.size()])
	else:
		status.text = describe(events.back())


func show_matrix(axis: int, index: int) -> void:
	matrix_axis.select(axis)
	var field: String = MATRIX_AXES[axis]
	var sort_field: String = MATRIX_AXES[1-axis]
	matrix_subject.clear()
	for label: String in asset.matrix[field]:
		matrix_subject.add_item(label)
	matrix_subject.select(index)
	var slice: Array = asset.candidates.filter(func(item: Dictionary) -> bool: return int(item[field]) == index)
	slice.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a[sort_field] < b[sort_field])
	_show_candidates(slice,slice.size(),true)


func _show_candidates(values: Array, columns: int, study := false) -> void:
	while slots.size() > columns:
		slots.pop_back().free()
	while slots.size() < columns:
		var slot := Slot.new()
		display.add_child(slot)
		slots.append(slot)
		slot.choice_changed.connect(sync_on_mount)
	target.clear()
	target.add_item("All slots · sync")
	for i: int in SLOT_NAMES.size():
		decisions.get_child(i+1).visible = i < mini(values.size(),columns)
	for i: int in columns:
		var slot := slots[i]
		slot.visible = i < values.size()
		slot.active = slot.visible
		target.add_item("Slot " + SLOT_NAMES[i])
		target.set_item_disabled(i+1,not slot.visible)
		if slot.visible:
			slot.motion = 6 if values[i].has("painting") else (1 if slot.motion>=6 else slot.motion)
			slot.configure(values,i,study)
	target.select(0)
	switch_target(0)


func selected_slots() -> Array[Slot]:
	var result: Array[Slot] = []
	for i: int in slots.size():
		if slots[i].visible and target.selected in [0,i+1]:
			result.append(slots[i])
	return result


func switch_target(index: int) -> void:
	var first := slots[maxi(0,index-1)]
	if index == 0:
		for slot: Slot in selected_slots():
			var was_design := slot.is_design()
			for field: String in ["heading","aim_heading","on_court","weapon","pixels","motion","lighting","rate","playing","study_view"]:
				slot.set(field,first.get(field))
			if slot.is_design()!=was_design:
				slot.mount()
			slot.frame_camera()
			slot.seek(first.tick)
	motion.select(first.motion)
	study_view.select(first.study_view)
	direction.select(first.heading)
	scale_select.select(PIXELS.find(first.pixels))
	weapon.select(first.weapon)
	light.select(first.lighting)
	aim.select(first.aim_heading+1)
	scenery.select(int(first.on_court))
	speed.select(RATES.find(first.rate))
	update_inspection_controls()

func update_inspection_controls() -> void:
	var group := selected_slots()
	if group.is_empty():
		return
	var static_only := group.all(func(s: Slot) -> bool: return s.is_design())
	var study := group[0].is_study()
	for control: Control in timeline_controls:
		control.visible = not static_only
	motion.visible = not static_only or group[0].art.has("painting")
	study_view.visible = study
	aim.visible = not static_only
	scenery.visible = study or not static_only
	motion.set_item_disabled(6,not group[0].art.has("painting"))
	direction.visible = not static_only
	weapon.visible = not static_only
	court_button.disabled = group[0].is_design()
	court_button.tooltip_text = "Whole-figure concept study" if court_button.disabled else ""



func sync_on_mount() -> void:
	update_inspection_controls()
	if target.selected == 0:
		for slot: Slot in selected_slots():
			slot.seek(0)


func set_value(field: String, value: Variant) -> void:
	for slot: Slot in selected_slots():
		var was_design := slot.is_design()
		slot.set(field,value)
		if was_design!=slot.is_design():
			slot.mount()
		if field != "rate":
			slot.frame_camera()
			slot.seek(0 if field=="motion" else slot.tick)
	update_inspection_controls()


func toggle_play() -> void:
	var setting := not selected_slots()[0].playing
	for slot: Slot in selected_slots():
		slot.playing = setting


func transport(action: String) -> void:
	for slot: Slot in selected_slots():
		match action:
			"replay":
				slot.seek(0)
				slot.playing = true
			"back":
				slot.playing = false
				slot.seek(posmod(slot.tick-1,Slot.TICKS))
			"step":
				slot.playing = false
				slot.advance()


func _process(delta: float) -> void:
	if not is_instance_valid(pilot):
		for slot: Slot in slots:
			slot.elapse(delta)


func snapshot() -> Dictionary:
	var frames: Array[Dictionary] = []
	for slot: Slot in slots:
		if slot.visible:
			frames.append(slot.snapshot())
	var state := {"asset":asset.asset,"slots":frames,"mode":"comparison","target":target.selected,
		"foundation":OS.get_environment("AGIP_ART_SOURCE"),"viewport":str(get_viewport_rect().size),
		"engine":Engine.get_version_info().string}
	if asset.has("matrix"):
		state["matrix"] = {"axis":matrix_axis.selected,"index":matrix_subject.selected}
	return state


func save_choice(choice: String, index: int) -> void:
	var chosen: Dictionary = slots[index].art if index >= 0 else {}
	var result := library.record(journal,asset,choice,chosen,feedback.text,snapshot())
	if result != OK:
		status.text = "Enter feedback for refinement." if choice == "refine" and feedback.text.strip_edges().is_empty() else error_string(result)
		return
	status.text = describe(library.history(journal,asset.asset).back())
	feedback.clear()


func describe(event: Dictionary) -> String:
	var item: Dictionary = event.candidate
	return "%s UTC  ·  %s  %s  ·  %s" % [event.utc,event.choice,
		str(item.get("id",""))+" "+str(item.get("revision","")).left(7),event.feedback]


func show_history() -> void:
	var lines := PackedStringArray()
	for item: Dictionary in asset.candidates:
		lines.append("%s  ·  %s\n%s\n%s\n" % [item.id,item.label,item.revision,item.resource])
	for cut: Dictionary in asset.get("rejected",[]):
		lines.append("Owner rejected · %s (%s)\n%s\n" % [cut.label,cut.id,"\n".join(cut.revisions)])
	for event: Dictionary in library.history(journal,asset.asset):
		lines.append(describe(event))
	history_text.text = "\n".join(lines)
	history_dialog.popup_centered(Vector2i(760,460))


func capture() -> void:
	if capture_pending:
		return
	capture_pending = true
	var state := snapshot()
	var running: Array[bool] = []
	for slot: Slot in slots:
		running.append(slot.playing)
		slot.playing = false
	await RenderingServer.frame_post_draw
	var id := "%s-%s" % [asset.asset,Crypto.new().generate_random_bytes(6).hex_encode()]
	var stem := evidence.path_join(id)
	var result := DirAccess.make_dir_recursive_absolute(evidence)
	if result == OK:
		result = get_viewport().get_texture().get_image().save_png(stem+".png")
	if result == OK:
		var file := FileAccess.open(stem+".json",FileAccess.WRITE)
		if file == null or not file.store_string(JSON.stringify(state,"\t")):
			result = ERR_FILE_CANT_WRITE
	for i: int in slots.size():
		slots[i].playing = running[i]
	capture_pending = false
	status.text = "Captured " + stem + ".png" if result == OK else error_string(result)


func open_court() -> void:
	if is_instance_valid(pilot) or selected_slots()[0].is_design():
		return
	pilot = COURT.instantiate()
	var sample := selected_slots()[0]
	if sample.art.adapter == "figure" and int(sample.art.kind)<3:
		pilot.hero = Pilot.HEROES[int(sample.art.kind)]
	if sample.art.get("court_candidate",false):
		pilot.candidate_script = load(sample.art.resource)
		pilot.candidate_label = sample.art.label
		pilot.candidate_identity = {"id":sample.art.id,"revision":sample.art.revision,"resource":sample.art.resource}
	pilot.weapon = Pilot.WEAPONS[sample.weapon]
	pilot.set_night(sample.lighting==2,true)
	pilot.lens = maxi(0,[60,75,90].find(sample.pixels))
	stack.hide()
	add_child(pilot)
	var back := Button.new()
	back.text = "Return to Studio"
	pilot.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -180
	back.offset_top = 18
	back.offset_right = -20
	back.offset_bottom = 55
	back.pressed.connect(close_court)


func close_court() -> void:
	if is_instance_valid(pilot):
		pilot.queue_free()
		pilot = null
	stack.show()
	get_window().title = "Art Studio  |  Expressive Illustrated Fantasy"
