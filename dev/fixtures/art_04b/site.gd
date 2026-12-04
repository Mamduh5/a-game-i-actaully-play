extends Node3D
## One authored metre-scale site shared by both experimental camera projections.

const ART := "res://dev/fixtures/art_04b/art/"
const FACTOR := 0.7071067811865476
const HOUSE_WIDTH := 6.4
const HOUSE_DEPTH := 5.0
const EAVE := 2.72
const RIDGE := 4.18
const DOOR_WIDTH := 1.70
const DOOR_HEIGHT := 2.20
const DOOR_SPRING := 1.58
const FLOOR := 0.045
const ROAD_WIDTH := 3.2
const ROAD_LENGTH := 11.2
const ROAD_ART_WIDTH := ROAD_WIDTH * 667.0 / 550.0
const PLOT := Rect2(-20.0, -17.7, 40.0, 35.4)
const PLATFORM := Rect2(8.6, 5.2, 7.8, 5.5)
const RAMP := Rect2(10.5, 10.7, 3.5, 3.8)
const RISE := 1.65
const CAST_DIRECTION := Vector2(0.56, 0.32)
const HOUSE_SITES := [Vector3(-8.7, 0.0, 3.4), Vector3(5.3, 0.0, -6.6)]
const ROAD_SITES := [Vector3(-2.3, 0.0, 5.2), Vector3(11.7, 0.0, -4.8)]
const TREES := [Vector2(-14.6, 2.2), Vector2(15.6, -7.9), Vector2(-1.3, -12.2)]

var houses: Array[Node3D] = []
var roofs: Array[Node3D] = []
var front_covers: Array[Node3D] = []
var walls: Array[PackedVector2Array] = []
var tree_contacts: Array[Vector2] = []
var roof_state: Array[bool] = [true, true]

var _plaster: StandardMaterial3D
var _slate: StandardMaterial3D
var _wood: StandardMaterial3D
var _timber: StandardMaterial3D
var _stone: StandardMaterial3D
var _retaining_stone: StandardMaterial3D
var _ramp_stone: StandardMaterial3D
var _paper: StandardMaterial3D
var _road: StandardMaterial3D
var _roots: StandardMaterial3D
var _shadow: StandardMaterial3D
var _cast: StandardMaterial3D
var _alder_texture: Texture2D


func _ready() -> void:
	_prepare_materials()
	_lighting()
	var paper_bounds := PLOT.grow(34.0)
	_ground(self, paper_bounds, -0.025, _paper, paper_bounds.size / 4.0)
	_segments(PackedVector2Array(_corners(PLOT.grow(-0.25))))
	_place_ground_art()
	for center: Vector3 in ROAD_SITES:
		var extent := Vector2(ROAD_ART_WIDTH, ROAD_LENGTH)
		_ground(self, Rect2(Vector2(center.x, center.z) - extent * 0.5, extent),
			0.006, _road, Vector2.ONE)
	for center: Vector3 in HOUSE_SITES:
		_workshop(center)
	for index: int in TREES.size():
		_tree(TREES[index], [8.6, 9.3, 7.2][index])
	_elevated_site()


func _prepare_materials() -> void:
	_plaster = _paint("limewash", Color("#fff7e9"))
	_slate = _paint("slate", Color("#fdf5eb"))
	_wood = _paint("boards", Color("#e9dcc7"))
	_timber = _paint("boards", Color("#8f7460"))
	_stone = _paint("ashlar", Color("#e8e2d5"))
	_retaining_stone = _paint("ashlar", Color("#beb4a9"))
	_ramp_stone = _paint("ashlar", Color("#ded2bd"))
	_paper = _paint("paper")
	_road = _ground_decal("paved-road")
	_alder_texture = load(ART + "alder.png") as Texture2D
	_shadow = StandardMaterial3D.new()
	_shadow.albedo_texture = load("res://dev/fixtures/art_04/runtime/alder-shadow.png") as Texture2D
	_shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shadow.texture_repeat = false
	_roots = _shadow.duplicate() as StandardMaterial3D
	_roots.albedo_texture = load("res://dev/fixtures/art_04/runtime/alder-roots.png") as Texture2D
	_cast = StandardMaterial3D.new()
	_cast.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cast.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cast.vertex_color_use_as_albedo = true
	_cast.cull_mode = BaseMaterial3D.CULL_DISABLED


func _lighting() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#f6eade")
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _paint(name: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(ART + name + ".png") as Texture2D
	material.albedo_color = tint
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _ground_decal(name: String) -> StandardMaterial3D:
	var material := _paint(name)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	material.texture_repeat = false
	return material


func _workshop(center: Vector3) -> void:
	var building := Node3D.new()
	building.name = "Workshop%d" % (houses.size() + 1)
	building.position = center
	building.rotation.y = deg_to_rad(14.0)
	add_child(building)
	houses.append(building)
	var w := HOUSE_WIDTH * 0.5
	var d := HOUSE_DEPTH * 0.5
	var radius := DOOR_WIDTH * 0.5
	var corner := 0.18
	_ground(building, Rect2(-w, -d, HOUSE_WIDTH, HOUSE_DEPTH), FLOOR, _wood, Vector2(2.0, 1.32))
	var cool_plaster := _plaster.duplicate() as StandardMaterial3D
	cool_plaster.albedo_color = Color("#dcd3ca")
	_box(building, Vector3(0, EAVE * 0.5, -d), Vector3(HOUSE_WIDTH, EAVE, 0.22), cool_plaster)
	for sign_x: float in [-1.0, 1.0]:
		var x := sign_x * w
		_box(building, Vector3(x, EAVE * 0.5, 0), Vector3(0.24, EAVE, HOUSE_DEPTH),
			_plaster if sign_x < 0.0 else cool_plaster)
		_box(building, Vector3(x, 0.21, 0), Vector3(0.27, 0.42, HOUSE_DEPTH), _stone)
		_box(building, Vector3(x, EAVE - 0.12, 0), Vector3(0.25, 0.22, HOUSE_DEPTH + 0.14), _timber)
		_box(building, Vector3(x, EAVE * 0.5, d), Vector3(corner, EAVE, corner), _timber)
		_box(building, Vector3(x, EAVE * 0.5, -d), Vector3(corner, EAVE, corner), _timber)
		_shutter(building, x, sign_x)
		var front_x := sign_x * (radius + w) * 0.5
		_box(building, Vector3(front_x, 0.21, d),
			Vector3(w - radius, 0.42, 0.26), _stone)
		_box(building, Vector3(sign_x * (radius + 0.105), DOOR_SPRING * 0.5, d + 0.045),
			Vector3(0.21, DOOR_SPRING, 0.34), _stone)
	_box(building, Vector3(0, 0.042, d + 0.21), Vector3(DOOR_WIDTH + 0.32, 0.084, 0.53), _stone)
	_box(building, Vector3(0, 0.20, -d - 0.015), Vector3(HOUSE_WIDTH, 0.40, 0.26), _stone)

	var front := Node3D.new()
	building.add_child(front)
	front_covers.append(front)
	for sign_x: float in [-1.0, 1.0]:
		_box(front, Vector3(sign_x * (radius + w) * 0.5, (EAVE + 0.42) * 0.5, d),
			Vector3(w - radius, EAVE - 0.42, 0.23), _plaster)
		_box(front, Vector3(sign_x * 2.04, 1.53, d + 0.15),
			Vector3(0.81, 0.83, 0.11), _timber)
		_box(front, Vector3(sign_x * 2.04, 1.53, d + 0.215),
			Vector3(0.64, 0.66, 0.04), _wood)
		_box(front, Vector3(sign_x * 2.04, 1.27, d + 0.24),
			Vector3(0.69, 0.08, 0.08), _timber)
	_arch(front, d)
	_box(front, Vector3(0, EAVE - 0.104, d + 0.08), Vector3(HOUSE_WIDTH + 0.15, 0.20, 0.22), _timber)

	var roof := Node3D.new()
	building.add_child(roof)
	roofs.append(roof)
	_roof(roof, w, d)
	_workshop_shadow(building, w, d)
	_furnish(building)
	_register_local(building, [Vector2(-radius, d), Vector2(-w, d),
		Vector2(-w, -d), Vector2(w, -d), Vector2(w, d), Vector2(radius, d)])
	_register_local(building, _corners(Rect2(-2.32, -1.66, 1.73, 0.79)))
	_register_local(building, _corners(Rect2(1.55, -1.97, 0.94, 0.81)))


func _arch(front: Node3D, d: float) -> void:
	var radius := DOOR_WIDTH * 0.5
	var arch_height := DOOR_HEIGHT - DOOR_SPRING
	for index: int in 12:
		var start := PI * float(index) / 12.0
		var end := PI * float(index + 1) / 12.0
		var inside_a := Vector2(radius * cos(start), DOOR_SPRING + arch_height * sin(start))
		var inside_b := Vector2(radius * cos(end), DOOR_SPRING + arch_height * sin(end))
		var outside_a := Vector2((radius + 0.19) * cos(start), DOOR_SPRING + (arch_height + 0.19) * sin(start))
		var outside_b := Vector2((radius + 0.19) * cos(end), DOOR_SPRING + (arch_height + 0.19) * sin(end))
		var z := d + 0.17
		_quad(front, Vector3(inside_b.x, inside_b.y, z), Vector3(inside_a.x, inside_a.y, z),
			Vector3(outside_a.x, outside_a.y, z), Vector3(outside_b.x, outside_b.y, z),
			Vector3.FORWARD * -1.0, _stone, Vector2(0.5, 0.5))
		_quad(front, Vector3(inside_b.x, inside_b.y, d + 0.110), Vector3(inside_a.x, inside_a.y, d + 0.110),
			Vector3(inside_a.x, EAVE, d + 0.110), Vector3(inside_b.x, EAVE, d + 0.110),
			Vector3.FORWARD * -1.0, _plaster, Vector2(0.4, 0.6))


func _roof(roof: Node3D, w: float, d: float) -> void:
	var overhang := w + 0.27
	var far_eave := d + 0.28
	var shaded_slate := _slate.duplicate() as StandardMaterial3D
	shaded_slate.albedo_color = Color("#d9d1cc")
	for sign_z: float in [-1.0, 1.0]:
		_quad(roof, Vector3(-overhang, RIDGE, 0), Vector3(overhang, RIDGE, 0),
			Vector3(overhang, EAVE, sign_z * far_eave), Vector3(-overhang, EAVE, sign_z * far_eave),
			Vector3(0, far_eave, sign_z * (RIDGE - EAVE)).normalized(),
			_slate if sign_z > 0.0 else shaded_slate, Vector2(2.0, 1.15))
		_box(roof, Vector3(0, EAVE - 0.01, sign_z * far_eave),
			Vector3(overhang * 2.0, 0.13, 0.13), _timber)
	for side: float in [-1.0, 1.0]:
		_triangle(roof, Vector3(side * w, EAVE, -d),
			Vector3(side * w, RIDGE, 0), Vector3(side * w, EAVE, d), Vector3(side, 0, 0), _plaster)
	_box(roof, Vector3(0, RIDGE, 0), Vector3(overhang * 2.0, 0.13, 0.18), _slate)
	_box(roof, Vector3(-2.01, 4.08, -0.72), Vector3(0.60, 1.57, 0.62), _stone)
	_box(roof, Vector3(-2.01, 4.91, -0.72), Vector3(0.73, 0.16, 0.76), _stone)


func _workshop_shadow(building: Node3D, w: float, d: float) -> void:
	var points := PackedVector2Array()
	for at: Vector2 in _corners(Rect2(-w, -d, w * 2.0, d * 2.0)):
		var base := building.to_global(Vector3(at.x, 0.0, at.y))
		points.append(Vector2(base.x, base.z))
		points.append(Vector2(base.x, base.z) + CAST_DIRECTION * EAVE)
	for x: float in [-w, w]:
		var ridge := building.to_global(Vector3(x, RIDGE, 0.0))
		points.append(Vector2(ridge.x, ridge.z) + CAST_DIRECTION * ridge.y)
	_shadow_hull(points, 0.20)


func _shadow_hull(points: PackedVector2Array, opacity: float) -> void:
	var hull := Geometry2D.convex_hull(points)
	var center := Vector2.ZERO
	for at: Vector2 in hull:
		center += at
	center /= float(hull.size())
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_cast)
	for index: int in range(hull.size() - 1):
		var a := hull[index]
		var b := hull[index + 1]
		var outer_a := a + (a - center).normalized() * 0.40
		var outer_b := b + (b - center).normalized() * 0.40
		for at: Vector2 in [center, a, b, a, outer_a, outer_b, a, outer_b, b]:
			var alpha := 0.0 if at == outer_a or at == outer_b else opacity
			surface.set_color(Color(0.26, 0.22, 0.20, alpha))
			surface.add_vertex(Vector3(at.x, 0.012, at.y))
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)


func _shutter(building: Node3D, x: float, side: float) -> void:
	_box(building, Vector3(x + side * 0.12, 1.58, -0.05), Vector3(0.08, 0.88, 1.13), _timber)
	_box(building, Vector3(x + side * 0.161, 1.58, -0.05), Vector3(0.05, 0.69, 0.93), _wood)
	for y: float in [1.28, 1.87]:
		_box(building, Vector3(x + side * 0.195, y, -0.05), Vector3(0.05, 0.083, 0.97), _timber)


func _furnish(building: Node3D) -> void:
	_box(building, Vector3(-1.47, 0.82, -1.26), Vector3(1.70, 0.12, 0.76), _wood)
	for x: float in [-2.17, -0.83]:
		for z: float in [-1.53, -0.98]:
			_box(building, Vector3(x, 0.40, z), Vector3(0.12, 0.71, 0.12), _timber)
	_box(building, Vector3(2.02, 0.35, -1.58), Vector3(0.89, 0.67, 0.76), _wood)


func _tree(at: Vector2, height: float) -> void:
	tree_contacts.append(at)
	var tree := Sprite3D.new()
	tree.texture = _alder_texture
	tree.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	tree.shaded = false
	tree.pixel_size = height / 1086.0
	var anchor := Vector2(634.0, 1086.0)
	var displacement := _alder_texture.get_size() * 0.5 - anchor
	tree.scale.x = sqrt(0.5)
	tree.position = Vector3(at.x + displacement.x * tree.pixel_size * tree.scale.x,
		-displacement.y * tree.pixel_size, at.y)
	tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tree)
	var extent := Vector2(height * 0.72, height * 0.31)
	var near := Vector2(at.x - extent.x * 0.39, at.y - extent.y * 0.2)
	_ground(self, Rect2(near, extent), 0.010, _shadow, Vector2.ONE)
	var root_offset := Vector2(-252.0 * FACTOR, -69.0) * tree.pixel_size
	var root_size := Vector2(553.0 * FACTOR, 170.0) * tree.pixel_size
	_ground(self, Rect2(at + root_offset, root_size), 0.018, _roots, Vector2.ONE)


func _place_ground_art() -> void:
	# Each entry supplies ground centre (X and Z in metres), rotation and painted coverage.
	var placement := {
		"worn-track": [
			[Vector2(-4.1, -0.9), -11.0, Vector2(8.4, 4.3)],
			[Vector2(2.8, -1.2), 12.0, Vector2(7.6, 3.2)],
			[Vector2(11.75, 1.45), 80.0, Vector2(5.1, 3.7)],
			[Vector2(-2.57, 11.65), 86.0, Vector2(5.4, 3.25)],
		],
		"forecourt": [
			[Vector2(-6.04, 6.83), -17.0, Vector2(5.2, 3.0)],
			[Vector2(8.18, -3.05), 152.0, Vector2(5.6, 3.1)],
			[Vector2(11.57, -11.52), 247.0, Vector2(4.2, 3.0)],
			[Vector2(12.2, 15.56), 71.0, Vector2(3.3, 3.9)],
		],
		"chalk-scree": [
			[Vector2(8.52, 10.89), 24.0, Vector2(3.18, 3.0)],
			[Vector2(16.07, 10.52), 148.0, Vector2(3.44, 3.2)],
			[Vector2(-10.46, -0.7), -30.0, Vector2(3.6, 2.3)],
			[Vector2(16.01, 0.54), -41.0, Vector2(3.1, 2.8)],
		],
		"field-thyme": [
			[Vector2(-15.2, 3.9), -17.0, Vector2(5.7, 3.9)],
			[Vector2(-1.57, -11.96), 45.0, Vector2(5.8, 3.8)],
			[Vector2(16.14, -8.48), 120.0, Vector2(5.67, 4.3)],
			[Vector2(-9.73, 10.85), 148.0, Vector2(4.7, 3.1)],
		],
		"meadow": [
			[Vector2(-13.8, -3.96), 80.0, Vector2(5.0, 1.68)],
			[Vector2(-6.5, -7.4), -55.0, Vector2(5.9, 2.1)],
			[Vector2(8.2, -12.7), -28.0, Vector2(5.0, 1.68)],
			[Vector2(16.45, 15.8), 150.0, Vector2(5.6, 1.7)],
		],
	}
	var layer := 0.001
	for name: String in placement:
		_scatter_ground_art(placement[name], _ground_decal(name), layer)
		layer += 0.0007


func _scatter_ground_art(placement: Array, paint: StandardMaterial3D, layer: float) -> void:
	for patch: Array in placement:
		var center: Vector2 = patch[0]
		var size: Vector2 = patch[2]
		var anchor := Node3D.new()
		anchor.position = Vector3(center.x, 0.0, center.y)
		anchor.rotation.y = deg_to_rad(patch[1])
		add_child(anchor)
		_ground(anchor, Rect2(-size * 0.5, size), layer, paint, Vector2.ONE)


func _elevated_site() -> void:
	var top := PLATFORM
	var shade := PackedVector2Array(_corners(top))
	for at: Vector2 in _corners(top):
		shade.append(at + CAST_DIRECTION * RISE)
	_shadow_hull(shade, 0.18)
	_ground(self, top, RISE, _stone, Vector2(2.5, 1.8))
	var left := top.position.x
	var right := top.end.x
	var near := top.end.y
	var far := top.position.y
	_wall_face(left, near, left, far, RISE)
	_wall_face(right, far, right, near, RISE)
	_wall_face(left, far, right, far, RISE)
	_wall_face(left, near, RAMP.position.x, near, RISE)
	_wall_face(RAMP.end.x, near, right, near, RISE)
	var a := Vector3(RAMP.position.x, RISE, RAMP.position.y)
	var b := Vector3(RAMP.end.x, RISE, RAMP.position.y)
	var c := Vector3(RAMP.end.x, 0, RAMP.end.y)
	var d := Vector3(RAMP.position.x, 0, RAMP.end.y)
	var normal := Vector3(0, RAMP.size.y, RISE).normalized()
	_quad(self, a, b, c, d, normal, _ramp_stone, Vector2(1.15, 1.4))
	_triangle(self, a, d, Vector3(a.x, 0, a.z), Vector3.LEFT, _retaining_stone)
	_triangle(self, b, Vector3(b.x, 0, b.z), c, Vector3.RIGHT, _retaining_stone)
	_segments(PackedVector2Array([Vector2(RAMP.position.x, RAMP.end.y), RAMP.position,
		Vector2(left, near), Vector2(left, far), Vector2(right, far), Vector2(right, near),
		Vector2(RAMP.end.x, near), RAMP.end]))


func _wall_face(x1: float, z1: float, x2: float, z2: float, height: float) -> void:
	var normal := Vector3(z1 - z2, 0.0, x2 - x1).normalized()
	var repeat := Vector2(x1, z1).distance_to(Vector2(x2, z2)) / 2.8
	var cap := height - 0.14
	_quad(self, Vector3(x1, cap, z1), Vector3(x2, cap, z2),
		Vector3(x2, 0, z2), Vector3(x1, 0, z1), normal, _retaining_stone, Vector2(repeat, 0.75))
	_quad(self, Vector3(x1, height, z1), Vector3(x2, height, z2),
		Vector3(x2, cap, z2), Vector3(x1, cap, z1), normal, _stone, Vector2(repeat, 0.26))


func _ground(parent: Node3D, bounds: Rect2, y: float, paint: Material, repeat: Vector2) -> void:
	_quad(parent, Vector3(bounds.position.x, y, bounds.position.y),
		Vector3(bounds.end.x, y, bounds.position.y), Vector3(bounds.end.x, y, bounds.end.y),
		Vector3(bounds.position.x, y, bounds.end.y), Vector3.UP, paint, repeat)


func _box(parent: Node3D, at: Vector3, size: Vector3, paint: Material) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = paint
	part.position = at
	parent.add_child(part)


func _quad(parent: Node3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3,
		paint: Material, repeat: Vector2) -> void:
	_face(parent, PackedVector3Array([a, b, c, a, c, d]), PackedVector2Array([
		Vector2.ZERO, Vector2(repeat.x, 0.0), repeat, Vector2.ZERO, repeat, Vector2(0.0, repeat.y)]),
		normal, paint)


func _triangle(parent: Node3D, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, paint: Material) -> void:
	_face(parent, PackedVector3Array([a, b, c]),
		PackedVector2Array([Vector2.ZERO, Vector2(0.5, 1.0), Vector2.ONE]), normal, paint)


func _face(parent: Node3D, points: PackedVector3Array, uv: PackedVector2Array,
		normal: Vector3, paint: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(paint)
	for index: int in points.size():
		surface.set_normal(normal)
		surface.set_uv(uv[index])
		surface.add_vertex(points[index])
	var part := MeshInstance3D.new()
	part.mesh = surface.commit()
	# Only solid upright and sloped surfaces need to cast shadows.
	if normal == Vector3.UP:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)


func _register_local(building: Node3D, points: Array) -> void:
	var path := PackedVector2Array()
	for p: Vector2 in points:
		var at := building.to_global(Vector3(p.x, 0, p.y))
		path.append(Vector2(at.x, at.z))
	_segments(path)


func _segments(path: PackedVector2Array) -> void:
	for index: int in range(1, path.size()):
		walls.append(PackedVector2Array([path[index - 1], path[index]]))


func _corners(rect: Rect2) -> Array[Vector2]:
	return [rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y), rect.position]


func workshop_at(v: Vector2) -> int:
	for index: int in houses.size():
		var local := houses[index].to_local(Vector3(v.x, 0.0, v.y))
		if absf(local.x) < HOUSE_WIDTH * 0.49 and absf(local.z) < HOUSE_DEPTH * 0.5:
			return index
	return -1


func surface_height(v: Vector2) -> float:
	if PLATFORM.has_point(v):
		return RISE
	if RAMP.has_point(v):
		return RISE * clampf((RAMP.end.y - v.y) / RAMP.size.y, 0.0, 1.0)
	return FLOOR if workshop_at(v) >= 0 else 0.0


func door(index: int, depth: float, across: float = 0.0) -> Vector2:
	var p := houses[index].to_global(Vector3(across, 0.0, HOUSE_DEPTH * 0.5 + depth))
	return Vector2(p.x, p.z)


func set_cutaway(index: int, reveal: bool) -> void:
	roof_state[index] = not reveal
	roofs[index].visible = not reveal
	front_covers[index].visible = not reveal
