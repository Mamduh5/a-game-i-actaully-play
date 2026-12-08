extends "site_base.gd"
## Refine the visual site on the original metre plane. Every major solid has a ground anchor.

const PAINT := preload("floodplain.gdshader")
const WATER_PAINT := preload("water.gdshader")
const METAL := preload("metal.gdshader")
const SILL := -5.68
const GATE_WIDTH := 1.42
const WEIR_P := Vector2(-3.50, -6.45)
const WEIR_CROWN := 0.57
const IRON := Color(0.25, 0.272, 0.256)
const BRONZE := Color(0.57, 0.405, 0.268)

const ABUTMENTS := [Vector2(-7.03, WEIR_P.y), Vector2(0.03, WEIR_P.y)]
const FOUNDATION_OFFSET := Vector2(0.0, 0.06)
const FOUNDATION_SIZE := Vector2(3.66, 1.83)
const FOUNDATION_CLIP := 0.23

var polished := true
var daylight_diagnostic := 0
var _animated_paint: Array[ShaderMaterial] = []


func _material(shader: Shader) -> ShaderMaterial:
	var mat := super._material(shader)
	if shader != preload("shadow.gdshader"):
		mat.set_shader_parameter("day_treatment", daylight_diagnostic if polished else 0)
	if shader == preload("card.gdshader") or shader == WATER_PAINT:
		_animated_paint.append(mat)
	return mat


func _build_site() -> void:
	_water()
	_crossings()
	_scenery()
	_pencil_marks()


func unregister_dynamic_material(mat: ShaderMaterial) -> void:
	_animated_paint.erase(mat)
	_materials.erase(mat)


func _surface(kind: int) -> ShaderMaterial:
	var mat := _material(PAINT)
	for layer: String in ["loam", "turf", "slate_face", "ashlar"]:
		mat.set_shader_parameter(layer, _texture(layer))
	mat.set_shader_parameter("surface_kind", kind)
	return mat


func _stone_material(stonework: bool) -> ShaderMaterial:
	return _surface(1 if stonework else 0)


static func water_level(z: float) -> float:
	return lerpf(-0.196, WATER_Y, smoothstep(SILL - 0.25, SILL + 0.31, z))


func _water() -> void:
	var mat := _material(WATER_PAINT)
	mat.set_shader_parameter("wash_texture", _texture("watercolor"))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for row: int in range(356):
		var z := -45.0 + float(row) * 0.22
		for side: int in [0, 1]:
			var span := channel_width(z) + 0.41
			surface.set_uv(Vector2(float(side), z * 0.06))
			surface.add_vertex(Vector3(river(z) + (float(side) * 2.0 - 1.0) * span, water_level(z), z))
	var flow := _mesh(surface.commit(), mat)
	flow.name = "Channel and water-level transition"
	_structural.append(flow)


func _crossings() -> void:
	var stones := _start_mesh()
	var metal := _start_mesh()
	_crossing_decks(stones)
	_sluice(stones, metal)
	_apron(stones)
	_foundations(stones, metal)
	_structural_mesh(stones, _surface(1), "Bridge, ford, sluice and instrument foundations")
	_structural_mesh(metal, _material(METAL), "Sluice gear and instrument fittings")


func _crossing_decks(stones: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40415
	for crossing: Vector2 in [Vector2(BRIDGE_Z, BRIDGE_HALF), Vector2(FORD_Z, FORD_HALF)]:
		var z := crossing.x
		var bridge := z == BRIDGE_Z
		var center := river(z)
		var span := 3.96 if bridge else 3.72
		var columns := 9 if bridge else 7
		var pitch := span * 2.0 / columns
		var joints := PackedFloat32Array()
		for i: int in columns:
			joints.append(rng.randf_range(-0.17, 0.17))
		for row: int in 2:
			for i: int in columns:
				var first := center - span + float(i) * pitch
				var stagger := 0.095 * float(row) * sin(float(i) * 0.7)
				var a := first + 0.016 + stagger
				var b := first + pitch - 0.016 + stagger
				var joint := joints[i]
				var near := z - crossing.y + rng.randf_range(0.015, 0.125)
				var far := z + crossing.y - rng.randf_range(0.015, 0.12)
				var bottom := near if row == 0 else z + joint + 0.022
				var top := z + joint - 0.022 if row == 0 else far
				var points := _clipped_rectangle(Vector2(a, bottom), Vector2(b, top), 0.10)
				var surface := PackedVector3Array()
				for p: Vector2 in points:
					surface.append(Vector3(p.x, deck(p, z) + 0.044, p.y))
				var tone := _stone_tone(rng)
				if polished and bridge:
					_dressed_section(stones, surface, 0.32, tone, i + row)
				else:
					_cut_prism(stones, surface, 0.32 if bridge else 0.18, tone)
		if bridge:
			if polished:
				for side: float in [-1.0, 1.0]:
					var toe := Vector2(center + side * (span - 0.05), z)
					_contact_mark(toe + Vector2(side * 0.22, 0.04), Vector2(0.83, 1.29), 0.46)
					_contact_mark(toe + Vector2(side * 0.41, -0.73), Vector2(0.79, 0.43), 0.30)
			for side: float in [-1.0, 1.0]:
				for x: float in [-2.52, 1.95]:
					var pos := Vector2(center + x, z + side * 1.13)
					_dressed(stones, pos, Vector2(0.74, 0.30), deck(pos, z) + 0.22, 0.44, 0.09, Color(0.64, 0.36, 0.0))
			# The deck spans two dam-side abutments. The central throat remains visibly open.
			for side: float in [-1.0, 1.0]:
				for course: int in 3:
					var pos := Vector2(center + side * (1.93 + 0.065 * float(course)), z - 0.08)
					_dressed(stones, pos, Vector2(0.81 - 0.07 * float(course), 2.14),
							-0.36 + 0.217 * float(course), 0.26, 0.10, _stone_tone(rng))


func _sluice(stones: SurfaceTool, metal: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 24041
	for side: float in [-1.0, 1.0]:
		for span: Vector2 in [Vector2(-8.96, -5.68), Vector2(-2.58, 0.68)]:
			var upper := span.x < SILL
			for course: int in 2:
				for index: int in 5:
					var back := lerpf(span.x, span.y, float(index) / 5.0) + 0.016
					var front := lerpf(span.x, span.y, float(index + 1) / 5.0) - 0.016
					var cap_height := 0.36 if upper else 0.12
					cap_height -= (1.0 - float(index) / 4.0 if upper else float(index) / 4.0) * 0.28
					_wing_course(stones, back, front, side, cap_height - float(1 - course) * 0.22,
							0.52 - float(course) * 0.081, _stone_tone(rng))
			for i: int in 4:
				var z := lerpf(span.x, span.y, (float(i) + 0.5) / 4.0)
				var foot := _wing_point(z, side, 0.34)
				_contact_mark(foot, Vector2(0.49, 0.69), 0.48)

	var mid := river(SILL)
	for x: float in [-GATE_WIDTH, GATE_WIDTH]:
		var p := Vector2(mid + x, SILL - 0.04)
		for course: int in 5:
			var width := 0.86 - 0.061 * float(course)
			_dressed(stones, p, Vector2(width, 0.94 - 0.038 * float(course)),
						-0.12 + 0.281 * float(course), 0.30, 0.09, _stone_tone(rng))
		_dressed(stones, p, Vector2(0.78, 0.86), 1.17, 0.16, 0.09, Color(0.72, 0.38, 0.0))
		_dressed(metal, p, Vector2(0.30, 0.38), 1.50, 0.35, 0.025, IRON)
		_dressed(metal, p + Vector2(-signf(x) * 0.35, 0.02), Vector2(0.13, 0.18), 1.32, 1.41, 0.02, BRONZE)
	_dressed(stones, Vector2(mid, SILL - 0.05), Vector2(GATE_WIDTH * 2.3, 0.46), -0.185, 0.26, 0.09,
			Color(0.49, 0.51, 0.0))
	_dressed(metal, Vector2(mid, SILL - 0.10), Vector2(GATE_WIDTH * 2.38, 0.15), 1.41, 0.16, 0.033, IRON)
	# Open rack bars stop well above the lip. Foam shows where water passes beneath them.
	for index: int in 6:
		var p := Vector2(mid - 0.92 + float(index) * 0.37, SILL + 0.039)
		_dressed(metal, p, Vector2(0.085, 0.13), 1.31, 1.13, 0.012, BRONZE if index % 3 == 0 else IRON)
	_dressed(metal, Vector2(mid, SILL + 0.065), Vector2(2.1, 0.093), 0.65, 0.09, 0.013, IRON)
	_rimmed_winch(metal, Vector3(mid - GATE_WIDTH, 1.72, SILL + 0.07), 0.39)


static func _wing_point(z: float, sign_at: float, offset: float) -> Vector2:
	return Vector2(river(z) + sign_at * (channel_width(z) + offset), z)


func _wing_course(stones: SurfaceTool, back: float, front: float, side: float,
		cap: float, span: float, color: Color) -> void:
	var outline := PackedVector3Array()
	for local: Vector2 in _clipped_rectangle(Vector2(-span * 0.5, back), Vector2(span * 0.5, front), 0.047):
		var at := _wing_point(local.y, side, local.x + 0.06)
		outline.append(Vector3(at.x, cap + local.x * 0.13, at.y))
	if side < 0.0:
		outline.reverse()
	_cut_prism(stones, outline, 0.31, color)


func _rimmed_winch(metal: SurfaceTool, center: Vector3, radius: float) -> void:
	const TEETH := 14
	for i: int in TEETH:
		var a := float(i) * TAU / TEETH
		var b := float(i + 1) * TAU / TEETH
		var margin := 0.013 if i % 2 == 0 else 0.0
		var outer_a := Vector3(cos(a), sin(a), 0.0) * (radius + margin)
		var outer_b := Vector3(cos(b), sin(b), 0.0) * (radius + margin)
		var inner_a := Vector3(cos(a), sin(a), 0.0) * (radius * 0.76)
		var inner_b := Vector3(cos(b), sin(b), 0.0) * (radius * 0.76)
		_metal_quad(metal, center + inner_a, center + outer_a, center + outer_b, center + inner_b, BRONZE)
	for i: int in 4:
		var dir := Vector3(cos(float(i) * PI * 0.5 + 0.42), sin(float(i) * PI * 0.5 + 0.42), 0.0)
		var edge := Vector3(-dir.y, dir.x, 0.0) * 0.036
		var tip := center + dir * radius * 0.83
		_metal_quad(metal, center - edge, center + edge, tip + edge, tip - edge, IRON)
	_dressed(metal, Vector2(center.x, center.z), Vector2(0.13, 0.19), center.y + 0.08, 0.17, 0.021, BRONZE)


func _metal_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_color_face(tool, a, b, c, color)
	_color_face(tool, a, c, d, color)


func _foundations(stones: SurfaceTool, metal: SurfaceTool) -> void:
	for p: Vector2 in ABUTMENTS:
		var plinth := foundation_outline(p)
		if polished:
			# Retain the original outer footprint and crown. Set back the upper
			# bedding course and break the exposed lower faces into two stones.
			_dressed_section(stones, _level(plinth, WEIR_CROWN - 0.17), 0.73, Color(0.55, 0.31, 0.0), 0)
			var crown := _clipped_rectangle(p - Vector2(1.71, 0.80), p + Vector2(1.71, 0.80), 0.19)
			_dressed_section(stones, _level(crown, WEIR_CROWN), 0.21, Color(0.72, 0.39, 0.0), 1)
		else:
			_cut_prism(stones, _level(plinth, WEIR_CROWN - 0.17), 0.73, Color(0.45, 0.27, 0.0))
			_dressed(stones, p, Vector2(3.42, 1.60), WEIR_CROWN, 0.21, 0.19, Color(0.69, 0.44, 0.0))
		for offset: float in [-1.27, 1.18]:
			var strap := p + Vector2(offset, 0.76)
			_dressed(metal, strap, Vector2(0.14, 0.19), WEIR_CROWN + 0.045, 0.37, 0.024, IRON)
		_ground_contact(p, 1.40, 2.95)


static func foundation_outline(at: Vector2) -> PackedVector2Array:
	var center := at + FOUNDATION_OFFSET
	return _clipped_rectangle(center - FOUNDATION_SIZE * 0.5, center + FOUNDATION_SIZE * 0.5, FOUNDATION_CLIP)


static func _level(outline: PackedVector2Array, top: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for p: Vector2 in outline:
		points.append(Vector3(p.x, top, p.y))
	return points


func _dressed_section(tool: SurfaceTool, outline: PackedVector3Array, depth: float,
		tint: Color, stroke_seed: int) -> void:
	_cut_prism(tool, outline, depth, tint)
	for edge: int in [0, 2, 4, 6]:
		var a := outline[edge]
		var b := outline[edge + 1]
		var outward := Vector3(b.z - a.z, 0.0, a.x - b.x).normalized() * 0.008
		var side := Vector3.DOWN * minf(depth * 0.25, 0.088)
		var left := a.lerp(b, 0.07) + side + outward
		var right := a.lerp(b, 0.93) + side + outward
		var middle := a.lerp(b, 0.39 + 0.08 * float(stroke_seed % 3)) + side + outward
		var seam := middle + Vector3.DOWN * depth * 0.55
		var ink := Color(0.18, 0.25, 0.0)
		_ink_ribbon(tool, left, middle + Vector3.DOWN * 0.009, 0.017, ink)
		_ink_ribbon(tool, middle, right, 0.012, ink)
		if depth > 0.25:
			_ink_ribbon(tool, middle, seam, 0.016, ink, (b - a).normalized())
			var stain := a.lerp(b, 0.13) + side + outward + Vector3.DOWN * depth * 0.43
			_ink_ribbon(tool, stain, stain.lerp(seam, 0.55), 0.023, Color(0.31, 0.60, 0.0))


func _ink_ribbon(tool: SurfaceTool, a: Vector3, b: Vector3, width: float, tint: Color,
		thickness_axis: Vector3 = Vector3.DOWN) -> void:
	var feather := thickness_axis * width
	_color_face(tool, a, b, b + feather * 0.35, tint)
	_color_face(tool, a, b + feather * 0.35, a + feather, tint)


func _fractured_slate(tool: SurfaceTool, at: Vector2) -> void:
	# Crown falls away at the left. Two short, offset sheets emerge at the
	# downhill toe, with a cut face between the larger planes.
	var ground := bed(at)
	var layers: Array[PackedVector3Array] = [
		PackedVector3Array([Vector3(-1.92, 0.22, -0.38), Vector3(-0.98, 0.40, -0.90),
			Vector3(1.51, 0.58, -0.52), Vector3(1.94, 0.43, 0.02), Vector3(1.08, 0.26, 1.21),
			Vector3(0.14, 0.30, 1.30), Vector3(-0.72, 0.23, 0.94), Vector3(-1.70, 0.13, 0.71)]),
		PackedVector3Array([Vector3(-1.63, 0.72, -0.83), Vector3(-0.97, 0.94, -1.14),
			Vector3(0.82, 1.34, -0.75), Vector3(1.39, 1.20, -0.27), Vector3(1.14, 0.91, 0.41),
			Vector3(0.39, 0.98, 0.84), Vector3(0.03, 0.87, 0.65), Vector3(-1.14, 0.65, 0.69)]),
		PackedVector3Array([Vector3(-1.61, 1.34, -0.97), Vector3(-0.64, 1.94, -1.09),
			Vector3(0.28, 2.17, -0.88), Vector3(0.95, 1.94, -0.48), Vector3(0.64, 1.62, 0.16),
			Vector3(0.10, 1.51, 0.42), Vector3(-0.18, 1.30, 0.30), Vector3(-1.16, 1.14, 0.46)]),
	]
	for layer: int in layers.size():
		var outline := layers[layer]
		for i: int in outline.size():
			outline[i] += Vector3(at.x, ground, at.y)
		_slate_ledge(tool, outline, [0.47, 0.72, 1.14][layer],
			Color(0.69 + layer * 0.095, 0.27 + (2 - layer) * 0.16, 0.50))
		for i: int in [4, 5, 6]:
			var first := outline[i] + Vector3(0.0, 0.005, 0.015)
			var last := outline[i + 1] + Vector3(0.0, 0.005, 0.015)
			_ink_ribbon(tool, first.lerp(last, 0.07), first.lerp(last, 0.72), 0.025, Color(0.12, 0.19, 0.50))
	_contact_mark(at + Vector2(0.33, 0.76), Vector2(2.12, 1.21), 0.72)
	_contact_mark(at + Vector2(-1.04, 0.85), Vector2(1.14, 0.57), 0.44)


func _apron(stones: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41041
	for row: int in 4:
		for column: int in 15:
			var x := -9.18 + float(column) * 0.77 + float(row % 2) * 0.29
			var z := -5.65 + float(row) * 0.47 + 0.035 * sin(x)
			if rng.randf() > 0.82 - float(row) * 0.16:
				continue
			var p := Vector2(x, z)
			var w := rng.randf_range(0.54, 0.74)
			var d := rng.randf_range(0.30, 0.44)
			_embedded(stones, p, Vector2(w, d), _stone_tone(rng))
	for i: int in 17:
		var p := Vector2(3.35 + float(i % 6) * 0.63, -4.86 + floorf(float(i) / 6.0) * 0.60)
		if rng.randf() > 0.28:
			_embedded(stones, p, Vector2(0.62, 0.57), _stone_tone(rng))
	for i: int in 15:
		var p := Vector2(7.51 + float(i % 5) * 0.66, 7.91 + floorf(float(i) / 5.0) * 0.58)
		if rng.randf() > 0.22:
			_embedded(stones, p, Vector2(0.65, 0.52), _stone_tone(rng))
	for p: Vector2 in [Vector2(-8.6, -2.5), Vector2(7.0, -4.7), Vector2(15.2, -3.8), Vector2(-4.6, 7.0)]:
		_embedded(stones, p, Vector2(0.76, 0.76), Color(0.64, 0.42, 0.0))


func _embedded(stones: SurfaceTool, at: Vector2, size: Vector2, color: Color) -> void:
	var points := _clipped_rectangle(at - size * 0.5, at + size * 0.5, size.y * 0.20)
	var top := PackedVector3Array()
	for p: Vector2 in points:
		top.append(world(p, 0.032))
	_cut_prism(stones, top, 0.18, color)


func _scenery() -> void:
	var mount_height := WEIR_CROWN - height(WEIR_P) + 0.009
	card("weir_frame", WEIR_P, 10.95, Vector2(0.50, 0.961), 0.0, true, mount_height, Color(0.89, 0.91, 0.877))
	card("weir_sail", WEIR_P, 10.95, Vector2(0.50, 0.961), 0.09, true, mount_height + 0.012, Color(0.92, 0.97, 0.87))
	var material := _surface(2)
	var rock := _start_mesh()
	for spec: Vector4 in [
		Vector4(-16.0, -6.85, 4.2, 2.75), Vector4(-14.9, -7.72, 3.16, 1.90),
		Vector4(-13.09, -8.94, 3.8, 2.16), Vector4(-10.97, -9.78, 2.13, 1.37),
		Vector4(-17.87, -5.86, 2.92, 1.58), Vector4(-17.6, 4.28, 3.24, 1.57),
		Vector4(-15.86, 5.85, 2.16, 1.05), Vector4(-12.25, 7.82, 2.74, 1.15),
		Vector4(16.55, -10.45, 4.65, 2.79), Vector4(18.76, -8.9, 4.35, 2.24),
		Vector4(21.60, -6.37, 3.45, 1.92), Vector4(16.5, -1.19, 1.55, 0.67),
		Vector4(19.23, 7.56, 2.23, 0.83), Vector4(-16.4, 13.38, 3.54, 1.55),
	]:
		var p := Vector2(spec.x, spec.y)
		if polished and spec.x == -16.0:
			_fractured_slate(rock, p)
		else:
			_outcrop(rock, p, Vector2(spec.z, spec.z * 0.54), spec.w, true)
	for spec: Vector4 in [
		Vector4(-21.7, -20.74, 7.3, 4.2), Vector4(-14.8, -18.55, 6.2, 3.05),
		Vector4(-9.3, -19.4, 5.1, 2.13), Vector4(2.83, -20.4, 4.84, 2.18),
		Vector4(13.9, -23.1, 7.87, 3.36), Vector4(24.1, -21.61, 8.72, 4.39),
		Vector4(24.40, 5.42, 6.31, 3.08), Vector4(-22.1, 6.2, 7.18, 2.42),
		Vector4(-14.7, 19.8, 8.0, 2.85), Vector4(17.8, 18.76, 8.75, 2.67),
	]:
		_outcrop(rock, Vector2(spec.x, spec.y), Vector2(spec.z, spec.z * 0.53), spec.w, false)
	_riprap(rock)
	_structural_mesh(rock, material, "Laminated slate ledges and riprap")
	_basin_and_posts()
	_plant_clusters()


static func basin_outline(at: Vector2) -> PackedVector2Array:
	var rim := PackedVector2Array()
	for index: int in 10:
		rim.append(basin_rim_point(at, float(index) * TAU / 10.0))
	return rim


static func basin_rim_point(at: Vector2, angle: float) -> Vector2:
	return at + Vector2.from_angle(angle) * Vector2(1.19, 0.79)


func _basin_and_posts() -> void:
	var rim := _start_mesh()
	var staff := _start_mesh()
	for p: Vector2 in [Vector2(-6.85, 0.4), Vector2(17.25, 3.0)]:
		var base := height(p)
		var bottom := p + Vector2(0.06, -0.16)
		_dressed(rim, bottom, Vector2(1.68, 1.29), base + 0.072, 0.31, 0.20, Color(0.44, 0.5, 0.0))
		for segment: int in 10:
			var from := float(segment) * TAU / 10.0
			var to := float(segment + 1) * TAU / 10.0 - 0.055
			var lip := base + (0.30 if segment > 4 else 0.22) + 0.03 * sin(float(segment) * 9.5)
			var points := PackedVector3Array()
			for cut_at: Vector2 in [Vector2(from, 1.0), Vector2(to, 1.0), Vector2(to, 0.78), Vector2(from, 0.78)]:
				var on_ring := p.lerp(basin_rim_point(p, cut_at.x), cut_at.y)
				points.append(Vector3(on_ring.x, lip, on_ring.y))
			_cut_prism(rim, points, 0.49, Color(0.59 + 0.10 * sin(float(segment)), 0.49, 0.0))
		_ground_contact(p, 0.86, 1.87)
		for side: float in [-1.0, 1.0]:
			_plant("ivy", p + Vector2(side * 1.06, 0.23), 0.56, 0.012)
		_staff(staff, p + Vector2(0.07, -0.56), base, 0.88)
	_structural_mesh(rim, _surface(1), "Cut stone inspection basins")
	# Staff gauges are keyed to the same bronze and slate as the regulator.
	for p: Vector2 in [Vector2(6.65, -5.82), Vector2(14.65, -2.13), Vector2(-7.55, 6.70)]:
		_staff(staff, p, height(p), 1.27)
		_ground_contact(p, 0.16, 0.32)
	_structural_mesh(staff, _material(METAL), "Staff gauges")


func _staff(staff: SurfaceTool, p: Vector2, base: float, rise: float) -> void:
	_dressed(staff, p, Vector2(0.17, 0.20), base + rise, rise + 0.11, 0.026, IRON)
	for i: int in 5:
		_dressed(staff, p + Vector2(0.073, 0.099), Vector2(0.085, 0.039),
				base + rise * (0.26 + float(i) * 0.124), 0.032, 0.005, BRONZE)


func _plant_clusters() -> void:
	for p: Vector2 in [Vector2(-9.95, 4.17), Vector2(-12.3, 6.11), Vector2(-12.87, -10.82),
			Vector2(-18.2, -8.52), Vector2(20.24, 4.26), Vector2(19.12, 11.71),
			Vector2(18.36, 12.69), Vector2(19.81, -11.23), Vector2(2.91, -11.5),
			Vector2(1.58, -16.7), Vector2(15.8, -16.2)]:
		_plant("alder", p, 2.16 + 1.19 * absf(sin(p.x * 0.9)), 0.049, true)
		_ground_contact(p, 0.31, 1.25)
		_plant("fern", p + Vector2(-0.53, 0.33), 0.96, 0.035)
		_plant("ivy", p + Vector2(0.49, 0.77), 0.70, 0.031)
		_plant("fern", p + Vector2(0.68, 0.17), 0.69, 0.028, false, true)

	var rng := RandomNumberGenerator.new()
	rng.seed = 421418
	for reach: Vector2 in [Vector2(-14.1, 0.8), Vector2(-11.24, 1.0), Vector2(-1.2, 0.85),
			Vector2(1.4, 0.90), Vector2(3.54, 1.35), Vector2(6.12, 0.58),
			Vector2(11.64, 1.52), Vector2(14.85, 1.12)]:
		for side: float in [-1.0, 1.0]:
			for i: int in 4:
				var z := reach.x + rng.randf_range(-reach.y, reach.y)
				var x := river(z) + side * (channel_width(z) + rng.randf_range(0.36, 1.04))
				var p := Vector2(x, z)
				_plant("rush" if i == 1 else "sedge", p, rng.randf_range(0.54, 1.16), 0.069,
						false, i == 0)
	for center: Vector2 in [Vector2(-12.2, 6.45), Vector2(-11.76, -4.80), Vector2(-8.21, -7.43),
			Vector2(3.48, -7.52), Vector2(16.04, -1.09), Vector2(18.48, 5.43),
			Vector2(5.30, 6.78), Vector2(-7.63, 9.59)]:
		for index: int in 7:
			var p := center + Vector2(rng.randfn(0.0, 0.90), rng.randfn(0.0, 0.48))
			_plant("ivy" if index % 3 == 0 else "tussock", p, rng.randf_range(0.41, 1.02),
					0.039, false, index % 2 == 0)


func _plant(label: String, point_at: Vector2, width: float, sway: float,
		cover: bool = false, detail: bool = false) -> void:
	var shore := absf(point_at.x - river(point_at.y)) - channel_width(point_at.y)
	if shore < 0.13 and bed(point_at) <= water_level(point_at.y):
		return
	var root_x := 0.405 if label == "alder" else 0.50
	var plant := card(label, point_at, width, Vector2(root_x, 0.983), sway, cover, -0.047,
			Color(0.79, 0.85, 0.76), _reduced_detail if detail else self)
	(plant.material_override as ShaderMaterial).set_shader_parameter("rooted", true)
	if width > 0.85 and not detail:
		_contact_mark(point_at, Vector2(width * 0.34, width * 0.22), 0.36)


func _outcrop(tool: SurfaceTool, p: Vector2, size: Vector2, rise: float, near_walk: bool) -> void:
	# Courses share a dip and can be buried independently. Broad ledges are backed by full geometry.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(p)
	var ground := bed(p)
	var axis := -0.41 + rng.randf_range(-0.18, 0.15)
	var strata := [0.22, 0.48, 0.87]
	for course: int in strata.size():
		var fraction: float = strata[course]
		var top := ground + rise * fraction
		var center := p + Vector2(-0.28, -0.26) * (rise * fraction)
		center += Vector2(rng.randf_range(-0.24, 0.20), rng.randf_range(-0.23, 0.28)) * size.x * fraction
		var scale_at := 1.08 - fraction * 0.52
		var outline := PackedVector3Array()
		for index: int in 8:
			var angle := float(index) * TAU / 8.0 + rng.randf_range(-0.15, 0.15)
			var jag := Vector2.from_angle(angle) * size * (0.56 * scale_at)
			var local := (jag * rng.randf_range(0.76, 1.20)).rotated(axis)
			var pos := center + local
			var dia := local.y * 0.25 - local.x * 0.15
			outline.append(Vector3(pos.x, top + dia + rng.randf_range(-0.18, 0.15), pos.y))
		_slate_ledge(tool, outline, maxf(0.55, rise * 0.63), _stone_tone(rng))
		if rise > 1.0 and course == 1:
			var wedge := PackedVector3Array()
			for i: int in [0, 1, 2, 3]:
				wedge.append(outline[i] + Vector3(-0.15, 0.14, 0.26))
			wedge.append(outline[4].lerp(outline[7], 0.38) + Vector3(0.18, 0.09, 0.24))
			_slate_ledge(tool, wedge, maxf(0.28, rise * 0.25), Color(0.68, 0.38, 0.0))
	var toe := p + Vector2(0.28, 0.10)
	_contact_mark(toe, Vector2(size.x * 0.62, size.y * 0.57), 0.58 if near_walk else 0.42)


func _slate_ledge(tool: SurfaceTool, outline: PackedVector3Array, thickness: float, color: Color) -> void:
	var center := Vector3.ZERO
	for p: Vector3 in outline:
		center += p
	center /= float(outline.size())
	for index: int in outline.size():
		var a := outline[index]
		var b := outline[(index + 1) % outline.size()]
		var out_a := (a - center) * 0.22 + Vector3(0.29, -thickness, 0.22)
		var out_b := (b - center) * 0.22 + Vector3(0.29, -thickness, 0.22)
		var bevel_a := a + out_a * 0.17
		var bevel_b := b + out_b * 0.17
		var shade := Color(color.r + sin(float(index) * 2.21) * 0.13, color.g, color.b)
		_color_face(tool, center, a, b, shade)
		_color_face(tool, b, a, bevel_a, color)
		_color_face(tool, b, bevel_a, bevel_b, color)
		_color_face(tool, bevel_b, bevel_a, a + out_a, Color(color.r * 0.63, color.g, color.b))
		_color_face(tool, bevel_b, a + out_a, b + out_b, Color(color.r * 0.63, color.g, color.b))


func _riprap(tool: SurfaceTool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 690415
	for reach: Vector2 in [Vector2(-8.8, -6.43), Vector2(-2.29, 1.22), Vector2(6.85, 7.12), Vector2(10.35, 11.21)]:
		for sign_at: float in [-1.0, 1.0]:
			for i: int in 11:
				var z := rng.randf_range(reach.x, reach.y)
				var p := Vector2(river(z) + sign_at * (channel_width(z) + rng.randf_range(-0.25, 0.33)), z)
				var size := Vector2(rng.randf_range(0.28, 0.59), rng.randf_range(0.26, 0.56))
				_dressed(tool, p, size, maxf(water_level(z) - 0.022, bed(p) + 0.09), 0.29, 0.085, _stone_tone(rng))


func _pencil_marks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 66804
	for center: Vector2 in [Vector2(-13.4, -4.82), Vector2(-12.37, 7.78), Vector2(-8.21, -5.69),
			Vector2(-8.3, 4.41), Vector2(4.71, -7.82), Vector2(16.25, -1.99),
			Vector2(11.86, 10.8), Vector2(17.68, 6.96), Vector2(4.93, 6.27)]:
		for index: int in 23:
			var p := center + Vector2(rng.randfn(0.0, 0.78), rng.randfn(0.0, 0.44))
			var color := Color(0.272, 0.305, 0.236, rng.randf_range(0.21, 0.61))
			_stroke(p, p + Vector2(rng.randf_range(0.07, 0.40), rng.randf_range(-0.18, -0.04)),
					rng.randf_range(0.014, 0.039), color)


static func _start_mesh() -> SurfaceTool:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	return mesh


func _structural_mesh(tool: SurfaceTool, mat: Material, title: String) -> void:
	var item := _mesh(tool.commit(), mat)
	item.name = title
	_structural.append(item)


static func _stone_tone(rng: RandomNumberGenerator) -> Color:
	return Color(rng.randf_range(0.44, 0.76), rng.randf_range(0.18, 0.68), 0.0)


static func _clipped_rectangle(a: Vector2, b: Vector2, c: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c * 0.68, a.y),
		Vector2(b.x, a.y + c), Vector2(b.x, b.y - c * 0.73), Vector2(b.x - c, b.y),
		Vector2(a.x + c * 0.76, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c * 0.72)])


func _dressed(tool: SurfaceTool, p: Vector2, size: Vector2, top: float, depth: float, clip: float, tint: Color) -> void:
	var outline := PackedVector3Array()
	for position: Vector2 in _clipped_rectangle(p - size * 0.5, p + size * 0.5, clip):
		outline.append(Vector3(position.x, top, position.y))
	_cut_prism(tool, outline, depth, tint)


func _cut_prism(tool: SurfaceTool, outline: PackedVector3Array, depth: float, tint: Color) -> void:
	var center := Vector3.ZERO
	for p: Vector3 in outline:
		center += p
	center /= float(outline.size())
	var bevel := minf(depth * 0.25, 0.088)
	for i: int in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var inset_a := a.lerp(center, 0.057)
		var inset_b := b.lerp(center, 0.057)
		var rim_a := a - Vector3.UP * bevel
		var rim_b := b - Vector3.UP * bevel
		var base_a := a - Vector3.UP * depth
		var base_b := b - Vector3.UP * depth
		var shift := 0.032 * sin(float(i) * 2.03)
		var lithic := Color(tint.r + shift, tint.g, tint.b)
		_color_face(tool, center, inset_a, inset_b, lithic)
		_color_face(tool, inset_a, rim_a, rim_b, lithic)
		_color_face(tool, inset_a, rim_b, inset_b, lithic)
		var dark := Color(lithic.r * 0.79, lithic.g, lithic.b)
		_color_face(tool, rim_b, rim_a, base_a, dark)
		_color_face(tool, rim_b, base_a, base_b, dark)


static func _color_face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, pigment: Color) -> void:
	tool.set_color(pigment)
	_face(tool, a, b, c)


func present(time: float, night: float, reduced: bool) -> void:
	super.present(time, night, reduced)
	for mat: ShaderMaterial in _animated_paint:
		mat.set_shader_parameter("art_time", time)
