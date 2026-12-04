extends "res://dev/fixtures/art_04f/preview.gd"

const Comparison := preload("materials.gd")
const CANDIDATES: Array[String] = ["A · ART-04F", "B · Artwork", "C · Graphite shading", "D · Hybrid"]
const INSPECTIONS: Array[String] = ["", "Pigment only", "Lighting only", "Material masks", "World normals"]
const CANDIDATE_KEYS: Array[Key] = [KEY_F1, KEY_F2, KEY_F3, KEY_F4]

var comparison := Comparison.new()
var candidate := 0
var inspection := 0
var _comparison_label := Label.new()


func _ready() -> void:
	super()
	if not (site as Grove).vault.valid:
		return
	comparison.install(site as Grove)
	_attach_label(_comparison_label, "", -126.0)
	get_window().title = "ART-04G | Root Vault rendering study"
	_update_label()


func _show_keys() -> void:
	super()
	_help.text += "\nCandidates  F1–F4    Diagnostics  I"
	_help.offset_top = -77.0
	_cue_label.offset_top = -101.0
	_cue_label.offset_bottom = -76.0
	_comparison_label.offset_top = -126.0
	_comparison_label.offset_bottom = -101.0


func set_graphics(index: int) -> void:
	super(index)
	comparison.refresh_preset()


func select_rendering(index: int, view := 0) -> void:
	candidate = index
	inspection = view
	comparison.select(candidate, inspection)
	comparison.present(foot(), camera.global_position, seconds, weather)
	_update_label()


func _present(delta: float, snap := false) -> void:
	super(delta, snap)
	comparison.present(foot(), camera.global_position, seconds, weather)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		var choice := CANDIDATE_KEYS.find(key.physical_keycode)
		if choice >= 0:
			select_rendering(choice)
			get_viewport().set_input_as_handled()
			return
		if key.physical_keycode == KEY_I:
			select_rendering(candidate, (inspection + 1) % INSPECTIONS.size())
			get_viewport().set_input_as_handled()
			return
	super(event)
	_comparison_label.visible = _help.visible


func _update_label() -> void:
	_comparison_label.text = CANDIDATES[candidate]
	if inspection != 0:
		_comparison_label.text += "   /   " + INSPECTIONS[inspection]
