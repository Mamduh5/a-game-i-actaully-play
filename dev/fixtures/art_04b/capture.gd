extends SceneTree
## Native fixture input, projection measurements and view captures.

const Preview := preload("preview.gd")
const Site := preload("site.gd")
const SCENE := preload("spatial_preview.tscn")
const ROAD_POINTS := [Vector2(-2.3, 5.2), Vector2(11.7, -4.8)]
const SHOTS_AT_Y := 0.024

var _preview: Preview
var _output: String
var _mode: String
var _checks: Array[String] = []
var _failures: Array[String] = []
var _steps: Array[Dictionary] = []
var _frames: Array[Dictionary] = []
var _measures: Array[Dictionary] = []
var _performance: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var options := OS.get_cmdline_user_args()
	if options.size() != 2 or options[0] not in ["verify", "orthographic", "perspective"] \
			or not DirAccess.dir_exists_absolute(options[1]) or DisplayServer.get_name() == "headless":
		push_error("ART-04B capture needs a native mode and existing destination.")
		quit(1)
		return
	_mode = options[0]
	_output = options[1]
	if change_scene_to_packed(SCENE) != OK:
		quit(1)
		return
	await scene_changed
	_preview = current_scene as Preview
	if _preview == null:
		quit(1)
		return
	await _ticks(12)
	_check(Engine.get_version_info()["hash"].begins_with("5b4e0cb0f"), "Canonical engine build")
	_check(Engine.physics_ticks_per_second == 60, "Existing 60 Hz movement step")
	_check(_preview.frame_texels == Rect2i(92, 32, 89, 270), "Registered ART-02 silhouette")
	if _mode == "verify":
		await _verify()
	else:
		var orthographic := _mode == "orthographic"
		_tap(KEY_1 if orthographic else KEY_2)
		_tap(KEY_G)
		await _ticks(96)
		_tap(KEY_G)
		await _route(_mode, false)
		await _ticks(55)

	var file := FileAccess.open(_output.path_join("%s.json" % _mode), FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(JSON.stringify({
		"passed": _failures.is_empty(), "checks": _checks, "failures": _failures,
		"route": _steps, "screens": _frames, "measurements": _measures, "perf": _performance,
		"godot": Engine.get_version_info(), "runtime_executable": OS.get_executable_path(),
		"user_data_dir": OS.get_user_data_dir(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(),
	}, "\t") + "\n")
	file.close()
	print("ART04B ", JSON.stringify({"mode": _mode, "checks": _checks.size(),
		"steps": _steps.size(), "failures": _failures}))
	quit(0 if _failures.is_empty() else 1)


func _verify() -> void:
	_tap(KEY_H)
	var keys: Array[Key] = [KEY_Z, KEY_X, KEY_C]
	for index: int in keys.size():
		_tap(keys[index])
		await _ticks(3)
		var result := await _body_extent()
		var nominal := float(Preview.ZOOMS[index])
		var projected := _preview.body_plane_height()
		_frames.append({"check": "idle", "nominal_height": nominal, "projected_height_px": projected,
			"contrast_rows": result.x, "body_extent_px": result.y})
		_check(absf(projected - nominal) < 0.01 and absf(float(result.y) - nominal) <= 3.0,
			"Registered %d px ruler and idle extent (%d px)" % [int(nominal), result.y])
		_check(float(result.x) >= nominal * 0.8, "Idle silhouette remains distinguishable at %d px" % int(nominal))
		await _picture("orthographic-%d-pixel.png" % int(nominal))
	_tap(KEY_X)
	_tap(KEY_G)
	await _picture("orthographic-overview.png")
	var orthographic := _record_dimensions("orthographic overview")
	var road_sizes: Array = orthographic["road_widths_px"]
	var building_sizes: Array = orthographic["workshop_widths_px"]
	_check(absf(road_sizes[0] - road_sizes[1]) < 0.05, "Orthographic road width matches at separated depths")
	_check(absf(building_sizes[0] - building_sizes[1]) < 0.05,
		"Orthographic workshop width matches at separated depths")
	await _profile("orthographic at start")
	_tap(KEY_2)
	await _picture("perspective-overview.png")
	var perspective := _record_dimensions("perspective overview")
	_check(absf(float(perspective["upright_height_px"]) - 75.0) < 0.01,
		"Perspective matches the 75 px upright ruler at the tracked foot")
	var perspective_roads: Array = perspective["road_widths_px"]
	var perspective_houses: Array = perspective["workshop_widths_px"]
	_check(perspective_roads[0] > perspective_roads[1] * 1.10, "Perspective roads recede under the camera projection")
	_check(perspective_houses[0] > perspective_houses[1] * 1.10,
		"Perspective workshops recede under the camera projection")
	await _profile("perspective at start")
	_tap(KEY_G)

	_tap(KEY_R)
	var start := _preview.player()
	_key(KEY_D, true)
	await _ticks(31)
	_key(KEY_D, false)
	await _ticks(4)
	var walked := _preview.player() - start
	_check(walked.x > 1.75 and walked.x < 2.06 and absf(walked.y) < 0.01, "Keyboard uses baseline starter sweep")

	_tap(KEY_R)
	await _route("orthographic", true)
	_check(_preview.sample_frames.size() == 4, "Existing Undying walk cycle displays all four frames")
	_tap(KEY_R)
	_tap(KEY_2)
	await _route("perspective", true)


func _route(stem: String, evidence: bool) -> void:
	await _walk("near road center", ROAD_POINTS[0])
	var width_near := _preview.width_on_screen(Site.ROAD_SITES[0] + Vector3.UP * SHOTS_AT_Y, Site.ROAD_WIDTH)
	var height_near := _preview.body_plane_height()
	await _maybe_picture(stem + "-near-road.png", evidence)
	_record_dimensions(stem + " near arrival")
	await _walk("near door approach", _preview.site.door(0, 1.0))
	var near_door := _record_dimensions(stem + " near door approach")
	if evidence:
		var front_extent := await _body_extent()
		var front_rows := front_extent.x
		_frames.append({"check": stem + " front building", "body_rows": front_rows})
		_check(front_rows >= 57, "Standing in front of the workshop shows the Undying")
		await _picture(stem + "-front.png")
	await _walk("near workshop entry", _preview.site.door(0, -1.72))
	_check(_preview.site.workshop_at(_preview.player()) == 0 and not _preview.site.roof_state[0],
		"Enter the near workshop and reveal the interior")
	_check(absf(_preview.player_foot().y - Site.FLOOR) < 0.002, "Foot anchor lands on the workshop floor")
	await _maybe_picture(stem + "-interior.png", evidence)
	await _ticks(25)
	await _walk("near workshop exit", _preview.site.door(0, 0.96))
	_check(_preview.site.workshop_at(_preview.player()) == -1 and _preview.site.roof_state[0],
		"Exit through the same door and restore the roof")
	await _walk("east of workshop front", _preview.site.door(0, 1.08, 4.40))
	await _walk("east of workshop back", _preview.site.door(0, -5.75, 4.40))
	await _walk("behind workshop", _preview.site.door(0, -5.75, 0.30))
	if evidence:
		var behind_extent := await _body_extent()
		var hidden_rows := behind_extent.x
		_frames.append({"check": stem + " behind building", "body_rows": hidden_rows})
		_check(hidden_rows < 45 and _preview.site.roof_state[0],
			"Depth occludes the Undying behind the workshop")
		await _picture(stem + "-behind.png")
	await _ticks(10)
	await _walk("leave behind workshop", _preview.site.door(0, -5.75, 4.40))
	await _walk("open connector", Vector2(-1.6, -0.85))
	await _walk("south of far workshop", Vector2(6.4, -1.0))
	await _walk("far lane south approach", Vector2(11.7, -0.85))
	await _walk("far road center", ROAD_POINTS[1])
	var width_far := _preview.width_on_screen(Site.ROAD_SITES[1] + Vector3.UP * SHOTS_AT_Y, Site.ROAD_WIDTH)
	var height_far := _preview.body_plane_height()
	_check(absf(width_far - width_near) < 0.7, "Roads match at the same arrival distance under " + stem)
	_check(absf(height_far - height_near) < 0.12, "Adult-to-road ratio matches on arrival under " + stem)
	_record_dimensions(stem + " far arrival")
	await _maybe_picture(stem + "-far-road.png", evidence)
	await _walk("far lane south loop", Vector2(11.7, -0.85))
	await _walk("far door approach", _preview.site.door(1, 1.0))
	var far_door := _record_dimensions(stem + " far door approach")
	var width_at_near_door: float = near_door["workshop_widths_px"][0]
	var width_at_far_door: float = far_door["workshop_widths_px"][1]
	_check(absf(width_at_far_door - width_at_near_door) < 0.7,
		"Workshop widths match at equal door approaches under " + stem)
	await _walk("far workshop entry", _preview.site.door(1, -1.63))
	_check(_preview.site.workshop_at(_preview.player()) == 1 and not _preview.site.roof_state[1],
		"Enter the equal-sized far workshop and reveal the interior")
	await _maybe_picture(stem + "-far-interior.png", evidence)
	await _walk("far workshop exit", _preview.site.door(1, 0.99))
	_check(_preview.site.workshop_at(_preview.player()) == -1 and _preview.site.roof_state[1],
		"Far workshop roof also restores on exit")
	await _walk("forecourt toward the terrace", Vector2(7.06, 0.32))
	await _walk("west of terrace approach", Vector2(7.52, 4.1))
	await _walk("pass the terrace side", Vector2(7.52, 9.48))
	await _walk("keep west of the lower ramp", Vector2(7.52, 12.36))
	await _walk("clear the terrace corner", Vector2(7.52, 15.24))
	await _walk("ramp foot", Vector2(12.18, 15.14))
	await _walk("mid-ramp", Vector2(12.18, 12.58))
	var middle := _preview.player_foot().y
	_check(middle > 0.3 and middle < Site.RISE - 0.3, "Foot height follows the sloped surface")
	await _maybe_picture(stem + "-ramp.png", evidence)
	await _walk("upper surface", Vector2(12.18, 7.95))
	_check(absf(_preview.player_foot().y - Site.RISE) < 0.025, "Reach the authored 1.65 m upper surface")
	_record_dimensions(stem + " elevated arrival")
	await _maybe_picture(stem + "-terrace.png", evidence)


func _record_dimensions(label: String) -> Dictionary:
	var widths: Array[float] = []
	var walls: Array[float] = []
	for center: Vector3 in Site.ROAD_SITES:
		widths.append(_preview.width_on_screen(center + Vector3.UP * SHOTS_AT_Y, Site.ROAD_WIDTH))
	for house: Node3D in _preview.site.houses:
		var at := house.to_global(Vector3(0.0, 0.05, Site.HOUSE_DEPTH * 0.5))
		walls.append(_preview.width_on_screen(at, Site.HOUSE_WIDTH, house.global_basis.x))
	var foot := _preview.player_foot()
	var record := {"label": label, "road_widths_px": widths, "workshop_widths_px": walls,
		"camera_m": [_preview.camera.position.x, _preview.camera.position.y, _preview.camera.position.z],
		"foot_m": [foot.x, foot.y, foot.z], "upright_height_px": _preview.body_plane_height()}
	_measures.append(record)
	return record


func _walk(label: String, destination: Vector2) -> void:
	var start := _preview.player()
	_click(destination)
	var ticks := 0
	var limit := ceili(start.distance_to(destination) * 18.0) + 68
	while _preview.player().distance_to(destination) > 0.037 and ticks < limit:
		await physics_frame
		ticks += 1
	await _ticks(4)
	var at := _preview.player()
	var arrived := at.distance_to(destination) < 0.057
	_steps.append({"step": label, "mode": _preview.projection, "x_m": at.x, "z_m": at.y,
		"elevation_m": _preview.player_foot().y, "ticks": ticks, "arrived": arrived})
	_check(arrived, "Walk %s expected %s and reached %s" % [label, destination, at])


func _click(ground: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.position = _preview.window_point(ground)
	event.global_position = event.position
	event.pressed = true
	Input.parse_input_event(event)
	var release: InputEventMouseButton = event.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func _tap(key: Key) -> void:
	_key(key, true)
	_key(key, false)


func _key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(amount: int) -> void:
	for index: int in amount:
		await physics_frame


func _maybe_picture(filename: String, enabled: bool) -> void:
	if enabled:
		await _picture(filename)


func _picture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var image := _preview.canvas.get_texture().get_image()
	_check(image.get_size() == Vector2i(Preview.FRAME) and image.save_png(_output.path_join(filename)) == OK,
		"Native saved " + filename)
	_frames.append({"filename": filename, "projection": _preview.projection})


func _body_extent() -> Vector2i:
	_preview.actor.show()
	await RenderingServer.frame_post_draw
	var visible := _preview.canvas.get_texture().get_image()
	_preview.actor.hide()
	await RenderingServer.frame_post_draw
	var hidden := _preview.canvas.get_texture().get_image()
	_preview.actor.show()
	var at := Vector2i(_preview.camera.unproject_position(_preview.player_foot()))
	var rows := 0
	var first := at.y + 3
	var last := at.y - 102
	for y: int in range(at.y - 102, at.y + 3):
		var greatest := 0.0
		for x: int in range(at.x - 28, at.x + 29):
			var body := visible.get_pixel(x, y)
			var background := hidden.get_pixel(x, y)
			var difference := maxf(absf(body.r - background.r),
				maxf(absf(body.g - background.g), absf(body.b - background.b)))
			greatest = maxf(greatest, difference)
		if greatest > 0.062:
			rows += 1
		# The extent includes the filtered outline touching the existing foot anchor.
		# Contrast rows separately require a distinct change in the ground color.
		if greatest > 0.5 / 255.0:
			first = mini(first, y)
			last = y
	return Vector2i(rows, maxi(0, last - first + 1))


func _profile(label: String) -> void:
	await _ticks(18)
	var samples: Array[float] = []
	var draws: Array[int] = []
	var before := Time.get_ticks_usec()
	for index: int in 100:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append(float(now - before) / 1000.0)
		before = now
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	samples.sort()
	_performance.append({"label": label, "frames": samples.size(), "median_ms": samples[50],
		"p95_ms": samples[94], "min_draws": draws.min(), "max_draws": draws.max(),
		"texture_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"godot_allocator_bytes": OS.get_static_memory_usage()})


func _check(ok: bool, label: String) -> void:
	_checks.append(label)
	if not ok:
		_failures.append(label)
		push_warning(label)
