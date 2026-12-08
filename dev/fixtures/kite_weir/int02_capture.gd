extends "capture.gd"
## Drives normal pointer commands and reads closed combat during the evaluation.

const IllustratedInk := preload("illustrated/ink.gd")
const ARENAS: Array[Vector2] = [Vector2(1.0, 0.2), Vector2(2.60, 1.75),
	Vector2(0.92, -4.65), Vector2(-3.44, -3.20), Vector2(-3.36, 1.92)]
const KIT: Array[Array] = [
	[&"H01", &"W01", [&"R01", &"R02"], 3, false],
	[&"H02", &"W02", [&"R03", &""], 6, false],
	[&"H03", &"W03", [&"R02", &"R03"], 6, true],
	[&"H01", &"W03", [&"R01", &""], 6, true],
	[&"H03", &"W02", [&"R02", &""], 6, false],
	[&"H02", &"W01", [&"R01", &"R03"], 6, true],
	[&"H01", &"W01", [&"R01", &""], 1, false]]

var _measure_tick := 0
var _last_observed := -1
var _live_tick := 0
var _drive_pass := 0
var _score := {}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		quit(2)
		return
	var mode := args[0]
	destination = args[1]
	match mode:
		"benchmark-verify":
			await _assembly_matrix()
			for index: int in KIT.size():
				await _chapter(index, false, false)
			_checks_feedback()
			await _defeat(false)
			await _preset_parity()
			await _diagnostic_contract()
			await _impact_visibility()
		"benchmark-stills":
			for index: int in 3:
				await _chapter(index, true, false)
			await _lineup()
			await _defeat(true)
		"benchmark-movie":
			for index: int in [6, 0, 1, 2, 5]:
				await _chapter(index, false, true)
			await _defeat(false, true)
		"benchmark-timing":
			for reduced: bool in [false, true]:
				await _benchmark_time(reduced)
		_:
			quit(2)
			return
	receipts["fixture"] = {
		"seed": Trial.SEED, "spawn_m": str(Trial.SPAWN), "watcher_spawns_m": Trial.ENEMIES.map(func(p: Vector2) -> String: return str(p)),
		"right_click_waypoints_m": ARENAS.map(func(p: Vector2) -> String: return str(p)),
		"geometry_m": str(Trial.BOUNDS), "physics_hz": Engine.physics_ticks_per_second,
		"input_schedule": "Right click waypoint 0 at start; sample nearest every 19 ticks; accepted ability attempts every 11 ticks.",
	}
	receipts["checks"] = checks
	receipts["passed"] = not checks.is_empty() and not checks.values().has(false)
	var file := FileAccess.open(destination.path_join(mode + ".json"), FileAccess.WRITE)
	if file == null:
		quit(2)
		return
	file.store_string(JSON.stringify(receipts, "\t") + "\n")
	file.close()
	print("STYLE-01B ", JSON.stringify(receipts))
	quit(0 if receipts.passed else 1)


func _assembly_matrix() -> void:
	var success := 0
	var failed: Array[String] = []
	for hero: StringName in Pilot.HEROES:
		for weapon: StringName in Pilot.WEAPONS:
			for index: int in Pilot.RUNES.size():
				var rune_ids: Array[StringName] = []
				rune_ids.assign(Pilot.RUNES[index])
				var trial := Trial.new()
				if trial.open(1, hero, weapon, rune_ids) and trial.step([]) and trial.authority.view_for(Trial.SEAT) != null:
					success += 1
				else:
					failed.append("%s/%s/runes-%d" % [hero, weapon, index])
				await process_frame
	checks["all_63_loadouts_assemble_and_step"] = failed.is_empty() and success == 63
	receipts["loadouts"] = {"passed": success, "failed": failed}


func _outfit(index: int, reduced: bool = false) -> void:
	if is_instance_valid(pilot):
		pilot.free()
	var kit := KIT[index]
	pilot = SCENE.instantiate() as Pilot
	pilot.hero = kit[0]
	pilot.weapon = kit[1]
	pilot.runes.assign(kit[2])
	pilot.group_size = kit[3]
	pilot.set_night(kit[4], true)
	root.add_child(pilot)
	pilot.set_graphics(reduced)
	await process_frame


func _chapter(index: int, stills: bool, movie: bool) -> void:
	await _outfit(index)
	var tag := "%s_%s_%d" % [pilot.hero, pilot.weapon, index]
	if pilot.adapter_failed or pilot.view == null:
		checks[tag + "_live"] = false
		return
	_start_score()
	_click(ARENAS[0])
	var previous := -1
	var captured := false
	var maximum := 420 if movie else 530
	while pilot.view.tick < maximum and not pilot.view.defeated and not pilot.adapter_failed:
		await physics_frame
		var tick := pilot.view.tick
		if tick == previous:
			continue
		previous = tick
		_observe_live()
		_move_and_cast(tick, index)
		if stills and not captured and tick > 45 and not pilot.view.threats.is_empty() and not pilot.view.cues.is_empty():
			await _comparison(tag, tick)
			captured = true
	if stills and not captured:
		await _comparison(tag, pilot.view.tick)
	if movie and pilot.view.defeated:
		for frame: int in 45:
			await process_frame
	var families := _families()
	_score["families"] = families
	_score["hp_final"] = Pilot.display_amount(pilot.view.player.hp)
	_score["travel_m"] = pilot.travel
	_score["ticks"] = pilot.view.tick
	_score["cleared"] = pilot.view.cleared
	_score["defeated"] = pilot.view.defeated
	receipts[tag] = _score.duplicate(true)
	checks[tag + "_live"] = (not pilot.adapter_failed and pilot.travel > 0.45
		and _score.cues.has(pilot.weapon) and families.has(pilot.weapon)
		and (_score.max_warnings > 0 or (pilot.group_size == 1 and pilot.view.cleared)))


func _comparison(tag: String, tick: int) -> void:
	var dark := pilot.after_dark
	pilot.set_process(false)
	pilot.set_physics_process(false)
	for night: bool in [false, true]:
		pilot.set_night(night, true)
		pilot._present(0.0)
		await _still(tag + ("-night" if night else "-day"))
	if pilot.hero == &"H03":
		pilot.set_graphics(true)
		pilot._present(0.0)
		await _still(tag + "-night-reduced")
		pilot.set_graphics(false)
	pilot.set_night(dark, true)
	pilot._present(0.0)
	pilot.set_process(true)
	pilot.set_physics_process(true)
	receipts[tag + "_matched_tick"] = tick
	checks[tag + "_comparison_same_tick"] = pilot.view.tick == tick


func _start_score() -> void:
	_score = {"cues": {}, "contact_marks": {}, "max_warnings": 0, "max_resonance": 0,
		"vault_samples": 0, "harvest_peak": 0, "siphon_peak": 0}
	_last_observed = -1


func _observe_live() -> void:
	var view := pilot.view
	if view.tick == _last_observed:
		return
	_last_observed = view.tick
	_score.max_warnings = maxi(_score.max_warnings, view.threats.size())
	_score.max_resonance = maxi(_score.max_resonance, view.resonance)
	_score.harvest_peak = maxf(_score.harvest_peak, Pilot.display_amount(view.harvest))
	_score.siphon_peak = maxf(_score.siphon_peak, Pilot.display_amount(view.siphon))
	_score.vault_samples += int(view.vault_progress >= 0.0)
	for cue: StarterCombat.Cue in view.cues:
		_score.cues[String(cue.id)] = _score.cues.get(String(cue.id), 0) + 1
	for mark: StarterEncounter.ContactInk in view.contact_ink:
		_score.contact_marks[String(mark.family)] = _score.contact_marks.get(String(mark.family), 0) + 1


func _move_and_cast(tick: int, index: int) -> void:
	var closest := _closest_enemy()
	if tick >= 22 and tick % 19 == 0:
		if closest.is_finite() and pilot.player().distance_to(closest) > (1.05 if pilot.weapon == &"W01" else 2.0):
			_click(closest)
		elif pilot.view.cleared:
			_click(ARENAS[(1 + floori(tick / 78.0)) % ARENAS.size()])
	if pilot.view.manual_ready and tick % 11 == 0:
		if pilot.hero == &"H02" and (tick > 30 and not pilot.view.threats.is_empty()):
			_aim(ARENAS[(index + 1 + floori(tick / 110.0)) % ARENAS.size()])
		elif closest.is_finite() and pilot.player().distance_to(closest) < (1.55 if pilot.hero == &"H01" else 3.2):
			_aim(closest)


func _aim(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = pilot.window_point(point)
	event.global_position = event.position
	event.pressed = true
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)
	var released := event.duplicate() as InputEventMouseButton
	released.pressed = false
	released.button_mask = 0
	root.push_input(released, true)


func _families() -> Dictionary:
	var families := {}
	for event: Dictionary in pilot.accepted_hits:
		var family := String(event.family)
		families[family] = families.get(family, 0) + 1
	return families


func _checks_feedback() -> void:
	var cues := {}
	var contacts := {}
	var max_warnings := 0
	var vault := 0
	var harvest := 0.0
	var siphon := 0.0
	var resonance := 0
	for tag: String in receipts:
		var result: Dictionary = receipts[tag]
		if not result.has("cues"):
			continue
		cues.merge(result.cues)
		contacts.merge(result.contact_marks)
		max_warnings = maxi(max_warnings, result.max_warnings)
		vault = maxi(vault, result.vault_samples)
		harvest = maxf(harvest, result.harvest_peak)
		siphon = maxf(siphon, result.siphon_peak)
		resonance = maxi(resonance, result.max_resonance)
	checks["overlapping_warnings"] = max_warnings > 1
	checks["accepted_vault_travel"] = vault > 0
	checks["persistent_harvest_barrier"] = harvest > 0
	checks["temporary_siphon_barrier"] = siphon > 0.0
	checks["weapon_followup_earned_resonance"] = resonance > 0
	checks["close_call_from_accepted_narrow_miss"] = cues.has(String(StarterCombatRules.CLOSE_CALL))
	checks["real_siphon_and_burst_cues"] = cues.has(String(StarterCombatRules.SIPHON)) and cues.has(String(StarterCombatRules.HARMONIC_BURST))
	checks["real_lightning_endpoints"] = cues.has("R02.lightning")
	checks["real_force_motion"] = contacts.has("ink.displacement")
	checks["real_periodic_bleed"] = contacts.has("R01.bleed")


func _lineup() -> void:
	var body_pixels := {}
	for hero: int in 3:
		await _outfit(hero)
		pilot.show_controls(false)
		pilot.combat.hide()
		pilot.heading = Vector2(1.0, 0.0)
		for dark: bool in [false, true]:
			pilot.set_night(dark, true)
			for lens: int in 3:
				pilot.lens = lens
				pilot.lock_review_frame(pilot.player())
				var nominal: int = [60, 75, 90][lens]
				var label := "roster-%d-%s-%d" % [hero + 1, "night" if dark else "day", nominal]
				var measured := pilot._figure.projected_body_height(pilot.camera)
				body_pixels[label] = snappedf(measured, 0.1)
				checks[label + "_scale"] = absf(measured - nominal) < 9.0
				await _still(label)
	receipts["projected_body_px"] = body_pixels


func _defeat(still: bool, movie: bool = false) -> void:
	await _outfit(5)
	while pilot.view.tick < 1100 and not pilot.view.defeated and not pilot.adapter_failed:
		await physics_frame
	checks["closed_actor_defeat"] = pilot.view.defeated and pilot.view.player.hp.sign_value == 0
	receipts["defeat"] = {"ticks": pilot.view.tick, "damage_families": _families(), "dead": pilot.view.defeated}
	if not pilot.view.defeated:
		return
	if movie:
		for frame: int in 38:
			await process_frame
	elif still:
		for frame: int in 10:
			await process_frame
		await _still("player-defeat")


func _preset_parity() -> void:
	var fingerprints: Array[String] = []
	var seen_damage := 0
	for reduced: bool in [false, true]:
		await _outfit(2, reduced)
		pilot.set_physics_process(false)
		pilot.set_process(false)
		pilot.restart(6)
		var trace: Array[Array] = []
		if pilot.adapter_failed:
			break
		for tick: int in range(1, 241):
			var commands: Array[PlayerCommand] = []
			if tick in [1, 103, 188]:
				var destination_point := pilot.trial.to_game(ARENAS[[1, 103, 188].find(tick)])
				commands.append(PlayerCommand.new(PlayerCommand.MOVE_TO, destination_point.x, destination_point.y))
			if tick == 95:
				var aim := pilot.trial.to_game(ARENAS[0])
				commands.append(PlayerCommand.new(PlayerCommand.MANUAL, aim.x, aim.y))
			if not pilot.trial.step(commands):
				break
			var view := pilot.trial.authority.view_for(Trial.SEAT)
			var warnings: Array[Array] = []
			for threat: WorldEnemy.Threat in view.threats:
				warnings.append([threat.center.x, threat.center.y, threat.impact_tick])
			var events: Array = pilot.trial.authority.closed_result()["outcomes"]
			for event: Dictionary in events:
				seen_damage += int(event.get("damage", false))
			trace.append([view.tick, view.player.at.x, view.player.at.y,
				Pilot.display_amount(view.player.hp), view.resonance, warnings, events])
		if trace.size() == 240:
			fingerprints.append(JSON.stringify(trace).sha256_text())
	checks["graphics_presets_identical_closed_trace"] = (fingerprints.size() == 2
		and fingerprints[0] == fingerprints[1] and seen_damage > 0)
	receipts["preset_parity"] = {"trace_sha256_full_reduced": fingerprints, "damage_outcomes": seen_damage}


func _diagnostic_contract() -> void:
	await _outfit(2)
	pilot.set_process(false)
	pilot.set_physics_process(false)
	var close_tick := pilot.view.tick
	pilot._present(0.0)
	var live_default := not pilot.combat.diagnostics and pilot.combat._ink_node.mesh == pilot.combat._wash
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F4
	event.pressed = true
	root.push_input(event, true)
	pilot._present(0.0)
	var optional := pilot.combat.diagnostics and pilot.combat._ink_node.mesh == pilot.combat._lines
	var released := event.duplicate() as InputEventKey
	released.pressed = false
	root.push_input(released, true)
	root.push_input(event, true)
	pilot._present(0.0)
	checks["diagnostics_toggle_presentation_only"] = live_default and optional and not pilot.combat.diagnostics and pilot.view.tick == close_tick


func _impact_visibility() -> void:
	checks["visible_closed_impact_without_previous_actor_sample"] = false
	checks["occluded_lethal_impact_has_no_corpse_or_replayed_windup"] = false
	checks["visible_mid_windup_defeat_cancels_watch_animation"] = false
	for chapter: int in [0, 1, 2]:
		await _outfit(chapter)
		_click(ARENAS[0])
		var previous: StarterEncounter.View = pilot.view
		while pilot.view.tick < 400 and not pilot.view.defeated and not pilot.view.cleared:
			await physics_frame
			var closed := pilot.view
			if closed.tick == previous.tick:
				continue
			for event: StarterEncounter.ImpactInk in closed.impact_ink:
				if not event.eliminated or event.target == Trial.SEAT:
					continue
				for witness: StarterEncounter.Fighter in previous.others:
					if witness.id == event.target and witness.attack_preparing:
						_impact_visibility_at(previous, closed, event)
						return
			_move_and_cast(closed.tick, chapter)
			previous = closed


func _impact_visibility_at(previous: StarterEncounter.View, closed: StarterEncounter.View,
		event: StarterEncounter.ImpactInk) -> void:
	var id := event.target
	var visible_actor: IllustratedInk.Watcher = pilot.combat._watchers.get(id)
	checks["visible_mid_windup_defeat_cancels_watch_animation"] = (visible_actor != null
		and visible_actor.slain and visible_actor.grave != null and not visible_actor.preparing
		and not visible_actor.moving and visible_actor.art.release_tick < 0)

	var origin := pilot.trial.to_site(closed.player.at)
	var target := pilot.trial.to_site(event.at)
	var midpoint := origin.lerp(target, 0.5)
	var side := (target - origin).normalized().orthogonal() * 1.8
	var wall := RealmOutline.Edge.new()
	wall.first = pilot.trial.to_game(midpoint - side)
	wall.last = pilot.trial.to_game(midpoint + side)
	var geometry := pilot.trial.floor.geometry()
	var test_id := &"style01b_visibility_probe"
	if not geometry.add_segment(test_id, 0, wall, WorldExploration.SEALED_BLOCKER, false):
		return
	var occluded := pilot.trial.authority.view_for(Trial.SEAT)
	var test_view := IllustratedInk.new()
	test_view.site = pilot.site
	test_view.trial = pilot.trial
	pilot.combat.get_parent().add_child(test_view)
	test_view.setup(pilot.group_size)
	test_view.observe(previous)
	var previous_preparing := test_view._watchers[id].preparing as bool
	test_view.observe(occluded)
	var hidden_watcher: IllustratedInk.Watcher = test_view._watchers[id]
	var hidden := previous_preparing and not hidden_watcher.slain and hidden_watcher.grave == null
	hidden = hidden and not hidden_watcher.present and not hidden_watcher.preparing and hidden_watcher.art.release_tick < 0
	for mark: StarterEncounter.ImpactInk in occluded.impact_ink:
		hidden = hidden and mark.target != id
	var restored := geometry.remove_mutable(test_id, 0)
	checks["occluded_lethal_impact_has_no_corpse_or_replayed_windup"] = hidden and restored

	test_view.setup(pilot.group_size)
	test_view.observe(pilot.trial.authority.view_for(Trial.SEAT))
	var fresh_watcher: IllustratedInk.Watcher = test_view._watchers[id]
	checks["visible_closed_impact_without_previous_actor_sample"] = (restored and fresh_watcher.slain
		and fresh_watcher.grave != null and test_view._impacts.size() > 0)
	test_view.queue_free()
	receipts["visibility_counterexample"] = {"tick": closed.tick, "victim": id,
		"family": event.family, "settled_position_m": str(target), "occluded_and_open_tick": occluded.tick}


func _benchmark_time(reduced: bool) -> void:
	await _outfit(2, reduced)
	var label := "night_reduced" if reduced else "night_full"
	if pilot.adapter_failed or pilot.view == null:
		checks[label + "_integrated"] = false
		return
	await _wait_ticks(45)
	_start_score()
	_measure_tick = pilot.view.tick
	_live_tick = 0
	_drive_pass = 0
	physics_frame.connect(_bench_drive)
	var frames := PackedFloat64Array()
	var started := Time.get_ticks_usec()
	var last := started
	var visible_calls := 0
	var video_memory := 0
	var texture_memory := 0
	var hits := 0
	var event_serial := 0
	while _live_tick < 1200 and not pilot.adapter_failed and Time.get_ticks_usec() - started < 40000000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frames.append(float(now - last) / 1000.0)
		last = now
		_observe_live()
		if pilot.accepted_hits.size() >= event_serial:
			hits += pilot.accepted_hits.size() - event_serial
		else:
			hits += pilot.accepted_hits.size()
		event_serial = pilot.accepted_hits.size()
		visible_calls = maxi(visible_calls, pilot.stage.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		texture_memory = maxi(texture_memory, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED))
		video_memory = maxi(video_memory, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))
	physics_frame.disconnect(_bench_drive)
	frames.sort()
	var count := frames.size()
	checks[label + "_integrated"] = count > 0 and _live_tick >= 1200 and hits > 0 and _score.max_warnings > 1
	if count == 0:
		return
	receipts[label] = {"hardware": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(),
		"engine": Engine.get_version_info()["string"], "window": str(root.size), "viewport": str(pilot.stage.size),
		"duration_s": float(last - started) / 1000000.0, "frames": count, "closed_ticks": _live_tick,
		"frame_ms_p50": frames[ceili(count * 0.50) - 1], "frame_ms_p95": frames[ceili(count * 0.95) - 1],
		"peak_draw_calls": visible_calls, "peak_texture_bytes": texture_memory, "peak_video_bytes": video_memory,
		"restarts": _drive_pass, "damage_events": hits, "concurrent_threats": _score.max_warnings}


func _bench_drive() -> void:
	var tick := pilot.view.tick
	if pilot.view.defeated or pilot.view.cleared:
		pilot.restart(6)
		_measure_tick = -1
		_last_observed = -1
		_drive_pass += 1
		tick = pilot.view.tick
	if tick == _measure_tick:
		return
	_measure_tick = tick
	_live_tick += 1
	if tick % 105 == 2:
		_click(ARENAS[floori(tick / 105.0) % ARENAS.size()])
	var closest := _closest_enemy()
	if closest.is_finite() and pilot.view.manual_ready and tick % 11 == 0 and pilot.player().distance_to(closest) < 3.18:
		_aim(closest)
