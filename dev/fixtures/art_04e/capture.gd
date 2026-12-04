extends "res://dev/fixtures/art_04d/capture.gd"
## The same operating path as the playable fixture, with fixed comparison views.

const ROOT_VAULT := preload("root_vault.tscn")
const VaultSite := preload("site.gd")
const FOREST_TOE := Vector3(-3.2, 0.40, 2.90)
const DISTANT_KNEE := Vector3(-1.3, 0.91, -10.75)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["frame", "verify", "recording"]:
		push_error("Choose frame, verify or recording and a fresh evidence directory.")
		quit(2)
		return
	_mode = args[0]
	_out = args[1]
	_preview = ROOT_VAULT.instantiate() as Preview
	root.add_child(_preview)
	await _ticks(25)
	if _mode == "recording":
		await _movie()
	else:
		await RenderingServer.frame_post_draw
		var ui := root.get_texture().get_image()
		_check(_preview._help.text.contains("Canopy rain  P") and _preview._status.text.contains("The Root Vault"),
			"The owner launcher shows the Root Vault controls")
		_check(ui.save_png(_out.path_join("launcher.png")) == OK, "Launcher image saved")
		_tap(KEY_H)
		await _compare()
		if _mode == "verify":
			_verify_sculpt_contacts()
			await _terrain_walk()
	_finish()


func _compare() -> void:
	var stillness := _preview.camera.global_transform
	var day := await _image()
	_check(day.save_png(_out.path_join("01-vault-day.png")) == OK, "Matched daylight view saved")
	var pitch := rad_to_deg(asin(_preview.camera.global_basis.z.y))
	_measure["camera_pitch_degrees"] = pitch
	_profiles.clear()
	_check(absf(pitch - 45.0) < 0.002, "Camera retains the approved 45-degree perspective")
	var scale := []
	for lens: int in 3:
		_tap(LENS_KEYS[lens])
		await RenderingServer.frame_post_draw
		var target := Preview.ZOOM[lens]
		var apparent := _ruler()
		scale.append(apparent)
		_check(absf(apparent - target) < 0.05, "Adult ruler resolves to %.0f px" % target)
	_measure["adult_ruler_pixels_1080p"] = scale
	_tap(KEY_X)
	await _ticks(16)
	if _mode == "verify":
		await _profile("Root Vault day, clear")
	_tap(KEY_5)
	await _settle_light(1.0)
	await _still("02-vault-dusk.png")
	_tap(KEY_6)
	await _settle_light(2.0)
	var night := await _image()
	_check(night.save_png(_out.path_join("03-vault-night.png")) == OK, "Matched nighttime view saved")
	_check(stillness.is_equal_approx(_preview.camera.global_transform), "Lighting views share the same perspective")
	var changed := _difference(day, night, Rect2i(280, 120, 1340, 850), 9, 0.045)
	_measure["day_night_changed_ratio"] = changed
	_check(changed > 0.46, "Lighting changes the woodland on the rendered surface")
	_tap(KEY_M)
	var actor_rows := await _actor_rows(await _image())
	_measure["night_actor_rows"] = actor_rows
	_check(actor_rows >= 62, "The existing traveler remains readable in the night clearing")
	_tap(KEY_M)
	if _mode == "verify":
		_tap(KEY_P)
		await _settle_weather(1.0)
		var first := await _image()
		await _ticks(78)
		var later := await _image()
		var movement := _difference(first, later, Rect2i(200, 145, 1510, 842), 4, 0.023)
		_measure["stationary_rain_and_fronds_changed_ratio"] = movement
		_check(movement > 0.003 and stillness.is_equal_approx(_preview.camera.global_transform),
			"Canopy and rain move while the actor and camera stay put")
		await _profile("Root Vault night, canopy rain")
		_tap(KEY_P)
	_tap(KEY_4)
	await _settle_light(0.0)
	await _settle_weather(0.0)


func _verify_sculpt_contacts() -> void:
	var forest := _preview.site as VaultSite
	var named: Array = forest.vault_ground.recipe.models
	var toe_results := []
	var shell_results := []
	var total := 0
	for row: Dictionary in named:
		var model: Node3D = forest.specimens[String(row.name)]
		var mesh := _shell(model)
		var arrays := mesh.mesh.surface_get_arrays(0)
		var nodes: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var tris := indices.size() / 3.0
		total += int(tris)
		var drift := mesh.global_position.y - forest.ground.height(Vector2(mesh.global_position.x, mesh.global_position.z))
		shell_results.append({"asset": row.name, "triangles": tris, "datum_error_m": drift})
		_check(absf(drift) < 0.001 and is_equal_approx(tris, float(row.faces)) and row.open_edges == 0,
			"%s imports one closed authored shell on its terrain datum" % row.name)
		for toe: Array in row.toes:
			var at := Vector2(toe[0], toe[1])
			var low := INF
			for p: Vector3 in nodes:
				var world := mesh.to_global(p)
				if Vector2(world.x, world.z).distance_squared_to(at) <= 0.48 * 0.48:
					var y := forest.ground.height(Vector2(world.x, world.z))
					low = minf(low, world.y - y)
			toe_results.append({"asset": row.name, "at_m": toe.slice(0, 2), "nearest_shell_gap_m": low})
			_check(low <= -0.035, "%s shape extends below terrain at %s" % [row.name, at])
	var plants := forest.roots.size()
	var gap := _worst_gap(forest.roots)
	_check(plants >= 75 and gap <= -0.020, "Understory contact is fitted across the actual terrain slopes")
	_measure["authored_shells"] = shell_results
	_measure["authored_triangles"] = total
	_measure["measured_sculpt_toes"] = toe_results
	_measure["placed_understory"] = plants
	_measure["worst_understory_gap_m"] = gap


func _terrain_walk() -> void:
	var near_initial := _preview.camera.unproject_position(FOREST_TOE)
	var far_initial := _preview.camera.unproject_position(DISTANT_KNEE)
	var spawn := _preview.player()
	_key(KEY_W, true)
	await _ticks(38)
	_key(KEY_W, false)
	await _ticks(12)
	_check(spawn.y - _preview.player().y > 2.0 and absf(spawn.x - _preview.player().x) < 0.06,
		"The unchanged movement handler takes keyboard input")
	await _walk("Approach the split oak", Vector2(-1.85, 3.76))
	_tap(KEY_C)
	await _ticks(20)
	await _still("04-oak-contact-day.png")
	_tap(KEY_6)
	await _settle_light(2.0)
	await _still("05-oak-contact-night.png")
	_tap(KEY_4)
	_tap(KEY_X)
	await _settle_light(0.0)
	await _walk("Cross the exposed paper", Vector2(-0.10, 1.60))
	var first := _preview.player()
	_click(Vector2(-7.7, 1.70))
	await _ticks(143)
	var obstruction := _preview.player()
	_measure["split_oak_sweep"] = {"start_m": [first.x, first.y], "stop_m": [obstruction.x, obstruction.y]}
	_check(obstruction.x < -2.25 and obstruction.x > -6.15 and absf(obstruction.y - 1.70) < 0.21,
		"The real swept footprint prevents walking through the split oak")
	await _walk("Return to the clearing", Vector2(-0.22, 0.66))
	var before_rise := _preview.foot().y
	await _walk("Thread between buttresses", Vector2(0.50, -4.22))
	await _walk("Climb to the ridge oak", Vector2(1.75, -8.08))
	await _walk("Reach the bend", Vector2(2.50, -11.54))
	var rise := _preview.foot().y - before_rise
	_measure["walk_rise_m"] = rise
	_check(rise > 0.41, "The foot follows the elevation change on the route")
	var near_now := _preview.camera.unproject_position(FOREST_TOE)
	var far_now := _preview.camera.unproject_position(DISTANT_KNEE)
	var spacing := absf(near_now.distance_to(far_now) - near_initial.distance_to(far_initial))
	_measure["near_far_separation_change_px"] = spacing
	_check(spacing > 45.0, "Foreground and ridge silhouettes separate as the camera travels")
	_check(_stride_cels.size() == 4, "The existing actor displays all four gait cels")
	await _still("06-ridge-arrival.png")


func _movie() -> void:
	await _ticks(94)
	await _walk("Approach the oak knee", Vector2(-1.80, 4.64))
	await _walk("Walk out into the clearing", Vector2(-0.18, 0.63))
	await _ticks(80)
	_tap(KEY_5)
	await _walk("Enter the root passage", Vector2(0.48, -4.30))
	_tap(KEY_P)
	_tap(KEY_6)
	await _walk("Climb beside the hollow oak", Vector2(1.77, -8.16))
	await _walk("Reach the northern bend", Vector2(2.55, -11.44))
	await _ticks(165)
	_check(_preview.phase > 1.95 and _preview.weather > 0.98, "The continuous walk reaches night and canopy rain")
	await _walk("Return along the root passage", Vector2(1.14, -6.35))
	await _ticks(72)


func _shell(model: Node3D) -> MeshInstance3D:
	if model is MeshInstance3D:
		return model as MeshInstance3D
	return model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D


func _finish() -> void:
	var report := {"mode": _mode, "passed": _bad.is_empty(), "checks": _checks, "failures": _bad,
		"measurements": _measure, "walks": _route, "runtime_samples": _profiles,
		"engine": Engine.get_version_info().string, "executable": OS.get_executable_path(),
		"renderer": RenderingServer.get_current_rendering_method(), "gpu": RenderingServer.get_video_adapter_name(),
		"render_size": [1920, 1080], "window_size": [root.size.x, root.size.y]}
	var file := FileAccess.open(_out.path_join(_mode + ".json"), FileAccess.WRITE)
	if file == null:
		push_error("Could not retain the Root Vault receipt.")
		quit(2)
		return
	file.store_string(JSON.stringify(report, "  ") + "\n")
	file.close()
	print("ART-04E %s: %d checks, %d arrivals, passed=%s" % [_mode, _checks.size(), _route.size(), _bad.is_empty()])
	quit(0 if _bad.is_empty() else 1)
