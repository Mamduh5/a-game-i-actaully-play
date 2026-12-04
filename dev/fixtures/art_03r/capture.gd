extends SceneTree
## Native input route and projection witness for the isolated basin.

const Preview := preload("preview.gd")
const SCENE := preload("blind_impression.tscn")
const IMPRESSION := preload("site.gd").IMPRESSION
const NEAR := Vector2(0.4, 2.8)
const FAR := Vector2(0.4, -13.4)
const WIDTH_M := 3.2

var _preview: Preview
var _output: String
var _verify: bool
var _checks: Array[String] = []
var _failures: Array[String] = []
var _steps: Array[Dictionary] = []
var _poses: Array[int] = []
var _measures: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["verify", "movie"]:
		push_error("Expected verify or movie mode and a fresh evidence path")
		quit(2)
		return
	_verify = args[0] == "verify"
	_output = args[1]
	_preview = SCENE.instantiate() as Preview
	root.add_child(_preview)
	_tap(KEY_H)
	await _ticks(45)
	var pitch := rad_to_deg(asin(_preview.camera.global_basis.z.y))
	_check(_preview.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "Perspective camera")
	_check(absf(pitch - 45.0) < 0.001, "45 degree pitch")
	_measures["pitch_degrees"] = pitch
	_measures["start_near_px"] = _span(NEAR)
	_measures["start_far_px"] = _span(FAR)
	_check(_span(NEAR) > _span(FAR) + 40.0, "Initial perspective foreshortening")
	_check(absf(_height() - 75.0) < 0.03, "Default upright ruler at followed foot")
	if _verify:
		var raster := await _body_rows()
		_measures["start_raster_rows"] = raster
		_check(raster >= 70 and raster <= 80, "Anonymous traveler visibly fills the default scale")
	await _still("01-overview.png")

	var before := _preview.player()
	_key(KEY_W, true)
	await _ticks(34)
	_key(KEY_W, false)
	await _ticks(8)
	_check(before.y - _preview.player().y > 1.85, "W moves along open paper through the input path")
	_check(absf(_preview.player().x - before.x) < 0.001, "Forward retains lateral position")
	await _walk("Near ground gauge", NEAR)
	_measures["arrival_near_px"] = _span(NEAR)
	await _walk("Approach impression", IMPRESSION + Vector2(-2.0, 0.95))
	await _still("02-impression-approach.png")
	await _ticks(20)
	await _walk("Cross impression on ordinary paper", IMPRESSION + Vector2(1.5, -0.95))
	_check(absf(_preview.foot().y) < 0.001, "The impressed area shares the plane and foot anchor")
	await _walk("Approach the ridge contact", Vector2(6.15, -5.9))
	before = _preview.player()
	_click(Vector2(10.6, -5.9))
	await _ticks(66)
	_check(_preview.player().x > before.x + 0.6 and _preview.player().x < 8.1,
		"Visible ridge toe stops a right-click sweep")
	_measures["right_ridge_stop_x_m"] = _preview.player().x
	await _still("03-ridge-contact.png")

	await _walk("Return to the open passage", Vector2(1.7, -6.25))
	await _walk("Far ground gauge", FAR)
	_measures["arrival_far_px"] = _span(FAR)
	_check(absf(_span(FAR) - float(_measures["arrival_near_px"])) < 0.05,
		"Equal 3.20 m gauges match at their followed arrivals")
	_check(absf(_height() - 75.0) < 0.03, "Default ruler holds on far arrival")
	await _still("04-far-arrival.png")
	await _walk("Travel toward the back of the tall ridge", Vector2(0.25, -18.2))
	await _walk("Pass behind the tall ridge", Vector2(-9.3, -18.2))
	if _verify:
		var screened := await _body_rows()
		_measures["screened_raster_rows"] = screened
		_check(screened < int(_measures["start_raster_rows"]) - 20, "Solid ridge occludes the traveler")
	await _still("05-behind-the-ridge.png")
	await _ticks(20)
	await _walk("Return into view", Vector2(-0.45, -16.55))
	await _still("06-open-paper.png")
	await _ticks(28)
	_check(0 in _poses and 1 in _poses and 2 in _poses, "Idle and both travel cels visit the atlas")

	_tap(KEY_R)
	await _ticks(3)
	_check(_preview.player().is_equal_approx(Preview.SPAWN), "Reset returns to the registered starting foot")
	if _verify:
		for sample: Array in [[KEY_Z, 60.0], [KEY_X, 75.0], [KEY_C, 90.0]]:
			_tap(sample[0])
			await _ticks(3)
			var target := float(sample[1])
			var rows := await _body_rows()
			_measures["lens_%d" % int(target)] = {"ruler_px": _height(), "raster_rows": rows}
			_check(absf(_height() - target) < 0.04 and absf(rows - target) <= 5.0, "Registered %d px lens" % int(target))

	var result := {"passed": _failures.is_empty(), "mode": args[0], "checks": _checks,
		"failures": _failures, "waypoints": _steps, "measurements": _measures, "poses": _poses,
		"engine": Engine.get_version_info().string, "executable": OS.get_executable_path(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"render_size": [int(Preview.FRAME.x), int(Preview.FRAME.y)], "span_metres": WIDTH_M}
	var receipt := FileAccess.open(_output.path_join(args[0] + ".json"), FileAccess.WRITE)
	if receipt == null:
		push_error("Failed to write the capture receipt")
		quit(2)
		return
	receipt.store_string(JSON.stringify(result, "  ") + "\n")
	receipt.close()
	print("ART03R %s checks, %s waypoints, passed=%s" % [_checks.size(), _steps.size(), _failures.is_empty()])
	quit(0 if _failures.is_empty() else 1)


func _walk(label: String, destination: Vector2) -> void:
	_click(destination)
	var ticks := 0
	var limit := ceili(_preview.player().distance_to(destination) * 19.0) + 50
	while _preview.player().distance_to(destination) > 0.035 and ticks < limit:
		await _ticks(1)
		ticks += 1
	await _ticks(6)
	var at := _preview.player()
	var arrived := at.distance_to(destination) < 0.055
	_steps.append({"label": label, "target_m": [destination.x, destination.y],
		"arrived_m": [at.x, at.y], "ticks": ticks, "arrived": arrived})
	_check(arrived, "%s expected %s, reached %s" % [label, destination, at])


func _span(at: Vector2) -> float:
	var centre := Vector3(at.x, 0.0, at.y)
	var half := Vector3.RIGHT * (WIDTH_M * 0.5)
	return _preview.camera.unproject_position(centre - half).distance_to(_preview.camera.unproject_position(centre + half))


func _height() -> float:
	var foot := _preview.foot()
	return _preview.camera.unproject_position(foot).distance_to(
		_preview.camera.unproject_position(foot + Vector3.UP * Preview.ADULT_HEIGHT))


func _click(at: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.position = _preview.window_point(at)
	press.global_position = press.position
	press.pressed = true
	_check(Rect2(Vector2.ZERO, Vector2(root.size)).has_point(press.position), "Route click in the viewport")
	Input.parse_input_event(press)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _ticks(amount: int) -> void:
	for index: int in amount:
		await physics_frame
		if _preview.pose not in _poses:
			_poses.append(_preview.pose)


func _still(filename: String) -> void:
	if _verify:
		await RenderingServer.frame_post_draw
		var frame := _preview.canvas.get_texture().get_image()
		_check(frame.get_size() == Vector2i(Preview.FRAME)
			and frame.save_png(_output.path_join(filename)) == OK, "Saved " + filename)


func _body_rows() -> int:
	await RenderingServer.frame_post_draw
	var on := _preview.canvas.get_texture().get_image()
	_preview.actor.hide()
	await RenderingServer.frame_post_draw
	var off := _preview.canvas.get_texture().get_image()
	_preview.actor.show()
	var foot := Vector2i(_preview.camera.unproject_position(_preview.foot()))
	var rows := 0
	for y: int in range(foot.y - 104, foot.y + 3):
		for x: int in range(foot.x - 30, foot.x + 31):
			var a := on.get_pixel(x, y)
			var b := off.get_pixel(x, y)
			var delta := maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
			if delta > 0.028:
				rows += 1
				break
	return rows


func _check(ok: bool, label: String) -> void:
	_checks.append(label)
	if not ok:
		_failures.append(label)
		push_warning(label)
