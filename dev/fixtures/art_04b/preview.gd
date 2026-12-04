extends Control
## Preview-only movement through one spatial site with interchangeable cameras.

const Site := preload("site.gd")
const HERO_ART: VisualAsset = preload("res://dev/fixtures/art_01/runtime/perfect_vessel.tres")
const FRAME := Vector2(1920, 1080)
const UNITS_PER_METRE := 26.5
const ART_HEIGHT := 1.8
const FACTOR := 0.7071067811865476
const IDLE_TEXELS := 270.0
const CAMERA_DISTANCE := 26.0
const SCREEN_FOOT_Y := 0.685
const ZOOMS := [60.0, 75.0, 90.0]
const SPAWN := Vector2(-1.82, 4.25)
const ACTOR := &"art04b_undying"
const INK := Color("#343832")
const PAPER := Color("#faf1e6")
const GUIDE := Color("#526858")

var canvas := SubViewport.new()
var site := Site.new()
var camera := Camera3D.new()
var actor := Sprite3D.new()
var projection := Camera3D.PROJECTION_ORTHOGONAL
var lens := 1
var frame_texels: Rect2i
var facing := "front"
var frame_index := 0
var sample_frames: Array[int] = []

var _display := TextureRect.new()
var _world := Node3D.new()
var _actor_foot := Node3D.new()
var _shadow := MeshInstance3D.new()
var _hud := Node2D.new()
var _geometry := RealmGeometry.new(&"art04b_site")
var _controls := PlayerControlState.new()
var _movement := Vector2.ZERO
var _elapsed_stride := 0.0
var _was_keyboard := false
var _show_controls := true
var _show_dimensions := false
var _force_cutaway := false


func _ready() -> void:
	canvas.size = Vector2i(FRAME)
	canvas.own_world_3d = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(canvas)
	canvas.add_child(_world)
	_world.add_child(site)
	_world.add_child(camera)
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 0.1
	camera.far = 115.0
	camera.current = true
	_world.add_child(_actor_foot)
	_actor_foot.add_child(actor)
	_build_actor()
	_build_contacts()

	_hud.draw.connect(_draw_hud)
	canvas.add_child(_hud)
	_display.texture = canvas.get_texture()
	_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_display)
	_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_window().title = "ART-04B | Spatial presentation"
	reset_preview()


func _build_actor() -> void:
	var idle := HERO_ART.frames.get_frame_texture(&"idle_front", 0) as AtlasTexture
	var cell := idle.atlas.get_image().get_region(Rect2i(idle.region))
	for y: int in cell.get_height():
		for x: int in cell.get_width():
			if cell.get_pixel(x, y).a < 0.5:
				cell.set_pixel(x, y, Color.TRANSPARENT)
	frame_texels = cell.get_used_rect()
	assert(frame_texels == Rect2i(92, 32, 89, 270))
	actor.texture = idle.atlas
	actor.region_enabled = true
	actor.pixel_size = ART_HEIGHT / IDLE_TEXELS
	actor.scale.x = FACTOR
	actor.position.y = (HERO_ART.foot_pixel.y - HERO_ART.frame_size.y * 0.5) * actor.pixel_size
	actor.position.x = (HERO_ART.frame_size.x * 0.5 - HERO_ART.foot_pixel.x) * actor.pixel_size * FACTOR
	actor.shaded = false
	actor.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	actor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var soft := Gradient.new()
	soft.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	soft.colors = PackedColorArray([Color(0.27, 0.21, 0.17, 0.38),
		Color(0.29, 0.24, 0.19, 0.21), Color(0.31, 0.25, 0.20, 0.0)])
	var shade := GradientTexture2D.new()
	shade.gradient = soft
	shade.width = 48
	shade.height = 48
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1.0, 0.5)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = shade
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var contact := PlaneMesh.new()
	contact.size = Vector2(0.81, 0.46)
	_shadow.mesh = contact
	_shadow.position = Vector3(0.071, 0.012, 0.05)
	_shadow.material_override = paint
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_actor_foot.add_child(_shadow)


func _build_contacts() -> void:
	for index: int in site.walls.size():
		var path: PackedVector2Array = site.walls[index]
		var edge := RealmOutline.Edge.new()
		edge.first = _point(path[0])
		edge.last = _point(path[1])
		var installed := _geometry.add_segment(&"art04b_surface_edges", index, edge,
			WorldExploration.SEALED_BLOCKER, true)
		assert(installed)
	for index: int in site.tree_contacts.size():
		var planted := _geometry.add_circle(&"art04b_alder_contacts", index,
			_point(site.tree_contacts[index]), 12.5, WorldExploration.SEALED_BLOCKER)
		assert(planted)
	var added := _geometry.add_circle(ACTOR, 0, _point(SPAWN),
		WorldExploration.STARTER_RADIUS, StarterEncounter.PLAYER_BODY)
	assert(added)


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
	var before := player()
	var finish := _controls.step(_geometry, ACTOR, 0, WorldExploration.BLOCKER,
		PlayerControlState.REFERENCE_SPEED, delta)
	if finish != null:
		var moved := player() - before
		if moved.length_squared() > 0.000001:
			_movement = moved.normalized()
			_elapsed_stride += delta
		else:
			_elapsed_stride = 0.0
	_present(delta)


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		var view := _display_area()
		if view.has_point(button.position):
			var uv := (button.position - view.position) * FRAME / view.size
			var at: Variant = _pick_ground(uv)
			if at != null:
				var location: Vector3 = at
				_controls.apply(PlayerCommand.new(PlayerCommand.MOVE_TO,
					location.x * UNITS_PER_METRE, location.z * UNITS_PER_METRE))
				_was_keyboard = false
				get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_1: projection = Camera3D.PROJECTION_ORTHOGONAL
		KEY_2: projection = Camera3D.PROJECTION_PERSPECTIVE
		KEY_Z: lens = 0
		KEY_X: lens = 1
		KEY_C: lens = 2
		KEY_F: _force_cutaway = not _force_cutaway
		KEY_G: _show_dimensions = not _show_dimensions
		KEY_H: _show_controls = not _show_controls
		KEY_R: reset_preview()
		KEY_ESCAPE: get_tree().quit()
		_: return
	_present(0.0)
	get_viewport().set_input_as_handled()


func reset_preview() -> void:
	var placed := _geometry.commit_circle_pose(ACTOR, 0, _point(SPAWN))
	assert(placed)
	_controls.release_movement()
	_was_keyboard = false
	_movement = Vector2.ZERO
	_elapsed_stride = 0.0
	_force_cutaway = false
	projection = Camera3D.PROJECTION_ORTHOGONAL
	lens = 1
	facing = "front"
	actor.flip_h = false
	sample_frames.clear()
	_present(0.0)


func player() -> Vector2:
	var p := _geometry.circle_center(ACTOR, 0)
	return Vector2(p.x, p.y) / UNITS_PER_METRE


func player_foot() -> Vector3:
	return _actor_foot.position


func window_point(ground: Vector2) -> Vector2:
	var view := _display_area()
	var at := camera.unproject_position(Vector3(ground.x, site.surface_height(ground), ground.y))
	return view.position + at * view.size / FRAME


func width_on_screen(at: Vector3, metres: float, along: Vector3 = Vector3.RIGHT) -> float:
	var offset := along.normalized() * (metres * 0.5)
	return camera.unproject_position(at - offset).distance_to(camera.unproject_position(at + offset))


func body_plane_height() -> float:
	var foot := player_foot()
	return camera.unproject_position(foot).distance_to(camera.unproject_position(foot + Vector3.UP * ART_HEIGHT))


func camera_height() -> float:
	var target := float(ZOOMS[lens])
	var projected_rise := ART_HEIGHT * FACTOR
	if projection == Camera3D.PROJECTION_PERSPECTIVE:
		# Upright points get closer to the eye as they rise. Fit both crown and foot.
		var screen_offset := FRAME.y * (SCREEN_FOOT_Y - 0.5)
		var focal_pixels := target * (CAMERA_DISTANCE - projected_rise) / projected_rise + screen_offset
		return FRAME.y * CAMERA_DISTANCE / focal_pixels
	return FRAME.y * projected_rise / target


func _present(_delta: float) -> void:
	var at := player()
	var height := site.surface_height(at)
	_actor_foot.position = Vector3(at.x, height, at.y)
	var shadow_height := site.surface_height(at + Vector2(_shadow.position.x, _shadow.position.z))
	_shadow.position.y = shadow_height - height + 0.012
	_shadow.rotation.x = atan(Site.RISE / Site.RAMP.size.y) if Site.RAMP.has_point(at) else 0.0
	var inside := site.workshop_at(at)
	for index: int in site.houses.size():
		site.set_cutaway(index, index == inside or _force_cutaway)
	_update_pose()
	var view_height := camera_height()
	var view_up := Vector3(0, FACTOR, -FACTOR)
	var focus := _actor_foot.position + view_up * (view_height * (SCREEN_FOOT_Y - 0.5))
	camera.projection = projection
	camera.size = view_height
	camera.fov = rad_to_deg(2.0 * atan(view_height / (2.0 * CAMERA_DISTANCE)))
	camera.look_at_from_position(focus + Vector3(0, FACTOR, FACTOR) * CAMERA_DISTANCE, focus, Vector3.UP)
	_hud.queue_redraw()


func _update_pose() -> void:
	var moving := _elapsed_stride > 0.0
	if moving and _movement.y > 0.38:
		facing = "front"
	elif moving and _movement.y < -0.38:
		facing = "rear"
	elif moving:
		facing = "profile"
	if moving and absf(_movement.x) > 0.09:
		actor.flip_h = _movement.x < 0.0
	var animation := StringName(("walk_" if moving else "idle_") + facing)
	var phase := fposmod(_elapsed_stride, 0.49)
	frame_index = 0
	if moving:
		for index: int in HERO_ART.frames.get_frame_count(animation):
			var duration := HERO_ART.frames.get_frame_duration(animation, index) \
				/ HERO_ART.frames.get_animation_speed(animation)
			frame_index = index
			phase -= duration
			if phase < 0.0:
				break
		if frame_index not in sample_frames:
			sample_frames.append(frame_index)
	var frame := HERO_ART.frames.get_frame_texture(animation, frame_index) as AtlasTexture
	actor.region_rect = frame.region


func _pick_ground(uv: Vector2) -> Variant:
	var origin := camera.project_ray_origin(uv)
	var ray := camera.project_ray_normal(uv)
	var upper: Variant = Plane(Vector3.UP, Site.RISE).intersects_ray(origin, ray)
	if upper is Vector3 and Site.PLATFORM.has_point(Vector2(upper.x, upper.z)):
		return upper
	var normal := Vector3(0.0, Site.RAMP.size.y, Site.RISE).normalized()
	var incline := Plane(normal, Vector3(0.0, Site.RISE, Site.RAMP.position.y))
	var ramp: Variant = incline.intersects_ray(origin, ray)
	if ramp is Vector3 and Site.RAMP.has_point(Vector2(ramp.x, ramp.z)):
		return ramp
	var floor: Variant = Plane(Vector3.UP, Site.FLOOR).intersects_ray(origin, ray)
	if floor is Vector3 and site.workshop_at(Vector2(floor.x, floor.z)) >= 0:
		return floor
	return Plane(Vector3.UP, 0.0).intersects_ray(origin, ray)


func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	if _show_controls:
		var help := "WASD / right-click  Walk    1  Orthographic    2  Perspective    Z / X / C  Zoom    F  Cutaway    G  Dimensions    R  Reset"
		_hud.draw_rect(Rect2(22, 1016, 1254, 43), Color(PAPER, 0.93))
		_hud.draw_string(font, Vector2(37, 1045), help, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, INK)
		var name := "Orthographic" if projection == Camera3D.PROJECTION_ORTHOGONAL else "Perspective"
		var label := "%s  ·  %d px target" % [name, int(ZOOMS[lens])]
		_hud.draw_rect(Rect2(1508, 22, 390, 43), Color(PAPER, 0.94))
		_hud.draw_string(font, Vector2(1523, 52), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, INK)
	if _show_dimensions:
		for center: Vector3 in Site.ROAD_SITES:
			_dimension(center + Vector3(0, 0.05, 0), Vector3.RIGHT, Site.ROAD_WIDTH, "3.20 m")
		for house: Node3D in site.houses:
			var at := house.to_global(Vector3(0.0, 0.06, Site.HOUSE_DEPTH * 0.5 + 0.48))
			_dimension(at, house.global_basis.x, Site.HOUSE_WIDTH, "6.40 m")
		var edge := Site.PLATFORM.end
		_dimension(Vector3(edge.x, Site.RISE * 0.5, edge.y), Vector3.UP, Site.RISE, "1.65 m")


func _dimension(at: Vector3, axis: Vector3, length: float, caption: String) -> void:
	var span := axis.normalized() * length * 0.5
	var start := camera.unproject_position(at - span)
	var end := camera.unproject_position(at + span)
	var cap := (end - start).normalized().orthogonal() * 8.0
	_hud.draw_line(start, end, PAPER, 5.0, true)
	_hud.draw_line(start, end, GUIDE, 2.0, true)
	for p: Vector2 in [start, end]:
		_hud.draw_line(p - cap, p + cap, GUIDE, 2.0, true)
	var at_pixel := (start + end) * 0.5 + cap * 2.0
	_hud.draw_rect(Rect2(at_pixel - Vector2(36.0, 20.0), Vector2(81.0, 25.0)), Color(PAPER, 0.92))
	_hud.draw_string(ThemeDB.fallback_font, at_pixel - Vector2(29.0, 2.0),
		caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)


func _display_area() -> Rect2:
	var rect := _display.get_global_rect()
	var stretch := minf(rect.size.x / FRAME.x, rect.size.y / FRAME.y)
	var image_size := FRAME * stretch
	return Rect2(rect.position + (rect.size - image_size) * 0.5, image_size)


static func _point(p: Vector2) -> RealmSweep.Point:
	return RealmSweep.Point.new(p.x * UNITS_PER_METRE, p.y * UNITS_PER_METRE)
