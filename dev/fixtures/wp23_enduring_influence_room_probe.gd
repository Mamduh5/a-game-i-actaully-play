extends "res://dev/fixtures/wp23_unified_offensive_room_probe.gd"
## Keep one durable authored enemy under the learner's original weapon Bleed.

const BOW := &"W02"
const BLEED := &"R01"
const BOW_STANDOFF := 210.0

var _durable: StringName
var _minimum_hp := Quantity.from_count(150)
var _longest_bleed: int
var _last_bleed_sample := -1
var _logged_bleed_began := -1
var _last_route_sample := -120


func _discovery_id() -> StringName:
	return StarterCombatRules.LINGERING_ESSENCE


func _choose_shared_preparation() -> bool:
	var learner := _role == _earner_role
	_active = BOW if learner else &""
	if (not _select(_app.get_node("%HeroChoice"), &"H01" if learner else &"H03")
			or not _select(_app.get_node("%WeaponChoice"), BOW if learner else &"W01")
			or not _select(_app.get_node("%FirstRune"), BLEED if learner else &"")):
		return false
	_press(_app.get_node("%ChooseCandidates"))
	await get_tree().process_frame
	var editor := _app.get_node("CandidateEditor") as RunProgressionPanel
	if not editor.visible or not _select(editor._candidates[0], Sharpsight.ID):
		return false
	_press(editor.find_child("ApplyCandidates", true, false))
	await get_tree().process_frame
	return not editor.visible


func _initial_reward_card() -> Button:
	var title := "%s %s Rank 1" % [ROSTER.display_names[Sharpsight.ID], char(183)]
	for child: Node in _play._panel._content.get_children():
		if child is Button and child.text == title:
			return child
	return get_viewport().gui_get_focus_owner() as Button


func _eligible_discovery(fact: Dictionary, _outcomes: Array) -> bool:
	return (fact.get("target") in PACK and fact.get("elapsed", 0) >= StarterEncounter.ENDURING_TICKS
		and fact.get("source_life", 0) > 0 and fact.get("target_life", 0) > 0
		and fact.get("verified_at", 0) - fact.get("began", 0) >= StarterEncounter.ENDURING_TICKS)


func _observe_closed_inputs() -> void:
	super._observe_closed_inputs()
	if not _watch_pack or not is_instance_valid(_play) or _play._authority == null:
		return
	var authority := _play._authority
	var tick := authority.next_tick() - 1
	if tick <= _last_bleed_sample + 8:
		return
	_last_bleed_sample = tick
	var learner := StringName(_earner_role)
	var fact := authority._kernel.sustained_weapon_bleed(learner, CombatInstant.at_tick(tick), 1, _minimum_hp)
	if not fact.is_empty() and int(fact["elapsed"]) > _longest_bleed:
		_longest_bleed = fact["elapsed"]
		if _earner_role == "host" and int(fact["began"]) != _logged_bleed_began:
			_logged_bleed_began = fact["began"]
			print("WP23_P16_BLEED_STARTED ", JSON.stringify({"target": fact["target"], "began": _logged_bleed_began}))
	if tick >= _last_route_sample + 120 and _witness.is_empty():
		_last_route_sample = tick
		_report_route(authority.view_for(learner), authority)


## Authoritative readback is diagnostic only. Movement and targeting use the rendered view.
func _report_route(view: StarterEncounter.View, authority: StarterEncounter) -> void:
	if view == null:
		return
	var durable := []
	for id: StringName in [WildbornPounces.DREADSTALKER, WildbornQuills.QUILLSTORM]:
		var actor := authority._kernel.actor_vitals(id)
		var at := authority._geometry.circle_center(id, 0)
		if actor != null and at != null:
			durable.append({"id": id, "hp_micros": actor.hp.native_at_scale(6),
				"max_micros": actor.maximum.native_at_scale(6), "at": [at.x, at.y]})
	var visible: Array[StringName] = []
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.enemy:
			visible.append(fighter.id)
	print("WP23_P16_ROUTE ", JSON.stringify({"tick": view.tick, "learner": _earner_role,
		"at": [view.player.at.x, view.player.at.y], "hp_micros": view.player.hp.native_at_scale(6),
		"visible": visible, "durable": durable}))


func _approach_goal(_direction: Vector2) -> Vector2:
	# Select the first durable enemy already visible from the party's rally point.
	return _core


func _fight(label: String, direction: Vector2) -> bool:
	var deadline := Time.get_ticks_msec() + (35000 if label == _earner_role else 42000)
	var last_aim := -1
	var flank := Vector2(-direction.y, direction.x)
	var room_center := _core + direction * WorldTopology.MODULE_SIZE
	var waypoints := [_core + direction * 105.0, _core + direction * 151.0, room_center,
		room_center - flank * 58.0, room_center + direction * 50.0 - flank * 70.0,
		room_center + flank * 70.0, _core]
	var patrol := 0
	var last_position := Vector2.INF
	var progressed_at := 0
	var avoid_until := 0
	while Time.get_ticks_msec() < deadline and not _play._ending:
		if not _witness_error.is_empty():
			return _failed(_witness_error)
		_read_witness()
		var local := _settled_result(label)
		if not local.is_empty():
			return await _capture_result(label, local, "enduring")
		var view := _play._view
		if view == null or view.defeated:
			return _failed("Enduring Influence room ended during the pursuit")
		if label == _earner_role and _witness.is_empty():
			if view.player.hp.sign_value <= 0:
				return _failed("Enduring Influence learner was defeated after %d verified Bleed ticks" % _longest_bleed)
			var at := _position()
			var goal: Vector2 = waypoints[patrol]
			var target := _durable_target(view)
			if target != null:
				var position := Vector2(target.at.x, target.at.y)
				if target.id != _durable:
					_durable = target.id
					print("WP23_P16_TARGET ", JSON.stringify({"target": target.id, "tick": view.tick,
						"maximum": QuantityCodec.encode(target.maximum).hex_encode()}))
				# Keep the largest standoff that still fits the rendered view.
				var heading := position.direction_to(at)
				var axis := heading.abs() * _play._stage.scale
				var half_view := get_viewport().get_visible_rect().size * 0.5 - Vector2.ONE * 28.0
				var standoff := minf(BOW_STANDOFF,
					minf(half_view.x / maxf(axis.x, 0.001), half_view.y / maxf(axis.y, 0.001)))
				goal = position + heading * standoff if position.distance_to(at) < standoff else at
				if view.tick > last_aim and target.id != view.selected:
					var cursor := Vector2(target.at.x, target.at.y)
					_aim_bow_at(get_viewport(), _play._stage.to_global(cursor))
					last_aim = view.tick
			else:
				if not last_position.is_finite() or at.distance_to(last_position) > 16.0:
					last_position = at
					progressed_at = view.tick
				if at.distance_to(goal) < 12.0 or view.tick - progressed_at >= 65:
					patrol = (patrol + 1) % waypoints.size()
					progressed_at = view.tick
					goal = waypoints[patrol]
					if label == "host":
						print("WP23_P16_APPROACH ", JSON.stringify({"tick": view.tick,
							"waypoint": [goal.x, goal.y], "player": [at.x, at.y]}))
			var horizon := Pilot._threat_horizon(view, at)
			if horizon > view.tick:
				avoid_until = maxi(avoid_until, horizon)
				goal = _escape(view, at)
			elif view.tick < avoid_until:
				await get_tree().create_timer(0.08).timeout
				continue
			var desired := at.move_toward(goal, 92.0)
			if Pilot._near_visible_wall(_play._stage, at, desired, view.player.radius):
				desired = _around_visible_cover(view, at, desired)
			if at.distance_to(desired) > 5.0:
				_click_at(desired, MOUSE_BUTTON_RIGHT)
		await get_tree().create_timer(0.08).timeout
	return _failed("Enduring Influence deadline for %s with %d verified Bleed ticks" % [label, _longest_bleed])


func _around_visible_cover(view: StarterEncounter.View, at: Vector2, desired: Vector2) -> Vector2:
	var best := at
	var distance := INF
	var heading := at.direction_to(desired)
	for degrees: int in [-45, 45, -90, 90, -135, 135, 180]:
		var step := at + heading.rotated(deg_to_rad(degrees)) * 27.0
		var remaining := step.distance_squared_to(desired)
		if remaining < distance and not Pilot._near_visible_wall(_play._stage, at, step, view.player.radius):
			best = step
			distance = remaining
	return best


func _durable_target(view: StarterEncounter.View) -> StarterEncounter.Fighter:
	var best: StarterEncounter.Fighter
	var nearest := INF
	var at := _position()
	var screen := get_viewport().get_visible_rect().grow(-12.0)
	for foe: StarterEncounter.Fighter in view.others:
		var position := Vector2(foe.at.x, foe.at.y)
		if (foe.id not in PACK or foe.hp.sign_value <= 0 or foe.maximum.compare(_minimum_hp) < 0
				or not screen.has_point(_play._stage.to_global(position))):
			continue
		if foe.id == _durable:
			return foe
		var distance := at.distance_squared_to(position)
		if distance < nearest:
			best = foe
			nearest = distance
	return best


static func _aim_bow_at(viewport: Viewport, screen: Vector2) -> void:
	if not viewport.get_visible_rect().grow(-12.0).has_point(screen):
		return
	var cursor := InputEventMouseMotion.new()
	cursor.position = screen
	viewport.push_input(cursor, true)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	viewport.push_input(key, true)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	viewport.push_input(release, true)
