extends Node
## Run the opening supply encounter through the normal profile and controls.

const SHELL := preload("res://src/app/main.tscn")
const PROFILE := "c24-solo-supply"
const PLAY_WEAPONS := {
	"play": &"W01", "play-bow": &"W02", "play-staff": &"W03", "play-spear": &"W04",
	"play-hammer": &"W05", "play-daggers": &"W06", "play-chakram": &"W07",
	"play-whip": &"W08", "play-focus": &"W09", "play-stock-replay": &"W01", "play-faction": &"W06",
}
const FIXTURE_UNLOCKS := [&"W04", &"W05", &"W06", &"W07", &"W08", &"W09"]
var _capture_dir: String
var _captures_ok := true
var _weapon := &"W01"
var _stock_replay := false
var _faction_strike := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "read" and args[1].is_valid_int():
		_read_back(args[1].to_int())
	elif args.size() == 2 and args[0] == "read-stock-replay":
		_read_stock_replay(StringName(args[1]))
	elif args.size() == 2 and PLAY_WEAPONS.has(args[0]) and DirAccess.dir_exists_absolute(args[1]):
		_capture_dir = args[1]
		_weapon = PLAY_WEAPONS[args[0]]
		_stock_replay = args[0] == "play-stock-replay"
		_faction_strike = args[0] == "play-faction"
		_exercise.call_deferred()
	else:
		_fail("arguments")


func _exercise() -> void:
	if _weapon in FIXTURE_UNLOCKS and not _seed_equipment():
		_fail("fixture equipment")
		return
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var input := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	var start := shell.get_node("%StartSolo") as Button
	input.text = PROFILE
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._profile == null or not start.is_visible_in_tree():
		_fail("profile")
		return
	var weapons := shell.get_node("%WeaponChoice") as OptionButton
	for index: int in weapons.item_count:
		if weapons.get_item_metadata(index) == _weapon:
			weapons.select(index)
			break
	if weapons.get_selected_metadata() != _weapon:
		_fail("weapon preparation")
		return
	_click(start.get_global_rect().get_center())
	var run := shell._solo as SoloStarterRun
	if run == null:
		_fail("opening")
		return
	var authority := run.authority
	var view := authority.view_for(SoloStarterRun.SEAT)
	var target := run._floor.geometry().circle_center(SoloStarterRun.OPENING_SUPPLY, 0)
	if view == null or target == null or not _has_cue(view, WorldObjectField.OBJECT_CUE, target):
		_fail("intact supply")
		return
	var at := Vector2(target.x, target.y)
	var origin := Vector2(view.player.at.x, view.player.at.y)
	var opening_hp: int = view.player.hp.native_at_scale(0)
	var tuning: StarterWeapon = authority._seats[SoloStarterRun.SEAT].weapon
	var radius := run._floor.geometry().circle_radius(SoloStarterRun.OPENING_SUPPLY, 0)
	var reach: float = authority._seats[SoloStarterRun.SEAT].combat.weapon_target_reach()
	var attacker: WorldEnemy
	if _faction_strike:
		attacker = authority._activity._enemies[SoloStarterRun.OPENING_ENEMIES[0]]
		attacker._rules.attack_radius = 50.0
		attacker._rules.damage = Quantity.from_count(12)
		attacker._rules.windup_ticks = 12
	if origin.distance_to(at) <= StarterEncounter.CONTAINER_REACH:
		_fail("opening reach")
		return
	run.set_physics_process(false)
	await _capture("intact.png")
	run.set_physics_process(true)
	if not _faction_strike and origin.distance_to(at) > reach:
		var approach := at + (origin - at).normalized() * (reach - 4.0)
		_click(run._stage.to_global(approach), MOUSE_BUTTON_RIGHT)
	if not _faction_strike:
		_select(run._stage.to_global(at))
	var cast_tick := 0
	var paid_casts := 0
	var latest_cast := 0
	var enemy_impact := 0
	var travel_visible := false
	for attempt: int in 180:
		await get_tree().physics_frame
		var closed := authority.closed_result()
		if attacker != null and enemy_impact == 0:
			var threat := attacker.threat()
			if threat != null:
				enemy_impact = threat.impact_tick
		for outcome: Dictionary in closed["outcomes"]:
			if outcome.get("weapon") == _weapon and closed["tick"] > latest_cast:
				latest_cast = closed["tick"]
				paid_casts += 1
				if cast_tick == 0:
					cast_tick = latest_cast
		view = authority.view_for(SoloStarterRun.SEAT)
		if _weapon in [&"W02", &"W07"] and not travel_visible and view != null:
			travel_visible = view.cues.any(func(cue: StarterCombat.Cue) -> bool:
				return cue.id == _weapon and (_weapon == &"W02" or cue.position.x != origin.x or cue.position.y != origin.y))
			if travel_visible:
				await _capture("flight.png")
		if _weapon == &"W09" and cast_tick > 0 and view != null and view.tick == cast_tick:
			if not view.cues.any(func(cue: StarterCombat.Cue) -> bool: return cue.id == &"W09"):
				_fail("first beam pulse")
				return
			await _capture("pulse.png")
		if _has_cue(view, WorldObjectField.CURRENCY_CUE, target):
			break
	if ((not _faction_strike and cast_tick <= 0) or not _has_cue(view, WorldObjectField.CURRENCY_CUE, target)
			or _has_cue(view, WorldObjectField.OBJECT_CUE, target)
			or run._floor.geometry().circle_center(SoloStarterRun.OPENING_SUPPLY, 0) != null):
		_fail("paid release")
		return
	var break_tick := view.tick
	var delay := 0
	var enemy_hp_loss := 0
	if _faction_strike:
		var remaining: int = view.player.hp.native_at_scale(0)
		enemy_hp_loss = opening_hp - remaining
		if enemy_impact != break_tick or enemy_hp_loss <= 0:
			_fail("enemy strike at %d, stock released at %d, remaining HP %d" % [enemy_impact, break_tick, remaining])
			return
	elif _weapon in [&"W03", &"W05"]:
		delay = tuning.delay_ticks
	elif _weapon == &"W02":
		delay = ceili((origin.distance_to(at) - radius) / tuning.travel_per_tick)
	elif _weapon == &"W06":
		delay = tuning.cooldown_ticks
	elif _weapon == &"W07":
		delay = ceili((origin.distance_to(at) - radius - tuning.blade_radius) / tuning.travel_per_tick)
	elif _weapon == &"W09":
		delay = tuning.beam_period
	if not _faction_strike and break_tick != cast_tick + delay:
		_fail("authored impact tick")
		return
	var offset: int = run._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var ordinary: int = run._earnings.pending_amount().native_at_scale(0)
	await _capture("released.png")
	_click(run._stage.to_global(at), MOUSE_BUTTON_RIGHT)
	var settled := false
	for attempt: int in 180:
		await get_tree().physics_frame
		for outcome: Dictionary in authority.closed_result()["outcomes"]:
			settled = settled or (outcome.get("container") == SoloStarterRun.OPENING_SUPPLY and outcome.get("issued", false))
		if settled:
			break
	view = authority.view_for(SoloStarterRun.SEAT)
	var balance: int = run._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var collected := balance - offset - ordinary
	if (not settled or view == null or view.tick <= break_tick or _has_cue(view, WorldObjectField.CURRENCY_CUE, target)
			or collected != 3 or authority.movement_acknowledgement(SoloStarterRun.SEAT) <= 0):
		_fail("movement and issued pickup")
		return
	var replay_run := ""
	if _stock_replay:
		var proof := run.replay_frontier()
		if proof == null or proof.tick != view.tick:
			_fail("pickup tick proof")
			return
		var mutation := ProfileMutation.new()
		mutation.id = "fixture/stock-replay/%s" % proof.run
		mutation.rules = String(run._setup.rules_revision)
		mutation.catalog = String(run._setup.catalog_revision)
		mutation.frontier = proof
		if run._profile.commit_confirmed(mutation).status != ProfileStore.CommitResult.COMMITTED:
			_fail("commit pickup tick proof")
			return
		replay_run = proof.run
	await _capture("collected.png")
	_click(run._end.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._solo != null or ProfileOrdinarySession.reopen_status(shell._profile) != ProfileOrdinarySession.ReopenStatus.CLEAR:
		_fail("orderly exit")
		return
	var saved: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var receipt := {"passed": _captures_ok, "sword": _weapon == &"W01", "pickup": collected,
		"weapon": _weapon, "cast_tick": cast_tick, "broken_tick": break_tick, "collected_tick": view.tick,
		"ordinary": ordinary, "saved": saved, "travel_visible": travel_visible, "paid_casts": paid_casts}
	if _stock_replay:
		receipt["replay_run"] = replay_run
	elif _faction_strike:
		receipt["enemy_impact"] = enemy_impact
		receipt["enemy_hp_loss"] = enemy_hp_loss
	print("C24_SOLO_SUPPLY ", JSON.stringify(receipt))
	get_tree().quit(0 if _captures_ok else 1)


func _select(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_Q
		key.physical_keycode = KEY_Q
		key.pressed = pressed
		get_viewport().push_input(key, true)


func _seed_equipment() -> bool:
	var store := ProfileStore.new()
	if store.open(PROFILE) != ProfileStore.OpenResult.OPENED:
		return false
	var catalog := SoloStarterRun.DISPLAY_NAMES.compile()
	var progression := ProfileProgression.open(store, catalog)
	var claim := progression.ownership_claim(_weapon)
	if claim.is_empty():
		claim = progression.discovery_claim(_weapon)
	var seed := ProfileMutation.new()
	seed.id = "fixture/c24-equipment/%s" % _weapon
	seed.rules = String(SoloStarterRun.RULES)
	seed.catalog = String(catalog.revision)
	seed.claims.append(claim)
	var posted := store.commit_confirmed(seed)
	return store.close() and posted.status == ProfileStore.CommitResult.COMMITTED


func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_captures_ok = get_viewport().get_texture().get_image().save_png(_capture_dir.path_join(name)) == OK and _captures_ok


static func _has_cue(view: StarterEncounter.View, id: StringName, position: RealmSweep.Point) -> bool:
	return view != null and view.cues.any(func(cue: StarterCombat.Cue) -> bool:
		return cue.id == id and cue.position.x == position.x and cue.position.y == position.y)


func _read_back(expected: int) -> void:
	var profile := ProfileStore.new()
	if profile.open(PROFILE) != ProfileStore.OpenResult.OPENED:
		_fail("cold profile")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := profile.close() and clear and balance == expected
	print("C24_SOLO_SUPPLY_READ ", JSON.stringify({"passed": passed, "balance": balance, "clear": clear}))
	get_tree().quit(0 if passed else 1)


func _read_stock_replay(run: StringName) -> void:
	var profile := ProfileStore.new()
	if profile.open(PROFILE) != ProfileStore.OpenResult.OPENED:
		_fail("cold replay profile")
		return
	var before := profile.checkpoint()
	var proof := SoloStarterRun.replay_discoveries(profile, SoloStarterRun.DISPLAY_NAMES.compile(), run)
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var tick: int = proof.get("tick", 0)
	var passed := (tick > 0 and balance == 3 and before == profile.checkpoint()
		and ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR)
	passed = profile.close() and passed
	print("C24_STOCK_DISCOVERY_REPLAY ", JSON.stringify({"passed": passed, "tick": tick, "balance": balance}))
	get_tree().quit(0 if passed else 1)


func _fail(stage: String) -> void:
	print("C24_SOLO_SUPPLY ", JSON.stringify({"passed": false, "stage": stage}))
	get_tree().quit(1)
