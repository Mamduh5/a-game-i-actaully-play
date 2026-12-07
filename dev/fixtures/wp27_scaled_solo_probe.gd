extends "res://dev/fixtures/wp23_solo_entry_probe.gd"
## Sample the scaled actor after the ordinary opening fight, before settling the run.

func _end_second_run(second: SoloStarterRun) -> void:
	# Verify that a new run opens, then close it before it can earn currency.
	_click(second._end.get_global_rect().get_center())


func _has_opening_earnings(run: SoloStarterRun) -> bool:
	var committed := run._profile.balance(StarterEncounter.COMMON_CURRENCY)
	var total := committed.add(run._earnings.pending_amount())
	return total != null and total.native_at_scale(0) == 6


func _exercise_advanced_owner(run: SoloStarterRun) -> bool:
	var id := run._setup.run_id
	if not SoloStarterRun._matches_committed_opening(run._profile, run._catalog, id, run._opening_image):
		return false
	var recipe: Array = bytes_to_var(run._opening_image)
	var enemy := run.authority._kernel.actor_vitals(SoloStarterRun.OPENING_ENEMIES[1])
	var seat: StarterEncounter.Seat = run.authority._seats[SoloStarterRun.SEAT]
	if (recipe[0] != SoloStarterRun.SCALED_TRANSMUTATION_VERSION or not seat.combat._transmutation_resonance
			or enemy == null or enemy.hp.sign_value != 0):
		return false
	print("WP27_SCALED_SOLO ", JSON.stringify({"run": id, "recipe": recipe[0], "tick": run.authority.next_tick() - 1,
		"maximum": enemy.maximum.native_at_scale(6), "hp": enemy.hp.native_at_scale(6)}))
	return true


func _read_back() -> void:
	var args := OS.get_cmdline_user_args()
	var run_argument := args.find("read-solo") + 1
	if run_argument >= args.size():
		_fail("original run")
		return
	var id := StringName(args[run_argument])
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
			replayed = recipe[0] == SoloStarterRun.SCALED_TRANSMUTATION_VERSION
			opening.free()
	elif tick > 0:
		replayed = SoloStarterRun.replay_discoveries(profile, catalog, id).get("tick") == tick
	var saved := profile.close()
	var passed: bool = balance == 6 and clear and saved and replayed
	print("WP23_SOLO_READ ", JSON.stringify({"passed": passed, "balance": balance, "clear": clear,
		"proof_tick": tick, "replayed": replayed, "run": id}))
	get_tree().quit(0 if passed else 1)
