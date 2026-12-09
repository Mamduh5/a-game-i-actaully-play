extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Drive the shared Wildborn transition through the normal viewport and room UI.

const Pilot := preload("res://dev/fixtures/c27_wildborn_pounce_probe.gd")
const PACK: Array[StringName] = [&"wildborn/fangling/0", &"wildborn/fangling/1", &"wildborn/razorfang/0",
	&"wildborn/prowler/0", &"wildborn/dreadstalker/0", &"wildborn/thornback/0", &"wildborn/quillstorm/0"]

var _core: Vector2
var _watch_pack := false
var _seen: Dictionary[StringName, bool] = {}
var _warnings: Dictionary[String, bool] = {}
var _guest_source_warnings: Dictionary[String, bool] = {}
var _spines := false
var _last_closed := -1
var _recipe: int


func _observe_closed_inputs() -> void:
	super._observe_closed_inputs()
	if not _watch_pack or not is_instance_valid(_play) or _play._authority == null:
		return
	var view := _play._authority.view_for(SharedStarterOpening.GUEST)
	if view == null or view.tick == _last_closed:
		return
	_last_closed = view.tick
	_read_warnings(view, _guest_source_warnings)


func _play_and_choose(label: String) -> bool:
	if label == "host":
		var frontier: Dictionary = _app._profile.verified_frontier(String(_play._binding.run_id))
		if frontier.get("tick") != 0:
			return _failed("opening frontier")
		var envelope: Variant = bytes_to_var(frontier["image"])
		if not envelope is Array or envelope.size() <= 2 or not envelope[2] is PackedByteArray:
			return _failed("opening recipe")
		var opening: Array = bytes_to_var(envelope[2])
		_recipe = opening[2]
		if _recipe != SoloStarterRun.OPENING_VERSION:
			return _failed("Wildborn recipe")
	var start := _position()
	var module_size := float(WorldTopology.MODULE_SIZE)
	_core = (start / module_size).floor() * module_size + Vector2.ONE * module_size * 0.5
	if not await super._play_and_choose(label):
		return _failed("starting reward")
	if not await _walk(_core, 4400):
		return _failed("core")
	if not _write(label + "-rally", "ready") or not await _until(func() -> bool:
		return FileAccess.file_exists(_folder.path_join("host-rally")) and FileAccess.file_exists(_folder.path_join("guest-rally")),
		5500):
		return _failed("partner at core")
	var direction := Vector2(WildbornBites.approach_from(RealmSweep.Point.new(_core.x, _core.y)))
	_watch_pack = true
	if direction == Vector2.ZERO or not await _walk(_approach_goal(direction), 6300):
		return _failed("authored exit")
	return await _fight(label, direction)


func _approach_goal(direction: Vector2) -> Vector2:
	return _core + direction * 185.0


func _walk(target: Vector2, deadline_msec: int) -> bool:
	var deadline := Time.get_ticks_msec() + deadline_msec
	while Time.get_ticks_msec() < deadline and not _play._ending:
		if _position().distance_to(target) < 7.0:
			return true
		_click_at(target, MOUSE_BUTTON_RIGHT)
		await get_tree().create_timer(0.16).timeout
	return not _play._ending and _position().distance_to(target) < 7.0


func _fight(label: String, direction: Vector2) -> bool:
	var deadline := Time.get_ticks_msec() + 19000
	var avoid_until := 0
	var captured := false
	var ready := false
	var peer := "guest" if label == "host" else "host"
	var awards := {}
	while Time.get_ticks_msec() < deadline:
		# The guest can receive the departure between publishing readiness and observing the host marker.
		if ready and FileAccess.file_exists(_folder.path_join(peer + "-wildborn-ready")):
			return _record(label, awards)
		if _play._ending:
			break
		var view := _play._view
		if view.defeated:
			return _failed("fight ended")
		for fighter: StarterEncounter.Fighter in view.others:
			if fighter.id in PACK:
				_seen[fighter.id] = true
		_read_warnings(view, _warnings)
		for cue: StarterCombat.Cue in view.cues:
			_spines = _spines or cue.id == WildbornQuills.SPINE
		if not captured and _warnings.size() >= 2:
			captured = await _capture(label + "-wildborn.png")
		if _play._authority != null:
			awards = Pilot._awards(_play._authority._progression)
			if Pilot._earned_from_all_three(awards) and not _write("wildborn-earned", "ready"):
				return false
		if not ready and captured and _spines and _seen.size() >= 3 and FileAccess.file_exists(_folder.path_join("wildborn-earned")):
			if not _write(label + "-wildborn-ready", "ready"):
				return false
			ready = true
		var at := _position()
		var target := Pilot._visible_target(view, awards)
		if view.manual_ready and target.is_finite() and at.distance_to(target) < 80.0:
			_click_at(target, MOUSE_BUTTON_LEFT)
		var horizon := Pilot._threat_horizon(view, at)
		if horizon > view.tick:
			avoid_until = maxi(avoid_until, horizon)
			_click_at(_escape(view, at), MOUSE_BUTTON_RIGHT)
		elif view.tick >= avoid_until:
			_click_at(target if target.is_finite() else _core + direction * 255.0, MOUSE_BUTTON_RIGHT)
		await get_tree().create_timer(0.085).timeout
	return _failed("awards %s, spine %s, roster %s" % [awards, _spines, _seen.keys()])


func _record(label: String, awards: Dictionary) -> bool:
	var view := _play._view
	var ack := _play._movement.confirmed_scope().state.acknowledged if label == "guest" \
		else _play._authority.movement_acknowledgement(SharedStarterOpening.GUEST)
	var xp := 0
	if label == "host":
		xp = Pilot._total_xp(_play._authority._progression)
	var result := {"role": label, "run": _play._binding.run_id, "tick": view.tick, "ack": ack,
		"seen": _seen.keys(), "spines": _spines, "warnings": _warnings.keys(),
		"guest_source_warnings": _guest_source_warnings.keys(), "awards": awards, "recipe": _recipe, "xp": xp}
	print("C27_WILDBORN_ROOM ", JSON.stringify(result))
	return ack > 0


func _escape(view: StarterEncounter.View, at: Vector2) -> Vector2:
	var safest := at
	var clearance := -INF
	for slot: int in 12:
		var candidate := at + Vector2.from_angle(TAU * slot / 12.0) * 34.0
		if Pilot._near_visible_wall(_play._stage, at, candidate, view.player.radius):
			continue
		var distance := 55.0
		for tell: WorldEnemy.Threat in view.threats:
			if tell.impact_tick >= view.tick and tell.impact_tick - view.tick <= 24:
				distance = minf(distance, Pilot._space_from_tell(candidate, tell))
		if distance > clearance:
			safest = candidate
			clearance = distance
	return safest


static func _read_warnings(view: StarterEncounter.View, result: Dictionary[String, bool]) -> void:
	for tell: WorldEnemy.Threat in view.threats:
		if tell.origin != null:
			var origin := Vector2i((Vector2(tell.origin.x, tell.origin.y) * 64.0).round())
			var end := Vector2i((Vector2(tell.center.x, tell.center.y) * 64.0).round())
			result[JSON.stringify([tell.start_tick, tell.impact_tick, roundi(tell.radius * 64.0),
				origin.x, origin.y, end.x, end.y])] = true


func _position() -> Vector2:
	var at := _play._view.player.at
	return Vector2(at.x, at.y)


func _click_at(world: Vector2, button: MouseButton) -> void:
	var rect := get_viewport().get_visible_rect().grow(-95.0)
	var point := _play._stage.to_global(world)
	point = point.clamp(rect.position, rect.end)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.position = point
		click.global_position = point
		click.pressed = pressed
		get_viewport().push_input(click, true)


func _failed(stage: String) -> bool:
	print("C27_WILDBORN_ROOM_FAILED ", stage, " tick=", _play._view.tick, " position=", _position(),
		" network=", _play._network, " warnings=", _warnings.size())
	return false
