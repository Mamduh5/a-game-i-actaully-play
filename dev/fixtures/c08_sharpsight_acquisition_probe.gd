extends "res://dev/fixtures/c08_echo_acquisition_probe.gd"
## Observe initial Bow heading against a live, pursuing starter enemy.

const BOW := &"W02"
const LATERAL_TICK := 120


func _reward_power() -> StringName:
	return Sharpsight.ID


func _reward_slug() -> String:
	return "sharpsight"


func _prepare_power(shell: Control, power: StringName) -> bool:
	var weapons := shell.get_node("%WeaponChoice") as OptionButton
	for index: int in weapons.item_count:
		if weapons.get_item_metadata(index) == BOW and not weapons.is_item_disabled(index):
			weapons.select(index)
			weapons.item_selected.emit(index)
			return await super._prepare_power(shell, power)
	return false


func _fight_rear(run: SoloStarterRun, learned: bool) -> Dictionary:
	var authority := run.authority
	var rear := _foe_at(authority, REAR)
	if rear == Vector2.INF or authority._seats[PLAYER].weapon.id != BOW:
		return {}
	var at := authority.view_for(PLAYER).player.at
	var player := Vector2(at.x, at.y)
	var away := (player - rear).normalized()
	_move(run, player + away * 68.0)
	_target(run, rear)
	var previous := rear
	var earlier := rear
	var moving_shot: Dictionary = {}
	for _step: int in 240:
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			return {}
		player = Vector2(view.player.at.x, view.player.at.y)
		if view.tick == LATERAL_TICK:
			var inward := (Vector2(at.x, at.y) - player).normalized()
			_move(run, player + (inward + away.orthogonal()).normalized() * 37.0)
		for outcome: Dictionary in authority.closed_result().outcomes:
			if outcome.get("weapon") != BOW or outcome.get("seat") != PLAYER or view.selected != REAR:
				continue
			var velocity := previous - earlier
			var direct := (previous - player).normalized()
			var motion := direct.cross(velocity)
			var bow_cues := view.cues.filter(func(cue: StarterCombat.Cue) -> bool: return cue.id == BOW)
			if bow_cues.size() != 1:
				continue
			var arrow: StarterCombat.Cue = bow_cues.front()
			var heading := Vector2(arrow.heading.x, arrow.heading.y)
			var offset := direct.cross(heading)
			print("C08_SHARPSIGHT_SHOT ", JSON.stringify([view.tick, motion, offset, velocity.length(),
				player.distance_to(previous)]))
			if absf(motion) < 0.003 or direct.dot(heading) < 0.99:
				continue
			if (learned and (offset * motion <= 0.0 or absf(offset) <= 0.0001)
					or (not learned and absf(offset) > 0.00001)):
				return {}
			moving_shot = {"tick": view.tick, "lateral_motion": motion, "heading_offset": offset}
			await _capture("sharpsight-launch.png")
		if run.opening_encounter_cleared():
			return moving_shot
		earlier = previous
		previous = _foe_at(authority, REAR)
		if previous == Vector2.INF:
			return {}
		await get_tree().physics_frame
	return {}


func _target(run: SoloStarterRun, point: Vector2) -> void:
	var mouse := InputEventMouseMotion.new()
	mouse.position = run._stage.to_global(point)
	mouse.global_position = mouse.position
	get_viewport().push_input(mouse, true)
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_Q
		key.pressed = pressed
		get_viewport().push_input(key)
