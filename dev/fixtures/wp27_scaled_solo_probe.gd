extends "res://dev/fixtures/wp23_solo_entry_probe.gd"
## Sample the scaled actor after the ordinary opening fight, before settling the run.

const Primeval := preload("res://dev/fixtures/wp27_primeval_reinforcement_trial.gd")
const TerminalProbe := preload("res://dev/fixtures/wp23_terminal_victory_probe.gd")

func _end_second_run(second: SoloStarterRun) -> void:
	# Verify that a new run opens, then close it before it can earn currency.
	_click(second._end.get_global_rect().get_center())


func _has_opening_earnings(run: SoloStarterRun) -> bool:
	var committed := run._profile.balance(StarterEncounter.COMMON_CURRENCY)
	var total := committed.add(run._earnings.pending_amount())
	return total != null and total.native_at_scale(0) == 6


func _expected_return_balance(run: SoloStarterRun) -> int:
	var args := OS.get_cmdline_user_args()
	if "foundry-vent" not in args and "citadel-collapse" not in args:
		return super._expected_return_balance(run)
	var total := run._profile.balance(StarterEncounter.COMMON_CURRENCY).add(run._earnings.pending_amount())
	return total.native_at_scale(0) if total != null else -1


func _exercise_advanced_owner(run: SoloStarterRun) -> bool:
	var id := run._setup.run_id
	if not SoloStarterRun._matches_committed_opening(run._profile, run._catalog, id, run._opening_image):
		return false
	var recipe: Array = bytes_to_var(run._opening_image)
	var enemy := run.authority._kernel.actor_vitals(SoloStarterRun.OPENING_ENEMIES[1])
	var seat: StarterEncounter.Seat = run.authority._seats[SoloStarterRun.SEAT]
	if (recipe[0] != SoloStarterRun.OPENING_VERSION or not seat.combat._transmutation_resonance
			or enemy == null or enemy.hp.sign_value != 0):
		return false
	print("WP27_SCALED_SOLO ", JSON.stringify({"run": id, "recipe": recipe[0], "tick": run.authority.next_tick() - 1,
		"maximum": enemy.maximum.native_at_scale(6), "hp": enemy.hp.native_at_scale(6)}))
	if not await _observe_primeval(run, recipe[0]):
		return false
	var args := OS.get_cmdline_user_args()
	if "citadel-collapse" in args:
		return await _observe_strike(run, WorldActivity.CITADEL_COLLAPSE, "citadel", 15, "evade-citadel" in args)
	return ("foundry-vent" not in args
		or await _observe_strike(run, WorldActivity.FOUNDRY_FLAME_VENT, "foundry", 10, "evade-foundry" in args))


func _observe_primeval(run: SoloStarterRun, recipe: int) -> bool:
	var authority := run.authority
	for _step: int in 120:
		if Primeval.ready(authority):
			break
		await get_tree().physics_frame
	if not Primeval.stage(authority):
		return false
	var shown: WorldEnemy.Threat
	for _step: int in 8:
		await get_tree().physics_frame
		shown = Primeval.warning(authority.view_for(SoloStarterRun.SEAT))
		if shown != null:
			break
	if shown == null:
		return false
	await _capture("primeval-warning.png")
	for _step: int in 120:
		await get_tree().physics_frame
		var view := authority.view_for(SoloStarterRun.SEAT)
		if Primeval.arrival(view) != null:
			var passed := Primeval.report("solo", recipe, shown, view)
			await _capture("primeval-arrival.png")
			return passed
	return false


func _observe_strike(run: SoloStarterRun, cause: StringName, site: String, damage: int, evade: bool) -> bool:
	var authority := run.authority
	for _step: int in 120:
		if Primeval.ready(authority):
			break
		await get_tree().physics_frame
	var strike: WorldActivity.CollapseStrike = authority._activity._collapse_strikes.get(cause)
	if strike == null or not Primeval.ready(authority):
		return false
	var center := strike.center
	var due := strike.due
	var start := due - strike.warning_ticks
	authority._party._members[SoloStarterRun.SEAT].controls.release_movement()
	if (not authority._geometry.commit_circle_pose(SoloStarterRun.SEAT, 0, center)
			or not TerminalProbe._stage_collapse(authority, RunParty.COLLAPSE_TICK - 1)):
		return false
	var warning: WorldEnemy.Threat
	var view: StarterEncounter.View
	for _step: int in start - RunParty.COLLAPSE_TICK + 8:
		await get_tree().physics_frame
		view = authority.view_for(SoloStarterRun.SEAT)
		for tell: WorldEnemy.Threat in view.threats:
			if tell.start_tick == start and tell.impact_tick == due and tell.radius == strike.radius:
				warning = tell
				break
		if warning != null:
			break
	if warning == null or view.player.hp.sign_value <= 0 or warning.center.x != center.x or warning.center.y != center.y:
		return false
	var ack := authority.movement_acknowledgement(SoloStarterRun.SEAT)
	await _capture(site + "-warning.png")
	if evade:
		var destination := (Vector2(center.x - 55.0, center.y) if site == "citadel"
			else Vector2(center.x, center.y - 55.0))
		_click(run._stage.to_global(destination), MOUSE_BUTTON_RIGHT)
	# Ambient enemies can attack during the warning. Bracket the impact tick.
	var before: Quantity
	for _step: int in strike.warning_ticks + 30:
		await get_tree().physics_frame
		view = authority.view_for(SoloStarterRun.SEAT)
		if view.tick == due - 1:
			before = view.player.hp.add(view.barrier)
		if view.tick >= due:
			var moved := authority.movement_acknowledgement(SoloStarterRun.SEAT) > ack
			var final := view.player.hp.add(view.barrier)
			var distance := Vector2(view.player.at.x - center.x, view.player.at.y - center.y).length()
			var escaped := moved and distance > warning.radius + view.player.radius
			var expected := before if before == null or evade else before.subtract(Quantity.from_count(damage))
			var passed := (view.tick == due and strike.due == due + strike.base_period
				and expected != null and final.compare(expected) == 0 and (escaped if evade else not moved))
			var marker := "WP27_CITADEL_COLLAPSE " if site == "citadel" else "WP27_FOUNDRY_VENT "
			print(marker, JSON.stringify({"evade": evade, "warning": warning.start_tick,
				"due": due, "tick": view.tick, "before": before.native_at_scale(6) if before != null else null,
				"after": final.native_at_scale(6), "moved": moved,
				"distance": distance, "passed": passed, "position": [center.x, center.y]}))
			await _capture(site + "-resolved.png")
			return passed
	return false


func _read_back() -> void:
	var args := OS.get_cmdline_user_args()
	var run_argument := args.find("read-solo") + 1
	if run_argument >= args.size():
		_fail("original run")
		return
	var id := StringName(args[run_argument])
	var expected := 6
	if args.size() > run_argument + 1 and args[run_argument + 1].is_valid_int():
		expected = args[run_argument + 1].to_int()
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold reopen")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var frontier := profile.verified_frontier(String(id))
	var tick: int = frontier.get("tick", -1)
	var catalog := SoloStarterRun.DISPLAY_NAMES.compile()
	var replayed := false
	if tick == 0:
		var opening := SoloStarterRun.rebuild_opening(profile, catalog, id)
		if opening != null:
			var recipe: Array = bytes_to_var(opening._opening_image)
			replayed = (recipe[0] == SoloStarterRun.OPENING_VERSION
				and opening.authority._activity.snapshot()["opportunities"].get(Primeval.SOURCE) == Primeval.ARRIVAL)
			opening.free()
	elif tick > 0:
		replayed = SoloStarterRun.replay_discoveries(profile, catalog, id).get("tick") == tick
	var saved := profile.close()
	var passed: bool = balance == expected and clear and saved and replayed
	print("WP23_SOLO_READ ", JSON.stringify({"passed": passed, "balance": balance, "clear": clear,
		"proof_tick": tick, "replayed": replayed, "run": id}))
	get_tree().quit(0 if passed else 1)
