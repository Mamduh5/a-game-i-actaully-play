extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Earn XP from the full Wildborn pack and replay a controlled Dreadstalker intercept.

const POUNCE_PROFILE := "c27-pouncers"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 3 and args[0] == "read" and args[1].is_valid_int():
		_read_wallet(args[1].to_int(), StringName(args[2]))
	elif args.size() == 2 and args[0] in ["intercept", "late-turn"] and DirAccess.dir_exists_absolute(args[1]):
		_capture_dir = args[1]
		_exercise_elite.call_deferred(args[0] == "late-turn")
	elif args.size() == 1 and DirAccess.dir_exists_absolute(args[0]):
		_capture_dir = args[0]
		_exercise.call_deferred()
	else:
		_fail("arguments")


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = POUNCE_PROFILE
	var open := shell.get_node("%OpenProfile") as Button
	var start := shell.get_node("%StartSolo") as Button
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._profile == null or not start.is_visible_in_tree():
		_fail("profile")
		return
	_click(start.get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null:
		_fail("opening")
		return
	var authority := run.authority
	var foe := _foe_at(authority, SoloStarterRun.OPENING_ENEMIES[1])
	if not foe.is_finite():
		_fail("starter roster")
		return
	_move(run, foe)
	if not await _until(run, run.opening_encounter_cleared, 270):
		_fail("opening clearance")
		return
	var core := run._floor.module_center(WorldTopology.ANCHORS[0])
	var center := Vector2(core.x, core.y)
	_move(run, center)
	if not await _until(run, func() -> bool: return _player_at(run).distance_to(center) < 6.0, 160):
		_fail("route approach")
		return
	if run._wildborn_direction == Vector2i.ZERO or not run._status.text.contains("Wildborn pack"):
		_fail("route guidance")
		return
	var prior := _total_xp(authority._progression)
	var entrance := center + Vector2(run._wildborn_direction) * 188.0
	_move(run, entrance)
	if not await _until(run, func() -> bool: return _player_at(run).distance_to(entrance) < 8.0, 220):
		_fail("room entrance")
		return
	var seen := false
	var awards := {}
	var evade_until := 0
	var manual_attempts := 0
	for step: int in 660:
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			_fail("pack fight at tick %d, fault %s, awards %s" % [authority.next_tick(), authority.fault(), awards])
			return
		awards = _awards(authority._progression)
		if _earned_from_all_three(awards):
			break
		var at := _visible_target(view, awards)
		var player := Vector2(view.player.at.x, view.player.at.y)
		if at.is_finite() and not seen:
			seen = true
			await _capture("prowler.png")
		if view.manual_ready and at.is_finite() and player.distance_to(at) < 77.0:
			_click(run._stage.to_global(at))
			manual_attempts += 1
		if step % 6 == 0:
			var horizon := _threat_horizon(view, player)
			if horizon > view.tick:
				var escape := _escape(run, view, player, at)
				_move(run, escape)
				evade_until = maxi(evade_until, horizon)
			elif view.tick >= evade_until and at.is_finite():
				_move(run, at)
		await get_tree().physics_frame
	if not seen or not _earned_from_all_three(awards):
		_fail("ordinary defeats from all three Wildborn groups: %s" % str(awards))
		return
	await _capture("pounce-earned.png")
	awards = _awards(authority._progression)
	var pounce_xp := 0
	for amount: int in awards.values():
		pounce_xp += amount
	if _total_xp(authority._progression) != prior + pounce_xp:
		_fail("experience posting")
		return
	var seed := str(run._setup.seed)
	var run_id := run._setup.run_id
	var expected := 6 + awards.size() * 3
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(shell._profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := _captures_ok and clear and shell._solo == null and balance == expected
	print("C27_POUNCE_PLAY ", JSON.stringify({"passed": passed, "seed": seed, "run": run_id, "prior": prior,
		"awards": awards, "pounce_xp": pounce_xp, "balance": balance, "clear": clear, "manual_attempts": manual_attempts}))
	get_tree().quit(0 if passed else 1)


static func _threat_horizon(view: StarterEncounter.View, at: Vector2) -> int:
	var horizon := 0
	for tell: WorldEnemy.Threat in view.threats:
		if tell.impact_tick <= view.tick or tell.impact_tick - view.tick > 20:
			continue
		if _space_from_tell(at, tell) < view.player.radius + 4.0:
			horizon = maxi(horizon, tell.impact_tick + (12 if tell.origin != null else 0))
	return horizon


static func _escape(run: SoloStarterRun, view: StarterEncounter.View, at: Vector2, goal: Vector2) -> Vector2:
	var best := at
	var best_score := -INF
	for step: int in 12:
		var candidate := at + Vector2.from_angle(float(step) * TAU / 12.0) * 34.0
		if _near_visible_wall(run._stage, at, candidate, view.player.radius):
			continue
		var space := 52.0
		for tell: WorldEnemy.Threat in view.threats:
			if tell.impact_tick > view.tick and tell.impact_tick - view.tick <= 25:
				space = minf(space, _space_from_tell(candidate, tell))
		var score := space - (0.08 * candidate.distance_to(goal) if goal.is_finite() else 0.0)
		if score > best_score:
			best = candidate
			best_score = score
	return best


static func _near_visible_wall(stage: StarterEncounterView, from: Vector2, toward: Vector2, radius: float) -> bool:
	for edge: RealmOutline.Edge in stage._edges:
		var first := Vector2(edge.first.x, edge.first.y)
		var last := Vector2(edge.last.x, edge.last.y)
		if Geometry2D.segment_intersects_segment(from, toward, first, last) != null:
			return true
		if toward.distance_to(Geometry2D.get_closest_point_to_segment(toward, first, last)) < radius:
			return true
	return false


static func _space_from_tell(at: Vector2, tell: WorldEnemy.Threat) -> float:
	var end := Vector2(tell.center.x, tell.center.y)
	var nearest := end
	if tell.origin != null:
		var start := Vector2(tell.origin.x, tell.origin.y)
		nearest = Geometry2D.get_closest_point_to_segment(at, start, end)
	return at.distance_to(nearest) - tell.radius


static func _earned_from_all_three(awards: Dictionary) -> bool:
	return (awards.has(WildbornPounces.PROWLER) and awards.has(WildbornQuills.THORNBACK)
		and (awards.has(WildbornBites.FANG_ZERO) or awards.has(WildbornBites.FANG_ONE)))


static func _visible_target(view: StarterEncounter.View, awards: Dictionary) -> Vector2:
	var best := Vector2.INF
	var nearest := INF
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id not in [WildbornPounces.PROWLER, WildbornQuills.THORNBACK, WildbornBites.FANG_ZERO, WildbornBites.FANG_ONE] or awards.has(fighter.id):
			continue
		var distance := (fighter.at.x - view.player.at.x) ** 2 + (fighter.at.y - view.player.at.y) ** 2
		if distance < nearest:
			best = Vector2(fighter.at.x, fighter.at.y)
			nearest = distance
	return best


static func _player_at(run: SoloStarterRun) -> Vector2:
	var view := run.authority.view_for(PLAYER)
	return Vector2(view.player.at.x, view.player.at.y) if view != null else Vector2.INF


static func _awards(progression: PartyProgression) -> Dictionary:
	var result := {}
	for id: StringName in WildbornPounces.PAIR + WildbornBites.PACK + WildbornQuills.PAIR:
		var source := StringName("enemy/" + JSON.stringify([WorldTopology.OVERWORLD, id]).sha256_text())
		var amount: Quantity = progression._awarded.get(source)
		if amount != null:
			result[id] = amount.native_at_scale(0)
	return result


static func _total_xp(progression: PartyProgression) -> int:
	var total: int = progression.carried_xp().native_at_scale(0)
	for level: int in range(1, progression.level()):
		total += PartyProgression.xp_to_next(level).native_at_scale(0)
	return total


func _read_wallet(expected: int, run_id: StringName) -> void:
	var profile := ProfileStore.new()
	if profile.open(POUNCE_PROFILE) != ProfileStore.OpenResult.OPENED:
		_fail("cold profile")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var restored := SoloStarterRun.rebuild_opening(profile, REPLAY_ROSTER.compile(), run_id)
	if restored == null:
		profile.close()
		_fail("cold recipe")
		return
	var recipe: int = bytes_to_var(restored.opening_frontier().image)[0]
	var seed := str(restored._setup.seed)
	var placed := true
	for id: StringName in WildbornPounces.PAIR + WildbornBites.PACK + WildbornQuills.PAIR:
		placed = placed and restored._floor.geometry().circle_center(id, 0) != null
	restored.free()
	var closed := profile.close()
	var passed: bool = clear and closed and balance == expected and placed and recipe == SoloStarterRun.WILDBORN_FULL_VERSION
	print("C27_POUNCE_COLD ", JSON.stringify({"passed": passed, "balance": balance, "clear": clear,
		"recipe": recipe, "seed": seed}))
	get_tree().quit(0 if passed else 1)


func _exercise_elite(turn: bool) -> void:
	var realm := &"silent_garden"
	var layout := WorldTopology.generate_optional(122, realm)
	var floor := WorldExploration.create(layout, [PLAYER])
	var center := layout.center(WorldTopology.ENTRY)
	var geometry := floor.geometry()
	var kernel := CombatKernel.new()
	var world := WorldActivity.new(kernel, 122)
	var actor := CombatantState.new()
	actor.id = PLAYER
	actor.owner = PLAYER
	actor.realm = realm
	actor.life = 1
	actor.max_hp = Quantity.from_count(100)
	actor.hp = QuantityLayerLedger.Pool.new(actor.max_hp, QuantityErrorBounds.new())
	var id := WildbornPounces.DREADSTALKER
	var rules := WildbornPounces.rules(true)
	var enemy_at := RealmSweep.Point.new(center.x - 61.0, center.y)
	if (not world.register_realm(floor) or not kernel.add_actor(actor)
			or not geometry.add_circle(PLAYER, 0, center, 4.0, WorldActivity.ACTORS)
			or not world.track_player(PLAYER) or not world.introduce_enemy(id, realm, rules, enemy_at)):
		_fail("elite opening")
		return
	var stage := StarterEncounterView.new()
	stage.scale = Vector2.ONE * 2.1
	stage.position = get_viewport().get_visible_rect().size * 0.5 - Vector2(center.x, center.y) * stage.scale
	add_child(stage)
	var tile := Vector2i(floori(center.x / WorldTopology.MODULE_SIZE), floori(center.y / WorldTopology.MODULE_SIZE))
	stage.prepare([tile], geometry, [], Vector2(-20000, -20000), Vector2(-20000, -20000))
	var label := Label.new()
	label.position = Vector2(32, 28)
	add_child(label)
	var controls := PlayerControlState.new()
	var chosen := {2: "committed", 20: "windup", 35: "in-flight", 43: "landing", 110: "recovery"}
	var rows: Array[Array] = []
	var line: Array[float] = []
	for tick: int in range(1, 114):
		if tick == 2:
			controls.apply(PlayerCommand.new(PlayerCommand.MOVE_TO, center.x, center.y + 2.0))
		elif tick == 3:
			controls.apply(PlayerCommand.new(PlayerCommand.MOVE_TO, center.x, center.y + (-32.0 if turn else 32.0)))
		if (controls.step(geometry, PLAYER, 0, WorldExploration.BLOCKER, 120.0, GuestMovement.SECONDS_PER_TICK) == null
				or world.advance(tick) == null):
			_fail("elite tick %d" % tick)
			return
		if not chosen.has(tick):
			continue
		var view := StarterEncounter.View.new()
		view.tick = tick
		view.realm = realm
		view.player = _fighter(geometry, kernel, PLAYER, false)
		view.others = [_fighter(geometry, kernel, id, true)]
		view.threats = world.threats(realm)
		var warning := view.threats[0] if view.threats.size() == 1 else null
		if tick == 2:
			if warning == null or warning.origin == null:
				_fail("elite commitment")
				return
			line = [warning.origin.x, warning.origin.y, warning.center.x, warning.center.y]
		elif warning != null and [warning.origin.x, warning.origin.y, warning.center.x, warning.center.y] != line:
			_fail("elite warning moved after commitment")
			return
		var hp: int = view.player.hp.native_at_scale(0)
		rows.append([tick, hp, warning.impact_tick if warning != null else 0,
			view.others[0].at.x, view.others[0].at.y, view.player.at.y])
		label.text = "Dreadstalker  %s  Tick %d  HP %d" % [String(chosen[tick]).replace("-", " "), tick, hp]
		stage.display(view)
		await _capture("dread-%s.png" % chosen[tick])
	print("C27_POUNCE_ELITE ", JSON.stringify({"passed": _captures_ok, "turn": turn, "line": line, "samples": rows}))
	get_tree().quit(0 if _captures_ok else 1)


static func _fighter(geometry: RealmGeometry, kernel: CombatKernel, id: StringName, enemy: bool) -> StarterEncounter.Fighter:
	var vitals := kernel.actor_vitals(id)
	var result := StarterEncounter.Fighter.new()
	result.id = id
	result.at = geometry.circle_center(id, 0)
	result.radius = geometry.circle_radius(id, 0)
	result.hp = vitals.hp
	result.maximum = vitals.maximum
	result.enemy = enemy
	return result


func _fail(stage: String) -> void:
	print("C27_POUNCE_PLAY ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
