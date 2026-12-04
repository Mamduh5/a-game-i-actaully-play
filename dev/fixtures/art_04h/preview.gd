extends Control
## Development-only play entry for the Kite Weir. Production state is never opened.

const Site := preload("site.gd")
const Encounter := preload("encounter.gd")
const ART: VisualAsset = preload("res://dev/fixtures/art_01/runtime/perfect_vessel.tres")
const SHADOW := preload("shadow.gdshader")
const HD := Vector2(1920.0, 1080.0)
const FACTOR := 0.7071067811865476
const RULER := 1.80
const CROWN_TEXELS := 270.0
const DISTANCE := 25.5
const FOOT_Y := 0.741
const SPAWN := Vector2(-3.05, 3.15)
const VIEW_SIZES := [60.0, 75.0, 90.0]

var stage := SubViewport.new()
var site := Site.new()
var camera := Camera3D.new()
var encounter := Encounter.new()
var scene_light := Environment.new()
var night := 0.0
var after_dark := false
var reduced := false
var lens := 1
var cover_count := 0
var travel := 0.0
var walk_frames: Dictionary[int, bool] = {}
var heading := Vector2.DOWN
var frame_index := 0

var _world := Node3D.new()
var _view := TextureRect.new()
var _foot := Node3D.new()
var _actor := Sprite3D.new()
var _shade := MeshInstance3D.new()
var _info := RichTextLabel.new()
var _badge := Label.new()
var _walk_plane := Node2D.new()
var _walker := CharacterBody2D.new()
var _goal := Vector2.INF
var _stride := 0.0
var _clock := 0.0
var _follow := Vector3.ZERO
var _redraw_badge := true


func _ready() -> void:
	get_window().title = "Kite Weir | ART-04H"
	stage.size = Vector2i(HD)
	stage.own_world_3d = true
	stage.world_2d = World2D.new()
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.msaa_3d = Viewport.MSAA_2X
	add_child(stage)
	stage.add_child(_world)
	_world.add_child(site)
	var environment := WorldEnvironment.new()
	scene_light.background_mode = Environment.BG_COLOR
	environment.environment = scene_light
	_world.add_child(environment)
	_world.add_child(camera)
	camera.near = 0.12
	camera.far = 96.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.current = true
	_world.add_child(_foot)
	_foot.add_child(_actor)
	_build_character()
	_world.add_child(encounter)
	encounter.setup(site)
	stage.add_child(_walk_plane)
	site.install_contacts(_walk_plane)
	_build_walk_body()
	_view.texture = stage.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_make_interface()
	_follow = Site.world(SPAWN)
	_present(0.0)


func _build_walk_body() -> void:
	# The art fixture uses native contacts on the same logical ruler as the game.
	_walker.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_walker.position = SPAWN * Site.METRE
	var disk := CircleShape2D.new()
	disk.radius = WorldExploration.STARTER_RADIUS
	var contact := CollisionShape2D.new()
	contact.shape = disk
	_walker.add_child(contact)
	_walk_plane.add_child(_walker)


func _build_character() -> void:
	var idle := ART.frames.get_frame_texture(&"idle_front", 0) as AtlasTexture
	_actor.texture = idle.atlas
	_actor.region_enabled = true
	_actor.region_rect = idle.region
	_actor.pixel_size = RULER / CROWN_TEXELS
	_actor.scale.x = FACTOR
	_actor.position.y = (ART.foot_pixel.y - ART.frame_size.y * 0.5) * _actor.pixel_size
	_actor.position.x = (ART.frame_size.x * 0.5 - ART.foot_pixel.x) * _actor.pixel_size * FACTOR
	_actor.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_actor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_actor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ellipse := PlaneMesh.new()
	ellipse.size = Vector2(1.33, 0.84)
	_shade.mesh = ellipse
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = SHADOW
	_shade.material_override = mat
	_foot.add_child(_shade)
	_shade.position = Vector3(0.16, 0.033, 0.07)


func _make_interface() -> void:
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.scroll_active = false
	_info.add_theme_font_size_override("normal_font_size", 16)
	_info.add_theme_color_override("default_color", Color("#f7e9d9"))
	_info.add_theme_color_override("font_outline_color", Color("#33323e"))
	_info.add_theme_constant_override("outline_size", 6)
	_info.position = Vector2(27.0, 24.0)
	_info.size.x = 620.0
	_info.text = "[font_size=25]Kite Weir[/font_size]   [color=#ddd4c4]Runic Expanse[/color]\nWASD / click to move   ·   N light   ·   E encounter   ·   K graphics   ·   H hide\n1–3 zoom   ·   Space practice strike   ·   Esc exit"
	add_child(_info)
	add_child(_badge)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.add_theme_color_override("font_color", Color("#f5e2cc"))
	_badge.add_theme_color_override("font_outline_color", Color("#33313c"))
	_badge.add_theme_constant_override("outline_size", 6)
	_badge.position = Vector2(28.0, 103.0)


func show_controls(value: bool) -> void:
	_info.visible = value
	_badge.visible = value


func player() -> Vector2:
	return _walker.position / Site.METRE


func player_foot() -> Vector3:
	return Site.world(player())


func go_to(p: Vector2) -> void:
	_goal = p


func set_graphics(value: bool) -> void:
	reduced = value
	stage.msaa_3d = Viewport.MSAA_DISABLED if reduced else Viewport.MSAA_2X
	_redraw_badge = true


func set_night(value: bool, instant: bool = false) -> void:
	after_dark = value
	if instant:
		night = float(value)
	_redraw_badge = true


func encounter_at(value: bool) -> void:
	encounter.enable(value)
	_redraw_badge = true


func _physics_process(delta: float) -> void:
	var axes := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
			- float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
			- float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var start := player()
	var speed := PlayerControlState.REFERENCE_SPEED * delta
	var travel_by := axes.normalized() * speed
	if axes != Vector2.ZERO:
		_goal = Vector2.INF
	elif _goal.is_finite():
		travel_by = (_goal - start).limit_length(speed / Site.METRE) * Site.METRE
	if travel_by.length_squared() > 0.0001:
		_walker.move_and_collide(travel_by, false, 0.035)
	var step := player() - start
	if step.length_squared() > 0.000001:
		heading = step.normalized()
		travel += step.length()
		_stride += delta
	else:
		_stride = 0.0
	encounter.advance(delta, player())


func _input(event: InputEvent) -> void:
	if not is_node_ready():
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			var target := _pick(button.position)
			if Site.LIMIT.has_point(target):
				go_to(target)
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_N: set_night(not after_dark)
		KEY_E: encounter_at(not encounter.active)
		KEY_K: set_graphics(not reduced)
		KEY_H: show_controls(not _info.visible)
		KEY_1: lens = 0
		KEY_2: lens = 1
		KEY_3: lens = 2
		KEY_SPACE: encounter.brush(heading)
		KEY_ESCAPE: get_tree().quit()


func _process(delta: float) -> void:
	_clock += delta
	night = move_toward(night, float(after_dark), delta * 0.60)
	_present(delta)


func _present(delta: float) -> void:
	var foot := player_foot()
	_follow = _follow.lerp(foot, 1.0 - exp(-delta * 13.5))
	var rise := RULER * FACTOR
	var focal := float(VIEW_SIZES[lens]) * (DISTANCE - rise) / rise + HD.y * (FOOT_Y - 0.5)
	var view_height := HD.y * DISTANCE / focal
	var focus := _follow + Vector3(0.0, FACTOR, -FACTOR) * view_height * (FOOT_Y - 0.5)
	camera.fov = rad_to_deg(2.0 * atan(view_height / (2.0 * DISTANCE)))
	camera.look_at_from_position(focus + Vector3(0.0, FACTOR, FACTOR) * DISTANCE, focus, Vector3.UP)
	_foot.position = foot
	_actor.modulate = Color.WHITE.lerp(Color("#ccc3d6"), night * 0.54)
	_update_pose()
	scene_light.background_color = Color("#e0ded5").lerp(Color("#303d56"), night)
	site.present(_clock, night, reduced)
	cover_count = site.update_cover(camera, foot, delta)
	if _redraw_badge:
		_badge.text = ("Night" if after_dark else "Day") + "  ·  " + ("Reduced" if reduced else "Full")
		if encounter.active:
			_badge.text += "  ·  Encounter rehearsal"
		_redraw_badge = false


func _update_pose() -> void:
	var facing := "profile"
	if heading.y > 0.38:
		facing = "front"
	elif heading.y < -0.38:
		facing = "rear"
	if absf(heading.x) > 0.09:
		_actor.flip_h = heading.x < 0.0
	var sequence := StringName(("walk_" if _stride > 0.0 else "idle_") + facing)
	var count := ART.frames.get_frame_count(sequence)
	var fps := ART.frames.get_animation_speed(sequence)
	var cycle := 0.0
	for index: int in count:
		cycle += ART.frames.get_frame_duration(sequence, index) / fps
	var phase := fposmod(_stride, cycle)
	frame_index = 0
	for index: int in count:
		frame_index = index
		phase -= ART.frames.get_frame_duration(sequence, index) / fps
		if phase < 0.0:
			break
	if _stride > 0.0:
		walk_frames[frame_index] = true
	var frame := ART.frames.get_frame_texture(sequence, frame_index) as AtlasTexture
	_actor.region_rect = frame.region


func _display_area() -> Rect2:
	var fit := minf(size.x / HD.x, size.y / HD.y)
	return Rect2((size - HD * fit) * 0.5, HD * fit)


func window_point(p: Vector2) -> Vector2:
	var drawn := _display_area()
	return drawn.position + camera.unproject_position(Site.world(p)) * drawn.size / HD


func _pick(window_position: Vector2) -> Vector2:
	var drawn := _display_area()
	if not drawn.has_point(window_position):
		return Vector2.INF
	var view_at := (window_position - drawn.position) * HD / drawn.size
	var origin := camera.project_ray_origin(view_at)
	var ray := camera.project_ray_normal(view_at)
	var previous := 0.0
	for step: int in range(1, 251):
		var distance := float(step) * 0.28
		var at := origin + distance * ray
		if at.y <= Site.height(Vector2(at.x, at.z)):
			for index: int in 10:
				var mid := (previous + distance) * 0.5
				at = origin + ray * mid
				if at.y > Site.height(Vector2(at.x, at.z)):
					previous = mid
				else:
					distance = mid
			return Vector2(at.x, at.z)
		previous = distance
	return Vector2.INF
