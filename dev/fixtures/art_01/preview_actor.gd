extends Node2D
## Presentation-only actor for the two preview cameras.

const VESSEL: VisualAsset = preload("runtime/perfect_vessel.tres")
const OPENINGS: Texture2D = preload("runtime/harvest.png")
const INTAKE: Texture2D = preload("runtime/intake.png")
const FRAGMENT: Texture2D = preload("runtime/fragment.png")
const SURFACE: Shader = preload("vessel_surface.gdshader")
const POSES_PATH := "res://dev/fixtures/art_01/runtime/poses.json"
const HARVEST_SECONDS := 1.18
const FORM_SECONDS := 0.62
const SHED_SECONDS := 0.96
const INK := Color("#5b574d")
const PIGMENT := Color("#777a53")
const GOLD := Color("#a38745")

var show_footprint := false

var _body := AnimatedSprite2D.new()
var _openings := Sprite2D.new()
var _rising := Sprite2D.new()
var _sheath := Sprite2D.new()
var _leaves: Array[Sprite2D] = []
var _socket := Marker2D.new()
var _top := Node2D.new()
var _ports: PackedVector2Array
var _pose_data: Dictionary
var _stamps: Dictionary[Vector2i, AtlasTexture] = {}
var _facing := "front"
var _hand_sign := 1.0
var _clock := 0.0
var _harvest_age := -1.0
var _harvest_protection := false
var _shed_age := -1.0
var _show_socket := false


func _ready() -> void:
	_pose_data = JSON.parse_string(FileAccess.get_file_as_string(POSES_PATH))
	_mount(_rising)
	VESSEL.bind_view(_body)
	_body.material = _material()
	add_child(_body)
	_mount(_openings)
	_mount(_sheath)
	for index: int in range(2):
		var leaf := Sprite2D.new()
		_mount(leaf)
		_surface(leaf).set_shader_parameter("half_shell", float(index * 2 - 1))
		_leaves.append(leaf)
	add_child(_socket)
	_top.z_index = 2
	_top.draw.connect(_draw_effects)
	add_child(_top)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func present(clock: float, direction: Vector2, stride: float, harvest_age: float, harvest_pool: bool,
		shell_age: float, shed_age: float, show_socket: bool) -> void:
	_clock = clock
	_harvest_age = harvest_age
	_harvest_protection = harvest_pool
	_shed_age = shed_age
	_show_socket = show_socket
	if absf(direction.x) > 0.09:
		_hand_sign = signf(direction.x)
	if direction.y > 0.38:
		_facing = "front"
	elif direction.y < -0.38:
		_facing = "rear"
	else:
		_facing = "profile"

	var moving := stride >= 0.0
	var clip := StringName(("walk_" if moving else "idle_") + _facing)
	var frame := _walk_frame(clip, stride) if moving else 0
	_body.animation = clip
	_body.frame = frame
	var breath := sin(clock * 3.25) * 0.0055 if not moving else 0.0
	_body.scale = Vector2(_hand_sign, 1.0 + breath) / VESSEL.pixels_per_unit
	var animation: AtlasTexture = VESSEL.frames.get_frame_texture(clip, frame)
	_set_sampling(_body, animation, moving)
	var posing: Array = _pose_data[_facing]
	var registration: Dictionary = posing[frame + int(moving)]
	_socket.position = _project(registration["weapon_near"], breath)
	_ports.clear()
	for intake: Array in registration["intakes"]:
		_ports.append(_project(intake, breath))

	_show_harvest(animation, moving)
	_show_vessel(animation, moving, shell_age, breath)
	queue_redraw()
	_top.queue_redraw()


func attachment_position() -> Vector2:
	return _socket.position


func frame_index() -> int:
	return _body.frame


func _show_harvest(frame: AtlasTexture, moving: bool) -> void:
	_openings.visible = _harvest_age >= 0.0 and _harvest_age < HARVEST_SECONDS
	if not _openings.visible:
		return
	var cell := Vector2i(frame.region.position)
	if not _stamps.has(cell):
		var stamp := AtlasTexture.new()
		stamp.atlas = OPENINGS
		stamp.region = frame.region
		stamp.filter_clip = true
		_stamps[cell] = stamp
	_openings.texture = _stamps[cell]
	_openings.scale = _body.scale
	var opening := smoothstep(0.0, 0.24, _harvest_age) * (1.0 - smoothstep(0.74, 1.15, _harvest_age))
	_set_sampling(_openings, frame, moving, opening)


func _show_vessel(frame: AtlasTexture, moving: bool, shell_age: float, breath: float) -> void:
	_rising.visible = shell_age >= 0.0 and shell_age < FORM_SECONDS
	_sheath.visible = shell_age >= 0.0
	if _rising.visible:
		var progress := clampf(shell_age / FORM_SECONDS, 0.0, 1.0)
		var reach := ease(1.0 - progress, 1.7)
		_rising.position = Vector2(_hand_sign * reach * 11.8, -1.4 * reach - 0.5)
		_rising.rotation = _hand_sign * 0.062 * reach
		_rising.scale = _body.scale * Vector2(1.03, 1.01)
		_rising.texture = frame
		var born := smoothstep(0.0, 0.15, progress) * (1.0 - smoothstep(0.62, 0.98, progress))
		_set_sampling(_rising, frame, moving, born * 0.96, 0.94)
		_surface(_rising).set_shader_parameter("emergence", lerpf(0.53, 1.10, smoothstep(0.0, 0.61, progress)))
	if _sheath.visible:
		_sheath.texture = frame
		_sheath.position = Vector2(-0.65 * _hand_sign, 0)
		_sheath.scale = _body.scale * Vector2(1.075, 1.036 + 0.007 * sin(_clock * 5.2))
		_set_sampling(_sheath, frame, moving, 0.94 * smoothstep(0.12, FORM_SECONDS, shell_age), 0.66)

	for index: int in range(_leaves.size()):
		var leaf := _leaves[index]
		leaf.visible = _shed_age >= 0.0 and _shed_age < SHED_SECONDS
		if not leaf.visible:
			continue
		var side := float(index * 2 - 1) * _hand_sign
		var progress := clampf(_shed_age / SHED_SECONDS, 0.0, 1.0)
		leaf.texture = frame
		leaf.position = Vector2(side * (0.6 + progress * 16.0), -1.7 * sin(progress * PI) + progress * progress * 9.0)
		leaf.scale = _body.scale * Vector2(1.065 - 0.36 * progress, 1.035 + breath - 0.24 * progress)
		leaf.rotation = side * progress * 0.44
		var fading := 0.89 * (1.0 - smoothstep(0.28, 0.98, progress))
		_set_sampling(leaf, frame, moving, fading, 0.92)
		_surface(leaf).set_shader_parameter("released", progress * (1.16 if index == 0 else 0.94))


func _draw() -> void:
	draw_set_transform(Vector2(0.4, 0.55), 0.0, Vector2(1.0, 0.34))
	for ring: int in range(4):
		draw_circle(Vector2.ZERO, 9.2 - float(ring) * 1.25, Color(INK, 0.034), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	if _harvest_protection:
		for side: float in [-1.0, 1.0]:
			var mark := Vector2(side * 8.75, 1.95)
			draw_set_transform(mark, -side * 0.28, Vector2(side, 1))
			draw_texture_rect(INTAKE, Rect2(-1.4, -0.5, 3.7, 1.05), false, Color(GOLD, 0.76))
			draw_texture_rect(INTAKE, Rect2(-0.9, 0.85, 2.26, 0.57), false, Color(GOLD, 0.52))
		draw_set_transform(Vector2.ZERO)


func _draw_intake() -> void:
	if _harvest_age < 0.18 or _harvest_age >= 0.97:
		return
	for index: int in range(_ports.size()):
		var port := _ports[index]
		for trail: int in range(2):
			var delay := float(trail) * 0.13 + float(index) * 0.034
			var along := clampf((_harvest_age - 0.19 - delay) / 0.49, 0.0, 1.0)
			if along <= 0.0 or along >= 1.0:
				continue
			var sign_of_trail := 1.0 if (index + trail) % 2 == 0 else -1.0
			var arm := Vector2(sign_of_trail * (9.0 + float(trail) * 3.5), 3.8 + float(trail) * 2.7)
			var arc := Vector2(0, -4.1 * sin(PI * along))
			var point := port + arm * (1.0 - along) + arc
			var tangent := -arm + Vector2(0, -4.1 * PI * cos(PI * along))
			var color := PIGMENT.lerp(GOLD, float(trail) * 0.62)
			var opacity := smoothstep(0.0, 0.20, along) * (1.0 - smoothstep(0.80, 1.0, along))
			var stroke := (4.0 + float(trail) * 1.4) * (1.0 - along * 0.55)
			_top.draw_set_transform(point, tangent.angle())
			_top.draw_texture_rect(INTAKE, Rect2(-stroke * 0.90, -0.45, stroke, 0.9), false, Color(color, opacity))
	_top.draw_set_transform(Vector2.ZERO)


func _draw_effects() -> void:
	_draw_intake()
	if _shed_age >= 0.14 and _shed_age < SHED_SECONDS:
		for index: int in range(8):
			var t := clampf((_shed_age - 0.13 - float(index % 4) * 0.068) / 0.72, 0.0, 1.0)
			var side := float((index % 2) * 2 - 1)
			if t > 0.0 and t < 1.0:
				var start := Vector2(side * (4.4 + float(index % 3)), -27.0 + (index / 2.0) * 4.7)
				var point := start + Vector2(side * 14.0 * t, 15.0 * t * t)
				var size := Vector2(2.0 + float(index % 3) * 0.35, 1.1) * (1.0 - 0.38 * t)
				_top.draw_set_transform(point, side * (t * 2.6 + index * 0.39))
				_top.draw_texture_rect(FRAGMENT, Rect2(-size * 0.5, size), false, Color(1, 0.98, 0.87, 1.0 - t))
		_top.draw_set_transform(Vector2.ZERO)
	if _show_socket:
		var point := _socket.position
		_top.draw_circle(point, 1.12, Color("#e2c788"), false, 0.42, true)
		_top.draw_circle(point, 0.35, Color("#634e30"), true, -1.0, true)
	if _show_socket and show_footprint:
		_top.draw_circle(Vector2.ZERO, 12.0, Color(INK, 0.50), false, 0.53, true)
		_top.draw_line(Vector2(-2.5, 0), Vector2(2.5, 0), INK, 0.55, true)
		_top.draw_line(Vector2(0, -2.2), Vector2(0, 2.2), INK, 0.55, true)


func _mount(sprite: Sprite2D) -> void:
	sprite.centered = false
	sprite.offset = -VESSEL.foot_pixel
	sprite.material = _material()
	sprite.hide()
	add_child(sprite)


func _walk_frame(clip: StringName, stride: float) -> int:
	var durations := PackedFloat64Array()
	var total := 0.0
	for index: int in range(VESSEL.frames.get_frame_count(clip)):
		total += VESSEL.frames.get_frame_duration(clip, index) / VESSEL.frames.get_animation_speed(clip)
		durations.append(total)
	var phase := fposmod(stride, total)
	for index: int in range(durations.size()):
		if phase < durations[index]:
			return index
	return 0


func _project(point: Array, breath: float) -> Vector2:
	return Vector2(float(point[0]) * _hand_sign, float(point[1]) * (1.0 + breath))


func _set_sampling(sprite: CanvasItem, frame: AtlasTexture, moving: bool,
		opacity: float = 1.0, shell_finish: float = 0.0) -> void:
	var surface := _surface(sprite)
	var dimensions := frame.atlas.get_size()
	var origin := frame.region.position / dimensions
	var size := frame.region.size / dimensions
	surface.set_shader_parameter("atlas_region", Vector4(origin.x, origin.y, size.x, size.y))
	surface.set_shader_parameter("motion_clock", _clock)
	surface.set_shader_parameter("walking", float(moving))
	surface.set_shader_parameter("opacity", opacity)
	surface.set_shader_parameter("shell_finish", shell_finish)


func _material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	return material


func _surface(sprite: CanvasItem) -> ShaderMaterial:
	return sprite.material as ShaderMaterial
