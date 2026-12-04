extends RefCounted
## Indexed scene primitives. Artwork and metre dimensions are assigned by their callers.


static func strips(rings: Array[PackedVector3Array], colors: PackedColorArray, smoothing: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not smoothing:
		tool.set_smooth_group(-1)
	var count := rings[0].size()
	for row: int in range(rings.size() - 1):
		for col: int in range(count - 1):
			var corners: Array[Vector2i] = [Vector2i(col, row), Vector2i(col + 1, row),
				Vector2i(col, row + 1), Vector2i(col + 1, row + 1)]
			for index: int in [0, 1, 2, 1, 3, 2]:
				var corner := corners[index]
				tool.set_uv(Vector2(float(corner.x) / (count - 1), float(corner.y) / (rings.size() - 1)))
				tool.set_color(colors[corner.y])
				tool.add_vertex(rings[corner.y][corner.x])
	if smoothing:
		tool.index()
	tool.generate_normals()
	return tool.commit()


static func instance(host: Node3D, title: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.name = title
	model.mesh = mesh
	model.material_override = material
	host.add_child(model)
	return model
