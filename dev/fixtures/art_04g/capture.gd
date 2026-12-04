extends "res://dev/fixtures/art_04f/capture.gd"
## Native evidence uses the comparison launcher and the original input path.

const STUDY := preload("root_vault_study.tscn")
const StudyPreview := preload("preview.gd")
const IDS: Array[String] = ["A", "B", "C", "D"]
const DIAGNOSTICS: Array[String] = ["pigment", "lighting", "materials", "normals"]
const SAMPLE_FRAMES := 360
const DAY_ROUTE: Array[Vector2] = [Vector2(0.0, 8.5), CLEARING, Vector2(0.12, 3.15), Vector2(-0.44, 0.13), Vector2(0.17, -4.24), Vector2(1.39, -7.61), TURN]
const RAIN_ROUTE: Array[Vector2] = [Vector2(0.0, 8.5), CLEARING, Vector2(-2.24, 5.31), Vector2(0.19, 4.82), Vector2(2.29, 4.96), CLEARING]

var _study: StudyPreview
var _comparison_views: Array[Dictionary] = []


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["probe", "stills", "timing", "movie"] or args[2] not in IDS:
		push_error("Select an ART-04G capture mode, a fresh destination and candidate A, B, C or D.")
		quit(2)
		return
	_mode = args[0]
	_out = args[1]
	var choice := IDS.find(args[2])
	_study = STUDY.instantiate() as StudyPreview
	_grove = _study
	_preview = _study
	root.add_child(_study)
	_scene = _study.site as GroveSite
	_freeze(0.0, 0.0, 2.0)
	match _mode:
		"probe", "stills": await _stills(_mode == "stills")
		"timing": await _timings()
		"movie": await _movement(choice)
	_close_receipt(args[2])


func _stills(full: bool) -> void:
	_check(_study.comparison.original.size() >= 70, "The comparison binds the existing world mesh overrides")
	await _ready_frame()
	_check(root.get_texture().get_image().save_png(_out.path_join("launcher.png")) == OK, "Launcher and comparison keys retained")
	var control := await _matched("clearing-day-default")
	for index: int in DIAGNOSTICS.size():
		_tap(KEY_I)
		_check(_study.inspection == index + 1, "The diagnostic key selects " + DIAGNOSTICS[index])
		await _ready_frame()
		await _save("diagnostic-%s.png" % DIAGNOSTICS[index])
	_tap(KEY_I)
	_check(_study.inspection == 0 and not _study.comparison.active, "Diagnostics return to the original control")
	if full:
		for lens_index: int in [2, 0, 1]:
			_tap(LENS_KEYS[lens_index])
			await _ready_frame()
			_check(absf(_ruler() - Preview.ZOOM[lens_index]) < 0.07, "Adult ruler remains %.0f px" % Preview.ZOOM[lens_index])
			if lens_index != 1:
				await _matched("clearing-day-" + ("close" if lens_index == 2 else "distant"))
		_freeze(2.0, 0.0, 2.0)
		await _matched("clearing-night-default")
		_freeze(0.0, 1.0, 2.0)
		await _matched("clearing-day-rain")
		_freeze(2.0, 1.0, 2.0)
		await _matched("clearing-night-rain")
		_freeze(2.0, 1.0, 2.45)
		await _matched("clearing-night-rain-later")
		await _warnings()
		await _material_and_shelf_views()
	await _compare_standalone(control)


func _warnings() -> void:
	await _walk("Open warning rehearsal", CLEARING)
	_freeze(0.0, 0.0, 10.0)
	_tap(KEY_T)
	_freeze(0.0, 0.0, 10.0)
	_freeze(0.0, 0.0, 11.12)
	_check_two_lanes()
	await _matched("rehearsal-day")
	_freeze(2.0, 1.0, 11.12)
	await _matched("rehearsal-night-rain")
	for index: int in IDS.size():
		_tap(StudyPreview.CANDIDATE_KEYS[index])
		await _ready_frame()
		var shown := await _image()
		var rows := await _actor_rows(shown)
		_check(rows >= 61, "%s preserves at least 61 visible actor rows in night rain" % IDS[index])
		_tap(KEY_T)
		_freeze(2.0, 1.0, 11.12)
		var bare := await _image()
		var separation := _difference(shown, bare, Rect2i(493, 450, 980, 505), 4, 0.045)
		_check(separation > 0.035, "%s preserves visible crossing warning contrast in night rain" % IDS[index])
		_measure["warning_" + IDS[index]] = {"visible_actor_rows": rows, "warning_changed_ratio": separation}
		_tap(KEY_T)
		_freeze(2.0, 1.0, 10.0)
		_freeze(2.0, 1.0, 11.12)
	_tap(KEY_G)
	_check(_study.canvas.size == Vector2i(1280, 720) and _scene.rain.visible_instance_count == 76,
		"The Reduced preset retains the ART-04F buffer and rain budget")
	_check_two_lanes()
	await _matched("rehearsal-night-rain-reduced")
	_tap(KEY_G)
	_tap(KEY_T)


func _material_and_shelf_views() -> void:
	_freeze(0.0, 0.0, 2.0)
	await _walk("Split oak study", MATCH_OAK)
	_tap(KEY_C)
	await _ready_frame()
	await _matched("split-oak-day-close")
	_tap(KEY_X)
	for at: Vector2 in [Vector2(0.12, 3.15), Vector2(-0.44, 0.13), Vector2(0.17, -4.24), Vector2(1.39, -7.61),
			TURN, Vector2(4.64, -12.54), Vector2(6.38, -14.56), SHELF]:
		await _walk("Shelf approach", at)
	_tap(KEY_Z)
	await _ready_frame()
	await _matched("shelf-day-distant")
	_freeze(2.0, 1.0, 2.0)
	await _matched("shelf-night-rain-distant")


func _matched(label: String) -> Image:
	var first: Image
	_study._present(0.0, true)
	var state := _shot_state()
	var pose := _study.camera.global_transform
	var foot := _study.foot()
	var warnings := _scene.warnings.active.duplicate()
	for index: int in IDS.size():
		_tap(StudyPreview.CANDIDATE_KEYS[index])
		await _ready_frame()
		_check(_study.candidate == index and _study.camera.global_transform == pose and _study.foot() == foot
			and _shot_state() == state and _scene.warnings.active == warnings,
			"%s %s keeps the matched pose, lens, playback and warning geometry" % [label, IDS[index]])
		var shot := await _save("%s-%s.png" % [label, IDS[index]])
		if index == 0:
			first = shot
	_tap(KEY_F1)
	_comparison_views.append({"view": label, "state": state, "warnings": warnings})
	return first


func _compare_standalone(control: Image) -> void:
	var originals_bound := true
	for piece: MeshInstance3D in _study.comparison.original:
		originals_bound = originals_bound and piece.material_override == _study.comparison.original[piece]
	_check(originals_bound, "Returning to A binds every original material resource")
	_study.free()
	_grove = BENCHMARK.instantiate() as GrovePreview
	_preview = _grove
	root.add_child(_grove)
	_freeze(0.0, 0.0, 2.0)
	await _ready_frame()
	var original := await _image()
	var original_png := _out.path_join("standalone-art-04f.png")
	_check(original.save_png(original_png) == OK, "Standalone ART-04F framebuffer retained")
	var same := control.get_data() == original.get_data()
	var changed := _difference(control, original, Rect2i(Vector2i.ZERO, original.get_size()), 2, 0.015)
	_measure["standalone_control"] = {"byte_identical": same, "changed_ratio_at_0_015": changed,
		"control_sha256": FileAccess.get_sha256(_out.path_join("clearing-day-default-A.png")),
		"standalone_sha256": FileAccess.get_sha256(original_png)}
	_check(changed < 0.003, "Candidate A matches the standalone ART-04F framebuffer within the repeat-render tolerance")


func _movement(choice: int) -> void:
	_tap(StudyPreview.CANDIDATE_KEYS[choice])
	await _ready_frame()
	await _ticks(35)
	_tap(KEY_M)
	await _walk("Enter the clearing during daylight", CLEARING)
	_tap(KEY_T)
	await _ticks(67)
	_check_two_lanes()
	await _walk("Sidestep crossing warnings", Vector2(-2.24, 5.31))
	await _walk("Return to the open route", Vector2(0.12, 3.15))
	_tap(KEY_6)
	_tap(KEY_P)
	await _walk("Pass the split oak in changing light", Vector2(-0.44, 0.13))
	await _walk("Night-rain passage", Vector2(0.17, -4.24))
	await _walk("Approach the foreground bough", Vector2(1.39, -7.61))
	await _walk("Follow the turn into the fork", TURN)
	await _settle_light(2.0)
	await _settle_weather(1.0)
	await _ticks(53)
	_check(_stride_cels.size() == 4, "%s captures all four original walking cels" % IDS[choice])


func _timings() -> void:
	# Deterministic continuous path per frame. Frame intervals remain real wall time.
	_study.set_process(false)
	_study.set_physics_process(false)
	for tier: int in GrovePreview.QUALITY_NAMES.size():
		if tier > 0:
			_tap(KEY_G)
		for night: bool in [false, true]:
			for choice: int in [0, 2, 1, 3]:
				_tap(StudyPreview.CANDIDATE_KEYS[choice])
				await _sample_route(tier, night, IDS[choice])


func _sample_route(tier: int, night: bool, id: String) -> void:
	var route := RAIN_ROUTE if night else DAY_ROUTE
	var warnings := _scene.warnings
	warnings.hide()
	_freeze(2.0 if night else 0.0, 1.0 if night else 0.0, 2.0)
	if night:
		warnings.show()
		_study._present(0.0, true)
	for warm: int in 40:
		await RenderingServer.frame_post_draw
	var wall: Array[float] = []
	var draw_max := 0
	var primitives_max := 0
	var rid := _study.canvas.get_viewport_rid()
	var first := Time.get_ticks_usec()
	var stamp := first
	for frame: int in SAMPLE_FRAMES:
		var progress := float(frame) * (route.size() - 1) / (SAMPLE_FRAMES - 1)
		var segment := mini(floori(progress), route.size() - 2)
		var at := route[segment].lerp(route[segment + 1], progress - segment)
		if not _study._geometry.commit_circle_pose(Preview.PLAYER, 0, Preview._point(at)):
			_check(false, "Matched camera path stays on reachable ground")
			break
		_study.seconds = 2.0 + float(frame) / 60.0
		_study._stride = float(frame) / 60.0
		_study._pose(true)
		_study._present(1.0 / 60.0, frame == 0)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		wall.append((now - stamp) / 1000.0)
		stamp = now
		draw_max = maxi(draw_max, RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		primitives_max = maxi(primitives_max, RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
			RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	var sorted := wall.duplicate()
	sorted.sort()
	var label := "%s / %s / %s" % [id, GrovePreview.QUALITY_NAMES[tier], "night rain and warnings" if night else "clear daylight"]
	_check(wall.size() == SAMPLE_FRAMES, "Full sustained frame sample for " + label)
	if sorted.is_empty():
		return
	_profiles.append({"label": label, "candidate": id, "preset": GrovePreview.QUALITY_NAMES[tier], "night_rain": night,
		"path_xz_m": route.map(func(at: Vector2) -> Array: return [at.x, at.y]), "render_size_px": [_study.canvas.size.x, _study.canvas.size.y],
		"wall_seconds": (stamp - first) / 1000000.0, "frame_ms": wall,
		"p50_ms": sorted[roundi((sorted.size() - 1) * 0.50)], "p95_ms": sorted[roundi((sorted.size() - 1) * 0.95)],
		"draw_calls_max": draw_max, "primitives_max": primitives_max,
		"texture_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"buffer_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)})
	print(label, " ", _profiles[-1].p50_ms, " / ", _profiles[-1].p95_ms, " ms")


func _freeze(phase: float, weather: float, seconds: float) -> void:
	_preview.environment_paused = true
	_preview.cycling = false
	_preview.phase = phase
	_preview.target_phase = phase
	_preview.weather = weather
	_preview.target_weather = weather
	_preview.seconds = seconds
	_preview._present(0.0, true)


func _check_two_lanes() -> void:
	var lanes := _scene.warnings.active
	_check(lanes.has("western-lane") and lanes.has("northern-lane"), "Both original crossing warning lanes are active")


func _shot_state() -> Array:
	return [_study.lens, _study.phase, _study.weather, _study.seconds, str(_study.foot()),
		str(_study.camera.global_transform), [_study.canvas.size.x, _study.canvas.size.y]]


func _ready_frame() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw


func _close_receipt(candidate: String) -> void:
	var file := FileAccess.open(_out.path_join(_mode + ".json"), FileAccess.WRITE)
	if file == null:
		push_error("Could not retain the ART-04G receipt.")
		quit(2)
		return
	var receipt := {"mode": _mode, "candidate": candidate, "passed": _bad.is_empty(), "checks": _checks,
		"failures": _bad, "measurements": _measure, "matched_views": _comparison_views, "walks": _route,
		"runtime_samples": _profiles, "engine": Engine.get_version_info().string,
		"renderer": RenderingServer.get_current_rendering_method(), "gpu": RenderingServer.get_video_adapter_name(),
		"driver_api": RenderingServer.get_video_adapter_api_version(), "window_size": [root.size.x, root.size.y],
		"vsync": DisplayServer.window_get_vsync_mode()}
	file.store_string(JSON.stringify(receipt, "  ") + "\n")
	file.close()
	print("ART-04G %s: %d checks, %d arrivals, passed=%s" % [_mode, _checks.size(), _route.size(), _bad.is_empty()])
	quit(0 if _bad.is_empty() else 1)
