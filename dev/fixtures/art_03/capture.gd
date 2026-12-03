extends SceneTree
## Render the studies through their ordinary preview entry point.

const Preview := preload("preview.gd")
const SCENE := preload("preview.tscn")


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not DirAccess.dir_exists_absolute(args[0]) or DisplayServer.get_name() == "headless":
		push_error("ART-03 capture needs the native renderer and an existing output directory.")
		quit(1)
		return
	if change_scene_to_packed(SCENE) != OK:
		quit(1)
		return
	await scene_changed
	var preview := current_scene as Preview
	RenderingServer.set_default_clear_color(Color("#f8f3e9"))
	var rows: Array[Dictionary] = []
	var passed := preview.idle_bounds == Rect2i(92, 32, 89, 270)
	for index: int in Preview.STUDIES.size():
		preview.select_study(index)
		var zooms: Array[int] = [1]
		if index == 2:
			zooms = [0, 1, 2]
		for zoom_index: int in zooms:
			preview.select_zoom(zoom_index)
			preview.actor.show()
			preview.shadow.show()
			await RenderingServer.frame_post_draw
			var frame := preview.canvas.get_texture().get_image()
			var target: float = Preview.HEIGHTS[zoom_index]
			var filename := "%s-%d.png" % [String(Preview.STUDIES[index][0]), int(target)]
			var saved := frame.save_png(args[0].path_join(filename)) == OK
			preview.actor.hide()
			preview.shadow.hide()
			await RenderingServer.frame_post_draw
			var background := preview.canvas.get_texture().get_image()
			var foot := preview.stage.to_global(preview.actor.position)
			var raster_rows := _visible_rows(frame, background, Vector2i(foot), roundi(target))
			var valid := saved and frame.get_size() == Preview.FRAME and absi(raster_rows - roundi(target)) <= 5
			passed = passed and valid
			rows.append({"file": filename, "anchor": [foot.x, foot.y], "target_px": target,
				"contrasting_actor_rows_px": raster_rows, "width_px": frame.get_width(),
				"height_px": frame.get_height(), "passed": valid})
	var receipt := FileAccess.open(args[0].path_join("calibration.json"), FileAccess.WRITE)
	if receipt == null:
		quit(1)
		return
	receipt.store_string(JSON.stringify({"passed": passed, "frames": rows}, "\t") + "\n")
	receipt.close()
	quit(0 if passed else 1)


func _visible_rows(frame: Image, background: Image, foot: Vector2i, target: int) -> int:
	var visible := 0
	for y: int in range(foot.y - target - 8, foot.y + 4):
		for x: int in range(foot.x - 32, foot.x + 32):
			var change := absf(frame.get_pixel(x, y).get_luminance() - background.get_pixel(x, y).get_luminance())
			if change > 0.13:
				visible += 1
				break
	return visible
