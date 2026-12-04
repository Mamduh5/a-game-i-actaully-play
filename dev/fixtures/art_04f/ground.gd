extends "res://dev/fixtures/art_04d/ground.gd"
## The baked bank heights and the track layout are shared by art, picks and foot placement.

const TABLE := "res://dev/fixtures/art_04f/runtime/relief.json"
const BANK_ORIGIN := Vector2(-48.8, -75.0)
const BANK_GRID := Vector2i(185, 199)
var recipe: Dictionary
var heights: PackedFloat64Array
var cover: PackedFloat64Array
var path: Array
var branch: Array
var openings: Array
var valid := false


func _init(kind: int) -> void:
	super(kind)
	var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	if not decoded is Dictionary:
		return
	recipe = decoded
	var dimensions: Array = recipe.get("grid", [])
	var datum: Array = recipe.get("origin", [])
	if dimensions.size() != 2 or datum.size() != 2:
		return
	if Vector2i(int(dimensions[0]), int(dimensions[1])) != BANK_GRID or not Vector2(datum[0], datum[1]).is_equal_approx(BANK_ORIGIN):
		return
	if not is_equal_approx(float(recipe.get("step", 0.0)), STEP):
		return
	heights = PackedFloat64Array(recipe.get("heights", []))
	cover = PackedFloat64Array(recipe.get("cover", []))
	path = recipe.get("path", [])
	branch = recipe.get("branch", [])
	openings = recipe.get("clearings", [])
	valid = heights.size() == BANK_GRID.x * BANK_GRID.y and cover.size() == heights.size() and path.size() > 1


func raw(at: Vector2) -> float:
	return _on_triangles(heights, at)


func height(at: Vector2) -> float:
	return raw(at)


func _on_triangles(points: PackedFloat64Array, at: Vector2) -> float:
	var lattice := ((at - BANK_ORIGIN) / STEP).clamp(Vector2.ZERO, Vector2(BANK_GRID) - Vector2.ONE * 1.0001)
	var corner := lattice.floor()
	var uv := lattice - corner
	var i := int(corner.y) * BANK_GRID.x + int(corner.x)
	var b := points[i + 1]
	var c := points[i + BANK_GRID.x]
	if uv.x + uv.y <= 1.0:
		var a := points[i]
		return a + (b - a) * uv.x + (c - a) * uv.y
	var d := points[i + BANK_GRID.x + 1]
	return d + (b - d) * (1.0 - uv.y) + (c - d) * (1.0 - uv.x)


func track(z: float) -> Vector2:
	var lower: Array = path[0]
	for i: int in range(1, path.size()):
		var upper: Array = path[i]
		if z <= float(upper[0]):
			var weight := smoothstep(float(lower[0]), float(upper[0]), z)
			return Vector2(lerpf(lower[1], upper[1], weight), lerpf(lower[2], upper[2], weight))
		lower = upper
	return Vector2(lower[1], lower[2])


func _pigment(at: Vector2) -> Color:
	var laid := track(at.y)
	var scuffs := sin(at.x * 1.49 - at.y * 0.69) * 0.30 + cos(at.x * 2.84 + at.y * 1.78) * 0.21
	var margin := absf(at.x - laid.x) + scuffs - laid.y
	var paper := 1.0 - smoothstep(-1.42, 0.94, margin)
	var rock := 0.0
	for opening: Array in openings:
		var rim := ((at - Vector2(opening[0], opening[1])) / Vector2(opening[2], opening[3])).length()
		paper = maxf(paper, (1.0 - smoothstep(0.45, 1.12, rim + scuffs * 0.14)) * 0.94)
		if at.y < -12.0:
			rock = maxf(rock, 1.0 - smoothstep(0.3, 1.33, rim))
	for i: int in range(1, branch.size()):
		var a: Array = branch[i - 1]
		var b: Array = branch[i]
		var nearest := Geometry2D.get_closest_point_to_segment(at, Vector2(a[0], a[1]), Vector2(b[0], b[1]))
		var extent := nearest.distance_to(at) + 0.41 * scuffs
		paper = maxf(paper, (1.0 - smoothstep(0.30, 1.67, extent)) * 0.73)
		rock = maxf(rock, (1.0 - smoothstep(0.21, 2.15, extent)) * 0.52)
	var patch := 0.5 + 0.50 * sin(at.x * 0.81 + at.y * 0.32) * cos(at.y * 0.57 - at.x * 0.19)
	var contact := _on_triangles(cover, at)
	var moss := (0.29 + patch * 0.56) * (1.0 - paper * 0.91)
	var slope := 1.0 - normal(at).y
	rock = clampf(rock * 0.74 + smoothstep(0.04, 0.31, slope) * (0.23 + patch * 0.55), 0.0, 1.0)
	return Color(paper, moss, rock, contact)


func build() -> ArrayMesh:
	var ground_mesh := SurfaceTool.new()
	ground_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: int in BANK_GRID.y:
		for x: int in BANK_GRID.x:
			var at := BANK_ORIGIN + Vector2(x, z) * STEP
			ground_mesh.set_normal(normal(at))
			ground_mesh.set_color(_pigment(at))
			ground_mesh.add_vertex(Vector3(at.x, heights[z * BANK_GRID.x + x], at.y))
	for z: int in BANK_GRID.y - 1:
		for x: int in BANK_GRID.x - 1:
			var a := z * BANK_GRID.x + x
			for i: int in [a, a + 1, a + BANK_GRID.x, a + 1, a + BANK_GRID.x + 1, a + BANK_GRID.x]:
				ground_mesh.add_index(i)
	return ground_mesh.commit()
