class_name DisclosedTerrain
extends RefCounted
## Project static blocker segments onto the union of explored cells.


static func edges(terrain: Array[RealmOutline.Edge], cells: Array[Vector2i]) -> Array[RealmOutline.Edge]:
	var result: Array[RealmOutline.Edge] = []
	var size := float(WorldExploration.EXPLORATION_CELL)
	for edge: RealmOutline.Edge in terrain:
		var covered: Array[PackedFloat64Array] = []
		var lower := Vector2i(ceili(minf(edge.first.x, edge.last.x) / size) - 1,
			ceili(minf(edge.first.y, edge.last.y) / size) - 1)
		var upper := Vector2i(floori(maxf(edge.first.x, edge.last.x) / size),
			floori(maxf(edge.first.y, edge.last.y) / size))
		for cell: Vector2i in cells:
			if cell.x < lower.x or cell.x > upper.x or cell.y < lower.y or cell.y > upper.y:
				continue
			var interval := _clip(edge, cell)
			if not interval.is_empty():
				covered.append(interval)
		if covered.is_empty():
			continue
		covered.sort_custom(func(left: PackedFloat64Array, right: PackedFloat64Array) -> bool:
			return left[0] < right[0])
		var first: float = covered[0][0]
		var last: float = covered[0][1]
		for index: int in range(1, covered.size()):
			var span := covered[index]
			if span[0] > last:
				result.append(_fragment(edge, first, last))
				first = span[0]
				last = span[1]
			else:
				last = maxf(last, span[1])
		result.append(_fragment(edge, first, last))
	return result


static func _clip(edge: RealmOutline.Edge, cell: Vector2i) -> PackedFloat64Array:
	var size := float(WorldExploration.EXPLORATION_CELL)
	var start := 0.0
	var finish := 1.0
	var origin := PackedFloat64Array([edge.first.x, edge.first.y])
	var delta := PackedFloat64Array([edge.last.x - edge.first.x, edge.last.y - edge.first.y])
	for axis: int in 2:
		var lower: float = cell[axis] * size
		var upper := lower + size
		if delta[axis] == 0.0:
			if origin[axis] < lower or origin[axis] > upper:
				return PackedFloat64Array()
			continue
		var enter: float = (lower - origin[axis]) / delta[axis]
		var leave: float = (upper - origin[axis]) / delta[axis]
		start = maxf(start, minf(enter, leave))
		finish = minf(finish, maxf(enter, leave))
	if start >= finish:
		return PackedFloat64Array()
	return PackedFloat64Array([start, finish])


static func _fragment(edge: RealmOutline.Edge, start: float, finish: float) -> RealmOutline.Edge:
	var part := RealmOutline.Edge.new()
	part.first = _point(edge, start)
	part.last = _point(edge, finish)
	return part


static func _point(edge: RealmOutline.Edge, at: float) -> RealmSweep.Point:
	if at == 0.0:
		return PlayerControlState.copy_point(edge.first)
	if at == 1.0:
		return PlayerControlState.copy_point(edge.last)
	return RealmSweep.Point.new(lerpf(edge.first.x, edge.last.x, at), lerpf(edge.first.y, edge.last.y, at))
