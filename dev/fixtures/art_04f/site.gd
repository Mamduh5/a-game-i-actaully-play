extends "res://dev/fixtures/art_04e/site.gd"
## The Root Vault's two approaches share the same ridge and old drainage slope.

const Terrain := preload("ground.gd")
const FLOOR := preload("paper.gdshader")
const SCULPT_INK := preload("timber.gdshader")
const BOTANY := preload("plant.gdshader")
const STORM := preload("readability.gd")
const SUPPORT_PATH := "res://dev/fixtures/art_04e/"
const NEW_PATH := "res://dev/fixtures/art_04f/"
const LOCAL_SWATCHES := ["paper-fibre", "peat-and-leaves", "pencil-moss", "schist-bedding", "oak-components",
	"maidenhair", "heartleaf", "moss-tassel", "leaf-fragments"]

var vault: Terrain
var warnings: STORM
var quality := 0
var detail: Array[GeometryInstance3D] = []
var rain: MultiMesh
var render_keys: Dictionary[ShaderMaterial, Dictionary] = {}
var _painted: Dictionary[String, bool] = {}
var _support_skin: ShaderMaterial
var _hero_skin: ShaderMaterial
var _reduced: Dictionary[String, Texture2D] = {}
var _canopy_centres := PackedVector4Array()
var _canopy_form := PackedVector2Array()
var _air_ink := Color("#748b99")


func compose(index: int) -> void:
	assert(index == 0)
	vault = Terrain.new(index)
	if not vault.valid:
		push_error("Invalid ART-04F terrain table.")
		get_tree().quit(2)
		return
	ground = vault
	for row: Array in vault.recipe.canopy:
		_canopy_centres.append(Vector4(row[0], row[1], row[2], row[3]))
		_canopy_form.append(Vector2(row[4], row[5]))
	assert(_canopy_centres.size() == 7)
	var soil := _paint(FLOOR, {
		"paper": "paper-fibre", "duff": "peat-and-leaves", "moss": "pencil-moss", "slate": "schist-bedding",
	})
	Forms.Piece.instance(self, "Forest floor and open paper", ground.build(), soil)
	var timber := {"dry": "quartered-bark", "moss": "mossed-bark", "component": "oak-components"}
	_hero_skin = _paint(SCULPT_INK, timber)
	_hero_skin.set_shader_parameter("cutaway", true)
	_support_skin = _paint(SCULPT_INK, timber)
	_support_skin.set_shader_parameter("painted", false)
	_stone_skin = _paint(SCULPT_INK, {"dry": "schist-bedding", "moss": "pencil-moss", "component": "oak-components"})
	_stone_skin.set_shader_parameter("stone", true)
	_stone_skin.set_shader_parameter("cutaway", true)
	var limit: Array = vault.recipe.extent
	walls.append(PackedVector2Array([Vector2(limit[0], limit[3]), Vector2(limit[2], limit[3]),
		Vector2(limit[2], limit[1]), Vector2(limit[0], limit[1]), Vector2(limit[0], limit[3])]))
	for key: String in ["ridge-oak", "river-schist"]:
		catalog[key] = load(SUPPORT_PATH + "runtime/" + key + ".glb") as PackedScene
	for sculpture: Dictionary in vault.recipe.models:
		_register_form(sculpture)
	_supports()
	_planted_banks()
	_hanging_canopy()

	atmosphere = Atmosphere.new()
	atmosphere.name = "Root Vault day, night and rain"
	add_child(atmosphere)
	atmosphere.install(index, ground.height)
	for node: Node in atmosphere.get_children():
		if node is MultiMeshInstance3D:
			rain = (node as MultiMeshInstance3D).multimesh
	assert(rain != null)
	warnings = STORM.new()
	warnings.name = "Temporary combat rehearsal"
	add_child(warnings)
	warnings.install(ground.height)
	warnings.hide()
	cues = warnings
	set_quality(0)


func present(traveler: Vector3, seconds: float, phase: float, weather: float) -> void:
	atmosphere.present(seconds, phase, weather)
	atmosphere.sun.rotation_degrees.y += 22.0
	atmosphere.sun.light_energy *= 1.13 - weather * 0.14
	atmosphere.sun.light_color = atmosphere.sun.light_color.lerp(Color("#fff3e9"), 0.29 * (1.0 - minf(1.0, phase)))
	var mood := Color("#85969f").lerp(Color("#717d98"), phase * 0.48)
	_air_ink = mood.lerp(Color("#7b8c94"), weather * 0.24)
	for mat: ShaderMaterial in _surfaces:
		mat.set_shader_parameter("phase", phase)
		mat.set_shader_parameter("fill", atmosphere.fill)
		mat.set_shader_parameter("air", _air_ink)
		mat.set_shader_parameter("wet", weather)
	var eye := get_viewport().get_camera_3d().global_position
	var focus := traveler + Vector3.UP * 0.91
	_hero_skin.set_shader_parameter("traveler", focus)
	_hero_skin.set_shader_parameter("viewpoint", eye)
	_stone_skin.set_shader_parameter("traveler", focus)
	_stone_skin.set_shader_parameter("viewpoint", eye)
	for mat: ShaderMaterial in _plants.values():
		mat.set_shader_parameter("phase", phase)
		mat.set_shader_parameter("fill", atmosphere.fill)
		mat.set_shader_parameter("air", _air_ink)
		mat.set_shader_parameter("clock", seconds)
		mat.set_shader_parameter("weather", weather)
		mat.set_shader_parameter("traveler", focus)
		mat.set_shader_parameter("viewpoint", eye)
	warnings.present(seconds, phase)


func set_quality(index: int) -> void:
	quality = index
	var compact := index == 1
	for node: GeometryInstance3D in detail:
		node.visible = not compact
	for mat: ShaderMaterial in render_keys:
		var bindings := render_keys[mat]
		for name: String in bindings:
			mat.set_shader_parameter(name, _resized(bindings[name]) if compact else _vault_texture(bindings[name]))
		mat.set_shader_parameter("reduced", compact)
		mat.set_shader_parameter("air_strength", 0.72 if compact else 1.0)
	atmosphere.sun.directional_shadow_mode = (DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if compact
		else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	atmosphere.sun.directional_shadow_max_distance = 43.0 if compact else 64.0
	atmosphere.sun.shadow_blur = 1.22 if compact else 2.65
	rain.visible_instance_count = 76 if compact else rain.instance_count
	if compact:
		_images.clear()
	else:
		_reduced.clear()


func _paint(shader: Shader, swatches: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	_register_material(material, swatches)
	_surfaces.append(material)
	return material


func _register_material(material: ShaderMaterial, swatches: Dictionary) -> void:
	render_keys[material] = swatches
	material.set_shader_parameter("canopy_centre", _canopy_centres)
	material.set_shader_parameter("canopy_form", _canopy_form)
	for parameter: String in swatches:
		material.set_shader_parameter(parameter, _vault_texture(swatches[parameter]))


func _vault_texture(key: String) -> Texture2D:
	if not _images.has(key):
		var folder := SUPPORT_PATH + "art/"
		if key in LOCAL_SWATCHES:
			folder = NEW_PATH + "art/"
		elif key.begins_with("canopy-") or key == "fungi":
			folder = SHARED_ART
		_images[key] = load(folder + key + ".png") as Texture2D
	return _images[key]


func _resized(key: String) -> Texture2D:
	if not _reduced.has(key):
		var raster := _vault_texture(key).get_image()
		if raster.is_compressed():
			raster.decompress()
		raster.clear_mipmaps()
		var size := (raster.get_size() / 2).max(Vector2i.ONE)
		raster.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		raster.generate_mipmaps()
		_reduced[key] = ImageTexture.create_from_image(raster)
	return _reduced[key]


func _ink_for(key: String) -> ShaderMaterial:
	if not _plants.has(key):
		var material := ShaderMaterial.new()
		material.shader = BOTANY
		_register_material(material, {"drawing": key})
		var above := key.begins_with("canopy-") or key == "moss-tassel"
		material.set_shader_parameter("canopy", above)
		material.set_shader_parameter("litter", key == "fungi" or key == "leaf-fragments")
		var sway := 0.11 if above else 0.076
		if key == "fungi" or key == "leaf-fragments":
			sway = 0.0
		material.set_shader_parameter("amplitude", sway)
		_plants[key] = material
	return _plants[key]


func _register_form(entry: Dictionary) -> void:
	var name_key := String(entry.name)
	_painted[name_key] = name_key != "rain-ledge"
	catalog[name_key] = load(NEW_PATH + "runtime/" + name_key + ".glb") as PackedScene
	var datum: Array = entry.anchor
	var at := Vector2(datum[0], datum[1])
	var y := float(datum[2])
	assert(absf(y - ground.height(at)) < 0.001)
	specimens[name_key] = _make_form(name_key, Vector3(at.x, y, at.y))
	for contact: Array in entry.contacts:
		_disk(at + Vector2(contact[0], contact[1]), contact[2])
	for contact: Array in entry.toes:
		supports.append({"asset": name_key, "position_m": [contact[0], contact[1]], "gap_m": contact[2]})
	for fungus: Array in entry.plaques:
		var pin := Vector3(fungus[0], fungus[1], fungus[2] + 0.039)
		_leaf_mesh("fungi", pin, fungus[3], Vector2(0.50, 0.62), Vector3(-0.42, 0.07, 0.07))


func _make_form(key: String, at: Vector3, yaw := 0.0, size := Vector3.ONE, cast := true) -> Node3D:
	var assembly := catalog[key].instantiate() as Node3D
	assert(assembly != null)
	add_child(assembly)
	var pieces := assembly.find_children("*", "MeshInstance3D", true, false)
	if assembly is MeshInstance3D:
		pieces.append(assembly)
	assert(pieces.size() == 1)
	for piece: MeshInstance3D in pieces:
		if key in ["river-schist", "rain-ledge"]:
			piece.material_override = _stone_skin
		else:
			piece.material_override = _hero_skin if _painted.get(key, false) else _support_skin
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	assembly.position = at
	assembly.rotation.y = yaw
	assembly.scale = size
	return assembly


func _supports() -> void:
	for frame: Vector4 in [
		Vector4(-13.70, 8.67, 0.77, -0.88), Vector4(13.80, 10.7, 1.06, 0.96),
		Vector4(-4.90, -10.8, 0.86, -0.05), Vector4(-9.35, -8.48, 0.76, 1.22),
		Vector4(-13.31, -16.2, 0.71, -1.8), Vector4(13.18, -10.31, 0.86, 2.01),
		Vector4(-4.25, -24.89, 0.90, 2.26), Vector4(1.57, -23.86, 0.82, 0.46),
		Vector4(5.01, -25.39, 0.71, -0.81), Vector4(13.67, -23.48, 0.85, 1.76),
		Vector4(-9.32, -23.9, 0.62, -1.81), Vector4(8.73, -29.5, 0.80, -0.91),
	]:
		var at := Vector2(frame.x, frame.y)
		var wide := frame.z * (0.73 + 0.29 * absf(cos(frame.w)))
		var stem := _make_form("ridge-oak", _world(at, -0.13), frame.w, Vector3(wide, frame.z, wide), false)
		if at.y < -21.0:
			var fan := "canopy-cool" if frame.w > 0.3 else "canopy-olive"
			var side := 0.14 if fan == "canopy-cool" else 0.85
			_leaf_mesh(fan, stem.to_global(Vector3(2.40, 6.68, -2.54)), frame.z * 5.4,
				Vector2(side, 0.14), Vector3(-0.64, frame.w, sin(frame.w) * 0.32))
		if absf(at.x) < 11.5 and at.y > -21.0:
			_disk(at, 1.86 * wide)
	# Beyond the traversable margin the woodland rises into staggered ridges.
	# These low-cost silhouettes close the view from the shelf and wide lens.
	for frame: Vector4 in [
		Vector4(-13.4, -35.5, 0.77, -1.78), Vector4(-7.9, -32.85, 0.76, 0.98),
		Vector4(-1.95, -34.16, 0.68, -0.87), Vector4(3.17, -36.52, 0.79, 0.57),
		Vector4(8.40, -38.48, 0.75, 2.18), Vector4(13.47, -33.86, 0.89, 0.30),
		Vector4(19.73, -33.28, 0.83, -0.98), Vector4(1.43, -42.55, 0.70, 1.67),
		Vector4(-9.54, -41.34, 0.91, 0.68), Vector4(12.9, -43.75, 0.85, -1.57),
	]:
		var stem := _make_form("ridge-oak", _world(Vector2(frame.x, frame.y), -0.22), frame.w,
			Vector3(frame.z * 0.59, frame.z * 1.08, frame.z * 0.66), false)
		_leaf_mesh("canopy-cool", stem.to_global(Vector3(2.61, 6.83, -2.54)), frame.z * 5.77,
			Vector2(0.14, 0.11), Vector3(-0.59, frame.w, sin(frame.w) * 0.24))
		var needle := get_child(get_child_count() - 1) as GeometryInstance3D
		needle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		detail.append(needle)
	var masses: Array[Vector4] = [
		Vector4(-6.05, 7.54, 1.11, 0.23), Vector4(-5.81, 3.74, 0.48, 0.52),
		Vector4(5.98, 6.02, 1.12, 2.15), Vector4(6.86, 7.04, 0.53, 0.36),
		Vector4(4.80, -7.53, 0.82, 2.56), Vector4(-3.37, -6.58, 0.58, -0.64),
		Vector4(3.85, -17.65, 0.64, -1.53), Vector4(9.88, -16.0, 0.54, -0.84),
		Vector4(-3.92, -18.58, 0.96, 0.38), Vector4(6.0, -19.72, 0.46, 0.99),
		Vector4(11.82, -14.3, 1.32, 1.19), Vector4(3.87, -15.1, 0.44, -0.61),
	]
	for row: Vector4 in masses:
		var at := Vector2(row.x, row.y)
		var cut := Vector3(1.0, 0.63 + 0.28 * absf(cos(row.w)), 0.74 + 0.22 * absf(sin(row.w)))
		_make_form("river-schist", _world(at, -0.12), row.w, cut * row.z)
		if row.z > 0.6:
			_disk(at, row.z * 0.58)


func _planted_banks() -> void:
	# Damper lee of the hill. Ferns mass around two or three large accents.
	_bed("sword-fern", [
		Vector4(-7.7, 10.26, 2.08, -0.29), Vector4(-6.02, 8.99, 1.43, 0.24),
		Vector4(-6.50, 7.40, 1.30, 0.36), Vector4(-8.41, 5.86, 1.41, -0.36),
		Vector4(-5.10, 1.69, 1.08, 0.47), Vector4(-5.89, -3.79, 1.32, -0.25), Vector4(-3.30, -6.49, 1.10, 0.13),
		Vector4(6.86, 7.67, 1.43, 0.48), Vector4(6.15, 5.19, 1.35, -0.27), Vector4(6.99, 2.97, 0.98, 0.69),
		Vector4(7.84, 10.18, 1.92, -0.43), Vector4(10.12, 3.56, 1.26, 0.45),
		Vector4(6.31, -8.27, 1.30, -0.34), Vector4(-2.60, -11.68, 1.43, 0.31), Vector4(-4.13, -13.21, 1.29, 0.52),
		Vector4(3.53, -10.23, 0.78, 0.31), Vector4(9.40, -13.35, 1.36, 0.55), Vector4(6.86, -19.71, 0.88, -0.33),
	])
	# Long stems leave gaps between the broad leaves and the exposed track.
	_bed("heartleaf", [
		Vector4(-8.61, 10.67, 1.76, -0.45), Vector4(-7.45, 7.08, 1.52, 0.25), Vector4(-8.44, 3.88, 1.43, 0.17),
		Vector4(-5.81, 3.40, 0.90, -0.39), Vector4(-7.09, -1.74, 1.37, 0.26), Vector4(-7.65, -6.28, 1.30, 0.22),
		Vector4(6.96, 9.94, 1.48, 0.35), Vector4(7.88, 7.75, 1.32, -0.40), Vector4(7.74, 2.53, 1.44, -0.10),
		Vector4(9.93, 4.75, 1.54, -0.29), Vector4(9.12, 4.06, 1.06, 0.57),
		Vector4(4.45, -0.85, 0.81, 0.16), Vector4(6.32, -4.70, 1.32, -0.47), Vector4(5.48, -8.91, 0.94, 0.20),
		Vector4(4.01, -15.8, 0.90, -0.53), Vector4(10.87, -17.35, 1.16, 0.45),
		Vector4(-2.71, -16.59, 1.22, -0.28), Vector4(-3.39, -19.23, 1.16, 0.58),
		Vector4(2.15, -21.2, 1.22, 0.20), Vector4(9.68, -20.38, 0.86, 0.57),
	])
	_bed("maidenhair", [
		Vector4(-5.41, 8.73, 0.63, 0.24), Vector4(-5.68, 6.73, 0.69, -0.31), Vector4(-6.84, 6.80, 0.65, 0.38),
		Vector4(-5.29, 2.60, 0.70, -0.13), Vector4(-4.94, 1.36, 0.73, 0.31), Vector4(-3.81, -2.3, 0.69, -0.26),
		Vector4(-3.28, -6.02, 0.71, 0.55), Vector4(-4.49, -7.92, 0.98, -0.42), Vector4(-3.43, -10.9, 0.74, 0.09),
		Vector4(5.91, 7.79, 0.79, 0.29), Vector4(5.16, 7.3, 0.61, -0.41), Vector4(6.24, 5.5, 0.66, -0.42),
		Vector4(4.44, 4.04, 0.68, 0.47), Vector4(4.88, 1.95, 0.74, 0.58), Vector4(5.21, -4.55, 0.72, 0.79),
		Vector4(4.30, -8.30, 0.57, -0.14), Vector4(4.76, -11.24, 0.61, 0.31), Vector4(6.91, -12.79, 0.81, -0.31),
		Vector4(5.58, -14.34, 0.63, 0.55), Vector4(6.63, -17.14, 0.58, -0.17), Vector4(7.20, -18.86, 0.61, 0.32),
		Vector4(9.72, -18.07, 0.72, 0.81), Vector4(9.18, -16.42, 0.62, -0.16), Vector4(4.45, -17.76, 0.58, 0.41),
		Vector4(-1.40, -14.48, 0.54, 0.14), Vector4(3.05, -19.18, 0.64, -0.44),
	], true)
	_bed("forest-broadleaf", [
		Vector4(-1.78, -15.63, 1.20, -0.43), Vector4(-3.91, -18.27, 1.25, 0.29), Vector4(-5.98, -19.22, 1.32, -0.11),
		Vector4(-5.32, -22.70, 0.93, 0.53), Vector4(2.07, -20.88, 1.03, 0.33), Vector4(8.25, -21.74, 1.16, 0.23),
		Vector4(13.99, -17.41, 1.38, 0.27), Vector4(11.74, -11.22, 1.38, 0.18), Vector4(-8.43, -10.41, 1.38, 0.56),
	])

	# The clearing's center is intentionally quiet. Litter collects in gutters
	# and where the clearing's edge catches behind stones.
	for patch: Vector4 in [
		Vector4(-4.17, 9.73, 2.38, 0.79), Vector4(-4.78, 7.21, 1.53, -0.98),
		Vector4(-3.97, 5.8, 1.50, 1.78), Vector4(-3.50, 3.91, 1.82, -0.45), Vector4(-3.81, 1.6, 1.91, 1.85),
		Vector4(-2.91, 0.25, 1.58, 1.18), Vector4(-1.83, -5.07, 1.42, 1.57), Vector4(-1.92, -7.35, 1.42, -0.24),
		Vector4(4.05, 10.83, 2.24, -0.85), Vector4(4.91, 8.31, 1.81, 0.19), Vector4(3.99, 4.85, 1.23, 0.31),
		Vector4(2.79, 2.03, 1.15, -0.67), Vector4(2.20, -1.01, 1.57, 1.58), Vector4(3.10, -5.77, 1.33, 2.49),
		Vector4(3.29, -7.85, 1.14, -1.34), Vector4(5.40, -12.65, 1.37, -0.72),
		Vector4(6.62, -16.02, 0.76, 1.33), Vector4(8.81, -17.44, 0.89, -0.57), Vector4(-1.22, -18.62, 1.41, 0.87),
	]:
		_litter(Vector2(patch.x, patch.y), patch.z, patch.w)
		detail.append(get_child(get_child_count() - 1) as GeometryInstance3D)


func _bed(key: String, rows: Array[Vector4], optional: bool = false) -> void:
	for row: Vector4 in rows:
		if absf(vault.track(row.y).x - row.x) < 0.53:
			continue
		var count := get_child_count()
		_stem(key, Vector2(row.x, row.y), row.z, row.w)
		if get_child_count() > count and optional:
			detail.append(get_child(count) as GeometryInstance3D)


func _hanging_canopy() -> void:
	_leaf_mesh("canopy-cool", Vector3(-5.45, 7.15, -3.20), 4.14, Vector2(0.14, 0.14), Vector3(-0.77, 0.30, -0.24))
	_leaf_mesh("canopy-olive", Vector3(-2.78, 7.98, -4.06), 3.29, Vector2(0.85, 0.16), Vector3(-0.63, -0.28, 0.31))
	_leaf_mesh("moss-tassel", Vector3(-5.77, 7.24, -2.76), 1.83, Vector2(0.12, 0.12), Vector3(-0.22, -0.35, 0.08))
	_leaf_mesh("moss-tassel", Vector3(-3.32, 7.70, -3.88), 1.33, Vector2(0.11, 0.13), Vector3(-0.19, -0.38, -0.14))
	_leaf_mesh("canopy-olive", Vector3(5.57, 8.57, -6.22), 4.47, Vector2(0.85, 0.18), Vector3(-0.70, 0.12, -0.22))
	_leaf_mesh("canopy-cool", Vector3(2.94, 8.66, -8.04), 3.61, Vector2(0.13, 0.14), Vector3(-0.68, 0.38, 0.21))
	_leaf_mesh("moss-tassel", Vector3(3.42, 8.61, -7.88), 1.56, Vector2(0.15, 0.11), Vector3(-0.21, 0.44, -0.18))
	_leaf_mesh("canopy-cool", Vector3(-2.76, 8.02, -12.65), 3.94, Vector2(0.14, 0.10), Vector3(-0.59, 0.16, -0.41))
	_leaf_mesh("canopy-olive", Vector3(10.76, 8.05, -14.10), 4.05, Vector2(0.84, 0.15), Vector3(-0.57, -0.13, -0.32))
