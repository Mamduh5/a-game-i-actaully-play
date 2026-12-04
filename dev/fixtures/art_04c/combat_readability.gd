extends Node3D
## Temporary ground marks for visual review. There are no hits, enemies or rules here.

const Terrain := preload("terrain.gd")
const Piece := preload("mesh_piece.gd")
const INK := preload("cue_paint.gdshader")
const RING_AT := Vector2(-0.22, 4.35)
const RING_DIAMETER := 4.60
const SWEEP_AT := Vector2(4.12, 4.40)
const SWEEP_SIZE := Vector2(2.18, 6.8)

var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	_place("Circular warning swatch", RING_AT, Vector2.ONE * RING_DIAMETER, true, Color("#c45c36"))
	_place("Directional warning swatch", SWEEP_AT, SWEEP_SIZE, false, Color("#ae5245"))
	hide()


func present(seconds: float) -> void:
	if not visible:
		return
	for index: int in _materials.size():
		var phase := fposmod(seconds / 4.1 + index * 0.29, 1.0)
		_materials[index].set_shader_parameter("phase", phase)


func _place(title: String, center: Vector2, size: Vector2, disk: bool, color: Color) -> void:
	var material := ShaderMaterial.new()
	material.shader = INK
	material.set_shader_parameter("disk", disk)
	material.set_shader_parameter("ink", color)
	material.render_priority = 3
	_materials.append(material)
	var rows: Array[PackedVector3Array] = []
	var shades := PackedColorArray()
	for row: int in 15:
		var points := PackedVector3Array()
		for col: int in 15:
			var local := Vector2(col, row) / 14.0 - Vector2.ONE * 0.5
			var at := center + (local * size).rotated(0.28 if not disk else 0.0)
			points.append(Vector3(at.x, Terrain.height(at) + 0.037, at.y))
		rows.append(points)
		shades.append(Color.WHITE)
	var decal := Piece.instance(self, title, Piece.strips(rows, shades, true), material)
	decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
