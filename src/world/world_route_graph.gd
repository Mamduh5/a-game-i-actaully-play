class_name WorldRouteGraph
extends RefCounted
## Realm-local waypoints certified against the authoritative blocker revision.

const CELLS_PER_MODULE := 8
const SPACING := float(WorldTopology.MODULE_SIZE) / CELLS_PER_MODULE
const MID := CELLS_PER_MODULE >> 1
const STEP := [Vector2i.RIGHT, Vector2i.DOWN]

class Link:
	var start: Vector2i
	var finish: Vector2i
	var bounds: RealmBounds

class Motion:
	var starts: Array[RealmSweep.Point]
	var finishes: Array[RealmSweep.Point]
	var combined_radii: PackedFloat64Array
	var certifier := RealmCircleTime.new()

	func clears(first: RealmSweep.Point, last: RealmSweep.Point) -> bool:
		for slot: int in starts.size():
			var proof := certifier.measure_segment(starts[slot], finishes[slot], combined_radii[slot], first, last)
			if proof == null or proof.outcome != RealmCircleTime.Result.MISS:
				return false
		return true

var _realm: StringName
var _radius: float
var _mask: int
var _revision := -1
var _centers: Dictionary[StringName, Vector2i] = {}
var _points: Dictionary[Vector2i, RealmSweep.Point] = {}
var _outgoing: Dictionary[Vector2i, Array] = {}
var _links: Array[Link] = []
var _clear: Dictionary[int, bool] = {}
var _critical: Array[StringName] = []
var _approaches: Dictionary[StringName, RealmSweep.Point] = {}


static func create(layout: WorldTopology, geometry: RealmGeometry, mask: int, radius: float,
		require_critical_routes: bool = true) -> WorldRouteGraph:
	if layout == null or geometry == null or geometry.realm_id != layout.realm or mask <= 0 or not is_finite(radius) or radius <= 0:
		return null
	var graph := WorldRouteGraph.new()
	graph._realm = layout.realm
	graph._radius = radius
	graph._mask = mask
	var modules: Array[Dictionary] = layout.manifest()["modules"]
	for module: Dictionary in modules:
		graph._add_module(module["id"], module["cell"])
	for module: Dictionary in modules:
		var id: StringName = module["id"]
		for neighbor: StringName in module["neighbors"]:
			if String(id) < String(neighbor):
				graph._add_seam(id, neighbor)
	if layout.realm == WorldTopology.OVERWORLD:
		graph._critical.assign(WorldTopology.ANCHORS)
		graph._critical.append(WorldTopology.GATEWAY)
	else:
		graph._critical = [WorldTopology.ENTRY, WorldTopology.RETURN_EXIT]
	graph._refresh(geometry)
	return graph if not require_critical_routes or graph._connected(geometry, graph._clear) else null


func route(geometry: RealmGeometry, origin: StringName, destination: StringName) -> Array[RealmSweep.Point]:
	if geometry == null or geometry.realm_id != _realm or not _centers.has(origin) or not _centers.has(destination):
		return []
	if _revision != geometry.compatible_revision(_mask):
		_refresh(geometry)
	var start := _centers[origin]
	var finish := _centers[destination]
	if start == finish and not _sweep_clear(geometry, _points[start], _points[start]):
		return []
	var previous := _flood(start, _clear, finish)
	if not previous.has(finish):
		return []
	var result: Array[RealmSweep.Point] = []
	var cell := finish
	while cell != start:
		result.append(_point_copy(cell))
		cell = previous[cell]
	result.append(_point_copy(start))
	result.reverse()
	return result


## Find the next reachable waypoint to a known position. Both arbitrary
## endpoints must connect to the same physically supported route.
func waypoint(geometry: RealmGeometry, origin: RealmSweep.Point, destination: RealmSweep.Point) -> RealmSweep.Point:
	if geometry == null or geometry.realm_id != _realm or not _local_point(origin) or not _local_point(destination):
		return null
	if _sweep_clear(geometry, origin, destination):
		return RealmSweep.Point.new(destination.x, destination.y)
	if _revision != geometry.compatible_revision(_mask):
		_refresh(geometry)
	var starts := _connections(geometry, origin)
	var ends := _connections(geometry, destination)
	var previous: Dictionary[Vector2i, Vector2i] = {}
	var queue: Array[Vector2i] = []
	for start: Vector2i in starts:
		queue.append(start)
		previous[start] = start
	var index := 0
	while index < queue.size():
		var cell := queue[index]
		index += 1
		if cell in ends:
			while previous[cell] != cell and not _sweep_clear(geometry, origin, _points[cell]):
				cell = previous[cell]
			return _point_copy(cell)
		for edge: int in _outgoing[cell]:
			if not _clear[edge]:
				continue
			var link := _links[edge]
			var adjoining := link.finish if link.start == cell else link.start
			if not previous.has(adjoining):
				previous[adjoining] = cell
				queue.append(adjoining)
	return null


func _connections(geometry: RealmGeometry, point: RealmSweep.Point) -> Array[Vector2i]:
	var connected: Array[Vector2i] = []
	var base := _module_base(point)
	for y: int in range(1, CELLS_PER_MODULE):
		for x: int in range(1, CELLS_PER_MODULE):
			var cell := base + Vector2i(x, y)
			if _points.has(cell) and _sweep_clear(geometry, point, _points[cell]):
				connected.append(cell)
	connected.sort_custom(func(first: Vector2i, second: Vector2i) -> bool:
		var nearer := _distance(point, _points[first])
		var farther := _distance(point, _points[second])
		if nearer == farther:
			return first.x < second.x if first.y == second.y else first.y < second.y
		return nearer < farther)
	return connected


func reserve_approach(geometry: RealmGeometry, id: StringName, point: RealmSweep.Point,
		exclusive: bool = false) -> bool:
	if (geometry == null or geometry.realm_id != _realm or id.is_empty() or point == null
			or (exclusive and _approaches.has(id))
			or not is_finite(point.x) or not is_finite(point.y) or absf(point.x) > 1000000 or absf(point.y) > 1000000):
		return false
	if _revision != geometry.compatible_revision(_mask):
		_refresh(geometry)
	var reached := _flood(_centers[_critical[0]], _clear)
	if not _approachable(geometry, reached, point):
		return false
	_approaches[id] = RealmSweep.Point.new(point.x, point.y)
	return true


## Check an escape using a distance budget from the run's voluntary speed
## and warning duration. The actor's entire footprint must clear the hazard.
func can_escape(geometry: RealmGeometry, origin: RealmSweep.Point, center: RealmSweep.Point,
		radius: float, travel_budget: float) -> bool:
	if (geometry == null or geometry.realm_id != _realm or not _local_point(origin) or not _local_point(center)
			or not is_finite(radius) or radius <= 0.0 or not is_finite(travel_budget) or travel_budget < 0.0):
		return false
	if _distance(origin, center) > radius + _radius:
		return true
	if _revision != geometry.compatible_revision(_mask):
		_refresh(geometry)
	var distances: Dictionary[Vector2i, float] = {}
	var queue: Array[Vector2i] = []
	var base := _module_base(origin)
	for y: int in range(1, CELLS_PER_MODULE):
		for x: int in range(1, CELLS_PER_MODULE):
			var cell := base + Vector2i(x, y)
			var point: RealmSweep.Point = _points.get(cell)
			if point == null:
				continue
			var distance := _distance(origin, point)
			if distance <= travel_budget and _sweep_clear(geometry, origin, point):
				distances[cell] = distance
				queue.append(cell)
	var cursor := 0
	while cursor < queue.size():
		var cell := queue[cursor]
		cursor += 1
		var point := _points[cell]
		if _distance(point, center) > radius + _radius:
			return true
		for index: int in _outgoing[cell]:
			if not _clear[index]:
				continue
			var link := _links[index]
			var other := link.finish if link.start == cell else link.start
			var distance := distances[cell] + _distance(point, _points[other])
			if distance <= travel_budget and distance < float(distances.get(other, INF)):
				distances[other] = distance
				queue.append(other)
	return false


func release_approach(id: StringName) -> bool:
	return _approaches.erase(id)


## Keep a certified route throughout the swept motion. The swept footprint
## grows monotonically with the prefix, so refinement can only shorten it.
func limit_motion(geometry: RealmGeometry, starts: Array[RealmSweep.Point],
		finishes: Array[RealmSweep.Point], radius: float) -> Array[RealmSweep.Point]:
	var radii := PackedFloat64Array()
	radii.resize(starts.size())
	radii.fill(radius)
	var full := motion_bounds(starts, finishes, radii)
	if full == null:
		return []
	var changed := _motion_links(geometry, full)
	var motion := _motion(starts, finishes, radii)
	if _motion_connected(geometry, motion, changed):
		return finishes
	motion.finishes = starts
	if not _motion_connected(geometry, motion, changed):
		return []
	var last := starts
	var lower := 0.0
	var upper := 1.0
	for step: int in 24:
		var fraction := (lower + upper) * 0.5
		var prefix: Array[RealmSweep.Point] = []
		for slot: int in starts.size():
			prefix.append(RealmSweep.Point.new(lerpf(starts[slot].x, finishes[slot].x, fraction),
				lerpf(starts[slot].y, finishes[slot].y, fraction)))
		motion.finishes = prefix
		if _motion_connected(geometry, motion, changed):
			last = prefix
			lower = fraction
		else:
			upper = fraction
	return last


## A critical route and every reserved approach must survive the whole
## combination of swept footprints, including where separate paths converge.
func preserves_motion(geometry: RealmGeometry, starts: Array[RealmSweep.Point],
		finishes: Array[RealmSweep.Point], radii: PackedFloat64Array) -> bool:
	var full := motion_bounds(starts, finishes, radii)
	return (geometry != null and geometry.realm_id == _realm and full != null
		and _motion_connected(geometry, _motion(starts, finishes, radii), _motion_links(geometry, full)))


func _motion(starts: Array[RealmSweep.Point], finishes: Array[RealmSweep.Point],
		radii: PackedFloat64Array) -> Motion:
	var scratch := PackedByteArray()
	scratch.resize(8)
	var motion := Motion.new()
	motion.starts = starts
	motion.finishes = finishes
	for radius: float in radii:
		motion.combined_radii.append(RealmBounds.adjacent(radius + _radius, true, scratch))
	return motion


func _motion_links(geometry: RealmGeometry, full: RealmBounds) -> Array[int]:
	if _revision != geometry.compatible_revision(_mask):
		_refresh(geometry)
	var changed: Array[int] = []
	for index: int in _links.size():
		if _clear[index] and _links[index].bounds.overlaps(full):
			changed.append(index)
	return changed


static func footprint_bounds(starts: Array[RealmSweep.Point], finishes: Array[RealmSweep.Point],
		radius: float) -> RealmBounds:
	var radii := PackedFloat64Array()
	radii.resize(starts.size())
	radii.fill(radius)
	return motion_bounds(starts, finishes, radii)


static func motion_bounds(starts: Array[RealmSweep.Point], finishes: Array[RealmSweep.Point],
		radii: PackedFloat64Array) -> RealmBounds:
	if starts.is_empty() or starts.size() != finishes.size() or starts.size() != radii.size():
		return null
	var west := INF
	var north := INF
	var east := -INF
	var south := -INF
	for slot: int in starts.size():
		if starts[slot] == null or finishes[slot] == null:
			return null
		var bounds := RealmBounds.from_sweep(starts[slot].x, starts[slot].y,
			finishes[slot].x, finishes[slot].y, radii[slot])
		if bounds == null:
			return null
		west = minf(west, bounds.west)
		north = minf(north, bounds.north)
		east = maxf(east, bounds.east)
		south = maxf(south, bounds.south)
	return RealmBounds.from_edges(west, north, east, south)


func _motion_connected(geometry: RealmGeometry, motion: Motion, changed: Array[int]) -> bool:
	var clear := _clear.duplicate()
	for index: int in changed:
		var link := _links[index]
		if not motion.clears(_points[link.start], _points[link.finish]):
			clear[index] = false
	return _connected(geometry, clear, motion)


## The draft changes one obstacle footprint. Unaffected links retain their
## proofs. Geometry and routes publish together only if the draft passes.
func settle(geometry: RealmGeometry, draft: RealmGeometry, footprint: RealmBounds,
		occupied: Array[RealmSweep.Point] = [], commit: Callable = Callable(), preview: bool = false) -> bool:
	if (geometry == null or draft == null or footprint == null or geometry.realm_id != _realm
			or draft.realm_id != _realm or draft.revision <= geometry.revision):
		return false
	if _revision != geometry.compatible_revision(_mask):
		_refresh(geometry)
	var clear := _clear.duplicate()
	for index: int in _links.size():
		var link := _links[index]
		if link.bounds.overlaps(footprint):
			clear[index] = _sweep_clear(draft, _points[link.start], _points[link.finish])
	if not _connected(draft, clear):
		return false
	if not occupied.is_empty():
		var reached := _flood(_centers[_critical[0]], clear)
		for point: RealmSweep.Point in occupied:
			if not _approachable(draft, reached, point):
				return false
	if preview:
		return true
	if commit.is_valid() and not commit.call():
		return false
	geometry.adopt(draft)
	_clear = clear
	_revision = geometry.compatible_revision(_mask)
	return true


func _add_module(id: StringName, tile: Vector2i) -> void:
	var base := tile * CELLS_PER_MODULE
	_centers[id] = base + Vector2i(MID, MID)
	for y: int in range(1, CELLS_PER_MODULE):
		for x: int in range(1, CELLS_PER_MODULE):
			var cell := base + Vector2i(x, y)
			_points[cell] = RealmSweep.Point.new(cell.x * SPACING, cell.y * SPACING)
			_outgoing[cell] = []
	for y: int in range(1, CELLS_PER_MODULE):
		for x: int in range(1, CELLS_PER_MODULE):
			for direction: Vector2i in STEP:
				var next := Vector2i(x, y) + direction
				if next.x < CELLS_PER_MODULE and next.y < CELLS_PER_MODULE:
					_add_link(base + Vector2i(x, y), base + next)


func _add_seam(first: StringName, second: StringName) -> void:
	var origin := _centers[first]
	var destination := _centers[second]
	var axis := (destination - origin).sign()
	_add_link(origin + axis * (MID - 1), destination - axis * (MID - 1))


func _add_link(start: Vector2i, finish: Vector2i) -> void:
	var link := Link.new()
	link.start = start
	link.finish = finish
	var first := _points[start]
	var last := _points[finish]
	link.bounds = RealmBounds.from_sweep(first.x, first.y, last.x, last.y, _radius)
	_outgoing[start].append(_links.size())
	_outgoing[finish].append(_links.size())
	_links.append(link)


func _refresh(geometry: RealmGeometry) -> void:
	for index: int in _links.size():
		var link := _links[index]
		_clear[index] = _sweep_clear(geometry, _points[link.start], _points[link.finish])
	_revision = geometry.compatible_revision(_mask)


func _sweep_clear(geometry: RealmGeometry, start: RealmSweep.Point, finish: RealmSweep.Point) -> bool:
	var proof := geometry.certify_frozen_path(_realm, start, finish, _radius, _mask)
	return proof != null and proof.unresolved.is_empty() and proof.contacts.is_empty()


func _connected(geometry: RealmGeometry, clear: Dictionary[int, bool], motion: Motion = null) -> bool:
	var visited := _flood(_centers[_critical[0]], clear)
	for id: StringName in _critical:
		if not visited.has(_centers[id]):
			return false
	for point: RealmSweep.Point in _approaches.values():
		if not _approachable(geometry, visited, point, motion):
			return false
	return true


func _approachable(geometry: RealmGeometry, reached: Dictionary[Vector2i, Vector2i],
		point: RealmSweep.Point, motion: Motion = null) -> bool:
	var base := _module_base(point)
	for y: int in range(1, CELLS_PER_MODULE):
		for x: int in range(1, CELLS_PER_MODULE):
			var cell := base + Vector2i(x, y)
			if (reached.has(cell) and (motion == null or motion.clears(_points[cell], point))
					and _sweep_clear(geometry, _points[cell], point)):
				return true
	return false


func _flood(start: Vector2i, clear: Dictionary[int, bool], finish: Vector2i = Vector2i(0, 0)) -> Dictionary[Vector2i, Vector2i]:
	var previous: Dictionary[Vector2i, Vector2i] = {start: start}
	var queue: Array[Vector2i] = [start]
	var index := 0
	while index < queue.size() and not previous.has(finish):
		var current := queue[index]
		index += 1
		for candidate: int in _outgoing[current]:
			if not clear[candidate]:
				continue
			var link := _links[candidate]
			var next := link.finish if link.start == current else link.start
			if not previous.has(next):
				previous[next] = current
				queue.append(next)
	return previous


func _point_copy(cell: Vector2i) -> RealmSweep.Point:
	var point := _points[cell]
	return RealmSweep.Point.new(point.x, point.y)


static func _module_base(point: RealmSweep.Point) -> Vector2i:
	return Vector2i(floori(point.x / WorldTopology.MODULE_SIZE),
		floori(point.y / WorldTopology.MODULE_SIZE)) * CELLS_PER_MODULE


static func _local_point(point: RealmSweep.Point) -> bool:
	return (point != null and is_finite(point.x) and is_finite(point.y)
		and absf(point.x) <= 1000000.0 and absf(point.y) <= 1000000.0)


static func _distance(first: RealmSweep.Point, last: RealmSweep.Point) -> float:
	var dx := last.x - first.x
	var dy := last.y - first.y
	return sqrt(dx * dx + dy * dy)
