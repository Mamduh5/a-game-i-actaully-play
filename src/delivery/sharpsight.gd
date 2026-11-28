class_name Sharpsight
extends RefCounted
## Predict only the initial aim. The existing delivery still owns all contacts.

const ID := &"P06"
const RANK_ONE_HORIZON := 18.0
const RANK_TWO_HORIZON := 36.0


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
		return _lead(origin, target, candidate.velocity, speed, minf(horizon, reach / speed))
	return target


static func _lead(origin: RealmSweep.Point, target: RealmSweep.Point, velocity: RealmSweep.Point,
		speed: float, horizon: float) -> RealmSweep.Point:
	var dx := target.x - origin.x
	var dy := target.y - origin.y
	var offset_squared := dx * dx + dy * dy
	var relative_speed_squared := velocity.x * velocity.x + velocity.y * velocity.y - speed * speed
	var approach := dx * velocity.x + dy * velocity.y
	var discriminant := approach * approach - relative_speed_squared * offset_squared
	if not is_finite(discriminant) or discriminant < 0.0:
		return target
	# The conjugate form gives the earlier positive intercept and avoids
	# dividing by the difference of squared speeds at near-equal speeds.
	var denominator := sqrt(discriminant) - approach
	if denominator <= 0.0:
		return target
	var duration := minf(horizon, offset_squared / denominator)
	return RealmSweep.Point.new(target.x + velocity.x * duration, target.y + velocity.y * duration)
