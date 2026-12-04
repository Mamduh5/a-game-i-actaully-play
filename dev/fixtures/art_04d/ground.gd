extends RefCounted
## A single authored surface per study. Both rendering and placement sample its triangles.

const ORIGIN := Vector2(-38.0, -48.0)
const GRID := Vector2i(145, 149)
const STEP := 0.54
const WILD := 0
const HALL := 1
const ASH := 2

var region: int


func _init(kind: int) -> void:
	region = kind


func channel(z: float) -> float:
	return -6.5 + sin(z * 0.21 + 0.42) * 2.0 + sin(z * 0.087 - 0.4) * 1.35


func raw(at: Vector2) -> float:
	var x := at.x
	var z := at.y
	var soft := sin(x * 0.49 + z * 0.13) * 0.051 + sin(z * 0.43 - x * 0.12) * 0.068
	match region:
		WILD:
			var shoulder := smoothstep(3.6, 12.2, absf(x - 0.75 * sin(z * 0.21)))
			var spur := smoothstep(0.5, 11.7, -z) * smoothstep(0.5, 9.7, x)
			var basin := exp(-((at - Vector2(-4.0, 0.70)) / Vector2(1.70, 2.2)).length_squared())
			return 0.06 + soft + shoulder * (1.04 + 0.48 * sin(z * 0.26 + 0.4)) + spur * 1.72 - basin * 0.29
		HALL:
			var gallery := smoothstep(4.1, 8.0, -x) * smoothstep(0.6, 4.6, -z)
			return gallery * 1.13
		_:
			var d := absf(x - channel(z))
			var bank := smoothstep(1.18, 3.36 + 0.54 * sin(z * 0.22), d)
			var courtyard := smoothstep(2.82, 6.7, x) * smoothstep(0.8, 11.2, -z)
			var ridge := smoothstep(9.4, 19.8, absf(x)) * (1.41 + 0.44 * cos(z * 0.52))
			return soft - 0.87 * (1.0 - bank) + courtyard * 1.13 + ridge


func height(at: Vector2) -> float:
	var grid := (at - ORIGIN) / STEP
	var base := grid.floor()
	var t := grid - base
	var p := ORIGIN + base * STEP
	var b := raw(p + Vector2(STEP, 0.0))
	var c := raw(p + Vector2(0.0, STEP))
	if t.x + t.y <= 1.0:
		var a := raw(p)
		return a + (b - a) * t.x + (c - a) * t.y
	var d := raw(p + Vector2.ONE * STEP)
	return d + (b - d) * (1.0 - t.y) + (c - d) * (1.0 - t.x)


func normal(at: Vector2) -> Vector3:
	var dx := height(at + Vector2(0.17, 0.0)) - height(at - Vector2(0.17, 0.0))
	var dz := height(at + Vector2(0.0, 0.17)) - height(at - Vector2(0.0, 0.17))
	return Vector3(-dx, 0.34, -dz).normalized()


func moisture(at: Vector2) -> float:
	if region == WILD:
		return clampf(0.53 + absf(at.x) * 0.022 + sin(at.y * 0.24) * 0.085, 0.0, 1.0)
	if region == HALL:
		return 0.23
	return 0.12 + (1.0 - smoothstep(0.2, 4.0, absf(at.x - channel(at.y)))) * 0.095


func _pigment(at: Vector2) -> Color:
	var x := at.x
	var z := at.y
	var rolled := sin(x * 1.73 + z * 0.85) * sin(z * 0.66 + 1.4) * 0.15
	if region == HALL:
		var gallery := smoothstep(5.95, 7.8, -x) * smoothstep(1.1, 6.1, -z)
		return Color(gallery, 0.0, 0.0)
	if region == WILD:
		var track := 1.0 - smoothstep(2.6, 6.0 + 0.7 * sin(z * 0.2), absf(x - sin(z * 0.19) * 1.35))
		var leaf := (1.0 - track) * (0.56 + rolled)
		return Color(clampf(track * 0.81 + rolled, 0.0, 1.0), leaf, moisture(at))
	var edge := absf(x - channel(z))
	var silt := 1.0 - smoothstep(1.28, 3.40, edge)
	var exposed := (1.0 - smoothstep(3.5, 11.3, absf(x - 2.2))) * (1.0 - silt * 0.88)
	return Color(exposed * 0.80, smoothstep(2.4, 3.3, edge) * (1.0 - smoothstep(3.3, 5.5, edge)), moisture(at))


func build() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: int in GRID.y:
		for x: int in GRID.x:
			var at := ORIGIN + Vector2(x, z) * STEP
			var dx := raw(at + Vector2(0.23, 0.0)) - raw(at - Vector2(0.23, 0.0))
			var dz := raw(at + Vector2(0.0, 0.23)) - raw(at - Vector2(0.0, 0.23))
			tool.set_normal(Vector3(-dx, 0.46, -dz).normalized())
			tool.set_color(_pigment(at))
			tool.add_vertex(Vector3(at.x, raw(at), at.y))
	for z: int in range(GRID.y - 1):
		for x: int in range(GRID.x - 1):
			var a := z * GRID.x + x
			for index: int in [a, a + 1, a + GRID.x, a + 1, a + GRID.x + 1, a + GRID.x]:
				tool.add_index(index)
	return tool.commit()


func slope(at: Vector2) -> float:
	return rad_to_deg(acos(clampf(normal(at).y, -1.0, 1.0)))
