extends "res://dev/fixtures/art_04d/ground.gd"
## Terrain samples shared with the sculpts, contact ink and the existing terrain pick.

const RELIEF := "res://dev/fixtures/art_04e/runtime/relief.json"

var recipe: Dictionary
var heights: PackedFloat64Array
var cover: PackedFloat64Array
var path: Array
var valid := false


func _init(kind: int) -> void:
	super(kind)
	var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(RELIEF))
	if not decoded is Dictionary:
		return
	recipe = decoded
	var size: Array = recipe.get("grid", [])
	var origin_at: Array = recipe.get("origin", [])
	if size.size() != 2 or origin_at.size() != 2 or not is_equal_approx(float(recipe.get("step", 0.0)), STEP):
		return
	if Vector2i(int(size[0]), int(size[1])) != GRID or Vector2(origin_at[0], origin_at[1]) != ORIGIN:
		return
	heights = PackedFloat64Array(recipe.get("heights", []))
	cover = PackedFloat64Array(recipe.get("cover", []))
	path = recipe.get("path", [])
	valid = heights.size() == GRID.x * GRID.y and cover.size() == heights.size() and path.size() >= 2


func raw(at: Vector2) -> float:
	return _sample(heights, at)


func root_cover(at: Vector2) -> float:
	return _sample(cover, at)


func _sample(points: PackedFloat64Array, at: Vector2) -> float:
	var grid := ((at - ORIGIN) / STEP).clamp(Vector2.ZERO, Vector2(GRID) - Vector2.ONE * 1.0001)
	var floor_at := grid.floor()
	var u := grid - floor_at
	var i := int(floor_at.y) * GRID.x + int(floor_at.x)
	var row_a := lerpf(points[i], points[i + 1], u.x)
	var row_b := lerpf(points[i + GRID.x], points[i + GRID.x + 1], u.x)
	return lerpf(row_a, row_b, u.y)


func path_profile(z: float) -> Vector2:
	var start: Array = path[0]
	for index: int in range(1, path.size()):
		var end: Array = path[index]
		if z <= float(end[0]):
			var t := smoothstep(float(start[0]), float(end[0]), z)
			return Vector2(lerpf(start[1], end[1], t), lerpf(start[2], end[2], t))
		start = end
	return Vector2(start[1], start[2])


func _pigment(at: Vector2) -> Color:
	var shape := path_profile(at.y)
	var rough := sin(at.x * 1.23 - at.y * 0.62) * 0.38 + cos(at.x * 2.74 + at.y * 1.62) * 0.19
	var edge := absf(at.x - shape.x) + rough - shape.y
	var paper := 1.0 - smoothstep(-1.42, 1.02, edge)
	var fold := 0.5 + 0.5 * sin(at.x * 0.66 + at.y * 0.48) * cos(at.x * 0.26 - at.y * 0.49)
	var moss := (1.0 - paper) * (0.42 + fold * 0.45)
	var stone := smoothstep(0.28, 0.56, 1.0 - normal(at).y + fold * 0.35) * 0.38
	return Color(paper, moss, stone, root_cover(at))
