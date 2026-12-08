extends SceneTree
## Drives public input and captures closed outcomes plus rendered evidence.

const Pilot := preload("pilot.gd")
const Trial := preload("trial.gd")
const Site := preload("site.gd")
const SCENE := preload("kite_weir.tscn")
const COURT := Vector2(-3.05, 3.15)
const SLATE := Vector2(-14.56, -3.75)
const MASONRY := Vector2(3.4, -2.7)
const FIRST_APPEARANCE := Vector2(1.0, 0.2)

var pilot: Pilot
var destination: String
var checks: Dictionary[String, bool] = {}
var receipts: Dictionary = {}
var _timing_start_tick: int
var _timing_last_tick: int
var _timing_clear_tick := -1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		quit(2)
		return
	destination = args[1]
	match args[0]:
		"stills":
			await _plates()
			await _fight(1, false, true)
		"movie":
			await _fight(1, false, false)
			await _fight(3, true, false)
		"verify":
			await _fight(1, false, false)
			await _fight(3, true, false)
			await _contacts()
		"timing":
			for setting: Array in [[false, false], [false, true], [true, false], [true, true]]:
				await _timed(setting[0], setting[1])
		_:
			quit(2)
			return
	receipts["checks"] = checks
	receipts["passed"] = not checks.is_empty() and not checks.values().has(false)
	var file := FileAccess.open(destination.path_join(args[0] + ".json"), FileAccess.WRITE)
	if file == null:
		quit(2)
		return
	file.store_string(JSON.stringify(receipts, "\t") + "\n")
	file.close()
	print("KITE_WEIR_FOLLOWUP ", JSON.stringify(receipts))
	quit(0 if receipts.passed else 1)


func _new_pilot(count: int = 1, polished: bool = true, diagnostic: int = 1,
		dark: bool = false, reduced: bool = false) -> void:
	if is_instance_valid(pilot):
		pilot.free()
	pilot = SCENE.instantiate() as Pilot
	pilot.group_size = count
	pilot.site.polished = polished
	pilot.site.daylight_diagnostic = diagnostic
	pilot.set_night(dark, true)
	root.add_child(pilot)
	pilot.set_graphics(reduced)
	await process_frame


func _plates() -> void:
	var tags := ["slate", "masonry", "daylight"]
	var locations := [SLATE, MASONRY, COURT]
	for version: bool in [false, true]:
		await _new_pilot(1, version)
		pilot.show_controls(false)
		pilot.combat.hide()
		pilot._foot.hide()
		for index: int in tags.size():
			pilot.lens = 2 if index < 2 else 1
			pilot.lock_review_frame(locations[index])
			await _still(tags[index] + ("-after" if version else "-before"))
	for diagnostic: int in [2, 3]:
		await _new_pilot(1, true, diagnostic)
		pilot.show_controls(false)
		pilot.combat.hide()
		pilot._foot.hide()
		pilot.lock_review_frame(COURT)
		await _still("daylight-no-veil" if diagnostic == 2 else "daylight-neutral-direction")


func _fight(count: int, dark: bool, stills: bool) -> void:
	await _new_pilot(count, true, 1, dark)
	var tag := "single" if count == 1 else "group"
	var start := pilot.player()
	# Walk through the real input router. Stop on the first committed tell, so
	# this controlled witness demonstrates damage as well as player offense.
	_click(FIRST_APPEARANCE)
	var moving_stills := false
	while pilot.view.threats.is_empty() and pilot.view.tick < 190 and not pilot.view.defeated and not pilot.adapter_failed:
		if stills and not moving_stills and pilot.view.tick >= 64:
			await _combat_readability("enemy-movement")
			moving_stills = true
		await physics_frame
	var moved := pilot.player().distance_to(start)
	checks[tag + "_movement_into_court"] = moved > 0.85
	checks[tag + "_authoritative_warning"] = not pilot.view.threats.is_empty()
	if not pilot.view.threats.is_empty():
		var warning := pilot.view.threats[0]
		receipts[tag + "_first_tell"] = {"start": warning.start_tick, "impact": warning.impact_tick,
			"radius_units": warning.radius, "x": warning.center.x, "y": warning.center.y}
		var prep_visible := false
		var enemy_moved := false
		for fighter: StarterEncounter.Fighter in pilot.view.others:
			prep_visible = prep_visible or fighter.attack_preparing
			for index: int in count:
				if fighter.id == Trial.enemy_id(index):
					enemy_moved = enemy_moved or pilot.trial.to_site(fighter.at).distance_to(Trial.ENEMIES[index]) > 0.2
		checks[tag + "_visible_attack_preparation"] = prep_visible
		checks[tag + "_enemy_approached_through_authority"] = enemy_moved
		_click(pilot.player())
		if stills:
			await _wait_ticks(9)
			await _combat_readability("combat")
		await _wait_until(warning.impact_tick + 6)
	var took_damage := pilot.view.player.hp.compare(pilot.view.player.maximum) < 0
	checks[tag + "_received_authoritative_damage"] = took_damage
	var before_strike := pilot.view.tick
	var sword_seen := false
	while not pilot.view.cleared and not pilot.view.defeated and pilot.view.tick < before_strike + 380 and not pilot.adapter_failed:
		if pilot.view.tick % 18 == 0:
			var closest := _closest_enemy()
			if closest.is_finite():
				_click(closest)
		for cue: StarterCombat.Cue in pilot.view.cues:
			sword_seen = sword_seen or cue.id == &"W01"
		await physics_frame
	for cue: StarterCombat.Cue in pilot.view.cues:
		sword_seen = sword_seen or cue.id == &"W01"
	checks[tag + "_sword_cue"] = sword_seen
	checks[tag + "_authority_cleared"] = pilot.view.cleared
	var position_on_clear := pilot.player()
	_click(Vector2(-2.5, 2.25))
	await _wait_ticks(122)
	checks[tag + "_moved_after_death"] = pilot.player().distance_to(position_on_clear) > 1.4
	var hits: Array[Dictionary] = []
	var kills := 0
	for event: Dictionary in pilot.accepted_hits:
		hits.append({"tick": event.at, "family": String(event.family), "owner": String(event.owner),
			"target": String(event.target), "eliminated": event.eliminated})
		if event.family == &"W01" and event.eliminated:
			kills += 1
	checks[tag + "_sword_deaths"] = kills == count
	receipts[tag] = {"hits": hits, "kills": kills, "player_hp": pilot.view.player.hp.magnitude_text(),
		"approach_m": moved, "movement_after_clear_m": pilot.player().distance_to(position_on_clear),
		"closed_tick": pilot.view.tick, "traversed_m": pilot.travel}


func _combat_readability(name: String) -> void:
	var at := pilot.player()
	pilot.lock_review_frame(at)
	var comparison_tick := pilot.view.tick
	var camera := pilot.camera.global_transform
	var fov := pilot.camera.fov
	await _still(name + "-day")
	pilot.set_night(true, true)
	pilot.lock_review_frame(at)
	await _still(name + "-night")
	checks[name + "_matched_camera_and_tick"] = pilot.view.tick == comparison_tick and pilot.camera.global_transform == camera and pilot.camera.fov == fov
	pilot.set_night(false, true)
	pilot.review_frame = false
	pilot.set_process(true)
	pilot.set_physics_process(true)


func _contacts() -> void:
	await _new_pilot()
	var start := pilot.trial.to_game(Vector2(0.03, -4.6))
	var finish := pilot.trial.to_game(Vector2(0.03, -6.1))
	var geometry := pilot.trial.floor.geometry()
	var covered := geometry.certify_frozen_path(Trial.REALM, start, finish, WorldExploration.STARTER_RADIUS,
		WorldExploration.BLOCKER)
	checks["plinth_blocks_production_swept_footprint"] = covered != null and not covered.contacts.is_empty()
	var stride := geometry.certify_frozen_path(Trial.REALM, pilot.trial.to_game(Trial.SPAWN),
		pilot.trial.to_game(FIRST_APPEARANCE), WorldExploration.STARTER_RADIUS, WorldExploration.BLOCKER)
	checks["approach_preserves_production_footprint"] = stride != null and stride.contacts.is_empty() and stride.unresolved.is_empty()
	var p := Vector2(0.43, -1.38)
	var recovered := pilot.trial.to_site(pilot.trial.to_game(p))
	checks["logical_world_round_trip"] = recovered.distance_to(p) < 0.00001
	var picked := pilot._pick(pilot.window_point(p))
	checks["camera_to_ground_round_trip"] = picked.distance_to(p) < 0.002
	await _wait_ticks(10)
	var start_x := pilot.player().x
	_key(KEY_A, true)
	await _wait_ticks(80)
	_key(KEY_A, false)
	await _wait_ticks(4)
	var west_limit := Trial.BOUNDS.position.x + WorldExploration.STARTER_RADIUS / Site.METRE
	checks["keyboard_uses_router_and_stops_at_extent"] = start_x - pilot.player().x > 1.0 and absf(pilot.player().x - west_limit) < 0.02


func _timed(dark: bool, reduced: bool) -> void:
	await _new_pilot(3, true, 1, dark, reduced)
	var label := ("night" if dark else "day") + ("_reduced" if reduced else "_full")
	await _wait_ticks(60)
	_timing_start_tick = pilot.view.tick
	_timing_last_tick = -1
	_timing_clear_tick = -1
	physics_frame.connect(_drive_timing)
	var trials := PackedFloat64Array()
	var peak_draws := 0
	var peak_objects := 0
	var peak_primitives := 0
	var peak_video := 0
	var texture_bytes := 0
	var last := Time.get_ticks_usec()
	var began := last
	var warning_frames := 0
	while pilot.view.tick < _timing_start_tick + 600 and not pilot.view.defeated and not pilot.adapter_failed:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		trials.append(float(now - last) / 1000.0)
		last = now
		if not pilot.view.threats.is_empty():
			warning_frames += 1
		peak_draws = maxi(peak_draws, pilot.stage.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		peak_objects = maxi(peak_objects, pilot.stage.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME))
		peak_primitives = maxi(peak_primitives, pilot.stage.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		peak_video = maxi(peak_video, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
		texture_bytes = maxi(texture_bytes, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
	physics_frame.disconnect(_drive_timing)
	var duration := float(last - began) / 1000000.0
	trials.sort()
	var count := trials.size()
	checks[label + "_sustained_encounter"] = duration >= 8.0 and pilot.view.cleared and warning_frames > 0 and not pilot.adapter_failed
	if count == 0:
		return
	receipts[label] = {"frames": count, "duration_s": duration, "physics_ticks": pilot.view.tick - _timing_start_tick,
		"frame_ms_p50": trials[ceili(count * 0.50) - 1], "frame_ms_p95": trials[ceili(count * 0.95) - 1],
		"frame_ms_p99": trials[ceili(count * 0.99) - 1], "worst_frame_ms": trials[-1],
		"peak_draws": peak_draws, "peak_objects": peak_objects, "peak_primitives": peak_primitives,
		"peak_video_bytes": peak_video, "peak_texture_bytes": texture_bytes,
		"accepted_damage_events": pilot.accepted_hits.size(), "warning_frames": warning_frames,
		"court_cleared": pilot.view.cleared, "travel_m": pilot.travel,
		"clear_tick": _timing_clear_tick,
		"viewport": str(pilot.stage.size), "window": str(root.size),
		"adapter": RenderingServer.get_video_adapter_name(), "api": RenderingServer.get_video_adapter_api_version(),
		"cpu": OS.get_processor_name(), "engine": Engine.get_version_info()["string"]}


func _drive_timing() -> void:
	var tick := pilot.view.tick - _timing_start_tick
	if tick < 0 or tick == _timing_last_tick:
		return
	_timing_last_tick = tick
	if tick == 0:
		_click(FIRST_APPEARANCE)
	elif pilot.view.cleared:
		if _timing_clear_tick < 0:
			_timing_clear_tick = tick
		var since_clear := tick - _timing_clear_tick
		if since_clear % 110 == 0:
			var route := [Vector2(-2.8, 2.1), Vector2(1.15, -2.52), Vector2(3.05, 2.2)]
			var index := floori(float(since_clear) / 110.0) % route.size()
			_click(route[index])
	elif tick >= 80 and tick % 20 == 0:
		var goal := _closest_enemy()
		if goal.is_finite():
			_click(goal)


func _closest_enemy() -> Vector2:
	var best := Vector2.INF
	var player := pilot.player()
	for fighter: StarterEncounter.Fighter in pilot.view.others:
		var point := pilot.trial.to_site(fighter.at)
		if point.distance_squared_to(player) < best.distance_squared_to(player):
			best = point
	return best


func _wait_until(tick: int) -> void:
	while pilot.view.tick < tick and not pilot.view.defeated and not pilot.adapter_failed:
		await physics_frame


func _wait_ticks(duration: int) -> void:
	await _wait_until(pilot.view.tick + duration)


func _click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.position = pilot.window_point(point)
	event.global_position = event.position
	event.pressed = true
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT
	root.push_input(event, true)
	var released := event.duplicate() as InputEventMouseButton
	released.pressed = false
	released.button_mask = 0
	root.push_input(released, true)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _still(name: String) -> void:
	for frame: int in 3:
		await RenderingServer.frame_post_draw
	var image := pilot.stage.get_texture().get_image()
	checks[name + "_saved"] = image != null and image.save_png(destination.path_join(name + ".png")) == OK
