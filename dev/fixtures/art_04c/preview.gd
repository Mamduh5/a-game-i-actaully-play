extends Control
## ART-04B's projected metre scale with the existing swept starter movement state.

const Site := preload("site.gd")
const Terrain := preload("terrain.gd")
const ART: VisualAsset = preload("res://dev/fixtures/art_01/runtime/perfect_vessel.tres")
const FRAME := Vector2(1920, 1080)
const UNITS_PER_METRE := 26.5
const ADULT_HEIGHT := 1.8
const COMPONENT := 0.7071067811865476
const DISTANCE := 26.0
const FOOT_ROW := 0.755
const ZOOM: Array[float] = [60.0, 75.0, 90.0]
const SPAWN := Vector2(1.25, 6.15)
const PLAYER := &"art04c_undying"

var canvas := SubViewport.new()
var site := Site.new()
var camera := Camera3D.new()
var actor := Sprite3D.new()
var lens := 1
var frame_index := 0
var seconds := 0.0
var environment_paused := false

var _foot := Node3D.new()
var _shadow := MeshInstance3D.new()
var _display := TextureRect.new()
var _help := Label.new()
var _cue_label := Label.new()
var _geometry := RealmGeometry.new(&"art04c_high_pools")
var _controls := PlayerControlState.new()
var _keyboard := false
var _stride := 0.0
var _facing := "rear"
var _follow := Vector3.ZERO


func _ready() -> void:
	canvas.size = Vector2i(FRAME)
	canvas.own_world_3d = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(canvas)
	canvas.add_child(site)
	canvas.add_child(camera)
	canvas.add_child(_shadow)
	canvas.add_child(_foot)
	_foot.add_child(actor)
	_actor_art()
	_contacts()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 0.12
	camera.far = 121.0
	camera.current = true

	_display.texture = canvas.get_texture()
	_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_display)
	_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_attach_label(_help, "WASD / arrows / right-click  ·  Z X C zoom  ·  T combat cues  ·  M pause water and wind  ·  H hide  ·  R reset  ·  Esc exit", -33.0)
	_attach_label(_cue_label, "Temporary combat readability swatches", -62.0)
	_cue_label.hide()
	get_window().title = "ART-04C | The High Pools"
	reset_preview()


func _attach_label(label: Label, line: String, top: float) -> void:
	label.text = line
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", Color("#fff2db"))
	label.add_theme_color_override("font_outline_color", Color("#221e18"))
	label.add_theme_constant_override("outline_size", 5)
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = top
	label.offset_bottom = top + 25.0


func _actor_art() -> void:
	var idle := ART.frames.get_frame_texture(&"idle_front", 0) as AtlasTexture
	actor.texture = idle.atlas
	actor.region_enabled = true
	actor.pixel_size = ADULT_HEIGHT / 270.0
	actor.scale.x = COMPONENT
	actor.position.y = (ART.foot_pixel.y - ART.frame_size.y * 0.5) * actor.pixel_size
	actor.position.x = (ART.frame_size.x * 0.5 - ART.foot_pixel.x) * actor.pixel_size * COMPONENT
	actor.shaded = false
	actor.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	actor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.40, 0.68, 1.0])
	gradient.colors = PackedColorArray([Color("#342d29a9"), Color("#38332d77"), Color("#48423b32"), Color("#48423b00")])
	var shade := GradientTexture2D.new()
	shade.gradient = gradient
	shade.width = 72
	shade.height = 48
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1.0, 0.5)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = shade
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.render_priority = 2
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.65, 0.75)
	_shadow.mesh = plane
	_shadow.material_override = paint
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _contacts() -> void:
	for i: int in site.walls.size():
		var path := site.walls[i]
		var group := StringName("art04c_outline_%d" % i)
		for index: int in range(path.size() - 1):
			var edge := RealmOutline.Edge.new()
			edge.first = _point(path[index])
			edge.last = _point(path[index + 1])
			var added := _geometry.add_segment(group, index, edge, WorldExploration.SEALED_BLOCKER, true)
			assert(added)
	var feet: Array[Vector3] = site.plants.blockers
	for i: int in feet.size():
		var disk: Vector3 = feet[i]
		var added := _geometry.add_circle(&"art04c_grounded_object", i, _point(Vector2(disk.x, disk.y)),
			disk.z * UNITS_PER_METRE, WorldExploration.SEALED_BLOCKER)
		assert(added)
	var body := _geometry.add_circle(PLAYER, 0, _point(SPAWN),
		WorldExploration.STARTER_RADIUS, StarterEncounter.PLAYER_BODY)
	assert(body)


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
	_controls.step(_geometry, PLAYER, 0, WorldExploration.BLOCKER, PlayerControlState.REFERENCE_SPEED, delta)
	var motion := player() - before
	var moving := motion.length_squared() > 0.0000001
	if moving:
		_stride += delta
		var direction := motion.normalized()
		_facing = "profile"
		if direction.y < -0.40:
			_facing = "rear"
		elif direction.y > 0.40:
			_facing = "front"
		if absf(direction.x) > 0.13:
			actor.flip_h = direction.x < 0.0
	else:
		_stride = 0.0
	_pose(moving)


func _process(delta: float) -> void:
	if not environment_paused:
		seconds += delta
	_present(delta)


func _pose(moving: bool) -> void:
	var name := StringName(("walk_" if moving else "idle_") + _facing)
	frame_index = 0
	if moving:
		var phase := fposmod(_stride, 0.49)
		for index: int in ART.frames.get_frame_count(name):
			frame_index = index
			phase -= ART.frames.get_frame_duration(name, index) / ART.frames.get_animation_speed(name)
			if phase < 0.0:
				break
	var atlas := ART.frames.get_frame_texture(name, frame_index) as AtlasTexture
	actor.region_rect = atlas.region


func _present(delta: float, snap := false) -> void:
	var at := player()
	_foot.position = Vector3(at.x, Terrain.height(at), at.y)
	_follow = _foot.position if snap else _follow.lerp(_foot.position, 1.0 - exp(-delta * 15.0))
	if _follow.distance_squared_to(_foot.position) < 0.000001:
		_follow = _foot.position
	var rise := ADULT_HEIGHT * COMPONENT
	var focal := ZOOM[lens] * (DISTANCE - rise) / rise + FRAME.y * (FOOT_ROW - 0.5)
	var view_height := FRAME.y * DISTANCE / focal
	var view_up := Vector3(0, COMPONENT, -COMPONENT)
	var aim := _follow + view_up * (view_height * (FOOT_ROW - 0.5))
	camera.fov = rad_to_deg(2.0 * atan(view_height / (2.0 * DISTANCE)))
	camera.look_at_from_position(aim + Vector3(0, COMPONENT, COMPONENT) * DISTANCE, aim, Vector3.UP)

	var drop := at + Vector2(0.26, 0.20)
	var dx := Terrain.height(drop + Vector2(0.14, 0.0)) - Terrain.height(drop - Vector2(0.14, 0.0))
	var dz := Terrain.height(drop + Vector2(0.0, 0.14)) - Terrain.height(drop - Vector2(0.0, 0.14))
	var normal := Vector3(-dx, 0.28, -dz).normalized()
	var horizontal := Vector3(0.79, 0.0, 0.61)
	var axis := horizontal.slide(normal).normalized()
	_shadow.basis = Basis(axis, normal, axis.cross(normal))
	_shadow.position = Vector3(drop.x, Terrain.height(drop) + 0.025, drop.y)
	site.present(at, delta, seconds)


func _unhandled_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse != null and mouse.button_index == MOUSE_BUTTON_RIGHT and mouse.pressed:
		var display := _display_area()
		if display.has_point(mouse.position):
			var screen := (mouse.position - display.position) * FRAME / display.size
			var target: Variant = _pick(screen)
			if target is Vector2:
				var at: Vector2 = target
				_controls.apply(PlayerCommand.new(PlayerCommand.MOVE_TO,
					at.x * UNITS_PER_METRE, at.y * UNITS_PER_METRE))
				_keyboard = false
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_Z: lens = 0
		KEY_X: lens = 1
		KEY_C: lens = 2
		KEY_M: environment_paused = not environment_paused
		KEY_T:
			site.cues.visible = not site.cues.visible
			_cue_label.visible = site.cues.visible
		KEY_H: _help.visible = not _help.visible
		KEY_R: reset_preview()
		KEY_ESCAPE: get_tree().quit()
		_: return
	get_viewport().set_input_as_handled()


func _pick(screen: Vector2) -> Variant:
	var origin := camera.project_ray_origin(screen)
	var ray := camera.project_ray_normal(screen)
	var near := 0.0
	for index: int in range(1, 130):
		var far := index * 0.83
		var position := origin + ray * far
		if position.y <= Terrain.height(Vector2(position.x, position.z)):
			for step: int in 10:
				var mid := (near + far) * 0.5
				position = origin + ray * mid
				if position.y <= Terrain.height(Vector2(position.x, position.z)):
					far = mid
				else:
					near = mid
			position = origin + ray * far
			return Vector2(position.x, position.z)
		near = far
	return null


func reset_preview() -> void:
	var placed := _geometry.commit_circle_pose(PLAYER, 0, _point(SPAWN))
	assert(placed)
	_controls.release_movement()
	_keyboard = false
	_stride = 0.0
	_facing = "rear"
	actor.flip_h = false
	lens = 1
	_pose(false)
	_present(0.0, true)


func player() -> Vector2:
	var pos := _geometry.circle_center(PLAYER, 0)
	return Vector2(pos.x, pos.y) / UNITS_PER_METRE


func foot() -> Vector3:
	return _foot.position


func window_point(at: Vector2) -> Vector2:
	var display := _display_area()
	var screen := camera.unproject_position(Vector3(at.x, Terrain.height(at), at.y))
	return display.position + screen * display.size / FRAME


func _display_area() -> Rect2:
	var fitted := FRAME * minf(size.x / FRAME.x, size.y / FRAME.y)
	return Rect2((size - fitted) * 0.5, fitted)


static func _point(at: Vector2) -> RealmSweep.Point:
	return RealmSweep.Point.new(at.x * UNITS_PER_METRE, at.y * UNITS_PER_METRE)
