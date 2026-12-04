extends SceneTree
## Review receipts drive the playable scene with the same device events the launcher uses.

const Preview := preload("preview.gd")
const Site := preload("site.gd")
const SCENE := preload("regional_review.tscn")
const HighPools := preload("res://dev/fixtures/art_04c/preview.gd")
const HIGH_POOLS := preload("res://dev/fixtures/art_04c/high_pools.tscn")
const REGION_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3]
const LIGHT_KEYS: Array[Key] = [KEY_4, KEY_5, KEY_6]
const LIGHT_NAMES: Array[String] = ["day", "dusk", "night"]
const LENS_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]
const REGIONS: Array[String] = ["wilds", "expanse", "forgotten"]

var _preview: Preview
var _mode: String
var _out: String
var _checks: Array[String] = []
var _bad: Array[String] = []
var _route: Array[Dictionary] = []
var _profiles: Array[Dictionary] = []
var _measure: Dictionary = {}
var _stride_cels: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["frame", "verify", "legacy", "wilds", "expanse", "forgotten"]:
		push_error("Provide a capture mode and fresh evidence directory.")
		quit(2)
		return
	_mode = args[0]
	_out = args[1]
	if _mode == "legacy":
		await _high_pools()
	else:
		_preview = SCENE.instantiate() as Preview
		root.add_child(_preview)
		await _ticks(12)
		if _mode == "frame":
			await _launcher_controls()
		if _mode == "frame" or _mode == "verify":
			_tap(KEY_H)
			for index: int in 3:
				_tap(REGION_KEYS[index])
				await _ticks(12)
				_check(_preview.region == index, "Region key selects " + REGIONS[index])
				if _mode == "frame":
					await _still(REGIONS[index] + "-day.png")
				else:
					await _verify(index)
		else:
			await _clip(REGIONS.find(_mode))
	_finish()


func _verify(index: int) -> void:
	var name := REGIONS[index]
	var observations := {}
	_measure[name] = observations
	var site := _preview.site
	var pitch := rad_to_deg(asin(_preview.camera.global_basis.z.y))
	observations["pitch_degrees"] = pitch
	_check(_preview.camera.projection == Camera3D.PROJECTION_PERSPECTIVE and absf(pitch - 45.0) < 0.002, name + " perspective is 45°")
	var biggest_gap := _worst_gap(site.roots)
	var foundation_gap := _worst_gap(site.supports)
	observations["root_contacts"] = site.roots
	observations["solid_contacts"] = site.supports
	observations["ecology_filter_exclusions"] = site.rejected_plants
	_check((index == 1 or site.roots.size() > 25) and biggest_gap < 0.001, name + " painted roots meet the sampled surface")
	_check(is_finite(foundation_gap) and foundation_gap < 0.005, name + " foundations and modeled roots meet the sampled surface")
	var widths := [_marker_width(Site.MARK_NEAR), _marker_width(Site.MARK_FAR)]
	observations["spawn_marker_widths_px"] = widths
	_check(float(widths[0]) - float(widths[1]) > 13.0, name + " metre markers foreshorten at distance")
	_tap(KEY_M)
	var day := await _image()
	await _ticks(16)
	var frozen := await _image()
	_check(day.get_data() == frozen.get_data(), name + " hold freezes the rendered environment")
	_check(day.save_png(_out.path_join(name + "-day.png")) == OK, name + " daylight saved")
	_tap(KEY_M)
	await _profile(name + " day, clear")
	var camera := _preview.camera.global_transform
	var old_sun := site.atmosphere.sun.rotation
	_tap(KEY_5)
	await _ticks(43)
	var mid := _preview.phase
	_check(mid > 0.25 and mid < 0.64, name + " day to dusk passes through intermediate lighting")
	await _settle_light(1.0)
	var dusk := await _image()
	_check(dusk.save_png(_out.path_join(name + "-dusk.png")) == OK, name + " dusk saved")
	_check(site.atmosphere.sun.rotation.distance_to(old_sun) > 0.34, name + " light direction changes")
	_tap(KEY_6)
	await _settle_light(2.0)
	var night := await _image()
	_check(night.save_png(_out.path_join(name + "-night.png")) == OK, name + " night saved")
	var day_to_dusk := _difference(day, dusk, Rect2i(330, 170, 1230, 770), 12, 0.052)
	var dusk_to_night := _difference(dusk, night, Rect2i(330, 170, 1230, 770), 12, 0.052)
	observations["time_changed_ratios"] = [day_to_dusk, dusk_to_night]
	_check(day_to_dusk > 0.15 and dusk_to_night > 0.15, name + " native captures distinguish the three light states")
	_tap(KEY_P)
	await _ticks(52)
	_check(_preview.weather > 0.22 and _preview.weather < 0.49, name + " weather enters on a continuous blend")
	await _settle_weather(1.0)
	var weather_early := await _image()
	var wheel_early := site.wheel.rotation.z if site.wheel != null else 0.0
	var weight_early := site.weight.position.y if site.weight != null else 0.0
	await _ticks(95)
	var weather_late := await _image()
	var animated := _difference(weather_early, weather_late, Rect2i(185, 90, 1525, 904), 4, 0.025)
	observations["stationary_weather_motion_ratio"] = animated
	_check(animated > 0.002, name + " motion changes stationary native frames")
	if index == 1:
		observations["wheel_rotation_radians"] = absf(site.wheel.rotation.z - wheel_early)
		observations["weight_travel_m"] = absf(site.weight.position.y - weight_early)
		_check(float(observations.wheel_rotation_radians) > 0.28 and float(observations.weight_travel_m) > 0.11, name + " wheel and suspended weight move")
	_check(_preview.camera.global_transform.is_equal_approx(camera), name + " stationary comparison holds the camera")
	_check(weather_late.save_png(_out.path_join(name + "-weather.png")) == OK, name + " weather saved")
	await _profile(name + " night, " + Site.WEATHER[index])
	_tap(KEY_T)
	_tap(KEY_M)
	_preview.seconds = 0.47
	var readings := []
	for lens: int in 3:
		_tap(LENS_KEYS[lens])
		await _ticks(5)
		var shot := await _image()
		var ruler := _ruler()
		var traveler := await _actor_rows(shot)
		_preview.site.cues.hide()
		var bare := await _image()
		_preview.site.cues.show()
		var disk := _cue_ratio(shot, bare, Vector2(-0.55, 3.66), Vector2i(58, 39))
		var lane := _cue_ratio(shot, bare, Vector2(3.65, 3.35), Vector2i(43, 49))
		readings.append({"lens_px": ruler, "actor_visible_rows": traveler, "disk_change": disk, "lane_change": lane})
		_check(absf(ruler - Preview.ZOOM[lens]) < 0.04, "%s projected %.0f px ruler" % [name, Preview.ZOOM[lens]])
		_check(traveler >= Preview.ZOOM[lens] - 12.0, "%s traveler visible at lens %d in night weather" % [name, lens + 1])
		_check(disk > 0.15 and lane > 0.13, "%s circle and lane visible at lens %d" % [name, lens + 1])
		_check(shot.save_png(_out.path_join("%s-warning-%d.png" % [name, int(Preview.ZOOM[lens])])) == OK,
			"%s warning frame %d saved" % [name, lens + 1])
	observations["night_weather_warnings"] = readings
	_tap(KEY_T)
	_tap(KEY_M)
	_tap(KEY_P)
	_tap(KEY_4)
	_tap(KEY_X)
	await _settle_light(0.0)
	await _settle_weather(0.0)
	_tap(KEY_O)
	await _ticks(94)
	observations["automatic_phase_after_94_physics_ticks"] = _preview.phase
	_check(_preview.phase > 0.16 and _preview.phase < 0.40, name + " automatic clock advances")
	_tap(KEY_4)
	await _route_study(index, true)


func _route_study(index: int, full: bool) -> void:
	var name := REGIONS[index]
	var begin := _preview.player()
	var start := _preview.foot().y
	_key(KEY_W, true)
	await _ticks(32)
	_key(KEY_W, false)
	await _ticks(10)
	_check(_preview.player().y < begin.y - 1.65, name + " continuous device movement")
	if full:
		await _walk("Near marker approach", Site.MARK_NEAR + Vector2.DOWN * 2.25)
		var near := _marker_width(Site.MARK_NEAR)
		await _walk("Central clearing", Vector2(0.4, 4.1))
		await _walk("Main travel line", Vector2(0.7, -2.3))
		await _walk("Far marker approach", Site.MARK_FAR + Vector2.DOWN * 2.25)
		var far := _marker_width(Site.MARK_FAR)
		_measure[name]["matching_arrival_widths_px"] = [near, far]
		_check(absf(near - far) < 2.1, name + " arrival perspective agrees to 2.1 px")
	match index:
		0:
			await _walk("Through the root clearing", Vector2(0.65, -7.85))
			await _walk("Fork at the raised shelf", Vector2(0.85, -13.72))
			await _walk("Eastern fern shelf", Vector2(5.18, -15.05))
		1:
			await _walk("Down the nave", Vector2(0.57, -6.7))
			await _walk("Through the intake arch", Vector2(0.61, -13.7))
			if full:
				var revealed: float = _preview.site._vault_paint.get_shader_parameter("roof_reveal")
				_check(revealed > 0.92, "Runic vault aperture follows the traveler inside")
				await _still("expanse-vault.png")
			await _walk("Return to the chamber", Vector2(0.62, -6.03))
			await _walk("Oak gallery ramp", Vector2(-4.72, -6.03))
			await _walk("Oak gallery landing", Vector2(-8.48, -5.80))
		_:
			await _walk("Through the broken burial gate", Vector2(3.05, -10.80))
			await _walk("Far edge of the burial court", Vector2(1.44, -14.25))
			await _walk("Leave the enclosure toward lower ground", Vector2(-3.44, -14.1))
			var low_start := _preview.foot().y
			await _walk("Descend the dry meander", Vector2(-7.48, -12.72))
			if full:
				_measure[name]["channel_descent_m"] = low_start - _preview.foot().y
				_check(low_start - _preview.foot().y > 0.44, name + " dry channel descends below the court")
	if full:
		_measure[name]["terminal_height_delta_m"] = _preview.foot().y - start
		_check(absf(_preview.foot().y - start) > 0.36, name + " route changes actual foot elevation")
		_check(_stride_cels.size() == 4, name + " normal travel draws all four gait cels")
		await _still(name + "-arrival.png")
		await _collision(index)
		_stride_cels.clear()


func _collision(index: int) -> void:
	var direction: Vector2
	var destination: Vector2
	var boundary: float
	if index == 0:
		await _walk("Root contact approach", Vector2(4.35, -15.10))
		await _walk("Root contact start", Vector2(3.1, -6.02))
		destination = Vector2(7.6, -6.0)
		direction = Vector2.RIGHT
		boundary = 5.1
	elif index == 1:
		await _walk("Return off the west gallery", Vector2(-4.31, -5.98))
		await _walk("Behind the arch piers", Vector2(1.80, -5.98))
		await _walk("Machine bed approach", Vector2(1.80, -4.30))
		destination = Vector2(8.1, -4.3)
		direction = Vector2.RIGHT
		boundary = 5.33
	else:
		await _walk("Burial wall outside approach", Vector2(-5.3, -11.9))
		await _walk("Burial wall start", Vector2(-0.95, -9.43))
		destination = Vector2(-0.95, -7.40)
		direction = Vector2.DOWN
		boundary = -7.84
	var previous := _preview.player()
	_click(destination)
	await _ticks(99)
	var stopped := _preview.player()
	var axis := stopped.dot(direction)
	var name := REGIONS[index]
	_measure[name]["blocked_sweep"] = {"from_m": [previous.x, previous.y], "stopped_m": [stopped.x, stopped.y],
		"requested_m": [destination.x, destination.y]}
	_check((stopped - previous).dot(direction) > 0.26 and axis < boundary and stopped.distance_to(destination) > 0.56,
		name + " swept contact physically stops at the visible structure")


func _clip(index: int) -> void:
	_tap(REGION_KEYS[index])
	await _ticks(75)
	_tap(KEY_P)
	_tap(KEY_O)
	await _ticks(780)
	_tap(KEY_5)
	_tap(KEY_T)
	await _settle_light(1.0)
	await _ticks(84)
	_tap(KEY_T)
	await _route_study(index, false)
	await _ticks(80)


func _high_pools() -> void:
	var preview := HIGH_POOLS.instantiate() as HighPools
	root.add_child(preview)
	var placed := preview._geometry.commit_circle_pose(HighPools.PLAYER, 0, HighPools._point(Vector2(9.95, -15.15)))
	preview._present(0.0, true)
	preview.environment_paused = true
	var gaps: Array[float] = preview.site.plants.tree_root_gaps
	var worst := -INF
	for gap: float in gaps:
		worst = maxf(worst, gap)
	_measure["ART-04C corrected painted pine contacts_m"] = gaps
	_check(placed and gaps.size() >= 12 and worst <= 0.001, "ART-04C pine contact follows sampled terrain across the foot profile")
	for lens: int in 3:
		preview.lens = lens
		await _ticks(10)
		await RenderingServer.frame_post_draw
		var shot := preview.canvas.get_texture().get_image()
		_check(shot.save_png(_out.path_join("high-pools-root-%d.png" % int(Preview.ZOOM[lens]))) == OK,
			"ART-04C pine terrain retest at lens %d" % (lens + 1))


func _settle_light(phase: float) -> void:
	for tick: int in 270:
		if is_equal_approx(_preview.phase, phase):
			return
		await _ticks(1)
	_check(false, "Light target %.1f settles" % phase)


func _settle_weather(amount: float) -> void:
	for tick: int in 205:
		if is_equal_approx(_preview.weather, amount):
			return
		await _ticks(1)
	_check(false, "Weather target %.1f settles" % amount)


func _walk(name: String, destination: Vector2) -> void:
	# The foot is low in the frame. Backtracking needs shorter visible clicks.
	for split: int in 16:
		if _in_window(destination):
			break
		var current := _preview.player()
		var partial := current.move_toward(destination, 2.02)
		if not _in_window(partial):
			partial = current.move_toward(destination, 0.96)
			if not _in_window(partial):
				break
		if not await _walk_to(name + " approach", partial):
			break
	await _walk_to(name, destination)


func _walk_to(label: String, destination: Vector2) -> bool:
	var begin := _preview.player()
	var point := begin
	var height := _preview.site.ground.height(point)
	var longest_step := 0.0
	var grade := 0.0
	_click(destination)
	var ticks := 0
	var cap := ceili(begin.distance_to(destination) * 15.0) + 65
	while _preview.player().distance_to(destination) >= 0.067 and ticks < cap:
		await _ticks(1)
		var next := _preview.player()
		var next_height := _preview.site.ground.height(next)
		var distance := point.distance_to(next)
		longest_step = maxf(longest_step, distance)
		if distance > 0.006:
			grade = maxf(grade, absf(next_height - height) / distance)
		point = next
		height = next_height
		ticks += 1
	await _ticks(15)
	var actual := _preview.player()
	var arrived := actual.distance_to(destination) < 0.10
	_check(arrived and longest_step < 0.17, "%s [%s] reaches %s of %s" % [label, REGIONS[_preview.region], actual, destination])
	_route.append({"region": REGIONS[_preview.region], "label": label, "target_m": [destination.x, destination.y],
		"actual_m": [actual.x, actual.y], "foot_height_m": _preview.foot().y, "maximum_tick_m": longest_step,
		"maximum_grade_degrees": rad_to_deg(atan(grade)), "physics_ticks": ticks, "arrived": arrived})
	return arrived


func _profile(label: String) -> void:
	await _ticks(12)
	var stamp := Time.get_ticks_usec()
	var rid := _preview.canvas.get_viewport_rid()
	var wall: Array[float] = []
	var draws: Array[int] = []
	var primitives: Array[int] = []
	for frame: int in 75:
		await RenderingServer.frame_post_draw
		var elapsed := Time.get_ticks_usec()
		wall.append((elapsed - stamp) / 1000.0)
		stamp = elapsed
		draws.append(RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		primitives.append(RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	wall.sort()
	_profiles.append({"label": label, "sample_frames": wall.size(), "wall_p50_ms": wall[37], "wall_p95_ms": wall[71],
		"draw_calls_min": draws.min(), "draw_calls_max": draws.max(), "primitives_max": primitives.max(),
		"texture_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"buffer_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED),
		"allocator_bytes": OS.get_static_memory_usage()})


func _actor_rows(active: Image) -> int:
	_preview.actor.hide()
	var empty := await _image()
	_preview.actor.show()
	var foot := Vector2i(_preview.camera.unproject_position(_preview.foot()))
	var rows := 0
	for y: int in range(foot.y - 108, foot.y + 6):
		for x: int in range(foot.x - 35, foot.x + 36):
			if _color_gap(active.get_pixel(x, y), empty.get_pixel(x, y)) > 0.038:
				rows += 1
				break
	return rows


func _cue_ratio(a: Image, b: Image, at: Vector2, half: Vector2i) -> float:
	var p := Vector2i(_preview.camera.unproject_position(Vector3(at.x, _preview.site.ground.height(at), at.y)))
	return _difference(a, b, Rect2i(p - half, half * 2), 2, 0.035)


func _marker_width(at: Vector2) -> float:
	var center := Vector3(at.x, _preview.site.ground.height(at) + 0.14, at.y)
	return _projection_width(center - Vector3.RIGHT * 0.70, center + Vector3.RIGHT * 0.70)


func _ruler() -> float:
	var foot := _preview.foot()
	return _projection_width(foot, foot + Vector3.UP * Preview.ADULT_HEIGHT)


func _projection_width(first: Vector3, last: Vector3) -> float:
	return _preview.camera.unproject_position(first).distance_to(_preview.camera.unproject_position(last))


func _click(destination: Vector2) -> void:
	_check(_in_window(destination), "Click lies within the rendered viewport")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_RIGHT
	mouse.position = _preview.window_point(destination)
	mouse.global_position = mouse.position
	mouse.pressed = true
	Input.parse_input_event(mouse)
	var release := mouse.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func _in_window(at: Vector2) -> bool:
	return _preview._display_area().grow(-4.0).has_point(_preview.window_point(at))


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
	for tick: int in amount:
		await physics_frame
		if _preview != null:
			_stride_cels[_preview.frame_index] = true


func _image() -> Image:
	await RenderingServer.frame_post_draw
	return _preview.canvas.get_texture().get_image()


func _still(filename: String) -> void:
	var shot := await _image()
	_check(shot.get_size() == Vector2i(Preview.FRAME) and shot.save_png(_out.path_join(filename)) == OK,
		"Native capture saved " + filename)


func _launcher_controls() -> void:
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var help := _preview._help.text
	_check(help.contains("Region  1") and help.contains("Light  4") and help.contains("Weather  P")
		and help.contains("Cycle  O") and _preview._status.text.contains("Primeval Wilds"),
		"Launcher names the site and shows its regional and atmosphere controls")
	_check(shot.save_png(_out.path_join("launcher-controls.png")) == OK, "Native launcher controls saved")


static func _worst_gap(samples: Array[Dictionary]) -> float:
	var worst := -INF
	for sample: Dictionary in samples:
		worst = maxf(worst, sample["gap_m"])
	return worst


static func _difference(a: Image, b: Image, area: Rect2i, pitch: int, threshold: float) -> float:
	var clip := area.intersection(Rect2i(Vector2i.ZERO, a.get_size()))
	var changed := 0
	var count := 0
	for y: int in range(clip.position.y, clip.end.y, pitch):
		for x: int in range(clip.position.x, clip.end.x, pitch):
			changed += int(_color_gap(a.get_pixel(x, y), b.get_pixel(x, y)) > threshold)
			count += 1
	return float(changed) / maxi(1, count)


static func _color_gap(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


func _check(ok: bool, label: String) -> void:
	_checks.append(label)
	if not ok:
		_bad.append(label)
		push_warning(label)


func _finish() -> void:
	var report := {"mode": _mode, "passed": _bad.is_empty(), "checks": _checks, "failures": _bad,
		"measurements": _measure, "walks": _route, "runtime_samples": _profiles,
		"engine": Engine.get_version_info().string, "executable": OS.get_executable_path(),
		"renderer": RenderingServer.get_current_rendering_method(), "gpu": RenderingServer.get_video_adapter_name(),
		"render_size": [1920, 1080], "window_size": [root.size.x, root.size.y]}
	var receipt := FileAccess.open(_out.path_join(_mode + ".json"), FileAccess.WRITE)
	if receipt == null:
		push_error("Could not save ART-04D receipt.")
		quit(2)
		return
	receipt.store_string(JSON.stringify(report, "  ") + "\n")
	receipt.close()
	print("ART-04D %s: %d checks, %d routes, passed=%s" % [_mode, _checks.size(), _route.size(), _bad.is_empty()])
	quit(0 if _bad.is_empty() else 1)
