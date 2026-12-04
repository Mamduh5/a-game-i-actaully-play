extends "res://dev/fixtures/art_04e/preview.gd"
## The earlier Root Vault launcher supplies the calibrated perspective and input.

const Grove := preload("site.gd")
const QUALITY_NAMES: Array[String] = ["Full", "Reduced"]
const VIEW_SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720)]
var graphics := 0


func _ready() -> void:
	super()
	_cue_label.text = "Combat rehearsal · Ground warnings only"
	get_window().title = "ART-04F | The Root Vault"
	_show_keys()


func set_region(index: int) -> void:
	if index != 0 or site != null:
		return
	region = index
	var grove := Grove.new()
	site = grove
	site.name = "The Root Vault"
	canvas.add_child(site)
	site.compose(index)
	if not grove.vault.valid:
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	_geometry = RealmGeometry.new(&"art04f_root_vault")
	_contacts()
	reset_preview()


func set_graphics(index: int) -> void:
	if index == graphics:
		return
	graphics = index
	canvas.size = VIEW_SIZES[graphics]
	(site as Grove).set_quality(graphics)
	_show_keys()


func _show_keys() -> void:
	_help.text = "Move  WASD / arrows / right-click    Light  4–6    Cycle  O    Rain  P    Rehearsal  T"
	_help.text += "\nZoom  Z / X / C    Graphics  G (%s)    Pause  M    Labels  H    Reset  R    Exit  Esc" % QUALITY_NAMES[graphics]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_G:
		set_graphics(1 - graphics)
		get_viewport().set_input_as_handled()
		return
	super(event)


func _pick(screen: Vector2) -> Variant:
	# The base input normalizes to 1080p. Rays need the active render size.
	return super(screen * Vector2(canvas.size) / FRAME)


func window_point(at: Vector2) -> Vector2:
	var display := _display_area()
	var spot := camera.unproject_position(Vector3(at.x, site.ground.height(at), at.y))
	return display.position + spot * display.size / Vector2(canvas.size)
