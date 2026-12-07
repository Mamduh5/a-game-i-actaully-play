extends "res://dev/fixtures/wp23_unified_offensive_room_probe.gd"
## Earn Beyond the Boundary with one Staff placement during normal shared play.

const STAFF := &"W03"
const GUEST_READY := "boundary-guest-observed"


func _discovery_id() -> StringName:
	return BeyondTheBoundary.DISCOVERY


func _choose_shared_preparation() -> bool:
	var learner := _role == _earner_role
	_active = STAFF if learner else &""
	if (_app._progression.access_to(_discovery_id()) != ProfileProgression.Access.LOCKED
			or not _select(_app.get_node("%HeroChoice"), &"H01" if learner else &"H03")
			or not _select(_app.get_node("%WeaponChoice"), STAFF if learner else &"W02")):
		return false
	_press(_app.get_node("%ChooseCandidates"))
	await get_tree().process_frame
	var editor := _app.get_node("CandidateEditor") as RunProgressionPanel
	if not editor.visible or not _select(editor._candidates[0], &"P06" if learner else SpectralLance.FAMILY):
		return false
	_press(editor.find_child("ApplyCandidates", true, false))
	await get_tree().process_frame
	return not editor.visible


func _initial_reward_card() -> Button:
	return get_viewport().gui_get_focus_owner() as Button



func _fight(label: String, direction: Vector2) -> bool:
	var deadline := Time.get_ticks_msec() + 19000
	var last_input := -1
	var max_targets := 0
	while Time.get_ticks_msec() < deadline and not _play._ending:
		if not _witness_error.is_empty():
			return _failed(_witness_error)
		_read_witness()
		var local := _settled_result(label)
		if not local.is_empty():
			if not await _capture_result(label, local, "boundary"):
				return false
			if label == "host":
				return true
			var scope := _play._movement.confirmed_scope()
			return scope != null and scope.state.acknowledged > 0 and _write(GUEST_READY, "ready")
		var view := _play._view
		if view == null or view.defeated:
			return _failed("room ended before the signed Staff discovery")
		if _witness.is_empty() and view.tick > last_input:
			last_input = view.tick
			if label == _earner_role:
				var targets := _visible_pack(view)
				max_targets = maxi(max_targets, targets.size())
				_move_for_sigil(view, targets, _core + direction * 246.0)
			else:
				_click_at(_core + direction * 115.0, MOUSE_BUTTON_RIGHT)
		await get_tree().create_timer(0.08).timeout
	return _failed("Staff discovery deadline for %s with up to %d visible pack members" % [label, max_targets])


func _after_host_play(_authority: StarterEncounter) -> bool:
	return await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(GUEST_READY)), 7500)


func _eligible_discovery(fact: Dictionary, outcomes: Array) -> bool:
	var targets: Dictionary = fact.get("targets", {})
	if (fact.get("source") != STAFF or fact.get("source_slot") != 0 or fact.get("source_life", 0) < 1
			or fact.get("activation", 0) < 1 or targets.size() != BeyondTheBoundary.DISTINCT_ENEMIES):
		return false
	var contacts: Dictionary[StringName, bool] = {}
	for hit: Dictionary in outcomes:
		var target: StringName = hit.get("target", &"")
		if (target in PACK and targets.get(target, 0) > 0 and hit.get("at") == fact.get("at")
				and hit.get("owner") == fact.get("owner") and hit.get("family") == STAFF and hit.get("damage")):
			contacts[target] = true
	return contacts.size() == targets.size()


func _move_for_sigil(view: StarterEncounter.View, points: Array[Vector2], approach: Vector2) -> void:
	var at := _position()
	var center := _group_center(points)
	var goal := center if center.is_finite() else approach
	if center.is_finite() and view.manual_ready and at.distance_to(center) <= 72.0:
		_click_at(center, MOUSE_BUTTON_LEFT)
	var horizon := Pilot._threat_horizon(view, at)
	_click_at(_escape(view, at) if horizon > view.tick else goal, MOUSE_BUTTON_RIGHT)


static func _visible_pack(view: StarterEncounter.View) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id in PACK and fighter.hp.sign_value > 0:
			points.append(Vector2(fighter.at.x, fighter.at.y))
	return points


static func _group_center(points: Array[Vector2]) -> Vector2:
	var best := 54.0
	var chosen := Vector2.INF
	for first: int in points.size():
		for second: int in range(first + 1, points.size()):
			for third: int in range(second + 1, points.size()):
				var center := (points[first] + points[second] + points[third]) / 3.0
				var reach := maxf(center.distance_to(points[first]),
					maxf(center.distance_to(points[second]), center.distance_to(points[third])))
				if reach < best:
					chosen = center
					best = reach
	return chosen
