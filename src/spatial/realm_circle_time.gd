class_name RealmCircleTime
extends RefCounted
## Outward binary64 bounds for a circle sweep against circles and segments.
## A caller refines unresolved or intersecting bounds before ordering events.

enum Result { MISS, HIT, UNRESOLVED }
enum Order { BEFORE, SAME, AFTER, UNRESOLVED }

const ExactContact := preload("res://src/spatial/realm_exact_contact.gd")

class Contact:
	var outcome: Result
	var earliest: float
	var latest: float
	var _exact_ratio: PackedFloat64Array
	var _path: PackedFloat64Array
	var _exact_root: ExactContact.Root

	func _init(result: Result, lower: float = 0.0, upper: float = 0.0) -> void:
		outcome = result
		earliest = lower
		latest = upper

	func copy() -> Contact:
		var result := Contact.new(outcome, earliest, latest)
		result._exact_ratio = _exact_ratio.duplicate()
		result._path = _path.duplicate()
		result._exact_root = _exact_root
		return result

	## The local sweep covers [first, last] on the same logical tick.
	func in_tick_interval(first: float, last: float) -> Contact:
		if (outcome != Result.HIT or not (0.0 <= first and first < last and last <= 1.0)
				or not (0.0 <= earliest and earliest <= latest and latest <= 1.0)):
			return null
		var root := _root()
		if root == null:
			return null
		return RealmCircleTime._bracket(ExactContact.in_interval(root, first, last), first, last)

	func order_against(other: Contact) -> Order:
		if outcome != Result.HIT or other.outcome != Result.HIT:
			return Order.UNRESOLVED
		if latest < other.earliest:
			return Order.BEFORE
		if earliest > other.latest:
			return Order.AFTER
		if earliest == latest and earliest == other.earliest and earliest == other.latest:
			return Order.SAME
		if _exact_ratio.size() == 2 and other._exact_ratio.size() == 2:
			return RealmCircleTime._order_fractions(_exact_ratio, other._exact_ratio)
		var left := _root()
		var right := other._root()
		if left == null or right == null:
			return Order.UNRESOLVED
		match left.compare(right):
			-1: return Order.BEFORE
			0: return Order.SAME
			_: return Order.AFTER

	func order_against_fraction(numerator: float, denominator: float) -> Order:
		if (outcome != Result.HIT or not is_finite(numerator) or not is_finite(denominator)
				or denominator <= 0.0 or numerator < 0.0 or numerator > denominator):
			return Order.UNRESOLVED
		var time := _root()
		if time == null:
			return Order.UNRESOLVED
		match time.compare(ExactContact.ratio(PackedFloat64Array([numerator, denominator]))):
			-1: return Order.BEFORE
			0: return Order.SAME
			_: return Order.AFTER

	func _root() -> ExactContact.Root:
		if _exact_root == null:
			if _path.size() == 10:
				_exact_root = ExactContact.path(_path)
			elif _path.size() == 9:
				_exact_root = ExactContact.segment_side(_path)
			elif _exact_ratio.size() == 2:
				_exact_root = ExactContact.ratio(_exact_ratio)
			elif earliest == latest:
				_exact_root = ExactContact.ratio(PackedFloat64Array([earliest, 1.0]))
		return _exact_root

	## Sample a moving circle against the reference disk at a previously
	## certified trigger time, including tangency and simultaneous exits.
	func disk_overlap(center: RealmSweep.Point, radius: float, start: RealmSweep.Point,
			finish: RealmSweep.Point, target_radius: float, center_end: RealmSweep.Point = null) -> Result:
		if center_end == null:
			center_end = center
		if (outcome != Result.HIT or not RealmCircleTime._finite_point(center) or not RealmCircleTime._finite_point(start)
				or not RealmCircleTime._finite_point(finish) or not RealmCircleTime._finite_point(center_end)
				or not is_finite(radius) or radius < 0.0
				or not is_finite(target_radius) or target_radius < 0.0):
			return Result.UNRESOLVED
		var time := _root()
		if time == null:
			return Result.UNRESOLVED
		var path := ExactContact.path(PackedFloat64Array([center.x, center.y, center_end.x, center_end.y,
			start.x, start.y, finish.x, finish.y, radius, target_radius]))
		return Result.HIT if time.evaluate_path(path) <= 0 else Result.MISS

class Interval:
	var lower: float
	var upper: float

	func _init(minimum: float, maximum: float) -> void:
		lower = minimum
		upper = maximum

	func is_point(value: float) -> bool:
		return lower == value and upper == value

var _bits := PackedByteArray()


func _init() -> void:
	_bits.resize(8)


func measure(start: RealmSweep.Point, finish: RealmSweep.Point, radius: float,
		target_start: RealmSweep.Point, target_finish: RealmSweep.Point, target_radius: float) -> Contact:
	if (not _finite_point(start) or not _finite_point(finish) or not _finite_point(target_start)
			or not _finite_point(target_finish) or not is_finite(radius) or not is_finite(target_radius)
			or radius < 0.0 or target_radius < 0.0):
		return Contact.new(Result.UNRESOLVED)
	var contact := _measure_intervals(start, finish, radius, target_start, target_finish, target_radius)
	if contact.outcome == Result.MISS or (contact.outcome == Result.HIT and (
			contact.latest == 0.0 or contact._exact_ratio.size() == 2)):
		return contact
	var path := PackedFloat64Array([start.x, start.y, finish.x, finish.y, target_start.x, target_start.y,
		target_finish.x, target_finish.y, radius, target_radius])
	if contact.outcome == Result.UNRESOLVED:
		return _measure_exact(ExactContact.path(path))
	contact._path = path
	return contact


## Certify minimum travel projected onto the normal at a new contact with a
## frozen circle. The contact proof must describe these same circle paths.
func certifies_circle_approach(contact: Contact, start: RealmSweep.Point, finish: RealmSweep.Point,
		radius: float, center: RealmSweep.Point, target_radius: float, minimum_distance: float) -> bool:
	if contact == null or contact.outcome != Result.HIT or contact.earliest <= 0.0:
		return false
	var elapsed := Interval.new(contact.earliest, contact.latest)
	var dx := _difference(finish.x, start.x)
	var dy := _difference(finish.y, start.y)
	var nx := _subtract(_difference(center.x, start.x), _multiply(dx, elapsed))
	var ny := _subtract(_difference(center.y, start.y), _multiply(dy, elapsed))
	var projected := _add(_multiply(dx, nx), _multiply(dy, ny))
	var travel := _multiply(projected, elapsed)
	# At the exact first contact the unnormalized normal has length r1 + r2.
	var required := _multiply(_add(_point(radius), _point(target_radius)), _point(minimum_distance))
	return required.lower > 0.0 and is_finite(travel.lower) and travel.lower >= required.upper


## Establish inward travel over the entire certified entry interval. Return
## a normal only when every possible contact lies on the same face or cap.
func segment_entry_normal(contact: Contact, start: RealmSweep.Point, finish: RealmSweep.Point,
		a: RealmSweep.Point, b: RealmSweep.Point) -> RealmSweep.Point:
	if contact == null or contact.outcome != Result.HIT or contact.earliest <= 0.0:
		return null
	var time := Interval.new(contact.earliest, contact.latest)
	var dx := _difference(finish.x, start.x)
	var dy := _difference(finish.y, start.y)
	var ex := _difference(b.x, a.x)
	var ey := _difference(b.y, a.y)
	var x := _add(_difference(start.x, a.x), _multiply(dx, time))
	var y := _add(_difference(start.y, a.y), _multiply(dy, time))
	var along := _add(_multiply(x, ex), _multiply(y, ey))
	var length_squared := _add(_square(ex), _square(ey))
	if along.upper <= 0.0:
		return _cap_entry_normal(time, start, finish, a, dx, dy)
	if along.lower >= length_squared.upper:
		return _cap_entry_normal(time, start, finish, b, dx, dy)
	if along.lower < 0.0 or along.upper > length_squared.lower:
		return null
	var side := _subtract(_multiply(ex, y), _multiply(ey, x))
	var motion := _subtract(_multiply(ex, dy), _multiply(ey, dx))
	if _multiply(side, motion).upper >= 0.0:
		return null
	var direction := 1.0 if side.upper < 0.0 else -1.0
	return _normal((a.y - b.y) * direction, (b.x - a.x) * direction)


func _cap_entry_normal(time: Interval, start: RealmSweep.Point, finish: RealmSweep.Point,
		endpoint: RealmSweep.Point, dx: Interval, dy: Interval) -> RealmSweep.Point:
	var x := _subtract(_difference(endpoint.x, start.x), _multiply(dx, time))
	var y := _subtract(_difference(endpoint.y, start.y), _multiply(dy, time))
	if _add(_multiply(x, dx), _multiply(y, dy)).lower <= 0.0:
		return null
	var sample := time.lower + (time.upper - time.lower) * 0.5
	return _normal(endpoint.x - lerpf(start.x, finish.x, sample), endpoint.y - lerpf(start.y, finish.y, sample))


static func _normal(x: float, y: float) -> RealmSweep.Point:
	var largest := maxf(absf(x), absf(y))
	if largest <= 0.0 or not is_finite(largest):
		return null
	x /= largest
	y /= largest
	var length := sqrt(x * x + y * y)
	return RealmSweep.Point.new(x / length, y / length)


func _measure_intervals(start: RealmSweep.Point, finish: RealmSweep.Point, radius: float,
		target_start: RealmSweep.Point, target_finish: RealmSweep.Point, target_radius: float) -> Contact:
	var x := _difference(start.x, target_start.x)
	var y := _difference(start.y, target_start.y)
	var r := _add(_point(radius), _point(target_radius))
	var dx := _subtract(_difference(finish.x, start.x), _difference(target_finish.x, target_start.x))
	var dy := _subtract(_difference(finish.y, start.y), _difference(target_finish.y, target_start.y))
	if dy.is_point(0.0):
		var horizontal := _axis_contact(x, dx, y, r)
		if horizontal != null:
			return horizontal
	if dx.is_point(0.0):
		var vertical := _axis_contact(y, dy, x, r)
		if vertical != null:
			return vertical
	var r_squared := _square(r)
	var separation := _subtract(_add(_square(x), _square(y)), r_squared)
	if separation.upper <= 0.0:
		return Contact.new(Result.HIT)
	if not is_finite(separation.lower) or separation.lower <= 0.0:
		return Contact.new(Result.UNRESOLVED)
	var projection := _add(_multiply(x, dx), _multiply(y, dy))
	if projection.lower >= 0.0:
		return Contact.new(Result.MISS)
	var speed_squared := _add(_square(dx), _square(dy))
	var cross := _subtract(_multiply(x, dy), _multiply(y, dx))
	var discriminant := _subtract(_multiply(speed_squared, r_squared), _square(cross))
	if discriminant.upper < 0.0:
		return Contact.new(Result.MISS)
	if projection.upper >= 0.0 or not is_finite(discriminant.upper) or discriminant.lower < 0.0:
		return Contact.new(Result.UNRESOLVED)
	var root := _enclose(sqrt(discriminant.lower), sqrt(discriminant.upper))
	var divisor := _subtract(root, projection)
	if divisor.lower <= 0.0 or not is_finite(divisor.upper):
		return Contact.new(Result.UNRESOLVED)
	return _contact_on_path(_divide_positive(separation, divisor))


static func _measure_exact(root: ExactContact.Root) -> Contact:
	if root == null:
		return Contact.new(Result.MISS)
	if root.separation.direction <= 0:
		return Contact.new(Result.HIT)
	if not root.first_contact():
		return Contact.new(Result.MISS)
	return _bracket(root)


## One interval of an expanding front against a settled circular footprint.
func measure_expanding_front(center: RealmSweep.Point, first_radius: float, last_radius: float,
		target: RealmSweep.Point, target_radius: float) -> Contact:
	if (not _finite_point(center) or not _finite_point(target) or not is_finite(first_radius)
			or not is_finite(last_radius) or not is_finite(target_radius)
			or first_radius < 0.0 or last_radius <= first_radius or target_radius < 0.0):
		return Contact.new(Result.UNRESOLVED)
	var root := ExactContact.expanding_front(PackedFloat64Array([
		center.x, center.y, target.x, target.y, first_radius, last_radius, target_radius,
	]))
	if root == null:
		return Contact.new(Result.MISS)
	if root.compare_time(0.0) == 0:
		return Contact.new(Result.HIT)
	return _bracket(root)


static func _bracket(root: ExactContact.Root, first: float = 0.0, last: float = 1.0) -> Contact:
	var lower := first
	var upper := last
	for iteration: int in 64:
		var middle := (lower + upper) * 0.5
		if middle == lower or middle == upper:
			break
		var order := root.compare_time(middle)
		if order == 0:
			lower = middle
			upper = middle
			break
		if order > 0:
			lower = middle
		else:
			upper = middle
	var contact := Contact.new(Result.HIT, lower, upper)
	contact._exact_root = root
	return contact


func measure_segment(start: RealmSweep.Point, finish: RealmSweep.Point, radius: float,
		a: RealmSweep.Point, b: RealmSweep.Point) -> Contact:
	if (not _finite_point(start) or not _finite_point(finish) or not _finite_point(a)
			or not _finite_point(b) or not is_finite(radius) or radius < 0.0):
		return Contact.new(Result.UNRESOLVED)
	if a.x == b.x and _inside_axis(start.y, finish.y, a.y, b.y):
		return _measure_axis(start.x, finish.x, a.x, radius)
	if a.y == b.y and _inside_axis(start.x, finish.x, a.x, b.x):
		return _measure_axis(start.y, finish.y, a.y, radius)
	var first := measure(start, finish, radius, a, a, 0.0)
	if a.x == b.x and a.y == b.y:
		return first
	var last := measure(start, finish, radius, b, b, 0.0)
	var ends := _first_contact(first, last)
	if ends.outcome == Result.HIT and ends.latest == 0.0:
		return ends
	var side := _segment_side(start, finish, radius, a, b)
	if side.outcome == Result.MISS or (side.outcome == Result.HIT and side.latest == 0.0):
		return _first_contact(ends, side)
	var path := PackedFloat64Array([start.x, start.y, finish.x, finish.y, a.x, a.y, b.x, b.y, radius])
	if side.outcome == Result.UNRESOLVED:
		side = _measure_exact(ExactContact.segment_side(path))
	else:
		side._path = path
	return _first_contact(ends, side)


## Squared distance to a convex obstacle along a linear path is convex. A
## strictly increasing distance at the start rules out a new entry later.
func departs_circle(start: RealmSweep.Point, finish: RealmSweep.Point, center: RealmSweep.Point,
		target_finish: RealmSweep.Point = null) -> bool:
	var x := _difference(start.x, center.x)
	var y := _difference(start.y, center.y)
	var dx := _difference(finish.x, start.x)
	var dy := _difference(finish.y, start.y)
	var relative_motion := start.x != finish.x or start.y != finish.y
	if target_finish != null:
		dx = _subtract(dx, _difference(target_finish.x, center.x))
		dy = _subtract(dy, _difference(target_finish.y, center.y))
		relative_motion = dx.lower > 0.0 or dx.upper < 0.0 or dy.lower > 0.0 or dy.upper < 0.0
	var derivative := _add(_multiply(x, dx), _multiply(y, dy))
	return derivative.lower > 0.0 or (derivative.is_point(0.0) and relative_motion)


func departs_segment(start: RealmSweep.Point, finish: RealmSweep.Point,
		a: RealmSweep.Point, b: RealmSweep.Point) -> bool:
	if a.x == b.x and a.y == b.y:
		return departs_circle(start, finish, a)
	var ex := _difference(b.x, a.x)
	var ey := _difference(b.y, a.y)
	var x := _difference(start.x, a.x)
	var y := _difference(start.y, a.y)
	var along := _add(_multiply(ex, x), _multiply(ey, y))
	if along.upper <= 0.0:
		return _recedes_from_segment_end(start, finish, a, ex, ey, false)
	var length_squared := _add(_square(ex), _square(ey))
	if along.lower >= length_squared.upper:
		return _recedes_from_segment_end(start, finish, b, ex, ey, true)
	if along.lower < 0.0 or along.upper > length_squared.lower:
		return false
	var dx := _difference(finish.x, start.x)
	var dy := _difference(finish.y, start.y)
	var cross := _subtract(_multiply(ex, y), _multiply(ey, x))
	var across := _subtract(_multiply(ex, dy), _multiply(ey, dx))
	return (_multiply(cross, across).lower > 0.0
		or (cross.is_point(0.0) and (across.lower > 0.0 or across.upper < 0.0)))


func _recedes_from_segment_end(start: RealmSweep.Point, finish: RealmSweep.Point, endpoint: RealmSweep.Point,
		ex: Interval, ey: Interval, beyond_last: bool) -> bool:
	var x := _difference(start.x, endpoint.x)
	var y := _difference(start.y, endpoint.y)
	var dx := _difference(finish.x, start.x)
	var dy := _difference(finish.y, start.y)
	var derivative := _add(_multiply(x, dx), _multiply(y, dy))
	if derivative.lower > 0.0:
		return true
	var along_speed := _add(_multiply(ex, dx), _multiply(ey, dy))
	return (derivative.is_point(0.0) and (start.x != finish.x or start.y != finish.y)
		and (along_speed.lower >= 0.0 if beyond_last else along_speed.upper <= 0.0))


func _segment_side(start: RealmSweep.Point, finish: RealmSweep.Point, radius: float,
		a: RealmSweep.Point, b: RealmSweep.Point) -> Contact:
	var ex := _difference(b.x, a.x)
	var ey := _difference(b.y, a.y)
	var norm_squared := _add(_square(ex), _square(ey))
	if norm_squared.lower <= 0.0 or not is_finite(norm_squared.upper):
		return Contact.new(Result.UNRESOLVED)
	var x := _difference(start.x, a.x)
	var y := _difference(start.y, a.y)
	var along := _add(_multiply(ex, x), _multiply(ey, y))
	var cross := _subtract(_multiply(ex, y), _multiply(ey, x))
	var norm := _enclose(sqrt(norm_squared.lower), sqrt(norm_squared.upper))
	var limit := _multiply(_point(radius), norm)
	if cross.lower >= -limit.lower and cross.upper <= limit.lower:
		var initial := _within_segment(along, norm_squared)
		# When starting inside the strip but beyond an endpoint, any capsule
		# entry passes through that endpoint's disk before reaching the side.
		return initial
	if cross.lower <= limit.upper and cross.upper >= -limit.upper:
		return Contact.new(Result.UNRESOLVED)
	var dx := _difference(finish.x, start.x)
	var dy := _difference(finish.y, start.y)
	var across := _subtract(_multiply(ex, dy), _multiply(ey, dx))
	if cross.upper < -limit.upper:
		cross = Interval.new(-cross.upper, -cross.lower)
		across = Interval.new(-across.upper, -across.lower)
	if across.lower >= 0.0:
		return Contact.new(Result.MISS)
	if across.upper >= 0.0:
		return Contact.new(Result.UNRESOLVED)
	var time := _contact_on_path(_divide_positive(_subtract(cross, limit), Interval.new(-across.upper, -across.lower)))
	if time.outcome != Result.HIT:
		return time
	var speed_along := _add(_multiply(ex, dx), _multiply(ey, dy))
	var projection := _add(along, _multiply(speed_along, Interval.new(time.earliest, time.latest)))
	var within := _within_segment(projection, norm_squared)
	return time if within.outcome == Result.HIT else within


func _measure_axis(start: float, finish: float, boundary: float, radius: float) -> Contact:
	return measure(RealmSweep.Point.new(start, 0.0), RealmSweep.Point.new(finish, 0.0), radius,
		RealmSweep.Point.new(boundary, 0.0), RealmSweep.Point.new(boundary, 0.0), 0.0)


static func _inside_axis(start: float, finish: float, a: float, b: float) -> bool:
	return minf(start, finish) >= minf(a, b) and maxf(start, finish) <= maxf(a, b)


static func _within_segment(along: Interval, norm_squared: Interval) -> Contact:
	if along.upper < 0.0 or along.lower > norm_squared.upper:
		return Contact.new(Result.MISS)
	if along.lower >= 0.0 and along.upper <= norm_squared.lower:
		return Contact.new(Result.HIT)
	return Contact.new(Result.UNRESOLVED)


static func _first_contact(a: Contact, b: Contact) -> Contact:
	if a.outcome == Result.MISS or (b.outcome == Result.HIT and b.latest == 0.0):
		return b
	if b.outcome == Result.MISS or (a.outcome == Result.HIT and a.latest == 0.0):
		return a
	if a.outcome != Result.HIT or b.outcome != Result.HIT:
		return Contact.new(Result.UNRESOLVED)
	match a.order_against(b):
		Order.BEFORE, Order.SAME:
			return a
		Order.AFTER:
			return b
	return Contact.new(Result.HIT, minf(a.earliest, b.earliest), minf(a.latest, b.latest))


func _divide_positive(numerator: Interval, denominator: Interval) -> Interval:
	return _enclose(maxf(0.0, numerator.lower) / denominator.upper, numerator.upper / denominator.lower)


static func _contact_on_path(time: Interval) -> Contact:
	if time.lower > 1.0:
		return Contact.new(Result.MISS)
	if time.upper > 1.0 or not is_finite(time.upper):
		return Contact.new(Result.UNRESOLVED)
	return Contact.new(Result.HIT, maxf(0.0, time.lower), time.upper)


## Collinear roots reduce to an exact ratio when the input differences fit a
## scalar. Compare cross-products on the rare overlapping interval path.
func _axis_contact(position: Interval, advance: Interval, perpendicular: Interval, radius: Interval) -> Contact:
	if perpendicular.is_point(0.0):
		return _axis_hit(position, advance, radius)
	if perpendicular.lower != perpendicular.upper or radius.lower != radius.upper:
		return null
	var offset := absf(perpendicular.lower)
	if offset > radius.lower:
		return Contact.new(Result.MISS)
	if offset == radius.lower:
		return _axis_hit(position, advance, _point(0.0))
	return null


func _axis_hit(position: Interval, advance: Interval, radius: Interval) -> Contact:
	if position.lower != position.upper or advance.lower != advance.upper or radius.lower != radius.upper:
		return null
	if absf(position.lower) <= radius.lower:
		return Contact.new(Result.HIT)
	if (position.lower < 0.0) == (advance.lower < 0.0) or advance.lower == 0.0:
		return Contact.new(Result.MISS)
	var gap := _difference(absf(position.lower), radius.lower)
	var speed := absf(advance.lower)
	if gap.lower != gap.upper or gap.lower <= 0.0 or not is_finite(speed):
		return null
	return _exact_ratio_hit(gap.lower, speed)


func _exact_ratio_hit(distance: float, speed: float) -> Contact:
	if distance > speed:
		return Contact.new(Result.MISS)
	var rounded := distance / speed
	var time := _enclose(rounded, rounded)
	var contact := Contact.new(Result.HIT, maxf(0.0, time.lower), minf(1.0, time.upper))
	contact._exact_ratio = PackedFloat64Array([distance, speed])
	return contact


static func _order_fractions(a: PackedFloat64Array, b: PackedFloat64Array) -> Order:
	var scratch := PackedByteArray()
	scratch.resize(8)
	var left := _binary_product(a[0], b[1], scratch)
	var right := _binary_product(b[0], a[1], scratch)
	for index: int in left.size():
		if left[index] < right[index]:
			return Order.BEFORE
		if left[index] > right[index]:
			return Order.AFTER
	return Order.SAME


static func _binary_product(a: float, b: float, scratch: PackedByteArray) -> PackedInt64Array:
	const LIMB_BITS := 27
	const MASK := (1 << LIMB_BITS) - 1
	var first := _binary_parts(a, scratch)
	var second := _binary_parts(b, scratch)
	var exponent := first[0] + second[0]
	var low := (first[1] & MASK) * (second[1] & MASK)
	var middle := ((first[1] >> LIMB_BITS) * (second[1] & MASK)
		+ (second[1] >> LIMB_BITS) * (first[1] & MASK) + (low >> LIMB_BITS))
	var high := (first[1] >> LIMB_BITS) * (second[1] >> LIMB_BITS) + (middle >> LIMB_BITS)
	low &= MASK
	middle &= MASK
	# Normalized factors have 53 bits. Shift a 105-bit product by one to
	# compare both products at 106 bits, then compare exponent and limbs.
	if high < (1 << 51):
		exponent -= 1
		high = (high << 1) | (middle >> (LIMB_BITS - 1))
		middle = ((middle << 1) | (low >> (LIMB_BITS - 1))) & MASK
		low = (low << 1) & MASK
	return PackedInt64Array([exponent, high, middle, low])


static func _binary_parts(value: float, scratch: PackedByteArray) -> PackedInt64Array:
	scratch.encode_double(0, value)
	var bits := scratch.decode_s64(0)
	var exponent := (bits >> 52) & 2047
	var fraction := bits & ((1 << 52) - 1)
	if exponent > 0:
		return PackedInt64Array([exponent, fraction | (1 << 52)])
	exponent = 1
	while fraction < (1 << 52):
		fraction <<= 1
		exponent -= 1
	return PackedInt64Array([exponent, fraction])


func _difference(a: float, b: float) -> Interval:
	var rounded := a - b
	if not is_finite(rounded):
		return Interval.new(-INF, INF)
	# Error-free TwoSum transformation for the exactness of the difference.
	var back := rounded - a
	var remainder := (a - (rounded - back)) + (-b - back)
	return _point(rounded) if remainder == 0.0 else _enclose(rounded, rounded)


func _add(a: Interval, b: Interval) -> Interval:
	if a.lower == a.upper and b.lower == b.upper:
		return _difference(a.lower, -b.lower)
	if a.is_point(0.0):
		return b
	if b.is_point(0.0):
		return a
	return _enclose(a.lower + b.lower, a.upper + b.upper)


func _subtract(a: Interval, b: Interval) -> Interval:
	if a.lower == a.upper and b.lower == b.upper:
		return _difference(a.lower, b.lower)
	if b.is_point(0.0):
		return a
	return _enclose(a.lower - b.upper, a.upper - b.lower)


func _multiply(a: Interval, b: Interval) -> Interval:
	if a.is_point(0.0) or b.is_point(0.0):
		return _point(0.0)
	if a.is_point(1.0):
		return b
	if b.is_point(1.0):
		return a
	var first := a.lower * b.lower
	var second := a.lower * b.upper
	var third := a.upper * b.lower
	var fourth := a.upper * b.upper
	return _enclose(minf(minf(first, second), minf(third, fourth)), maxf(maxf(first, second), maxf(third, fourth)))


func _square(value: Interval) -> Interval:
	if value.is_point(0.0) or value.is_point(1.0) or value.is_point(-1.0):
		return _point(value.lower * value.lower)
	var first := value.lower * value.lower
	var second := value.upper * value.upper
	var smallest := minf(first, second) if value.lower > 0.0 or value.upper < 0.0 else 0.0
	var bounds := _enclose(smallest, maxf(first, second))
	bounds.lower = maxf(bounds.lower, 0.0)
	return bounds


func _enclose(lower: float, upper: float) -> Interval:
	if not is_finite(lower) or not is_finite(upper):
		return Interval.new(-INF, INF)
	return Interval.new(RealmBounds.adjacent(lower, false, _bits), RealmBounds.adjacent(upper, true, _bits))


static func _point(value: float) -> Interval:
	return Interval.new(value, value)


static func _finite_point(point: RealmSweep.Point) -> bool:
	return point != null and is_finite(point.x) and is_finite(point.y)
