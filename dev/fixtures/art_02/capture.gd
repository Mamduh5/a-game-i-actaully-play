extends SceneTree
## Runs the native preview with repeatable key input and writes a calibration receipt.

const Calibration := preload("calibration.gd")
const SCENE := preload("calibration.tscn")
const SIZE := Vector2i(1920, 1080)
const SHOTS := ["01-wide-60.png", "02-default-75.png", "03-close-90.png", "04-current-solo-scale.png"]

var _preview: Calibration
var _undying: Node2D
var _output: String
var _failures: Array[String] = []
var _screens: Dictionary[String, Dictionary] = {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if (DisplayServer.get_name() == "headless" or args.size() != 1
			or not args[0].begins_with("--art02-evidence=")):
		push_error("ART-02 capture requires the native renderer and --art02-evidence=<directory>.")
		quit(1)
		return
	_output = args[0].trim_prefix("--art02-evidence=")
	if not DirAccess.dir_exists_absolute(_output) or change_scene_to_packed(SCENE) != OK:
		push_error("ART-02 capture requires an existing evidence directory and a loadable fixture.")
		quit(1)
		return
	await scene_changed
	_preview = current_scene as Calibration
	_undying = _preview.get_node("Canvas/Stage/Subjects/Undying") as Node2D
	_check(Engine.physics_ticks_per_second == 60, "physics must tick at 60 Hz")
	_check(_preview.idle_bounds == Rect2i(92, 32, 89, 270), "the registered front idle silhouette changed")

	var keys: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_0]
	var heights := [60.0, 75.0, 90.0, 96.1875]
	for index: int in keys.size():
		_tap(keys[index])
		var image := await _save(SHOTS[index])
		var pixels := await _body_difference(image)
		var height := _preview.idle_bounds.size.y * _preview.camera_scale().y / Calibration.Actor.VESSEL.pixels_per_unit
		_screens[SHOTS[index]]["projected_silhouette_px"] = height
		_screens[SHOTS[index]]["contrasting_body_rows_px"] = pixels.y
		_check(absf(height - heights[index]) < 0.01, "%s projection deviates from its target" % SHOTS[index])
		_check(absf(pixels.y - heights[index]) <= 5.0, "%s raster body extent deviates from its target" % SHOTS[index])

	_tap(KEY_2)
	_tap(KEY_TAB)
	_check(_preview.station == Calibration.Station.PASSAGES, "Tab did not open the passage course")
	var trials := await _move_through_course()
	_tap(KEY_R)
	_tap(KEY_I)
	_tap(KEY_G)
	_check(_preview.lens == Calibration.Lens.INSPECT and _preview.show_guides, "inspection controls did not apply")
	await _save("05-doorway-detail.png")
	_tap(KEY_I)
	# Walk through the doorway and capture the far side at a scale that shows all three openings.
	await _hold([KEY_W], 50)
	_check(_preview.player_position().y < 0.0, "the pictured doorway exit must follow real movement")
	await _save("06-passage-crossing.png")
	_tap(KEY_G)
	_tap(KEY_TAB)
	_check(_preview.station == Calibration.Station.CANOPY and _preview.lens == Calibration.Lens.PLATE,
		"Tab did not open the tree study")
	_check(is_equal_approx(_preview.tree_opacity(), 1.0), "a character beside the trunk should not fade the tree")
	await _save("07-ancient-tree-study.png")
	_tap(KEY_I)
	_preview.place_actor(Vector2(0.15, -1.46))
	_tap(KEY_O)
	var opaque := await _save("08-ancient-opaque.png")
	var covered := await _body_difference(opaque)
	_check(is_equal_approx(_preview.tree_opacity(), 1.0), "opaque toggle did not restore the foreground")
	_tap(KEY_O)
	var faded := await _save("09-ancient-faded.png")
	var revealed := await _body_difference(faded)
	_check(is_equal_approx(_preview.tree_opacity(), 0.28), "the trunk did not fade at the overlap")
	_check(revealed.x > covered.x * 1.25, "fading did not reveal enough of the hidden body in the native frames")
	_preview.place_actor(Vector2(0.15, 1.46))
	_check(is_equal_approx(_preview.tree_opacity(), 1.0), "a foreground actor should not fade the trunk")

	var result := {"passed": _failures.is_empty(), "failures": _failures, "screens": _screens,
		"front_idle_alpha_128_bounds": [_preview.idle_bounds.position.x, _preview.idle_bounds.position.y,
			_preview.idle_bounds.size.x, _preview.idle_bounds.size.y], "motion": trials,
		"occlusion_contrasting_pixels": {"opaque": covered.x, "faded": revealed.x}}
	var receipt := FileAccess.open(_output.path_join("calibration.json"), FileAccess.WRITE)
	if receipt == null:
		push_error("ART-02 could not write the calibration receipt.")
		quit(1)
		return
	receipt.store_string(JSON.stringify(result, "\t") + "\n")
	receipt.close()
	print("ART02 ", JSON.stringify(result))
	quit(0 if _failures.is_empty() else 1)


func _move_through_course() -> Dictionary:
	var trials := {}
	for run: Array in [["door", Calibration.DOOR_X, true], ["open_passage", 0.0, true],
			["tight_passage", Calibration.TIGHT_X, false], ["door_jamb", Calibration.DOOR_X + Calibration.DOOR_WIDTH_METRES * 0.5, false]]:
		_preview.place_actor(Vector2(float(run[1]), 1.6))
		await _hold([KEY_UP], 72)
		var end := _preview.player_position()
		trials[run[0]] = {"y_after_72_ticks": end.y, "crossed": end.y < 0.0}
		_check((end.y < -68.0 if run[2] else end.y > 0.0), "%s crossing did not match its clearance" % run[0])
	for run: Array in [["cardinal", [KEY_D]], ["diagonal", [KEY_D, KEY_S]]]:
		_preview.place_actor(Vector2(-7, 4))
		var start := _preview.player_position()
		var keys: Array[Key] = []
		keys.assign(run[1])
		await _hold(keys, 60)
		var distance := start.distance_to(_preview.player_position())
		trials[run[0]] = {"ticks": 60, "distance_u": distance}
		_check(absf(distance - 100.0) < 0.001, "%s did not travel 100 u in 60 ticks" % run[0])
	return trials


func _hold(keys: Array[Key], ticks: int) -> void:
	await physics_frame
	for key: Key in keys:
		_key_event(key, true)
	Input.flush_buffered_events()
	for index: int in ticks:
		await physics_frame
	for key: Key in keys:
		_key_event(key, false)
	Input.flush_buffered_events()


func _tap(key: Key) -> void:
	_key_event(key, true)
	Input.flush_buffered_events()
	_key_event(key, false)
	Input.flush_buffered_events()


func _key_event(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)


func _save(name: String) -> Image:
	var image := await _frame()
	_check(image.get_size() == SIZE, "%s is not 1920 × 1080" % name)
	_check(image.save_png(_output.path_join(name)) == OK, "%s could not be written" % name)
	_screens[name] = {"size": [image.get_width(), image.get_height()]}
	return image


func _frame() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return _preview.canvas.get_texture().get_image()


func _body_difference(with_actor: Image) -> Vector2i:
	_undying.hide()
	var empty := await _frame()
	_undying.show()
	var stretch := _preview.canvas.get_stretch_transform()
	var foot := Vector2i(stretch * _preview.hero_screen_anchor())
	var zoom := _preview.camera_scale()
	var half_width := ceili(8.0 * zoom.x)
	var top := foot.y - ceili(35.0 * zoom.y)
	var bottom := foot.y + ceili(1.25 * zoom.y)
	var pixels := 0
	var first_row := bottom
	var last_row := top - 1
	for y: int in range(top, bottom + 1):
		for x: int in range(foot.x - half_width, foot.x + half_width + 1):
			var a := with_actor.get_pixel(x, y)
			var b := empty.get_pixel(x, y)
			# Small differences from smoothing and the separate foot shadow are excluded.
			if absf(a.get_luminance() - b.get_luminance()) > 0.13:
				pixels += 1
				first_row = mini(y, first_row)
				last_row = maxi(y, last_row)
	return Vector2i(pixels, maxi(0, last_row - first_row + 1))


func _check(condition: bool, problem: String) -> void:
	if not condition:
		_failures.append(problem)
