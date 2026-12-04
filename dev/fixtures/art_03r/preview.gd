extends Control
## Isolated presentation using the ART-04B perspective calibration and ordinary swept movement.

const Site := preload("site.gd")
const ART := preload("art/traveler.png")
const FRAME := Vector2(1920.0, 1080.0)
const UNITS_PER_METRE := 26.5
const ADULT_HEIGHT := 1.8
const PITCH_COMPONENT := 0.7071067811865476
const DISTANCE := 26.0
const SCREEN_FOOT_Y := 0.685
const ZOOMS: Array[float] = [60.0, 75.0, 90.0]
const SPAWN := Vector2(-0.55, 7.3)
const BODY := &"art03r_traveler"
const CELL := Vector2(160, 288)
const FOOT_Y := 270.0
const DRAWN_HEIGHT := 253.0

var canvas := SubViewport.new()
var camera := Camera3D.new()
var actor := Sprite3D.new()
var site := Site.new()
var lens := 1
var pose := 0
var _foot := Node3D.new()
var _display := TextureRect.new()
var _help := Label.new()
var _geometry := RealmGeometry.new(&"art03r_blind_impression")
var _controls := PlayerControlState.new()
var _keyboard := false
var _stride := 0.0
var _pose_row := 0


func _ready() -> void:
	canvas.size = Vector2i(FRAME)
	canvas.own_world_3d = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(canvas)
	canvas.add_child(site)
	canvas.add_child(camera)
	canvas.add_child(_foot)
	_foot.add_child(actor)
	_build_actor()
	_build_contacts()

	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 0.1
	camera.far = 115.0
	camera.current = true
	_display.texture = canvas.get_texture()
	_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_display)
	_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_help.text = "WASD / arrows or right-click to walk   ·   Z X C zoom   ·   R reset   ·   H controls   ·   Esc quit"
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help.add_theme_color_override("font_color", Color("#302923"))
	add_child(_help)
	_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_help.offset_top = -35.0
	_help.offset_bottom = -12.0
	get_window().title = "ART-03R | The Blind Impression"
	reset_preview()


func _build_actor() -> void:
	actor.texture = ART
	actor.region_enabled = true
	actor.pixel_size = ADULT_HEIGHT / DRAWN_HEIGHT
	actor.scale.x = PITCH_COMPONENT
	actor.position.y = (FOOT_Y - CELL.y * 0.5) * actor.pixel_size
	actor.shaded = false
	actor.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	actor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var soft := Gradient.new()
	soft.offsets = PackedFloat32Array([0.0, 0.44, 1.0])
	soft.colors = PackedColorArray([Color(0.19, 0.17, 0.16, 0.51),
		Color(0.23, 0.20, 0.18, 0.28), Color(0.26, 0.23, 0.20, 0.0)])
	var shade := GradientTexture2D.new()
	shade.gradient = soft
	shade.width = 80
	shade.height = 40
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.albedo_texture = shade
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var contact := PlaneMesh.new()
	contact.size = Vector2(1.52, 0.63)
	var shadow := MeshInstance3D.new()
	shadow.mesh = contact
	shadow.material_override = material
	shadow.position = Vector3(0.32, 0.009, 0.23)
	shadow.rotation.y = -0.61
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_foot.add_child(shadow)


func _build_contacts() -> void:
	var boundary := Site.WALK_AREA
	var outline := PackedVector2Array([boundary.position, Vector2(boundary.end.x, boundary.position.y),
		boundary.end, Vector2(boundary.position.x, boundary.end.y)])
	var footprints := site.footprints.duplicate()
	footprints.append(outline)
	for index: int in footprints.size():
		var path: PackedVector2Array = footprints[index]
		var key := StringName("art03r_contour_%d" % index)
		for point: int in path.size():
			var edge := RealmOutline.Edge.new()
			edge.first = _point(path[point])
			edge.last = _point(path[(point + 1) % path.size()])
			var added := _geometry.add_segment(key, point, edge, WorldExploration.SEALED_BLOCKER, true)
			assert(added)
	var placed := _geometry.add_circle(BODY, 0, _point(SPAWN),
		WorldExploration.STARTER_RADIUS, StarterEncounter.PLAYER_BODY)
	assert(placed)


func _physics_process(delta: float) -> void:
	var axes := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) -
		float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) -
		float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if axes != Vector2.ZERO:
		_controls.apply(PlayerCommand.new(PlayerCommand.MOVE_AXES, axes.x, axes.y))
	elif _keyboard:
		_controls.release_movement()
	_keyboard = axes != Vector2.ZERO

	var before := player()
	_controls.step(_geometry, BODY, 0, WorldExploration.BLOCKER,
		PlayerControlState.REFERENCE_SPEED, delta)
	var motion := player() - before
	if motion.length_squared() > 0.000001:
		_stride += delta
		if absf(motion.y) > 0.002:
			_pose_row = int(motion.y > 0.0)
		if absf(motion.x) > 0.002:
			actor.flip_h = motion.x < 0.0
	else:
		_stride = 0.0
	_present()


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		var area := _display_area()
		if area.has_point(button.position):
			var pixel := (button.position - area.position) * FRAME / area.size
			var target: Variant = Plane(Vector3.UP, 0.0).intersects_ray(
				camera.project_ray_origin(pixel), camera.project_ray_normal(pixel))
			if target is Vector3:
				var on_floor: Vector3 = target
				_controls.apply(PlayerCommand.new(PlayerCommand.MOVE_TO,
					on_floor.x * UNITS_PER_METRE, on_floor.z * UNITS_PER_METRE))
				_keyboard = false
				get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_Z: lens = 0
		KEY_X: lens = 1
		KEY_C: lens = 2
		KEY_R: reset_preview()
		KEY_H: _help.visible = not _help.visible
		KEY_ESCAPE: get_tree().quit()
		_: return
	_present()
	get_viewport().set_input_as_handled()


func reset_preview() -> void:
	var placed := _geometry.commit_circle_pose(BODY, 0, _point(SPAWN))
	assert(placed)
	_controls.release_movement()
	_keyboard = false
	_stride = 0.0
	_pose_row = 0
	actor.flip_h = false
	lens = 1
	_present()


func player() -> Vector2:
	var point := _geometry.circle_center(BODY, 0)
	return Vector2(point.x, point.y) / UNITS_PER_METRE


func foot() -> Vector3:
	return _foot.position


func window_point(ground: Vector2) -> Vector2:
	var area := _display_area()
	var at := camera.unproject_position(Vector3(ground.x, 0.0, ground.y))
	return area.position + at * area.size / FRAME


func _present() -> void:
	var at := player()
	_foot.position = Vector3(at.x, 0.0, at.y)
	pose = 0 if _stride == 0.0 else 1 + posmod(floori(_stride / 0.123), 2)
	actor.region_rect = Rect2(Vector2(pose, _pose_row) * CELL, CELL)

	var projected_rise := ADULT_HEIGHT * PITCH_COMPONENT
	var screen_offset := FRAME.y * (SCREEN_FOOT_Y - 0.5)
	var focal_px := ZOOMS[lens] * (DISTANCE - projected_rise) / projected_rise + screen_offset
	var half_height := FRAME.y * DISTANCE / (2.0 * focal_px)
	var view_up := Vector3(0, PITCH_COMPONENT, -PITCH_COMPONENT)
	var focus := _foot.position + view_up * (half_height * (2.0 * SCREEN_FOOT_Y - 1.0))
	camera.fov = rad_to_deg(2.0 * atan(half_height / DISTANCE))
	camera.look_at_from_position(focus + Vector3(0, PITCH_COMPONENT, PITCH_COMPONENT) * DISTANCE,
		focus, Vector3.UP)


func _display_area() -> Rect2:
	var fitted := FRAME * minf(size.x / FRAME.x, size.y / FRAME.y)
	return Rect2((size - fitted) * 0.5, fitted)


static func _point(at: Vector2) -> RealmSweep.Point:
	return RealmSweep.Point.new(at.x * UNITS_PER_METRE, at.y * UNITS_PER_METRE)
