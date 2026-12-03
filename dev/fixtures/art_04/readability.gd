extends Node2D
## Preview-only telegraphs and reused silhouettes. They have no simulation or damage.

enum Mode { OFF, NORMAL, CROWDED }

const VESSEL: VisualAsset = preload("res://dev/fixtures/art_01/runtime/perfect_vessel.tres")
const NORMAL_COUNT := 6
const CROWDED_COUNT := 28
const TELL := Color("#983e27")
const HAZARD := Color("#604671")
const PLAYER_CUE := Color("#41726e")

var mode := Mode.OFF
var _samples: Array[AnimatedSprite2D] = []
var _positions: Array[Vector2] = []
var _tells := Node2D.new()
var _visible := Rect2()
var _phase := 0.0


func _ready() -> void:
	y_sort_enabled = true
	for index: int in CROWDED_COUNT:
		var sample := AnimatedSprite2D.new()
		VESSEL.bind_view(sample)
		sample.animation = [&"walk_front", &"walk_profile", &"walk_rear"][index % 3]
		sample.scale *= [0.78, 0.93, 1.10][index % 3]
		if index % 2 == 0:
			sample.scale.x *= -1.0
		sample.modulate = Color(0.54, 0.50, 0.62)
		var band := int(float(index) / 7.0)
		var angle := TAU * float(index % 7) / 7.0 + 0.57 * float(band)
		var radius := 51.0 + 24.0 * float(band)
		_positions.append(Vector2(cos(angle), sin(angle) * 0.68) * radius + Vector2(89, -28))
		sample.hide()
		add_child(sample)
		_samples.append(sample)
	_tells.z_index = 8
	_tells.draw.connect(_draw_tells)
	add_child(_tells)


func advance(view_area: Rect2, delta: float) -> void:
	_visible = Rect2(view_area.position - position, view_area.size).grow(30)
	_phase = fmod(_phase + delta, 20.0)
	var count := active_count()
	for index: int in _samples.size():
		var sample := _samples[index]
		sample.visible = index < count and _visible.has_point(_positions[index])
		if not sample.visible:
			continue
		var angle := _phase * (1.1 + 0.13 * float(index % 4)) + float(index) * 0.8
		sample.position = _positions[index] + Vector2(cos(angle) * 5.0, sin(angle) * 3.0)
		sample.frame = int(_phase * 9.0 + float(index)) % VESSEL.frames.get_frame_count(sample.animation)
	_tells.visible = mode != Mode.OFF and _visible.intersects(Rect2(-60, -145, 270, 300))
	_tells.queue_redraw()


func active_count() -> int:
	match mode:
		Mode.NORMAL: return NORMAL_COUNT
		Mode.CROWDED: return CROWDED_COUNT
		_: return 0


func _draw_tells() -> void:
	_attack_ring(Vector2(68, -19), 37.0)
	_hazard(Vector2(122, 45))
	_tells.draw_set_transform(Vector2(30, 28), 0.0, Vector2(1.0, 0.70710678))
	_tells.draw_arc(Vector2.ZERO, 20.0, 2.2, 3.23, 32, PLAYER_CUE, 2.0, true)
	if mode == Mode.CROWDED:
		_attack_ring(Vector2(153, -36), 33.0)
		_attack_ring(Vector2(14, -53), 29.0)
		_hazard(Vector2(145, -83))


func _attack_ring(center: Vector2, radius: float) -> void:
	_tells.draw_set_transform(center, 0.0, Vector2(1.0, 0.70710678))
	var tint := Color(TELL, 0.10 + 0.05 * (0.5 + 0.5 * sin(_phase * 4.0)))
	_tells.draw_circle(Vector2.ZERO, radius, tint, true, -1.0, true)
	_tells.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color("#f8e0a8"), 5.0, true)
	_tells.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, TELL, 2.9, true)
	for axis: int in 4:
		var heading := Vector2.RIGHT.rotated(float(axis) * PI * 0.5)
		var tip := heading * (radius - 9.0)
		var flank := heading.orthogonal() * 4.0
		_tells.draw_polyline(PackedVector2Array([tip + heading * 6.0 + flank, tip,
			tip + heading * 6.0 - flank]), TELL, 1.7, true)


func _hazard(center: Vector2) -> void:
	_tells.draw_set_transform(center, -0.22, Vector2(1.0, 0.52))
	for index: int in 10:
		var start := TAU * float(index) / 10.0
		_tells.draw_arc(Vector2.ZERO, 31.0, start, start + 0.32, 6, HAZARD, 2.0, true)
	_tells.draw_polyline(PackedVector2Array([Vector2(-16, 5), Vector2(-6, -5),
		Vector2(-1, 5), Vector2(6, -5), Vector2(16, 4)]), HAZARD, 1.8, true)
