extends SceneTree
## Native evidence uses the same scene, controls, contacts and camera as play.

const Preview := preload("preview.gd")
const Site := preload("site.gd")
const SCENE := preload("kite_weir.tscn")
const DAY_LOOK := Preview.SPAWN
const HIGH_BANK := Vector2(-12.62, -3.50)
const BEHIND_WEIR := Vector2(-5.60, -10.40)
const WEST_BRIDGE := Vector2(6.05, -4.0)
const EAST_BRIDGE := Vector2(15.3, -4.0)
const EAST_FORD := Vector2(17.4, 8.6)
const WEST_FORD := Vector2(8.2, 8.6)

var view: Preview
var path := ""
var mode := ""
var checks: Array[Dictionary] = []
var stops: Array[Dictionary] = []
var measures: Dictionary = {}
var peak_cover := 0
var world_frames := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		quit(2)
		return
	mode = args[0]
	path = args[1]
	view = SCENE.instantiate() as Preview
	root.add_child(view)
	view.show_controls(false)
	await _frames(20)
	match mode:
		"probe":
			await _still("01-court-day.png")
			view.set_night(true, true)
			await _frames(2)
			await _still("02-court-night.png")
		"stills":
			await _stills()
		"movie":
			await _tour()
		"timing":
			measures = await _timings()
		_:
			_check("known mode", false)
	_write()


func _frames(count: int) -> void:
	for index: int in count:
		await process_frame
		world_frames += 1
		peak_cover = maxi(peak_cover, view.cover_count)


func _still(name: String) -> Image:
	await RenderingServer.frame_post_draw
	var image := view.stage.get_texture().get_image()
	var saved := image.save_png(path.path_join(name))
	_check(name + " at native resolution", saved == OK and image.get_size() == Vector2i(1920, 1080))
	return image


func _pixels_of_actor() -> int:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var lit := view.stage.get_texture().get_image()
	view._actor.hide()
	await _frames(2)
	await RenderingServer.frame_post_draw
	var empty := view.stage.get_texture().get_image()
	view._actor.show()
	var foot := view.camera.unproject_position(view.player_foot())
	var low := 0
	var high := 1080
	for y: int in range(int(foot.y) - 105, int(foot.y) + 3):
		var hits := 0
		for x: int in range(int(foot.x) - 37, int(foot.x) + 38):
			var a := lit.get_pixel(x, y)
			var b := empty.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.14:
				hits += 1
		if hits >= 3:
			high = mini(high, y)
			low = maxi(low, y)
	return maxi(0, low - high + 1)


func _go(target: Vector2, label: String = "", wait: int = 1) -> bool:
	view.go_to(target)
	var start := view.player()
	var remaining := 30 + ceili(start.distance_to(target) * 15.0)
	while view.player().distance_to(target) > 0.046 and remaining > 0:
		await _frames(1)
		remaining -= 1
	var passed := view.player().distance_to(target) <= 0.046
	if not label.is_empty():
		print(label, " -> ", view.player(), " at frame ", world_frames)
		stops.append({"name": label, "world_m": [view.player().x, view.player().y], "height_m": view.player_foot().y,
			"frame": world_frames, "distance_m": start.distance_to(view.player()), "passed": passed})
		_check(label, passed)
	if wait > 0:
		await _frames(wait)
	return passed


func _keyboard(pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_D
	ev.physical_keycode = KEY_D
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _mouse_click(at: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = at
	ev.global_position = at
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	Input.parse_input_event(ev)
	var release := ev.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)


func _stills() -> void:
	var actual_lens: Array[int] = []
	for index: int in range(3):
		view.lens = index
		actual_lens.append(await _pixels_of_actor())
	view.lens = 1
	measures["lens_raster_rows"] = actual_lens
	_check("60 / 75 / 90 px visual targets", abs(actual_lens[0] - 60) <= 4
			and abs(actual_lens[1] - 75) <= 4 and abs(actual_lens[2] - 90) <= 4)
	await _frames(4)
	await _still("01-court-day.png")
	view.set_night(true, true)
	await _frames(4)
	await _still("02-court-night.png")
	view.set_night(false, true)
	var start := view.player()
	_keyboard(true)
	await _frames(13)
	_keyboard(false)
	await _frames(2)
	_check("native keyboard displacement", view.player().x - start.x > 1.20)
	var click_target := Vector2(-3.45, 1.03)
	_mouse_click(view.window_point(click_target))
	await _frames(65)
	_check("native click ray and movement", view.player().distance_to(click_target) < 0.10)
	await _landmark_and_crossings(true)
	await _combat(true)
	_check("all four reused walk frames rendered", view.walk_frames.size() == 4)
	_check("authored occluder crossed the actor sightline", peak_cover > 0)
	var exported := view.site.write_geometry(path.path_join("kite-weir-geometry.glb"))
	_check("editable geometry written from the running scene", exported == OK)


func _landmark_and_crossings(stills: bool) -> void:
	await _go(Vector2(-5.08, -1.55))
	await _go(Vector2(-9.26, -1.85))
	await _go(HIGH_BANK, "walk up the west shelf", 8 if stills else 1)
	_check("camera and foot climbed the terrain", view.player_foot().y > 1.10)
	if stills:
		await _still("03-west-overlook.png")
	await _go(Vector2(-9.22, -2.1))
	await _go(Vector2(-4.36, -3.95))
	await _go(Vector2(-3.47, -8.02), "through the open piers", 10 if stills else 1)
	if stills:
		await _still("04-under-the-sail.png")
	await _go(BEHIND_WEIR, "pass behind the weir", 8 if stills else 1)
	if stills:
		await _still("05-weir-occlusion.png")
	await _go(Vector2(-3.55, -8.28))
	await _go(Vector2(-2.64, -4.0))
	await _go(WEST_BRIDGE)
	var before := view.player()
	await _go(Vector2(8.4, -0.8))
	if stills:
		# Crossing the wet bank away from the bridge must stop short of the channel.
		view.go_to(Vector2(14.4, -0.8))
		await _frames(55)
		_check("unbridged bank blocks the starter body", view.player().x < Site.river(view.player().y) - 0.90)
		await _go(Vector2(7.0, -1.0))
		_check("bridge approach remains accessible", before.x < 7.0)
	await _go(Vector2(7.56, -4.0))
	await _go(Vector2(Site.river(-4.0), -4.0), "raised bridge midpoint", 9 if stills else 1)
	_check("bridge is above open water", view.player_foot().y - Site.WATER_Y > 0.68)
	if stills:
		await _still("06-crossing-the-bridge.png")
	await _go(EAST_BRIDGE, "arrive at east bank")
	await _go(Vector2(18.90, -4.0))
	await _go(Vector2(19.0, 4.95), "round the flood gauge on dry ground")
	await _go(Vector2(17.30, 5.96))
	if not stills:
		view.set_night(true)
	await _go(EAST_FORD)
	await _go(Vector2(Site.river(8.6), 8.6), "lower ford midpoint", 7 if stills else 1)
	_check("ford surface is lower and grounded", view.player_foot().y < 0.0 and view.player_foot().y > Site.WATER_Y)
	if stills:
		await _still("07-the-ford.png")
	await _go(WEST_FORD, "return across the ford")


func _combat(stills: bool) -> void:
	await _go(Vector2(4.24, 6.6))
	await _go(Vector2(0.24, 5.44))
	await _go(Vector2(-0.15, 4.08), "combat court")
	view.encounter_at(true)
	await _frames(94)
	_check("two or more simultaneous approach cues", view.encounter.visible_tells >= 2)
	if stills:
		await _still("08-combat-day.png")
	view.encounter.brush(Vector2(1.0, -0.6))
	view.go_to(Vector2(-3.38, 5.69))
	await _frames(34)
	_check("warning and release phases rendered", view.encounter.phases_seen.has("warning")
			and view.encounter.phases_seen.has("impact"))
	if stills:
		view.set_night(true, true)
	await _go(Vector2(-0.15, 4.08))
	if stills:
		view.encounter_at(false)
		view.encounter_at(true)
		await _frames(94)
		await _still("09-combat-night.png")
	else:
		await _frames(80)
	view.encounter.brush(Vector2(0.77, 0.86))
	await _go(Vector2(-3.45, 7.38), "exit the warning lane while moving")
	await _frames(14)
	view.encounter_at(false)
	if stills:
		view.set_graphics(true)
		await _frames(6)
		await _still("10-night-reduced.png")
	_check("continuous movement out of the warning area", view.player().distance_to(Vector2(-3.45, 7.38)) < 0.1)


func _tour() -> void:
	await _frames(25)
	await _go(Vector2(-3.45, 1.03))
	await _landmark_and_crossings(false)
	await _combat(false)
	_check("uninterrupted travel across the loop", view.travel > 65.0)
	_check("all four walk frames rendered in the take", view.walk_frames.size() == 4)
	await _frames(26)


func _timings() -> Dictionary:
	var results: Dictionary = {}
	for settings: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		await _go(DAY_LOOK)
		view.set_graphics(bool(settings.x))
		view.set_night(bool(settings.y), true)
		view.encounter_at(true)
		await _frames(45)
		var times: Array[float] = []
		var draws := 0
		var previous := Time.get_ticks_usec()
		var points: Array[Vector2] = [Vector2(-0.5, 3.15), Vector2(3.95, 3.0), Vector2(0.7, 8.5), DAY_LOOK]
		var index := 0
		view.go_to(points[index])
		for sample: int in 240:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			times.append(float(now - previous) / 1000.0)
			previous = now
			if view.player().distance_to(points[index]) < 0.12:
				index = (index + 1) % points.size()
				view.go_to(points[index])
			draws = maxi(draws, view.stage.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,
					Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		var sorted := times.duplicate()
		sorted.sort()
		var label := ("reduced" if settings.x else "full") + ("_night" if settings.y else "_day")
		results[label] = {"p50_frame_ms": sorted[119], "p95_frame_ms": sorted[227],
			"peak_viewport_draws": draws, "samples_ms": times, "resolution": [1920, 1080],
			"texture_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)}
		_check(label + " frame and draw samples", draws > 0 and sorted[119] > 0.0)
		view.encounter_at(false)
	results["adapter"] = RenderingServer.get_video_adapter_name()
	results["api"] = RenderingServer.get_video_adapter_api_version()
	return results


func _check(label: String, passed: bool) -> void:
	checks.append({"name": label, "passed": passed})
	if not passed:
		print("CHECK FAILED: ", label)


func _write() -> void:
	var passed := not checks.is_empty()
	for result: Dictionary in checks:
		passed = passed and bool(result["passed"])
	var receipt := {
		"passed": passed, "mode": mode, "engine": Engine.get_version_info()["string"], "frames": world_frames,
		"travel_m": view.travel, "walk_frames": view.walk_frames.keys(), "peak_occluding_cards": peak_cover,
		"rehearsal_phases": view.encounter.phases_seen.keys(), "fixture_foot_overlaps": view.encounter.threat_contacts,
		"checks": checks, "waypoints": stops, "measurements": measures,
	}
	var output := FileAccess.open(path.path_join(mode + ".json"), FileAccess.WRITE)
	if output == null:
		quit(3)
		return
	output.store_string(JSON.stringify(receipt, "\t"))
	output.close()
	print("Kite Weir: ", checks.size(), " checks. Passed: ", passed)
	quit(0 if passed else 1)
