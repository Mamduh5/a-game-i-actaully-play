extends Node3D
## Terrain-registered view of closed combat snapshots and local hit outcomes.

const Site := preload("site.gd")
const Trial := preload("trial.gd")
const WARNING := Color("#ff9f76")
const SWORD := Color("#f5c989")
const EDGE := Color("#d8c8a4")
const ARROW := Color("#dfd2ab")
const SIGIL := Color("#a4c6dc")
const BURST := Color("#c6b0d4")
const FORCE := Color("#d9c8a7")
const BLEED := Color("#a0354a")
const LIGHTNING := Color("#b9d8fb")
const WIDTH := 0.047

class EnemyFigure:
	var root: Node3D
	var drawing: MeshInstance3D
	var material: ShaderMaterial
	var position: Vector2
	var anchor: Vector3
	var hit_tick := -100
	var death_tick := -100
	var strike_tick := -100
	var stride := 0.0
	var sample_tick := -100
	var present_last: bool

var site: Site
var trial: Trial
var _figures: Dictionary[StringName, EnemyFigure] = {}
var _lines := ImmediateMesh.new()
var _ink := StandardMaterial3D.new()
var _ink_node := MeshInstance3D.new()
var _watcher_keys: Array[Texture2D] = []
var _contact_marks: Array[StarterEncounter.ContactInk] = []


func _ready() -> void:
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ink.vertex_color_use_as_albedo = true
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink_node.mesh = _lines
	_ink_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ink_node)
	for index: int in 4:
		_watcher_keys.append(load("res://dev/fixtures/kite_weir/figures/watcher-%d.png" % index) as Texture2D)


func setup(count: int) -> void:
	for figure: EnemyFigure in _figures.values():
		figure.root.hide()
		site.unregister_dynamic_material(figure.material)
		figure.root.queue_free()
	_figures.clear()
	_contact_marks.clear()
	for index: int in count:
		var figure := EnemyFigure.new()
		figure.root = Node3D.new()
		add_child(figure.root)
		figure.root.hide()
		figure.drawing = site.card("watcher", Vector2.ZERO, 2.03, Vector2(0.57, 0.96),
			0.0, false, 0.03, Color(0.92, 0.94, 0.99), figure.root)
		figure.material = figure.drawing.material_override as ShaderMaterial
		var card := figure.drawing.mesh as QuadMesh
		card.size.y = card.size.x * 352.0 / 432.0
		figure.anchor = Vector3(0.0, (344.0 / 352.0 - 0.5) * card.size.y, 0.0)
		_figures[Trial.enemy_id(index)] = figure


func observe(view: StarterEncounter.View) -> void:
	_contact_marks.append_array(view.contact_ink)
	while not _contact_marks.is_empty() and view.tick - _contact_marks[0].tick > 24:
		_contact_marks.pop_front()


func outcome(event: Dictionary, tick: int) -> void:
	var figure: EnemyFigure = _figures.get(event.get("target", &""))
	if figure == null or not figure.present_last or not event.get("damage", false):
		return
	figure.hit_tick = tick
	if event.get("eliminated", false):
		figure.death_tick = tick


func present(view: StarterEncounter.View, reduced: bool, night: float, review: bool) -> void:
	for fighter: StarterEncounter.Fighter in view.others:
		var figure: EnemyFigure = _figures.get(fighter.id)
		if figure == null:
			continue
		var next := trial.to_site(fighter.at)
		var motion := next - figure.position if figure.present_last else Vector2.ZERO
		figure.position = next
		figure.root.position = Site.world(next, 0.022)
		var facing := signf(view.player.at.x - fighter.at.x)
		figure.drawing.scale.x = facing if facing != 0.0 else 1.0
		if view.tick != figure.sample_tick:
			figure.stride += motion.length() * 6.1
			figure.sample_tick = view.tick
		var key := int(figure.stride) % 2
		if fighter.attack_preparing:
			key = 2
			figure.strike_tick = view.tick
		elif view.tick - figure.strike_tick <= 9:
			key = 3
		figure.material.set_shader_parameter("illustration", _watcher_keys[key])
		var lean := 0.13 * figure.drawing.scale.x if fighter.attack_preparing else 0.0
		var walk := 0.030 * sin(figure.stride * PI)
		figure.drawing.rotation.z = lean + walk
		var pivot := figure.drawing.basis * figure.anchor
		figure.drawing.position = pivot
		figure.material.set_shader_parameter("night", night)
		figure.material.set_shader_parameter("figure_readability", 0.62 + 0.14 * float(fighter.attack_preparing))
		figure.root.show()

	for id: StringName in _figures:
		var figure := _figures[id]
		var visible_now := false
		for fighter: StarterEncounter.Fighter in view.others:
			if fighter.id == id:
				visible_now = true
				break
		var dying := view.tick - figure.death_tick < 24
		if dying:
			var fall := clampf(float(view.tick - figure.death_tick) / 18.0, 0.0, 1.0)
			figure.drawing.rotation.z = fall * 0.34 * figure.drawing.scale.x
			figure.drawing.scale.y = 1.0 - fall * 0.70
			figure.drawing.position = figure.drawing.basis * figure.anchor
		figure.material.set_shader_parameter("figure_hit", clampf(1.0 - (view.tick - figure.hit_tick) / 10.0, 0.0, 1.0))
		figure.material.set_shader_parameter("figure_fade", 1.0 - (view.tick - figure.death_tick) / 24.0 if dying else 1.0)
		figure.root.visible = visible_now or dying
		figure.present_last = visible_now

	_lines.clear_surfaces()
	_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _ink)
	if not review:
		_boundary(trial.to_site(view.player.at))
	for warning: WorldEnemy.Threat in view.threats:
		var center := trial.to_site(warning.center)
		var radius := warning.radius / Site.METRE
		var progress := clampf(float(view.tick - warning.start_tick) / (warning.impact_tick - warning.start_tick), 0.0, 1.0)
		_arc(center, radius, 0.0, TAU, WIDTH, Color(WARNING, 0.80), not reduced)
		if progress > 0.0:
			_arc(center, radius + 2.0 / Site.METRE, -PI / 2.0, TAU * progress, WIDTH * 1.45, WARNING)
	for cue: StarterCombat.Cue in view.cues:
		_cue(cue, view.tick, reduced)
	for mark: StarterEncounter.ContactInk in _contact_marks:
		_contact(mark, view.tick)
	if not view.selected.is_empty():
		for fighter: StarterEncounter.Fighter in view.others:
			if fighter.id == view.selected:
				var at := trial.to_site(fighter.at)
				var radius := fighter.radius / Site.METRE + 0.10
				_arc(at, radius, 0.0, 0.52, 0.039, EDGE)
				_arc(at, radius, PI, 0.52, 0.039, EDGE)
	_quad(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Color.TRANSPARENT)
	_lines.surface_end()


func _cue(cue: StarterCombat.Cue, tick: int, reduced: bool) -> void:
	var center := trial.to_site(cue.position)
	var reach := cue.reach / Site.METRE
	var axis := Vector2(cue.heading.x, cue.heading.y) if cue.heading != null else Vector2.ZERO
	match cue.id:
		&"W01":
			var facing := axis.angle()
			var first := facing - cue.half_angle
			var last := facing + cue.half_angle
			var ink := Color(SWORD, lerpf(0.36, 0.96, clampf(float(cue.ends - tick) / 8.0, 0.0, 1.0)))
			_arc(center, reach, first, last - first, WIDTH, ink, not reduced)
			_arc(center, reach * 0.91, first + 0.07, (last - first) * 0.88, WIDTH, Color(ink, 0.49))
			_terrain_line(center, center + Vector2.from_angle(first) * reach, WIDTH, ink)
			_terrain_line(center, center + Vector2.from_angle(last) * reach, WIDTH, ink)
		&"W02":
			var tip := center + axis * 0.15
			var tail := center - axis * 0.39
			var side := axis.orthogonal() * 0.073
			_elevated_line(tail, tip, 0.040, 0.72, ARROW)
			_elevated_line(tip - axis * 0.10 + side, tip, 0.057, 0.72, ARROW)
			_elevated_line(tail + side, tail + axis * 0.12, 0.046, 0.72, Color("#b08e67"))
		&"W03":
			var hit := tick >= cue.impact
			var alpha := lerpf(0.45, 1.0, clampf(float(cue.ends - tick) / 8.0, 0.0, 1.0))
			for index: int in 6:
				var angle := index * TAU / 6.0
				var ray := Vector2.from_angle(angle)
				_arc(center, reach, angle, TAU / 9.5, WIDTH * (1.4 if hit else 0.8), Color(SIGIL, alpha))
				_terrain_line(center + ray * reach * 0.46, center + ray * reach * 0.83, 0.036, Color(SIGIL, alpha * 0.9))
				if hit:
					_elevated_line(center + ray * reach * 0.68, center + ray * reach * 0.91, 0.041, 0.20, Color(SIGIL, alpha * 0.75))
		StarterCombatRules.SIPHON:
			_arc(center, reach, 0.0, TAU, 0.062, Color("#b7c0a2"), not reduced)
			for index: int in 5:
				var ray := Vector2.from_angle(index * TAU / 5.0)
				_terrain_line(center + ray * reach * 0.81, center + ray * reach * 0.34, 0.052, Color("#bdceaa"))
		StarterCombatRules.CLOSE_CALL:
			_arc(center, reach, -2.9, 0.64, 0.033, Color("#ccae7b"))
			_arc(center, reach, 0.18, 0.64, 0.033, Color("#ccae7b"))
		StarterCombatRules.HARMONIC_BURST:
			_elevated_line(center, center + axis * reach, 0.046, 0.12, BURST)
			_elevated_line(center + axis.orthogonal() * 0.067, center + axis * reach, 0.031, 0.18, Color(BURST, 0.65))
		&"R02.lightning", &"RP03.storm_relay":
			var previous := center
			for step: int in range(1, 7):
				var jitter := sin(step * 8.1 + tick * 1.5) * sin(step * PI / 6.0) * 0.19
				var point := center + axis * reach * step / 6.0 + axis.orthogonal() * jitter
				_elevated_line(previous, point, 0.033, 0.36, LIGHTNING)
				previous = point
		&"RP02.blood_wake":
			for step: int in 5:
				var along := float(step) / 5.0
				var side := axis.orthogonal() * sin(step * 4.5) * cue.radius / Site.METRE * 0.4
				var at := center + axis * reach * along + side
				_terrain_line(at, at + axis * reach * 0.135, 0.044, Color(BLEED, 0.76))


func _contact(mark: StarterEncounter.ContactInk, tick: int) -> void:
	var from := trial.to_site(mark.start)
	var to := trial.to_site(mark.finish)
	var fade := maxf(0.0, 1.0 - float(tick - mark.tick) / 24.0)
	match mark.family:
		&"ink.displacement":
			var forward := (to - from).normalized()
			var side := forward.orthogonal()
			for index: int in 3:
				var offset := side * float(index - 1) * 0.11
				_terrain_line(from + offset, to + offset * 0.30, 0.053 - absf(index - 1) * 0.008, Color(FORCE, fade * 0.79))
		&"RP01.thunder_rupture":
			for index: int in 5:
				var angle := Vector2.from_angle(index * TAU / 5.0)
				_elevated_line(from + angle * 0.15, from + angle * 0.31, 0.056, 0.15, Color(LIGHTNING, fade))
		&"R01.bleed":
			for index: int in 3:
				var runoff := Vector2(0.063 * index - 0.06, -0.031 * index)
				_elevated_line(from + runoff, from + runoff + Vector2(0.025, 0.12), 0.047, 0.57 - index * 0.12, Color(BLEED, fade))


func _boundary(player: Vector2) -> void:
	var outline := Trial.boundary()
	for edge: int in outline.size():
		var first := outline[edge]
		var last := outline[(edge + 1) % outline.size()]
		var nearest := Geometry2D.get_closest_point_to_segment(player, first, last)
		var opacity := 1.0 - smoothstep(0.65, 2.0, player.distance_to(nearest))
		if opacity <= 0.0:
			continue
		for dash: int in range(0, 24):
			var along := float(dash) / 24.0
			var a := first.lerp(last, along)
			var b := first.lerp(last, along + 0.023)
			if a.distance_to(player) < 5.0:
				_terrain_line(a, b, 0.025, Color(EDGE, opacity * 0.70))


func _arc(center: Vector2, radius: float, first: float, sweep: float, width: float,
		ink: Color, filled: bool = false) -> void:
	var segments := maxi(1, ceili(absf(sweep) / TAU * 48.0))
	var a := Vector2.from_angle(first)
	for index: int in segments:
		var b := Vector2.from_angle(first + sweep * float(index + 1) / segments)
		_quad(center + a * (radius - width), center + a * (radius + width),
			center + b * (radius + width), center + b * (radius - width), ink)
		if filled:
			for band: int in 4:
				var inner := radius * float(band) * 0.25
				var outer := inner + radius * 0.25
				_quad(center + a * inner, center + a * outer, center + b * outer, center + b * inner,
					Color(ink, 0.17))
		a = b


func _terrain_line(from: Vector2, to: Vector2, width: float, ink: Color) -> void:
	_elevated_line(from, to, width, 0.062, ink)


func _elevated_line(from: Vector2, to: Vector2, width: float, height: float, ink: Color) -> void:
	var offset := (to - from).normalized().orthogonal() * width
	var segments := clampi(ceili(from.distance_to(to) * 3.0), 1, 12)
	for index: int in segments:
		var a := from.lerp(to, float(index) / segments)
		var b := from.lerp(to, float(index + 1) / segments)
		_quad(a - offset, a + offset, b + offset, b - offset, ink, height)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ink: Color, height: float = 0.062) -> void:
	# The production shape stays in the X/Z plane. Only the drawn vertices
	# pick up terrain height. Depth testing leaves masonry in front of ink.
	for vertex: Vector2 in [a, b, c, a, c, d]:
		_lines.surface_set_color(ink)
		_lines.surface_add_vertex(Site.world(vertex, height))
