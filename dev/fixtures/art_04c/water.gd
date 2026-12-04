extends Node3D
## Water sources, falls and foam are registered to the same site metres.

const Terrain := preload("terrain.gd")
const Piece := preload("mesh_piece.gd")
const PIGMENT := preload("art/pigment.png")
const STRANDS := preload("art/fall-strands.png")
const VEIL := preload("art/fall-veil.png")
const FOAM := preload("art/foam.png")
const SPRAY := preload("art/spray.png")
const POOL := preload("pool.gdshader")
const FALL := preload("fall.gdshader")
const LAYER := preload("wash_layer.gdshader")
const IMPACT := Vector2(Terrain.FALL_X, Terrain.FALL_FOOT)

var _paint: Array[ShaderMaterial] = []
var _foam: ShaderMaterial
var _mist: Array[MeshInstance3D] = []
var _mist_paint: Array[ShaderMaterial] = []


func _ready() -> void:
	_body("Pool and lower run", Rect2(-36.0, Terrain.FALL_LIP - 0.2, 37.0, 52.0),
		Terrain.WATER_LEVEL, 0.53, false)
	_body("Headwater", Rect2(-15.85, -56.0, 9.05, 44.83),
		Terrain.UPPER_WATER, 0.45, true)
	_fall("Main pale waterfall fibres", STRANDS, 0.0, 3.44, 0.0, 0.98)
	_fall("Broken waterfall veil", VEIL, 1.03, 2.24, 1.95, 0.64)
	_foam = _layer(FOAM, 0.91)
	var bed := PlaneMesh.new()
	bed.size = Vector2(6.10, 5.64)
	_sheet("Impact foam", bed, _foam).position = Vector3(IMPACT.x + 0.30, Terrain.WATER_LEVEL + 0.016, IMPACT.y + 0.80)
	var runoff := PlaneMesh.new()
	runoff.size = Vector2(2.53, 4.93)
	var white := _sheet("Downstream pencil froth", runoff, _layer(FOAM, 0.61))
	white.position = Vector3(-16.30, Terrain.WATER_LEVEL + 0.018, 14.75)
	white.rotation.y = 0.48
	for index: int in 3:
		var quad := QuadMesh.new()
		quad.size = Vector2(5.15, 2.60)
		var mist := _layer(SPRAY, 0.28)
		var card := _sheet("Drifting atomized spray", quad, mist)
		card.rotation.x = -0.38
		_mist.append(card)
		_mist_paint.append(mist)
	present(0.0)


func present(at: float) -> void:
	for material: ShaderMaterial in _paint:
		material.set_shader_parameter("seconds", at)
	_foam.set_shader_parameter("spread", 0.97 + 0.05 * sin(at * 2.2))
	for index: int in _mist.size():
		var phase := fposmod(at * (0.24 + index * 0.04) + index / 3.0, 1.0)
		_mist[index].position = Vector3(IMPACT.x + (index - 1) * 1.12 + phase * 1.02,
			Terrain.WATER_LEVEL + 0.33 + phase * 0.97, IMPACT.y + 0.16 + phase * 1.37)
		_mist[index].scale = Vector3.ONE * (0.66 + phase * 0.47)
		_mist_paint[index].set_shader_parameter("opacity", sin(PI * phase) * (0.26 - index * 0.043))


func _shader(shader: Shader) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	_paint.append(paint)
	return paint


func _layer(art: Texture2D, opacity: float) -> ShaderMaterial:
	var material := _shader(LAYER)
	material.set_shader_parameter("plate", art)
	material.set_shader_parameter("pigment", PIGMENT)
	material.set_shader_parameter("opacity", opacity)
	material.render_priority = 2
	return material


func _sheet(label: String, mesh: Mesh, paint: ShaderMaterial) -> MeshInstance3D:
	var item := Piece.instance(self, label, mesh, paint)
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return item


func _body(label: String, bounds: Rect2, elevation: float, step: float, upper: bool) -> void:
	var material := _shader(POOL)
	material.set_shader_parameter("wash", PIGMENT)
	material.set_shader_parameter("impact", IMPACT)
	material.set_shader_parameter("headwater", float(upper))
	material.render_priority = -1
	var cols := ceili(bounds.size.x / step) + 1
	var rows := ceili(bounds.size.y / step) + 1
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in rows:
		for col: int in cols:
			var at := bounds.position + bounds.size * Vector2(float(col) / (cols - 1), float(row) / (rows - 1))
			tool.set_color(Color(clampf((elevation - Terrain.height(at)) * 0.25, 0.0, 1.0), 0.0, 0.0))
			tool.add_vertex(Vector3(at.x, elevation, at.y))
	for row: int in range(rows - 1):
		for col: int in range(cols - 1):
			var a := row * cols + col
			for idx: int in [a, a + 1, a + cols, a + 1, a + cols + 1, a + cols]:
				tool.add_index(idx)
	_sheet(label, tool.commit(), material)


func _fall(label: String, texture: Texture2D, x_shift: float, width: float, phase: float, opacity: float) -> void:
	var material := _shader(FALL)
	material.set_shader_parameter("strands", texture)
	material.set_shader_parameter("wash", PIGMENT)
	material.set_shader_parameter("offset", phase)
	material.set_shader_parameter("opacity", opacity)
	material.render_priority = 1
	var rings: Array[PackedVector3Array] = []
	var shades := PackedColorArray()
	for row: int in 27:
		var at := float(row) / 26.0
		var freefall := pow(at, 1.52)
		var y := lerpf(Terrain.UPPER_WATER + 0.018, Terrain.WATER_LEVEL - 0.07, freefall)
		var z := lerpf(Terrain.FALL_LIP - 0.65, Terrain.FALL_FOOT, pow(at, 0.83)) + phase * 0.063
		var ring := PackedVector3Array()
		for i: int in 11:
			var across := float(i) / 10.0 - 0.5
			var x := IMPACT.x + x_shift + across * width * (0.85 + at * 0.11)
			ring.append(Vector3(x, y, z + sin(across * 13.0 + phase) * 0.11 * at))
		rings.append(ring)
		shades.append(Color.WHITE)
	_sheet(label, Piece.strips(rings, shades, true), material)
