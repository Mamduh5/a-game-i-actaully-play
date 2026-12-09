extends SceneTree
## Captures the same Art Studio controls, subjects and timelines available to the owner.
const Studio := preload("studio.gd")
var app: Studio
var dest: String
var frames_path: String
var rows: Array = []
var checks := {}
var movie_frame := 0
const CELL := Vector2i(284,280)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	dest = args[1]
	frames_path = OS.get_environment("AGIP_JOB_SCRATCH").path_join("motion-frames")
	if DirAccess.make_dir_recursive_absolute(frames_path)!=OK:
		quit(2)
		return
	app = preload("studio.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.set_process(false)
	var idx := app.visible_assets.find_custom(func(item: Dictionary) -> bool: return item.asset==args[0])
	if idx<0:
		push_error("Study missing")
		quit(2)
		return
	app.assets.select(idx)
	app.show_asset(idx)
	app.set_value("motion",0)
	app.set_value("pixels",175)
	for slot: Studio.Slot in app.slots:
		slot.playing = false
	checks["binding"] = app.slots.all(func(s: Studio.Slot) -> bool: return s.art.get("court_candidate",false) and s.subject!=null)
	if not checks.binding:
		quit(2)
		return
	var map := Image.create_empty(CELL.x*3,CELL.y*8,false,Image.FORMAT_RGB8)
	var schemas := {}
	for heading: int in 8:
		app.set_value("heading",heading)
		seek_all(0)
		var tile := await comparison()
		map.blit_rect(tile,Rect2i(Vector2i.ZERO,tile.get_size()),Vector2i(0,heading*CELL.y))
		for s: Studio.Slot in app.slots:
			schemas[str(s.art.id)+"-"+str(heading)] = [s.subject.source_sheet,s.subject.frame_index]
	checks["eight_native_views"] = schemas.size()==24
	map.save_png(dest.path_join("eight-views.png"))
	rows.append({"facings":schemas,"mode":"idle","size":175,"names":app.snapshot().slots})
	await stride_witness()
	await bow_witness()
	var schedule := [[1,1,-1,0,60],[7,0,-1,0,60],[8,1,6,1,60],[9,1,1,2,60],[10,2,6,0,60],[3,1,1,0,60],[4,1,1,0,35],[11,1,1,0,45],[12,0,-1,0,60]]
	for chapter: Array in schedule:
		app.set_value("motion",int(chapter[0]))
		app.set_value("heading",int(chapter[1]))
		app.set_value("aim_heading",int(chapter[2]))
		app.set_value("weapon",int(chapter[3]))
		app.set_value("on_court",int(chapter[0]) in [7,8,10,3,12])
		app.set_value("lighting",2 if int(chapter[0])==10 else 1)
		var first := movie_frame
		var witness: Array = []
		var distinct := {}
		for f: int in int(chapter[4]):
			if f==0:
				seek_all(0)
			else:
				for s: Studio.Slot in app.slots:
					s.advance()
					s.advance()
			var tile := await comparison()
			tile.save_png(frames_path.path_join("%05d.png"%movie_frame))
			movie_frame += 1
			var states: Array = []
			for s: Studio.Slot in app.slots:
				states.append([s.tick,s.subject.source_sheet,s.subject.frame_index,s.subject.travel_facing,
					s.subject.delivery_facing,s.travel_at.x,s.travel_at.y,s.subject.planted_error,s.subject.support_contact])
				distinct[str(s.art.id)+"-"+str(s.subject.frame_index)] = true
			witness.append(states)
			if f in [10,17,39]:
				tile.save_png(dest.path_join("motion-%d-frame-%d.png"%[chapter[0],f]))
		if chapter[0]==1:
			checks["twelve_samples_per_cut"] = distinct.size()==36
		if chapter[0]==10:
			checks["independent_travel_and_delivery"] = witness[18][0][3]==2 and witness[18][0][4]==6 and witness[18][0][5]>witness[15][0][5]
		rows.append({"motion":chapter[0],"travel":chapter[1],"aim":chapter[2],"weapon":chapter[3],
			"first_movie_frame":first,"last_movie_frame":movie_frame-1,"frame_samples":witness})
	for i: int in 3:
		app.target.select(i+1)
		app.switch_target(i+1)
		app.open_court()
		await process_frame
		var p := app.pilot
		var ok: bool = is_instance_valid(p) and not p.adapter_failed and p._figure.get_script().resource_path==app.slots[i].art.resource
		checks["live_court_"+str(i)] = ok
		if ok:
			p.set_night(true,true)
			p.restart(6)
			p.set_process(false)
			p.set_physics_process(false)
			await encounter(p,i)
			await RenderingServer.frame_post_draw
			p.stage.get_texture().get_image().save_png(dest.path_join("court-%d.png"%i))
			rows.append({"court":i,"binding":p.candidate_identity,"hero":p.hero,"weapon":p.weapon,"tick":p.view.tick})
		app.close_court()
		await process_frame
	var data := {"passed":not checks.values().has(false),"checks":checks,"hero":args[0],"frames":movie_frame,"fps":30,"rows":rows}
	var output := FileAccess.open(dest.path_join("direction-review.json"),FileAccess.WRITE)
	output.store_string(JSON.stringify(data,"\t"))
	output.close()
	quit(0 if data.passed else 1)

func encounter(p: Studio.Pilot, index: int) -> void:
	var seen_hit := false
	var seen_ability := false
	var last_contact := -1000
	for t: int in 440:
		var nearest := Vector2.INF
		var distance := INF
		for actor: StarterEncounter.Fighter in p.view.others:
			var at := p.trial.to_site(actor.at)
			if actor.enemy and p.player().distance_to(at)<distance:
				nearest = at
				distance = p.player().distance_to(at)
		if nearest.is_finite():
			if t%17==0 and distance>1.0:
				mouse_at(p,nearest,MOUSE_BUTTON_RIGHT)
			if t%11==0 and p.view.manual_ready and distance<2.8:
				mouse_at(p,nearest,MOUSE_BUTTON_LEFT)
		var count := p.accepted_hits.size()
		p._physics_process(1.0/60.0)
		p._process(1.0/60.0)
		var ability := p.view.vault_progress>=0 or absi(p._figure.ability_tick-p.view.tick)<=2
		if ability and not seen_ability:
			seen_ability = true
			await court_frame(p,index,"ability")
		if not seen_hit and p.accepted_hits.size()>count:
			seen_hit = true
			last_contact = t
			await court_frame(p,index,"contact")
		if t==last_contact+12:
			await court_frame(p,index,"recovery")
		if (seen_ability and seen_hit and t>last_contact+12) or p.view.defeated or p.view.cleared:
			break
	checks["closed_contact_and_ability_%d"%index] = seen_hit and seen_ability
	rows.append({"slot":index,"ability_observed":seen_ability,"damage_observed":seen_hit,
		"tick":p.view.tick,"closed_damage_count":p.accepted_hits.size()})

func mouse_at(p: Studio.Pilot, at: Vector2, button_index: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	event.position = p.window_point(at)
	event.global_position = event.position
	event.pressed = true
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if button_index==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	root.push_input(event,true)
	event = event.duplicate() as InputEventMouseButton
	event.pressed = false
	event.button_mask = 0
	root.push_input(event,true)

func court_frame(p: Studio.Pilot, index: int, state: String) -> void:
	for night: bool in [false,true]:
		p.set_night(night,true)
		p._present(0.0)
		await process_frame
		await RenderingServer.frame_post_draw
		var name_at := "court-%d-%s-%s" % [index,state,"night" if night else "day"]
		p.stage.get_texture().get_image().save_png(dest.path_join(name_at+".png"))
		rows.append({"file":name_at+".png","tick":p.view.tick,"hero":p.hero,"weapon":p.weapon,
			"resource":p._figure.get_script().resource_path,"contacts":p.accepted_hits.size(),"watchers":p.group_size})


func bow_witness() -> void:
	app.set_value("motion",2)
	app.set_value("weapon",1)
	app.set_value("aim_heading",-1)
	for heading: int in 8:
		app.set_value("heading",heading)
		var board := Image.create_empty(CELL.x*3,CELL.y*4,false,Image.FORMAT_RGB8)
		var phases: Array = []
		for mark: int in [22,31,36,49]:
			seek_all(mark)
			var frame := await comparison()
			board.blit_rect(frame,Rect2i(Vector2i.ZERO,frame.get_size()),Vector2i(0,phases.size()*CELL.y))
			var refs := []
			for slot: Studio.Slot in app.slots:
				refs.append([slot.subject.source_sheet,slot.subject.frame_index])
			phases.append({"tick":mark,"sources":refs})
		var file := "bow-sector-%d.png"%heading
		board.save_png(dest.path_join(file))
		rows.append({"file":file,"heading":heading,"phases":phases})

func stride_witness() -> void:
	app.set_value("pixels",75)
	app.set_value("motion",1)
	for heading: int in 8:
		app.set_value("heading",heading)
		var board := Image.create_empty(120*12,3*110,false,Image.FORMAT_RGB8)
		var drawn: Array[Dictionary] = [{},{},{}]
		for phase: int in 12:
			for i: int in 3:
				var slot := app.slots[i]
				var seconds := float(slot.subject.cycle_seconds)
				slot.seek(ceili((phase+0.2)*seconds*60.0/12.0))
				drawn[i][slot.subject.frame_index] = true
			await process_frame
			await RenderingServer.frame_post_draw
			for i: int in 3:
				var frame := app.slots[i].view.get_texture().get_image()
				frame.convert(Image.FORMAT_RGB8)
				var rect := Rect2i((frame.get_size()-Vector2i(120,110))/2,Vector2i(120,110))
				board.blit_rect(frame,rect,Vector2i(phase*120,i*110))
		var file := "walk-sector-%d.png"%heading
		board.save_png(dest.path_join(file))
		checks["walk_12_sector_%d"%heading] = drawn.all(func(s: Dictionary) -> bool: return s.size()==12)
		rows.append({"file":file,"direction":heading,"candidate_rows":app.snapshot().slots,"source_keys":drawn})
	app.set_value("pixels",175)

func seek_all(tick: int) -> void:
	for s: Studio.Slot in app.slots:
		s.seek(tick)

func comparison() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := Image.create_empty(CELL.x*3,CELL.y,false,Image.FORMAT_RGB8)
	for i: int in 3:
		var frame := app.slots[i].view.get_texture().get_image()
		frame.convert(Image.FORMAT_RGB8)
		image.blit_rect(frame,Rect2i((frame.get_size()-CELL)/2,CELL),Vector2i(CELL.x*i,0))
	return image
