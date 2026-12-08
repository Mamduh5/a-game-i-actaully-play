extends "../combat_view.gd"
## Terrain-registered player presentation. F4 switches on the inherited diagnostic geometry.

const Figure := preload("figure.gd")
const AMBER := Color("#ffe3a5")
const COPPER := Color("#e36e42")
const TEAL := Color("#84e1c2")
const ICE := Color("#d9f9ff")
const VIOLET := Color("#c798ff")
const RASPBERRY := Color("#df416f")
const NIGHTSHADE := Color("#492b58")
const CORAL := Color("#ffac70")

class Watcher:
	var art: Figure
	var where: Vector2
	var heading := Vector2.RIGHT
	var present: bool
	var preparing: bool
	var moving: bool
	var slain: bool
	var grave: RealmSweep.Point
	var realm: StringName

class Impact:
	var anchor: RealmSweep.Point
	var realm: StringName
	var point: Vector2
	var direction: Vector2
	var family: StringName
	var tick: int
	var elapsed: float
	var defeat: bool
	var player: bool

var diagnostics := false
var _watchers: Dictionary[StringName, Watcher] = {}
var _impacts: Array[Impact] = []
var _last_view := -1
var _close_call_ends := -1
var _close_call_started := -1
var _clock := 0.0
var _vault_was := false
var _vault_position := Vector2.ZERO
var _vault_direction := Vector2.RIGHT
var _land_age := 99.0
var _vertices := PackedVector3Array()
var _pigments := PackedColorArray()
var _wash := ArrayMesh.new()


func _ready() -> void:
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ink.vertex_color_use_as_albedo = true
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ink_node.mesh = _wash
	_ink_node.material_override = _ink
	_ink_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ink_node)


func setup(count: int) -> void:
	for watcher: Watcher in _watchers.values():
		watcher.art.hide()
		watcher.art.queue_free()
	_watchers.clear()
	_contact_marks.clear()
	_impacts.clear()
	_last_view = -1
	_close_call_ends = -1
	_close_call_started = -1
	_vault_was = false
	_land_age = 99.0
	for index: int in count:
		var watcher := Watcher.new()
		watcher.art = Figure.new()
		watcher.where = Trial.ENEMIES[index]
		watcher.art.reset(3, -1)
		watcher.art.hide()
		add_child(watcher.art)
		_watchers[Trial.enemy_id(index)] = watcher


func _accept_impact(closed: StarterEncounter.ImpactInk, player_at: Vector2) -> void:
	var watcher: Watcher = _watchers.get(closed.target)
	var player_hit := closed.target == Trial.SEAT
	if not player_hit and (watcher == null or watcher.slain):
		return
	var at := trial.to_site(closed.at)
	var pulse := Impact.new()
	pulse.anchor = closed.at
	pulse.realm = closed.realm
	pulse.point = at
	pulse.direction = (at - player_at).normalized() if not player_hit else Vector2.DOWN
	pulse.family = closed.family
	pulse.tick = closed.tick
	pulse.defeat = closed.eliminated
	pulse.player = player_hit
	_impacts.append(pulse)
	if watcher != null:
		watcher.art.hit_tick = closed.tick
		if pulse.defeat:
			watcher.where = at
			watcher.art.position = Site.world(at, 0.032)
			watcher.slain = true
			watcher.grave = closed.at
			watcher.realm = closed.realm
			_stop_watcher(watcher)


func observe(view: StarterEncounter.View) -> void:
	if _last_view == view.tick:
		return
	super.observe(view)
	_sample_actors(view)
	_retire_hidden_art()
	var next := trial.to_site(view.player.at)
	for impact: StarterEncounter.ImpactInk in view.impact_ink:
		_accept_impact(impact, next)
	if view.vault_progress >= 0.0:
		if _vault_was and _vault_position.distance_squared_to(next) > 0.00001:
			_vault_direction = (_vault_position - next).normalized()
		_vault_position = next
	elif _vault_was:
		_land_age = 0.0
	_vault_was = view.vault_progress >= 0.0


func _retire_hidden_art() -> void:
	for index: int in range(_impacts.size() - 1, -1, -1):
		var effect := _impacts[index]
		if not trial.authority.visible_surface_for_seat(Trial.SEAT, effect.realm, effect.anchor):
			_impacts.remove_at(index)
	for index: int in range(_contact_marks.size() - 1, -1, -1):
		var mark := _contact_marks[index]
		if (not trial.authority.visible_surface_for_seat(Trial.SEAT, mark.realm, mark.start)
				or not trial.authority.visible_surface_for_seat(Trial.SEAT, mark.realm, mark.finish)):
			_contact_marks.remove_at(index)
	for watcher: Watcher in _watchers.values():
		if watcher.grave != null and not trial.authority.visible_surface_for_seat(Trial.SEAT, watcher.realm, watcher.grave):
			watcher.grave = null
			watcher.art.hide()


func present(view: StarterEncounter.View, reduced: bool, night: float, review: bool) -> void:
	draw_closed_view(view, reduced, night, review, 0.0)


func draw_closed_view(view: StarterEncounter.View, reduced: bool, night: float, review: bool,
		delta: float) -> void:
	_clock += delta
	if view.tick != _last_view:
		_sample_actors(view)
	for watcher: Watcher in _watchers.values():
		if watcher.present or watcher.grave != null:
			watcher.art.play(view.tick, delta, night, watcher.heading, watcher.moving, watcher.slain)
			if watcher.slain and not watcher.art.visible:
				watcher.grave = null
	_vertices.clear()
	_pigments.clear()
	if diagnostics:
		_ink_node.mesh = _lines
		_lines.clear_surfaces()
		_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _ink)
		_boundary(trial.to_site(view.player.at))
		for warning: WorldEnemy.Threat in view.threats:
			_arc(trial.to_site(warning.center), warning.radius / Site.METRE, 0.0, TAU, WIDTH, WARNING, true)
		for cue: StarterCombat.Cue in view.cues:
			_cue(cue, view.tick, reduced)
		for mark: StarterEncounter.ContactInk in _contact_marks:
			_contact(mark, view.tick)
		for fighter: StarterEncounter.Fighter in view.others + [view.player]:
			_arc(trial.to_site(fighter.at), fighter.radius / Site.METRE, 0.0, TAU, 0.016, EDGE)
		_quad(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Color.TRANSPARENT)
		_lines.surface_end()
	else:
		_ink_node.mesh = _wash
		if not view.defeated:
			for warning: WorldEnemy.Threat in view.threats:
				_warning(warning, view.tick, reduced)
			for cue: StarterCombat.Cue in view.cues:
				_effect(cue, view.tick, reduced)
			for mark: StarterEncounter.ContactInk in _contact_marks:
				_accepted_contact(mark, view.tick)
			_vault(view, delta)
			if not review:
				_focus(view)
	for impact: Impact in _impacts:
		impact.elapsed += delta
		if impact.elapsed < (0.57 if impact.defeat else 0.29) and not diagnostics:
			_impact(impact, reduced)
	while not _impacts.is_empty() and _impacts[0].elapsed >= 0.57:
		_impacts.pop_front()
	if not diagnostics:
		_wash.clear_surfaces()
		if not _vertices.is_empty():
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = _vertices
			arrays[Mesh.ARRAY_COLOR] = _pigments
			_wash.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _sample_actors(view: StarterEncounter.View) -> void:
	_last_view = view.tick
	var seen: Dictionary[StringName, bool] = {}
	var player_at := trial.to_site(view.player.at)
	for fighter: StarterEncounter.Fighter in view.others:
		var watcher: Watcher = _watchers.get(fighter.id)
		if watcher == null:
			continue
		seen[fighter.id] = true
		var next := trial.to_site(fighter.at)
		var travel := next - watcher.where
		watcher.moving = watcher.present and travel.length_squared() > 0.0000003
		var toward := (player_at - next).normalized()
		if fighter.attack_preparing and fighter.attack_impact_tick != watcher.art.release_tick:
			watcher.art.ready_tick = fighter.attack_start_tick
			watcher.art.release_tick = fighter.attack_impact_tick
			watcher.art.attack_heading = toward
			watcher.art.alternate = not watcher.art.alternate
		elif watcher.preparing and not fighter.attack_preparing:
			# A cancelled threat has no strike flourish.
			if view.tick < watcher.art.release_tick:
				watcher.art.release_tick = -1000
				watcher.art.ready_tick = -1000
		watcher.preparing = fighter.attack_preparing
		watcher.heading = travel.normalized() if watcher.moving else toward
		watcher.where = next
		watcher.art.position = Site.world(next, 0.032)
		watcher.present = true
	for id: StringName in _watchers:
		var watcher: Watcher = _watchers[id]
		watcher.present = seen.has(id)
		if not watcher.present:
			_stop_watcher(watcher)
			if watcher.grave == null:
				watcher.art.hide()


static func _stop_watcher(watcher: Watcher) -> void:
	watcher.preparing = false
	watcher.moving = false
	watcher.art.ready_tick = -1000
	watcher.art.release_tick = -1000


func _warning(threat: WorldEnemy.Threat, tick: int, reduced: bool) -> void:
	var center := trial.to_site(threat.center)
	var radius := threat.radius / Site.METRE
	var time := clampf(float(tick - threat.start_tick) / maxf(1.0, threat.impact_tick - threat.start_tick), 0.0, 1.0)
	var rim := Color(CORAL.lerp(Color("#ffe0a2"), smoothstep(0.6, 0.96, time)), 0.78 + time * 0.22)
	var petals := 10 if reduced else 14
	for index: int in petals:
		var angle := TAU * float(index) / petals
		var ray := Vector2.from_angle(angle)
		var a := Vector2.from_angle(angle - PI / petals)
		var b := Vector2.from_angle(angle + PI / petals)
		var edge_a := center + a * radius
		var edge_b := center + b * radius
		_tri(center, edge_a, edge_b, 0.059, Color(COPPER, 0.12 + time * 0.22))
		_tri(edge_a.lerp(center, 0.06), center + ray * radius, edge_b, 0.066, rim)
		var inward := lerpf(0.78, 0.42, time)
		_tri(center + ray * radius * inward, edge_a.lerp(edge_b, 0.28), edge_a.lerp(edge_b, 0.70),
			0.068, Color(rim, 0.66))
	# The three chevrons converge on the impact point as the warning closes.
	for index: int in 3:
		var axis := Vector2.from_angle(index * TAU / 3.0 - PI * 0.5)
		var at := center + axis * radius * lerpf(0.63, 0.18, time)
		_fleck(at, -axis, 0.17, 0.051, 0.070, rim)


func _effect(cue: StarterCombat.Cue, tick: int, reduced: bool) -> void:
	var at := trial.to_site(cue.position)
	var reach := cue.reach / Site.METRE
	var axis := Vector2(cue.heading.x, cue.heading.y) if cue.heading != null else Vector2.RIGHT
	var age := maxf(0.0, float(tick - cue.impact))
	var fade := clampf(float(cue.ends - tick + 1) / 9.0, 0.0, 1.0)
	match cue.id:
		&"W01":
			var slope := minf(age / 6.0, 1.0)
			var head := axis.angle() + lerpf(-cue.half_angle * 0.85, cue.half_angle, slope)
			var sweep := cue.half_angle * (0.42 + slope * 1.21)
			_crescent(at, reach * 0.97, head - sweep, sweep, 0.30 * fade, 0.25, Color(COPPER, fade * 0.86))
			_crescent(at, reach * 0.94, head - sweep * 0.84, sweep * 0.84, 0.11 * fade, 0.32, Color(AMBER, fade))
		&"W02":
			var tip := at + axis * 0.19
			_brush(at - axis * 0.58, tip, 0.012, 0.029, 0.77, AMBER)
			_fleck(tip, axis, 0.20, 0.060, 0.77, ICE)
			_fleck(at - axis * 0.50, -axis.rotated(0.35), 0.18, 0.056, 0.77, Color("#de764d"))
			_fleck(at - axis * 0.50, -axis.rotated(-0.35), 0.18, 0.047, 0.77, Color("#de764d"))
			_brush(at - axis * 0.98, at - axis * 0.58, 0.0, 0.043, 0.74, Color(AMBER, 0.58))
		&"W03":
			var active := tick >= cue.impact
			var opening := clampf(1.0 - float(cue.impact - tick) / 22.0, 0.10, 1.0)
			for index: int in 6:
				var angle := float(index) * TAU / 6.0 + opening * 0.33
				var ray := Vector2.from_angle(angle)
				var tip := at + ray * reach * (0.46 + opening * 0.47)
				var split := ray.orthogonal() * reach * 0.13
				var seed := at + ray * reach * 0.30
				_tri(seed, tip - split, tip + split, 0.08, Color(VIOLET, fade * 0.68))
				var lift := 0.11 + sin(clampf(age / 11.0, 0.0, 1.0) * PI) * 0.74 if active else 0.09
				_tongue(seed, tip, reach * 0.095, lift, Color(ICE if active else TEAL, fade))
				_fleck(tip, ray, 0.14 + age * 0.005, 0.065, lift, Color(TEAL, fade))
		StarterCombatRules.SIPHON:
			for index: int in 7:
				var angle := index * TAU / 7.0 + age * 0.13
				var ray := Vector2.from_angle(angle)
				var curl := ray.rotated(0.31)
				var tip := at + ray * reach * (1.0 - minf(age / 13.0, 0.74))
				_crescent(at, at.distance_to(tip), angle - 0.29, 0.54, 0.16, 0.21 + age * 0.039, Color(TEAL, fade))
				_fleck(tip, -curl, 0.25, 0.105, 0.30 + age * 0.055, Color(AMBER, fade))
		StarterCombatRules.CLOSE_CALL:
			if cue.ends != _close_call_ends:
				_close_call_ends = cue.ends
				_close_call_started = tick
			var pulse := clampf(float(tick - _close_call_started) / 12.0, 0.0, 1.0)
			for index: int in 3:
				var ray := Vector2.from_angle(float(index) * TAU / 3.0 + _clock * 2.9)
				var depth := lerpf(0.32, 0.47, pulse)
				_fleck(at + ray * depth, ray, lerpf(0.24, 0.075, pulse), 0.042,
					0.33 + float(index) * 0.055, Color(AMBER, fade * lerpf(0.92, 0.56, pulse)))
		StarterCombatRules.HARMONIC_BURST:
			var tip := at + axis * reach
			var bias := axis.orthogonal() * (0.13 + age * 0.006)
			_tongue(at, tip, 0.16, 0.43, Color(VIOLET, fade))
			_tongue(at + bias, tip - bias * 0.6, 0.087, 0.59, Color(ICE, fade))
			_crescent(tip, 0.11 + age * 0.027, axis.angle() - 0.5, 1.0, 0.074, 0.33, Color(VIOLET, fade))
		&"R02.lightning", &"RP03.storm_relay":
			_lightning(at, at + axis * reach, tick, fade, reduced)
		&"RP02.blood_wake":
			for index: int in 6:
				var t := float(index) / 6.0
				var offset := axis * reach * t + axis.orthogonal() * sin(float(index) * 2.6) * 0.11
				_fleck(at + offset, axis.rotated(0.31), 0.25 * fade, 0.11 * fade, 0.13, Color(RASPBERRY, fade))


func _accepted_contact(mark: StarterEncounter.ContactInk, tick: int) -> void:
	var start := trial.to_site(mark.start)
	var finish := trial.to_site(mark.finish)
	var age := float(tick - mark.tick) / 24.0
	var opacity := 1.0 - smoothstep(0.12, 0.83, age)
	match mark.family:
		&"ink.displacement":
			var distance := start.distance_to(finish)
			if distance <= 0.00001:
				return
			var forward := (finish - start) / distance
			var angle := forward.angle()
			for index: int in 3:
				var t := minf(1.0, float(index) * 0.27 + age * 0.64)
				var origin := start.lerp(finish, t)
				_crescent(origin, minf(0.29, maxf(0.10, distance * 0.6)), angle - 1.10, 2.2,
					0.15 * opacity, 0.23 + t * 0.17, Color(AMBER, opacity))
		&"R01.bleed":
			for index: int in 4:
				var ray := Vector2.from_angle(float(index) * 2.42)
				_fleck(start + ray * (0.066 + age * 0.30), ray, 0.23 * opacity, 0.051, 0.52 - age * 0.30,
					Color(RASPBERRY.lerp(NIGHTSHADE, age * 0.7), opacity))
		&"RP01.thunder_rupture":
			for index: int in 5:
				var ray := Vector2.from_angle(float(index) * TAU / 5.0)
				_fleck(start + ray * (0.12 + age * 0.33), ray, 0.25, 0.048, 0.31, Color(ICE, opacity))


func _lightning(start: Vector2, end: Vector2, tick: int, opacity: float, reduced: bool) -> void:
	var direction := (end - start).normalized()
	var cross := direction.orthogonal()
	var last := start
	for index: int in range(1, 8):
		var t := float(index) / 7.0
		var zigzag := sin(index * 10.14 + floorf(float(tick) / 2.0) * 1.67) * sin(t * PI) * 0.23
		var node := start.lerp(end, t) + cross * zigzag
		_brush(last, node, 0.061, 0.057, 0.42, Color(Color("#4b92ec"), opacity * 0.73))
		_brush(last, node, 0.023, 0.023, 0.45, Color(ICE, opacity))
		if not reduced and index in [2, 4, 6]:
			var branch := node + cross * (0.13 if zigzag > 0.0 else -0.16) + direction * 0.15
			_brush(node, branch, 0.026, 0.001, 0.45, Color(TEAL, opacity))
		last = node


func _focus(view: StarterEncounter.View) -> void:
	for figure: StarterEncounter.Fighter in view.others:
		if figure.id != view.selected:
			continue
		var at := trial.to_site(figure.at)
		for side: float in [-1.0, 1.0]:
			var mark := at + Vector2(0.31 * side, 0.12)
			_fleck(mark, Vector2(-side, 0.23), 0.15, 0.055, 0.09, Color(TEAL, 0.88))


func _vault(view: StarterEncounter.View, delta: float) -> void:
	_land_age += delta
	if view.vault_progress >= 0.0:
		var swing := sin(view.vault_progress * PI)
		for index: int in 4:
			var at := _vault_position + _vault_direction * float(index) * 0.18
			_fleck(at, _vault_direction.rotated((index % 2 - 0.5) * 0.44), 0.43 * swing,
				0.08, 0.18 + swing * 0.36, Color(TEAL, 0.62 * swing))
	elif _land_age < 0.25:
		for side: float in [-1.0, 1.0]:
			var ray := _vault_direction.rotated(side * 0.8)
			_fleck(_vault_position + ray * (_land_age * 1.6 + 0.12), ray, 0.25, 0.072, 0.142, Color(AMBER, 1.0 - _land_age * 4.0))


func _impact(event: Impact, reduced: bool) -> void:
	var duration := 0.57 if event.defeat else 0.29
	var time := event.elapsed / duration
	var axis := event.direction if event.direction.length_squared() > 0.1 else Vector2.DOWN
	var opacity := 1.0 - smoothstep(0.20, 1.0, time)
	var ink := COPPER
	var count := 5 if reduced else 8
	var at := event.point
	var height := 0.52 if not event.player else 0.36
	match event.family:
		&"W01": ink = AMBER
		&"W02":
			ink = ICE
			count = 3 if reduced else 5
		&"W03", StarterCombatRules.HARMONIC_BURST: ink = VIOLET
		StarterCombatRules.SIPHON: ink = TEAL
		&"R01.bleed": return
		&"R02.lightning", &"RP03.storm_relay", &"RP01.thunder_rupture": ink = ICE
	if event.defeat:
		height *= 0.52
	for index: int in count:
		var bend := (float(index) - (count - 1.0) * 0.5) * (0.37 if not event.defeat else 0.67)
		var ray := axis.rotated(bend + sin(event.tick * 1.28 + index * 3.0) * 0.16)
		var reach := (0.16 + time * (0.53 if event.defeat else 0.42)) * (0.43 + absf(sin(index * 3.3 + 1.0)) * 0.57)
		var start := at + ray * reach
		var ink_height := height + sin(float(index) * 1.47) * 0.13 + sin(time * PI) * (0.18 if event.defeat else 0.09)
		_fleck(start, ray, 0.36 * opacity, 0.094 * opacity, ink_height, Color(ink, opacity))
		if index % 2 == 0 and time < 0.42:
			_fleck(start + ray.orthogonal() * 0.044, ray, 0.21 * opacity, 0.033, ink_height + 0.025, Color(ICE, opacity))


func _crescent(at: Vector2, radius: float, angle: float, sweep: float, width: float,
		height: float, color: Color) -> void:
	var previous := Vector2.from_angle(angle)
	var outside := at + previous * radius
	var inside := outside
	for index: int in range(1, 13):
		var t := float(index) / 12.0
		var ray := Vector2.from_angle(angle + sweep * t)
		var outer := at + ray * radius
		var inner := outer - ray * (width * sin(t * PI) * (0.53 + t * 0.47))
		_tri(inside, outside, outer, height, color)
		_tri(inside, outer, inner, height, color)
		outside = outer
		inside = inner


func _fleck(at: Vector2, axis: Vector2, length_at: float, width: float, height: float, ink: Color) -> void:
	var head := at + axis * length_at
	var edge := axis.orthogonal() * width
	_tri(at - edge * 0.44, at + edge, head, height, ink)
	_tri(at - edge * 0.44, head, at - axis * length_at * 0.28, height, ink)


func _brush(a: Vector2, b: Vector2, start: float, end: float, height: float, ink: Color) -> void:
	var side := (b - a).normalized().orthogonal()
	_tri(a + side * start, a - side * start, b - side * end, height, ink)
	_tri(a + side * start, b - side * end, b + side * end, height, ink)


func _tongue(start: Vector2, finish: Vector2, width: float, height: float, color: Color) -> void:
	var axis := (finish - start).normalized()
	var base := start.lerp(finish, 0.41)
	var a := Site.world(start, 0.072)
	var b := Site.world(base + axis.orthogonal() * width, height * 0.58)
	var c := Site.world(finish, height)
	var d := Site.world(base - axis.orthogonal() * width, height * 0.43)
	_vertices.append_array(PackedVector3Array([a, b, c, a, c, d]))
	for i: int in 6:
		_pigments.append(color)


func _tri(a: Vector2, b: Vector2, c: Vector2, height: float, ink: Color) -> void:
	_vertices.append(Site.world(a, height))
	_vertices.append(Site.world(b, height))
	_vertices.append(Site.world(c, height))
	_pigments.append(ink)
	_pigments.append(ink)
	_pigments.append(ink)
