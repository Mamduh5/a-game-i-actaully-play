extends Node2D
## Temporary forms for comparing projected height, mass and ground contact.

enum Kind { HOUSE, BUILDING, CRATE, DOORWAY, PASSAGE, TREE, SMALL, HUMAN, MONSTER, BOSS }

const UNITS_PER_METRE := 26.5
const ELEVATION_FACTOR := 0.7071067811865476
const DOOR_JAMB_METRES := 0.30
const PASSAGE_JAMB_METRES := 1.05
const INK := Color("#504b41")
const GRID_INK := Color("#857c6c")
const WALL := Color("#d6c1a7")
const ROOF := Color("#ae9c86")
const RUST := Color("#a77365")
const FOLIAGE := Color("#969d80")
const TRUNK := Color("#9d8469")

var kind: Kind
var title: String
var dimensions: String
# Width, ground depth, and upright height in metres. Openings store clear width.
var size_metres: Vector3


static func project_ground(point: Vector2) -> Vector2:
	return Vector2(point.x, point.y * ELEVATION_FACTOR)


func overlaps_cover(body: Rect2) -> bool:
	var height := size_metres.z * UNITS_PER_METRE * ELEVATION_FACTOR
	var width := size_metres.x * UNITS_PER_METRE
	if kind == Kind.TREE:
		var trunk_half := UNITS_PER_METRE * (0.72 if size_metres.z > 15.0 else 0.24)
		var trunk := Rect2(position - Vector2(trunk_half, height * 0.66), Vector2(trunk_half * 2.0, height * 0.66))
		var canopy := Rect2(position - Vector2(width * 0.5, height), Vector2(width, height * 0.52))
		return body.intersects(trunk) or body.intersects(canopy)
	if kind in [Kind.HOUSE, Kind.BUILDING]:
		var top := height + size_metres.y * UNITS_PER_METRE * ELEVATION_FACTOR
		return body.intersects(Rect2(position - Vector2(width * 0.5, top), Vector2(width, top)))
	return false


func _draw() -> void:
	match kind:
		Kind.HOUSE, Kind.BUILDING: _building()
		Kind.CRATE: _crate()
		Kind.DOORWAY, Kind.PASSAGE: _opening()
		Kind.TREE: _tree()
		_: _creature()


func _building() -> void:
	var half := size_metres.x * UNITS_PER_METRE * 0.5
	var back := size_metres.y * UNITS_PER_METRE * ELEVATION_FACTOR
	var rise := size_metres.z * UNITS_PER_METRE * ELEVATION_FACTOR
	var house := kind == Kind.HOUSE
	var eave := rise * 0.65 if house else rise
	var left_front := Vector2(-half, -eave)
	var right_front := Vector2(half, -eave)
	var left_back := left_front - Vector2(0, back)
	var right_back := right_front - Vector2(0, back)
	if house:
		var ridge := Vector2(0, -rise - back * 0.5)
		var ridge_left := ridge - Vector2(half, 0)
		var ridge_right := ridge + Vector2(half, 0)
		_face([left_back, right_back, ridge_right, ridge_left], ROOF.lightened(0.25))
		_face([ridge_left, ridge_right, right_front, left_front], ROOF)
		for index: int in range(1, 5):
			var t := float(index) / 5.0
			draw_line(left_front.lerp(ridge_left, t), right_front.lerp(ridge_right, t), Color(INK, 0.28), 0.65, true)
	else:
		_face([left_back, right_back, right_front, left_front], ROOF.lightened(0.26))
		draw_rect(Rect2(left_back + Vector2(6, 5), Vector2(half * 2.0 - 12.0, back - 10.0)), GRID_INK, false, 0.7, true)
	_face([left_front, right_front, Vector2(half, 0), Vector2(-half, 0)], WALL)
	if not house:
		draw_line(Vector2(-half, -rise * 0.50), Vector2(half, -rise * 0.50), GRID_INK, 1.25, true)
		for x: float in [-0.58, 0.0, 0.58]:
			_window(Vector2(half * x, -rise * 0.72), 12.0, 19.0)
	for x: float in [-0.61, 0.61]:
		_window(Vector2(half * x, -eave * 0.27), 13.0, 16.0)
	var door_height := 2.2 * UNITS_PER_METRE * ELEVATION_FACTOR
	var door_width := 1.35 * UNITS_PER_METRE
	var door := Rect2(-door_width * 0.5, -door_height, door_width, door_height)
	draw_rect(door, ROOF.darkened(0.23))
	draw_rect(door, INK, false, 0.9, true)
	draw_line(Vector2(0, -door_height), Vector2.ZERO, Color(INK, 0.48), 0.55, true)


func _window(center: Vector2, width: float, height: float) -> void:
	var size := Vector2(width, height)
	var frame := Rect2(center - size * 0.5, size)
	draw_rect(frame, Color("#77786c"))
	draw_rect(frame, INK, false, 0.9, true)
	draw_line(center - Vector2(width * 0.5, 0), center + Vector2(width * 0.5, 0), WALL, 0.7, true)


func _crate() -> void:
	var half := size_metres.x * UNITS_PER_METRE * 0.5
	var back := size_metres.y * UNITS_PER_METRE * ELEVATION_FACTOR
	var rise := size_metres.z * UNITS_PER_METRE * ELEVATION_FACTOR
	_box(-half, half, back, rise, Color("#b99b78"))
	draw_line(Vector2(-half + 2, -2), Vector2(half - 2, 2 - rise), INK, 1.0, true)


func _opening() -> void:
	var doorway := kind == Kind.DOORWAY
	var gap := size_metres.x * UNITS_PER_METRE * 0.5
	var jamb := (DOOR_JAMB_METRES if doorway else PASSAGE_JAMB_METRES) * UNITS_PER_METRE
	var back := size_metres.y * UNITS_PER_METRE * ELEVATION_FACTOR
	var rise := size_metres.z * UNITS_PER_METRE * ELEVATION_FACTOR
	var fill := WALL.darkened(0.09) if doorway else ROOF.lightened(0.22)
	_box(-gap - jamb, -gap, back, rise, fill)
	_box(gap, gap + jamb, back, rise, fill)
	if doorway:
		draw_set_transform(Vector2(0, -rise))
		_box(-gap - jamb, gap + jamb, back, 0.24 * UNITS_PER_METRE * ELEVATION_FACTOR, fill)
		draw_set_transform(Vector2.ZERO)


func _tree() -> void:
	var half := size_metres.x * UNITS_PER_METRE * 0.5
	var rise := size_metres.z * UNITS_PER_METRE * ELEVATION_FACTOR
	var large := size_metres.z > 15.0
	var base := (0.72 if large else 0.24) * UNITS_PER_METRE
	_face([Vector2(-base, 0), Vector2(-base * 0.48, -rise * 0.66), Vector2(base * 0.36, -rise * 0.69),
		Vector2(base * 0.60, -rise * 0.042), Vector2(base, 0), Vector2(base * 0.33, rise * 0.005)], TRUNK)
	for branch: float in [-1.0, 1.0]:
		draw_line(Vector2.ZERO, Vector2(branch * base * 0.40, -rise * 0.59), Color(INK, 0.42), 0.8, true)
		draw_line(Vector2(branch * base * 0.34, -rise * 0.31), Vector2(branch * half * 0.59, -rise * 0.70), TRUNK, base * 0.56, true)
	# Layered silhouette with the top exactly at the projected crown height.
	_face([Vector2(-half * 0.86, -rise * 0.56), Vector2(-half, -rise * 0.69), Vector2(-half * 0.80, -rise * 0.83),
		Vector2(-half * 0.43, -rise * 0.92), Vector2(-half * 0.09, -rise), Vector2(half * 0.31, -rise * 0.96),
		Vector2(half * 0.74, -rise * 0.87), Vector2(half, -rise * 0.75), Vector2(half * 0.88, -rise * 0.59),
		Vector2(half * 0.62, -rise * 0.51), Vector2(half * 0.12, -rise * 0.48), Vector2(-half * 0.35, -rise * 0.51)],
		FOLIAGE)
	draw_polyline(PackedVector2Array([Vector2(-half * 0.78, -rise * 0.70), Vector2(-half * 0.39, -rise * 0.82),
		Vector2(half * 0.02, -rise * 0.84), Vector2(half * 0.38, -rise * 0.76), Vector2(half * 0.76, -rise * 0.69)]),
		Color(INK, 0.33), 1.2, true)


func _creature() -> void:
	var half := size_metres.x * UNITS_PER_METRE * 0.5
	var rise := size_metres.z * UNITS_PER_METRE * ELEVATION_FACTOR
	var head := minf(half * 0.42, rise * 0.10)
	_face([Vector2(-half * 0.54, 0), Vector2(-half * 0.48, -rise * 0.44), Vector2(-half * 0.97, -rise * 0.65),
		Vector2(-half, -rise * 0.79), Vector2(-half * 0.40, -rise * 0.91), Vector2(half * 0.42, -rise * 0.91),
		Vector2(half, -rise * 0.79), Vector2(half * 0.92, -rise * 0.64), Vector2(half * 0.46, -rise * 0.44),
		Vector2(half * 0.63, 0), Vector2(half * 0.23, 0), Vector2(0, -rise * 0.24), Vector2(-half * 0.18, 0)], RUST)
	draw_circle(Vector2(0, head - rise), head, RUST.darkened(0.16), true, -1.0, true)
	draw_line(Vector2(-half * 0.48, -rise * 0.53), Vector2(half * 0.45, -rise * 0.53), Color(INK, 0.34), 0.7, true)


func _box(left: float, right: float, back: float, rise: float, fill: Color) -> void:
	_face([Vector2(left, -rise), Vector2(left, -rise - back), Vector2(right, -rise - back), Vector2(right, -rise)],
		fill.lightened(0.25))
	_face([Vector2(left, 0), Vector2(left, -rise), Vector2(right, -rise), Vector2(right, 0)], fill)


func _face(points: PackedVector2Array, fill: Color) -> void:
	draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, INK, 0.70, true)
