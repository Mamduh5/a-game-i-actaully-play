extends Node3D
## Registered, material-specific deposits on the terrain triangles.

const Terrain := preload("terrain.gd")
const Piece := preload("mesh_piece.gd")
const SHADER := preload("ground_marks.gdshader")
const ART: Array[Texture2D] = [
	preload("art/lichen-fracture.png"), preload("art/scree.png"), preload("art/moss-pocket.png"),
	preload("art/pressure-lines.png"), preload("art/paper-scuff.png"), preload("art/slate-chips.png"),
]
# X, Z, length at the ground, and source cell.
const DEPOSITS: Array[Vector4] = [
	Vector4(-6.78, 7.26, 4.75, 0), Vector4(-3.43, 5.32, 2.76, 1),
	Vector4(-5.08, 2.56, 3.46, 5), Vector4(-3.51, -0.3, 3.77, 0),
	Vector4(-3.8, -2.70, 3.72, 1), Vector4(-5.33, -5.63, 4.52, 3),
	Vector4(-7.5, -7.31, 3.15, 2), Vector4(-7.69, -10.71, 3.72, 0),
	Vector4(-2.05, -9.20, 3.26, 2), Vector4(-0.39, -12.88, 4.10, 5),
	Vector4(-4.12, -12.1, 2.56, 3), Vector4(-3.46, -15.26, 2.23, 1),
	Vector4(-10.87, 11.02, 4.55, 3), Vector4(-14.23, 14.5, 5.02, 0),
	Vector4(-5.91, 9.12, 4.01, 2), Vector4(-3.79, 7.56, 3.01, 5),
	Vector4(-2.87, 10.98, 4.49, 4), Vector4(2.13, 12.38, 4.67, 4),
	Vector4(4.31, 6.26, 2.59, 1), Vector4(5.91, 2.42, 4.44, 4),
	Vector4(5.16, 8.13, 3.17, 4), Vector4(6.86, 10.87, 3.15, 3),
	Vector4(7.2, 14.0, 5.47, 0), Vector4(5.63, 16.53, 3.66, 5),
	Vector4(9.47, 4.15, 5.19, 5), Vector4(10.18, 7.33, 4.02, 2),
	Vector4(11.36, 1.63, 4.20, 3), Vector4(11.78, -1.83, 4.53, 0),
	Vector4(13.13, 2.10, 3.51, 2), Vector4(9.12, -4.65, 4.40, 0),
	Vector4(7.04, -7.24, 4.66, 3), Vector4(7.11, -11.83, 4.30, 5),
	Vector4(5.76, -14.15, 3.92, 0), Vector4(5.55, -16.52, 3.77, 1),
	Vector4(8.1, -18.93, 3.83, 4), Vector4(11.61, -14.47, 4.60, 2),
	Vector4(10.71, -10.61, 4.31, 1), Vector4(-18.7, -6.4, 5.60, 5),
]


func _ready() -> void:
	var paints: Array[ShaderMaterial] = []
	for i: int in ART.size():
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("plate", ART[i])
		material.set_shader_parameter("strength", 0.48 if i == 4 else 0.70)
		material.render_priority = -3
		paints.append(material)
	for spec: Vector4 in DEPOSITS:
		var at := Vector2(spec.x, spec.y)
		var orientation := -0.42 + sin(spec.x * 2.1 + spec.y) * 0.39
		var size := Vector2(spec.z, spec.z * 0.86)
		_put(at, size, orientation, paints[int(spec.w)])


func _put(at: Vector2, size: Vector2, angle: float, paint: ShaderMaterial) -> void:
	var radius := size.length() * 0.5
	var lower := ((at - Vector2.ONE * radius - Terrain.BOUNDS.position) / Terrain.CELL).floor()
	var upper := ((at + Vector2.ONE * radius - Terrain.BOUNDS.position) / Terrain.CELL).ceil()
	var count := Vector2i(upper - lower) + Vector2i.ONE
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: int in count.y:
		for x: int in count.x:
			var p := Terrain.BOUNDS.position + (lower + Vector2(x, z)) * Terrain.CELL
			var y := Terrain.height(p)
			var dx := Terrain.height(p + Vector2(0.18, 0.0)) - Terrain.height(p - Vector2(0.18, 0.0))
			var dz := Terrain.height(p + Vector2(0.0, 0.18)) - Terrain.height(p - Vector2(0.0, 0.18))
			tool.set_normal(Vector3(-dx, 0.36, -dz).normalized())
			tool.set_uv((p - at).rotated(-angle) / size + Vector2.ONE * 0.5)
			tool.add_vertex(Vector3(p.x, y + 0.014, p.y))
	for z: int in range(count.y - 1):
		for x: int in range(count.x - 1):
			var a := z * count.x + x
			for i: int in [a, a + 1, a + count.x, a + 1, a + count.x + 1, a + count.x]:
				tool.add_index(i)
	var mark := Piece.instance(self, "Weathering and surface fibres", tool.commit(), paint)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
