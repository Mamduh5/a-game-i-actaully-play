extends Node3D
## The authored outcrops, two matched scale examples and the visible grotto shell.

const Terrain := preload("terrain.gd")
const Piece := preload("mesh_piece.gd")
const STONE_WIDTH := 1.55
const NEAR_STONE := Vector2(4.05, 6.25)
const FAR_STONE := Vector2(4.05, -12.95)
const CLEAR_WIDTH := 3.85
const CROWN_CLEARANCE := 2.86
const FIRST_APPROACH := Vector2(4.05, 8.65)
const SECOND_APPROACH := Vector2(4.05, -10.55)
const ARCH_INNER: Array[Vector2] = [
	Vector2(-1.96, -0.32), Vector2(-2.02, 0.78), Vector2(-1.77, 1.97),
	Vector2(-0.99, 2.76), Vector2(0.18, CROWN_CLEARANCE), Vector2(1.19, 2.65),
	Vector2(1.85, 1.80), Vector2(1.93, 0.54), Vector2(1.89, -0.29),
]
const ARCH_OUTER: Array[Vector2] = [
	Vector2(-3.62, -0.72), Vector2(-3.72, 1.39), Vector2(-3.29, 3.37),
	Vector2(-2.02, 4.14), Vector2(-0.38, 4.59), Vector2(1.17, 4.27),
	Vector2(2.80, 3.87), Vector2(3.20, 2.12), Vector2(3.70, -0.73),
]
const FACE: Array[float] = [0.58, 0.41, -0.12, -0.64, -0.69, -0.34, 0.19, 0.68, 0.93]
const BANK_STONES: Array[Vector4] = [
	Vector4(-19.6, -12.8, 5.0, 1.7), Vector4(-17.5, -10.2, 6.2, 1.6),
	Vector4(-16.6, -8.7, 5.1, 2.0), Vector4(-14.8, -9.08, 2.2, 1.83),
	Vector4(-14.8, -10.8, 3.95, 2.2), Vector4(-8.30, -10.5, 2.22, 1.54),
	Vector4(-8.2, -8.25, 1.65, 0.83), Vector4(-6.1, -6.82, 2.36, 0.86),
	Vector4(-8.85, -11.41, 1.44, 1.6), Vector4(-17.35, -10.6, 3.73, 3.3),
	Vector4(-20.16, -6.04, 4.2, 2.6), Vector4(-10.4, 2.7, 4.2, 0.83),
	Vector4(-4.06, -4.9, 1.86, 0.61), Vector4(-3.85, -2.63, 2.03, 0.57),
	Vector4(-3.7, 0.76, 2.67, 0.52), Vector4(-5.0, 2.93, 2.56, 0.6),
	Vector4(-6.8, 4.92, 2.6, 0.77), Vector4(-7.6, 7.2, 3.75, 0.54),
	Vector4(-10.45, 10.35, 3.2, 0.67), Vector4(-14.17, 14.83, 4.62, 1.12),
	Vector4(-8.3, -4.02, 2.73, 0.73), Vector4(-8.7, -0.55, 3.02, 0.86),
	Vector4(-12.9, 3.3, 4.35, 0.61), Vector4(-17.5, 7.32, 5.40, 1.22),
	Vector4(-20.4, 9.8, 4.82, 1.90), Vector4(-28.0, 12.3, 5.10, 2.3),
]
const EAST_STONES: Array[Vector4] = [
	Vector4(7.42, -14.05, 3.7, 0.66), Vector4(7.31, -11.45, 3.8, 1.18),
	Vector4(8.74, -9.33, 4.66, 0.74), Vector4(9.58, -6.7, 5.6, 1.15),
	Vector4(11.42, -6.18, 5.2, 0.67), Vector4(17.75, -2.4, 5.8, 1.04),
	Vector4(18.82, 4.72, 6.1, 1.33), Vector4(17.73, 8.26, 6.7, 2.08),
	Vector4(15.19, 11.1, 5.4, 1.52), Vector4(14.55, 14.14, 7.2, 2.7),
	Vector4(10.65, 16.37, 5.3, 1.87), Vector4(9.15, 18.4, 2.3, 0.79),
	Vector4(10.9, -2.05, 3.9, 0.95), Vector4(13.01, -0.65, 2.8, 0.62),
	Vector4(11.19, 0.35, 4.3, 0.95), Vector4(17.00, 4.3, 4.3, 1.42),
	Vector4(8.84, 9.4, 2.63, 0.65), Vector4(10.51, 9.3, 2.88, 0.92),
	Vector4(-3.3, -20.0, 8.4, 2.2), Vector4(-0.25, -24.8, 8.47, 3.46),
	Vector4(4.76, -27.53, 7.8, 4.37), Vector4(12.9, -25.6, 7.44, 2.21),
	Vector4(-17.19, -28.6, 9.2, 4.32), Vector4(-23.9, -24.6, 8.9, 3.46),
]
const STONE_PROFILE: Array[Vector2] = [
	Vector2(-0.97, -0.37), Vector2(-0.65, -0.94), Vector2(0.27, -0.96),
	Vector2(0.86, -0.64), Vector2(0.97, 0.28), Vector2(0.66, 0.86),
	Vector2(-0.18, 0.98), Vector2(-0.89, 0.57),
]

var footprints: Array[PackedVector2Array] = []
var roof_reveal := 0.0
var _surface: ShaderMaterial
var _roof_paint: ShaderMaterial


func build(material: ShaderMaterial) -> void:
	_surface = material
	_roof_paint = material.duplicate() as ShaderMaterial
	_cave()
	for i: int in BANK_STONES.size():
		var spec := BANK_STONES[i]
		var at := Vector2(spec.x, spec.y)
		var grounded_wet := Terrain.height(at) < 0.04
		var depth := spec.z * (0.36 + 0.10 * sin(float(i) * 3.51))
		var contact := Terrain.LIMITS.has_point(at) and at.x + spec.z * 0.40 > Terrain.shore(at.y)
		_stone("Shore bedding", at, Vector3(spec.z, spec.w, depth),
			0.61 + 0.34 * sin(i * 2.47), grounded_wet, contact)
	for i: int in EAST_STONES.size():
		var spec := EAST_STONES[i]
		var at := Vector2(spec.x, spec.y)
		var depth := spec.z * (0.39 + 0.07 * cos(i * 1.7))
		_stone("Exposed slate", at, Vector3(spec.z, spec.w, depth),
			0.46 + 0.45 * sin(i * 2.13), false, Terrain.LIMITS.has_point(at))
	for at: Vector2 in [NEAR_STONE, FAR_STONE]:
		_stone("Matched slate witness", at, Vector3(STONE_WIDTH, 1.02, 1.24), 0.0, false, true)


func present(at: Vector2, delta: float) -> void:
	var in_cave := is_inside(at)
	roof_reveal = move_toward(roof_reveal, float(in_cave), delta * 4.1)
	_roof_paint.set_shader_parameter("reveal_eye", Vector3(at.x, Terrain.height(at) + 0.83, at.y))
	apply_roof_coverage(roof_reveal)


func apply_roof_coverage(removed: float) -> void:
	_roof_paint.set_shader_parameter("erase_roof", removed)


static func is_inside(at: Vector2) -> bool:
	return (absf(at.x - Terrain.CAVE_X) < CLEAR_WIDTH * 0.51
		and at.y <= Terrain.CAVE_MOUTH + 0.08 and at.y > Terrain.CAVE_END - 0.18)


func _stone(title: String, at: Vector2, size: Vector3, angle: float, wet: bool, contact: bool = false) -> void:
	var rings: Array[PackedVector3Array] = []
	var paint := PackedColorArray()
	var base := Terrain.height(at)
	for band: int in 6:
		var ring := PackedVector3Array()
		var radius: float = [1.03, 1.0, 0.92, 0.83, 0.56, 0.008][band]
		var elevation: float = [-0.82, 0.09, 0.48, 0.76, 0.96, 0.945][band]
		var weight: float = [0.02, 0.024, 0.018, 0.03, 0.24, 0.23][band]
		for index: int in range(STONE_PROFILE.size() + 1):
			var i := index % STONE_PROFILE.size()
			var profile := STONE_PROFILE[i] * Vector2(size.x, size.z) * radius * 0.5
			profile += Vector2(0.21, -0.13) * elevation * size.x * 0.5
			profile = profile.rotated(angle)
			var layering := sin(float(i) * 1.79 + band * 0.8) * 0.1 * radius
			var tilt := profile.x * 0.23 + profile.y * 0.13
			var height := base + elevation * size.y + layering * size.y + tilt
			if band == 0:
				height = minf(height, Terrain.height(at + profile) - 0.24)
			ring.append(Vector3(at.x + profile.x, height, at.y + profile.y))
		rings.append(ring)
		paint.append(Color(weight, 0.025, 0.91 if wet else 0.0, 0.88 + 0.02 * band))
	Piece.instance(self, title, Piece.strips(rings, paint, false), _surface)
	if contact:
		var outline := PackedVector2Array()
		for point: Vector3 in rings[1]:
			outline.append(Vector2(point.x, point.z))
		footprints.append(outline)


func _ring(profile: Array[Vector2], at: float, first: int, last: int, depth: float) -> PackedVector3Array:
	var edge := PackedVector3Array()
	var floor_y := Terrain.height(Vector2(Terrain.CAVE_X, Terrain.CAVE_MOUTH))
	for i: int in range(first, last + 1):
		var point := profile[i]
		var x := Terrain.CAVE_X + point.x + sin(depth * 4.3 + i * 0.98) * depth * 0.22
		var y := floor_y + point.y + depth * sin(i * 1.45 - depth * 3.4) * 0.31
		edge.append(Vector3(x, y, at + FACE[i] * (1.0 - depth * 0.58)))
	return edge


func _cave_piece(label: String, first: int, last: int, reveal: bool) -> void:
	var front := Terrain.CAVE_MOUTH
	var back := Terrain.CAVE_END
	var lower := _ring(ARCH_INNER, front, first, last, 0.0)
	var outer := _ring(ARCH_OUTER, front + 0.18, first, last, 0.0)
	var outer_mid := _ring(ARCH_OUTER, front - 2.4, first, last, 0.23)
	var outer_back := _ring(ARCH_OUTER, back, first, last, 0.8)
	var inner_mid := _ring(ARCH_INNER, front - 2.2, first, last, 0.32)
	var inner_back := _ring(ARCH_INNER, back, first, last, 0.54)
	var break_line := PackedVector3Array()
	for i: int in lower.size():
		var index := first + i
		var edge := lower[i].lerp(outer[i], 0.46 + 0.10 * cos(index * 2.41))
		edge.z += 0.26 + sin(index * 1.7) * 0.24
		break_line.append(edge)
	var rings: Array[PackedVector3Array] = [inner_back, inner_mid, lower, break_line, outer, outer_mid, outer_back]
	var shade := PackedColorArray([Color(0.0, 0.1, 0.15, 0.46), Color(0.0, 0.1, 0.14, 0.64),
		Color(0.01, 0.035, 0.06, 0.74), Color(0.08, 0.013, 0.02, 0.81), Color(0.15, 0.0, 0.0, 0.925),
		Color(0.27, 0.04, 0.0, 1.0), Color(0.30, 0.04, 0.0, 0.91)])
	var shape := Piece.strips(rings, shade, false)
	if reveal:
		var roof := Piece.instance(self, label, shape, _roof_paint)
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shadow := Piece.instance(self, "Grotto roof shadow", shape, _surface)
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	else:
		Piece.instance(self, label, shape, _surface)


func _cave() -> void:
	_cave_piece("West grotto cheek", 0, 2, false)
	_cave_piece("East grotto cheek", 6, 8, false)
	_cave_piece("Grotto roof and lintel", 2, 6, true)
	_stone("Closed grotto back", Vector2(Terrain.CAVE_X, Terrain.CAVE_END - 0.52),
		Vector3(7.1, 4.3, 1.8), -0.03, false)
