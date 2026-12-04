extends Node3D
## Composes one scene with no generation or production integration.

const Terrain := preload("terrain.gd")
const Geology := preload("geology.gd")
const Foliage := preload("foliage.gd")
const Water := preload("water.gd")
const Cues := preload("combat_readability.gd")
const Marks := preload("ground_marks.gd")
const Piece := preload("mesh_piece.gd")
const SLATE := preload("slate.gdshader")

var rock := Geology.new()
var plants := Foliage.new()
var water := Water.new()
var cues := Cues.new()
var walls: Array[PackedVector2Array] = []


func _ready() -> void:
	_light()
	var paint := ShaderMaterial.new()
	paint.shader = SLATE
	paint.set_shader_parameter("paper", preload("art/paper.png"))
	paint.set_shader_parameter("slate_face", preload("art/slate-face.png"))
	paint.set_shader_parameter("slate_bed", preload("art/slate-bed.png"))
	paint.set_shader_parameter("wet_slate", preload("art/wet-slate.png"))
	paint.set_shader_parameter("soil", preload("art/soil.png"))
	Piece.instance(self, "Continuous paper, bedrock and river bed", Terrain.mesh(), paint)
	add_child(Marks.new())
	add_child(rock)
	rock.build(paint)
	add_child(plants)
	add_child(water)
	add_child(cues)
	_contacts()


func present(at: Vector2, delta: float, seconds: float) -> void:
	rock.present(at, delta)
	water.present(seconds)
	plants.present(seconds)
	cues.present(seconds)


func _light() -> void:
	var ambience := Environment.new()
	ambience.background_mode = Environment.BG_COLOR
	ambience.background_color = Color("#b8bcb5")
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = ambience
	add_child(atmosphere)
	var sidelight := DirectionalLight3D.new()
	sidelight.rotation_degrees = Vector3(-49.0, -141.0, 0.0)
	sidelight.light_color = Color("#fff8e9")
	sidelight.light_energy = 0.20
	sidelight.shadow_enabled = true
	sidelight.shadow_blur = 1.72
	sidelight.directional_shadow_max_distance = 60.0
	sidelight.directional_shadow_blend_splits = true
	add_child(sidelight)


func _contacts() -> void:
	var bounds := Terrain.LIMITS
	walls.append(PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y), bounds.position]))
	var bank := PackedVector2Array()
	for z: int in range(-27, 24):
		bank.append(Vector2(Terrain.shore(float(z)) + 0.022, z))
	walls.append(bank)
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	for index: int in 24:
		var z := -16.47 + index * 0.5
		var toe := Terrain.spur(z)
		lower.append(Vector2(toe.x + 0.14, z))
		upper.append(Vector2(toe.x + toe.y - 0.14, z))
	walls.append(lower)
	walls.append(upper)

	var x := Terrain.CAVE_X
	var mouth := Terrain.CAVE_MOUTH + 0.75
	var rear := Terrain.CAVE_END + 0.11
	walls.append(PackedVector2Array([Vector2(x - 3.2, mouth), Vector2(x - Geology.CLEAR_WIDTH * 0.5, mouth),
		Vector2(x - Geology.CLEAR_WIDTH * 0.5, rear), Vector2(x + Geology.CLEAR_WIDTH * 0.5, rear),
		Vector2(x + Geology.CLEAR_WIDTH * 0.5, mouth), Vector2(x + 3.27, mouth),
		Vector2(x + 3.70, rear - 0.65), Vector2(x + 2.80, rear - 1.4),
		Vector2(x - 3.35, rear - 1.4), Vector2(x - 3.45, mouth)]))
	walls.append_array(rock.footprints)
