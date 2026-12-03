extends Control
## ART-04 owner preview. Logic and assets here are isolated from the playable run.

const Actor := preload("res://dev/fixtures/art_01/preview_actor.gd")
const Readability := preload("readability.gd")
const REVEAL := preload("foreground_reveal.gdshader")
const FRAME := Vector2(1920, 1080)
const CAMERA_FOCUS := Vector2(0.5, 0.575)
const LENS_HEIGHTS := [60.0, 75.0, 90.0]
const GROUND_DEPTH := 0.7071067811865476
const UNITS_PER_METRE := 26.5
const HERO := &"art04_undying"
const PAPER := Color("#f8efe4")
const DIRECTORY := "res://dev/fixtures/art_04/"
const FOOTPRINT_RADIUS := WorldExploration.STARTER_RADIUS

var canvas := SubViewport.new()
var stage := Node2D.new()
var actor := Actor.new()
var samples := Readability.new()
var hero_shadow := Node2D.new()
var lens := 1
var idle_bounds: Rect2i

var _display := TextureRect.new()
var _geometry := RealmGeometry.new(&"art04_mill_bend")
var _controls := PlayerControlState.new()
var _layout: Dictionary
var _placements: Dictionary
var _terrain_bounds: Rect2
var _units_per_texel: float
var _shell: PackedVector2Array
var _mill_origin: Vector2
var _mill_scale: float
var _alder_anchor: Vector2
var _roof: Sprite2D
var _wall: Sprite2D
var _canopy: Sprite2D
var _canopy_alpha: Image
var _canopy_reveal := ShaderMaterial.new()
var _reveal_strength := 0.0
var _guides := Node2D.new()
var _hud := Node2D.new()
var _segments: Array[PackedVector2Array] = []
var _trunks: Array[Vector3] = []
var _heading := Vector2.DOWN
var _walk_time := -1.0
var _clock := 0.0
var _was_keyboard := false
var _force_cutaway := false
var _show_hud := true
var _show_guides := false


func _ready() -> void:
	_layout = _read("layout.json")
	_placements = _read("runtime/placements.json")
	var terrain_size := _vec(_layout["terrain_size"])
	_units_per_texel = float(_layout["width_metres"]) * UNITS_PER_METRE / terrain_size.x
	_terrain_bounds = Rect2(Vector2.ZERO, terrain_size * _units_per_texel)
	var mill: Dictionary = _layout["workshop"]
	_mill_origin = _vec(mill["origin"])
	_mill_scale = float(mill["scale"])
	for corner: Array in mill["roof_cover"]:
		_shell.append(_workshop_point(corner))
	var alder: Dictionary = _layout["alder"]
	_alder_anchor = _vec(alder["foot"])
	_load_geometry(mill, alder)

	canvas.size = Vector2i(FRAME)
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(canvas)
	canvas.add_child(stage)
	_draw_world()
	var subjects := Node2D.new()
	subjects.y_sort_enabled = true
	stage.add_child(subjects)
	hero_shadow.draw.connect(_draw_hero_shadow)
	hero_shadow.z_index = -1
	stage.add_child(hero_shadow)
	subjects.add_child(actor)
	samples.position = _vec(_layout["combat_center"]) * _units_per_texel
	subjects.add_child(samples)

	_guides.z_index = 12
	_guides.draw.connect(_draw_guides)
	stage.add_child(_guides)
	_hud.z_index = 30
	_hud.draw.connect(_draw_hud)
	canvas.add_child(_hud)

	var idle: AtlasTexture = Actor.VESSEL.frames.get_frame_texture(&"idle_front", 0)
	var cell := idle.atlas.get_image().get_region(Rect2i(idle.region))
	for y: int in cell.get_height():
		for x: int in cell.get_width():
			if cell.get_pixel(x, y).a < 0.5:
				cell.set_pixel(x, y, Color.TRANSPARENT)
	idle_bounds = cell.get_used_rect()
	assert(idle_bounds.size.y == 270)

	_display.texture = canvas.get_texture()
	_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_display)
	_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_window().title = "ART-04 | Mill bend"
	reset_preview()
	_update_presentation(1.0)


func _draw_world() -> void:
	var ground := _sprite("terrain", Rect2(Vector2.ZERO, _terrain_bounds.size), -6)
	ground.name = "ContinuousTerrain"
	_component("bridge-bank-detail", -5)
	_component("workshop-shadow", -5)
	_component("alder-shadow", -5)
	_component("workshop-cutaway", -4)
	_component("alder-roots", -3)
	_wall = _component("workshop-front", 3)
	_roof = _component("workshop-roof", 4)
	_canopy = _component("alder-canopy", 5)
	_canopy_alpha = _canopy.texture.get_image()
	_canopy_reveal.shader = REVEAL
	_canopy.material = _canopy_reveal


func _component(stem: String, depth: int) -> Sprite2D:
	var placement: Dictionary = _placements[stem]
	var at := _vec(placement["position"]) * _units_per_texel
	var size := _vec(placement["size"]) * _units_per_texel
	return _sprite(stem, Rect2(at, size), depth)


func _sprite(stem: String, rectangle: Rect2, depth: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(DIRECTORY + "runtime/%s.png" % stem) as Texture2D
	sprite.centered = false
	sprite.position = rectangle.position
	sprite.scale = rectangle.size / sprite.texture.get_size()
	sprite.z_index = depth
	stage.add_child(sprite)
	return sprite


func _load_geometry(mill: Dictionary, alder: Dictionary) -> void:
	var barriers: Dictionary = _layout["barriers"]
	for route: Array in barriers.values():
		_register(route)
	for wall: Array in mill["walls"]:
		_register(wall, true)
	for trunk: Array in _layout["trunks"]:
		_register_trunk(_vec(trunk), float(trunk[2]))
	_register_trunk(_alder_anchor, float(alder["radius_u"]))
	var start := _point(_world_from_art(_vec(_layout["start"])))
	var added := _geometry.add_circle(HERO, 0, start, FOOTPRINT_RADIUS, StarterEncounter.PLAYER_BODY)
	assert(added)


func _register(points: Array, mill_coordinates: bool = false) -> void:
	var path := PackedVector2Array()
	for point: Array in points:
		path.append(_workshop_point(point) if mill_coordinates else _vec(point))
	for index: int in range(1, path.size()):
		var edge := RealmOutline.Edge.new()
		edge.first = _point(_world_from_art(path[index - 1]))
		edge.last = _point(_world_from_art(path[index]))
		var added := _geometry.add_segment(&"art04_scenery", _segments.size(), edge,
			WorldExploration.SEALED_BLOCKER, true)
		assert(added)
		_segments.append(PackedVector2Array([path[index - 1], path[index]]))


func _register_trunk(at: Vector2, radius: float) -> void:
	var added := _geometry.add_circle(&"art04_trunks", _trunks.size(), _point(_world_from_art(at)),
		radius, WorldExploration.SEALED_BLOCKER)
	assert(added)
	_trunks.append(Vector3(at.x, at.y, radius))


func _physics_process(delta: float) -> void:
	var axes := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) -
		float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) -
		float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if axes != Vector2.ZERO:
		_controls.apply(PlayerCommand.new(PlayerCommand.MOVE_AXES, axes.x, axes.y))
	elif _was_keyboard:
		_controls.release_movement()
	_was_keyboard = axes != Vector2.ZERO
	var before := player_art()
	var finish := _controls.step(_geometry, HERO, 0, WorldExploration.BLOCKER,
		PlayerControlState.REFERENCE_SPEED, delta)
	if finish != null:
		var traveled := player_art() - before
		if traveled.length_squared() > 0.000001:
			_heading = traveled.normalized()
			_walk_time = maxf(0.0, _walk_time) + delta
		else:
			_walk_time = -1.0
	_update_presentation(delta)


func _unhandled_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_RIGHT:
		var view := _display_area()
		if view.has_point(mouse.position):
			var at := (mouse.position - view.position) * FRAME / view.size
			var art := stage.transform.affine_inverse() * at / _units_per_texel
			var destination := _world_from_art(art)
			_controls.apply(PlayerCommand.new(PlayerCommand.MOVE_TO, destination.x, destination.y))
			_was_keyboard = false
			get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_1: set_lens(0)
		KEY_2: set_lens(1)
		KEY_3: set_lens(2)
		KEY_C:
			samples.mode = ((int(samples.mode) + 1) % Readability.Mode.size()) as Readability.Mode
		KEY_F: _force_cutaway = not _force_cutaway
		KEY_G: _show_guides = not _show_guides
		KEY_H: _show_hud = not _show_hud
		KEY_R: reset_preview()
		KEY_ESCAPE: get_tree().quit()
		_: return
	_hud.queue_redraw()
	get_viewport().set_input_as_handled()


func reset_preview() -> void:
	var start := _point(_world_from_art(_vec(_layout["start"])))
	var moved := _geometry.commit_circle_pose(HERO, 0, start)
	assert(moved)
	_controls.release_movement()
	_was_keyboard = false
	_walk_time = -1.0
	_heading = Vector2.DOWN
	_force_cutaway = false
	samples.mode = Readability.Mode.OFF
	set_lens(1)


func set_lens(index: int) -> void:
	lens = index
	var height := float(idle_bounds.size.y) / Actor.VESSEL.pixels_per_unit
	stage.scale = Vector2.ONE * (float(LENS_HEIGHTS[index]) / height)
	_hud.queue_redraw()


func player_art() -> Vector2:
	var at := _geometry.circle_center(HERO, 0)
	return Vector2(at.x, at.y * GROUND_DEPTH) / _units_per_texel


func inside_workshop() -> bool:
	return Geometry2D.is_point_in_polygon(player_art(), _shell)


func preview_opacity() -> Vector2:
	return Vector2(_roof.modulate.a, 1.0 - 0.76 * _reveal_strength)


func input_position(at: Vector2) -> Vector2:
	var view := _display_area()
	var location := stage.transform * (at * _units_per_texel)
	return view.position + location * view.size / FRAME


func screen_foot() -> Vector2:
	return stage.transform * actor.position


func _update_presentation(delta: float) -> void:
	var art := player_art()
	actor.position = art * _units_per_texel
	hero_shadow.position = actor.position
	_clock += delta
	actor.present(_clock, _heading, _walk_time, -1.0, false, -1.0, -1.0, false)
	var lower_bound := FRAME - _terrain_bounds.size * stage.scale
	stage.position = (FRAME * CAMERA_FOCUS - actor.position * stage.scale).clamp(lower_bound, Vector2.ZERO)
	var viewport := Rect2(-stage.position / stage.scale, FRAME / stage.scale)
	samples.advance(viewport, delta)

	var body_offset := (Vector2(idle_bounds.position) - Actor.VESSEL.foot_pixel) / Actor.VESSEL.pixels_per_unit
	var body := Rect2(actor.position + body_offset, Vector2(idle_bounds.size) / Actor.VESSEL.pixels_per_unit)
	var behind_roof := body.intersects(_sprite_rect(_roof)) and actor.position.y < _sprite_rect(_roof).end.y
	var local := (art - _mill_origin) / _mill_scale
	var behind_front := local.y < 764.0 + 0.23 * local.x
	_wall.visible = behind_front
	var open_roof := _force_cutaway or inside_workshop() or behind_roof
	var easing := minf(delta * 10.0, 1.0)
	_roof.modulate.a = lerpf(_roof.modulate.a, 0.0 if open_roof else 1.0, easing)
	_wall.modulate.a = lerpf(_wall.modulate.a, 0.14 if open_roof else 1.0, easing)
	var behind_tree := art.y < _alder_anchor.y and _occluded_by_alder(body)
	_reveal_strength = lerpf(_reveal_strength, 1.0 if behind_tree else 0.0, easing)
	var cover := _sprite_rect(_canopy)
	_canopy_reveal.set_shader_parameter("reveal_center", (body.get_center() - cover.position) / cover.size)
	_canopy_reveal.set_shader_parameter("reveal_radius", Vector2(28, 32) / cover.size)
	_canopy_reveal.set_shader_parameter("reveal_strength", _reveal_strength)
	_guides.visible = _show_guides
	_guides.queue_redraw()
	_hud.visible = _show_hud


func _occluded_by_alder(body: Rect2) -> bool:
	if not body.intersects(_sprite_rect(_canopy)):
		return false
	for fraction: float in [0.20, 0.47, 0.75, 0.92]:
		var probe := Vector2(body.get_center().x, body.position.y + body.size.y * fraction)
		var texel := Vector2i((_canopy.transform.affine_inverse()) * probe)
		if Rect2i(Vector2i.ZERO, _canopy_alpha.get_size()).has_point(texel) \
				and _canopy_alpha.get_pixelv(texel).a >= 0.5:
			return true
	return false


func _draw_hero_shadow() -> void:
	hero_shadow.draw_set_transform(Vector2(2, -1), 0.0, Vector2(1.0, 0.33))
	hero_shadow.draw_circle(Vector2.ZERO, 8.4, Color(0.29, 0.23, 0.19, 0.19), true, -1.0, true)
	hero_shadow.draw_circle(Vector2.ZERO, 5.5, Color(0.28, 0.22, 0.17, 0.19), true, -1.0, true)


func _draw_guides() -> void:
	for path: PackedVector2Array in _segments:
		_guides.draw_line(path[0] * _units_per_texel, path[1] * _units_per_texel,
			Color("#359d9c"), 1.6, true)
	for trunk: Vector3 in _trunks:
		_guides.draw_set_transform(Vector2(trunk.x, trunk.y) * _units_per_texel,
			0.0, Vector2(1.0, GROUND_DEPTH))
		_guides.draw_arc(Vector2.ZERO, trunk.z, 0.0, TAU, 28, Color("#359d9c"), 1.6, true)
	_guides.draw_set_transform(actor.position, 0.0, Vector2(1.0, GROUND_DEPTH))
	_guides.draw_arc(Vector2.ZERO, FOOTPRINT_RADIUS, 0.0, TAU, 32, Color("#194956"), 1.8, true)


func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	var text := "WASD / arrows or right-click  Walk     1 / 2 / 3  Zoom     C  Readability     F  Cutaway     R  Reset"
	_hud.draw_rect(Rect2(24, 1010, 1200, 44), Color(PAPER, 0.94))
	_hud.draw_string(font, Vector2(40, 1040), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("#37382f"))
	var mode: String = ["Explore", "Normal combat sample", "Crowded combat sample"][samples.mode]
	var status := "%s  ·  %d px" % [mode, int(LENS_HEIGHTS[lens])]
	_hud.draw_rect(Rect2(1512, 24, 382, 44), Color(PAPER, 0.94))
	_hud.draw_string(font, Vector2(1529, 54), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#37382f"))


func _display_area() -> Rect2:
	var panel := _display.get_global_rect()
	var fit := minf(panel.size.x / FRAME.x, panel.size.y / FRAME.y)
	var dimensions := FRAME * fit
	return Rect2(panel.position + (panel.size - dimensions) * 0.5, dimensions)


func _sprite_rect(sprite: Sprite2D) -> Rect2:
	return Rect2(sprite.position, sprite.texture.get_size() * sprite.scale)


func _workshop_point(point: Array) -> Vector2:
	return _mill_origin + _vec(point) * _mill_scale


func _world_from_art(at: Vector2) -> Vector2:
	return Vector2(at.x, at.y / GROUND_DEPTH) * _units_per_texel


func _read(resource_path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY + resource_path))
	assert(data is Dictionary)
	return data


static func _vec(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))


static func _point(at: Vector2) -> RealmSweep.Point:
	return RealmSweep.Point.new(at.x, at.y)
