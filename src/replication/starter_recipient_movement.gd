class_name StarterRecipientMovement
extends RefCounted
## A native recipient's movement scope on the closed starter authority.
## Only changes in disclosed blockers can retire the current obstacle revision.

class Sample:
	var snapshot: MovementSnapshot
	var baseline: MovementBaseline

var _authority: StarterEncounter
var _seat: StringName
var _baseline: int
var _revision: int
var _epoch: int
var _realm: StringName
var _segments: Array[GuestMovement.Blocker] = []
var _circles: Array[GuestMovement.Blocker] = []
var _cells: Array[Vector2i] = []
var _terrain_revision := -1


func _init(authority: StarterEncounter, seat: StringName, previous_baseline := 0) -> void:
	_authority = authority
	_seat = seat
	_baseline = previous_baseline


func sample(view: StarterEncounter.View, serial: int, resend: bool = false) -> Sample:
	if _authority == null:
		return null
	var realm := _authority.world_scope(_seat)
	if realm.is_empty():
		return null
	var state := _authority.movement_state(_seat, 1, serial)
	if (state == null or not state.valid() or view == null or view.player == null
			or view.player.id != _seat or view.realm != realm or view.epoch != state.epoch or view.tick != state.tick):
		return null
	var cells := _authority.recipient_terrain_cells(_seat)
	var changed_scope := realm != _realm or state.epoch != _epoch
	var refresh := changed_scope or state.revision != _terrain_revision or cells != _cells
	var segments := _project_segments() if refresh else _segments
	var circles := _project_circles(view)
	var changed_blockers := (refresh and not _same_blockers(segments, _segments)) or not _same_blockers(circles, _circles)
	var replace := resend or changed_scope or changed_blockers
	if replace and _baseline == Quantity.INT_MAX:
		return null
	_terrain_revision = state.revision
	_cells = cells
	_realm = realm
	_epoch = state.epoch
	_segments = segments
	_circles = circles
	_baseline += int(replace)
	_revision += int(changed_scope or changed_blockers)
	state.baseline = _baseline
	state.revision = _revision
	var result := Sample.new()
	result.snapshot = state
	if replace:
		var baseline := MovementBaseline.new()
		baseline.realm = realm
		baseline.state = state
		for segment: GuestMovement.Blocker in _segments:
			baseline.blockers.append(segment.copy())
		for circle: GuestMovement.Blocker in _circles:
			baseline.blockers.append(circle.copy())
		result.baseline = baseline
	return result


func disclosed_edges() -> Array[RealmOutline.Edge]:
	var edges: Array[RealmOutline.Edge] = []
	for blocker: GuestMovement.Blocker in _segments:
		var edge := RealmOutline.Edge.new()
		edge.first = PlayerControlState.copy_point(blocker.first)
		edge.last = PlayerControlState.copy_point(blocker.last)
		edges.append(edge)
	return edges


func _project_segments() -> Array[GuestMovement.Blocker]:
	var blockers: Array[GuestMovement.Blocker] = []
	for edge: RealmOutline.Edge in _authority.disclosed_movement_edges(_seat):
		var blocker := GuestMovement.Blocker.new()
		blocker.first = edge.first
		blocker.last = edge.last
		blockers.append(blocker)
	return blockers


## These cues disclose the center and physical radius of each visible member.
static func _project_circles(view: StarterEncounter.View) -> Array[GuestMovement.Blocker]:
	var blockers: Array[GuestMovement.Blocker] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id != LivingFormation.ID and cue.id != WorldObjectField.OBJECT_CUE:
			continue
		var blocker := GuestMovement.Blocker.new()
		blocker.center = PlayerControlState.copy_point(cue.position)
		blocker.radius = cue.reach
		blockers.append(blocker)
	return blockers


static func _same_blockers(left: Array[GuestMovement.Blocker], right: Array[GuestMovement.Blocker]) -> bool:
	if left.size() != right.size():
		return false
	for index: int in left.size():
		var first := left[index]
		var second := right[index]
		if first.center != null:
			if second.center == null or first.radius != second.radius or not _same_point(first.center, second.center):
				return false
		elif second.center != null or not (_same_point(first.first, second.first) and _same_point(first.last, second.last)):
			return false
	return true


static func _same_point(left: RealmSweep.Point, right: RealmSweep.Point) -> bool:
	return left.x == right.x and left.y == right.y
