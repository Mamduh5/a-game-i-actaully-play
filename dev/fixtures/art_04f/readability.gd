extends Node3D
## Disposable presentation rehearsal. The source is a local loop of recipient warning rows.

const INK := preload("tell.gdshader")
const LOGICAL_METRE := 26.5
const PERIOD := 438
const REALM := &"art04f_rehearsal"

var rows: Array[RecipientView.Warning] = []
var layers: Array[MeshInstance3D] = []
var active: PackedStringArray
var playhead := -1
var _on := false
var _start := 0.0


func install(height: Callable) -> void:
	_add(&"western-lane", Vector2(-5.12, 5.22), Vector2(4.80, 8.97), 1.08, 9, 89, Color("#e18556"), height)
	_add(&"northern-lane", Vector2(3.28, 0.30), Vector2(-3.02, 9.57), 0.89, 46, 133, Color("#cf734e"), height)
	_add(&"center-ring", Vector2(-0.25, 6.27), Vector2(-0.25, 6.27), 2.1, 111, 204, Color("#df9257"), height)
	_add(&"eastern-lane", Vector2(5.3, 7.72), Vector2(-4.16, 3.83), 1.05, 211, 298, Color("#dc7249"), height)
	_add(&"upper-ring", Vector2(0.47, 2.31), Vector2(0.47, 2.31), 1.73, 271, 359, Color("#e18e54"), height)


func present(seconds: float, phase: float) -> void:
	if not visible:
		_on = false
		active.clear()
		playhead = -1
		return
	if not _on:
		_on = true
		_start = seconds
	playhead = posmod(floori((seconds - _start) * 60.0), PERIOD)
	active.clear()
	for i: int in rows.size():
		var row := rows[i]
		var display := layers[i]
		display.visible = playhead >= row.activation and playhead <= row.impact + 18
		if display.visible:
			active.append(String(row.id))
			var paint := display.material_override as ShaderMaterial
			var progress := float(playhead - row.activation) / float(row.impact - row.activation)
			paint.set_shader_parameter("pulse", progress)
			paint.set_shader_parameter("night", phase * 0.5)


func _add(id: StringName, start: Vector2, finish: Vector2, radius: float, onset: int, end: int, pigment: Color,
		height: Callable) -> void:
	var row := RecipientView.Warning.new()
	row.id = id
	row.realm = REALM
	row.origin = RealmSweep.Point.new(start.x * LOGICAL_METRE, start.y * LOGICAL_METRE)
	row.end = RealmSweep.Point.new(finish.x * LOGICAL_METRE, finish.y * LOGICAL_METRE)
	row.radius = radius * LOGICAL_METRE
	row.activation = onset
	row.impact = end
	rows.append(row)
	var from := Vector2(row.origin.x, row.origin.y) / LOGICAL_METRE
	var to := Vector2(row.end.x, row.end.y) / LOGICAL_METRE
	var range_m := from.distance_to(to)
	var radius_m := row.radius / LOGICAL_METRE
	var across := (to - from).normalized().orthogonal() if range_m > 0.0 else Vector2.RIGHT
	var along := (to - from).normalized() if range_m > 0.0 else Vector2.DOWN
	var pad := radius_m + 0.12
	var width := 2.0 * pad
	var length_m := range_m + 2.0 * pad
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := maxi(11, ceili(width * 8.0) + 1)
	var lines := maxi(11, ceili(length_m * 8.0) + 1)
	for z: int in lines:
		for x: int in columns:
			var uv := Vector2(float(x) / float(columns - 1), float(z) / float(lines - 1))
			var p := from + across * (uv.x * width - pad) + along * (uv.y * length_m - pad)
			var bed: float = height.call(p)
			tool.set_normal(Vector3.UP)
			tool.set_uv(uv)
			tool.add_vertex(Vector3(p.x, bed + 0.046, p.y))
	for z: int in range(lines - 1):
		for x: int in range(columns - 1):
			var a := z * columns + x
			for i: int in [a, a + 1, a + columns, a + 1, a + columns + 1, a + columns]:
				tool.add_index(i)
	var material := ShaderMaterial.new()
	material.shader = INK
	material.render_priority = 5
	material.set_shader_parameter("width_m", width)
	material.set_shader_parameter("length_m", length_m)
	material.set_shader_parameter("radius_m", radius_m)
	material.set_shader_parameter("stroke", pigment)
	var layer := MeshInstance3D.new()
	layer.name = id
	layer.mesh = tool.commit()
	layer.material_override = material
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.hide()
	add_child(layer)
	layers.append(layer)
