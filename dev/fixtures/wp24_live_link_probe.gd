extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Drive the ordinary room through the loss of a link or the original listener.

const BEFORE_LOSS := "guest-recovery-observing"
const AFTER_RETURN := "guest-recovery-settled"

var _drop := OS.get_environment("AGIP_WP24_DROP")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() in [6, 7] and args[0] == "read-parked":
		var profile := ProfileStore.new()
		if profile.open(args[1]) != ProfileStore.OpenResult.OPENED:
			get_tree().quit(2)
			return
		var saved := _parked_evidence(profile, StringName(args[2]), args[3].to_int(), args[4].to_int(), args[5].to_int())
		print("WP24_PARKED_ADMISSION ", JSON.stringify(saved))
		var passed := not saved.is_empty()
		if passed and args.size() == 7:
			passed = await _check_cold_world(profile, saved, args[6])
		get_tree().quit(0 if profile.close() and passed else 2)
		return
	if args.size() == 3 and args[0] == "read-interruption":
		var store := ProfileStore.new()
		if store.open(args[1]) != ProfileStore.OpenResult.OPENED:
			get_tree().quit(2)
			return
		_report_interruption(store, args[2], "cold")
		get_tree().quit(0 if store.close() else 2)
		return
	await super._run()


func _check_cold_world(profile: ProfileStore, saved: Dictionary, guest: String) -> bool:
	var protector := ProfileWindowsProtection.new(get_tree())
	var custody := ProfileIdentityCustody.bind(profile, protector.protect, protector.unprotect)
	if custody == null:
		return false
	var identity := await custody.open_identity(0, 0, false)
	if identity == null:
		return false
	var head := profile.checkpoint()
	var catalog := SoloStarterRun.DISPLAY_NAMES.compile()
	var run: StringName = saved["run"]
	var key := identity.signing_key()
	var recovered := SharedStarterOpening.verify_parked_replay(profile, catalog, run, guest, key,
		saved["generation"], saved["epoch"], saved["through"])
	var wrong_guest := SharedStarterOpening.verify_parked_replay(profile, catalog, run, profile.identity(), key,
		saved["generation"], saved["epoch"], saved["through"])
	var unchanged := profile.checkpoint() == head
	print("WP24_PARKED_WORLD ", JSON.stringify({"run": run, "digest": recovered,
		"matches": not recovered.is_empty() and saved.get("world") == recovered,
		"wrong_guest_refused": wrong_guest.is_empty(), "unchanged": unchanged}))
	return not recovered.is_empty() and saved.get("world") == recovered and wrong_guest.is_empty() and unchanged


func _after_host_play(authority: StarterEncounter) -> bool:
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(BEFORE_LOSS)), 4000):
		return _fail_recovery("guest observation")
	var connection := _panel.game_connection()
	var generation := _panel.game_generation()
	var run := _play._binding.run_id
	var tick := authority.next_tick() - 1
	var parked := _drop in ["listener", "expire-listener"]
	print("WP24_LINK_LOSS ", JSON.stringify({"drop": _drop, "tick": tick, "connection": connection}))
	if not _panel._begin_link_recovery(parked):
		return _fail_recovery("loss declaration")
	if parked:
		_panel._next_recovery_attempt = Time.get_ticks_msec() + 800
	else:
		_panel._entry.drop_guest_link()
		if _drop == "late-guest" and not _sample_late_guest_wait():
			return _fail_recovery("guest-only elapsed time closed the healthy listener")
	await get_tree().create_timer(0.2).timeout
	var sampled := authority.next_tick() - 1
	if parked and (sampled != tick or not _play._suspended or _play._router.is_processing_input()):
		return _fail_recovery("parked authority advanced")
	if not parked and (sampled <= tick or _play._suspended
			or authority.party_statuses().get(SharedStarterOpening.GUEST) != &"disconnected"):
		return _fail_recovery("ordinary guest loss stopped healthy host")
	if _drop == "expire-listener":
		return await _expire_host(run, tick, authority)
	if parked:
		var profile: ProfileStore = _app._profile
		var saved := _parked_evidence(profile, run, generation, _play._view.epoch, sampled)
		if (saved.is_empty() or saved["end_digest"] != ProfileMutation.sha256(var_to_bytes(authority.checkpoint()))
				or saved.get("world") != authority.closed_shared_replay_witness()):
			return _fail_recovery("retain the exact parked admission cut")
		print("WP24_PARKED_ADMISSION ", JSON.stringify(saved))
	if not await _until(func() -> bool:
		return (FileAccess.file_exists(_folder.path_join(AFTER_RETURN)) and _panel._link_recovery == null
			and _play._network and authority.next_tick() - 1 > sampled), 12000):
		return _fail_recovery("original authority did not resume")
	var passed := (_play._authority == authority and not _play._suspended and _panel.game_connection() > connection
		and _panel.game_generation() == generation and _play._binding.run_id == run
		and authority.reward_offer(SharedStarterOpening.GUEST, 1) == null)
	print("WP24_LIVE_RETURN ", JSON.stringify({"passed": passed, "role": "host", "drop": _drop,
		"run": run, "before": tick, "during": sampled, "after": authority.next_tick() - 1,
		"generation": generation, "old_connection": connection, "new_connection": _panel.game_connection()}))
	return passed and await _capture("host-recovered.png")


func _expire_host(run: StringName, tick: int, authority: StarterEncounter) -> bool:
	_panel._poll_live_recovery(_panel._link_recovery.deadline() + 1)
	var store: ProfileStore = _app._profile
	if not await _until(func() -> bool:
		return not SharedRunInterruption.confirmed_cut(store, String(run)).is_empty(), 5000):
		return _fail_recovery("persist an expired host's interruption")
	_report_interruption(store, String(run), "host")
	return (_play._ending and not _play._router.is_processing_input() and not _play._end.disabled
		and authority.next_tick() - 1 == tick and await _capture("host-interrupted.png"))


func _sample_late_guest_wait() -> bool:
	var entry := _panel._entry
	var window := _panel._link_recovery
	var elapsed := RunRecoveryWindow.RETURN_MSEC + 1
	_panel._poll_live_recovery(window._last_sample + elapsed)
	var listening := _panel._entry == entry and entry.is_open() and not _panel._closing
	print("WP24_LATE_GUEST_WAIT ", JSON.stringify({"elapsed": elapsed, "listening": listening,
		"closing": _panel._closing, "host_suspended": _play._suspended}))
	if listening:
		# Only this sampled callback uses the advanced test clock.
		window._last_sample = Time.get_ticks_msec()
	return listening and not _play._suspended


func _before_guest_exit() -> bool:
	if not await _until(_has_confirmed_guest_movement, 4000):
		return _fail_recovery("initial movement confirmation")
	var closed := _play._movement.confirmed_scope()
	var before := _play._view.tick
	var run := _play._binding.run_id
	var generation := _panel.game_generation()
	if closed == null or closed.state.acknowledged <= 0 or _play._observed_frontier == null:
		return _fail_recovery("initial movement frontier")
	var baseline := closed.state.baseline
	if not _write(BEFORE_LOSS, "ready") or not await _until(func() -> bool: return _play._suspended, 3500):
		return _fail_recovery("host loss did not suspend")
	var held := _play._view.tick
	if (_play._router.is_processing_input() or _play._movement.pending_count() != 0
			or not await _capture("guest-suspended.png")):
		return _fail_recovery("input while suspended")
	if _drop == "expire-listener":
		_panel._poll_live_recovery(_panel._link_recovery.deadline() + 1)
		var store: ProfileStore = _app._profile
		_report_interruption(store, String(run), "guest")
		return (_play._ending and not _play._router.is_processing_input() and not _play._end.disabled
			and _play._status.text.begins_with("Run interrupted") and await _capture("guest-interrupted.png"))
	if not await _until(func() -> bool:
		var cut := _play._movement.confirmed_scope()
		return _play._network and not _play._suspended and cut != null and cut.state.baseline > baseline, 12000):
		return _fail_recovery("filtered baseline did not arrive")
	var resumed := _play._view.tick
	var current := _play._movement.confirmed_scope()
	var acknowledged := current.state.acknowledged
	_move_after_return()
	if not await _until(func() -> bool:
		var cut := _play._movement.confirmed_scope()
		return cut != null and cut.state.tick > resumed and cut.state.acknowledged > acknowledged, 5500):
		return _fail_recovery("resumed movement was not confirmed")
	var passed := (_play._binding.run_id == run and _panel.game_generation() == generation
		and before <= held and held <= resumed and _play._router.is_processing_input() and 1 not in _play._ordinals())
	print("WP24_LIVE_RETURN ", JSON.stringify({"passed": passed, "role": "guest", "drop": _drop,
		"run": run, "before": before, "during": held, "after": resumed, "generation": generation,
		"old_baseline": baseline, "new_baseline": current.state.baseline,
		"acknowledged": _play._movement.confirmed_scope().state.acknowledged}))
	return passed and await _capture("guest-recovered.png") and _write(AFTER_RETURN, "ready")


static func _report_interruption(store: ProfileStore, run: String, role: String) -> void:
	var cut := SharedRunInterruption.confirmed_cut(store, run)
	var terminal := store.lookup_claim(RunVictoryPayout.receipt_id(run))
	print("WP24_INTERRUPTION ", JSON.stringify({"role": role, "run": run, "cut": cut,
		"victory": terminal.status == ProfileStore.CommitResult.COMMITTED,
		"clear": ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR,
		"common": store.balance(ProfileShop.COMMON).native_at_scale(0),
		"rare": store.balance(ProfileShop.RARE).native_at_scale(0)}))


static func _parked_evidence(profile: ProfileStore, run: StringName, generation: int, epoch: int, tick: int) -> Dictionary:
	var saved := SharedAdmissionSuffix.read_parked(profile, run, generation, epoch, tick)
	var payload := SharedAdmissionSuffix.parked_payload(saved)
	if payload.is_empty():
		return {}
	var fields: Variant = bytes_to_var(payload["inputs"])
	if not fields is Array or fields.size() != 6 or fields[0] != SharedAdmissionSuffix.FORMAT:
		return {}
	var first: int = fields[2]
	var frames: Array = fields[5]
	if frames.size() != tick - first:
		return {}
	var active := 0
	for index: int in frames.size():
		var frame: Dictionary = frames[index]
		if frame["tick"] != first + index + 1 or frame["run"] != run:
			return {}
		active += int(not frame["accepted"].is_empty())
	var result := {"run": run, "generation": generation, "epoch": epoch, "first": first, "through": tick,
		"frames": frames.size(), "active": active, "end_digest": fields[4],
		"image_digest": ProfileMutation.sha256(saved["image"])}
	if payload.has("world"):
		result["world"] = payload["world"]
	return result


func _move_after_return() -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = pressed
		click.position = get_viewport().get_visible_rect().size * 0.5 + Vector2(36, 0)
		click.global_position = click.position
		get_viewport().push_input(click, true)


func _fail_recovery(stage: String) -> bool:
	print("WP24_LIVE_RETURN_FAILURE ", JSON.stringify({"role": _role, "drop": _drop, "stage": stage,
		"status": _play._status.text, "tick": _play._view.tick, "network": _play._network,
		"link": _play._recovery_link, "suspended": _play._suspended}))
	return false
