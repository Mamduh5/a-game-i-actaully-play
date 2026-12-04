extends RefCounted
## Reusable volumetric forms with metre dimensions. The site supplies composition.

const Piece := preload("res://dev/fixtures/art_04c/mesh_piece.gd")


static func tube(host: Node3D, title: String, track: PackedVector3Array, widths: PackedVector2Array,
		paint: Material, detail: float = 0.07) -> MeshInstance3D:
	var rings: Array[PackedVector3Array] = []
	var colors := PackedColorArray()
	var previous := (track[1] - track[0]).normalized()
	var reference := Vector3.BACK if absf(previous.y) > 0.90 else Vector3.UP
	var x := previous.cross(reference).normalized()
	for index: int in track.size():
		var tangent := (track[mini(index + 1, track.size() - 1)] - track[maxi(0, index - 1)]).normalized()
		x = (Quaternion(previous, tangent) * x).normalized()
		var y := x.cross(tangent).normalized()
		previous = tangent
		var ring := PackedVector3Array()
		for k: int in 19:
			var a := float(k) * TAU / 18.0
			var flute := 1.0 + detail * (sin(a * 5.0 + index * 0.45) + sin(a * 3.0 - index * 0.28) * 0.58)
			ring.append(track[index] + (x * cos(a) * widths[index].x + y * sin(a) * widths[index].y) * flute)
		rings.append(ring)
		colors.append(Color.WHITE)
	return Piece.instance(host, title, Piece.strips(rings, colors, true), paint)


static func outcrop(host: Node3D, title: String, at: Vector2, size: Vector3, angle: float,
		ground: Callable, paint: Material) -> MeshInstance3D:
	var rings: Array[PackedVector3Array] = []
	var colors := PackedColorArray()
	var base: float = ground.call(at)
	var seed := at.x * 0.75 + at.y * 0.44
	var radii: Array[float] = [0.93, 1.00, 0.95, 0.87, 0.75, 0.47, 0.008]
	var lifts: Array[float] = [-0.54, 0.08, 0.34, 0.60, 0.82, 0.91, 0.90]
	for band: int in radii.size():
		var ring := PackedVector3Array()
		for step: int in 15:
			var a := TAU * float(step) / 14.0
			var split := 1.0 + 0.11 * sin(a * 3.0 + seed) + 0.07 * cos(a * 5.0 - seed * 0.4)
			var r := radii[band] * split
			var delta := Vector2(cos(a) * size.x * 0.5 * r, sin(a) * size.z * 0.5 * r)
			delta += Vector2(-0.114, 0.08) * size.x * lifts[band]
			delta = delta.rotated(angle)
			var p := at + delta
			var seam := sin(a * 2.0 + 0.3 * band + seed) * 0.11 + cos(a * 5.0 - seed) * 0.037
			var y := base + lifts[band] * size.y + r * seam * size.y + delta.x * 0.15
			if band == 0:
				y = minf(y, float(ground.call(p)) - 0.23)
			ring.append(Vector3(p.x, y, p.y))
		rings.append(ring)
		colors.append(Color.WHITE)
	return Piece.instance(host, title, Piece.strips(rings, colors, true), paint)


static func box(host: Node3D, title: String, center: Vector3, size: Vector3, paint: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := Piece.instance(host, title, mesh, paint)
	part.position = center
	return part


static func cylinder(host: Node3D, title: String, center: Vector3, radius: float, height: float,
		paint: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 32
	mesh.rings = 1
	var part := Piece.instance(host, title, mesh, paint)
	part.position = center
	return part


static func arch(host: Node3D, title: String, at: Vector3, width: float, spring: float,
		trim: float, depth: float, paint: Material, broken: bool = false) -> void:
	var r := width * 0.5
	for side: float in [-1.0, 1.0]:
		var span := trim * (1.09 if broken and side < 0.0 else 1.0)
		var centre := at + Vector3(side * (r + span * 0.51), 0.0, 0.0)
		box(host, title + " plinth", centre + Vector3(0.0, 0.20, 0.0),
			Vector3(span * 1.42, 0.62, depth * 1.23), paint)
		for level: int in 4:
			var h := spring * 0.25
			var plumb := 0.022 * cos(level * 2.8 + side) if broken else 0.0
			box(host, title + " pier", centre + Vector3(plumb, h * (level + 0.5), 0.0),
				Vector3(span * (1.12 - level * 0.025), h + 0.006, depth * (1.03 - level * 0.018)), paint)
		box(host, title + " spring course", centre + Vector3(0.0, spring - 0.09, 0.0),
			Vector3(span * 1.21, 0.28, depth * 1.14), paint)
	for index: int in 13:
		if broken and index in [0, 1, 2, 3, 4, 5, 6]:
			continue
		var a := float(index) * PI / 13.0 + 0.009
		var b := float(index + 1) * PI / 13.0 - 0.009
		var rough := 0.12 * sin(index * 1.74) if broken else 0.026 * sin(index)
		var inner_radius := r
		var outer_radius := r + trim + rough
		var origin := at + Vector3.UP * spring
		var rings: Array[PackedVector3Array] = []
		for zz: float in [-0.5, 0.5]:
			var ring := PackedVector3Array()
			for pair: Vector2 in [Vector2(a, inner_radius), Vector2(b, inner_radius), Vector2(b, outer_radius),
					Vector2(a, outer_radius), Vector2(a, inner_radius)]:
				ring.append(origin + Vector3(cos(pair.x) * pair.y, sin(pair.x) * pair.y, zz * depth))
			rings.append(ring)
		var wedges := Piece.strips(rings, PackedColorArray([Color.WHITE, Color.WHITE]), false)
		# Two fans close the front and rear faces of each fitted stone.
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for face: int in 2:
			for j: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(rings[face][j if face == 0 else posmod(4 - j, 4)])
		tool.generate_normals()
		tool.commit(wedges)
		Piece.instance(host, title + " voussoir", wedges, paint)
