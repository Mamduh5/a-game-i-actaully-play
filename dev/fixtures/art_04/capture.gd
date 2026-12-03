extends SceneTree
## Repeatable native input, visual evidence and bounded runtime measurements.

const Preview := preload("mill_bend.gd")
const Readability := preload("readability.gd")
const SCENE := preload("mill_bend.tscn")
const SLOPE := [
	[Vector2(335, 571), "open-wilderness"], [Vector2(207, 390), "pasture-to-slope"],
	[Vector2(142, 307), "stairs-approach"], [Vector2(170, 239), "lower-terrace"],
	[Vector2(127, 188), "turn-in-slope"], [Vector2(185, 134), "upper-ramp"],
	[Vector2(232, 95), "stone-steps"], [Vector2(270, 62), "upper-terrace"],
]
const RETURN_TO_MILL := [
	Vector2(232, 95), Vector2(185, 134), Vector2(127, 188), Vector2(170, 239),
	Vector2(142, 307), Vector2(280, 373), Vector2(328, 570), Vector2(501, 579),
]
const CROSSING := [
	[Vector2(603, 620), "reclaimed-road"], [Vector2(735, 620), "road-junction"],
	[Vector2(917, 565), "bridge-approach"], [Vector2(984, 545), "west-deck"],
	[Vector2(1070, 533), "clear-span"], [Vector2(1164, 552), "east-deck"],
	[Vector2(1239, 565), "woodland-bank"], [Vector2(1329, 730), "canopy-overlap"],
	[Vector2(1299, 846), "trunk-west"], [Vector2(1308, 911), "trunk-south"],
]
const RIM := [
	Vector2(1295, 835), Vector2(1284, 696), Vector2(1249, 559),
	Vector2(1273, 446), Vector2(1310, 431),
]

var _preview: Preview
var _out: String
var _mode: String
var _checks: Array[String] = []
var _failures: Array[String] = []
var _walks: Array[Dictionary] = []
var _frames: Array[Dictionary] = []
var _metrics: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["verify", "movie"] \
			or not DirAccess.dir_exists_absolute(args[1]) or DisplayServer.get_name() == "headless":
		push_error("ART-04 capture expects verify or movie and an existing output directory.")
		quit(1)
		return
	_mode = args[0]
	_out = args[1]
	if change_scene_to_packed(SCENE) != OK:
		quit(1)
		return
	await scene_changed
	_preview = current_scene as Preview
	_check(Engine.physics_ticks_per_second == 60, "Preview uses the existing 60 Hz project step")
	_check(_preview.idle_bounds == Rect2i(92, 32, 89, 270), "Registered ART-02 idle silhouette")
	await _ticks(16)
	if _mode == "verify":
		await _still_evidence()
		await _blocked_examples()
	await _tour()
	var receipt := FileAccess.open(_out.path_join("%s.json" % _mode), FileAccess.WRITE)
	if receipt == null:
		quit(1)
		return
	var record := {"passed": _failures.is_empty(), "checks": _checks, "failures": _failures,
		"route": _walks, "screens": _frames, "runtime_samples": _metrics,
		"engine": Engine.get_version_info()["string"], "adapter": RenderingServer.get_video_adapter_name()}
	receipt.store_string(JSON.stringify(record, "\t") + "\n")
	receipt.close()
	print("ART04 ", JSON.stringify({"mode": _mode, "checks": _checks.size(),
		"waypoints": _walks.size(), "failures": _failures}))
	quit(0 if _failures.is_empty() else 1)


func _still_evidence() -> void:
	_tap(KEY_H)
	var keys: Array[Key] = [KEY_1, KEY_2, KEY_3]
	for index: int in keys.size():
		_tap(keys[index])
		await _ticks(4)
		var target: int = int(Preview.LENS_HEIGHTS[index])
		var view := await _picture("explore-%d.png" % target)
		_preview.actor.hide()
		_preview.hero_shadow.hide()
		await RenderingServer.frame_post_draw
		var naked := _preview.canvas.get_texture().get_image()
		var height := _actor_rows(view, naked, Vector2i(_preview.screen_foot()), target)
		_check(absi(height - target) <= 5, "Idle silhouette at nominal %d px measured %d rows" % [target, height])
		_frames.back()["nominal_px"] = target
		_frames.back()["body_rows_px"] = height
		_preview.actor.show()
		_preview.hero_shadow.show()
	_tap(KEY_2)
	await _profile("exploration", 0)
	_tap(KEY_C)
	await _ticks(14)
	_check(_preview.samples.active_count() == Readability.NORMAL_COUNT, "Normal preview count")
	await _picture("combat-normal.png")
	await _profile("normal combat sample", Readability.NORMAL_COUNT)
	_tap(KEY_C)
	await _ticks(14)
	_check(_preview.samples.active_count() == Readability.CROWDED_COUNT, "Crowded preview count")
	await _picture("combat-crowded.png")
	await _profile("crowded combat sample", Readability.CROWDED_COUNT)
	_tap(KEY_C)
	_check(_preview.samples.active_count() == 0, "Combat cue samples clear independently of movement")


func _blocked_examples() -> void:
	_tap(KEY_R)
	await _walk("solid wall approach", Vector2(447, 569))
	_click(Vector2(447, 508))
	await _ticks(60)
	var behind_wall := _preview.inside_workshop()
	_check(not behind_wall and _preview.player_art().distance_to(Vector2(447, 508)) > 16.0,
		"Solid workshop panel blocks the starter body")
	await _picture("wall-contact.png")
	_tap(KEY_R)
	var keyboard_origin := _preview.player_art()
	_key(KEY_D, true)
	await _ticks(40)
	_key(KEY_D, false)
	await _ticks(2)
	var walked := _preview.player_art() - keyboard_origin
	_check(walked.x > 72.0 and walked.x < 88.0 and absf(walked.y) < 0.1,
		"Keyboard movement uses the ordinary starter sweep")
	_tap(KEY_R)
	await _walk("west stream margin approach", Vector2(877, 696))
	_click(Vector2(1115, 696))
	await _ticks(88)
	_check(_preview.player_art().x < 960.0, "Stream bank blocks travel below the bridge")
	await _picture("bank-contact.png")
	_tap(KEY_R)
	await _ticks(6)


func _tour() -> void:
	for stop: Array in SLOPE:
		await _walk(String(stop[1]), stop[0])
		await _maybe_picture("upper-terrace.png", stop[1] == "upper-terrace")
	await _ticks(16)
	for at: Vector2 in RETURN_TO_MILL:
		await _walk("return to mill", at)
	await _maybe_picture("mill-approach.png", true)
	_check(_preview.preview_opacity().x > 0.8, "Workshop roof visible on approach")
	await _walk("formal door to interior", Vector2(505, 503))
	await _walk("walk open floor", Vector2(522, 490))
	await _ticks(24)
	_check(_preview.inside_workshop() and _preview.preview_opacity().x < 0.15,
		"Enter formal door and reveal interior")
	await _maybe_picture("mill-interior.png", true)
	await _walk("inside to breach", Vector2(417, 500))
	await _walk("leave damaged bay", Vector2(417, 560))
	await _ticks(24)
	_check(not _preview.inside_workshop() and _preview.preview_opacity().x > 0.8,
		"Exit damaged bay and restore roof")
	for stop: Array in CROSSING:
		await _walk(String(stop[1]), stop[0])
		if stop[1] == "clear-span":
			await _maybe_picture("bridge-deck.png", true)
		if stop[1] == "canopy-overlap":
			await _ticks(22)
			_check(_preview.preview_opacity().y < 0.55, "Alder canopy softens where it covers the Undying")
			await _maybe_picture("alder-cover.png", true)
	_check(_preview.player_art().x > 1230 and _preview.preview_opacity().y > 0.8,
		"Reach far woodland and restore foreground opacity past the tree")
	await _maybe_picture("woodland.png", true)
	for at: Vector2 in RIM:
		await _walk("walk to unfinished rim", at)
	_tap(KEY_1)
	await _ticks(10)
	await _maybe_picture("unfinished-rim.png", true)
	await _ticks(26)


func _walk(label: String, at: Vector2) -> void:
	var start := _preview.player_art()
	_click(at)
	var ticks := 0
	var limit := ceili(start.distance_to(at) * 0.82) + 85
	while _preview.player_art().distance_to(at) > 2.0 and ticks < limit:
		await physics_frame
		ticks += 1
	var end := _preview.player_art()
	var arrived := end.distance_to(at) <= 2.0
	var pose := {"label": label, "start": [start.x, start.y], "goal": [at.x, at.y],
		"end": [end.x, end.y], "arrived": arrived, "physics_ticks": ticks}
	_walks.append(pose)
	_check(arrived, "Walk %s to (%d, %d) ended at (%.1f, %.1f)" % [label, at.x, at.y, end.x, end.y])


func _click(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.position = _preview.input_position(at)
	event.global_position = event.position
	event.pressed = true
	Input.parse_input_event(event)
	var release: InputEventMouseButton = event.duplicate()
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ticks(count: int) -> void:
	for index: int in count:
		await physics_frame


func _maybe_picture(filename: String, take: bool) -> void:
	if _mode == "verify" and take:
		await _picture(filename)


func _picture(filename: String) -> Image:
	await RenderingServer.frame_post_draw
	var frame := _preview.canvas.get_texture().get_image()
	_check(frame.get_size() == Vector2i(Preview.FRAME), "%s renders at 1920 × 1080" % filename)
	_check(frame.save_png(_out.path_join(filename)) == OK, "%s saved" % filename)
	var foot := _preview.screen_foot()
	var position := _preview.player_art()
	_frames.append({"filename": filename, "foot_px": [foot.x, foot.y],
		"art_position": [position.x, position.y], "roof_alpha": _preview.preview_opacity().x,
		"canopy_alpha": _preview.preview_opacity().y})
	return frame


func _actor_rows(frame: Image, hidden: Image, foot: Vector2i, target: int) -> int:
	var visible := 0
	for y: int in range(foot.y - target - 8, foot.y + 4):
		for x: int in range(foot.x - 32, foot.x + 32):
			if absf(frame.get_pixel(x, y).get_luminance() - hidden.get_pixel(x, y).get_luminance()) > 0.13:
				visible += 1
				break
	return visible


func _profile(label: String, silhouettes: int) -> void:
	await _ticks(18)
	var values: Array[float] = []
	var calls: Array[int] = []
	var before := Time.get_ticks_usec()
	for index: int in 120:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		values.append(float(now - before) / 1000.0)
		before = now
		calls.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	values.sort()
	var average := 0.0
	for value: float in values:
		average += value / float(values.size())
	_metrics.append({"label": label, "silhouettes": silhouettes, "samples": values.size(),
		"mean_ms": average, "median_ms": values[values.size() / 2],
		"p95_ms": values[ceili(float(values.size()) * 0.95) - 1],
		"draw_calls_min": calls.min(), "draw_calls_max": calls.max(),
		"texture_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"process_bytes": OS.get_static_memory_usage()})


func _check(ok: bool, label: String) -> void:
	_checks.append(label)
	if not ok:
		_failures.append(label)
		push_warning(label)
