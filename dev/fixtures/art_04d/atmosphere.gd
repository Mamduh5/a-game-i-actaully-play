extends Node3D
## Local presentation profiles. The playback time is a fixture input.

const AIR := preload("air.gdshader")
const PAPER_COLORS: Array[Vector3] = [Vector3(0.57, 0.66, 0.65), Vector3(0.65, 0.69, 0.69), Vector3(0.76, 0.735, 0.69)]
const DAY_FILL := Vector3(0.71, 0.72, 0.69)
const DUSK_FILL := Vector3(0.55, 0.465, 0.47)
const NIGHT_FILL := Vector3(0.38, 0.43, 0.62)

var region: int
var sun := DirectionalLight3D.new()
var _world := WorldEnvironment.new()
var _haze := ShaderMaterial.new()
var _local: OmniLight3D
var live_clock := 0.0
var energy := 0.0
var daylight := 0.0
var fill := DAY_FILL
var tint_air := Color("#b9b8a8")


func install(kind: int, height: Callable) -> void:
	region = kind
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = tint_air
	_world.environment = environment
	add_child(_world)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.65
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 62.0
	add_child(sun)
	if region == 1:
		_local = OmniLight3D.new()
		_local.position = Vector3(-6.95, 2.58, -4.1)
		_local.light_color = Color("#e7a756")
		_local.omni_range = 8.8
		add_child(_local)
	_weather(height)


func present(seconds: float, phase: float, weather: float) -> void:
	live_clock = seconds
	daylight = phase
	var t := phase if phase <= 1.0 else phase - 1.0
	t = smoothstep(0.0, 1.0, t)
	var from_light := DAY_FILL if phase <= 1.0 else DUSK_FILL
	var to_light := DUSK_FILL if phase <= 1.0 else NIGHT_FILL
	fill = from_light.lerp(to_light, t) * (1.0 - weather * (0.13 if region == 0 else 0.056))
	var noon := Vector3(-52.0, -127.0, 0.0)
	var sunset := Vector3(-21.0, -122.0, 0.0)
	var moon := Vector3(-41.0, -35.0, 0.0)
	sun.rotation_degrees = noon.lerp(sunset, t) if phase <= 1.0 else sunset.lerp(moon, t)
	var color_a := Color("#fff2d7") if phase <= 1.0 else Color("#f7b181")
	var color_b := Color("#f7b181") if phase <= 1.0 else Color("#b2c9f5")
	sun.light_color = color_a.lerp(color_b, t)
	var strength := lerpf(0.23, 0.24, t) if phase <= 1.0 else lerpf(0.24, 0.15, t)
	energy = strength * (1.0 - weather * (0.30 if region == 0 else 0.12))
	sun.light_energy = energy
	var pale := PAPER_COLORS[region]
	tint_air = Color(pale.x, pale.y, pale.z).lerp(Color("#9a9bb6"), phase * 0.41)
	_world.environment.background_color = tint_air
	if _local != null:
		_local.light_energy = (0.24 + phase * 0.22) * (1.0 + sin(seconds * 2.7) * 0.035)
	_haze.set_shader_parameter("seconds", seconds)
	_haze.set_shader_parameter("amount", weather * (0.68 if region == 0 else 0.67))


func _weather(height: Callable) -> void:
	_haze.shader = AIR
	_haze.set_shader_parameter("kind", region)
	_haze.set_shader_parameter("pigment", [Color("#c0d1c5"), Color("#d7c096"), Color("#b4a592")][region])
	_haze.render_priority = -1
	var unit := QuadMesh.new()
	unit.size = Vector2.ONE
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_custom_data = true
	group.mesh = unit
	group.instance_count = [240, 65, 88][region]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1709 + region
	for index: int in group.instance_count:
		var at := Vector2(rng.randf_range(-17.8, 18.6), rng.randf_range(-22.0, 15.4))
		var y: float = height.call(at)
		var size := Vector3(rng.randf_range(0.022, 0.046), rng.randf_range(0.23, 0.75), 1.0)
		if region == 1:
			at = Vector2(rng.randf_range(-8.2, 9.8), rng.randf_range(-12.4, 4.2))
			y = rng.randf_range(0.52, 5.1)
			size = Vector3(rng.randf_range(0.055, 0.14), rng.randf_range(0.08, 0.20), 1.0)
		elif region == 2:
			size = Vector3(rng.randf_range(0.19, 0.73), rng.randf_range(0.074, 0.21), 1.0)
		var spread := Basis.from_scale(size)
		group.set_instance_transform(index, Transform3D(spread, Vector3(at.x, y + 0.12, at.y)))
		group.set_instance_custom_data(index, Color(rng.randf(), 0.0, 0.0, 1.0))
	var cloud := MultiMeshInstance3D.new()
	cloud.multimesh = group
	cloud.material_override = _haze
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.extra_cull_margin = 8.0
	add_child(cloud)
