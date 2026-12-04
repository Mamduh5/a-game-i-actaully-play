extends "res://dev/fixtures/art_04d/site.gd"
## One composed Root Vault section. Every substantial silhouette has its own depth.

const Relief := preload("ground.gd")
const PAPER := preload("paper.gdshader")
const TIMBER := preload("timber.gdshader")
const FERN := preload("plant.gdshader")
const HERE := "res://dev/fixtures/art_04e/"
const SHARED_ART := "res://dev/fixtures/art_04d/art/"

var vault_ground: Relief
var specimens: Dictionary[String, Node3D] = {}
var catalog: Dictionary[String, PackedScene] = {}
var _wood_skin: ShaderMaterial
var _stone_skin: ShaderMaterial


func compose(index: int) -> void:
	assert(index == 0)
	vault_ground = Relief.new(index)
	if not vault_ground.valid:
		push_error("The Root Vault relief table is missing or does not match the terrain grid.")
		get_tree().quit(2)
		return
	ground = vault_ground
	var floor_ink := _paint(PAPER, {
		"paper": "worn-paper", "duff": "leaf-duff", "moss": "ground-moss", "slate": "schist",
	})
	Forms.Piece.instance(self, "Paper and humus relief", ground.build(), floor_ink)
	_wood_skin = _paint(TIMBER, {"dry": "quartered-bark", "moss": "mossed-bark", "pressure": "quartered-bark-pressure"})
	_stone_skin = _paint(TIMBER, {"dry": "schist", "moss": "ground-moss", "pressure": "schist-pressure"})
	_stone_skin.set_shader_parameter("stone", true)
	var limit: Array = vault_ground.recipe.extent
	walls.append(PackedVector2Array([Vector2(limit[0], limit[3]), Vector2(limit[2], limit[3]),
		Vector2(limit[2], limit[1]), Vector2(limit[0], limit[1]), Vector2(limit[0], limit[3])]))
	for entry: Dictionary in vault_ground.recipe.models:
		_install_sculpt(entry)
	_woodland_silhouettes()
	_understory()
	_overstory()
	atmosphere = Atmosphere.new()
	atmosphere.name = "Root Vault atmosphere"
	add_child(atmosphere)
	atmosphere.install(index, ground.height)
	atmosphere.sun.shadow_blur = 2.05
	atmosphere.sun.directional_shadow_max_distance = 63.5
	_warnings()


func present(traveler: Vector3, seconds: float, phase: float, weather: float) -> void:
	super(traveler, seconds, phase, weather)
	# Keep the existing clock and phase interpolation. The opening in this
	# canopy sits northwest of the lane, which shifts the key light locally.
	atmosphere.sun.rotation_degrees.y += 27.5


func _paint(shader: Shader, swatches: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for parameter: String in swatches:
		material.set_shader_parameter(parameter, _vault_texture(swatches[parameter]))
	_surfaces.append(material)
	return material


func _vault_texture(key: String) -> Texture2D:
	if not _images.has(key):
		var shared := key.begins_with("canopy-") or key == "fungi"
		var folder := SHARED_ART if shared else HERE + "art/"
		_images[key] = load(folder + key + ".png") as Texture2D
		assert(_images[key] != null)
	return _images[key]


func _ink_for(key: String) -> ShaderMaterial:
	if not _plants.has(key):
		var material := ShaderMaterial.new()
		material.shader = FERN
		material.set_shader_parameter("drawing", _vault_texture(key))
		material.set_shader_parameter("canopy", key.begins_with("canopy-"))
		material.set_shader_parameter("litter", key == "leaf-fragments")
		var amplitude := 0.17 if key.begins_with("canopy-") else 0.075
		if key == "fungi" or key == "leaf-fragments":
			amplitude = 0.0
		material.set_shader_parameter("amplitude", amplitude)
		_plants[key] = material
	return _plants[key]


func _install_sculpt(entry: Dictionary) -> void:
	var key := String(entry.name)
	catalog[key] = load(HERE + "runtime/" + key + ".glb") as PackedScene
	assert(catalog[key] != null)
	var anchor: Array = entry.anchor
	var at := Vector2(anchor[0], anchor[1])
	var height := float(anchor[2])
	assert(is_equal_approx(height, ground.height(at)))
	specimens[key] = _instantiate(key, Vector3(at.x, height, at.y))
	for contact: Array in entry.contacts:
		_disk(at + Vector2(contact[0], contact[1]), contact[2])
	for contact: Array in entry.toes:
		supports.append({"asset": key, "position_m": [contact[0], contact[1]], "gap_m": contact[2]})
	for ornament: Array in entry.plaques:
		var pin := Vector3(ornament[0], ornament[1], ornament[2] + 0.031)
		_leaf_mesh("fungi", pin, ornament[3], Vector2(0.51, 0.62), Vector3(-0.44, 0.06, 0.07))


func _instantiate(key: String, at: Vector3, yaw := 0.0, size := 1.0, cast := true) -> Node3D:
	var assembly := catalog[key].instantiate() as Node3D
	assert(assembly != null)
	add_child(assembly)
	var pieces := assembly.find_children("*", "MeshInstance3D", true, false)
	if assembly is MeshInstance3D:
		pieces.append(assembly)
	assert(pieces.size() == 1)
	for mesh: MeshInstance3D in pieces:
		mesh.material_override = _stone_skin if key == "river-schist" else _wood_skin
		if not cast:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	assembly.scale = Vector3.ONE * size
	assembly.rotation.y = yaw
	assembly.position = at
	return assembly


func _woodland_silhouettes() -> void:
	# The distant trees close the interior view. The three named foreground
	# sculpts carry the actual route and assayed contacts.
	for frame: Vector4 in [
		Vector4(-12.7, 7.0, 0.93, -0.98), Vector4(13.4, 10.7, 0.86, 0.97),
		Vector4(8.1, -15.7, 0.83, 0.84), Vector4(-13.4, -15.0, 0.96, -1.55),
		Vector4(0.3, -21.4, 0.75, 0.57), Vector4(5.6, -24.1, 0.61, -0.67),
		Vector4(-3.4, -26.0, 0.66, 1.91), Vector4(14.6, -25.0, 0.84, -0.57),
		Vector4(-10.0, -28.0, 0.88, 0.28), Vector4(8.6, -32.0, 0.66, 0.77),
	]:
		var at := Vector2(frame.x, frame.y)
		_instantiate("ridge-oak", _world(at, -0.24), frame.w, frame.z, false)
	# Reused stone shells have different portions buried in each bank.
	for frame: Vector4 in [
		Vector4(-5.05, 7.04, 0.74, 0.58), Vector4(-4.04, -2.10, 0.62, -0.54),
		Vector4(5.38, -8.2, 1.12, 2.46), Vector4(6.85, 7.1, 0.57, 1.27),
		Vector4(-4.44, 9.50, 0.36, 1.08), Vector4(3.73, -5.6, 0.25, 0.82),
		Vector4(4.67, 7.35, 0.24, 0.35), Vector4(-5.83, 6.59, 0.38, 1.25),
		Vector4(-0.38, -16.53, 0.87, 2.57), Vector4(8.11, -12.85, 0.70, -0.64),
	]:
		var at := Vector2(frame.x, frame.y)
		_instantiate("river-schist", _world(at, -0.16), frame.w, frame.z)
		if frame.z >= 0.56:
			_disk(at, 0.64 * frame.z)


func _understory() -> void:
	# Large accents frame the two entrances. Smaller fronds gather where the
	# banks shade the paper and where a buttress meets the soil.
	for frond: Vector4 in [
		Vector4(-6.8, 9.18, 1.64, -0.30), Vector4(-8.86, 10.05, 2.10, 0.13),
		Vector4(-6.22, 7.16, 1.53, 0.17), Vector4(-5.30, 5.76, 1.28, -0.37),
		Vector4(-5.08, 2.60, 1.12, 0.39), Vector4(-5.75, 0.01, 1.38, -0.13),
		Vector4(-5.66, -4.70, 1.19, -0.25), Vector4(-4.27, -6.67, 1.19, 0.14),
		Vector4(-4.19, -8.13, 1.44, -0.29), Vector4(-5.73, -10.60, 1.25, -0.2),
		Vector4(-2.17, -9.92, 0.72, 0.31), Vector4(-1.75, -15.94, 0.84, 0.19),
		Vector4(-7.51, -6.47, 1.32, -0.31), Vector4(-7.32, -9.50, 1.72, 0.24),
		Vector4(-5.15, -12.21, 1.26, 0.51), Vector4(-2.81, -12.68, 0.85, 0.27),
		Vector4(7.39, 8.24, 1.83, 0.27), Vector4(4.64, 8.89, 1.30, -0.31),
		Vector4(6.52, 5.64, 1.25, -0.40), Vector4(5.58, 3.94, 1.34, 0.23),
		Vector4(5.63, 1.05, 1.22, -0.36), Vector4(4.58, 0.14, 0.86, 0.08),
		Vector4(6.49, -4.97, 1.39, -0.25), Vector4(4.70, -7.41, 1.18, -0.24),
		Vector4(6.60, -9.58, 1.25, 0.37), Vector4(5.83, -12.58, 0.94, 0.20),
		Vector4(6.26, -16.78, 0.87, -0.36), Vector4(0.98, -18.13, 0.81, 0.33),
		Vector4(9.63, -0.41, 1.91, 0.27), Vector4(10.86, 3.17, 1.86, -0.23),
		Vector4(8.42, 1.77, 1.37, -0.38), Vector4(8.5, 6.12, 1.58, 0.12),
		Vector4(8.11, -6.74, 1.32, 0.13), Vector4(6.89, -2.26, 1.20, 0.31),
	]:
		var at := Vector2(frond.x, frond.y)
		_stem("sword-fern", at, frond.z, frond.w)
		_stem("long-frond", at + Vector2(-0.49, -0.62), frond.z * 0.80, frond.w + 0.42)
		_stem("forest-broadleaf", at + Vector2(0.64, 0.46), frond.z * 0.61, frond.w - 0.28)
	# Keep the north bend continuous with the foreground. These smaller
	# pockets sit behind the ridge buttresses and leave the center exposed.
	for frond: Vector4 in [
		Vector4(-4.06, -15.17, 1.44, 0.29), Vector4(-2.58, -13.95, 1.31, -0.44),
		Vector4(-0.75, -15.87, 1.12, -0.26), Vector4(0.63, -17.62, 1.03, 0.38),
		Vector4(4.83, -14.20, 1.15, -0.35), Vector4(6.71, -13.38, 1.24, 0.30),
		Vector4(5.67, -17.33, 1.26, 0.09), Vector4(7.75, -15.85, 1.35, -0.34),
	]:
		var at := Vector2(frond.x, frond.y)
		_stem("sword-fern", at, frond.z, frond.w)
		_stem("forest-broadleaf", at + Vector2(0.58, 0.72), frond.z * 0.67, frond.w - 0.17)
	for frame: Vector4 in [
		Vector4(-5.69, 10.22, 1.04, 0.04), Vector4(-10.8, 6.3, 1.7, -0.23),
		Vector4(5.16, 7.91, 0.98, 0.33), Vector4(9.9, 7.5, 1.55, 0.41),
		Vector4(11.5, 5.72, 1.39, -0.24), Vector4(-10.05, -8.11, 1.19, 0.07),
		Vector4(-8.48, -10.3, 1.35, -0.10), Vector4(8.26, -12.9, 1.13, 0.18),
		Vector4(3.85, -13.7, 0.63, -0.15), Vector4(5.98, -19.43, 0.81, 0.31),
	]:
		_stem("forest-broadleaf", Vector2(frame.x, frame.y), frame.z, frame.w)
	for patch: Vector4 in [
		Vector4(-3.63, 11.4, 2.0, 0.69), Vector4(-3.35, 8.1, 1.53, -0.88), Vector4(-2.56, 6.21, 1.64, 1.84),
		Vector4(-4.39, 4.8, 1.56, -0.34), Vector4(-3.34, 1.67, 2.0, 2.14), Vector4(-2.49, -0.32, 1.19, 0.82),
		Vector4(-3.39, -4.05, 1.21, 1.76), Vector4(-2.15, -6.51, 1.42, -0.15),
		Vector4(-0.59, -10.5, 1.56, 0.0), Vector4(2.80, 10.8, 1.81, -0.81),
		Vector4(3.67, 7.30, 1.7, 0.16), Vector4(3.13, 4.8, 1.23, 0.78), Vector4(2.48, 2.53, 1.08, -0.87),
		Vector4(2.22, -1.69, 1.47, 1.68), Vector4(3.66, -4.97, 1.48, 2.76),
		Vector4(3.94, -9.14, 1.16, -1.37), Vector4(4.66, -11.57, 1.55, 0.35),
	]:
		_litter(Vector2(patch.x, patch.y), patch.z, patch.w)


func _overstory() -> void:
	# Attach the high cutouts to the bough spans in the two sculpts.
	_leaf_mesh("canopy-cool", Vector3(-5.45, 7.23, -3.12), 4.65, Vector2(0.14, 0.14), Vector3(-0.73, 0.28, -0.22))
	_leaf_mesh("canopy-olive", Vector3(-2.78, 7.93, -3.99), 3.28, Vector2(0.85, 0.17), Vector3(-0.66, -0.29, 0.34))
	_leaf_mesh("canopy-cool", Vector3(-3.96, 7.11, -4.54), 3.62, Vector2(0.12, 0.09), Vector3(-0.54, 0.47, 0.22))
	_leaf_mesh("canopy-olive", Vector3(5.57, 8.48, -6.25), 4.63, Vector2(0.85, 0.18), Vector3(-0.69, 0.14, -0.23))
	_leaf_mesh("canopy-cool", Vector3(2.94, 8.55, -8.03), 4.02, Vector2(0.13, 0.14), Vector3(-0.68, 0.38, 0.23))
	_leaf_mesh("canopy-cool", Vector3(-2.38, 7.87, -15.84), 4.45, Vector2(0.14, 0.1), Vector3(-0.60, -0.20, -0.44))
	_leaf_mesh("canopy-olive", Vector3(11.6, 8.57, -11.31), 4.93, Vector2(0.86, 0.12), Vector3(-0.52, 0.12, -0.36))


func _stem(key: String, at: Vector2, tall: float, yaw: float) -> void:
	var texture := _vault_texture(key)
	var slope := ground.slope(at)
	if slope > 44.0:
		rejected_plants += 1
		return
	if not _profiles.has(key):
		_profiles[key] = Anchor.root_profile(texture, 0.965)
	var splay := tall * (0.26 if key == "long-frond" else 0.16)
	var root_u := 0.14 if key == "long-frond" else 0.51
	var mesh := Anchor.fitted(texture, _profiles[key], Vector2(root_u, 0.965), tall, at, yaw, ground.height, 0.022, splay)
	var plant := Forms.Piece.instance(self, key, mesh, _ink_for(key))
	plant.rotation.y = yaw
	plant.position = _world(at)
	if tall < 0.84:
		plant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roots.append({"asset": key, "position_m": [at.x, at.y], "slope_deg": slope,
		"gap_m": Anchor.worst_root_gap(mesh, at, yaw, ground.height)})


func _leaf_mesh(key: String, at: Vector3, tall: float, pin: Vector2, angle: Vector3) -> void:
	var texture := _vault_texture(key)
	var wide := tall * float(texture.get_width()) / texture.get_height()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: int in 10:
		for x: int in 10:
			var p := Vector2(x, z) / 9.0
			tool.set_uv(p)
			tool.set_normal(Vector3.BACK)
			var lift := sin(p.x * PI) * sin(p.y * PI) * tall * 0.11
			tool.add_vertex(Vector3((p.x - pin.x) * wide, (pin.y - p.y) * tall, lift))
	_append_grid(tool, 10)
	var fan := Forms.Piece.instance(self, key, tool.commit(), _ink_for(key))
	fan.position = at
	fan.rotation = angle
	if key == "fungi":
		fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _litter(at: Vector2, width: float, yaw: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: int in 8:
		for x: int in 8:
			var p := Vector2(x, z) / 7.0
			var displacement := ((p - Vector2.ONE * 0.5) * Vector2(width, width * 0.72)).rotated(yaw)
			tool.set_uv(p)
			tool.set_normal(Vector3.UP)
			tool.add_vertex(_world(at + displacement, 0.032))
	_append_grid(tool, 8)
	var leaf := Forms.Piece.instance(self, "Loose bronze leaves", tool.commit(), _ink_for("leaf-fragments"))
	leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _append_grid(tool: SurfaceTool, width: int) -> void:
	for z: int in range(width - 1):
		for x: int in range(width - 1):
			var p := z * width + x
			for index: int in [p, p + 1, p + width, p + 1, p + width + 1, p + width]:
				tool.add_index(index)
