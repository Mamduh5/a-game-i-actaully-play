extends RefCounted
## Bind the experimental materials to the existing Root Vault mesh instances.

const GroveSite := preload("res://dev/fixtures/art_04f/site.gd")
const SOIL := preload("art/soil_and_paper.tres")
const WOOD := preload("art/graphite_wood.tres")
const STONE := preload("art/illustrated_stone.tres")
const PLANTS := preload("art/vegetation.tres")
const WASH := preload("art/underpainting.png")
const PENCIL := preload("art/pencil-pressure.png")

var original: Dictionary[MeshInstance3D, ShaderMaterial] = {}
var alternatives: Dictionary[ShaderMaterial, ShaderMaterial] = {}
var active := false
var _site: GroveSite


func install(vault: GroveSite) -> void:
	_site = vault
	for piece: MeshInstance3D in vault.find_children("*", "MeshInstance3D", true, false):
		var material := piece.material_override as ShaderMaterial
		if not vault.render_keys.has(material):
			continue
		original[piece] = material
		if not alternatives.has(material):
			alternatives[material] = _profile(material)


func select(candidate: int, inspection: int) -> void:
	active = candidate != 0 or inspection != 0
	if active:
		for material: ShaderMaterial in alternatives.values():
			material.set_shader_parameter("study", candidate)
			material.set_shader_parameter("inspection", inspection)
		refresh_preset()
	for piece: MeshInstance3D in original:
		var material := original[piece]
		piece.material_override = alternatives[material] if active else material


func refresh_preset() -> void:
	if not active:
		return
	for source: ShaderMaterial in alternatives:
		var destination := alternatives[source]
		var textures := _site.render_keys[source]
		for parameter: String in textures:
			destination.set_shader_parameter(parameter, source.get_shader_parameter(parameter))
		for parameter: String in ["reduced", "air_strength"]:
			destination.set_shader_parameter(parameter, source.get_shader_parameter(parameter))


func present(foot: Vector3, eye: Vector3, seconds: float, wet: float) -> void:
	if not active:
		return
	var fill := _site.atmosphere.fill
	var sun := _site.atmosphere.sun.global_basis.z
	for material: ShaderMaterial in alternatives.values():
		material.set_shader_parameter("traveler", foot + Vector3.UP * 0.91)
		material.set_shader_parameter("viewpoint", eye)
		material.set_shader_parameter("fill", fill)
		material.set_shader_parameter("air", _site._air_ink)
		material.set_shader_parameter("wet", wet)
		if material.shader == PLANTS.shader:
			material.set_shader_parameter("clock", seconds)
		else:
			material.set_shader_parameter("sun_axis", sun)


func _profile(source: ShaderMaterial) -> ShaderMaterial:
	var template: ShaderMaterial
	if source.shader == GroveSite.FLOOR:
		template = SOIL
	elif source.shader == GroveSite.BOTANY:
		template = PLANTS
	else:
		template = STONE if source.get_shader_parameter("stone") == true else WOOD
	var material := template.duplicate() as ShaderMaterial
	for parameter: String in ["canopy_centre", "canopy_form"]:
		material.set_shader_parameter(parameter, source.get_shader_parameter(parameter))
	if template == PLANTS:
		for parameter: String in ["canopy", "litter", "amplitude"]:
			material.set_shader_parameter(parameter, source.get_shader_parameter(parameter))
	else:
		material.set_shader_parameter("pencil", PENCIL)
		if template == SOIL:
			material.set_shader_parameter("wash", WASH)
		else:
			material.set_shader_parameter("painted", source == _site._hero_skin)
			material.set_shader_parameter("cutaway", source.get_shader_parameter("cutaway") == true)
	return material
