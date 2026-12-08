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


var _materials: Array[ShaderMaterial] = []
var _textures: Dictionary[String, Texture2D] = {}
var _masks: Dictionary[Texture2D, Image] = {}
var _cover: Array[MeshInstance3D] = []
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
	_build_site()


	_records_in_paper()
	_make_lamps()
	var drawn := _mesh(_marks.commit(), _material(preload("mark.gdshader")))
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


func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	_materials.append(material)
	return material


func _texture(label: String) -> Texture2D:
	if not _textures.has(label):
		_textures[label] = load("res://dev/fixtures/kite_weir/art/" + label + ".png") as Texture2D
	return _textures[label]


func _mesh(geometry: Mesh, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = geometry
	item.material_override = material
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(self if parent == null else parent).add_child(item)
	return item


func _build_site() -> void:
	pass


func _stone_material(_stonework: bool) -> ShaderMaterial:
	return null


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


func _block(stones: SurfaceTool, p: Vector2, size: Vector2, y: float, thickness: float) -> void:
	var d := size * 0.5
	var top := PackedVector3Array([
		Vector3(p.x - d.x, y, p.y - d.y), Vector3(p.x + d.x, y, p.y - d.y),
		Vector3(p.x + d.x, y, p.y + d.y), Vector3(p.x - d.x, y, p.y + d.y),
	])
	for i: int in range(1, top.size() - 1):
		_face(stones, top[0], top[i], top[i + 1])
	for i: int in top.size():
		var a := top[i]
		var b := top[(i + 1) % top.size()]
		var below := Vector3.DOWN * thickness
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
	var mat := _material(preload("card.gdshader"))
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


func _ground_contact(p: Vector2, radius: float, visual_width: float) -> void:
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
