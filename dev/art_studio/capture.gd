extends SceneTree
const Studio := preload("studio.gd")
const SCENE := preload("studio.tscn")
var app: Studio
var checks := {}
var destination: String


class FixedClockLibrary extends Studio.Library:
	func _wall_millis() -> int:
		return 1700000000000


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		quit(2)
		return
	var mode := args[0]
	destination = args[1]
	app = SCENE.instantiate()
	root.add_child(app)
	await process_frame
	if app.slots.size() != 3:
		quit(2)
		return
	app.set_process(false)
	if args.size() == 3:
		var settings: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[2]))
		if not settings is Dictionary or not restore(settings):
			push_error("Capture configuration does not match this registry.")
			quit(2)
			return
	if mode == "movie":
		var state := app.snapshot()
		var elapsed := 0
		while elapsed < 120:
			await process_frame
			for slot: Studio.Slot in app.slots:
				slot.elapse(1.0/30.0)
			elapsed += 1
		save("movie",{"passed":true,"sample_frames":elapsed,"fps":30,"opening":state,"closing":app.snapshot()})
		quit()
		return
	if mode == "still":
		await still("comparison")
		save("still",{"passed":not checks.values().has(false),"configuration":app.snapshot()})
		quit(1 if checks.values().has(false) else 0)
		return
	checks["registry"] = app.library.errors.is_empty() and app.library.assets.size() >= 8
	# A design study has painted plates. Exercise motion with an animated reference.
	if app.slots[0].is_design():
		checks["three_whole_figure_studies"] = app.slots.all(func(s: Studio.Slot) -> bool: return s.is_design() and s.subject is TextureRect)
		if app.asset.candidates[0].has("painting"):
			var swapped := app.asset.duplicate(true)
			swapped.candidates[0].painting = swapped.candidates[1].painting
			checks["changed_painting_rejected"] = not app.library._valid(swapped,{})
		await still("whole-figure-studies")
		for nominal: int in [60,75,90]:
			app.set_value("pixels",nominal)
			await still("designs-"+str(nominal))
			checks["design_height_%d"%nominal] = app.slots.all(func(s: Studio.Slot) -> bool: return absf((s.subject as TextureRect).size.y-nominal)<=1.0)
		app.set_value("pixels",175)
		app.show_history()
		checks["rejections_visible"] = app.history_text.text.contains("Owner rejected") and app.history_text.text.contains("64742d1")
		app.history_dialog.hide()
		app.open_court()
		checks["static_study_kept_out_of_combat"] = not is_instance_valid(app.pilot)
		show_animated_reference()
	checks["three_source_revisions"] = app.slots[0].art.revision != app.slots[1].art.revision and app.slots[1].art.revision != app.slots[2].art.revision
	for action: int in [4,5]:
		app.set_value("motion",action)
		for slot: Studio.Slot in app.slots:
			slot.seek(5)
			var early := float(slot.subject.get("hurt_started")) < 0.0 and int(slot.subject.get("hit_tick")) < 0
			slot.seek(36)
			var hurt := float(slot.subject.get("hurt_started"))
			checks["hit_timing_%d_%s" % [action,slot.art.id]] = early and hurt >= 0.0 and hurt < 0.20
	app.motion.select(2)
	app.motion.item_selected.emit(2)
	for slot: Studio.Slot in app.slots:
		slot.seek(35)
	await still("comparison")
	app.target.select(2)
	app.target.item_selected.emit(2)
	app.transport("step")
	checks["independent_step"] = app.slots[1].tick==36 and app.slots[0].tick==35
	app.transport("back")
	checks["step_back"] = app.slots[1].tick==35 and not app.slots[1].playing
	app.target.select(0)
	app.switch_target(0)
	app.transport("replay")
	app.set_value("rate",0.5)
	for slot: Studio.Slot in app.slots:
		slot.elapse(0.2)
	checks["sync_replay_speed"] = app.slots.all(func(s: Studio.Slot) -> bool: return s.tick == 6)
	app.set_value("heading",4)
	app.set_value("lighting",2)
	app.set_value("weapon",2)
	app.set_value("pixels",75)
	app.set_value("motion",3)
	for slot: Studio.Slot in app.slots:
		slot.seek(37)
	app.switch_target(0)
	await still("ability-night")
	# Journal points at fresh verifier evidence, never at the owner's decisions.
	app.journal = destination.replace("\\","/").path_join("fixture-journal")
	for decision: String in ["select","reject-all","refine"]:
		app.feedback.text = "Qualification fixture " + decision
		app.save_choice(decision,1 if decision=="select" else -1)
	var events := Studio.Library.new().history(app.journal,app.asset.asset)
	checks["persistent_three_decisions"] = events.size()==3 and events[0].candidate.revision==app.slots[1].art.revision and events[2].feedback.ends_with("refine")
	var tied := FixedClockLibrary.new()
	tied.discover()
	var shared_path := destination.replace("\\","/").path_join("same-millisecond")
	var ordered := true
	for i: int in 12:
		# Alternate writers, each with its own library instance and identical clock.
		var writer := FixedClockLibrary.new() if i % 2 == 1 else tied
		writer.assets = tied.assets
		ordered = writer.record(shared_path,tied.assets[0],"refine",{},str(i),app.snapshot()) == OK and ordered
	var replayed := Studio.Library.new().history(shared_path,tied.assets[0].asset)
	ordered = ordered and replayed.size()==12
	for i: int in replayed.size():
		ordered = ordered and replayed[i].feedback==str(i)
	checks["same_millisecond_two_writers"] = ordered
	var escaped := app.asset.duplicate(true)
	escaped.candidates[0].resource = "res://dev/../src/app/main.tscn"
	var changed := app.asset.duplicate(true)
	changed.candidates[0].inputs[changed.candidates[0].resource] = "0".repeat(64)
	checks["changed_candidate_bytes_rejected"] = not app.library._valid(changed,{})
	checks["invalid_path_rejected"] = not app.library._valid(escaped,{})
	checks["feedback_cannot_promote"] = app.library.record(app.journal,app.asset,"approve",{}, "",app.snapshot()) != OK
	app.groups.select(1)
	app.filter_assets()
	checks["separate_production_view"] = app.asset.stage=="landed" and not app.decisions.visible and app.slots[0].subject is RunClockDisplay and not app.slots[1].visible
	var clock_slot := app.slots[0]
	clock_slot.seek(65)
	app.transport("back")
	var back_ok := (clock_slot.subject as RunClockDisplay)._tick == 90540+64
	app.transport("replay")
	var replay_ok := (clock_slot.subject as RunClockDisplay)._tick == 90540
	clock_slot.seek(119)
	clock_slot.advance()
	checks["clock_back_replay_wrap"] = back_ok and replay_ok and (clock_slot.subject as RunClockDisplay)._tick==90540
	await still("production-clock")
	app.groups.select(0)
	app.filter_assets()
	if app.slots[0].is_design():
		show_animated_reference()
	app.open_court()
	await physics_frame
	await process_frame
	checks["live_court"] = app.pilot.view != null and not app.pilot.adapter_failed
	app.pilot.set_process(false)
	app.pilot.set_physics_process(false)
	app.pilot.set_night(false,true)
	app.pilot._present(0)
	await still("combat-court")
	app.pilot.combat.diagnostics=true
	app.pilot._present(0)
	await still("combat-diagnostics")
	app.close_court()
	app.show_history()
	checks["return_and_history"] = app.stack.visible and app.history_text.text.contains("Qualification fixture refine")
	var passed := not checks.values().has(false)
	save("verify",{"passed":passed,"checks":checks,"configuration":app.snapshot()})
	quit(0 if passed else 1)


func show_animated_reference() -> void:
	for i: int in app.visible_assets.size():
		if app.visible_assets[i].asset=="H02":
			app.assets.select(i)
			app.show_asset(i)
			return

func restore(state: Dictionary) -> bool:
	if state.get("mode") != "comparison" or not state.get("slots") is Array:
		return false
	var found := false
	for i: int in app.visible_assets.size():
		if app.visible_assets[i].asset == state.get("asset"):
			app.assets.select(i)
			app.show_asset(i)
			found = true
			break
	if not found or state.slots.size() != mini(app.asset.candidates.size(),3):
		return false
	for i: int in state.slots.size():
		var saved: Dictionary = state.slots[i]
		var slot := app.slots[i]
		var index := -1
		for j: int in slot.candidates.size():
			var item: Dictionary = slot.candidates[j]
			if item.id == saved.get("id") and item.revision == saved.get("revision") and item.resource == saved.get("resource") and item.inputs == saved.get("inputs"):
				index = j
		if index < 0 or int(saved.get("direction",-1)) not in range(8) or int(saved.get("motion",-1)) not in range(Studio.MOTION.size()) or int(saved.get("aim_direction",-1)) not in range(-1,8) or int(saved.get("weapon",-1)) not in range(3) or int(saved.get("lighting",-1)) not in range(3) or int(saved.get("pixels",0)) not in Studio.PIXELS or float(saved.get("speed",0)) not in Studio.RATES or int(saved.get("tick",-1)) not in range(Studio.Slot.TICKS):
			return false
		slot.picker.select(index)
		slot.motion = int(saved.motion)
		slot.mount()
		slot.heading = int(saved.direction)
		slot.aim_heading = int(saved.get("aim_direction",-1))
		slot.on_court = bool(saved.get("on_court",false))
		slot.weapon = int(saved.weapon)
		slot.lighting = int(saved.lighting)
		slot.pixels = int(saved.pixels)
		slot.rate = float(saved.speed)
		slot.playing = bool(saved.playing)
		slot.frame_camera()
		slot.seek(int(saved.tick))
	var selection := int(state.get("target",0))
	if selection < 0 or selection > state.slots.size():
		return false
	app.target.select(selection)
	# Keep individual phases even when replaying a still captured in independent mode.
	app.switch_target(selection if selection>0 else 1)
	return true


func still(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	if name == "comparison" and app.asset.candidates[0].adapter == "figure":
		for slot: Studio.Slot in app.slots:
			if not slot.visible:
				continue
			var image := slot.view.get_texture().get_image()
			var background := image.get_pixel(4,4)
			var contrasting := 0
			for y: int in range(0,image.get_height(),4):
				for x: int in range(0,image.get_width(),4):
					if image.get_pixel(x,y) != background:
						contrasting += 1
			checks["drawn_"+slot.art.id] = contrasting > 30
	var result := root.get_texture().get_image().save_png(destination.path_join(name+".png"))
	checks["render_"+name] = result == OK
	var configuration := app.snapshot()
	if is_instance_valid(app.pilot):
		var p := app.pilot
		configuration = {"mode":"combat","foundation":configuration.foundation,"engine":configuration.engine,
			"viewport":configuration.viewport,"candidate":p.candidate_identity,"hero":p.hero,"weapon":p.weapon,"runes":p.runes,
			"watchers":p.group_size,"seed":p.trial.SEED,"tick":p.view.tick,"night":p.night,
			"reduced":p.reduced,"framing":p.VIEW_SIZES[p.lens],"diagnostic":p.combat.diagnostics}
	save(name+"-state",configuration)


func save(name: String, data: Dictionary) -> void:
	var out := FileAccess.open(destination.path_join(name+".json"),FileAccess.WRITE)
	if out == null or not out.store_string(JSON.stringify(data,"\t")+"\n"):
		push_error("Failed to record " + name)
