extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Earn Thornback experience in the normal app and replay a controlled Quillstorm volley.

const QUILL_PROFILE := "c27-quill-throwers"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 3 and args[0] == "read" and args[1].is_valid_int():
		_read_wallet(args[1].to_int(), StringName(args[2]))
	elif args.size() == 2 and args[0] in ["center", "gap"] and DirAccess.dir_exists_absolute(args[1]):
		_capture_dir = args[1]
		_exercise_elite.call_deferred(args[0] == "gap")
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
	shell.get_node("%ProfileName").text = QUILL_PROFILE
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
	for step: int in 420:
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			_fail("quill fight")
			return
		awards = _awards(authority._progression)
		if awards.has(WildbornQuills.THORNBACK):
			break
		if step % 10 == 0:
			var at := _foe_at(authority, WildbornQuills.THORNBACK)
			if at.is_finite():
				_move(run, at)
				if not seen:
					seen = true
					await _capture("thornback.png")
		await get_tree().physics_frame
	if not seen or not awards.has(WildbornQuills.THORNBACK):
		_fail("ordinary Thornback defeat")
		return
	await _capture("quill-earned.png")
	awards = _awards(authority._progression)
	var quill_xp := 0
	for amount: int in awards.values():
		quill_xp += amount
	if _total_xp(authority._progression) != prior + quill_xp:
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
	print("C27_QUILL_PLAY ", JSON.stringify({"passed": passed, "seed": seed, "run": run_id, "prior": prior,
		"awards": awards, "quill_xp": quill_xp, "balance": balance, "clear": clear}))
	get_tree().quit(0 if passed else 1)


static func _player_at(run: SoloStarterRun) -> Vector2:
	var view := run.authority.view_for(PLAYER)
	return Vector2(view.player.at.x, view.player.at.y) if view != null else Vector2.INF


static func _awards(progression: PartyProgression) -> Dictionary:
	var result := {}
	for id: StringName in WildbornQuills.PAIR:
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
	if profile.open(QUILL_PROFILE) != ProfileStore.OpenResult.OPENED:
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
	for id: StringName in WildbornQuills.PAIR:
		placed = placed and restored._floor.geometry().circle_center(id, 0) != null
	restored.free()
	var closed := profile.close()
	var passed: bool = clear and closed and balance == expected and placed and recipe == SoloStarterRun.WILDBORN_QUILLS_VERSION
	print("C27_QUILL_COLD ", JSON.stringify({"passed": passed, "balance": balance, "clear": clear,
		"recipe": recipe, "seed": seed}))
	get_tree().quit(0 if passed else 1)


func _exercise_elite(gap: bool) -> void:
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
	var id := WildbornQuills.QUILLSTORM
	var rules := WildbornQuills.rules(true)
	var enemy_at := RealmSweep.Point.new(center.x - 95.0, center.y)
	if (not world.register_realm(floor) or not kernel.add_actor(actor)
			or not geometry.add_circle(PLAYER, 0, center, 4.0, WorldActivity.ACTORS)
			or not world.track_player(PLAYER) or not world.introduce_enemy(id, realm, rules, enemy_at)):
		_fail("elite opening")
		return
	var stage := StarterEncounterView.new()
	stage.scale = Vector2.ONE * 1.9
	stage.position = get_viewport().get_visible_rect().size * 0.5 - Vector2(center.x, center.y) * stage.scale
	add_child(stage)
	var tile := Vector2i(floori(center.x / WorldTopology.MODULE_SIZE), floori(center.y / WorldTopology.MODULE_SIZE))
	stage.prepare([tile], geometry, [], Vector2(-20000, -20000), Vector2(-20000, -20000))
	var label := Label.new()
	label.position = Vector2(32, 28)
	add_child(label)
	var controls := PlayerControlState.new()
	var first := 1 + rules.windup_ticks
	var second := first + WildbornQuills.STAGGER
	var ready := second + rules.recovery_ticks
	var chosen := {1: "first-warning", first: "rotated-warning", second - 1: "after-first",
		second + 5: "second-spines", second + 13: "after-second", ready - 1: "recovery"}
	var rows: Array[Array] = []
	for tick: int in range(1, ready):
		if tick == 2 and gap:
			controls.apply(PlayerCommand.new(PlayerCommand.MOVE_TO, center.x,
				center.y + 95.0 * tan(WildbornQuills.SPREAD * 0.5)))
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
		view.cues = world.spine_cues(realm)
		var hp: int = view.player.hp.native_at_scale(0)
		var aims: Array[Array] = []
		for tell: WorldEnemy.Threat in view.threats:
			aims.append([tell.start_tick, tell.impact_tick, tell.center.x, tell.center.y])
		rows.append([tick, hp, view.cues.size(), aims])
		label.text = "Quillstorm  %s  Tick %d  HP %d" % [String(chosen[tick]).replace("-", " "), tick, hp]
		stage.display(view)
		await _capture("quill-%s.png" % chosen[tick])
	print("C27_QUILL_ELITE ", JSON.stringify({"passed": _captures_ok, "gap": gap, "samples": rows}))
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
	print("C27_QUILL_PLAY ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
