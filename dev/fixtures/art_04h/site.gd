extends Node3D
## The authored embankment, paving and art anchors live in metres.

const METRE := 26.5
const BANK_BOTTOM := -0.81
const WATER_Y := -0.40
const BRIDGE_Z := -4.0
const FORD_Z := 8.6
const BRIDGE_HALF := 1.28
const FORD_HALF := 1.63
const LIMIT := Rect2(-21.0, -15.0, 43.0, 30.8)

const GROUND := preload("ground.gdshader")
const CHANNEL := preload("water.gdshader")
const CARD := preload("card.gdshader")
const MARK := preload("mark.gdshader")
const ART := "res://dev/fixtures/art_04h/art/"

var _materials: Array[ShaderMaterial] = []
var _textures: Dictionary[String, Texture2D] = {}
var _masks: Dictionary[Texture2D, Image] = {}
var _cover: Array[MeshInstance3D] = []
var _contacts: Array[Vector3] = []
var _channel_lamps: Array[MeshInstance3D] = []
var _dust: Array[MeshInstance3D] = []
var _marks := SurfaceTool.new()
var _last_night := -1.0
var _structural: Array[MeshInstance3D] = []
var _reduced_detail := Node3D.new()


func _ready() -> void:
	add_child(_reduced_detail)
	_marks.begin(Mesh.PRIMITIVE_TRIANGLES)
	_terrain()
	_water()
	_crossings()
	_scenery()
	_pencil_marks()
	_records_in_paper()
	_make_lamps()
	var drawn := _mesh(_marks.commit(), _material(MARK))
	drawn.name = "Surface registered graphite marks"


static func river(z: float) -> float:
	return 10.8 + z * 0.22 + 2.25 * sin(z * 0.215 + 1.15)


static func channel_width(z: float) -> float:
	return 1.90 + 0.42 * sin(z * 0.29 - 0.15)


static func shelf_shape(p: Vector2, at: Vector2, radius: Vector2) -> float:
	return 1.0 - smoothstep(0.0, 1.0, ((p - at) / radius).length())


static func bed(p: Vector2) -> float:
	var upland := 0.064 + 0.09 * sin(p.x * 0.42 + 1.0) * sin(p.y * 0.32)
	upland += 1.49 * shelf_shape(p, Vector2(-13.2, -4.7), Vector2(8.2, 8.8))
	upland += 1.23 * shelf_shape(p, Vector2(19.7, -9.1), Vector2(7.7, 13.0))
	upland += 1.47 * shelf_shape(p, Vector2(-10.7, -19.2), Vector2(26.8, 8.1))
	upland += 0.34 * shelf_shape(p, Vector2(-13.2, 10.1), Vector2(6.5, 7.4))
	var edge := absf(p.x - river(p.y)) - channel_width(p.y)
	var cut := smoothstep(-0.64, 0.82, edge + sin(p.y * 3.1) * 0.051)
	return lerpf(BANK_BOTTOM, upland, cut)


static func deck(p: Vector2, across: float) -> float:
	var dist := absf(p.x - river(across))
	var is_upper := across == BRIDGE_Z
	var midpoint := 0.37 if is_upper else -0.11
	var reach := 3.95 if is_upper else 3.70
	var amount := 1.0 - smoothstep(2.30, reach, dist)
	return maxf(bed(p), lerpf(bed(p), midpoint + 0.055 * cos(dist), amount))


static func height(p: Vector2) -> float:
	if absf(p.y - BRIDGE_Z) < BRIDGE_HALF and absf(p.x - river(BRIDGE_Z)) < 3.95:
		return deck(p, BRIDGE_Z)
	if absf(p.y - FORD_Z) < FORD_HALF and absf(p.x - river(FORD_Z)) < 3.70:
		return deck(p, FORD_Z)
	return bed(p)


static func world(p: Vector2, lift: float = 0.0) -> Vector3:
	return Vector3(p.x, height(p) + lift, p.y)


func install_contacts(world_2d_root: Node2D) -> void:
	var shoreline := StaticBody2D.new()
	shoreline.name = "Shoreline and stone footprints"
	world_2d_root.add_child(shoreline)
	var border := PackedVector2Array([LIMIT.position, Vector2(LIMIT.end.x, LIMIT.position.y),
		LIMIT.end, Vector2(LIMIT.position.x, LIMIT.end.y), LIMIT.position])
	for i: int in range(border.size() - 1):
		_segment(shoreline, border[i], border[i + 1])
	var banks := [Vector2(LIMIT.position.y, BRIDGE_Z - BRIDGE_HALF),
		Vector2(BRIDGE_Z + BRIDGE_HALF, FORD_Z - FORD_HALF),
		Vector2(FORD_Z + FORD_HALF, LIMIT.end.y)]
	for sign_at: float in [-1.0, 1.0]:
		for reach: Vector2 in banks:
			var steps := ceili((reach.y - reach.x) / 0.72)
			var previous := _shore_contact(reach.x, sign_at)
			for index: int in range(1, steps + 1):
				var next := _shore_contact(lerpf(reach.x, reach.y, float(index) / float(steps)), sign_at)
				_segment(shoreline, previous, next)
	for crossing: Vector2 in [Vector2(BRIDGE_Z, BRIDGE_HALF), Vector2(FORD_Z, FORD_HALF)]:
		for rim: float in [-crossing.y, crossing.y]:
			var z := crossing.x + rim
			_segment(shoreline, _shore_contact(z, -1.0), _shore_contact(z, 1.0))
	for foot: Vector3 in _contacts:
		var shape := CircleShape2D.new()
		shape.radius = foot.y * METRE
		var contact := CollisionShape2D.new()
		contact.shape = shape
		contact.position = Vector2(foot.x, foot.z) * METRE
		shoreline.add_child(contact)


static func _segment(shoreline: StaticBody2D, a: Vector2, b: Vector2) -> void:
	var edge := SegmentShape2D.new()
	edge.a = a * METRE
	edge.b = b * METRE
	var contact := CollisionShape2D.new()
	contact.shape = edge
	shoreline.add_child(contact)


static func _shore_contact(z: float, side: float) -> Vector2:
	return Vector2(river(z) + side * (channel_width(z) + 0.15), z)


func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	_materials.append(material)
	return material


func _texture(label: String) -> Texture2D:
	if not _textures.has(label):
		_textures[label] = load(ART + label + ".png") as Texture2D
	return _textures[label]


func _mesh(geometry: Mesh, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = geometry
	item.material_override = material
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(self if parent == null else parent).add_child(item)
	return item


func _stone_material(stonework: bool) -> ShaderMaterial:
	var mat := _material(GROUND)
	for name_of_map: String in ["paper", "silt", "slate"]:
		mat.set_shader_parameter(name_of_map, _texture(name_of_map))
	mat.set_shader_parameter("stonework", stonework)
	return mat


func _terrain() -> void:
	var patch := PlaneMesh.new()
	patch.size = Vector2(90.0, 78.0)
	patch.subdivide_width = 194
	patch.subdivide_depth = 170
	var arrays := patch.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for index: int in points.size():
		var p := Vector2(points[index].x, points[index].z - 6.0)
		var y := bed(p)
		var dx := bed(p + Vector2(0.08, 0.0)) - y
		var dz := bed(p + Vector2(0.0, 0.08)) - y
		points[index] = Vector3(p.x, y, p.y)
		normals[index] = Vector3(-dx, 0.08, -dz).normalized()
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var terrain := ArrayMesh.new()
	terrain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var land := _mesh(terrain, _stone_material(false))
	land.name = "Terrain"
	_structural.append(land)


func _water() -> void:
	var mat := _material(CHANNEL)
	mat.set_shader_parameter("watercolor", _texture("watercolor"))
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for row: int in range(269):
		var z := -45.0 + float(row) * 0.29
		for side: int in [0, 1]:
			strip.set_uv(Vector2(float(side), z * 0.06))
			strip.add_vertex(Vector3(river(z) + (float(side) * 2.0 - 1.0) * (channel_width(z) + 0.42),
					WATER_Y, z))
	var flow := _mesh(strip.commit(), mat)
	flow.name = "Watercourse"
	_structural.append(flow)


func _crossings() -> void:
	var stones := SurfaceTool.new()
	stones.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stonework := _stone_material(true)
	var random := RandomNumberGenerator.new()
	random.seed = 40508
	for crossing: Vector2 in [Vector2(BRIDGE_Z, BRIDGE_HALF), Vector2(FORD_Z, FORD_HALF)]:
		var z := crossing.x
		var center := river(z)
		var reach := 3.96 if z == BRIDGE_Z else 3.72
		var count := 9 if z == BRIDGE_Z else 6
		for i: int in range(count):
			var left := center - reach + float(i) * (reach * 2.0 / count)
			var right := left + reach * 2.0 / count
			var gap := 0.025 if z == BRIDGE_Z else 0.047
			var low := z - crossing.y + random.randf_range(0.0, 0.09)
			var high := z + crossing.y - random.randf_range(0.0, 0.09)
			var p := PackedVector2Array([
				Vector2(left + gap, low + 0.15), Vector2(left + 0.18, low),
				Vector2(right - 0.22, low), Vector2(right - gap, low + 0.20),
				Vector2(right - gap, high - 0.18), Vector2(right - 0.20, high),
				Vector2(left + 0.20, high), Vector2(left + gap, high - 0.15),
			])
			var top := PackedVector3Array()
			for corner: Vector2 in p:
				top.append(Vector3(corner.x, deck(corner, z) + 0.016, corner.y))
			_prism(stones, top, 0.34 if z == BRIDGE_Z else 0.16)
		if z == BRIDGE_Z:
			for sign_at: float in [-1.0, 1.0]:
				for x: float in [-2.55, 1.88]:
					var post := Vector2(center + x, z + sign_at * (crossing.y - 0.06))
					_block(stones, post, Vector2(0.63, 0.29), deck(post, z) + 0.23, 0.52)
					_contact_mark(post, Vector2(0.5, 0.27), 0.27)
					_stroke(post + Vector2(-0.27, -sign_at * 0.24), post + Vector2(0.27, -sign_at * 0.24),
							0.065, Color(0.33, 0.29, 0.28, 0.53))
	_spill_stones(stones)
	_bedrock(stones, Vector2(-7.00, -6.45), Vector2(3.57, 1.22))
	_bedrock(stones, Vector2(0.02, -6.45), Vector2(3.68, 1.22))
	var paving := _mesh(stones.commit(), stonework)
	paving.name = "Crossings and plinth beds"
	_structural.append(paving)


func _bedrock(stones: SurfaceTool, p: Vector2, size: Vector2) -> void:
	var top := PackedVector3Array()
	for corner: Vector2 in [Vector2(-0.5, -0.34), Vector2(-0.39, -0.53), Vector2(0.26, -0.51),
			Vector2(0.48, -0.38), Vector2(0.51, 0.31), Vector2(0.39, 0.42),
			Vector2(-0.28, 0.48), Vector2(-0.51, 0.30)]:
		top.append(world(p + corner * size, 0.125))
	_prism(stones, top, 0.36)


func write_geometry(destination: String) -> Error:
	var source := Node3D.new()
	source.name = "Kite Weir"
	for shape: MeshInstance3D in _structural:
		var mesh := MeshInstance3D.new()
		mesh.name = shape.name
		mesh.mesh = shape.mesh
		mesh.transform = shape.transform
		source.add_child(mesh)
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var result := document.append_from_scene(source, state)
	if result == OK:
		result = document.write_to_filesystem(state, destination)
	source.free()
	return result


func _spill_stones(stones: SurfaceTool) -> void:
	# Exposed remnants of the apron show the paths to water while leaving the court open.
	var random := RandomNumberGenerator.new()
	random.seed = 7288
	var chain: Array[Vector2] = [
		Vector2(-8.26, -5.60), Vector2(-7.38, -5.52), Vector2(-6.47, -5.49),
		Vector2(-4.11, -5.28), Vector2(-3.14, -5.19), Vector2(-2.23, -5.21),
		Vector2(-0.72, -5.38), Vector2(0.10, -5.31), Vector2(0.92, -5.24),
		Vector2(4.43, -4.24), Vector2(5.31, -4.39), Vector2(6.25, -4.45),
		Vector2(4.76, -3.57), Vector2(5.66, -3.56), Vector2(6.40, -3.45),
		Vector2(7.22, 7.91), Vector2(7.87, 8.3), Vector2(8.55, 8.48),
		Vector2(7.23, 9.51), Vector2(7.88, 9.33), Vector2(8.52, 9.25),
		Vector2(-11.73, -3.18), Vector2(-11.56, -3.88), Vector2(-11.34, -4.56),
		Vector2(-9.69, 5.0), Vector2(-9.05, 5.33), Vector2(-8.66, 5.70),
	]
	for p: Vector2 in chain:
		var prism := PackedVector3Array()
		var radius := Vector2(random.randf_range(0.29, 0.52), random.randf_range(0.23, 0.39))
		for index: int in 6:
			var angle := float(index) * TAU / 6.0 + 0.19
			var edge := p + Vector2.from_angle(angle) * radius * random.randf_range(0.76, 1.18)
			prism.append(world(edge, random.randf_range(0.023, 0.045)))
		_prism(stones, prism, 0.102)
		_contact_mark(p + Vector2(0.07, 0.047), radius * 1.65, 0.37)


func _block(stones: SurfaceTool, p: Vector2, size: Vector2, y: float, thickness: float) -> void:
	var d := size * 0.5
	var top := PackedVector3Array([
		Vector3(p.x - d.x, y, p.y - d.y), Vector3(p.x + d.x, y, p.y - d.y),
		Vector3(p.x + d.x, y, p.y + d.y), Vector3(p.x - d.x, y, p.y + d.y),
	])
	_prism(stones, top, thickness)


func _prism(stones: SurfaceTool, top: PackedVector3Array, thickness: float) -> void:
	var below := Vector3.DOWN * thickness
	for i: int in range(1, top.size() - 1):
		_face(stones, top[0], top[i], top[i + 1])
	for i: int in top.size():
		var a := top[i]
		var b := top[(i + 1) % top.size()]
		_face(stones, b, a, a + below)
		_face(stones, b, a + below, b + below)


static func _face(stones: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	stones.set_normal(normal)
	stones.add_vertex(a)
	stones.add_vertex(b)
	stones.add_vertex(c)


func card(label: String, p: Vector2, width: float, foot: Vector2,
		breeze: float = 0.0, occludes: bool = false, lift: float = 0.0,
		tint: Color = Color.WHITE, parent: Node3D = null) -> MeshInstance3D:
	var texture := _texture(label)
	var quad_size := Vector2(width, width * float(texture.get_height()) / float(texture.get_width()))
	var plane := QuadMesh.new()
	plane.size = quad_size
	plane.subdivide_width = 6 if breeze > 0.0 else 0
	plane.subdivide_depth = 6 if breeze > 0.0 else 0
	var mat := _material(CARD)
	mat.set_shader_parameter("illustration", texture)
	mat.set_shader_parameter("breeze", breeze)
	mat.set_shader_parameter("phase", p.x * 1.77 + p.y * 0.51)
	mat.set_shader_parameter("tint", tint)
	var item := _mesh(plane, mat, parent)
	item.name = label
	item.rotation_degrees.x = -45.0
	var center := Vector3((0.5 - foot.x) * quad_size.x, (foot.y - 0.5) * quad_size.y, 0.0)
	item.set_meta(&"foot_offset", item.basis * center)
	item.set_meta(&"coverage", 1.0)
	item.position = world(p, lift) + item.basis * center
	if occludes:
		_cover.append(item)
		if not _masks.has(texture):
			_masks[texture] = texture.get_image()
	return item


func _scenery() -> void:
	# Horizontal placement of the two feet is registered to the source drawing.
	card("weir_frame", Vector2(-3.5, -6.45), 10.95, Vector2(0.5, 0.961), 0.0, true, 0.103)
	card("weir_sail", Vector2(-3.5, -6.45), 10.95, Vector2(0.5, 0.961), 0.10, true, 0.118)
	_ground_contact(Vector2(-7.00, -6.45), 1.36, 2.0)
	_ground_contact(Vector2(0.02, -6.45), 1.38, 2.0)

	var solids: Array[Array] = [
		["shelf", -13.75, -8.6, 6.30, 0.54, 0.83, 1.66],
		["fork", -15.00, -6.72, 2.10, 0.53, 0.95, 0.70],
		["bank_slate", -10.20, -5.65, 3.60, 0.49, 0.91, 0.93],
		["salt_tree", -9.90, 4.00, 5.25, 0.25, 0.96, 0.49],
		["bank_slate", -11.90, 7.45, 4.00, 0.52, 0.90, 1.21],
		["gauge", -6.85, 0.40, 2.90, 0.51, 0.91, 0.84],
		["wind_post", -7.55, 6.7, 1.10, 0.40, 0.94, 0.24],
		["fork", 3.27, -13.99, 2.35, 0.54, 0.96, 0.67],
		["fins", 15.80, -10.20, 6.50, 0.53, 0.92, 1.10],
		["bank_slate", 17.32, -2.42, 3.63, 0.49, 0.92, 0.91],
		["wind_post", 6.60, -5.53, 1.31, 0.42, 0.96, 0.24],
		["wind_post", 14.65, -2.13, 1.17, 0.44, 0.95, 0.23],
		["gauge", 17.25, 3.0, 2.50, 0.51, 0.91, 0.74],
		["bank_slate", 19.0, 7.70, 4.25, 0.49, 0.92, 0.95],
		["fins", -11.12, -13.9, 5.60, 0.59, 0.91, 1.08],
		["shelf", -18.36, 3.65, 6.00, 0.53, 0.94, 1.45],
		["fork", -14.7, 13.12, 3.05, 0.55, 0.95, 0.77],
		["salt_tree", 19.35, 11.84, 5.10, 0.25, 0.96, 0.48],
		["shelf", -20.3, -13.5, 6.70, 0.52, 0.91, 1.65],
	]
	for spec: Array in solids:
		var p := Vector2(spec[1], spec[2])
		card(spec[0], p, spec[3], Vector2(spec[4], spec[5]), 0.0, true, -0.128 if spec[0] == "bank_slate" else -0.045)
		_ground_contact(p, spec[6], spec[3] * 0.40)

	var distance: Array[Array] = [
		["fins", -23.8, -23.8, 10.6], ["fork", -16.0, -21.9, 4.3],
		["shelf", -10.8, -26.5, 12.2], ["fins", -0.5, -22.2, 8.6],
		["fork", 6.9, -25.5, 4.4], ["fins", 16.5, -24.8, 9.8],
		["shelf", 23.7, -17.4, 11.7], ["fork", 23.3, -25.6, 5.1],
		["salt_tree", -3.9, -18.7, 5.6], ["salt_tree", 12.4, -18.1, 4.9],
		["fins", -25.0, -11.9, 9.2], ["fins", 24.8, 5.50, 10.1],
		["fins", -15.7, 20.9, 9.4], ["shelf", 5.5, 21.8, 5.6],
		["bank_slate", 15.2, 19.5, 5.0], ["shelf", -25.8, 11.6, 8.1],
	]
	for spec: Array in distance:
		card(spec[0], Vector2(spec[1], spec[2]), spec[3], Vector2(0.52, 0.94),
			0.0, false, -0.14, Color(0.81, 0.88, 0.94))
		_contact_mark(Vector2(spec[1], spec[2] + 0.09), Vector2(spec[3] * 0.28, 0.91), 0.22)

	var random := RandomNumberGenerator.new()
	random.seed = 40408
	for z: float in [-16.7, -14.9, -12.65, -9.7, -7.8, -0.8, 1.66, 4.1, 5.8, 11.4, 13.9, 16.2]:
		for side: float in [-1.0, 1.0]:
			var x := river(z) + (channel_width(z) + random.randf_range(0.63, 1.10)) * side
			var p := Vector2(x, z)
			card("reed", p, random.randf_range(0.57, 1.25), Vector2(0.54, 0.98), 0.09,
					false, 0.0, Color(0.88, 0.94, 0.95))
			_contact_mark(p, Vector2(0.65, 0.31), 0.22)
			var sidecar := p + Vector2(side * 0.74, random.randf_range(-0.65, 0.78))
			card("straw", sidecar, random.randf_range(0.38, 0.86), Vector2(0.54, 0.94),
					0.05, false, 0.0, Color.WHITE, _reduced_detail)
	for p: Vector2 in [Vector2(-12.4, -2.3), Vector2(-13.3, -2.5), Vector2(-8.5, -1.9),
		Vector2(-10.6, 3.7), Vector2(-7.6, -8.1), Vector2(-7.8, -9.0),
		Vector2(0.5, -7.0), Vector2(2.3, -10.4), Vector2(-15.2, 8.45), Vector2(-14.4, 8.5),
		Vector2(17.24, -5.75), Vector2(19.68, -6.2), Vector2(-18.8, -10.5), Vector2(-5.7, 12.8),
		Vector2(2.9, 11.3), Vector2(5.8, 7.2), Vector2(2.5, -11.8), Vector2(5.25, -1.43)]:
		card("straw", p, random.randf_range(0.69, 1.53), Vector2(0.49, 0.94), 0.052)
		_contact_mark(p, Vector2(0.61, 0.34), 0.19)


func _ground_contact(p: Vector2, radius: float, visual_width: float) -> void:
	_contacts.append(Vector3(p.x, radius, p.y))
	_contact_mark(p + Vector2(0.02, -0.11), Vector2(visual_width * 0.71, radius * 0.62), 0.57)
	_contact_mark(p + Vector2(0.37, -0.22), Vector2(visual_width * 0.96, radius * 0.74), 0.26)


func _contact_mark(p: Vector2, size: Vector2, weight: float) -> void:
	var graphite := Color(0.21, 0.215, 0.246, weight)
	var edge := Color(graphite, 0.0)
	const RAYS := 18
	for i: int in RAYS:
		var a := Vector2.from_angle(float(i) * TAU / RAYS) * size * (0.90 + 0.1 * sin(float(i) * 2.3))
		var b := Vector2.from_angle(float(i + 1) * TAU / RAYS) * size * (0.90 + 0.1 * sin(float(i + 1) * 2.3))
		_mark_triangle(p, p + a * 0.57, p + b * 0.57, graphite, graphite, graphite)
		_mark_triangle(p + a * 0.57, p + a, p + b, graphite, edge, edge)
		_mark_triangle(p + a * 0.57, p + b, p + b * 0.57, graphite, edge, graphite)


func _mark_triangle(a: Vector2, b: Vector2, c: Vector2, ac: Color, bc: Color, cc: Color) -> void:
	_marks.set_color(ac)
	_marks.add_vertex(world(a, 0.026))
	_marks.set_color(bc)
	_marks.add_vertex(world(b, 0.026))
	_marks.set_color(cc)
	_marks.add_vertex(world(c, 0.026))


func _stroke(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	var side := (b - a).normalized().orthogonal() * width * 0.5
	var faint := Color(color, color.a * 0.16)
	_mark_triangle(a - side * 0.34, a + side, b + side * 0.49, faint, color, faint)
	_mark_triangle(a - side * 0.34, b + side * 0.49, b - side, faint, faint, color)


func _pencil_marks() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11626
	for i: int in range(230):
		var z := random.randf_range(-21.0, 20.0)
		if absf(z - BRIDGE_Z) < 1.70 or absf(z - FORD_Z) < 2.06:
			continue
		var sign_at := 1.0 if i % 2 == 0 else -1.0
		var shore := river(z) + (channel_width(z) + random.randf_range(0.44, 1.85)) * sign_at
		var p := Vector2(shore, z)
		var stone := Color(0.34, 0.36, 0.34, random.randf_range(0.21, 0.64))
		_stroke(p, p + Vector2(sign_at * random.randf_range(0.03, 0.24), random.randf_range(0.09, 0.59)),
				random.randf_range(0.015, 0.047), stone)
	for center: Vector2 in [Vector2(-12.5, -6.8), Vector2(-10.7, -7.3), Vector2(-16.0, 3.6),
			Vector2(-11.85, 7.8), Vector2(18.7, 5.4), Vector2(18.3, -8.4), Vector2(-7.9, 11.5),
			Vector2(-6.5, -10.8), Vector2(-16.9, -10.6), Vector2(1.75, -10.2)]:
		for index: int in 25:
			var p := center + Vector2(random.randfn(0.0, 1.06), random.randfn(0.0, 0.52))
			var graphite := Color(0.29, 0.28, 0.31, random.randf_range(0.20, 0.55))
			_stroke(p, p + Vector2(random.randf_range(0.15, 0.76), random.randf_range(-0.27, -0.14)),
					random.randf_range(0.012, 0.036), graphite)


func _records_in_paper() -> void:
	# A survey fan scratched into the silt by the floodworks crew.
	var at := Vector2(-3.50, -3.42)
	var graphite := Color(0.36, 0.33, 0.32, 0.48)
	for index: int in 15:
		var theta := 0.16 + float(index) * 0.197
		var tip := Vector2(cos(theta) * 5.30, sin(theta) * 2.31)
		_stroke(at + tip * 0.85, at + tip * (1.06 if index % 3 == 0 else 0.96), 0.062, graphite)
		for radius: float in [0.84, 1.06]:
			var last := at + tip * radius
			for step: int in range(1, 5):
				var next := theta + float(step) * 0.044
				var sample_at := at + Vector2(cos(next) * 5.30, sin(next) * 2.31) * radius
				_stroke(last, sample_at, 0.048, graphite)
				last = sample_at
	for offset: float in [0.0, 0.18, 0.54]:
		var p := Vector2(-5.1 + offset, 5.3 - offset * 0.12)
		_stroke(p, p + Vector2(2.45, -0.56), 0.042, Color(graphite, 0.21))


func _make_lamps() -> void:
	var stonework := _stone_material(true)
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color("#ffc995")
	for p: Vector2 in [Vector2(-8.6, -2.5), Vector2(7.0, -4.7), Vector2(15.2, -3.8), Vector2(-4.6, 7.0)]:
		var base := bed(p)
		_block(stone, p, Vector2(0.35, 0.35), base + 0.57, 0.58)
		_block(stone, p, Vector2(0.48, 0.48), base + 0.62, 0.083)
		_block(stone, p, Vector2(0.61, 0.51), base + 0.123, 0.17)
		_contact_mark(p, Vector2(0.45, 0.43), 0.44)
		var glow_shape := PrismMesh.new()
		glow_shape.size = Vector3(0.20, 0.23, 0.15)
		var flame := _mesh(glow_shape, flame_mat)
		flame.position = world(p, 0.75)
		flame.rotation.y = p.x
		_channel_lamps.append(flame)
	_mesh(stone.commit(), stonework).name = "Four oil lamps"
	var motes := StandardMaterial3D.new()
	motes.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	motes.albedo_color = Color("#d5ccaa")
	var tuft := BoxMesh.new()
	tuft.size = Vector3(0.035, 0.021, 0.017)
	for index: int in 27:
		var mote := _mesh(tuft, motes, _reduced_detail)
		_dust.append(mote)


func present(time: float, night: float, reduced: bool) -> void:
	if not is_equal_approx(_last_night, night):
		_last_night = night
		for mat: ShaderMaterial in _materials:
			mat.set_shader_parameter("night", night)
	_reduced_detail.visible = not reduced
	for index: int in _channel_lamps.size():
		var flame := _channel_lamps[index]
		flame.scale.y = 0.33 + night * 0.67 + sin(time * 9.5 + float(index) * 2.3) * 0.11
	if not reduced:
		for index: int in _dust.size():
			var phase := float(index) * 2.39996
			var p := Vector2(-2.1 + cos(phase) * 12.0, -2.3 + sin(phase * 2.0) * 12.0)
			var drift := Vector2(fposmod(time * 0.36 + phase, 4.0), sin(time * 0.71 + phase) * 0.73)
			_dust[index].position = world(p + drift, 0.75 + sin(phase + time * 1.2) * 0.38)


func update_cover(camera: Camera3D, foot: Vector3, delta: float) -> int:
	var count := 0
	for item: MeshInstance3D in _cover:
		var blocks := _covers(item, camera.global_position, foot + Vector3.UP * 0.79)
		if blocks:
			count += 1
		var old := float(item.get_meta(&"coverage"))
		var coverage := move_toward(old, 0.24 if blocks else 1.0, delta * 7.0)
		if coverage != old:
			item.set_meta(&"coverage", coverage)
			(item.material_override as ShaderMaterial).set_shader_parameter("coverage", coverage)
	return count


func _covers(item: MeshInstance3D, from: Vector3, to: Vector3) -> bool:
	var start := item.to_local(from)
	var finish := item.to_local(to)
	if signf(start.z) == signf(finish.z) or is_equal_approx(start.z, finish.z):
		return false
	var plane := item.mesh as QuadMesh
	var crossing := start.lerp(finish, start.z / (start.z - finish.z))
	var uv := Vector2(0.5 + crossing.x / plane.size.x, 0.5 - crossing.y / plane.size.y)
	if not Rect2(0.0, 0.0, 1.0, 1.0).has_point(uv):
		return false
	var texture := (item.material_override as ShaderMaterial).get_shader_parameter("illustration") as Texture2D
	var mask := _masks[texture]
	return mask.get_pixel(int(uv.x * mask.get_width()), int(uv.y * mask.get_height())).a >= 0.43
