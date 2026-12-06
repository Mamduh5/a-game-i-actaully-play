extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Follow the normal solo opening and earn experience from the authored pack.

const WILDBORN_PROFILE := "c27-wildborn"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "read" and args[1].is_valid_int():
		_read_wildborn(args[1].to_int())
	elif args.size() == 2 and args[0] == "elite" and DirAccess.dir_exists_absolute(args[1]):
		_capture_dir = args[1]
		_exercise_elite.call_deferred()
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
	shell.get_node("%ProfileName").text = WILDBORN_PROFILE
	var open := shell.get_node("%OpenProfile") as Button
	var start := shell.get_node("%StartSolo") as Button
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._profile == null or not start.is_visible_in_tree():
		_fail("profile and preparation")
		return
	_click(start.get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null:
		_fail("normal opening")
		return
	var authority := run.authority
	var first := _foe_at(authority, SoloStarterRun.OPENING_ENEMIES[1])
	if not first.is_finite():
		_fail("opening roster")
		return
	_move(run, first)
	if not await _until(run, run.opening_encounter_cleared, 250):
		_fail("opening clearance")
		return
	var core := run._floor.module_center(WorldTopology.ANCHORS[0])
	var hall := Vector2(core.x, core.y)
	_move(run, hall)
	if not await _until(run, func() -> bool: return _player_at(run).distance_to(hall) < 6.0, 150):
		_fail("opening exit approach")
		return
	if not run._status.text.contains("Wildborn pack") or run._wildborn_direction == Vector2i.ZERO:
		_fail("ordinary route guidance")
		return
	var direction := Vector2(run._wildborn_direction)
	var exit := hall + direction * 186.0
	var prior := _total_xp(authority._progression)
	_move(run, exit)
	if not await _until(run, func() -> bool: return _player_at(run).distance_to(exit) < 8.0, 190):
		_fail("visible route to pack")
		return
	var seen := false
	var paid: Dictionary = {}
	var wildborn_xp := 0
	for step: int in 340:
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			_fail("pack fight")
			return
		_read_awards(authority, paid)
		if not paid.is_empty():
			for amount: int in paid.values():
				wildborn_xp += amount
			break
		if step % 12 == 0:
			var target := _visible_fangling(view)
			if target != null:
				_move(run, Vector2(target.at.x, target.at.y))
				if not seen:
					seen = true
					await _capture("pack.png")
		await get_tree().physics_frame
	if not seen or paid.is_empty() or _total_xp(authority._progression) != prior + wildborn_xp:
		_fail("party experience ledger")
		return
	for id: StringName in paid:
		var vitals := authority._kernel.actor_vitals(id)
		var expected := WildbornBites.RAZOR_XP if id == WildbornBites.RAZOR else WildbornBites.FANG_XP
		if paid[id] != expected or vitals == null or vitals.hp.sign_value != 0:
			_fail("earned experience source")
			return
	await _capture("earned.png")
	var expected_common := 6 + paid.size() * 3
	var seed := str(run._setup.seed)
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(shell._profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := _captures_ok and clear and shell._solo == null and balance == expected_common
	print("C27_WILDBORN ", JSON.stringify({"passed": passed, "clear": clear, "seed": seed,
		"xp_before": prior, "wildborn_xp": wildborn_xp, "awards": paid, "balance": balance}))
	get_tree().quit(0 if passed else 1)


static func _read_awards(authority: StarterEncounter, paid: Dictionary) -> void:
	for id: StringName in WildbornBites.PACK:
		var source := StringName("enemy/" + JSON.stringify([WorldTopology.OVERWORLD, id]).sha256_text())
		var amount: Quantity = authority._progression._awarded.get(source)
		if amount != null:
			paid[id] = amount.native_at_scale(0)


static func _total_xp(progression: PartyProgression) -> int:
	var total: int = progression.carried_xp().native_at_scale(0)
	for level: int in range(1, progression.level()):
		total += PartyProgression.xp_to_next(level).native_at_scale(0)
	return total


static func _player_at(run: SoloStarterRun) -> Vector2:
	var view := run.authority.view_for(PLAYER)
	if view == null:
		return Vector2.INF
	return Vector2(view.player.at.x, view.player.at.y)


static func _visible_fangling(view: StarterEncounter.View) -> StarterEncounter.Fighter:
	var nearest: StarterEncounter.Fighter
	var distance := INF
	for actor: StarterEncounter.Fighter in view.others:
		if actor.id not in [WildbornBites.FANG_ZERO, WildbornBites.FANG_ONE]:
			continue
		var separation := (actor.at.x - view.player.at.x) ** 2 + (actor.at.y - view.player.at.y) ** 2
		if separation < distance:
			nearest = actor
			distance = separation
	return nearest


func _exercise_elite() -> void:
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
	var rules := WildbornBites.rules(true)
	var enemy_at := RealmSweep.Point.new(center.x - 24.0, center.y)
	if (not world.register_realm(floor) or not kernel.add_actor(actor)
			or not geometry.add_circle(PLAYER, 0, center, 4.0, WorldActivity.ACTORS)
			or not world.track_player(PLAYER) or not world.introduce_enemy(WildbornBites.RAZOR, realm, rules, enemy_at)):
		_fail("controlled elite opening")
		return
	var stage := StarterEncounterView.new()
	stage.scale = Vector2.ONE * 2.1
	stage.position = get_viewport().get_visible_rect().size * 0.5 - Vector2(center.x, center.y) * stage.scale
	add_child(stage)
	var tile := Vector2i(floori(center.x / WorldTopology.MODULE_SIZE), floori(center.y / WorldTopology.MODULE_SIZE))
	stage.prepare([tile], geometry, [], Vector2(-20000, -20000), Vector2(-20000, -20000))
	var caption := Label.new()
	caption.position = Vector2(32, 28)
	add_child(caption)
	var controls := PlayerControlState.new()
	var first_due := 1 + rules.windup_ticks
	var second_due := first_due + rules.followup_windup_ticks
	var ready := second_due + rules.recovery_ticks
	var samples: Array[Array] = []
	var chosen := {1: "first-tell", first_due: "second-tell", second_due: "second-contact", ready - 1: "recovery", ready: "ready"}
	for tick: int in range(1, ready + 1):
		if tick == 2:
			controls.apply(PlayerCommand.new(PlayerCommand.MOVE_TO, center.x, center.y + 34.0))
		elif tick == first_due + 1:
			controls.apply(PlayerCommand.new(PlayerCommand.MOVE_TO, center.x, center.y))
		if (controls.step(geometry, PLAYER, 0, WorldExploration.BLOCKER, 120.0, GuestMovement.SECONDS_PER_TICK) == null
				or world.advance(tick) == null):
			_fail("controlled elite tick")
			return
		if not chosen.has(tick):
			continue
		var view := StarterEncounter.View.new()
		view.tick = tick
		view.realm = realm
		view.threats = world.threats(realm)
		view.player = _elite_fighter(geometry, kernel, PLAYER, false)
		view.others = [_elite_fighter(geometry, kernel, WildbornBites.RAZOR, true)]
		var due := view.threats[0].impact_tick if view.threats.size() == 1 else 0
		var began := view.threats[0].start_tick if view.threats.size() == 1 else 0
		var hp: int = view.player.hp.native_at_scale(0)
		samples.append([tick, hp, began, due, view.player.at.y - center.y])
		caption.text = "Razorfang   %s   Tick %d   HP %d" % [String(chosen[tick]).replace("-", " "), tick, hp]
		stage.display(view)
		await _capture("elite-%s.png" % chosen[tick])
	print("C27_WILDBORN_ELITE ", JSON.stringify({"passed": _captures_ok, "samples": samples}))
	get_tree().quit(0 if _captures_ok else 1)


static func _elite_fighter(geometry: RealmGeometry, kernel: CombatKernel, id: StringName,
		enemy: bool) -> StarterEncounter.Fighter:
	var vitals := kernel.actor_vitals(id)
	var fighter := StarterEncounter.Fighter.new()
	fighter.id = id
	fighter.at = geometry.circle_center(id, 0)
	fighter.radius = geometry.circle_radius(id, 0)
	fighter.hp = vitals.hp
	fighter.maximum = vitals.maximum
	fighter.enemy = enemy
	return fighter


func _read_wildborn(expected: int) -> void:
	var profile := ProfileStore.new()
	if profile.open(WILDBORN_PROFILE) != ProfileStore.OpenResult.OPENED:
		_fail("cold profile")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var closed := profile.close()
	var passed: bool = clear and closed and balance == expected
	print("C27_WILDBORN_COLD ", JSON.stringify({"passed": passed, "balance": balance, "clear": clear}))
	get_tree().quit(0 if passed else 1)


func _fail(stage: String) -> void:
	print("C27_WILDBORN ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
