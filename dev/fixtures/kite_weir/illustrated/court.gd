extends "../site.gd"
## The illustrated court reuses the measured terrain and masonry.

const PIGMENT := preload("court.gdshader")
const FLOOR := preload("limestone.png")
const ALDER := preload("alder.png")
const REEDS := preload("reeds.svg")
const REGULATOR := preload("regulator.svg")
const SAIL := preload("sail.svg")


func _build_site() -> void:
	_water()
	_crossings()
	_scenery()
	_court_inlay()


func _texture(label: String) -> Texture2D:
	match label:
		"weir_frame": return REGULATOR
		"weir_sail": return SAIL
		"alder": return ALDER
		"watercolor": return FLOOR
		_: return REEDS


func _surface(kind: int) -> ShaderMaterial:
	var paint := _material(PIGMENT)
	paint.set_shader_parameter("limestone", FLOOR)
	paint.set_shader_parameter("surface_kind", kind)
	return paint


func _court_inlay() -> void:
	# Flood datum inlays decorate the old apron and the south access.
	var copper := Color("#c1804e")
	var shadow := Color("#45666b")
	for side: float in [-1.0, 1.0]:
		for stone: int in 7:
			var at := Vector2(-1.2 + side * (4.6 - float(stone) * 0.24), 2.96 + float(stone % 2) * 0.06)
			_stroke(at, at + Vector2(side * 0.13, -0.14), 0.032, shadow)
			_stroke(at + Vector2(0.025, -0.017), at + Vector2(side * 0.13, -0.18), 0.014, copper)
	for at: Vector2 in [Vector2(-4.12, -2.1), Vector2(2.04, -2.1), Vector2(-1.04, -4.4)]:
		for angle: float in [0.0, TAU / 3.0, TAU * 2.0 / 3.0]:
			var ray := Vector2.from_angle(angle)
			var edge := ray.orthogonal() * 0.085
			_stroke(at + ray * 0.21 + edge, at + ray * 0.40, 0.021, shadow)
			_stroke(at + ray * 0.40, at + ray * 0.21 - edge, 0.021, copper)
