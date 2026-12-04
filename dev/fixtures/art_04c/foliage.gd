extends Node3D
## The art cards are keyed to their physical roots. Crowns and shade can cross the frame.

const Terrain := preload("terrain.gd")
const Piece := preload("mesh_piece.gd")
const PLANT := preload("foliage.gdshader")
const Anchor := preload("res://dev/fixtures/art_common/terrain_anchor.gd")
const TEX: Array[Texture2D] = [
	preload("art/shore-reeds.png"), preload("art/crevice-shrub.png"), preload("art/fern.png"),
	preload("art/bronze-grass.png"), preload("art/juniper.png"), preload("art/seed-rush.png"),
	preload("art/pine-bent.png"), preload("art/pine-forked.png"),
]
const ROOT_U: Array[float] = [0.49, 0.48, 0.50, 0.49, 0.49, 0.47, 0.63, 0.35]
# Planted x, z, and adult height. The main pines are shown at physical scale.
const TREES: Array[Vector4] = [
	Vector4(10.64, -8.66, 8.4, 6), Vector4(14.7, -10.16, 10.05, 7),
	Vector4(16.1, -22.3, 9.06, 6), Vector4(-16.1, -16.7, 7.1, 7),
	Vector4(-22.65, -13.0, 9.2, 6), Vector4(-18.51, -26.45, 11.1, 7),
	Vector4(2.3, -31.5, 9.55, 6), Vector4(8.6, -31.8, 10.8, 7),
	Vector4(-8.4, -28.4, 8.82, 7), Vector4(24.2, -6.8, 10.7, 6),
	Vector4(18.4, 7.83, 7.35, 7), Vector4(-22.8, 14.87, 7.22, 6),
	Vector4(-23.9, -2.46, 6.20, 6),
]
# Root group position, tallest member, and family.
const PATCHES: Array[Vector4] = [
	Vector4(-9.38, 9.55, 0.91, 0), Vector4(-6.0, 5.92, 0.82, 0),
	Vector4(-4.1, 2.41, 0.78, 5), Vector4(-3.17, -1.14, 1.0, 0),
	Vector4(-4.31, -4.18, 0.62, 3), Vector4(-7.15, -6.82, 0.83, 0),
	Vector4(-8.21, -8.5, 0.88, 5), Vector4(-15.1, -11.95, 0.84, 1),
	Vector4(-14.3, -6.60, 0.72, 5), Vector4(-18.7, -5.37, 1.0, 0),
	Vector4(-22.4, 3.92, 0.91, 1), Vector4(-19.3, 5.62, 0.86, 0),
	Vector4(-25.45, 14.07, 1.34, 5), Vector4(-13.7, 14.19, 0.82, 3),
	Vector4(-2.56, -8.36, 1.02, 2), Vector4(-0.25, -10.24, 0.80, 1),
	Vector4(-0.47, -13.4, 1.12, 1), Vector4(-7.36, -11.51, 1.02, 2),
	Vector4(-7.85, -15.6, 0.83, 1), Vector4(-5.9, -18.32, 0.85, 3),
	Vector4(1.60, -18.44, 1.02, 1), Vector4(5.2, -22.76, 0.84, 4),
	Vector4(5.4, -15.55, 0.77, 3), Vector4(5.45, -13.44, 0.92, 4),
	Vector4(6.27, -8.82, 0.92, 1), Vector4(7.47, -5.5, 0.79, 3),
	Vector4(7.67, -2.12, 0.71, 4), Vector4(8.1, 0.9, 0.98, 3),
	Vector4(7.9, 2.83, 0.71, 1), Vector4(16.8, 4.15, 1.07, 4),
	Vector4(12.49, 7.8, 0.89, 1), Vector4(9.13, 11.4, 0.80, 3),
	Vector4(7.78, 13.76, 0.87, 1), Vector4(11.61, 15.71, 0.83, 3),
	Vector4(8.45, 17.12, 1.12, 5), Vector4(17.85, -7.09, 1.35, 1),
	Vector4(15.48, -8.90, 1.03, 4), Vector4(12.28, -12.27, 0.76, 3),
	Vector4(9.34, -14.57, 0.96, 1), Vector4(7.74, -18.8, 0.73, 3),
	Vector4(12.02, 1.12, 1.22, 4), Vector4(11.62, 1.76, 0.80, 5),
	Vector4(12.31, -1.80, 1.15, 1), Vector4(10.62, -2.28, 0.85, 3),
	Vector4(9.81, 8.15, 0.85, 2), Vector4(8.78, 9.88, 0.94, 4),
	Vector4(12.18, 10.10, 1.29, 3), Vector4(10.87, 11.22, 1.04, 1),
	Vector4(-4.52, 3.48, 1.05, 5), Vector4(-5.78, 5.33, 0.87, 0),
	Vector4(-6.63, 6.71, 1.10, 5), Vector4(-8.66, 10.08, 1.27, 3),
	Vector4(-15.6, -7.34, 1.17, 1), Vector4(-16.7, -6.27, 0.79, 2),
	Vector4(-8.07, -8.51, 1.12, 4), Vector4(-7.32, -7.18, 0.85, 3),
]

var blockers: Array[Vector3] = []
var _paint: Array[ShaderMaterial] = []
var _roots: Array[PackedFloat32Array] = []
var tree_root_gaps: Array[float] = []


func _ready() -> void:
	for i: int in TEX.size():
		var material := ShaderMaterial.new()
		material.shader = PLANT
		material.set_shader_parameter("pigment", TEX[i])
		material.set_shader_parameter("breeze", 0.1 if i < 6 else 0.14)
		_paint.append(material)
		_roots.append(Anchor.root_profile(TEX[i], 0.91 if i >= 6 else 0.93))
	for row: Vector4 in TREES:
		var at := Vector2(row.x, row.y)
		_place(at, row.z, int(row.w), sin(row.x) * 0.14, true)
		blockers.append(Vector3(at.x, at.y, row.z * 0.070))
	for row: Vector4 in PATCHES:
		var at := Vector2(row.x, row.y)
		_place(at, row.z * 1.12, int(row.w), cos(row.y) * 0.47, false)
		var companion := at + Vector2(0.56 * cos(row.y * 2.4), 0.67 * sin(row.x * 2.1))
		_place(companion, row.z * 0.63, posmod(int(row.w) + 3, 6), cos(row.x) * 0.35, false)


func present(seconds: float) -> void:
	for paint: ShaderMaterial in _paint:
		paint.set_shader_parameter("seconds", seconds)


func _place(at: Vector2, height: float, index: int, yaw: float, tree: bool) -> void:
	var ground := Terrain.height(at)
	var rooted_margin := 0.15 if index == 0 or index == 5 else 0.66
	if ground < Terrain.WATER_LEVEL + rooted_margin:
		return
	var texture := TEX[index]
	var datum := Vector2(ROOT_U[index], 0.91 if tree else 0.93)
	var mesh := Anchor.fitted(texture, _roots[index], datum, height, at, yaw, Terrain.height)
	var signpost := Piece.instance(self, "Rooted pine" if tree else "Plant pocket", mesh, _paint[index])
	signpost.rotation.y = yaw
	signpost.position = Vector3(at.x, ground, at.y)
	signpost.extra_cull_margin = 0.30
	if tree:
		tree_root_gaps.append(Anchor.worst_root_gap(mesh, at, yaw, Terrain.height))
	else:
		signpost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
