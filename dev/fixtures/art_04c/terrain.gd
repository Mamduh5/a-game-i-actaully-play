extends RefCounted
## The authored High Pools site. Coordinates and profile widths are in metres.

const WATER_LEVEL := -0.91
const UPPER_WATER := 3.94
const FALL_X := -10.8
const FALL_LIP := -11.0
const FALL_FOOT := -8.35
const CAVE_X := -4.45
const CAVE_MOUTH := -10.15
const CAVE_END := -16.40
const COAST_WIDTH := 1.45
const BOUNDS := Rect2(-52.0, -59.0, 103.0, 103.0)
const LIMITS := Rect2(-23.5, -25.5, 46.0, 46.0)
const CELL := 0.48
const COAST: Array[Vector2] = [
	Vector2(-59.0, -10.6), Vector2(-29.0, -8.3), Vector2(-19.0, -8.5),
	Vector2(-13.0, -8.55), Vector2(-10.2, -8.6), Vector2(-8.5, -7.65),
	Vector2(-6.8, -5.6), Vector2(-5.2, -4.0), Vector2(-3.6, -3.75),
	Vector2(-1.5, -2.82), Vector2(0.9, -3.13), Vector2(2.7, -4.3),
	Vector2(4.2, -5.35), Vector2(6.3, -6.05), Vector2(9.2, -8.4),
	Vector2(12.8, -12.4), Vector2(17.0, -16.5), Vector2(21.0, -21.0),
	Vector2(28.0, -23.6), Vector2(44.0, -31.0),
]
# Depth, inner toe and transition width of the east spur. The narrow middle
# interval is the escarpment. Both ends expand into walkable grades.
const SPUR: Array[Vector3] = [
	Vector3(-59.0, 0.0, 13.0), Vector3(-31.0, 3.8, 12.0),
	Vector3(-25.0, 4.5, 10.2), Vector3(-21.1, 4.6, 9.4),
	Vector3(-18.2, 4.2, 7.1), Vector3(-16.2, 4.8, 3.0),
	Vector3(-14.4, 5.0, 1.42), Vector3(-11.8, 5.15, 1.20),
	Vector3(-9.6, 5.94, 1.43), Vector3(-7.8, 6.81, 1.71),
	Vector3(-5.0, 7.7, 3.2), Vector3(-2.5, 7.85, 5.5),
	Vector3(1.0, 6.9, 8.9), Vector3(6.0, 6.4, 9.0),
	Vector3(11.0, 7.75, 9.65), Vector3(20.0, 8.6, 10.2),
	Vector3(44.0, 10.0, 16.0),
]


static func shore(z: float) -> float:
	for index: int in range(1, COAST.size()):
		var next := COAST[index]
		if z <= next.x:
			var prior := COAST[index - 1]
			return lerpf(prior.y, next.y, clampf(inverse_lerp(prior.x, next.x, z), 0.0, 1.0))
	return COAST.back().y


static func spur(z: float) -> Vector2:
	for index: int in range(1, SPUR.size()):
		var next := SPUR[index]
		if z <= next.x:
			var prior := SPUR[index - 1]
			var t := clampf(inverse_lerp(prior.x, next.x, z), 0.0, 1.0)
			return Vector2(prior.y, prior.z).lerp(Vector2(next.y, next.z), t)
	var last: Vector3 = SPUR.back()
	return Vector2(last.y, last.z)


static func _land(x: float, z: float) -> float:
	var ravine := minf(shore(z) - x, x - (-21.15 + 0.23 * minf(z, 7.0) - maxf(z - 7.0, 0.0) * 0.67))
	var bench := 0.20 + sin(z * 0.31 + 0.21 * x) * 0.075 + sin(x * 0.56 - z * 0.09) * 0.045
	bench += smoothstep(15.0, 35.0, -z) * 0.40
	var bank := smoothstep(-0.16, COAST_WIDTH, ravine)
	var bowl := -1.66 - smoothstep(1.3, 7.5, ravine) * 2.15 + sin(x * 0.67 + z * 0.43) * 0.19
	var y := lerpf(bench, bowl, bank)

	var toe := spur(z)
	var bent := x - toe.x
	var grade := smoothstep(0.0, toe.y, bent)
	var scarp := 1.0 - smoothstep(1.45, 2.65, toe.y)
	var shifted := bent / toe.y + sin(z * 1.83) * 0.062 + sin(z * 0.65) * 0.072
	var exposed_steps := (0.26 * smoothstep(0.00, 0.20, shifted)
		+ 0.39 * smoothstep(0.35, 0.54, shifted)
		+ 0.35 * smoothstep(0.63, 0.93, shifted))
	var climb := lerpf(grade, exposed_steps, scarp * 0.76)
	var shelves := sin(z * 0.60) * 0.14 + sin(x * 0.86 + z * 0.55) * 0.09
	y += (4.18 + shelves) * climb
	y += (sin(z * 0.28) + sin(x * 0.49 + z * 0.33)) * 0.35 * smoothstep(15.0, 24.0, x)

	var head := ((1.0 - smoothstep(FALL_LIP - 0.35, FALL_LIP + 1.1, z))
		* (1.0 - smoothstep(-8.95, -7.45, x)))
	var channel := absf(x - (FALL_X + sin((z - FALL_LIP) * 0.25) * 0.44))
	var head_floor := UPPER_WATER - 0.49 + smoothstep(1.35, 3.25, channel) * 1.22
	head_floor += sin(x * 0.57 + z * 0.73) * 0.16 + sin(z * 0.41) * 0.08
	return lerpf(y, head_floor, head)


static func height(at: Vector2) -> float:
	# Use the same two triangles as the visible terrain mesh.
	var grid := (at - BOUNDS.position) / CELL
	var base := grid.floor()
	var local := grid - base
	var p := BOUNDS.position + base * CELL
	var b := _land(p.x + CELL, p.y)
	var c := _land(p.x, p.y + CELL)
	if local.x + local.y <= 1.0:
		var a := _land(p.x, p.y)
		return a + (b - a) * local.x + (c - a) * local.y
	var d := _land(p.x + CELL, p.y + CELL)
	return d + (b - d) * (1.0 - local.y) + (c - d) * (1.0 - local.x)


static func _ground_color(p: Vector2, y: float, normal: Vector3) -> Color:
	var river := p.x - shore(p.y)
	var top := smoothstep(0.58, 0.965, normal.y)
	var bench := 1.0 - smoothstep(0.60, 1.33, length_on_bench(p))
	var shoulder := 0.5 + 0.5 * sin(p.x * 0.57 + p.y * 0.12 + sin(p.y * 0.55) * 0.57)
	var crevice := 0.5 + 0.5 * cos(p.x * 1.26 + p.y * 0.48 + sin(p.y * 0.87) * 1.56)
	var paper := clampf(top * (0.25 + 0.70 * bench + 0.21 * shoulder)
		* smoothstep(-0.44, 0.98, river), 0.0, 0.94)
	# Wet graphite and granular soil stay at the water line and in rock pockets.
	var wet := 1.0 - smoothstep(WATER_LEVEL - 0.25, WATER_LEVEL + 1.08, y)
	var soil := top * (1.0 - bench) * smoothstep(0.65, 0.98, crevice) * (1.0 - wet) * 0.66
	var cave_dry := ((1.0 - smoothstep(CAVE_MOUTH - 0.43, CAVE_MOUTH + 0.32, p.y))
		* smoothstep(CAVE_END - 0.8, CAVE_END, p.y)
		* (1.0 - smoothstep(1.75, 2.45, absf(p.x - CAVE_X))))
	return Color(paper * (1.0 - cave_dry * 0.43), soil, wet, 1.0 - cave_dry * 0.36)


static func length_on_bench(p: Vector2) -> float:
	return ((p - Vector2(1.75, 7.9)) / Vector2(8.15, 9.65)).length()


static func mesh() -> ArrayMesh:
	var columns := floori(BOUNDS.size.x / CELL) + 1
	var rows := floori(BOUNDS.size.y / CELL) + 1
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in rows:
		for col: int in columns:
			var p := BOUNDS.position + Vector2(col, row) * CELL
			var y := _land(p.x, p.y)
			var dx := _land(p.x + 0.19, p.y) - _land(p.x - 0.19, p.y)
			var dz := _land(p.x, p.y + 0.19) - _land(p.x, p.y - 0.19)
			var normal := Vector3(-dx, 0.38, -dz).normalized()
			tool.set_normal(normal)
			tool.set_color(_ground_color(p, y, normal))
			tool.add_vertex(Vector3(p.x, y, p.y))
	for row: int in range(rows - 1):
		for col: int in range(columns - 1):
			var a := row * columns + col
			var b := a + 1
			var c := a + columns
			var d := c + 1
			for index: int in [a, b, c, b, d, c]:
				tool.add_index(index)
	return tool.commit()
