extends Node3D
## A fixed, metre-authored basin for the presentation experiment.

const IMPRESSION := Vector2(5.9, 3.45)
const WALK_AREA := Rect2(-19.0, -29.0, 38.0, 44.0)
const PAPER := preload("art/paper.png")
const GRAPHITE := preload("art/graphite.png")
const PIGMENT := preload("art/impression.png")
const SURFACE := preload("pressure_surface.gdshader")

# Station values are depth, inside toe X, crown height and bed width, in metres.
const LEFT: Array[Vector4] = [
	Vector4(-58.0, -27.0, 0.12, 9.0),
	Vector4(-40.0, -19.3, 3.0, 12.0),
	Vector4(-29.0, -15.2, 5.0, 10.2),
	Vector4(-22.0, -12.0, 6.5, 11.3),
	Vector4(-16.0, -9.8, 7.4, 11.0),
	Vector4(-11.4, -5.8, 7.9, 9.6),
	Vector4(-5.8, -3.8, 7.0, 8.8),
	Vector4(-2.8, -4.05, 5.4, 8.7),
	Vector4(0.4, -7.4, 3.1, 8.5),
	Vector4(5.9, -12.1, 1.25, 8.1),
	Vector4(11.5, -17.2, 0.58, 8.7),
	Vector4(21.0, -20.0, 0.10, 5.2),
]
const RIGHT: Array[Vector4] = [
	Vector4(-41.0, 26.0, 0.12, 6.5),
	Vector4(-30.0, 17.2, 2.4, 7.4),
	Vector4(-21.0, 13.3, 3.1, 7.0),
	Vector4(-14.3, 9.5, 2.0, 7.4),
	Vector4(-9.2, 8.6, 2.6, 7.7),
	Vector4(-5.8, 8.0, 2.25, 7.5),
	Vector4(-2.6, 10.6, 1.48, 6.8),
	Vector4(2.0, 14.2, 0.68, 6.0),
	Vector4(8.5, 19.4, 0.15, 5.0),
	Vector4(14.0, 21.0, 0.10, 4.0),
]
const DISTANT: Array[Vector4] = [
	Vector4(-78.0, -34.0, 0.12, 20.0),
	Vector4(-62.0, -21.0, 4.0, 18.0),
	Vector4(-54.0, -10.0, 5.1, 19.0),
	Vector4(-46.0, -7.8, 3.0, 12.4),
	Vector4(-38.0, -13.0, 1.35, 10.6),
	Vector4(-33.4, -20.5, 0.10, 9.0),
]
# Distance across the bed, lift, and degree of graphite compression.
const SECTION: Array[Vector3] = [
	Vector3(-0.15, 0.00, 0.00),
	Vector3(-0.08, 0.00, 0.035),
	Vector3(0.00, 0.00, 0.10),
	Vector3(0.10, 0.013, 0.24),
	Vector3(0.17, 0.044, 0.40),
	Vector3(0.178, 0.14, 0.68),
	Vector3(0.144, 0.30, 0.92),
	Vector3(0.063, 0.50, 0.96),
	Vector3(0.010, 0.66, 0.90),
	Vector3(0.032, 0.81, 0.90),
	Vector3(0.115, 0.94, 0.69),
	Vector3(0.25, 1.00, 0.31),
	Vector3(0.45, 0.94, 0.11),
	Vector3(0.67, 0.82, 0.26),
	Vector3(0.87, 0.57, 0.37),
	Vector3(1.10, 0.23, 0.22),
	Vector3(1.36, 0.036, 0.08),
	Vector3(1.46, 0.00, 0.00),
]
const SHELF: Array[Vector3] = [
	Vector3(-0.17, 0.00, 0.00),
	Vector3(-0.07, 0.00, 0.047),
	Vector3(0.00, 0.00, 0.13),
	Vector3(0.045, 0.065, 0.34),
	Vector3(0.095, 0.265, 0.68),
	Vector3(0.138, 0.59, 0.79),
	Vector3(0.165, 0.86, 0.57),
	Vector3(0.211, 0.975, 0.22),
	Vector3(0.36, 1.00, 0.13),
	Vector3(0.545, 0.91, 0.17),
	Vector3(0.80, 0.64, 0.22),
	Vector3(1.14, 0.23, 0.10),
	Vector3(1.46, 0.00, 0.00),
]
const STATION_STEPS := 6

var footprints: Array[PackedVector2Array] = []
var _paint := ShaderMaterial.new()


func _ready() -> void:
	_paint.shader = SURFACE
	_paint.set_shader_parameter("paper", PAPER)
	_paint.set_shader_parameter("graphite", GRAPHITE)
	_paint.set_shader_parameter("impression", PIGMENT)
	_paint.set_shader_parameter("impression_center", IMPRESSION)
	_light()

	var ground := PlaneMesh.new()
	ground.size = Vector2(182.0, 190.0)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "Exposed paper"
	floor_mesh.mesh = ground
	var exposed := _paint.duplicate() as ShaderMaterial
	exposed.set_shader_parameter("compressed", 0.0)
	floor_mesh.material_override = exposed
	floor_mesh.position.z = -29.0
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mesh)

	_ridge("Weathered distant bed", DISTANT, SECTION, -1.0, false)
	_ridge("Graphite pressure ridge", LEFT, SECTION, -1.0, true)
	_ridge("Low burnished shelf", RIGHT, SHELF, 1.0, true)


func _light() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#e5e1da")
	var air := WorldEnvironment.new()
	air.environment = environment
	add_child(air)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46.0, -139.0, 0.0)
	sun.light_color = Color("#fffdf7")
	sun.light_energy = 0.14
	sun.shadow_enabled = true
	sun.shadow_blur = 4.5
	sun.directional_shadow_max_distance = 64.0
	add_child(sun)


func _ridge(label: String, stations: Array[Vector4], section: Array[Vector3], side: float, contact: bool) -> void:
	var sampled: Array[Vector4] = []
	for index: int in range(stations.size() - 1):
		var before := stations[maxi(0, index - 1)]
		var start := stations[index]
		var finish := stations[index + 1]
		var after := stations[mini(stations.size() - 1, index + 2)]
		for step: int in STATION_STEPS:
			var t := float(step) / STATION_STEPS
			var at := start.cubic_interpolate(finish, before, after, t)
			# The longitudinal station spacing is independent of the section curvature.
			at.x = lerpf(start.x, finish.x, t)
			sampled.append(at)
	sampled.append(stations.back())
	var span := section.size()
	var points := PackedVector3Array()
	var inside := PackedVector2Array()
	var outside := PackedVector2Array()
	for at: Vector4 in sampled:
		for band: Vector3 in section:
			var swelling := sin(at.x * 1.35 + band.x * 8.1) * 0.036 + sin(at.x * 0.47 + band.x * 11.0) * 0.05
			var lift := band.y * at.z * (1.0 + swelling)
			var height := lift + 0.003 if band.x < 0.16 else lift - 0.017
			points.append(Vector3(at.y + side * band.x * at.w, height, at.x))
		inside.append(Vector2(at.y, at.x))
		outside.append(Vector2(points[-1].x, at.x))

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in sampled.size():
		for column: int in span:
			var along := points[mini(row + 1, sampled.size() - 1) * span + column] \
				- points[maxi(row - 1, 0) * span + column]
			var across := points[row * span + mini(column + 1, span - 1)] \
				- points[row * span + maxi(column - 1, 0)]
			surface.set_normal(along.cross(across).normalized() * side)
			surface.set_color(Color(section[column].z, 0.0, 0.0))
			surface.add_vertex(points[row * span + column])

	for row: int in range(sampled.size() - 1):
		for column: int in range(span - 1):
			var a := row * span + column
			var b := a + 1
			var c := a + span
			var d := c + 1
			if side < 0.0:
				for i: int in [a, c, b, b, c, d]:
					surface.add_index(i)
			else:
				for i: int in [a, b, c, b, d, c]:
					surface.add_index(i)
	var ridge := MeshInstance3D.new()
	ridge.name = label
	ridge.mesh = surface.commit()
	ridge.material_override = _paint
	add_child(ridge)
	if contact:
		outside.reverse()
		inside.append_array(outside)
		footprints.append(inside)
