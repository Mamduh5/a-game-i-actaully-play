extends Control
## Presentation-only comparison at the accepted ART-02 image scale.

const VESSEL: VisualAsset = preload("res://dev/fixtures/art_01/runtime/perfect_vessel.tres")
const FRAME := Vector2i(1920, 1080)
const HEIGHTS := [60.0, 75.0, 90.0]
const BASE_HEIGHT := 75.0

const STUDIES := [
	["open-wilderness", Vector2(0.54, 0.68)],
	["dense-woodland", Vector2(0.55, 0.72)],
	["mill-cutaway", Vector2(0.47, 0.59)],
	["layered-passes", Vector2(0.53, 0.74)],
	["ancient-worldtree", Vector2(0.53, 0.73)],
	["unfinished-rim", Vector2(0.79, 0.76)],
]

var canvas := SubViewport.new()
var stage := Node2D.new()
var landscape := Sprite2D.new()
var shadow := Polygon2D.new()
var actor := Sprite2D.new()
var idle: AtlasTexture
var idle_bounds: Rect2i
var study_index := 0
var zoom_index := 1


func _ready() -> void:
	canvas.size = FRAME
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(canvas)
	var paper := ColorRect.new()
	paper.size = Vector2(FRAME)
	paper.color = Color("#f8f3e9")
	canvas.add_child(paper)
	canvas.add_child(stage)
	stage.add_child(landscape)
	stage.add_child(shadow)
	stage.add_child(actor)
	landscape.centered = false
	actor.centered = false
	idle = VESSEL.frames.get_frame_texture(&"idle_front", 0) as AtlasTexture
	var image := idle.atlas.get_image().get_region(Rect2i(idle.region))
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a < 0.5:
				image.set_pixel(x, y, Color.TRANSPARENT)
	idle_bounds = image.get_used_rect()
	actor.texture = idle
	actor.offset = -VESSEL.foot_pixel
	actor.scale = Vector2.ONE * BASE_HEIGHT / float(idle_bounds.size.y)
	var points := PackedVector2Array()
	for vertex: int in 24:
		var angle := TAU * float(vertex) / 24.0
		points.append(Vector2(2.0, -1.0) + Vector2(15.0 * cos(angle), 4.0 * sin(angle)))
	shadow.polygon = points
	shadow.color = Color(0.24, 0.19, 0.16, 0.22)
	shadow.antialiased = true
	var display := TextureRect.new()
	display.texture = canvas.get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	select_study(study_index)


func select_study(index: int) -> void:
	study_index = index
	var study: Array = STUDIES[index]
	var path := "res://dev/fixtures/art_03/illustration/%s.png" % String(study[0])
	landscape.texture = load(path) as Texture2D
	var load_scale := Vector2(FRAME) / landscape.texture.get_size()
	landscape.scale = Vector2.ONE * maxf(load_scale.x, load_scale.y)
	var foot_fraction: Vector2 = study[1]
	actor.position = foot_fraction * Vector2(FRAME)
	shadow.position = actor.position
	select_zoom(zoom_index)


func select_zoom(index: int) -> void:
	zoom_index = index
	var zoom: float = HEIGHTS[index] / BASE_HEIGHT
	stage.scale = Vector2.ONE * zoom
	if zoom <= 1.0:
		stage.position = Vector2(FRAME) * (1.0 - zoom) * 0.5
	else:
		var lower_bound := Vector2(FRAME) * (1.0 - zoom)
		stage.position = (Vector2(FRAME) * 0.5 - actor.position * zoom).clamp(lower_bound, Vector2.ZERO)
	get_window().title = "ART-03 | %s | %d px" % [String(STUDIES[study_index][0]).replace("-", " "), int(HEIGHTS[index])]


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_LEFT: select_study(posmod(study_index - 1, STUDIES.size()))
		KEY_RIGHT, KEY_TAB: select_study(posmod(study_index + 1, STUDIES.size()))
		KEY_1: select_zoom(0)
		KEY_2: select_zoom(1)
		KEY_3: select_zoom(2)
		KEY_ESCAPE: get_tree().quit()
		_: return
	get_viewport().set_input_as_handled()
