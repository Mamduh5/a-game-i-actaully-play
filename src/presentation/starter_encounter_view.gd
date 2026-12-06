class_name StarterEncounterView
extends Node2D
## The projection contains only the actors and cues this player can see.

const INK := Color("#e6ece6")
const WALL := Color("#75887f")
const PLAYER := Color("#9dd8bc")
const ENEMY := Color("#df9a84")
const THREAT := Color("#ff9f76")
const POWER := Color("#b9aae9")

var outline_only := false
var _cells: Array[Vector2i] = []
var _cell_size := float(WorldTopology.MODULE_SIZE)
var _edges: Array[RealmOutline.Edge] = []
var _solids: Array[Vector3] = []
var _passage: Vector2
var _goal: Vector2
var _view: StarterEncounter.View
var _cues := StarterCombatCues.new()


func _ready() -> void:
	add_child(_cues)


func prepare(cells: Array[Vector2i], geometry: RealmGeometry, solids: Array[StringName],
		passage: Vector2, goal: Vector2) -> void:
	var edges := section_edges(cells, geometry)
	prepare_floor(cells, edges, passage, goal)
	for id: StringName in solids:
		var at := geometry.circle_center(id, 0)
		_solids.append(Vector3(at.x, at.y, geometry.circle_radius(id, 0)))


func prepare_floor(cells: Array[Vector2i], edges: Array[RealmOutline.Edge], passage: Vector2, goal: Vector2,
		cell_size: float = WorldTopology.MODULE_SIZE) -> void:
	_cell_size = cell_size
	_cells = cells.duplicate()
	_edges = edges.duplicate()
	_cues.set_terrain(_edges)
	_solids.clear()
	_passage = passage
	_goal = goal
	queue_redraw()


static func section_edges(cells: Array[Vector2i], geometry: RealmGeometry) -> Array[RealmOutline.Edge]:
	var edges: Array[RealmOutline.Edge] = []
	if cells.is_empty():
		return edges
	var tile := float(WorldTopology.MODULE_SIZE)
	var covered := Rect2(Vector2(cells[0]) * tile, Vector2.ONE * tile)
	for cell: Vector2i in cells:
		covered = covered.merge(Rect2(Vector2(cell) * tile, Vector2.ONE * tile))
	covered = covered.grow(0.1)
	for edge: RealmOutline.Edge in geometry.segments(WorldExploration.BLOCKER):
		var first := _point(edge.first)
		var last := _point(edge.last)
		if covered.has_point(first) and covered.has_point(last):
			edges.append(edge)
	return edges


func display(view: StarterEncounter.View) -> void:
	_view = view
	_cues.present(view.cues, view.tick, outline_only)
	queue_redraw()


func world_from_viewport(point: Vector2) -> RealmSweep.Point:
	var world := get_global_transform_with_canvas().affine_inverse() * point
	return RealmSweep.Point.new(world.x, world.y)


func _draw() -> void:
	var size := _cell_size
	for cell: Vector2i in _cells:
		var at := Vector2(cell) * size
		draw_rect(Rect2(at, Vector2.ONE * size), Color("#30403e"))
		const GRID := float(WorldTopology.MODULE_SIZE) / 8.0
		for line: int in range(1, ceili(size / GRID)):
			var distance := line * GRID
			draw_line(at + Vector2(distance, 0), at + Vector2(distance, size), Color("#384946"), 0.65)
			draw_line(at + Vector2(0, distance), at + Vector2(size, distance), Color("#384946"), 0.65)
	for edge: RealmOutline.Edge in _edges:
		draw_line(_point(edge.first), _point(edge.last), WALL, 3.0, true)
	for rock: Vector3 in _solids:
		draw_circle(Vector2(rock.x, rock.y), rock.z, Color("#667069"), true, -1.0, true)
		draw_arc(Vector2(rock.x, rock.y), rock.z, 0, TAU, 28, WALL, 1.5, true)
	draw_polyline(PackedVector2Array([_passage - Vector2(6, 5), _passage, _passage - Vector2(6, -5)]),
		Color(PLAYER, 0.62), 2.0, true)
	draw_arc(_goal, 16.0, 0, TAU, 32, Color(PLAYER, 0.6), 1.4, true)
	draw_circle(_goal, 3.5, PLAYER, true, -1.0, true)
	if _view == null:
		return
	if _view.gateway != null:
		var gate := _point(_view.gateway)
		draw_arc(gate, 18.0, 0.0, TAU, 32, POWER, 2.5, true)
		_diamond(gate, 6.0, POWER)
	for mark: RunObservatoryGateway.Mark in _view.observatory:
		_draw_observatory_mark(mark)
	for warning: WorldEnemy.Threat in _view.threats:
		var at := _point(warning.center)
		var progress := clampf(float(_view.tick - warning.start_tick) / (warning.impact_tick - warning.start_tick), 0, 1)
		if warning.origin != null:
			_draw_directional_warning(_point(warning.origin), at, warning.radius, progress)
			continue
		if not outline_only:
			draw_circle(at, warning.radius, Color(THREAT, 0.20), true, -1.0, true)
		draw_arc(at, warning.radius, 0.0, TAU, 48, Color(THREAT, 0.70), 1.4, true)
		draw_arc(at, warning.radius + 2.0, -PI / 2.0, -PI / 2.0 + TAU * progress, 40, THREAT, 3.0, true)
	for link: Array in _view.tethers:
		draw_line(_point(link[0]), _point(link[1]), POWER, 3.0, true)
	for mine: RealmSweep.Point in _view.mines:
		_diamond(_point(mine), 7.0, POWER)
	for familiar: RealmSweep.Point in _view.familiars:
		_diamond(_point(familiar), 7.0, Color("#d5d6a0"))
	for dart: RealmSweep.Point in _view.darts:
		draw_circle(_point(dart), 3.0, Color("#d5d6a0"), true, -1.0, true)
	for lance: RealmSweep.Point in _view.lances:
		_diamond(_point(lance), 4.0, Color("#8bb6fb"))
	var ally_visible := false
	for unit: StarterEncounter.Fighter in _view.others:
		_draw_fighter(unit, unit.id == _view.selected)
		ally_visible = ally_visible or not unit.enemy
	_draw_fighter(_view.player, false)
	if ally_visible:
		var at := _point(_view.player.at)
		draw_line(at + Vector2(-5, 4), at + Vector2(0, 8), INK, 1.5, true)
		draw_line(at + Vector2(0, 8), at + Vector2(5, 4), INK, 1.5, true)
	if _view.barrier != null and _view.barrier.sign_value > 0:
		draw_arc(_point(_view.player.at), _view.player.radius + 2.0, 0, TAU, 34, Color("#7fcfe2"), 2.4, true)


func _draw_observatory_mark(mark: RunObservatoryGateway.Mark) -> void:
	var at := _point(mark.position)
	match mark.id:
		RunObservatoryGateway.INSCRIPTION:
			draw_rect(Rect2(at - Vector2(7, 9), Vector2(14, 18)), INK, false, 1.4)
			for offset: float in [-4.0, 0.0, 4.0]:
				draw_line(at + Vector2(-4, offset), at + Vector2(4, offset), INK, 1.15, true)
		RunObservatoryGateway.GATE:
			draw_arc(at, 18.0, 0.0, TAU, 32, POWER, 2.5, true)
			_diamond(at, 6.0, POWER)
		_:
			var direction := Vector2(mark.direction)
			draw_circle(at, 9.0, WALL)
			draw_line(at - direction * 5.0, at + direction * 13.0, INK, 2.5, true)
			var tip := at + direction * 15.0
			draw_polyline(PackedVector2Array([tip - direction.rotated(0.6) * 6.0, tip,
				tip - direction.rotated(-0.6) * 6.0]), INK, 2.0, true)


func _draw_wildborn_biter(at: Vector2, radius: float, color: Color, elite: bool) -> void:
	var ears := -1.18 if elite else -0.92
	var outline := PackedVector2Array([
		at + Vector2(-0.90, ears) * radius, at + Vector2(-0.20, -0.65) * radius,
		at + Vector2(0.20, -0.65) * radius, at + Vector2(0.90, ears) * radius,
		at + Vector2(0.85, 0.40) * radius, at + Vector2(0.0, 0.94) * radius,
		at + Vector2(-0.85, 0.40) * radius,
	])
	if not outline_only:
		draw_colored_polygon(outline, color)
	outline.append(outline[0])
	draw_polyline(outline, INK if elite else color, 1.4, true)
	var muzzle := at + Vector2(0, radius * 0.42)
	_diamond(muzzle, radius * 0.29, Color("#744f48"))


func _draw_directional_warning(from: Vector2, to: Vector2, radius: float, progress: float) -> void:
	var normal := (to - from).normalized().orthogonal() * radius
	if not outline_only:
		var wash := Color(THREAT, 0.2)
		draw_line(from, to, wash, radius * 2.0, true)
		draw_circle(from, radius, wash, true, -1.0, true)
		draw_circle(to, radius, wash, true, -1.0, true)
	draw_line(from + normal, to + normal, THREAT, 1.5, true)
	draw_line(from - normal, to - normal, THREAT, 1.5, true)
	draw_line(from, from.lerp(to, progress), THREAT, 2.2, true)


func _draw_pouncer(unit: StarterEncounter.Fighter, at: Vector2, color: Color) -> void:
	var height := 1.0
	for warning: WorldEnemy.Threat in _view.threats:
		if warning.origin != null and warning.origin.x == unit.at.x and warning.origin.y == unit.at.y:
			height = 0.55
			break
	var scale_by := Vector2(unit.radius, unit.radius * height)
	var ring := PackedVector2Array([
		at + Vector2(-1.04, -0.53) * scale_by, at + Vector2(-0.62, -0.9) * scale_by,
		at + Vector2(0.62, -0.9) * scale_by, at + Vector2(1.04, -0.53) * scale_by,
		at + Vector2(0.73, 0.56) * scale_by, at + Vector2(0.0, 0.93) * scale_by,
		at + Vector2(-0.73, 0.56) * scale_by,
	])
	if not outline_only:
		draw_colored_polygon(ring, color)
	ring.append(ring[0])
	draw_polyline(ring, INK if unit.id == WildbornPounces.DREADSTALKER else color, 1.6, true)


func _draw_fighter(unit: StarterEncounter.Fighter, selected: bool) -> void:
	var at := _point(unit.at)
	var color := ENEMY if unit.enemy else PLAYER
	if unit.hp.sign_value <= 0:
		color = Color("#778780")
	draw_circle(at + Vector2(0, 2), unit.radius + 1.5, Color("#202d2c"), true, -1.0, true)
	if unit.id in WildbornBites.PACK:
		_draw_wildborn_biter(at, unit.radius, color, unit.id == WildbornBites.RAZOR)
	elif unit.id in WildbornPounces.PAIR:
		_draw_pouncer(unit, at, color)
	else:
		draw_circle(at, unit.radius, color, not outline_only, -1.0 if not outline_only else 2.0, true)
		_diamond(at, unit.radius * 0.55, Color("#3d514c") if not unit.enemy else Color("#744f48"))
	if unit.id in WildbornQuills.PAIR:
		var raised := _view.threats.any(func(tell: WorldEnemy.Threat) -> bool:
			return tell.origin != null and tell.origin.x == unit.at.x and tell.origin.y == unit.at.y)
		var length := unit.radius + (7.0 if raised else 3.0)
		var ink := INK if unit.id == WildbornQuills.QUILLSTORM else THREAT
		for index: int in range(-2, 3):
			var ray := Vector2.from_angle(float(index) * 0.56 - PI * 0.5)
			draw_line(at + ray * unit.radius * 0.65, at + ray * length, ink, 1.8, true)
	if selected:
		draw_arc(at, unit.radius + 3.0, 0, TAU, 32, INK, 1.4, true)
	if unit.chilled:
		var marker := at + Vector2(unit.radius + 6.0, -unit.radius * 0.45)
		for direction: int in 3:
			var tip := Vector2.from_angle(float(direction) * PI / 3.0) * 4.5
			draw_line(marker - tip, marker + tip, Color("#b0e9ff"), 1.6, true)
	if unit.enemy:
		return
	var fraction := _health_fraction(unit.hp, unit.maximum)
	var label := Rect2(at - Vector2(unit.radius, unit.radius + 8.0), Vector2(unit.radius * 2.0, 3.0))
	draw_rect(label, Color("#202d2c"))
	draw_rect(Rect2(label.position, Vector2(label.size.x * fraction, 3.0)), color)


static func _health_fraction(hp: Quantity, maximum: Quantity) -> float:
	if hp.sign_value <= 0 or maximum.sign_value <= 0:
		return 0.0
	if hp.compare(maximum) >= 0:
		return 1.0
	var bounds := Quantity.outward_ratio(hp, maximum, 4)
	return float(bounds[0].native_at_scale(4)) / 10000.0 if not bounds.is_empty() else 0.0


func _diamond(at: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at + Vector2.UP * radius, at + Vector2.RIGHT * radius,
		at + Vector2.DOWN * radius, at + Vector2.LEFT * radius,
	]), color)


static func _point(point: RealmSweep.Point) -> Vector2:
	return Vector2(point.x, point.y)
