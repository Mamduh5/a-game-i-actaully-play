extends "res://dev/fixtures/art_04e/capture.gd"
## Native comparison and rehearsal use the same controls as the owner launcher.

const BENCHMARK := preload("root_vault.tscn")
const GrovePreview := preload("preview.gd")
const GroveSite := preload("site.gd")
const MATCH_OAK := Vector2(-1.85, 3.76)
const TURN := Vector2(2.47, -10.90)
const NORTH_END := Vector2(0.22, -19.19)
const SHELF := Vector2(7.62, -17.48)
const CLEARING := Vector2(0.27, 6.61)

var _grove: GrovePreview
var _scene: GroveSite


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["frame", "verify", "recording", "combat"]:
		push_error("Select an ART-04F capture mode and a fresh evidence directory.")
		quit(2)
		return
	_mode = args[0]
	_out = args[1]
	_grove = BENCHMARK.instantiate() as GrovePreview
	_preview = _grove
	root.add_child(_grove)
	_scene = _grove.site as GroveSite
	await _ticks(24)
	match _mode:
		"recording":
			await _walkthrough()
		"combat":
			await _rehearsal(false)
		"frame":
			await _opening(false)
		"verify":
			await _opening(true)
			_sculpt_evidence()
			await _walkthrough()
			_tap(KEY_R)
			await _rehearsal(true)
			await _reduced_preview()
	_finish()


func _opening(full: bool) -> void:
	await RenderingServer.frame_post_draw
	var ui := root.get_texture().get_image()
	_check(_grove._help.text.contains("Graphics  G (Full)") and _grove._status.text.contains("The Root Vault"),
		"Launcher advertises the Root Vault presentation and graphics settings")
	_check(ui.save_png(_out.path_join("launcher.png")) == OK, "Launcher frame retained")
	_tap(KEY_H)
	var original := _preview.camera.global_transform
	var day := await _save("01-clearing-day.png")
	var scales: Array[float] = []
	for index: int in 3:
		_tap(LENS_KEYS[index])
		await _ticks(13)
		await RenderingServer.frame_post_draw
		var height := _ruler()
		scales.append(height)
		_check(absf(height - Preview.ZOOM[index]) < 0.07, "Lens %d retains the approved adult ruler" % index)
	_measure["ruler_1080p_px"] = scales
	var pitch := rad_to_deg(asin(_preview.camera.global_basis.z.y))
	_measure["pitch_degrees"] = pitch
	_check(absf(pitch - 45.0) < 0.002, "Camera retains the 45-degree perspective")
	_tap(KEY_X)
	await _ticks(16)
	if full:
		await _profile("Full / clear day / clearing")
	_tap(KEY_6)
	await _settle_light(2.0)
	var night := await _save("02-clearing-night.png")
	_check(_preview.camera.global_transform.is_equal_approx(original), "Day and night use the same camera transform")
	_measure["day_night_changed_ratio"] = _difference(day, night, Rect2i(295, 140, 1330, 790), 9, 0.044)
	_check(float(_measure.day_night_changed_ratio) > 0.45, "Canopy, materials and paper visibly respond to night")
	if full:
		_tap(KEY_P)
		await _settle_weather(1.0)
		var fresh := await _image()
		await _ticks(79)
		var later := await _image()
		var living := _difference(fresh, later, Rect2i(185, 149, 1550, 840), 4, 0.023)
		_check(living > 0.003 and _preview.camera.global_transform.is_equal_approx(original), "Fronds and rain move from a fixed camera")
		_measure["stationary_weather_and_fronds_ratio"] = living
		await _profile("Full / night rain / clearing")
		_tap(KEY_P)
	_tap(KEY_4)
	await _settle_light(0.0)
	await _settle_weather(0.0)
	await _walk("Split oak comparison pose", MATCH_OAK)
	_tap(KEY_C)
	await _ticks(21)
	await _save("03-split-oak-day.png")
	_tap(KEY_6)
	await _settle_light(2.0)
	await _save("04-split-oak-night.png")
	_tap(KEY_4)
	_tap(KEY_X)
	await _settle_light(0.0)
	_tap(KEY_R)
	await _ticks(16)


func _sculpt_evidence() -> void:
	var rows: Array = _scene.vault.recipe.models
	var contacts := []
	var types := []
	for specimen: Dictionary in rows:
		var body := _shell(_scene.specimens[String(specimen.name)])
		var arrays := body.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var conditions := int(specimen.open_edges) == 0 and float(specimen.faces) == indices.size() / 3.0
		_check(conditions, "%s keeps the baked closed geometry in the native scene" % specimen.name)
		types.append({"asset": specimen.name, "triangles": specimen.faces, "tier": specimen.kind})
		for toe: Array in specimen.toes:
			var at := Vector2(toe[0], toe[1])
			var low := INF
			for local: Vector3 in vertices:
				var world := body.to_global(local)
				var p := Vector2(world.x, world.z)
				if p.distance_squared_to(at) <= 0.58 * 0.58:
					low = minf(low, world.y - _scene.ground.height(p))
			contacts.append({"asset": specimen.name, "at_m": toe.slice(0, 2), "gap_m": low})
			_check(is_finite(low) and low < -0.04, "%s embeds at %s" % [specimen.name, at])
	var plant_gap := _worst_gap(_scene.roots)
	_check(_scene.roots.size() > 54 and plant_gap < -0.020, "Layered plants remain terrain-fitted")
	_measure["source_forms"] = types
	_measure["root_and_ledge_contacts"] = contacts
	_measure["planted_pockets"] = {"stems": _scene.roots.size(), "largest_gap_m": plant_gap}


func _walkthrough() -> void:
	var initial := _preview.player()
	var spawn_y := _preview.foot().y
	await _ticks(50 if _mode == "recording" else 12)
	_key(KEY_W, true)
	await _ticks(46)
	_key(KEY_W, false)
	await _ticks(12)
	_check(initial.y - _preview.player().y > 2.65, "The continuous route begins with keyboard movement")
	await _walk("Open clearing", Vector2(0.12, 3.15))
	if _mode == "verify":
		var from := _preview.player()
		_click(Vector2(-7.72, 2.87))
		await _ticks(157)
		var stop := _preview.player()
		_measure["solid_split_oak_sweep"] = {"from_m": [from.x, from.y], "stop_m": [stop.x, stop.y]}
		_check(stop.x > -6.20 and stop.x < -2.20, "Walking into the split oak stops at its physical root")
	await _walk("Clearing throat", Vector2(-0.44, 0.13))
	await _walk("Winding passage", Vector2(0.17, -4.24))
	await _walk("Bend between the old trees", Vector2(1.39, -7.61))
	await _walk("Fork in the trail", TURN)
	if _mode == "verify":
		await _save("05-fork-day.png")
		await _foreground_witness()
		await _walk("Passage beyond the fork", Vector2(0.98, -14.15))
		await _walk("North woodland margin", NORTH_END)
		await _save("06-woodland-day.png")
		await _walk("Return to the north bend", Vector2(0.98, -14.15))
		await _walk("Back to the fork", TURN)
	else:
		_tap(KEY_5)
	await _walk("Shelf path entrance", Vector2(4.64, -12.54))
	await _walk("Shelf incline", Vector2(6.38, -14.56))
	if _mode == "recording":
		_tap(KEY_P)
		_tap(KEY_6)
	await _walk("Rain shelf overlook", SHELF)
	var rise := _preview.foot().y - spawn_y
	_measure["shelf_rise_m"] = rise
	_check(rise > 1.45, "The side route climbs from the clearing to the rain shelf")
	_check(_stride_cels.size() == 4, "The existing Undying shows all four gait cels")
	if _mode == "verify":
		await _save("07-shelf-day.png")
		_tap(KEY_Z)
		await _ticks(19)
		await _save("07a-shelf-wide.png")
		_tap(KEY_X)
		_tap(KEY_6)
		await _settle_light(2.0)
		await _save("07b-shelf-night.png")
	else:
		await _settle_light(2.0)
		await _settle_weather(1.0)
		await _ticks(110)
		await _walk("Return from the shelf in night rain", Vector2(6.30, -14.63))
		await _walk("Reconnect to the main passage", Vector2(4.57, -12.46))
		await _ticks(54)


func _foreground_witness() -> void:
	_tap(KEY_M)
	var under_branch := await _image()
	var visible_rows := await _actor_rows(under_branch)
	var at := Vector2i(_preview.camera.unproject_position(_preview.foot()))
	_measure["foreground_passage"] = {"adult_visible_rows": visible_rows, "foot_px": [at.x, at.y]}
	_check(visible_rows >= 61 and at.x > 860 and at.x < 1060 and at.y > 810 and at.y < 910,
		"Traveler remains legible in the camera frame under the foreground bough")
	_tap(KEY_M)


func _rehearsal(verify: bool) -> void:
	_tap(KEY_4)
	await _settle_light(0.0)
	await _walk("Enter the open rehearsal space", CLEARING)
	_tap(KEY_T)
	await _ticks(67)
	var two := _scene.warnings.active
	_check(two.has("western-lane") and two.has("northern-lane"), "Two crossing warning directions overlap in the clearing")
	if verify:
		var on := await _save("08-combat-day.png")
		_tap(KEY_M)
		var holding := await _image()
		_tap(KEY_T)
		var bare := await _image()
		var amount := _difference(holding, bare, Rect2i(493, 450, 980, 505), 4, 0.045)
		_measure["warpaint_changed_ratio"] = amount
		_check(amount > 0.035 and on.get_width() == 1920, "Both lanes distinguish themselves from paper and shadow")
		_tap(KEY_M)
		_tap(KEY_T)
	await _walk("Sidestep across the clearing", Vector2(-2.24, 5.31))
	await _walk("Move toward the eastern shoulder", Vector2(2.29, 4.96))
	_tap(KEY_6)
	_tap(KEY_P)
	await _settle_light(2.0)
	await _settle_weather(1.0)
	await _walk("Night warning approach", CLEARING)
	_tap(KEY_T)
	await _ticks(16)
	_tap(KEY_T)
	await _ticks(67)
	_check(_scene.warnings.active.size() >= 2, "The crossing lanes remain active in the night rain setting")
	if verify:
		_tap(KEY_M)
		var night := await _save("09-combat-night.png")
		var visible_rows := await _actor_rows(night)
		_measure["night_rehearsal_actor_rows"] = visible_rows
		_check(visible_rows > 61, "Rain and crossing tells preserve the night character silhouette")
		_tap(KEY_T)
		var bare_night := await _image()
		var amount := _difference(night, bare_night, Rect2i(493, 450, 980, 505), 4, 0.045)
		_measure["night_tell_changed_ratio"] = amount
		_check(amount > 0.035, "Night warnings retain their boundary and stroke contrast")
		_tap(KEY_M)
		await _profile("Full / night rain / rehearsal viewpoint")
	else:
		await _walk("Move against the crossing lanes", Vector2(2.45, 7.32))
		await _walk("Retreat toward the sheltered edge", Vector2(-1.94, 7.0))
		await _ticks(81)


func _reduced_preview() -> void:
	var mapped_before := _grove.window_point(Vector2(0.82, 4.57))
	var contact_before := _scene.feet.duplicate()
	var shadow_before := _scene.atmosphere.sun.directional_shadow_max_distance
	var primary := _scene._hero_skin.get_shader_parameter("component") as Texture2D
	var first_width := primary.get_width()
	primary = null
	_tap(KEY_G)
	await _ticks(24)
	await RenderingServer.frame_post_draw
	var low_map := _grove.window_point(Vector2(0.82, 4.57))
	var low := _scene._hero_skin.get_shader_parameter("component") as Texture2D
	_check(_grove.canvas.size == Vector2i(1280, 720) and low.get_width() * 2 == first_width, "Reduced renders with a smaller buffer and half-size textures")
	_check(_scene.rain.visible_instance_count == 76 and not _scene.detail[0].visible
		and _scene.atmosphere.sun.directional_shadow_max_distance < shadow_before, "Reduced preset lowers rain, decoration and shadows")
	_check(_scene.feet == contact_before and mapped_before.distance_to(low_map) < 0.9, "Graphics settings preserve footprints and pointer projection")
	await _profile("Reduced / night rain / rehearsal viewpoint")
	_tap(KEY_T)
	await _ticks(68)
	_check(_scene.warnings.active.size() == 2, "Reduced graphics draws both crossing warnings")
	await _save("10-combat-reduced.png")
	await _walk("Reduced graphics pointer arrival", Vector2(1.93, 3.57))
	_tap(KEY_G)
	await _ticks(20)
	_check(_grove.canvas.size == Vector2i(1920, 1080) and _scene.detail[0].visible, "Returning to full restores decoration and resolution")
	_measure["graphics_profiles"] = {"full_buffer_px": [1920, 1080], "reduced_buffer_px": [1280, 720],
		"full_paint_width": first_width, "reduced_paint_width": low.get_width(), "full_rain": _scene.rain.instance_count, "reduced_rain": 76}


func _save(filename: String) -> Image:
	var shot := await _image()
	_check(shot.get_size() == _grove.canvas.size and shot.save_png(_out.path_join(filename)) == OK,
		"Native frame retained " + filename)
	return shot


func _finish() -> void:
	var receipt := {"mode": _mode, "passed": _bad.is_empty(), "checks": _checks, "failures": _bad,
		"measurements": _measure, "walks": _route, "runtime_samples": _profiles,
		"engine": Engine.get_version_info().string, "executable": OS.get_executable_path(),
		"renderer": RenderingServer.get_current_rendering_method(), "gpu": RenderingServer.get_video_adapter_name(),
		"render_size": [1920, 1080], "window_size": [root.size.x, root.size.y]}
	var file := FileAccess.open(_out.path_join(_mode + ".json"), FileAccess.WRITE)
	if file == null:
		push_error("Could not retain the Root Vault receipt.")
		quit(2)
		return
	file.store_string(JSON.stringify(receipt, "  ") + "\n")
	file.close()
	print("ART-04F %s: %d checks, %d arrivals, passed=%s" % [_mode, _checks.size(), _route.size(), _bad.is_empty()])
	quit(0 if _bad.is_empty() else 1)
