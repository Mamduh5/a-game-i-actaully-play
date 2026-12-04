extends RefCounted
## Registered vertical art with an opaque root profile fitted to the sampled ground.

const COLUMNS := 24
const SUBDIVISIONS := 16


static func root_profile(texture: Texture2D, nominal: float) -> PackedFloat32Array:
	var surface := texture.get_image()
	var profile := PackedFloat32Array()
	for index: int in range(COLUMNS + 1):
		var x := roundi(float(index) / COLUMNS * (surface.get_width() - 1))
		var selected := nominal
		for y: int in range(surface.get_height() - 1, floori(surface.get_height() * 0.68), -1):
			if surface.get_pixel(x, y).a > 0.38:
				selected = float(y) / (surface.get_height() - 1)
				break
		profile.append(selected)
	return profile


static func fitted(texture: Texture2D, profile: PackedFloat32Array, root: Vector2, metres: float,
		at: Vector2, yaw: float, surface: Callable, embedded: float = 0.025, splay: float = 0.0) -> ArrayMesh:
	var width := metres * float(texture.get_width()) / float(texture.get_height())
	var ground: float = surface.call(at)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for column: int in range(COLUMNS + 1):
		var u := float(column) / COLUMNS
		var x := (u - root.x) * width
		var v_contact := profile[column]
		for row: int in range(SUBDIVISIONS + 1):
			# The fixed contact row maps to the photographed opaque root edge.
			var r := float(row) / SUBDIVISIONS
			var v := lerpf(0.0, v_contact, r / 0.875) if r <= 0.875 else lerpf(v_contact, 1.0, (r - 0.875) / 0.125)
			var z := splay * smoothstep(0.54, 0.96, v)
			var toe: float = surface.call(at + Vector2(x, z).rotated(-yaw))
			var ground_weight := smoothstep(v_contact - 0.28, v_contact - 0.025, v)
			var correction := toe - ground + (v_contact - root.y) * metres - embedded
			tool.set_uv(Vector2(u, v))
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(x, (root.y - v) * metres + correction * ground_weight, z))
	for column: int in COLUMNS:
		for row: int in SUBDIVISIONS:
			var a := column * (SUBDIVISIONS + 1) + row
			var b := a + SUBDIVISIONS + 1
			for i: int in [a, b, a + 1, b, b + 1, a + 1]:
				tool.add_index(i)
	return tool.commit()


static func worst_root_gap(mesh: ArrayMesh, at: Vector2, yaw: float, surface: Callable) -> float:
	var raw := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = raw[Mesh.ARRAY_VERTEX]
	var ground: float = surface.call(at)
	var maximum := -INF
	for column: int in range(COLUMNS + 1):
		var p := vertices[column * (SUBDIVISIONS + 1) + 14]
		var support: float = surface.call(at + Vector2(p.x, p.z).rotated(-yaw))
		maximum = maxf(maximum, p.y + ground - support)
	return maximum
