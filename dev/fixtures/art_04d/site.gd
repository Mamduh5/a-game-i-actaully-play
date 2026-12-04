extends Node3D
## Three compositions on sampled ground. The reusable painting and contact primitives
## receive authored positions and surface data from this scene.

const Ground := preload("ground.gd")
const Forms := preload("forms.gd")
const Anchor := preload("res://dev/fixtures/art_common/terrain_anchor.gd")
const Atmosphere := preload("atmosphere.gd")
const MATERIAL := preload("material.gdshader")
const VEGETATION := preload("vegetation.gdshader")
const CUE := preload("res://dev/fixtures/art_04c/cue_paint.gdshader")
const FUNGUS := "fungi"
const PLANTS := {
	"fern": [0.62, 0.95, 39.0, 0.13],
	"broadleaf": [0.65, 0.98, 34.0, 0.17],
	"bracken": [0.53, 0.92, 40.0, 0.09],
	"fungi": [0.57, 0.98, 44.0, 0.0],
	"buttress-cool": [0.58, 1.0, 52.0, 0.0],
	"buttress-gold": [0.58, 1.0, 52.0, 0.0],
	"tussock": [0.02, 0.20, 33.0, 0.105],
	"scrub": [0.06, 0.26, 40.0, 0.07],
	"chips": [0.02, 0.27, 45.0, 0.0],
	"deadwood": [0.01, 0.26, 42.0, 0.0],
	"hawthorn": [0.02, 0.23, 39.0, 0.027],
	"dead-ash": [0.02, 0.24, 40.0, 0.025],
	"canopy-cool": [0.0, 1.0, 90.0, 0.22],
	"canopy-olive": [0.0, 1.0, 90.0, 0.19],
}
const SITES: Array[String] = ["Primeval Wilds / The Root Vault", "Runic Expanse / The Counterweight Hall", "Forgotten Lands / The Ash Causeway"]
const WEATHER: Array[String] = ["Canopy rain", "Draft through the hall", "Silt wind"]
const SPAWN := Vector2(0.20, 8.50)
const MARK_NEAR := Vector2(2.90, 6.0)
const MARK_FAR := Vector2(2.90, -8.5)

var ground: Ground
var atmosphere: Atmosphere
var walls: Array[PackedVector2Array] = []
var feet: Array[Vector3] = []
var roots: Array[Dictionary] = []
var supports: Array[Dictionary] = []
var rejected_plants := 0
var cues: Node3D
var wheel: Node3D
var weight: Node3D

var _surfaces: Array[ShaderMaterial] = []
var _plants: Dictionary[String, ShaderMaterial] = {}
var _images: Dictionary[String, Texture2D] = {}
var _profiles: Dictionary[String, PackedFloat32Array] = {}
var _cue_paints: Array[ShaderMaterial] = []
var _weight_home := 0.0
var _vault_paint: ShaderMaterial


func compose(region: int) -> void:
	ground = Ground.new(region)
	var floor: ShaderMaterial
	match region:
		Ground.WILD:
			floor = _brush("humus", 0.39, Vector3(0.89, 0.98, 0.83), "paper", "moss")
		Ground.HALL:
			floor = _brush("flags", 0.35, Vector3(0.85, 0.84, 0.77), "oak", "ash")
		_:
			floor = _brush("ash", 0.29, Vector3(1.02, 0.93, 0.84), "paper", "chalk")
	floor.set_shader_parameter("ground_kind", region)
	Forms.Piece.instance(self, "Travellable paper and pigment", ground.build(), floor)
	var border := PackedVector2Array([Vector2(-16.5, 13.2), Vector2(17.3, 13.2),
		Vector2(17.3, -20.1), Vector2(-16.5, -20.1), Vector2(-16.5, 13.2)])
	walls.append(border)
	match region:
		Ground.WILD: _wilds()
		Ground.HALL: _expanse()
		_: _forgotten()
	atmosphere = Atmosphere.new()
	atmosphere.name = "Local presentation"
	add_child(atmosphere)
	atmosphere.install(region, ground.height)
	_warnings()


func present(traveler: Vector3, seconds: float, phase: float, weather: float) -> void:
	atmosphere.present(seconds, phase, weather)
	for paint: ShaderMaterial in _surfaces:
		paint.set_shader_parameter("fill", atmosphere.fill)
		paint.set_shader_parameter("air", atmosphere.tint_air)
		paint.set_shader_parameter("wet", weather if ground.region == Ground.WILD else 0.0)
	for paint: ShaderMaterial in _plants.values():
		paint.set_shader_parameter("fill", atmosphere.fill)
		paint.set_shader_parameter("air", atmosphere.tint_air)
		paint.set_shader_parameter("clock", seconds)
		paint.set_shader_parameter("weather", weather)
		paint.set_shader_parameter("traveler", traveler + Vector3.UP * 0.81)
	if wheel != null:
		wheel.rotation.z = -seconds * (0.27 + weather * 0.04)
		weight.position.y = _weight_home + sin(seconds * 0.61) * 0.58
		var reach := ((1.0 - smoothstep(2.52, 3.30, absf(traveler.x - 0.46)))
			* smoothstep(10.0, 12.1, -traveler.z) * (1.0 - smoothstep(17.22, 18.58, -traveler.z)))
		_vault_paint.set_shader_parameter("roof_reveal", reach)
		_vault_paint.set_shader_parameter("traveler", traveler + Vector3.UP * 0.81)
	if cues.visible:
		for index: int in _cue_paints.size():
			_cue_paints[index].set_shader_parameter("phase", fposmod(seconds * 0.57 + float(index) * 0.33, 1.0))


func _texture(key: String) -> Texture2D:
	if not _images.has(key):
		_images[key] = load("res://dev/fixtures/art_04d/art/%s.png" % key) as Texture2D
	return _images[key]


func _brush(key: String, scale: float, tone := Vector3.ONE, pale := "", deposit := "", metal := 0.0) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = MATERIAL
	paint.set_shader_parameter("stone", _texture(key))
	paint.set_shader_parameter("tiling", scale)
	paint.set_shader_parameter("tone", tone)
	paint.set_shader_parameter("metal", metal)
	paint.set_shader_parameter("light_layer", _texture(pale if not pale.is_empty() else key))
	paint.set_shader_parameter("deposits", _texture(deposit if not deposit.is_empty() else key))
	paint.set_shader_parameter("surface_blend", 0.0 if pale.is_empty() else 1.0)
	_surfaces.append(paint)
	return paint


func _leaf(key: String) -> ShaderMaterial:
	if not _plants.has(key):
		var paint := ShaderMaterial.new()
		paint.shader = VEGETATION
		paint.set_shader_parameter("pigment", _texture(key))
		paint.set_shader_parameter("breeze", PLANTS[key][3])
		paint.set_shader_parameter("thin_canopy", 1.0 if key.begins_with("canopy") else 0.0)
		_plants[key] = paint
	return _plants[key]


func _plant(key: String, at: Vector2, size: float, yaw := 0.0, splay := 0.0) -> void:
	var traits: Array = PLANTS[key]
	var moisture := ground.moisture(at)
	var slope := ground.slope(at)
	if moisture < traits[0] or moisture > traits[1] or slope > traits[2]:
		rejected_plants += 1
		return
	var texture := _texture(key)
	if not _profiles.has(key):
		_profiles[key] = Anchor.root_profile(texture, 0.97)
	var model := Anchor.fitted(texture, _profiles[key], Vector2(0.50, 0.97), size, at, yaw, ground.height, 0.025, splay)
	var piece := Forms.Piece.instance(self, key, model, _leaf(key))
	piece.position = _world(at)
	piece.rotation.y = yaw
	if size < 0.62:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roots.append({"asset": key, "position_m": [at.x, at.y], "slope_deg": slope,
		"moisture": moisture, "gap_m": Anchor.worst_root_gap(model, at, yaw, ground.height)})


func _crown(key: String, attachment: Vector3, height: float, yaw: float, bank: float) -> void:
	var texture := _texture(key)
	var size := Vector2(height * float(texture.get_width()) / texture.get_height(), height)
	var pin := Vector2(0.14, 0.13) if key == "canopy-cool" else Vector2(0.86, 0.15)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in 10:
		for col: int in 10:
			var uv := Vector2(col, row) / 9.0
			var curve := sin(uv.x * PI) * sin(uv.y * PI) * 0.57
			tool.set_uv(uv)
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3((uv.x - pin.x) * size.x, (pin.y - uv.y) * size.y, curve))
	for row: int in 9:
		for col: int in 9:
			var index := row * 10 + col
			for corner: int in [index, index + 1, index + 10, index + 1, index + 11, index + 10]:
				tool.add_index(corner)
	var leaf := Forms.Piece.instance(self, "Curved canopy pigment", tool.commit(), _leaf(key))
	leaf.position = attachment
	leaf.rotation = Vector3(-0.51, yaw, bank)
	leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _world(at: Vector2, lift := 0.0) -> Vector3:
	return Vector3(at.x, ground.height(at) + lift, at.y)


func _disk(at: Vector2, radius: float) -> void:
	feet.append(Vector3(at.x, at.y, radius))


func _outline(at: Vector2, half: Vector2) -> void:
	walls.append(PackedVector2Array([at + Vector2(-half.x, -half.y), at + Vector2(half.x, -half.y),
		at + half, at + Vector2(-half.x, half.y), at + Vector2(-half.x, -half.y)]))


func _foundation(title: String, at: Vector2, size: Vector3, paint: ShaderMaterial, contact: bool = true) -> float:
	var bottom := ground.height(at)
	for dx: float in [-0.5, 0.0, 0.5]:
		for dz: float in [-0.5, 0.0, 0.5]:
			bottom = minf(bottom, ground.height(at + Vector2(dx * size.x, dz * size.z)))
	bottom -= 0.18
	var top := ground.height(at) + size.y
	Forms.box(self, title, Vector3(at.x, (top + bottom) * 0.5, at.y), Vector3(size.x, top - bottom, size.z), paint)
	supports.append({"asset": title, "position_m": [at.x, at.y], "gap_m": bottom + 0.0 - ground.height(at)})
	if contact:
		_outline(at, Vector2(size.x, size.z) * 0.5)
	return top


func _rock(at: Vector2, size: Vector3, angle: float, paint: ShaderMaterial, contact := true) -> void:
	var form := Forms.outcrop(self, "Shaped stone", at, size, angle, ground.height, paint)
	var vertices: PackedVector3Array = form.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var gap := -INF
	for vertex: Vector3 in vertices:
		if vertex.y < ground.height(at) - size.y * 0.28:
			gap = maxf(gap, vertex.y - ground.height(Vector2(vertex.x, vertex.z)))
	assert(is_finite(gap))
	supports.append({"asset": "Shaped stone", "position_m": [at.x, at.y], "gap_m": gap})
	if contact:
		_disk(at, minf(size.x, size.z) * 0.41)


func _wilds() -> void:
	var bark := _brush("bark", 0.46, Vector3(0.95, 0.97, 0.93))
	var shale := _brush("limestone", 0.51, Vector3(0.72, 0.77, 0.75))
	var moss_stone := _brush("moss", 0.39, Vector3(0.73, 0.78, 0.57))
	_tree(Vector2(-8.0, -1.72), 2.58, 19.5, bark, "buttress-gold", 0.09)
	_tree(Vector2(7.6, -6.0), 2.74, 22.0, bark, "buttress-cool", -0.11)
	_tree(Vector2(13.5, 5.0), 2.12, 18.6, bark, "buttress-gold", 0.04)
	_tree(Vector2(-14.25, 5.4), 1.93, 18.1, bark, "buttress-cool", 0.1)
	_tree(Vector2(-5.8, -18.0), 1.66, 18.0, bark, "buttress-cool", -0.08)
	_tree(Vector2(6.2, -21.0), 1.8, 19.0, bark, "buttress-gold", 0.16)
	for at: Vector2 in [Vector2(-13.5, -14.0), Vector2(-19.4, -17.5), Vector2(12.7, -16.2),
			Vector2(16.6, -9.1), Vector2(15.4, -23.5), Vector2(-3.4, -27.8), Vector2(3.4, -34.0),
			Vector2(-1.8, -22.2), Vector2(2.4, -27.5)]:
		_tree(at, 1.24, 15.0, bark, "", 0.0)
	_branch(Vector2(-8.0, -1.72), Vector3(0.9, 7.40, -3.35), bark, "canopy-cool")
	_branch(Vector2(7.6, -6.0), Vector3(0.45, 8.50, -7.54), bark, "canopy-olive")
	_branch(Vector2(13.5, 5.0), Vector3(7.21, 7.44, 5.60), bark, "canopy-cool")
	_branch(Vector2(-14.25, 5.4), Vector3(-8.10, 8.14, 5.38), bark, "canopy-olive")
	_branch(Vector2(-5.8, -18.0), Vector3(-0.5, 8.3, -18.9), bark, "canopy-cool")
	_branch(Vector2(6.2, -21.0), Vector3(0.8, 8.8, -22.3), bark, "canopy-olive")
	for at: Vector2 in [Vector2(-7.8, 6.5), Vector2(-12.6, 1.5), Vector2(-11.4, -9.6), Vector2(-5.9, -10.2),
			Vector2(-5.4, -4.8), Vector2(8.9, 3.1), Vector2(5.1, 0.1), Vector2(12.8, -8.3),
			Vector2(9.0, -15.6), Vector2(5.0, -17.75), Vector2(-9.8, -16.0), Vector2(9.7, 9.7),
			Vector2(-8.7, 10.2), Vector2(6.9, 8.38), Vector2(-6.35, 2.13), Vector2(10.6, -4.67)]:
		_pocket(at)
	_rock(Vector2(11.1, -13.3), Vector3(6.3, 3.9, 4.5), 0.47, shale)
	_rock(Vector2(13.7, -14.5), Vector3(5.1, 1.53, 4.7), 0.21, moss_stone)
	_rock(Vector2(-12.2, -8.3), Vector3(4.7, 1.75, 3.0), 0.36, shale)
	_rock(Vector2(-9.0, -11.8), Vector3(2.2, 0.85, 1.6), 1.15, moss_stone)
	_rock(Vector2(-5.4, 4.9), Vector3(2.75, 1.13, 1.74), -0.29, shale)
	_rock(Vector2(-6.05, 5.65), Vector3(1.30, 0.50, 0.98), 0.41, moss_stone, false)
	_rock(Vector2(8.2, 7.22), Vector3(2.89, 1.02, 1.62), 0.41, moss_stone)
	_markers(shale)


func _branch(at: Vector2, tip: Vector3, paint: ShaderMaterial, leaf: String) -> void:
	var start := Vector3(at.x, tip.y + 0.52, at.y)
	var middle := start.lerp(tip, 0.43) + Vector3(0.0, -0.82, 0.20)
	var end := tip + (tip - start).normalized() * 1.8
	Forms.tube(self, "Canopy bough", PackedVector3Array([start, middle, tip, end]), PackedVector2Array([
		Vector2(0.55, 0.48), Vector2(0.33, 0.34), Vector2(0.12, 0.16), Vector2(0.02, 0.04)]), paint, 0.14)
	_crown(leaf, middle + Vector3(0.0, 0.10, 0.04), 4.65, 0.12, 0.04)


func _pocket(at: Vector2) -> void:
	_plant("fern", at, 1.08, 0.25)
	_plant("bracken", at + Vector2(-0.93, -0.43), 0.86, -0.38)
	_plant("broadleaf", at + Vector2(0.82, -0.44), 1.54, 0.32, 0.14)
	_plant(FUNGUS, at + Vector2(-0.51, 0.69), 0.36)
	_plant("fern", at + Vector2(1.51, 0.74), 0.66, 0.18)
	_plant("bracken", at + Vector2(-1.67, 0.64), 0.61, -0.29)


func _tree(at: Vector2, radius: float, tall: float, paint: ShaderMaterial, key: String, yaw: float) -> void:
	var base := _world(at)
	Forms.tube(self, "Fluted trunk", PackedVector3Array([base + Vector3.DOWN * 0.60,
		base + Vector3(0.05, 0.9, 0.02), base + Vector3(-0.15, 3.4, -0.06),
		base + Vector3(0.18, 6.2, -0.44), base + Vector3(-0.5, tall * 0.68, -0.7),
		base + Vector3(-0.97, tall, -1.38)]), PackedVector2Array([
		Vector2(radius, radius * 0.96), Vector2(radius * 0.93, radius * 0.81),
		Vector2(radius * 0.78, radius * 0.71), Vector2(radius * 0.71, radius * 0.62),
		Vector2(radius * 0.61, radius * 0.57), Vector2(radius * 0.41, radius * 0.37)]), paint, 0.114)
	for angle: float in [-0.56, 0.64, 1.29, 2.48, 3.94, 4.7]:
		var along := Vector2.from_angle(angle + yaw)
		var p := at + along * radius * 1.61
		var q := at + (along * 2.24 + along.orthogonal() * 0.31) * radius
		Forms.tube(self, "Tapered buttress",
			PackedVector3Array([_world(at + along * radius * 0.54, radius * 0.77),
				_world(at + along * radius * 0.96, radius * 0.34), _world(p, radius * 0.095), _world(q, -0.065)]),
			PackedVector2Array([Vector2.ONE * radius * 0.49, Vector2(radius * 0.36, radius * 0.41),
				Vector2(radius * 0.19, radius * 0.125), Vector2(0.012, 0.016)]), paint, 0.12)
		if ground.region == Ground.WILD and radius > 2.0 and angle > 0.0 and angle < 2.0:
			_disk(at.lerp(p, 0.78), radius * 0.41)
	if key != "":
		_plant(key, at + Vector2(0.0, radius * 1.04), radius * 3.80, yaw, radius * 0.64)
	_disk(at, radius * 0.88)
	supports.append({"asset": "Buttress tips", "position_m": [at.x, at.y], "gap_m": -0.065})


func _expanse() -> void:
	var wall := _brush("ashlar", 0.24, Vector3(0.90, 0.94, 0.90))
	var ribs := _brush("limestone", 0.36, Vector3(0.97, 0.96, 0.84))
	var plinth := _brush("flags", 0.44, Vector3(0.71, 0.78, 0.77))
	var oak := _brush("oak", 0.27, Vector3(1.10, 0.90, 0.68))
	var bronze := _brush("bronze", 0.53, Vector3(1.16, 0.91, 0.65), "", "", 0.88)
	var iron := _brush("iron", 0.47, Vector3(0.75, 0.84, 0.86), "", "", 0.75)
	_gate("Intake nave", Vector2(0.45, -4.4), 5.75, 3.36, 0.79, 1.43, ribs)
	_gate("Vault entrance", Vector2(0.45, -11.55), 6.3, 3.64, 0.78, 1.51, ribs)
	_gate("Surveyor's passage", Vector2(-7.3, -7.48), 3.65, 4.26, 0.76, 1.32, ribs)
	_gate("Distant crossing", Vector2(0.36, -18.35), 5.6, 3.9, 0.75, 1.54, wall)
	_gate("Eastern draft arch", Vector2(10.1, -14.85), 4.85, 5.25, 0.87, 1.45, ribs)
	_foundation("West chamber wall", Vector2(-12.25, -6.2), Vector3(1.55, 10.5, 14.4), wall)
	_foundation("West chamber return", Vector2(-10.55, -13.08), Vector3(4.0, 10.6, 1.45), wall)
	_foundation("Nave return", Vector2(8.03, -11.19), Vector3(5.3, 9.13, 1.36), wall)
	_foundation("Eastern chamber wall", Vector2(14.3, -7.1), Vector3(1.67, 11.0, 13.5), wall)
	_foundation("Distant arch backing", Vector2(-5.37, -18.4), Vector3(4.05, 9.16, 1.63), wall)
	_foundation("Distant arch backing", Vector2(5.86, -18.4), Vector3(4.12, 9.16, 1.63), wall)
	for x: float in [-11.34, -8.1, 6.2, 8.55, 11.35, 13.44]:
		var y := 9.88 + sin(x * 0.4) * 0.47
		_foundation("Stacked receiving pier", Vector2(x, -12.12), Vector3(1.16, y, 1.65), ribs)
		for height: float in [1.2, 4.65, 8.56]:
			Forms.box(self, "Masonry string course", Vector3(x, height, -11.31), Vector3(1.46, 0.25, 0.40), plinth)
	Forms.box(self, "Cutaway vault brow", Vector3(0.6, 8.26, -11.48), Vector3(12.6, 0.78, 2.06), wall)
	_vault()
	Forms.box(self, "Oak gallery beam", Vector3(-9.18, 4.23, -4.65), Vector3(6.15, 0.45, 0.64), oak)
	for at: Vector2 in [Vector2(-10.72, -4.72), Vector2(-6.77, -4.72), Vector2(-10.72, -9.90)]:
		var bed := _foundation("Oak post socket", at, Vector3(0.63, 0.25, 0.64), plinth)
		Forms.box(self, "Oak gallery post", Vector3(at.x, bed + 1.54, at.y), Vector3(0.42, 3.2, 0.40), oak)
		Forms.box(self, "Iron post collar", Vector3(at.x, bed + 0.31, at.y), Vector3(0.47, 0.16, 0.44), iron)
	for at: Vector2 in [Vector2(-10.25, -6.58), Vector2(-9.14, -6.58), Vector2(-8.04, -6.58)]:
		Forms.box(self, "Oak handrail", _world(at, 0.87), Vector3(1.13, 0.12, 0.16), oak)
		Forms.box(self, "Baluster", _world(at, 0.43), Vector3(0.14, 0.94, 0.15), iron)
		_outline(at, Vector2(0.56, 0.16))
	var c := Vector2(8.1, -4.3)
	_foundation("Machine bed", c, Vector3(5.38, 0.43, 4.83), plinth)
	for x: float in [5.88, 10.32]:
		Forms.box(self, "Pair of iron ways", Vector3(x, 4.24, -4.28), Vector3(0.29, 7.94, 0.34), iron)
		Forms.box(self, "Bed bracket", Vector3(x, 0.72, -4.28), Vector3(0.79, 0.22, 0.77), bronze)
	Forms.box(self, "Headstock beam", Vector3(8.10, 8.38, -4.28), Vector3(5.10, 0.40, 0.65), oak)
	wheel = Node3D.new()
	wheel.name = "Turning wheel"
	wheel.position = Vector3(8.10, 4.16, -2.68)
	add_child(wheel)
	var track := PackedVector3Array()
	var widths := PackedVector2Array()
	for i: int in 37:
		var r := float(i) * TAU / 36.0
		track.append(Vector3(cos(r), sin(r), 0.0) * 1.95)
		widths.append(Vector2(0.20, 0.16))
	Forms.tube(wheel, "Circular tread", track, widths, bronze, 0.018)
	for i: int in 20:
		var a := TAU * float(i) / 20.0
		var along := Vector3(cos(a), sin(a), 0.0)
		var tooth := Forms.box(wheel, "Machined tread tooth", along * 2.07, Vector3(0.29, 0.27, 0.26), iron)
		tooth.rotation.z = a
		if i % 2 == 0:
			var spoke := Forms.box(wheel, "Bolted oak spoke", along * 1.03, Vector3(1.81, 0.15, 0.28), oak)
			spoke.rotation.z = a
	var hub := Forms.cylinder(wheel, "Bronze hub", Vector3.ZERO, 0.52, 0.57, bronze)
	hub.rotation.x = PI * 0.5
	weight = Node3D.new()
	weight.name = "Suspended counterweight"
	_weight_home = 4.5
	weight.position = Vector3(8.10, _weight_home, -5.57)
	add_child(weight)
	Forms.cylinder(weight, "Patinated bronze weight", Vector3.ZERO, 0.94, 3.58, bronze)
	for y: float in [-1.70, -0.61, 0.59, 1.70]:
		Forms.cylinder(weight, "Hammered weight band", Vector3(0.0, y, 0.0), 1.00, 0.13, iron)
	Forms.box(weight, "Suspension", Vector3.UP * 2.21, Vector3(0.075, 1.45, 0.075), iron)
	var wick := StandardMaterial3D.new()
	wick.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wick.albedo_color = Color("#dca55c")
	Forms.cylinder(self, "Lamp pigment", Vector3(-6.95, 2.55, -4.1), 0.17, 0.28, wick)
	Forms.cylinder(self, "Caged lamp bowl", Vector3(-6.95, 2.36, -4.1), 0.28, 0.14, iron)
	_markers(plinth)


func _vault() -> void:
	_vault_paint = _brush("ashlar", 0.31, Vector3(0.78, 0.84, 0.86))
	var rings: Array[PackedVector3Array] = []
	var pigment := PackedColorArray()
	for z: float in [-18.3, -16.04, -13.78, -11.52]:
		var ring := PackedVector3Array()
		for step: int in 19:
			var angle := float(step) * PI / 18.0
			ring.append(Vector3(0.45 + cos(angle) * 3.27, 3.60 + sin(angle) * 3.26, z))
		rings.append(ring)
		pigment.append(Color.WHITE)
	Forms.Piece.instance(self, "Stone barrel vault", Forms.Piece.strips(rings, pigment, true), _vault_paint)


func _gate(title: String, at: Vector2, span: float, spring: float, thickness: float, depth: float,
		paint: ShaderMaterial, broken := false) -> void:
	var base := INF
	for side: float in [-1.0, 1.0]:
		var foot := at + Vector2(side * (span * 0.5 + thickness * 0.54), 0.0)
		_foundation(title + " footing", foot, Vector3(thickness * 1.55, 0.17, depth * 1.26), paint)
		base = minf(base, ground.height(foot))
	Forms.arch(self, title, Vector3(at.x, base + 0.04, at.y), span, spring, thickness, depth, paint, broken)


func _forgotten() -> void:
	var salt := _brush("limestone", 0.42, Vector3(0.97, 0.93, 0.80))
	var shale := _brush("chalk", 0.49, Vector3(0.85, 0.77, 0.68))
	var ruins := _brush("ashlar", 0.31, Vector3(1.04, 0.95, 0.79))
	var wood := _brush("bark", 0.57, Vector3(0.91, 0.97, 1.0))
	var remnants := _brush("chalk", 0.49, Vector3(0.82, 0.77, 0.72))
	remnants.set_shader_parameter("threshold", 2.26)
	_gate("Broken burial gate", Vector2(3.25, -6.68), 5.5, 3.55, 0.89, 1.39, ruins, true)
	_gate("Worn court doorway", Vector2(1.37, -16.65), 3.45, 2.98, 0.60, 1.0, salt, true)
	for row: Vector3 in [Vector3(-0.96, -7.38, 2.65), Vector3(-2.44, -7.22, 1.33),
			Vector3(8.19, -7.45, 2.30), Vector3(9.88, -8.07, 1.27), Vector3(10.33, -9.46, 0.75),
			Vector3(6.70, -14.64, 1.61), Vector3(8.15, -15.12, 1.18)]:
		_foundation("Burial enclosure remnant", Vector2(row.x, row.y), Vector3(1.51, row.z, 0.93), ruins)
	for row: Vector3 in [Vector3(3.19, -13.68, 1.32), Vector3(5.01, -14.71, 1.15),
			Vector3(-2.45, -15.58, 0.86), Vector3(8.51, -12.38, 1.20)]:
		_foundation("Weathered memorial plinth", Vector2(row.x, row.y), Vector3(0.94, 0.30, 0.82), salt)
		var stele := Forms.box(self, "Memorial slab", _world(Vector2(row.x, row.y), row.z * 0.55),
			Vector3(0.53, row.z, 0.27), remnants)
		stele.rotation.z = sin(row.x * 0.79) * 0.16
		stele.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for slab: Vector3 in [Vector3(-0.99, 0.33, 0.13), Vector3(1.0, -2.4, 0.12),
			Vector3(2.4, -3.44, 0.12), Vector3(1.6, -10.51, 0.18), Vector3(0.28, -12.80, 0.14),
			Vector3(5.02, -11.78, 0.12), Vector3(7.66, -11.92, 0.17)]:
		_foundation("Buried paving", Vector2(slab.x, slab.y), Vector3(1.39, slab.z, 0.54), salt, false)
	for at: Vector2 in [Vector2(-9.6, 2.65), Vector2(8.95, -3.2), Vector2(-11.2, -13.2), Vector2(10.7, -16.4),
			Vector2(-17.0, -17.4), Vector2(-11.85, -22.5)]:
		_dry_tree(at, 5.0 + sin(at.y * 0.5) * 0.8 + maxf(0.0, at.y) * 0.45, wood)
	for at: Vector2 in [Vector2(-8.9, 6.3), Vector2(-3.25, 2.8), Vector2(-11.6, -1.0), Vector2(-8.05, -5.4),
			Vector2(6.20, 5.28), Vector2(7.7, 1.4), Vector2(10.4, -1.64), Vector2(9.3, -11.8),
			Vector2(-12.42, -10.6), Vector2(-8.6, -13.5), Vector2(6.99, -16.4)]:
		_plant("tussock", at, 0.68, 0.29)
		_plant("scrub", at + Vector2(-0.96, 0.27), 0.63, -0.19)
		_plant("chips", at + Vector2(0.77, -0.32), 0.30, 0.49)
	_plant("deadwood", Vector2(-7.8, -9.1), 0.65, -0.23, 0.62)
	_plant("deadwood", Vector2(9.95, 5.52), 0.83, 0.25, 0.53)
	_rock(Vector2(-11.46, -7.5), Vector3(7.0, 3.2, 4.0), 0.27, shale)
	_rock(Vector2(-13.03, -8.0), Vector3(5.0, 3.7, 5.6), 0.32, salt)
	_rock(Vector2(-8.8, -10.5), Vector3(3.52, 1.27, 2.67), 0.12, shale)
	_rock(Vector2(-11.2, -5.8), Vector3(2.25, 0.67, 1.75), 0.34, salt, false)
	_rock(Vector2(-10.24, -3.57), Vector3(1.47, 0.38, 1.14), 0.23, shale, false)
	_rock(Vector2(13.18, -11.9), Vector3(4.11, 1.82, 4.6), -0.33, salt)
	_rock(Vector2(7.1, 5.8), Vector3(2.52, 0.78, 1.31), -0.35, shale)
	_rock(Vector2(8.10, -5.8), Vector3(1.92, 0.63, 1.38), 0.22, salt)
	_markers(shale)


func _dry_tree(at: Vector2, tall: float, paint: ShaderMaterial) -> void:
	var root := _world(at)
	Forms.tube(self, "Brittle root crown", PackedVector3Array([root + Vector3.DOWN * 0.20, root + Vector3.UP * 0.54,
		root + Vector3(-0.03, 0.86, 0.05), root + Vector3(-0.09, 1.12, 0.14)]),
		PackedVector2Array([Vector2(0.42, 0.40), Vector2(0.34, 0.32), Vector2(0.24, 0.20), Vector2(0.07, 0.08)]), paint, 0.14)
	for j: int in 5:
		var p := at + Vector2.from_angle(float(j) * TAU / 5.0 + at.x * 0.18) * (1.12 + float(j % 3) * 0.21)
		Forms.tube(self, "Exposed dead root", PackedVector3Array([root + Vector3.UP * 0.56, _world(at.lerp(p, 0.60), 0.12), _world(p, -0.038)]),
			PackedVector2Array([Vector2(0.28, 0.36), Vector2(0.16, 0.16), Vector2(0.01, 0.01)]), paint, 0.18)
	_plant("hawthorn" if at.y > -8.1 else "dead-ash", at + Vector2(0.0, 0.26), tall, at.x * 0.024, 0.21)
	_disk(at, 0.49)
	supports.append({"asset": "Dead root tips", "position_m": [at.x, at.y], "gap_m": -0.038})


func _markers(paint: ShaderMaterial) -> void:
	for at: Vector2 in [MARK_NEAR, MARK_FAR]:
		var stone := Forms.box(self, "Matching metre marker", _world(at, 0.14), Vector3(1.40, 0.33, 0.39), paint)
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _warnings() -> void:
	cues = Node3D.new()
	cues.name = "Temporary warning swatches"
	add_child(cues)
	cues.hide()
	for index: int in 2:
		var paint := ShaderMaterial.new()
		paint.shader = CUE
		paint.set_shader_parameter("disk", index == 0)
		paint.set_shader_parameter("ink", Color("#ae462b") if index == 0 else Color("#bc6739"))
		paint.render_priority = 1
		_cue_paints.append(paint)
		var at := Vector2(-0.55, 3.66) if index == 0 else Vector2(3.65, 3.35)
		var extent := Vector2(2.06, 2.06) if index == 0 else Vector2(0.72, 2.65)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for z: int in 21:
			for x: int in 21:
				var uv := Vector2(x, z) / 20.0
				tool.set_uv(uv)
				tool.set_normal(Vector3.UP)
				tool.add_vertex(_world(at + (uv * 2.0 - Vector2.ONE) * extent, 0.035))
		for z: int in 20:
			for x: int in 20:
				var a := z * 21 + x
				for vertex: int in [a, a + 1, a + 21, a + 1, a + 22, a + 21]:
					tool.add_index(vertex)
		var cue := Forms.Piece.instance(cues, "Warning pigment", tool.commit(), paint)
		cue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
