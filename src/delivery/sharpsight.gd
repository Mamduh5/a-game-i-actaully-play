class_name Sharpsight
extends RefCounted
## Predict only the initial aim. The existing delivery still owns all contacts.

const ID := &"P06"
const RANK_ONE_HORIZON := 18.0
const RANK_TWO_HORIZON := 36.0
const ADAPTIVE_ACCELERATION_WINDOW := 8.0
const RANK_FOUR_ACCELERATION_WINDOW := 12.0
const ADAPTIVE_ACCELERATION_LIMIT := 0.5


static func aim(origin: RealmSweep.Point, target: RealmSweep.Point, id: StringName,
		candidates: Array[PlayerTargeting.Candidate], speed: float, reach: float, rank: int) -> RealmSweep.Point:
	if (rank <= 0 or origin == null or target == null or not is_finite(speed) or speed <= 0.0
			or not is_finite(reach) or reach <= 0.0):
		return target
	for candidate: PlayerTargeting.Candidate in candidates:
		if (candidate == null or candidate.id != id or candidate.kind != PlayerTargeting.Kind.HOSTILE
				or not candidate.known or not candidate.compatible or candidate.velocity == null
				or candidate.position == null or candidate.position.x != target.x or candidate.position.y != target.y):
			continue
		var horizon := RANK_ONE_HORIZON if rank == 1 else RANK_TWO_HORIZON
		return _lead(origin, target, candidate.velocity, speed, minf(horizon, reach / speed),
			candidate.previous_velocity if rank >= 3 else null,
			RANK_FOUR_ACCELERATION_WINDOW if rank >= 4 else ADAPTIVE_ACCELERATION_WINDOW)
	return target


static func _lead(origin: RealmSweep.Point, target: RealmSweep.Point, velocity: RealmSweep.Point,
		speed: float, horizon: float, previous_velocity: RealmSweep.Point, acceleration_window: float) -> RealmSweep.Point:
	var duration := _intercept_duration(origin, target, velocity, speed, horizon)
	if duration <= 0.0:
		return target
	if previous_velocity != null:
		var ax := velocity.x - previous_velocity.x
		var ay := velocity.y - previous_velocity.y
		var magnitude := sqrt(ax * ax + ay * ay)
		if is_finite(magnitude) and magnitude > 0.0:
			var span := minf(duration, acceleration_window)
			var correction := 0.5 * span * (span + 1.0) * minf(1.0, ADAPTIVE_ACCELERATION_LIMIT / magnitude)
			var adjusted := RealmSweep.Point.new(target.x + ax * correction, target.y + ay * correction)
			var refined := _intercept_duration(origin, adjusted, velocity, speed, horizon)
			if refined > 0.0:
				target = adjusted
				duration = refined
	return RealmSweep.Point.new(target.x + velocity.x * duration, target.y + velocity.y * duration)


static func _intercept_duration(origin: RealmSweep.Point, target: RealmSweep.Point, velocity: RealmSweep.Point,
		speed: float, horizon: float) -> float:
	var dx := target.x - origin.x
	var dy := target.y - origin.y
	var offset_squared := dx * dx + dy * dy
	var relative_speed_squared := velocity.x * velocity.x + velocity.y * velocity.y - speed * speed
	var approach := dx * velocity.x + dy * velocity.y
	var discriminant := approach * approach - relative_speed_squared * offset_squared
	if not is_finite(discriminant) or discriminant < 0.0:
		return 0.0
	# The conjugate form gives the earlier positive intercept and avoids
	# dividing by the difference of squared speeds at near-equal speeds.
	var denominator := sqrt(discriminant) - approach
	if denominator <= 0.0:
		return 0.0
	return minf(horizon, offset_squared / denominator)
