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
var _blockers: Array[GuestMovement.Blocker] = []
var _cells: Array[Vector2i] = []
var _terrain_revision := -1


func _init(authority: StarterEncounter, seat: StringName) -> void:
	_authority = authority
	_seat = seat


func sample(serial: int, resend: bool = false) -> Sample:
	if _authority == null:
		return null
	var realm := _authority.world_scope(_seat)
	if realm.is_empty():
		return null
	var state := _authority.movement_state(_seat, 1, serial)
	if state == null or not state.valid():
		return null
	var cells := _authority.recipient_terrain_cells(_seat)
	var changed_scope := realm != _realm or state.epoch != _epoch
	var refresh := changed_scope or state.revision != _terrain_revision or cells != _cells
	var blockers := _project() if refresh else _blockers
	var changed_edges := not _same_edges(blockers, _blockers)
	var replace := resend or changed_scope or changed_edges
	if replace and _baseline == Quantity.INT_MAX:
		return null
	_terrain_revision = state.revision
	_cells = cells
	_realm = realm
	_epoch = state.epoch
	_blockers = blockers
	_baseline += int(replace)
	_revision += int(changed_scope or changed_edges)
	state.baseline = _baseline
	state.revision = _revision
	var result := Sample.new()
	result.snapshot = state
	if replace:
		var baseline := MovementBaseline.new()
		baseline.realm = realm
		baseline.state = state
		for blocker: GuestMovement.Blocker in _blockers:
			baseline.blockers.append(blocker.copy())
		result.baseline = baseline
	return result


func disclosed_edges() -> Array[RealmOutline.Edge]:
	var edges: Array[RealmOutline.Edge] = []
	for blocker: GuestMovement.Blocker in _blockers:
		var edge := RealmOutline.Edge.new()
		edge.first = PlayerControlState.copy_point(blocker.first)
		edge.last = PlayerControlState.copy_point(blocker.last)
		edges.append(edge)
	return edges


func _project() -> Array[GuestMovement.Blocker]:
	var blockers: Array[GuestMovement.Blocker] = []
	for edge: RealmOutline.Edge in _authority.disclosed_movement_edges(_seat):
		var blocker := GuestMovement.Blocker.new()
		blocker.first = edge.first
		blocker.last = edge.last
		blockers.append(blocker)
	return blockers


static func _same_edges(left: Array[GuestMovement.Blocker], right: Array[GuestMovement.Blocker]) -> bool:
	if left.size() != right.size():
		return false
	for index: int in left.size():
		if not (_same_point(left[index].first, right[index].first) and _same_point(left[index].last, right[index].last)):
			return false
	return true


static func _same_point(left: RealmSweep.Point, right: RealmSweep.Point) -> bool:
	return left.x == right.x and left.y == right.y
