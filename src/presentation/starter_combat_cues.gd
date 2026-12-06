class_name StarterCombatCues
extends Node2D
## Functional C01 telegraphs. The authority supplies geometry and impact
## phase. The art and its world-to-view transform do not drive combat.

const SWORD := Color("#f5c989")
const ARROW := Color("#fff0b7")
const SIGIL := Color("#a9c1ff")
const SIPHON := Color("#73d9c3")
const DAGGERS := Color("#d9e5f6")
const HAMMER := Color("#f0b76c")
const CHAKRAM := Color("#f6cc86")
const WHIP := Color("#f2b79b")
const FOCUS := Color("#c0baff")

var _cues: Array[StarterCombat.Cue]
var _tick: int
var _reduce_fill: bool
var _terrain := PackedVector2Array()


func set_terrain(edges: Array[RealmOutline.Edge]) -> void:
	_terrain.clear()
	for edge: RealmOutline.Edge in edges:
		_terrain.append(Vector2(edge.first.x, edge.first.y))
		_terrain.append(Vector2(edge.last.x, edge.last.y))


func present(cues: Array[StarterCombat.Cue], tick: int, reduce_fill: bool = false) -> void:
	_cues = cues
	_tick = tick
	_reduce_fill = reduce_fill
	queue_redraw()


func _draw() -> void:
	for cue: StarterCombat.Cue in _cues:
		var center := Vector2(cue.position.x, cue.position.y)
		match cue.id:
			WorldObjectField.OBJECT_CUE:
				if not _reduce_fill:
					draw_circle(center, cue.reach, Color("#715a49"), true, -1.0, true)
				draw_arc(center, cue.reach, 0.0, TAU, 24, Color("#c6a987"), 1.5, true)
				draw_line(center - Vector2(cue.reach * 0.55, 0), center + Vector2(cue.reach * 0.55, 0), Color("#c6a987"), 1.4, true)
			WorldObjectField.CURRENCY_CUE:
				draw_arc(center, cue.reach, 0.0, TAU, 16, SWORD, 2.0, true)
				draw_line(center - Vector2(0, 2), center + Vector2(0, 2), SWORD, 1.5, true)
			WorldObjectField.CACHE_CLUE_CUE:
				var bronze := Color("#f0cb87")
				var edge := cue.reach * 0.8
				draw_polyline(PackedVector2Array([center + Vector2(0, -edge), center + Vector2(edge, 0),
					center + Vector2(0, edge), center + Vector2(-edge, 0), center + Vector2(0, -edge)]),
					bronze, 2.0, true)
				draw_circle(center, 2.3, bronze)
			SpinningBlade.ID:
				draw_colored_polygon(PackedVector2Array([center + Vector2(-cue.reach, 2),
					center + Vector2(1, -cue.reach), center + Vector2(cue.reach, -2), center + Vector2(-1, cue.reach)]), SWORD)
			SpinningBlade.ECHO_CUE:
				var end := center + Vector2(cue.heading.x, cue.heading.y) * cue.reach
				draw_line(center, end, Color("#b9afff"), 2.0, true)
				draw_arc(end, cue.radius, 0, TAU, 16, Color("#b9afff"), 1.5, true)
			RicochetShard.FAMILY, RicochetShard.SPLINTER, RicochetShard.ECHO_CUE, RicochetShard.ECHO_SPLINTER_CUE:
				var axis := Vector2(cue.heading.x, cue.heading.y)
				var side := axis.orthogonal() * cue.reach
				var size := 0.75 if cue.id in [RicochetShard.SPLINTER, RicochetShard.ECHO_SPLINTER_CUE] else 1.0
				var ink := Color("#b9afff") if cue.id in [RicochetShard.ECHO_CUE, RicochetShard.ECHO_SPLINTER_CUE] else Color("#c3daee")
				draw_colored_polygon(PackedVector2Array([center + axis * 6.0 * size, center + side,
					center - axis * 4.0 * size, center - side]), ink)
			MomentumCharge.ID:
				var forward := Vector2(cue.heading.x, cue.heading.y)
				var angle := forward.angle()
				draw_arc(center - forward * 3.0, cue.reach, angle - 1.15, angle + 1.15, 20, Color("#b2d9ff"), 3.0, true)
			MomentumCharge.METER:
				draw_arc(center, cue.reach, -PI / 2.0, -PI / 2.0 + TAU * cue.radius, 40, Color("#b2d9ff"), 2.0, true)
			&"W01": _fan(center, cue)
			StarterCombat.BLADE_BONUS_SLASH: _fan(center, cue, Color("#f0d88a"))
			StarterCombat.ECHO_SWORD, StarterCombat.ECHO_WHIP: _fan(center, cue, Color("#b9afff"))
			&"W02", StarterCombat.ECHO_BOW:
				var axis := Vector2(cue.heading.x, cue.heading.y)
				var ink := Color("#b9afff") if cue.id == StarterCombat.ECHO_BOW else ARROW
				draw_line(center - axis * 17.0, center, ink, 2.0, true)
				draw_colored_polygon(PackedVector2Array([center + axis * 4.0,
					center - axis * 5.0 + axis.orthogonal() * 4.0,
					center - axis * 5.0 - axis.orthogonal() * 4.0]), ink)
			&"W03": _circle(center, cue.reach, SIGIL, _tick >= cue.impact)
			StarterCombat.ECHO_STAFF, StarterCombat.ECHO_MINE: _circle(center, cue.reach, Color("#b9afff"), true)
			SpectralLance.ECHO_CUE:
				var forward := Vector2(cue.heading.x, cue.heading.y)
				var side := forward.orthogonal() * cue.radius
				draw_colored_polygon(PackedVector2Array([center + forward * 7.0, center + side,
					center - forward * 17.0, center - side]), Color("#b9afff"))
			ArcaneTether.ECHO_CUE:
				var forward := Vector2(cue.heading.x, cue.heading.y)
				draw_line(center, center + forward * cue.reach, Color("#b9afff"), maxf(1.5, cue.radius), true)
			SketchFamiliar.ECHO_CUE:
				var forward := Vector2(cue.heading.x, cue.heading.y)
				draw_line(center - forward * 10.0, center + forward * 3.0, Color("#b9afff"), 2.0, true)
			&"W04": _thrust(center, cue)
			StarterCombat.ECHO_THRUST: _thrust(center, cue, Color("#b9afff"))
			&"W05": _circle(center, cue.reach, HAMMER, _tick >= cue.impact)
			StarterWeapon.HAMMER_FRONT: _hammer_front(center, cue.reach)
			StarterCombat.ECHO_HAMMER: _circle(center, cue.reach, Color("#b9afff"), true)
			StarterCombat.ECHO_HAMMER_FRONT: _hammer_front(center, cue.reach, Color("#b9afff"))
			&"W06": _thrust(center, cue, DAGGERS)
			&"W07", StarterCombat.ECHO_CHAKRAM:
				var ink := Color("#b9afff") if cue.id == StarterCombat.ECHO_CHAKRAM else CHAKRAM
				var angle := float(_tick % 28) * TAU / 28.0
				draw_arc(center, cue.radius, 0.0, TAU, 24, ink, 1.75, true)
				draw_line(center - Vector2.from_angle(angle) * cue.radius,
					center + Vector2.from_angle(angle) * cue.radius, ink, 1.5, true)
			&"W08": _fan(center, cue, WHIP)
			StarterWeapon.WHIP_RETRACTION:
				var axis := Vector2(cue.heading.x, cue.heading.y)
				var end := center + axis * cue.reach
				draw_line(center, end, WHIP, 2.5, true)
				draw_line(end - axis.rotated(0.55) * 6.0, end, WHIP, 2.5, true)
				draw_line(end - axis.rotated(-0.55) * 6.0, end, WHIP, 2.5, true)
			&"W09", StarterCombat.ECHO_BEAM:
				var ink := Color("#b9afff") if cue.id == StarterCombat.ECHO_BEAM else FOCUS
				_thrust(center, cue, ink)
				var end := center + Vector2(cue.heading.x, cue.heading.y) * cue.reach
				var width := 4.0 if _tick - cue.impact <= 2 else 1.5
				draw_line(center, end, ink, width, true)
			LivingFormation.ID:
				draw_circle(center, cue.reach, Color("#687d85"))
				draw_arc(center, cue.reach, 0.0, TAU, 20, Color("#d5cf99"), 1.5, true)
			LivingFormation.RESONANCE: _circle(center, cue.reach, Color("#dfcf98"), true)
			StarterCombatRules.TIME_FRACTURE: _circle(center, cue.reach, Color("#8bd9ed"), true)
			StarterCombatRules.TEMPORAL_ECHO: _circle(center, cue.reach, Color("#f2d5ff"), false)
			StarterCombatRules.CLOSE_CALL: draw_arc(center, cue.reach, 0.0, TAU, 48, SIPHON, 2.0, true)
			StarterCombatRules.SINGULARITY: _circle(center, cue.reach, Color("#d8a4ee"), _tick >= cue.impact)
			StarterCombatRules.CRIMSON_OFFERING: draw_arc(center, cue.reach, 0.0, TAU, 48, Color("#ef8d99"), 2.0, true)
			CombatBurn.FAMILY:
				var ink := Color("#ffac71")
				for index: int in 3:
					var ember := center + Vector2((index - 1) * 5.0, -cue.reach - 18.0 - 3.0 * int(index == 1))
					draw_line(ember + Vector2(-1.0, 2.0), ember + Vector2(1.0, -3.0), ink, 2.0, true)
			WildbornQuills.SPINE:
				var heading := Vector2(cue.heading.x, cue.heading.y)
				draw_line(center - heading * cue.reach, center + heading * 2.0, Color("#ffd18d"), 3.0, true)
			CombatBurn.FINAL_RESONANCE: _circle(center, cue.reach + 10.0, Color("#ffd091"), false)
			StarterCombatRules.THERMAL_SHOCK:
				var radius := cue.reach + 5.0
				draw_arc(center, radius, -PI / 2.0, PI / 2.0, 20, Color("#ffac71"), 2.0, true)
				draw_arc(center, radius, PI / 2.0, 3.0 * PI / 2.0, 20, Color("#9de8ff"), 2.0, true)
			StarterCombatRules.CATALYTIC_REACTION: _circle(center, cue.reach + 9.0, Color("#b6ed8f"), false)
			CombatTransmutation.ID: _circle(center, cue.reach, Color("#a8d586"), true)
			CombatTransmutation.MARK:
				var ink := Color("#d7e6a1")
				var at := center + Vector2(0.0, -cue.reach - 10.0)
				draw_polyline(PackedVector2Array([at + Vector2(-4, -3), at, at + Vector2(4, -3)]), ink, 2.0, true)
			CombatConvergence.ID: _circle(center, cue.reach + 9.0, Color("#e0b3ff"), false)
			CombatConvergence.SHOCK: _circle(center, cue.reach, Color("#e0b3ff"), true)
			StarterCombatRules.GLACIAL_IMPACT:
				for index: int in 3:
					var shard := Vector2.from_angle(-PI * (index + 1) / 4.0)
					draw_line(center + shard * cue.reach, center + shard * (cue.reach + 7.0),
						Color("#9de8ff"), 2.5, true)
			StarterCombatRules.FLASHFIRE: _circle(center, cue.reach, Color("#ffac71"), true)
			StarterCombatRules.BLOODFIRE: _circle(center, cue.reach, Color("#de7149"), true)
			StarterCombatRules.REPRISAL_PULSE: _circle(center, cue.reach, Color("#d999ff"), false)
			LivingGuardian.MANUAL:
				var ink := Color("#94ded0")
				_circle(center, cue.reach, ink, true)
				if cue.heading != null and cue.radius > 0.0:
					var axis := Vector2(cue.heading.x, cue.heading.y)
					_circle(center + axis * LivingGuardian.SHIELD_OFFSET, cue.radius, ink, false)
			CombatCollisionBurst.ID: _circle(center, cue.reach, Color("#edac65"), false)
			CombatDeathBloom.ID: _circle(center, cue.reach, Color("#d86da2"), true)
			CombatDeathBloom.CONVERGENCE: _circle(center, cue.reach, Color("#ffd3ee"), true)
			CombatFracture.ID:
				var radius := cue.reach + 3.0
				var origin := center + Vector2(radius, -radius * 0.4)
				var ink := Color("#f4d57d")
				draw_polyline(PackedVector2Array([origin + Vector2(3, -5), origin,
					origin + Vector2(5, 2), origin + Vector2(2, 7)]), ink, 2.0, true)
			&"RP02.blood_wake":
				var end := center + Vector2(cue.heading.x, cue.heading.y) * cue.reach
				var ink := Color("#e78491")
				var side := Vector2(cue.heading.x, cue.heading.y).orthogonal() * cue.radius
				if not _reduce_fill:
					draw_line(center, end, Color(ink, 0.32), cue.radius * 2.0, true)
				_capsule_outline(center, end, side, ink, 1.5)
			StarterCombatRules.SIPHON: _circle(center, cue.reach, SIPHON, true)
			StarterCombatRules.HARMONIC_BURST, &"R02.lightning", &"RP03.storm_relay":
				var end := center + Vector2(cue.heading.x, cue.heading.y) * cue.reach
				var ink := SWORD if cue.id == &"RP03.storm_relay" else SIGIL
				draw_line(center, end, ink, 3.0, true)
				draw_arc(end, 7.0, 0, TAU, 20, ink, 2.0, true)
			StarterCombatRules.CONDUCTIVE_RIME:
				var end := center + Vector2(cue.heading.x, cue.heading.y) * cue.reach
				var ice := Color("#92e4fd")
				draw_dashed_line(center, end, ice, 2.5, 5.0, true)
				draw_arc(end, 6.0, 0, TAU, 20, ice, 2.0, true)


func _hammer_front(center: Vector2, radius: float, ink: Color = HAMMER) -> void:
	const SEGMENTS := 96
	const STEP := TAU / SEGMENTS
	var lines := PackedVector2Array()
	for segment: int in SEGMENTS:
		var arc := float(segment) * STEP
		var middle := center + Vector2.from_angle(arc + STEP * 0.5) * radius
		var covered := false
		for edge: int in range(0, _terrain.size(), 2):
			if Geometry2D.segment_intersects_segment(center, middle, _terrain[edge], _terrain[edge + 1]) != null:
				covered = true
				break
		if not covered:
			lines.append(center + Vector2.from_angle(arc) * radius)
			lines.append(center + Vector2.from_angle(arc + STEP) * radius)
	if not lines.is_empty():
		draw_multiline(lines, ink, 2.5, true)


func _fan(center: Vector2, cue: StarterCombat.Cue, ink: Color = SWORD) -> void:
	var facing := atan2(cue.heading.y, cue.heading.x)
	var minimum := facing - cue.half_angle
	var maximum := facing + cue.half_angle
	var polygon := PackedVector2Array([center])
	for index: int in 25:
		polygon.append(center + Vector2.from_angle(lerpf(minimum, maximum, float(index) / 24.0)) * cue.reach)
	if not _reduce_fill:
		draw_colored_polygon(polygon, Color(ink, 0.24))
	draw_line(center, polygon[1], ink, 2.0, true)
	draw_line(center, polygon[-1], ink, 2.0, true)
	draw_arc(center, cue.reach, minimum, maximum, 24, ink, 3.0, true)


func _thrust(center: Vector2, cue: StarterCombat.Cue, ink: Color = SWORD) -> void:
	var axis := Vector2(cue.heading.x, cue.heading.y)
	var start := center + axis * cue.radius
	var end := center + axis * (cue.reach - cue.radius)
	var side := axis.orthogonal() * cue.radius
	if not _reduce_fill and cue.reach > cue.radius * 2.0:
		draw_colored_polygon(PackedVector2Array([start - side, end - side, end + side, start + side]), Color(ink, 0.24))
	_capsule_outline(start, end, side, ink, 2.0)


func _capsule_outline(start: Vector2, end: Vector2, side: Vector2, ink: Color, width: float) -> void:
	var angle := side.angle()
	var radius := side.length()
	if start != end:
		draw_line(start - side, end - side, ink, width, true)
		draw_line(start + side, end + side, ink, width, true)
	draw_arc(start, radius, angle - PI, angle, 16, ink, width, true)
	draw_arc(end, radius, angle, angle + PI, 16, ink, width, true)


func _circle(center: Vector2, radius: float, ink: Color, active: bool) -> void:
	if active and not _reduce_fill:
		draw_circle(center, radius, Color(ink, 0.26), true, -1.0, true)
	for index: int in (1 if active else 16):
		var start := 0.0 if active else float(index) * TAU / 16.0
		var length := TAU if active else TAU / 24.0
		draw_arc(center, radius, start, start + length, 64 if active else 6,
			ink, 3.0 if active else 2.0, true)
	draw_circle(center, 3.0, ink, true, -1.0, true)
