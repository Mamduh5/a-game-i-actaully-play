extends SceneTree
## Exercises normal keyboard/mouse input and reads the native rendered viewport.

const Preview := preload("preview.gd")
const Terrain := preload("terrain.gd")
const Geology := preload("geology.gd")
const SCENE := preload("high_pools.tscn")
const CUES := preload("combat_readability.gd")

var _preview: Preview
var _mode: String
var _out: String
var _checks: Array[String] = []
var _bad: Array[String] = []
var _route: Array[Dictionary] = []
var _profile_samples: Array[Dictionary] = []
var _values: Dictionary = {}
var _walk_frames: Array[int] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["frame", "verify", "exploration", "stationary", "combat"]:
		push_error("Provide a capture mode and a fresh evidence directory.")
		quit(2)
		return
	_mode = args[0]
	_out = args[1]
	_preview = SCENE.instantiate() as Preview
	root.add_child(_preview)
	_tap(KEY_H)
	if _mode == "stationary":
		_tap(KEY_Z)
	await _ticks(25)
	match _mode:
		"frame":
			await _still("overview.png")
		"stationary":
			await _stationary(false)
		"combat":
			await _combat()
		"exploration":
			await _explore()
		"verify":
			await _stationary(true)
			await _profile("paper bench and falls")
			await _explore()
			_tap(KEY_R)
			await _ticks(15)
			await _combat()
	_finish()


func _finish() -> void:
	var report := {"mode": _mode, "passed": _bad.is_empty(), "checks": _checks, "failures": _bad,
		"measurements": _values, "waypoints": _route, "runtime_samples": _profile_samples,
		"engine": Engine.get_version_info().string, "executable": OS.get_executable_path(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(), "render_size": [1920, 1080],
		"window_size": [root.size.x, root.size.y], "gait_frames": _walk_frames}
	var receipt := FileAccess.open(_out.path_join(_mode + ".json"), FileAccess.WRITE)
	if receipt == null:
		push_error("Could not save ART-04C receipt.")
		quit(2)
		return
	receipt.store_string(JSON.stringify(report, "  ") + "\n")
	receipt.close()
	print("ART04C %s: %d checks, %d arrivals, passed=%s" % [_mode, _checks.size(), _route.size(), _bad.is_empty()])
	quit(0 if _bad.is_empty() else 1)


func _stationary(test: bool) -> void:
	var origin := _preview.camera.global_transform
	var at := _preview.player()
	if test:
		_tap(KEY_M)
		await _ticks(8)
		var first := await _image()
		_check(first.save_png(_out.path_join("01-overview.png")) == OK, "Opening render saved")
		await _ticks(24)
		var held := await _image()
		_check(first.get_data() == held.get_data(), "Pausing environmental time preserves the entire frame")
		_tap(KEY_M)
		await _ticks(96)
		var moving := await _image()
		_check(moving.save_png(_out.path_join("02-environment-later.png")) == OK, "Later fixed-camera render saved")
		var motion := {}
		motion["waterfall"] = _changed(first, moving, Vector3(Terrain.FALL_X, 2.3, -10.6), Vector2i(47, 74))
		motion["water"] = _changed(first, moving, Vector3(-9.9, Terrain.WATER_LEVEL, -2.3), Vector2i(55, 38))
		motion["foam_and_mist"] = _changed(first, moving, Vector3(Terrain.FALL_X, -0.15, Terrain.FALL_FOOT + 1.05), Vector2i(60, 35))
		motion["bank_plants"] = _changed(first, moving, Vector3(-5.97, 0.47, 5.91), Vector2i(37, 33))
		motion["quiet_paper"] = _changed(first, moving, Vector3(1.92, Terrain.height(Vector2(1.92, 8.15)), 8.15), Vector2i(38, 29))
		_values["fixed_camera_changed_sample_ratios"] = motion
		_check(float(motion.waterfall) > 0.015, "Waterfall strokes animate in place")
		_check(float(motion.water) > 0.014, "Pool pigment and ripples animate")
		_check(float(motion.foam_and_mist) > 0.030, "Spray and foamy impact animate")
		_check(float(motion.bank_plants) > 0.006, "Grounded rush cluster moves in the wind")
		_check(float(motion.quiet_paper) < 0.006, "Stationary paper stays stable")
	else:
		await _ticks(880)
	_check(_preview.camera.global_transform.is_equal_approx(origin), "Fixed camera transform kept")
	_check(_preview.player().is_equal_approx(at), "Actor held one position in the stationary witness")


func _explore() -> void:
	var pitch := rad_to_deg(asin(_preview.camera.global_basis.z.y))
	_values["pitch_degrees"] = pitch
	_check(_preview.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "Runtime camera is perspective")
	_check(absf(pitch - 45.0) < 0.001, "Camera pitch is 45 degrees")
	_check(absf(_ruler() - 75.0) < 0.03, "Starting adult ruler at ART-02 default")
	_values["start_stones_px"] = [_stone_width(Geology.NEAR_STONE), _stone_width(Geology.FAR_STONE)]
	_check(_stone_width(Geology.NEAR_STONE) > _stone_width(Geology.FAR_STONE) + 14.0, "Equal stones foreshorten from the start")

	var initial := _preview.player()
	_key(KEY_W, true)
	await _ticks(32)
	_key(KEY_W, false)
	await _ticks(18)
	_check(initial.y - _preview.player().y > 1.72, "Keyboard move uses the starter motion path")
	_check(absf(_preview.player().x - initial.x) < 0.015, "Keyboard forward retains lateral position")
	await _walk("Circle to the near stone approach", Vector2(1.15, 7.73))
	await _walk("Near stone arrival", Geology.FIRST_APPROACH, "03-near-stone.png")
	_values["near_arrival_px"] = _stone_width(Geology.NEAR_STONE)
	if _mode == "verify":
		await _block("Slate face blocks at its projected footprint", Geology.NEAR_STONE, Vector2.UP,
			func(at: Vector2) -> bool: return at.y > Geology.NEAR_STONE.y + 0.83)
		await _walk("Back away from the slate face", Geology.FIRST_APPROACH)
	await _walk("Lower pool bank", Vector2(0.85, 3.7), "04-bank.png")
	if _mode == "verify":
		await _block("Pool lip blocks a dry-land sweep", Vector2(-6.5, 3.7), Vector2.LEFT, func(at: Vector2) -> bool:
			return at.x > Terrain.shore(at.y) + 0.35)
		await _walk("Return from pool contact", Vector2(0.45, 3.45))
	await _walk("Upper shore approach", Vector2(-0.56, -2.1))
	await _walk("Grotto ledge bend", Vector2(-2.9, -6.7))
	await _walk("Grotto threshold", Vector2(Terrain.CAVE_X, -8.85), "05-grotto-approach.png")
	_check(_preview.site.rock.roof_reveal < 0.02, "Roof intact on the approach")
	await _walk("Enter roofed grotto", Vector2(Terrain.CAVE_X, -13.52), "06-grotto-interior.png")
	_check(_preview.site.rock.roof_reveal > 0.95, "Roof locally reveals the traveler inside")
	if _mode == "verify":
		await _occlusion()
		await _block("Back wall arrests movement", Vector2(Terrain.CAVE_X, -17.6), Vector2.UP, func(at: Vector2) -> bool:
			return at.y > Terrain.CAVE_END + 0.55)
	await _walk("Leave the grotto", Vector2(Terrain.CAVE_X, -8.80), "07-grotto-exit.png")
	_check(_preview.site.rock.roof_reveal < 0.02, "Roof restored on exit")
	await _walk("Cross under the east shelf", Vector2(-0.12, -7.2))
	await _walk("Far stone arrival", Geology.SECOND_APPROACH, "08-far-stone.png")
	_values["far_arrival_px"] = _stone_width(Geology.FAR_STONE)
	_check(absf(float(_values.near_arrival_px) - float(_values.far_arrival_px)) < 1.2,
		"Matching arrival geometry agrees within 1.20 px")
	if _mode == "verify":
		await _block("Steep east scarp blocks a cross-slope sweep", Vector2(8.0, -10.55), Vector2.RIGHT, func(at: Vector2) -> bool:
			return at.x < Terrain.spur(at.y).x - 0.2)
	await _walk("Clear the far stone", Vector2(2.17, -10.66))
	await _walk("North of the lower scarp", Vector2(2.30, -15.05))
	await _walk("Reach the north ramp", Vector2(3.20, -19.29))
	var low := _preview.foot().y
	await _walk("Climb the north ramp", Vector2(10.51, -19.80), "09-north-ramp.png")
	await _walk("High saddle", Vector2(13.05, -17.65))
	await _walk("Overlook below the pines", Vector2(9.95, -15.15), "10-overlook.png")
	_values["overlook_rise_m"] = _preview.foot().y - low
	_check(float(_values.overlook_rise_m) >= 3.75, "Walk gains the authored overlook elevation")
	if _mode == "verify":
		await _profile("overlook with pine crowns")
	await _walk("Go around the pine contact", Vector2(12.10, -13.40))
	await _walk("Traverse the high shelf", Vector2(12.70, -10.20))
	await _walk("Round the lower pine", Vector2(12.85, -7.60))
	await _walk("Approach the south ramp", Vector2(15.55, -5.20))
	await _walk("Inside the south shoulder", Vector2(14.13, -3.75))
	await _walk("Cross the south saddle", Vector2(14.26, -2.35))
	await _walk("Upper turn of the south ramp", Vector2(15.21, 0.72))
	await _walk("Between the south ramp outcrops", Vector2(13.88, 2.70))
	await _walk("Descend the south ramp", Vector2(11.32, 4.16), "11-south-ramp.png")
	await _walk("Return to the paper clearing", Vector2(5.85, 6.25))
	await _walk("Round the near stone on the low bench", Vector2(5.94, 8.22))
	await _walk("Cross the quiet paper", Vector2(1.25, 8.70))
	await _walk("Finish on the bench", Preview.SPAWN, "12-return.png")
	_check(absf(_preview.foot().y - Terrain.height(Preview.SPAWN)) < 0.025, "Loop returns to the low plane")
	_check(_walk_frames.size() == 4, "All four Undying stride cels shown")
	await _ticks(25)


func _combat() -> void:
	if _mode == "verify":
		_tap(KEY_Z)
		await _ticks(12)
		await _still("13-wide-view.png")
		_tap(KEY_X)
		await _ticks(9)
	_tap(KEY_T)
	await _ticks(8)
	_check(_preview.site.cues.visible, "Temporary combat cues toggle on")
	if _mode == "verify":
		await _profile("bench with combat warnings")
	for sample: Array in [[KEY_Z, 60.0], [KEY_X, 75.0], [KEY_C, 90.0]]:
		_tap(sample[0])
		await _ticks(13)
		var expected := float(sample[1])
		_check(absf(_ruler() - expected) < 0.036, "Calibrated %.0f px ruler" % expected)
		if _mode == "verify":
			_preview.seconds = 1.25
			_preview.environment_paused = true
			await _ticks(5)
			var visible_rows := await _actor_rows()
			_values["contrast_rows_%d" % int(expected)] = visible_rows
			_check(absf(visible_rows - expected) <= 11.0, "Traveler legible at %.0f px" % expected)
			var tells := await _image()
			_preview.site.cues.hide()
			var bare := await _image()
			_preview.site.cues.show()
			var cue := CUES.RING_AT
			var origin := Vector3(cue.x, Terrain.height(cue), cue.y)
			var change := _changed(tells, bare, origin, Vector2i(55, 36))
			_values["combat_disk_changed_ratio_%d" % int(expected)] = change
			_check(change > 0.25, "Warning disk visible on paper at %.0f px" % expected)
			_check(tells.save_png(_out.path_join("combat-%d.png" % int(expected))) == OK, "Combat frame saved")
			_preview.environment_paused = false
		else:
			await _ticks(78)
			if expected == 75.0:
				_key(KEY_A, true)
				await _ticks(28)
				_key(KEY_A, false)
				await _ticks(27)
				_key(KEY_D, true)
				await _ticks(28)
				_key(KEY_D, false)
			await _ticks(120)
	_tap(KEY_T)
	await _ticks(8)
	_check(not _preview.site.cues.visible, "Temporary combat cues toggle off")


func _occlusion() -> void:
	_preview.environment_paused = true
	var visible := await _actor_rows()
	_preview.set_process(false)
	_preview.site.rock.apply_roof_coverage(0.0)
	await RenderingServer.frame_post_draw
	var covered := await _actor_rows()
	_preview.set_process(true)
	_preview.environment_paused = false
	_values["cave_visible_rows"] = visible
	_values["cave_covered_rows"] = covered
	_check(visible >= 57 and covered < visible - 20, "Cave geometry blocks view until local roof reveal")


func _actor_rows() -> int:
	var active := await _image()
	_preview.actor.hide()
	var empty := await _image()
	_preview.actor.show()
	var pixel := Vector2i(_preview.camera.unproject_position(_preview.foot()))
	var rows := 0
	for y: int in range(pixel.y - 107, pixel.y + 6):
		for x: int in range(pixel.x - 32, pixel.x + 33):
			if _distance(active.get_pixel(x, y), empty.get_pixel(x, y)) > 0.038:
				rows += 1
				break
	return rows


func _profile(label: String) -> void:
	var stamp := Time.get_ticks_usec()
	var rid := _preview.canvas.get_viewport_rid()
	var wall: Array[float] = []
	var calls: Array[int] = []
	var triangles: Array[int] = []
	for index: int in 120:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		wall.append((now - stamp) / 1000.0)
		stamp = now
		calls.append(RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		triangles.append(RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	wall.sort()
	_profile_samples.append({"sample": label, "frames": wall.size(), "wall_median_ms": wall[60],
		"wall_p95_ms": wall[113], "draw_calls_min": calls.min(), "draw_calls_max": calls.max(),
		"primitives_max": triangles.max(), "texture_bytes": RenderingServer.get_rendering_info(
			RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), "allocator_bytes": OS.get_static_memory_usage()})


func _walk(label: String, destination: Vector2, photo: String = "") -> void:
	# Reach cropped destinations through visible clicks on the same approach line.
	for split: int in 4:
		if _in_window(destination):
			break
		var partial := _preview.player().lerp(destination, 0.45)
		if not _in_window(partial):
			break
		if not await _walk_to(label + " approach", partial, false):
			break
	await _walk_to(label, destination, not photo.is_empty())
	if not photo.is_empty() and _mode == "verify":
		await _still(photo)


func _walk_to(label: String, destination: Vector2, observation: bool) -> bool:
	var here := _preview.player()
	var previous := here
	var height := Terrain.height(previous)
	var grade := 0.0
	var ticks := 0
	_click(destination)
	var cap := ceili(here.distance_to(destination) * 19.0) + 90
	while _preview.player().distance_to(destination) >= 0.064 and ticks < cap:
		await _ticks(1)
		var at := _preview.player()
		var next := Terrain.height(at)
		if at.distance_to(previous) > 0.008:
			grade = maxf(grade, absf(next - height) / at.distance_to(previous))
		height = next
		previous = at
		ticks += 1
	await _ticks(29 if observation else 9)
	var result := _preview.player()
	var arrived := result.distance_to(destination) < 0.095
	_check(arrived, "%s reached %s of %s" % [label, result, destination])
	_route.append({"label": label, "at_m": [result.x, result.y], "height_m": _preview.foot().y,
		"max_grade_degrees": rad_to_deg(atan(grade)), "physics_ticks": ticks, "arrived": arrived})
	return arrived


func _block(label: String, destination: Vector2, forward: Vector2, limit: Callable) -> void:
	var initial := _preview.player()
	_click(destination)
	await _ticks(92)
	var reached := _preview.player()
	_check((reached - initial).dot(forward) > 0.35 and bool(limit.call(reached)), label)


func _stone_width(at: Vector2) -> float:
	var centre := Vector3(at.x, Terrain.height(at) + 0.35, at.y)
	var offset := Vector3.RIGHT * Geology.STONE_WIDTH * 0.5
	return _preview.camera.unproject_position(centre + offset).distance_to(_preview.camera.unproject_position(centre - offset))


func _ruler() -> float:
	var foot := _preview.foot()
	return _preview.camera.unproject_position(foot).distance_to(
		_preview.camera.unproject_position(foot + Vector3.UP * Preview.ADULT_HEIGHT))


func _click(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.position = _preview.window_point(at)
	event.global_position = event.position
	event.pressed = true
	_check(_in_window(at), "Input waypoint falls within the viewport")
	Input.parse_input_event(event)
	var release := event.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func _in_window(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, Vector2(root.size)).grow(-4.0).has_point(_preview.window_point(at))


func _key(code: Key, held: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = held
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _ticks(amount: int) -> void:
	for index: int in amount:
		await physics_frame
		if _preview.frame_index not in _walk_frames:
			_walk_frames.append(_preview.frame_index)


func _image() -> Image:
	await RenderingServer.frame_post_draw
	return _preview.canvas.get_texture().get_image()


func _still(filename: String) -> void:
	var shot := await _image()
	_check(shot.get_size() == Vector2i(Preview.FRAME)
		and shot.save_png(_out.path_join(filename)) == OK, "Render saved " + filename)


func _changed(first: Image, later: Image, point: Vector3, radius: Vector2i) -> float:
	var c := Vector2i(_preview.camera.unproject_position(point))
	var rect := Rect2i(c - radius, radius * 2).intersection(Rect2i(Vector2i.ZERO, first.get_size()))
	var count := 0
	var differ := 0
	for y: int in range(rect.position.y, rect.end.y, 2):
		for x: int in range(rect.position.x, rect.end.x, 2):
			count += 1
			differ += int(_distance(first.get_pixel(x, y), later.get_pixel(x, y)) > 0.026)
	return float(differ) / maxi(1, count)


static func _distance(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


func _check(ok: bool, label: String) -> void:
	_checks.append(label)
	if not ok:
		_bad.append(label)
		push_warning(label)
