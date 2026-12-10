extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Drive the ordinary room through the loss of a link or the original listener.

const BEFORE_LOSS := "guest-recovery-observing"
const AFTER_RETURN := "guest-recovery-settled"
const PROCESS_LOSS := "process-loss"
const PROCESS_LOSS_AFTER_RETURN := "process-loss-after-return"
const PROCESS_LOSS_AT_PARK := "process-loss-at-park"
const PROCESS_READY := "host-process-loss-ready"
const COLD_GUEST_READY := "guest-cold-admission"
const COLD_REQUEST_MATCHED := "host-cold-request-matched"
const COLD_ACTIVE_DONE := "guest-cold-movement-applied"
const SECOND_PARK_READY := "second-host-process-loss-ready"
const PARTITION_OWNED := "partition-original-owner"
const PARTITION_OBSERVATION := "partition-guest-observation.json"
const FIRST_GUEST_READY := "guest-before-prior-loss"
const FIRST_GUEST_RETURNED := "guest-after-prior-return"
const LATE_PARK := "host-late-park"
const LATE_PARK_PLAY_LIMIT_MSEC := 150_000
const FROZEN_CHOICE := "original-frozen-choice.json"
const CUTOFF_RESULT := "guest-resume-cutoff-result"
const GENERATION_PROCESS_LOSS := "process-loss"
const GENERATION_PROCESS_READY := "host-generation-process-ready"
const GENERATION_GUEST_READY := "guest-generation-process-ready"

var _drop := OS.get_environment("AGIP_WP24_DROP")
var _park_after_tick := OS.get_environment("AGIP_WP24_PARK_AFTER_TICK").to_int()
var _lose_guest_before_park := OS.get_environment("AGIP_WP24_GUEST_BEFORE_PARK") == "1"
var _cold_sync := OS.get_environment("AGIP_WP24_COLD_SYNCHRONIZE") == "1"
var _cold_generation := OS.get_environment("AGIP_WP24_COLD_GENERATION") == "1"
var _cold_handoff := OS.get_environment("AGIP_WP24_COLD_HANDOFF") == "1"
var _cold_activation := OS.get_environment("AGIP_WP24_COLD_ACTIVATION") == "1"
var _normal_recovery := OS.get_environment("AGIP_WP24_NORMAL_RECOVERY") == "1"
var _real_expiry := OS.get_environment("AGIP_WP24_REAL_EXPIRY") == "1"
var _wait_out_sync := OS.get_environment("AGIP_WP24_REAL_SYNC_EXPIRY") == "1"
var _repeat_recovery := OS.get_environment("AGIP_WP24_REPEAT_RESTART") == "1"
var _divergent_observation := OS.get_environment("AGIP_WP24_DIVERGENT_OBSERVATION") == "1"
var _hold_generation := OS.get_environment("AGIP_WP24_HOLD_GENERATION_ACK")
var _observe_abrupt_loss := OS.get_environment("AGIP_WP24_OBSERVE_ABRUPT_LOSS") == "1"
var _frozen_choice := OS.get_environment("AGIP_WP24_FROZEN_CHOICE")
var _missing_observation := OS.get_environment("AGIP_WP24_MISSING_OBSERVATION") == "1"
var _resume_cutoff := OS.get_environment("AGIP_WP24_RESUME_CUTOFF")
var _return_edge := OS.get_environment("AGIP_WP24_RETURN_EDGE")
var _sampled_return_edge := false
var _generation_ack: NativeSessionHost.Command


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "try-recovery-writer":
		var store := ProfileStore.new()
		var opened := store.open(args[1])
		var passed := opened == ProfileStore.OpenResult.BUSY and store.open_connection_id() == 0
		print("WP24_COMPETING_WRITER ", JSON.stringify({"pid": OS.get_process_id(), "profile": args[1],
			"result": ProfileStore.OpenResult.keys()[opened], "passed": passed}))
		get_tree().quit(0 if store.close() and passed else 2)
		return
	if args.size() in [6, 7, 8, 9] and args[0] == "read-parked":
		var profile := ProfileStore.new()
		if profile.open(args[1]) != ProfileStore.OpenResult.OPENED:
			get_tree().quit(2)
			return
		var saved := _parked_evidence(profile, StringName(args[2]), args[3].to_int(), args[4].to_int(), args[5].to_int())
		print("WP24_PARKED_ADMISSION ", JSON.stringify(saved))
		var passed := not saved.is_empty()
		if passed and args.size() >= 7:
			passed = await _check_cold_world(profile, saved, args[6], args[7] if args.size() >= 8 else "")
		if passed and args.size() == 9:
			passed = _check_cold_parked_earnings(profile, args[8])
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
	if args.size() == 4 and args[0] == "read-recovery-generation":
		get_tree().quit(0 if _read_recovery_generation(args[1], StringName(args[2]), args[3].to_int()) else 2)
		return
	if args.size() == 3 and args[0] == "read-generation-process-loss":
		var generation := args[2].to_int()
		var passed := generation > 1 and await _recover_from_preparation(args[1], "", generation)
		get_tree().quit(0 if passed else 2)
		return
	if args.size() == 7 and args[0] == "read-process-loss":
		get_tree().quit(0 if await _read_process_loss(args) else 2)
		return
	if ((args.size() == 9 and args[0] == "reopen-parked-listener")
			or (args.size() == 4 and args[0] == "reopen-original-listener")):
		get_tree().quit(0 if await _reopen_parked_listener(args) else 2)
		return
	await super._run()


func _check_cold_world(profile: ProfileStore, saved: Dictionary, guest: String, request: String) -> bool:
	var identity := await _cold_identity(profile)
	if identity == null:
		return false
	var head := profile.checkpoint()
	var catalog := SoloStarterRun.DISPLAY_NAMES.compile()
	var run: StringName = saved["run"]
	var key := identity.signing_key()
	var host_pin := identity.certificate_fingerprint()
	var observed: SharedRecoveryFrame
	if not request.is_empty():
		var frame := NativeSessionFrame.new()
		frame.kind = NativeSessionFrame.Kind.RELIABLE
		frame.payload = request.hex_decode()
		var wire := ReplicationMessage.read(frame)
		if wire == null or wire.kind != ReplicationMessage.Kind.RUN_RECOVERY:
			return false
		observed = SharedRecoveryFrame.read(wire.body, run)
		if observed == null or observed.stage != SharedRecoveryFrame.Stage.REQUEST or observed.tick <= 0:
			return false
	var started := Time.get_ticks_usec()
	var recovered := SharedStarterOpening.verify_parked_replay(profile, catalog, run, guest, key,
		saved["generation"], saved["epoch"], saved["through"], observed, host_pin)
	if _park_after_tick > 0:
		print("WP24_PARKED_REPLAY_TIMING ", JSON.stringify({"run": run, "ticks": saved["through"],
			"elapsed_usec": Time.get_ticks_usec() - started, "matches": recovered == saved.get("world")}))
	var wrong_guest := SharedStarterOpening.verify_parked_replay(profile, catalog, run, profile.identity(), key,
		saved["generation"], saved["epoch"], saved["through"], null, host_pin)
	var wrong_publication_refused := true
	if observed != null:
		var wrong := SharedRecoveryFrame.publication(observed.epoch, observed.tick, observed.baseline,
			"changed view".to_utf8_buffer())
		wrong_publication_refused = SharedStarterOpening.verify_parked_replay(profile, catalog, run, guest, key,
			saved["generation"], saved["epoch"], saved["through"], wrong, host_pin).is_empty()
		print("WP24_PARKED_PUBLICATION ", JSON.stringify({"run": run, "key": observed.publication_key(),
			"publications": saved.get("publications", 0), "changed_digest_refused": wrong_publication_refused,
			"replay_matches": not recovered.is_empty()}))
	var wrong_pin_refused := true
	if saved.has("guest_reclaim"):
		var wrong_pin := host_pin.duplicate()
		wrong_pin[0] ^= 1
		wrong_pin_refused = SharedStarterOpening.verify_parked_replay(profile, catalog, run, guest, key,
			saved["generation"], saved["epoch"], saved["through"], observed, wrong_pin).is_empty()
		print("WP24_PARKED_RECLAIM ", JSON.stringify({"run": run, "verified": not recovered.is_empty(),
			"wrong_host_refused": wrong_pin_refused, "wrong_guest_refused": wrong_guest.is_empty()}))
	var unchanged := profile.checkpoint() == head
	print("WP24_PARKED_WORLD ", JSON.stringify({"run": run, "digest": recovered,
		"matches": not recovered.is_empty() and saved.get("world") == recovered,
		"wrong_guest_refused": wrong_guest.is_empty(), "unchanged": unchanged}))
	print("WP24_PARKED_INTERVAL_COLD ", JSON.stringify(_publication_interval(profile, saved)))
	return (not recovered.is_empty() and saved.get("world") == recovered and wrong_guest.is_empty()
		and unchanged and wrong_publication_refused and wrong_pin_refused)


func _cold_identity(profile: ProfileStore) -> ProfileLocalIdentity:
	var protector := ProfileWindowsProtection.new(get_tree())
	var custody := ProfileIdentityCustody.bind(profile, protector.protect, protector.unprotect)
	return await custody.open_identity(0, 0, false) if custody != null else null


func _reopen_parked_listener(args: PackedStringArray) -> bool:
	if _normal_recovery and args[0] == "reopen-original-listener":
		return await _recover_from_preparation(args[1], args[3])
	var profile := ProfileStore.new()
	if profile.open(args[1]) != ProfileStore.OpenResult.OPENED:
		return false
	if args[0] == "reopen-original-listener":
		var run := StringName(SharedRunInterruption.unfinished_original_run(profile))
		var retained := SharedAdmissionSuffix.latest_parked_listener(profile, run)
		if retained.is_empty():
			print("WP24_COLD_ADMISSION_FAILURE retained listener")
			profile.close()
			return false
		return await _serve_parked_listener(profile, retained, args[2], args[3], true)
	var cut := {"run": StringName(args[2]), "generation": args[4].to_int(), "epoch": args[5].to_int(),
		"tick": args[6].to_int(), "address": "127.0.0.1", "port": args[7].to_int()}
	return await _serve_parked_listener(profile, cut, args[3], args[8], false)


func _recover_from_preparation(identity: String, folder: String, interrupted_generation := 0) -> bool:
	_app = SHELL.instantiate()
	get_tree().root.add_child(_app)
	await get_tree().process_frame
	_app.get_node("%ProfileName").text = identity
	_press(_app.get_node("%OpenProfile"))
	var profile: ProfileStore = _app._profile
	if profile == null:
		return false
	var opening := profile.latest_ordinary_session()
	var run := StringName(SharedRunInterruption.unfinished_original_run(profile))
	if run.is_empty():
		return false
	if interrupted_generation > 0:
		return await _reopen_generation_process_loss(profile, run, interrupted_generation)
	if _real_expiry:
		return await _reopen_expired_preparation(profile, run)
	_panel = _app.get_node("PrivateRoom")
	var started := Time.get_ticks_msec()
	_press(_app.get_node("%PrepareIdentity"))
	# The saved run may need a long replay before the original listener can open.
	var preparation_done := await _until(func() -> bool:
		return _panel._cold_room != null or _app._local_identity != null, RunRecoveryWindow.RETURN_MSEC)
	if not preparation_done or _panel._cold_room == null:
		print("WP24_PREPARATION_RECOVERY_FAILURE ", _app._status.text)
		return false
	var ready_msec := Time.get_ticks_msec() - started
	var room := _panel._cold_room
	if (_app._layout.visible or not _panel.visible or room._run != run
			or room._authority.close_tick() or room._authority.next_tick() != room._tick + 1):
		return false
	if _park_after_tick > 0:
		print("WP24_LATE_PREPARATION ", JSON.stringify({"run": run, "tick": room._tick,
			"generation": room._generation, "ready_msec": ready_msec,
			"world": room._authority.closed_shared_replay_witness(),
			"combatants": room._authority.closed_shared_combatant_ledgers()}))
	if _wait_out_sync:
		return await _hold_sync_until_expiry(profile, room)
	if _divergent_observation or _missing_observation:
		return await _verify_competing_observation(profile, room, folder)
	if not _return_edge.is_empty():
		if not _schedule_return_proof(room):
			return false
		if _return_edge == "after":
			return await _observe_expired_return_proof(profile, room)
	if not _hold_generation.is_empty():
		if not await _release_generation_ack(room, folder):
			return false
		if _hold_generation == "late":
			return await _read_expired_generation(profile, room)
	var recovery_limit := RunRecoveryWindow.RETURN_MSEC + RunRecoveryWindow.SYNC_MSEC
	var recovery_done := await _until(func() -> bool: return _panel._cold_room == null, recovery_limit)
	if not recovery_done or not _visible_play():
		print("WP24_PREPARATION_RECOVERY_FAILURE ", _panel._status.text)
		return false
	_play = _panel._play
	if (_play._authority != room._authority or _panel.game_generation() != room._generation + 1
			or profile.latest_ordinary_session().id != opening.id):
		return false
	var link_generation := _panel.game_generation()
	var movement_done := folder.path_join(_resumed_movement_marker(link_generation))
	if _resume_cutoff.is_empty():
		if not await _until(func() -> bool: return FileAccess.file_exists(movement_done), 6000):
			return false
	elif not await _coordinate_cutoff_host(room, folder):
		return false
	if _frozen_choice == "recover" and not await _consume_frozen_choice(room._authority, folder):
		return false
	if _repeat_recovery and link_generation == 2:
		return await _park_again(profile, room, folder)
	var clock_tick := room._authority.next_tick() - 1
	var ack := room._authority.movement_acknowledgement(SharedStarterOpening.GUEST)
	print("WP24_NORMAL_COLD_DRAINING")
	_press(_play._end)
	if not await _until(_back_at_preparation, 8500):
		return false
	var settled := profile.latest_ordinary_session()
	var passed := settled.status == ProfileStore.CommitResult.COMMITTED and settled.id == opening.id.trim_suffix("/open") + "/settled"
	print("WP24_PREPARATION_HOST ", JSON.stringify({"pid": OS.get_process_id(), "run": run, "generation": link_generation,
		"before": room._tick, "tick": clock_tick, "ack": ack, "baseline": room._baseline.frontier.baseline,
		"opening": opening.id, "settlement": settled.id, "passed": passed}))
	_app.queue_free()
	await get_tree().process_frame
	return passed and profile.open_connection_id() == 0


func _release_generation_ack(room: SharedStarterOpening.ParkedRoom, folder: String) -> bool:
	if not await _until(func() -> bool: return room._offered_generation > 0, 18000):
		print("WP24_GENERATION_CUTOFF_FAILURE wait for the original generation offer ", _panel._status.text)
		return false
	var socket := _panel._entry.host_socket()
	var window := room._return_window
	if socket == null or window == null or window._sync_due <= 0 or _panel._cold_room != room:
		return false
	var due := window.deadline()
	var release := due + (50 if _hold_generation == "late" else -450)
	var captured := -1
	var command: NativeSessionHost.Command
	_panel.set_process(false)
	# Service the existing native link and hold only the exact generation acknowledgement.
	while Time.get_ticks_msec() < release:
		var batch := _panel._entry.poll_host()
		for entry: NativeSessionHost.Command in batch.commands:
			if command == null and room.matches_generation_ack(socket, entry):
				command = entry
				captured = Time.get_ticks_msec()
				if _hold_generation == GENERATION_PROCESS_LOSS:
					return await _arm_generation_process_loss(room, folder,
						captured - (due - RunRecoveryWindow.SYNC_MSEC))
		await get_tree().process_frame
	if command == null:
		_panel.set_process(true)
		print("WP24_GENERATION_CUTOFF_FAILURE did not receive the original generation acknowledgement")
		return false
	var elapsed := Time.get_ticks_msec() - (due - RunRecoveryWindow.SYNC_MSEC)
	var restored := _panel._start_restored_game(room, socket, command)
	var completed := Time.get_ticks_msec() - (due - RunRecoveryWindow.SYNC_MSEC)
	_panel.set_process(true)
	var passed := restored == (_hold_generation == "timely")
	print("WP24_GENERATION_CUTOFF ", JSON.stringify({"run": room._run, "mode": _hold_generation,
		"tick": room._tick, "generation": room._offered_generation, "received_msec": captured - (due - RunRecoveryWindow.SYNC_MSEC),
		"release_msec": elapsed, "completed_msec": completed, "restored": restored, "passed": passed}))
	return passed


func _arm_generation_process_loss(room: SharedStarterOpening.ParkedRoom, folder: String, received_msec: int) -> bool:
	var generation := room._offered_generation
	var state := _generation_process_state(room._profile, room._run, generation)
	if (state.is_empty() or state["tick"] != room._tick or state["common"] <= 0
			or state["ordinary"].is_empty() or not state["victory_missing"] or not state["next_missing"]
			or state["listener_available"] or _panel._play != null
			or not room._authority._detached_replay or room._authority.next_tick() != room._tick + 1):
		return _fail_recovery("reach a durable generation offer with gameplay still suspended")
	print("WP24_GENERATION_PROCESS_READY ", JSON.stringify({"pid": OS.get_process_id(), "run": room._run,
		"generation": generation, "received_msec": received_msec, "state": state}))
	# The controller stops this process before the verified acknowledgement is dispatched.
	var marker := FileAccess.open(folder.path_join(GENERATION_PROCESS_READY), FileAccess.WRITE)
	if marker == null or not marker.store_string("ready"):
		return false
	marker.close()
	await get_tree().create_timer(12.0).timeout
	return _fail_recovery("wait for the recovery process to stop")


func _reopen_generation_process_loss(profile: ProfileStore, run: StringName, generation: int) -> bool:
	_panel = _app.get_node("PrivateRoom")
	var before := _generation_process_state(profile, run, generation)
	var head := profile.checkpoint()
	var prior := SharedRunInterruption.confirmed_cut(profile, String(run))
	if before.is_empty() or head.is_empty() or before["listener_available"]:
		return false
	_press(_app.get_node("%PrepareIdentity"))
	if not await _until(func() -> bool: return _app._local_identity != null, 15000):
		return _fail_recovery("confirm the previous interruption from preparation")
	var state := _generation_process_state(profile, run, generation)
	var cut := SharedRunInterruption.confirmed_cut(profile, String(run))
	var delta: int = profile.checkpoint()["generation"] - head["generation"]
	var status: String = _app._status.text
	var passed: bool = (state == before and cut.get("reason") == SharedRunInterruption.UNPROVED_RESTART
		and cut.get("opening") == state["opening"] and delta == (1 if prior.is_empty() else 0)
		and (prior.is_empty() or cut == prior) and _app._layout.visible and not _panel.visible
		and _panel._play == null and "was interrupted. Settled progress was retained." in status)
	print("WP24_GENERATION_PROCESS_COLD ", JSON.stringify({"pid": OS.get_process_id(), "run": run,
		"generation": generation, "head_delta": delta, "cut": cut, "state": state, "status": status, "passed": passed}))
	_app.queue_free()
	await get_tree().process_frame
	return passed and profile.open_connection_id() == 0


static func _generation_process_state(profile: ProfileStore, run: StringName, generation: int) -> Dictionary:
	var operation := SharedStarterOpening.recovery_generation_operation(run, generation)
	var saved := profile.verified_frontier(operation)
	var reservation := profile.lookup_claim(operation)
	var opening := profile.latest_ordinary_session()
	if (saved.get("operation") != operation or reservation.id != operation
			or reservation.status != ProfileStore.CommitResult.COMMITTED or opening.status != ProfileStore.CommitResult.COMMITTED):
		return {}
	var ordinary := {}
	for row: Dictionary in profile.receipt_keys("ordinary/", 0, 64):
		var receipt := profile.lookup(row["operation"])
		if receipt.status != ProfileStore.CommitResult.COMMITTED:
			return {}
		ordinary[receipt.id] = receipt.digest
	var next := SharedStarterOpening.recovery_generation_operation(run, generation + 1)
	return {"tick": saved["tick"], "epoch": saved["epoch"], "reservation": reservation.digest,
		"opening": opening.id, "ordinary": ordinary, "common": profile.balance(ProfileShop.COMMON).native_at_scale(0),
		"rare": profile.balance(ProfileShop.RARE).native_at_scale(0),
		"victory_missing": profile.lookup_claim(RunVictoryPayout.receipt_id(String(run))).status == ProfileStore.CommitResult.MISSING,
		"next_missing": profile.lookup_claim(next).status == ProfileStore.CommitResult.MISSING,
		"listener_available": not SharedAdmissionSuffix.latest_parked_listener(profile, run).is_empty()}


func _read_expired_generation(profile: ProfileStore, room: SharedStarterOpening.ParkedRoom) -> bool:
	print("WP24_GENERATION_EXPIRY_DRAINING")
	if not await _until(func() -> bool: return _panel.recovery_interrupted and _app._layout.visible, 8500):
		return false
	var run := String(room._run)
	var generation := room._offered_generation
	var operation := SharedStarterOpening.recovery_generation_operation(room._run, generation)
	var reserved := profile.lookup_claim(operation).status == ProfileStore.CommitResult.COMMITTED
	var cut := SharedRunInterruption.confirmed_cut(profile, run)
	var victory := profile.lookup_claim(RunVictoryPayout.receipt_id(run)).status != ProfileStore.CommitResult.MISSING
	var held := room._authority.next_tick() - 1
	var passed: bool = (reserved and held == room._tick and cut.get("tick") == held
		and cut.get("generation") == generation and _panel._play == null and room._authority._detached_replay and not victory)
	print("WP24_GENERATION_EXPIRED_HOST ", JSON.stringify({"run": run, "held": held,
		"generation": generation, "reserved": reserved, "victory": victory, "passed": passed}))
	_app.queue_free()
	await get_tree().process_frame
	return passed and profile.open_connection_id() == 0


func _schedule_return_proof(room: SharedStarterOpening.ParkedRoom) -> bool:
	var socket := _panel._entry._host
	var window := room._return_window
	if socket == null or window == null or window._sync_due != 0 or not socket._before_reclaim.is_valid():
		return false
	var confirm := socket._before_reclaim
	var due := window.deadline()
	var target := due + (1 if _return_edge == "after" else 0)
	var origin := due - RunRecoveryWindow.RETURN_MSEC
	print("WP24_RETURN_EDGE_ARMED ", JSON.stringify({"remaining_msec": due - Time.get_ticks_msec(),
		"run": room._run, "mode": _return_edge}))
	# Only a real proof reaching the ordinary callback can use this witness.
	# Early proofs retry with the same retained deadline.
	socket._before_reclaim = func() -> bool:
		var remaining := target - Time.get_ticks_msec()
		if remaining > 2300:
			print("WP24_RETURN_EDGE_EARLY_RETRY")
			return false
		if _sampled_return_edge:
			return false
		if remaining > 24:
			OS.delay_msec(remaining - 24)
		var launch_usec := target * 1000
		while Time.get_ticks_usec() < launch_usec:
			pass
		var dispatched_usec := Time.get_ticks_usec()
		var accepted: bool = confirm.call()
		var checked := window._sync_due - RunRecoveryWindow.SYNC_MSEC if accepted else window._last_sample
		_sampled_return_edge = true
		socket._before_reclaim = confirm
		@warning_ignore("integer_division")
		var dispatched := dispatched_usec / 1000
		print("WP24_RETURN_EDGE_HOST ", JSON.stringify({"run": room._run, "tick": room._tick,
			"mode": _return_edge, "dispatch_msec": dispatched - origin, "checked_msec": checked - origin,
			"dispatch_offset_usec": dispatched_usec - launch_usec,
			"accepted": accepted, "fenced": room._fenced, "generation": room._generation}))
		return accepted
	return true


func _observe_expired_return_proof(profile: ProfileStore, room: SharedStarterOpening.ParkedRoom) -> bool:
	print("WP24_RETURN_EDGE_DRAINING")
	if not await _until(func() -> bool: return _panel.recovery_interrupted and _app._layout.visible, 20000):
		return false
	var run := String(room._run)
	var cut := SharedRunInterruption.confirmed_cut(profile, run)
	var reserved := profile.lookup_claim(SharedStarterOpening.recovery_generation_operation(room._run,
		room._generation + 1)).status != ProfileStore.CommitResult.MISSING
	var victory := profile.lookup_claim(RunVictoryPayout.receipt_id(run)).status != ProfileStore.CommitResult.MISSING
	var passed: bool = (_sampled_return_edge and room._return_window._expired
		and not room._fenced and not reserved and not victory and room._baseline == null
		and cut.get("tick") == room._tick and cut.get("generation") == room._generation
		and room._authority.next_tick() - 1 == room._tick and _panel._play == null)
	print("WP24_RETURN_EDGE_EXPIRED ", JSON.stringify({"run": run, "generation": room._generation,
		"held": room._tick, "cut": cut, "reserved": reserved, "victory": victory, "passed": passed}))
	_app.queue_free()
	await get_tree().process_frame
	return passed and profile.open_connection_id() == 0


func _coordinate_cutoff_host(room: SharedStarterOpening.ParkedRoom, folder: String) -> bool:
	# Keep the recovery link live while isolating the delayed guest dispatch from combat.
	_play.set_physics_process(false)
	var tick := room._authority.next_tick() - 1
	var marker := folder.path_join(CUTOFF_RESULT)
	var received := await _until(func() -> bool:
		return FileAccess.file_exists(marker) and not FileAccess.get_file_as_string(marker).is_empty(), 36000)
	var result := FileAccess.get_file_as_string(marker) if received else ""
	var passed := (result == _resume_cutoff and tick == room._authority.next_tick() - 1
		and room._tick <= tick and _panel.game_generation() == room._generation + 1)
	print("WP24_RESUME_CUTOFF_HOST ", JSON.stringify({"run": room._run, "mode": _resume_cutoff,
		"sealed": room._tick, "held": tick, "generation": _panel.game_generation(), "passed": passed}))
	_play.set_physics_process(true)
	if not passed:
		return false
	if _resume_cutoff == "after":
		return true
	var motion := folder.path_join(_resumed_movement_marker(_panel.game_generation()))
	return await _until(func() -> bool: return FileAccess.file_exists(motion), 6000)


func _park_again(profile: ProfileStore, room: SharedStarterOpening.ParkedRoom, folder: String) -> bool:
	var tick := room._authority.next_tick() - 1
	var generation := _panel.game_generation()
	var epoch := _play._view.epoch
	print("WP24_SECOND_PARK_START ", JSON.stringify({"run": room._run, "pid": OS.get_process_id(),
		"generation": generation, "before_recovery": room._tick, "tick": tick,
		"guest_ack": room._authority.movement_acknowledgement(SharedStarterOpening.GUEST)}))
	if tick <= room._tick or not _panel._begin_link_recovery(true):
		return false
	_panel._next_recovery_attempt = Time.get_ticks_msec() + 45000
	if not await _until(func() -> bool: return _play._parked_admission_saved, 10000):
		return _fail_recovery("retain a second parked cut")
	var saved := _parked_evidence(profile, room._run, generation, epoch, tick)
	var latest := SharedAdmissionSuffix.latest_parked_listener(profile, room._run)
	var opening_proof: bool = (not saved.is_empty() and saved["first"] == 0 and latest.get("generation") == generation
		and latest.get("tick") == tick and saved.get("combatants") == room._authority.closed_shared_combatant_ledgers())
	print("WP24_SECOND_PARK ", JSON.stringify({"pid": OS.get_process_id(), "run": room._run,
		"generation": generation, "epoch": epoch, "tick": tick, "first": saved.get("first", -1),
		"publications": saved.get("publications", 0), "reward_offers": saved.get("reward_offers", 0),
		"reward_results": saved.get("reward_results", 0), "opening_proof": opening_proof,
		"held": room._authority.next_tick() - 1}))
	var marker := FileAccess.open(folder.path_join(SECOND_PARK_READY), FileAccess.WRITE)
	if marker == null or not marker.store_string("ready"):
		return false
	marker.close()
	await get_tree().create_timer(15.0).timeout
	return _fail_recovery("wait for the owned fresh host process to terminate")


func _hold_sync_until_expiry(profile: ProfileStore, room: SharedStarterOpening.ParkedRoom) -> bool:
	var window := room._return_window
	if not await _until(func() -> bool: return window._sync_due > 0, 12000):
		print("WP24_SYNC_CUTOFF_FAILURE authenticate before the hold ", _panel._status.text)
		return false
	if room._offered_generation != 0 or _panel._cold_room != room:
		print("WP24_SYNC_CUTOFF_FAILURE recovery advanced before the hold")
		return false
	_panel.set_process(false)
	# Keep the authenticated socket serviced while the application waits to
	# consume the recovery exchange. The real guest clock keeps running.
	var parked_commands := 0
	var stop_after := window.deadline() + 2000
	while Time.get_ticks_msec() <= stop_after:
		var batch := _panel._entry.poll_host()
		for command: NativeSessionHost.Command in batch.commands:
			var wire := ReplicationMessage.read(command.frame)
			if wire != null and wire.kind == ReplicationMessage.Kind.RUN_RECOVERY:
				parked_commands += 1
		await get_tree().process_frame
	print("WP24_SYNC_CUTOFF_DRAINING")
	_panel.set_process(true)
	if not await _until(func() -> bool: return _panel.recovery_interrupted and _app._layout.visible, 8500):
		print("WP24_SYNC_CUTOFF_FAILURE settle the expired synchronization ", _panel._status.text)
		return false
	var operation := SharedStarterOpening.recovery_generation_operation(room._run, room._generation + 1)
	var reserved := profile.lookup_claim(operation).status != ProfileStore.CommitResult.MISSING
	var interrupted := SharedRunInterruption.confirmed_cut(profile, String(room._run))
	var held := room._authority.next_tick() - 1
	var passed: bool = (not reserved and held == room._tick and not interrupted.is_empty()
		and (parked_commands > 0 or room._baseline != null))
	print("WP24_SYNC_EXPIRED_HOST ", JSON.stringify({"run": room._run, "pid": OS.get_process_id(),
		"generation": room._generation, "sealed_tick": room._tick, "held": held, "reserved": reserved,
		"commands": parked_commands, "passed": passed}))
	_app.queue_free()
	await get_tree().process_frame
	return passed and profile.open_connection_id() == 0


func _verify_competing_observation(profile: ProfileStore, room: SharedStarterOpening.ParkedRoom, folder: String) -> bool:
	var before := profile.balance(ProfileShop.COMMON)
	var outbox := profile.pending_grants().size()
	var marker := FileAccess.open(folder.path_join(PARTITION_OWNED), FileAccess.WRITE)
	if marker == null or not marker.store_string(str(OS.get_process_id())):
		return false
	marker.close()
	var window := room._return_window
	if not await _until(func() -> bool: return room._fenced and window._sync_due > 0, 16000):
		print("WP24_PARTITION_FAILURE authenticate the original guest ", _panel._status.text)
		return false
	var observations: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(PARTITION_OBSERVATION)))
	if not observations is Dictionary or observations.get("missing", false) != _missing_observation:
		return false
	var matched := false
	for publication: SharedRecoveryFrame in room._published:
		if not _missing_observation and publication.publication_key() == observations.get("altered"):
			return false
		matched = matched or publication.publication_key() == observations.get("original")
	if not matched:
		return false
	# The normal room keeps processing the rejected request, then drains on expiry.
	print("WP24_PARTITION_WAITING_FOR_CUTOFF")
	if not await _until(func() -> bool: return _panel.recovery_interrupted and _app._layout.visible, 38000):
		print("WP24_PARTITION_FAILURE settle the original room ", _panel._status.text)
		return false
	var cut := SharedRunInterruption.confirmed_cut(profile, String(room._run))
	var operation := SharedStarterOpening.recovery_generation_operation(room._run, room._generation + 1)
	var reserved := profile.lookup_claim(operation).status != ProfileStore.CommitResult.MISSING
	var victory := profile.lookup_claim(RunVictoryPayout.receipt_id(String(room._run))).status
	var held := room._authority.next_tick() - 1
	var passed: bool = (not cut.is_empty() and cut.get("tick") == room._tick and held == room._tick
		and room._baseline == null and not reserved and victory == ProfileStore.CommitResult.MISSING
		and profile.balance(ProfileShop.COMMON).compare(before) == 0 and profile.pending_grants().size() == outbox)
	print("WP24_PARTITION_HOST ", JSON.stringify({"run": room._run, "pid": OS.get_process_id(),
		"generation": room._generation, "sealed_tick": room._tick, "held": held, "reserved": reserved,
		"baseline_issued": room._baseline != null, "outbox": outbox, "missing_observation": _missing_observation, "passed": passed}))
	_app.queue_free()
	await get_tree().process_frame
	return passed and profile.open_connection_id() == 0


func _reopen_expired_preparation(profile: ProfileStore, run: StringName) -> bool:
	var sealed := SharedAdmissionSuffix.latest_parked_listener(profile, run)
	if sealed.is_empty():
		return false
	_panel = _app.get_node("PrivateRoom")
	_press(_app.get_node("%PrepareIdentity"))
	if not await _until(func() -> bool: return _app._local_identity != null, 12000):
		return false
	var operation := SharedStarterOpening.recovery_generation_operation(run, sealed["generation"] + 1)
	var reserved := profile.lookup_claim(operation).status != ProfileStore.CommitResult.MISSING
	var interruption := SharedRunInterruption.confirmed_cut(profile, String(run))
	var passed: bool = (_app._layout.visible and not _panel.draining() and not reserved
		and not interruption.is_empty() and "interrupted" in _app._status.text)
	print("WP24_EXPIRED_PREPARATION ", JSON.stringify({"pid": OS.get_process_id(), "run": run,
		"retained_tick": sealed["tick"], "generation_reserved": reserved, "passed": passed}))
	_app.queue_free()
	await get_tree().process_frame
	return passed and profile.open_connection_id() == 0


func _serve_parked_listener(profile: ProfileStore, cut: Dictionary, guest: String, folder: String,
		retained_endpoint: bool) -> bool:
	var original := await _cold_identity(profile)
	var run: StringName = cut["run"]
	var generation: int = cut["generation"]
	var epoch: int = cut["epoch"]
	var tick: int = cut["tick"]
	var catalog := SoloStarterRun.DISPLAY_NAMES.compile()
	var head := profile.checkpoint()
	var retained := SharedAdmissionSuffix.read_parked(profile, run, generation, epoch, tick)
	var timed := SharedAdmissionSuffix.parked_payload(retained).has("return_deadline")
	var clock: RecoveryElapsedClock
	var unwitnessed_refused := false
	if timed:
		unwitnessed_refused = SharedStarterOpening.prepare_parked_room(profile, catalog, run, guest, original,
			generation, epoch, tick) == null
		clock = await RecoveryElapsedClock.observe(get_tree())
	var room := SharedStarterOpening.prepare_parked_room(profile, catalog, run, guest, original,
		generation, epoch, tick, clock)
	if room == null or profile.checkpoint() != head:
		print("WP24_COLD_ADMISSION_FAILURE opening proof")
		profile.close()
		return false
	var authority_held := not room._authority.close_tick() and room._authority.next_tick() == tick + 1
	var remaining := room._return_window.deadline() - Time.get_ticks_msec() if room._return_window != null else 0
	var alternate := SharedStarterOpening.prepare_parked_room(profile, catalog, run, guest, original,
		generation, epoch, tick, clock) if _cold_sync else null
	if _cold_sync and (alternate == null or profile.checkpoint() != head):
		profile.close()
		return false
	var socket := NativeSessionHost.new(room.admission, generation, PrivateCooperativeEntry.ADMISSION_MSEC)
	if socket.listen(cut["address"], cut["port"], original.signing_key(), original.certificate(), room.confirm_reclaim) != OK:
		print("WP24_COLD_ADMISSION_FAILURE listener")
		profile.close()
		return false
	var guest_ready := folder.path_join(COLD_GUEST_READY)
	var host_ready := folder.path_join(COLD_REQUEST_MATCHED)
	var requests: Array[NativeSessionHost.Command] = []
	var matched := await _until(func() -> bool:
		var batch := socket.pump()
		for command: NativeSessionHost.Command in batch.commands:
			if room.matches_request(_cold_recovery_frame(command, run)):
				requests.append(command)
		return not requests.is_empty(), 16000)
	var request: SharedRecoveryFrame = _cold_recovery_frame(requests[0], run) if matched else null
	var synchronized := false
	if matched and _cold_sync:
		synchronized = await _synchronize_parked_listener(socket, room, requests[0], request, run)
		matched = synchronized
	var received := false
	if matched:
		var marker := FileAccess.open(host_ready, FileAccess.WRITE)
		if marker != null:
			marker.store_string("ready")
			marker.close()
			received = await _until(func() -> bool: return FileAccess.file_exists(guest_ready), 5000)
	if received and _cold_activation:
		received = await _exercise_resumed_authority(socket, room, folder)
	print("WP24_COLD_ADMISSION_DRAINING")
	socket.request_close()
	var drained := await _until(func() -> bool:
		socket.pump()
		return not socket.is_open(), 2000)
	var interval := _publication_interval(profile, {"run": run, "generation": generation,
		"epoch": epoch, "through": tick})
	var reused := SharedStarterOpening.reopen_parked_admission(profile, catalog, run, guest, original,
		generation, epoch, tick, clock)
	var hidden := SharedAdmissionSuffix.latest_parked_listener(profile, run).is_empty()
	var second_owner_refused := alternate != null and not alternate.confirm_reclaim()
	var passed: bool = (received and drained and authority_held and not interval["closed"]
		and not interval["digest"].is_empty() and reused == null and (not retained_endpoint or hidden)
		and (not _cold_sync or second_owner_refused) and (not timed or unwitnessed_refused))
	print("WP24_COLD_ADMISSION ", JSON.stringify({"pid": OS.get_process_id(), "run": run, "generation": generation,
		"tick": tick, "observed": request.tick if request != null else 0, "passed": passed,
		"fence": interval["digest"], "duplicate_refused": reused == null, "authority_held": authority_held,
		"synchronized": synchronized, "second_owner_refused": second_owner_refused,
		"retained_deadline": timed, "remaining_msec": remaining, "unwitnessed_refused": unwitnessed_refused,
		"retained_endpoint": retained_endpoint, "retained_cut_refused_after_return": hidden}))
	return profile.close() and passed


func _synchronize_parked_listener(socket: NativeSessionHost, room: SharedStarterOpening.ParkedRoom,
		command: NativeSessionHost.Command, request: SharedRecoveryFrame, run: StringName) -> bool:
	var wrong := SharedRecoveryFrame.publication(request.epoch, request.tick, request.baseline,
		"changed observed view".to_utf8_buffer())
	wrong.stage = SharedRecoveryFrame.Stage.REQUEST
	if room.baseline_for(wrong) != null:
		return false
	var baseline := room.baseline_for(request)
	if baseline == null or not socket.controls_command(command):
		return false
	wrong = SharedRecoveryFrame.publication(baseline.frontier.epoch, baseline.frontier.tick, baseline.frontier.baseline,
		"changed ready view".to_utf8_buffer())
	wrong.stage = SharedRecoveryFrame.Stage.READY
	if room.matches_ready(wrong):
		return false
	if _cold_generation:
		var head := room._profile.checkpoint()
		var changed := NativeSessionHost.Command.new()
		changed.connection = command.connection
		changed.seat = command.seat
		var packet := NativeSessionFrame.pack(NativeSessionFrame.Kind.RELIABLE, command.frame.generation,
			command.frame.sequence, wrong.packet(SharedRecoveryFrame.Stage.READY, run))
		changed.frame = NativeSessionFrame.read(packet, NativeSessionFrame.channel(NativeSessionFrame.Kind.RELIABLE))
		if (not socket.controls_command(changed) or room.confirm_next_generation(socket, changed) != 0
				or room.confirm_next_generation(socket, command) != 0 or room._profile.checkpoint() != head):
			return false
	var connection := command.connection
	for index: int in baseline.packets.size():
		if socket.send(connection, NativeSessionFrame.Kind.RELIABLE, index + 1, baseline.packets[index]) != OK:
			return false
	var ready_commands: Array[NativeSessionHost.Command] = []
	var ready := await _until(func() -> bool:
		for emitted: NativeSessionHost.Command in socket.pump().commands:
			if emitted.connection == connection and room.matches_ready(_cold_recovery_frame(emitted, run)):
				if _cold_generation and not _verify_generation_receipt(socket, room, emitted, run):
					return false
				ready_commands.append(emitted)
				return true
		return false, 8000)
	if ready and _cold_handoff:
		ready = await _check_generation_handoff(socket, room, ready_commands[0], baseline.packets.size() + 1, run)
	if ready:
		print("WP24_COLD_BASELINE ", JSON.stringify({"run": run, "tick": baseline.frontier.tick,
			"baseline": baseline.frontier.baseline, "packets": baseline.packets.size()}))
	return ready


func _check_generation_handoff(socket: NativeSessionHost, room: SharedStarterOpening.ParkedRoom,
		ready: NativeSessionHost.Command, sequence: int, run: StringName) -> bool:
	if (not room.offer_next_generation(socket, ready, sequence) or socket.controls_command(ready)
			or room.matches_generation_ack(socket, ready)):
		return false
	var acknowledgements: Array[NativeSessionHost.Command] = []
	if not await _until(func() -> bool:
		for command: NativeSessionHost.Command in socket.pump().commands:
			if room.matches_generation_ack(socket, command):
				acknowledgements.append(command)
				return true
		return false, 8000):
		return false
	var acknowledged := acknowledgements[0]
	_generation_ack = acknowledged
	var frame := _cold_recovery_frame(acknowledged, run)
	print("WP24_GENERATION_ACK ", JSON.stringify({"run": run, "generation": acknowledged.frame.generation,
		"ready": frame.publication_key(), "old_refused": true}))
	return true


func _exercise_resumed_authority(socket: NativeSessionHost, room: SharedStarterOpening.ParkedRoom,
		folder: String) -> bool:
	var profile := room._profile
	var opening := profile.latest_ordinary_session()
	var before := profile.checkpoint()
	var authority := room.activate_authority(socket, _generation_ack)
	if authority == null or profile.checkpoint() != before or room.activate_authority(socket, _generation_ack) != null:
		return false
	var frontier := room._baseline.frontier
	var seat := SharedStarterOpening.GUEST
	var link_generation := _generation_ack.frame.generation
	var connection := _generation_ack.connection
	var bridge := HostMovementBridge.new(authority, true)
	if not bridge.bind(_generation_ack.seat, connection, link_generation, room._run, frontier.epoch,
			authority.world_scope(seat), seat, frontier.baseline):
		return false
	var serial := 2
	var sequence := room._baseline.packets.size() + 2
	var movement := authority.movement_state(seat, frontier.baseline, 1)
	if (movement == null or socket.send(connection, NativeSessionFrame.Kind.RELIABLE, sequence,
			frontier.packet(SharedRecoveryFrame.Stage.RESUME, room._run)) != OK):
		return false
	if not await _until(func() -> bool:
		for command: NativeSessionHost.Command in socket.pump().commands:
			if socket.controls_command(command) and bridge.submit(authority, command) == RunAuthority.Admission.QUEUED:
				return true
		return false, 6000):
		return false
	if not authority.close_tick() or authority.next_tick() != frontier.tick + 2:
		return false
	var view := authority.view_for(seat)
	var sample := room._baseline.movement.sample(view, serial)
	if (sample == null or sample.snapshot.acknowledged <= movement.acknowledged
			or not _send_resumed_view(socket, connection, sequence + 1, authority, view, sample)):
		return false
	if not await _until(func() -> bool:
		socket.pump()
		return FileAccess.file_exists(folder.path_join(COLD_ACTIVE_DONE)), 6000):
		return false
	if not authority.settle_orderly_quit():
		return false
	var settled := profile.latest_ordinary_session()
	if (settled.status != ProfileStore.CommitResult.COMMITTED
			or settled.id != opening.id.trim_suffix("/open") + "/settled"):
		return false
	print("WP24_ACTIVE_HOST ", JSON.stringify({"run": room._run, "generation": link_generation,
		"before": frontier.tick, "tick": sample.snapshot.tick, "ack": sample.snapshot.acknowledged,
		"opening": opening.id, "settlement": settled.id, "passed": true}))
	return true


static func _send_resumed_view(socket: NativeSessionHost, connection: int, sequence: int,
		authority: StarterEncounter, view: StarterEncounter.View, sample: StarterRecipientMovement.Sample) -> bool:
	var packed := RecipientView.pack_encounter(view, sample.snapshot, view.realm,
		authority.party_statuses(), authority.recipient_exploration(SharedStarterOpening.GUEST))
	if sample.baseline != null:
		var serial := sample.snapshot.serial
		var packets := sample.baseline.envelopes(serial) + ReplicationChunks.split(ReplicationMessage.Kind.VIEW, serial, packed)
		for index: int in packets.size():
			if socket.send(connection, NativeSessionFrame.Kind.RELIABLE, sequence + index, packets[index]) != OK:
				return false
		return not packets.is_empty()
	var paired := RecipientView.pack_room_state(sample.snapshot, packed)
	if not paired.is_empty():
		return socket.send(connection, NativeSessionFrame.Kind.SEQUENCED, 1, paired) == OK
	return (socket.send(connection, NativeSessionFrame.Kind.SEQUENCED, 1,
			ReplicationMessage.pack(ReplicationMessage.Kind.STATE, sample.snapshot.pack())) == OK
		and socket.send(connection, NativeSessionFrame.Kind.SEQUENCED, 2,
			ReplicationMessage.pack(ReplicationMessage.Kind.VIEW_STATE, packed)) == OK)


static func _verify_generation_receipt(socket: NativeSessionHost, room: SharedStarterOpening.ParkedRoom,
		command: NativeSessionHost.Command, run: StringName) -> bool:
	var profile := room._profile
	var next := command.frame.generation + 1
	var operation := SharedStarterOpening.recovery_generation_operation(run, next)
	var before := profile.checkpoint()
	if not ProfileStore._query(profile._db,
			"CREATE TEMP TRIGGER refuse_generation BEFORE INSERT ON main.receipts "
			+ "WHEN NEW.operation LIKE 'host-restart-generation/%' "
			+ "BEGIN SELECT RAISE(ABORT, 'Recovery generation refused'); END"):
		return false
	print("WP24_GENERATION_REFUSAL_ARMED")
	var refused := room.confirm_next_generation(socket, command) == 0
	var lifted := ProfileStore._query(profile._db, "DROP TRIGGER temp.refuse_generation")
	if (not refused or not lifted or profile.checkpoint() != before
			or profile.lookup_claim(operation).status != ProfileStore.CommitResult.MISSING):
		return false
	if room.confirm_next_generation(socket, command) != next:
		return false
	var confirmed := profile.checkpoint()
	var saved := profile.verified_frontier(operation)
	if (saved.get("operation") != operation or confirmed.get("generation") != before.get("generation") + 1
			or room.confirm_next_generation(socket, command) != next or profile.checkpoint() != confirmed):
		return false
	print("WP24_RECOVERY_GENERATION ", JSON.stringify({"operation": operation, "generation": next,
		"tick": saved["tick"], "ready": _cold_recovery_frame(command, run).publication_key(),
		"digest": ProfileMutation.sha256(saved["image"]), "storage_refused": true, "retry_unchanged": true}))
	return true


static func _read_recovery_generation(identity: String, run: StringName, generation: int) -> bool:
	var profile := ProfileStore.new()
	if profile.open(identity) != ProfileStore.OpenResult.OPENED:
		return false
	var operation := SharedStarterOpening.recovery_generation_operation(run, generation)
	var saved := profile.verified_frontier(operation)
	var receipt := profile.lookup_claim(operation)
	if (saved.get("operation") != operation or receipt.id != operation
			or profile.sole_committed_claim(receipt) != operation):
		profile.close()
		return false
	var image: Variant = bytes_to_var(saved["image"])
	var cut := SharedAdmissionSuffix.parked_operation(run, generation - 1, saved["epoch"], saved["tick"])
	if (not image is Array or image.size() != 7 or image.slice(0, 5) != [1, run, generation - 1, generation, cut]
			or not image[5] is String or not image[6] is Array or image[6].size() != 6):
		profile.close()
		return false
	var binding := profile.grant_binding(String(run), image[6][3])
	var passed: bool = binding != null and image[6] == binding.fields()
	print("WP24_COLD_GENERATION ", JSON.stringify({"operation": operation, "generation": generation,
		"tick": saved["tick"], "ready": image[5], "digest": ProfileMutation.sha256(saved["image"]), "passed": passed}))
	return profile.close() and passed


static func _cold_recovery_frame(command: NativeSessionHost.Command, run: StringName) -> SharedRecoveryFrame:
	if command.frame.kind != NativeSessionFrame.Kind.RELIABLE:
		return null
	var wire := ReplicationMessage.read(command.frame)
	return (SharedRecoveryFrame.read(wire.body, run)
		if wire != null and wire.kind == ReplicationMessage.Kind.RUN_RECOVERY else null)


static func _check_cold_parked_earnings(profile: ProfileStore, expected: String) -> bool:
	var operations: Variant = JSON.parse_string(expected)
	if not operations is Dictionary or operations.is_empty():
		return false
	for operation: String in operations:
		var receipt := profile.lookup(operation)
		if receipt.status != ProfileStore.CommitResult.COMMITTED or receipt.digest != operations[operation]:
			return false
	print("WP24_PARKED_COLD_EARNINGS ", JSON.stringify(operations))
	return true


func _read_process_loss(args: PackedStringArray) -> bool:
	_app = SHELL.instantiate()
	get_tree().root.add_child(_app)
	await get_tree().process_frame
	_app.get_node("%ProfileName").text = args[1]
	_press(_app.get_node("%OpenProfile"))
	await get_tree().process_frame
	var profile: ProfileStore = _app._profile
	var run := StringName(args[2])
	if profile == null or _app._unfinished_host_run != String(run):
		return false
	var before := profile.checkpoint()
	_press(_app.get_node("%PrepareIdentity"))
	if not await _until(func() -> bool: return _app._local_identity != null, 15000):
		return false
	var head := profile.checkpoint()
	var identity: ProfileLocalIdentity = _app._local_identity
	var key := identity.signing_key()
	var catalog := SoloStarterRun.DISPLAY_NAMES.compile()
	var old := profile.verified_frontier(String(run))
	var detached := SharedStarterOpening.rebuild_for_replay(profile, catalog, run, args[3], key)
	var parked := SharedAdmissionSuffix.read_parked(profile, run, args[4].to_int(), args[5].to_int(), args[6].to_int())
	var recovered := SharedStarterOpening.verify_parked_replay(profile, catalog, run, args[3], key,
		args[4].to_int(), args[5].to_int(), args[6].to_int(), null, identity.certificate_fingerprint())
	var sealed := (detached != null and detached.next_tick() == 1 and not detached.close_tick()
		and detached.view_for(SharedStarterOpening.HOST) == null)
	var cold := {"run": run, "issuer": ProfileGrant.fingerprint(key), "old_tick": old.get("tick", -1),
		"missing_suffix": parked.is_empty(), "refused": recovered.is_empty() and sealed,
		"unchanged": profile.checkpoint() == head,
		"head_delta": head["generation"] - before["generation"], "preparation": _app._status.text,
		"possible_exposure": ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE,
		"common": profile.balance(ProfileShop.COMMON).native_at_scale(0),
		"rare": profile.balance(ProfileShop.RARE).native_at_scale(0),
		"victory": profile.lookup_claim(RunVictoryPayout.receipt_id(String(run))).status == ProfileStore.CommitResult.COMMITTED,
		"interruption": SharedRunInterruption.confirmed_cut(profile, String(run))}
	print("WP24_CRASH_COLD ", JSON.stringify(cold))
	_app.queue_free()
	await get_tree().process_frame
	return profile.open_connection_id() == 0 and cold["refused"] and cold["missing_suffix"] and cold["unchanged"]


func _confirm_initial_reward(label: String, choice: Button) -> bool:
	if _frozen_choice.is_empty() or label != "host":
		return await super._confirm_initial_reward(label, choice)
	var offer := _play._authority.reward_offer(SharedStarterOpening.HOST, 1)
	if offer == null or offer.kind != RunRewardQueue.Kind.POWER or offer.options.is_empty():
		return false
	var original := _frozen_offer(offer)
	original["cards"] = _visible_reward_buttons()
	if not _write(FROZEN_CHOICE, JSON.stringify(original)):
		return false
	print("WP24_FROZEN_CHOICE_BEFORE ", JSON.stringify(original))
	for child: Node in _play._panel._content.get_children():
		if child is Button and child.text == "Choose later":
			_press(child)
			return not _play._panel.visible and _play._ordinals().has(1)
	return false


func _frozen_offer(offer: RunRewardQueue.Offer) -> Dictionary:
	var run := _play._binding.run_id
	var packet := SharedRewardWire.offer(run, _play._view.epoch, offer)
	return {"run": String(run), "ordinal": offer.ordinal, "earned_at": offer.earned_at,
		"digest": ProfileMutation.sha256(packet), "first": String(offer.options.keys().front())}


func _visible_reward_buttons() -> Array[String]:
	var cards: Array[String] = []
	for child: Node in _play._panel._content.get_children():
		if child is Button:
			cards.append(child.text)
	return cards


func _consume_frozen_choice(authority: StarterEncounter, folder: String) -> bool:
	_folder = folder
	var original: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(FROZEN_CHOICE)))
	var offer := authority.reward_offer(SharedStarterOpening.HOST, 1)
	if not original is Dictionary or offer == null or offer.options.is_empty():
		return _fail_recovery("read the original frozen offer")
	var restored := _frozen_offer(offer)
	if restored["digest"] != original["digest"] or restored["run"] != original["run"] or not _play._reward.visible:
		return _fail_recovery("restore the same earned options on the original profile")
	var expected_cards: Array[String] = []
	expected_cards.assign(original["cards"])
	_press(_play._reward)
	var choice := _initial_reward_card()
	if (choice == null or _play._shown_reward != 1 or _visible_reward_buttons() != expected_cards
			or not await _capture("host-frozen-choice-restored.png")):
		return _fail_recovery("render the original choice order")
	var id := StringName(restored["first"])
	var queue: RunRewardQueue = authority._seats[SharedStarterOpening.HOST].powers
	var rank_before := queue.rank(id)
	_press(choice)
	if not await _until(func() -> bool: return 1 not in _play._ordinals() and not _play._panel.visible, 6200):
		return _fail_recovery("select the restored option through the normal control")
	var rank_after := queue.rank(id)
	var passed := rank_after == rank_before + 1 and rank_after == offer.options[id]
	restored.merge({"cards": original["cards"], "rank_before": rank_before, "rank_after": rank_after,
		"generation": _panel.game_generation(), "tick": authority.next_tick() - 1, "passed": passed})
	print("WP24_FROZEN_CHOICE_AFTER ", JSON.stringify(restored))
	return passed


func _after_host_play(authority: StarterEncounter) -> bool:
	if _frozen_choice == "ordinary":
		return await _consume_frozen_choice(authority, _folder)
	if _lose_guest_before_park and not await _exercise_prior_guest_loss(authority):
		return _fail_recovery("recover the original guest before parking the original host")
	var ready := _folder.path_join(BEFORE_LOSS)
	if not await _until(func() -> bool: return (FileAccess.file_exists(ready)
			and not FileAccess.get_file_as_string(ready).is_empty()), 4000):
		return _fail_recovery("guest observation")
	if _drop == PROCESS_LOSS:
		return await _arm_process_loss(authority)
	if _park_after_tick > 0:
		var started := Time.get_ticks_msec()
		var first_tick := authority.next_tick() - 1
		var stopped := await _until(func() -> bool:
			return authority.next_tick() > _park_after_tick or not _visible_play(), LATE_PARK_PLAY_LIMIT_MSEC)
		if not stopped or authority.next_tick() <= _park_after_tick:
			return _fail_recovery("reach the later closed park through the original room")
		print("WP24_LATE_PARK_TIMING ", JSON.stringify({"run": _play._binding.run_id,
			"first_tick": first_tick, "tick": authority.next_tick() - 1,
			"elapsed_msec": Time.get_ticks_msec() - started}))
	var connection := _panel.game_connection()
	var generation := _panel.game_generation()
	var run := _play._binding.run_id
	var tick := authority.next_tick() - 1
	var parked := _drop in ["listener", "expire-listener", PROCESS_LOSS_AFTER_RETURN, PROCESS_LOSS_AT_PARK]
	var settlement := {}
	if _drop == "listener" and OS.get_environment("AGIP_WP24_PARKED_SETTLEMENT") == "1":
		settlement = _refuse_parked_earnings(authority)
		if settlement.is_empty():
			return _fail_recovery("stage the parked earnings refusal")
	print("WP24_LINK_LOSS ", JSON.stringify({"drop": _drop, "tick": tick, "connection": connection}))
	if _park_after_tick > 0 and not _write(LATE_PARK, str(tick)):
		return _fail_recovery("authorize the planned later park in the fixture")
	var checkpoint_started := Time.get_ticks_usec()
	if not _panel._begin_link_recovery(parked):
		return _fail_recovery("loss declaration")
	var reopen_at := 0
	if parked:
		var lost_at := Time.get_ticks_msec()
		reopen_at = lost_at + (1900 if not settlement.is_empty() else 800)
		_panel._next_recovery_attempt = lost_at + (45000 if _drop == PROCESS_LOSS_AT_PARK else 12000)
	else:
		_panel._entry.drop_guest_link()
		if _drop == "late-guest" and not _sample_late_guest_wait():
			return _fail_recovery("guest-only elapsed time closed the healthy listener")
	var checkpoint_usec := 0
	if _park_after_tick > 0 and _drop == PROCESS_LOSS_AT_PARK:
		if not await _until(func() -> bool: return _play._parked_admission_saved, 6500):
			return _fail_recovery("measure the durable later checkpoint")
		checkpoint_usec = Time.get_ticks_usec() - checkpoint_started
	else:
		await get_tree().create_timer(0.2).timeout
	var sampled := authority.next_tick() - 1
	if parked and (sampled != tick or not _play._suspended or _play._router.is_processing_input()):
		return _fail_recovery("parked authority advanced")
	if not parked and (sampled <= tick or _play._suspended
			or authority.party_statuses().get(SharedStarterOpening.GUEST) != &"disconnected"):
		return _fail_recovery("ordinary guest loss stopped healthy host")
	if _drop == "expire-listener":
		return await _expire_host(run, tick, authority)
	var parked_cut := {}
	if parked:
		var evidence_ready := await _until(func() -> bool:
			if settlement.is_empty():
				return _play._parked_admission_saved
			return _play._status.text.begins_with("Run suspended. Saving earned currency."), 6500)
		if not evidence_ready or authority.next_tick() - 1 != sampled:
			return _fail_recovery("wait for the sealed cut or its storage refusal")
		var profile: ProfileStore = _app._profile
		var saved := _parked_evidence(profile, run, generation, _play._view.epoch, sampled)
		if not settlement.is_empty():
			if not saved.is_empty() or not await _retry_parked_earnings(authority, settlement, sampled):
				return _fail_recovery("withhold the parked cut until the original earnings settle")
			saved = _parked_evidence(profile, run, generation, _play._view.epoch, sampled)
		var combatants := authority.closed_shared_combatant_ledgers()
		if (saved.is_empty() or saved["end_digest"] != ProfileMutation.sha256(var_to_bytes(authority.checkpoint()))
				or saved.get("world") != authority.closed_shared_replay_witness()
				or combatants.is_empty() or saved.get("combatants", "") != combatants):
			return _fail_recovery("retain the exact parked admission cut")
		print("WP24_PARKED_ADMISSION ", JSON.stringify(saved))
		parked_cut = saved
		var interval := _publication_interval(profile, parked_cut)
		if not interval["closed"]:
			return _fail_recovery("closed interval before the return baseline")
		print("WP24_PARKED_INTERVAL ", JSON.stringify(interval))
		if checkpoint_usec > 0:
			var checkpoint := SharedAdmissionSuffix.read_parked(profile, run, generation, _play._view.epoch, sampled)
			var image: PackedByteArray = checkpoint["image"]
			print("WP24_LATE_CHECKPOINT ", JSON.stringify({"run": run, "tick": sampled,
				"ready_usec": checkpoint_usec, "image_bytes": image.size()}))
		if _drop == PROCESS_LOSS_AT_PARK:
			print("WP24_PARKED_PROCESS_READY ", JSON.stringify({"pid": OS.get_process_id(), "run": run,
				"generation": generation, "epoch": _play._view.epoch, "tick": sampled}))
			if not _write(PROCESS_READY, "ready"):
				return _fail_recovery("signal process loss at the sealed cut")
			await get_tree().create_timer(12.0).timeout
			return _fail_recovery("wait for external termination at the sealed cut")
		_panel._next_recovery_attempt = maxi(reopen_at, Time.get_ticks_msec())
		if OS.get_environment("AGIP_WP24_REPUBLICATION_REFUSAL") == "1":
			if not await _refuse_republication(profile, parked_cut):
				return _fail_recovery("withhold native reclaim and the recovery baseline until the fence is durable")
	var returned := _folder.path_join(AFTER_RETURN)
	if not await _until(func() -> bool:
		return (FileAccess.file_exists(returned) and not FileAccess.get_file_as_string(returned).is_empty()
			and _panel._link_recovery == null
			and _play._network and authority.next_tick() - 1 > sampled), 12000):
		return _fail_recovery("original authority did not resume")
	var passed := (_play._authority == authority and not _play._suspended and _panel.game_connection() > connection
		and _panel.game_generation() == generation and _play._binding.run_id == run
		and authority.reward_offer(SharedStarterOpening.GUEST, 1) == null)
	if parked:
		var interval := _publication_interval(_app._profile, parked_cut)
		if interval["closed"] or interval["digest"].is_empty():
			return _fail_recovery("retire the parked interval before republishing")
		print("WP24_PARKED_REPUBLICATION ", JSON.stringify(interval))
	print("WP24_LIVE_RETURN ", JSON.stringify({"passed": passed, "role": "host", "drop": _drop,
		"run": run, "before": tick, "during": sampled, "after": authority.next_tick() - 1,
		"generation": generation, "old_connection": connection, "new_connection": _panel.game_connection()}))
	if not passed or not await _capture("host-recovered.png"):
		return false
	if _drop == PROCESS_LOSS_AFTER_RETURN:
		return await _arm_process_loss(authority, AFTER_RETURN, sampled)
	return true


static func _publication_interval(profile: ProfileStore, parked: Dictionary) -> Dictionary:
	var run: StringName = parked["run"]
	var generation: int = parked["generation"]
	var epoch: int = parked["epoch"]
	var tick: int = parked["through"]
	var operation := SharedAdmissionSuffix.parked_operation(run, generation, epoch, tick)
	var fence := profile.lookup_claim(SharedAdmissionSuffix.republication_operation(operation))
	var closed := SharedAdmissionSuffix.parked_publication_interval_closed(profile, run, generation, epoch, tick)
	return {"run": run, "generation": generation, "epoch": epoch, "tick": tick, "closed": closed,
		"digest": fence.digest if fence.status == ProfileStore.CommitResult.COMMITTED else ""}


func _refuse_republication(profile: ProfileStore, parked: Dictionary) -> bool:
	if not ProfileStore._query(profile._db,
		"CREATE TEMP TRIGGER refuse_republication BEFORE INSERT ON main.receipts " +
		"WHEN NEW.operation LIKE 'parked-host-republication/%' " +
		"BEGIN SELECT RAISE(ABORT, 'Recovery publication refused'); END"):
		return false
	if not await _until(func() -> bool: return _play._status.text == "Run suspended. Saving recovery state.", 6500):
		return false
	var interval := _publication_interval(profile, parked)
	var entry: PrivateCooperativeEntry = _panel._entry
	var transport: NativeAdmission = entry._host._driver._authority
	var original := entry.parked_guest_verifier()
	var current := transport.parked_guest_verifier(PrivateCooperativeEntry.GUEST_SEAT)
	var unchanged := not original.is_empty() and current == original
	if (not interval["closed"] or _play._recovery_publication_fenced or _play._recovery_baseline != null
			or not unchanged or _play._recovery_link or _panel.game_connection() != 0
			or not _play._suspended or _play._router.is_processing_input()
			or not await _capture("host-republication-wait.png")):
		return false
	print("WP24_REPUBLICATION_BLOCKED ", JSON.stringify(interval))
	print("WP24_RECLAIM_FENCE_BLOCKED ", JSON.stringify({"run": parked["run"], "unchanged_verifier": unchanged,
		"accepted": false, "baseline_sent": false}))
	_play.set_physics_process(false)
	var lifted := ProfileStore._query(profile._db, "DROP TRIGGER temp.refuse_republication")
	var accepted := await _until(func() -> bool: return _play._recovery_link or not lifted, 6500)
	var opened := _publication_interval(profile, parked)
	var before_baseline := _play._recovery_baseline == null and _play._suspended
	_play.set_physics_process(true)
	if not lifted or not accepted or not before_baseline or opened["closed"] or opened["digest"].is_empty():
		return false
	print("WP24_RECLAIM_BEFORE_BASELINE ", JSON.stringify(opened))
	return true


func _refuse_parked_earnings(authority: StarterEncounter) -> Dictionary:
	var profile: ProfileStore = _app._profile
	var host: int = authority.pending_seat_currency(SharedStarterOpening.HOST).native_at_scale(0)
	var guest: int = authority.pending_seat_currency(SharedStarterOpening.GUEST).native_at_scale(0)
	if host + guest <= 0 or not ProfileStore._query(profile._db,
		"CREATE TEMP TRIGGER refuse_parked_earnings BEFORE INSERT ON main.receipts " +
		"WHEN NEW.operation LIKE 'ordinary/%' OR NEW.operation LIKE 'issue/%' " +
		"BEGIN SELECT RAISE(ABORT, 'Parked earnings refused'); END"):
		return {}
	return {"host_pending": host, "guest_pending": guest,
		"host_before": profile.balance(ProfileShop.COMMON).native_at_scale(0)}


func _retry_parked_earnings(authority: StarterEncounter, settlement: Dictionary, tick: int) -> bool:
	if (_play._parked_admission_saved or not _play._status.text.begins_with("Run suspended. Saving earned currency.")
			or _play._router.is_processing_input()):
		return false
	var profile: ProfileStore = _app._profile
	var operations := {}
	for tracker: OrdinaryCurrency in authority._earning_accounts.values():
		for batch: OrdinaryCurrency.Batch in tracker._in_flight.values():
			var operation := batch.mutation.id
			if profile.lookup(operation).status != ProfileStore.CommitResult.MISSING:
				return false
			operations[operation] = batch.digest
	if (operations.is_empty() or not await _capture("host-parked-storage-wait.png")
			or not ProfileStore._query(profile._db, "DROP TRIGGER temp.refuse_parked_earnings")
			or not await _until(func() -> bool: return _play._parked_admission_saved, 1150)):
		return false
	for operation: String in operations:
		var receipt := profile.lookup(operation)
		if receipt.status != ProfileStore.CommitResult.COMMITTED or receipt.digest != operations[operation]:
			return false
	for tracker: OrdinaryCurrency in authority._earning_accounts.values():
		if tracker.pending_amount().sign_value != 0:
			return false
	var host_after: int = profile.balance(ProfileShop.COMMON).native_at_scale(0)
	if (host_after - settlement["host_before"] != settlement["host_pending"]
			or authority.next_tick() - 1 != tick or not _play._suspended):
		return false
	settlement["operations"] = operations
	settlement["host_after"] = host_after
	settlement["tick"] = tick
	print("WP24_PARKED_SETTLEMENT ", JSON.stringify(settlement))
	return true


func _arm_process_loss(authority: StarterEncounter, marker := BEFORE_LOSS, parked_tick := 0) -> bool:
	var received: Variant = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join(marker)))
	if not received is Dictionary:
		return _fail_recovery("read the guest publication")
	var observation := SharedRecoveryFrame.new()
	observation.epoch = int(received["epoch"])
	observation.tick = int(received["tick"])
	observation.baseline = int(received["baseline"])
	observation.digest = String(received["digest"]).hex_decode()
	var profile: ProfileStore = _app._profile
	var run := _play._binding.run_id
	if (received["run"] != String(run) or observation.tick <= parked_tick
			or not _play._published_frontiers.contains(observation)
			or not authority.flush_ordinary_currency(profile.identity())):
		return _fail_recovery("confirm the observed frontier and settled host earnings before process loss")
	var armed := {"run": run, "pid": OS.get_process_id(), "generation": _panel.game_generation(),
		"epoch": observation.epoch, "observed": observation.tick, "digest": observation.digest.hex_encode(),
		"closed": authority.next_tick() - 1, "issuer": ProfileGrant.fingerprint(_play._binding._signer),
		"common": profile.balance(ProfileShop.COMMON).native_at_scale(0),
		"rare": profile.balance(ProfileShop.RARE).native_at_scale(0)}
	print("WP24_CRASH_ARMED ", JSON.stringify(armed))
	if not _write(PROCESS_READY, "ready"):
		return _fail_recovery("publish the process-loss signal")
	await get_tree().create_timer(12.0).timeout
	return _fail_recovery("wait for external host process termination")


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
	if _frozen_choice == "ordinary":
		return true
	if _lose_guest_before_park and not await _observe_prior_guest_loss():
		return _fail_recovery("observe both sides of the earlier guest-only loss")
	if not await _until(_has_confirmed_guest_movement, 4000):
		return _fail_recovery("initial movement confirmation")
	var closed := _play._movement.confirmed_scope()
	var before := _play._view.tick
	var run := _play._binding.run_id
	var generation := _panel.game_generation()
	if closed == null or closed.state.acknowledged <= 0 or _play._observed_frontier == null:
		return _fail_recovery("initial movement frontier")
	var baseline := closed.state.baseline
	var ready := "ready"
	var wait_msec := 3500
	if _drop in ["listener", PROCESS_LOSS_AFTER_RETURN, PROCESS_LOSS_AT_PARK]:
		var request := _play._observed_frontier.packet(SharedRecoveryFrame.Stage.REQUEST, run)
		print("WP24_GUEST_OBSERVATION ", JSON.stringify({"run": run, "packet": request.hex_encode(),
			"key": _play._observed_frontier.publication_key()}))
	if _drop == PROCESS_LOSS:
		ready = _encode_observation(run, _play._observed_frontier)
		wait_msec = 35000
	if not _write(BEFORE_LOSS, ready):
		return _fail_recovery("signal the guest observation")
	if not _return_edge.is_empty():
		# The original host declares loss before this receive delay ends.
		# Both clocks then run unmodified from their own first declarations.
		_panel.set_process(false)
		await get_tree().create_timer(2.8).timeout
		_panel.set_process(true)
	if _park_after_tick > 0:
		var mark := _folder.path_join(LATE_PARK)
		if (not await _until(func() -> bool: return _play._suspended or FileAccess.file_exists(mark),
				LATE_PARK_PLAY_LIMIT_MSEC + 4000)
				or not FileAccess.file_exists(mark)):
			return _fail_recovery("guest suspended before the intended later park")
	var suspended := false
	if _drop == PROCESS_LOSS and _observe_abrupt_loss:
		suspended = await _observe_abrupt_suspension()
	else:
		suspended = await _until(func() -> bool: return _play._suspended, wait_msec)
	if not suspended:
		return _fail_recovery("host loss did not suspend")
	var held := _play._view.tick
	if (_play._router.is_processing_input() or _play._movement.pending_count() != 0
			or not await _capture("guest-suspended.png")):
		return _fail_recovery("input while suspended")
	if _drop == PROCESS_LOSS:
		return await _expire_after_process_loss(run, before, held, generation)
	if _drop == PROCESS_LOSS_AT_PARK:
		if _real_expiry:
			return await _observe_real_expiry(run, generation, held)
		if _return_edge == "after":
			return await _observe_real_expiry(run, generation, held)
		if _hold_generation == "late":
			if not await _until(func() -> bool:
				return _play._generation_acknowledged and _panel.game_generation() == generation + 1, 18000):
				return _fail_recovery("acknowledge the protected new generation before expiry")
			print("WP24_GENERATION_EXPIRY_GUEST ", JSON.stringify({"run": run, "held": held,
				"reserved_generation": generation + 1}))
			return await _observe_sync_expiry(run, generation, held)
		if _hold_generation == GENERATION_PROCESS_LOSS:
			return await _observe_generation_process_loss(run, generation + 1, held)
		if _missing_observation:
			return await _omit_recovery_observation(run, generation, held)
		if _divergent_observation:
			return await _observe_divergent_partition(run, generation, held)
		if _wait_out_sync:
			return await _observe_sync_expiry(run, generation, held)
		if _normal_recovery:
			return await _observe_preparation_recovery(run, generation, held)
		var window := _panel._link_recovery
		var matched := _folder.path_join(COLD_REQUEST_MATCHED)
		if (not await _until(func() -> bool: return _play._recovery_link and FileAccess.file_exists(matched), 22000)
				or _panel._link_recovery != window or window._sync_due <= 0
				or _play._network or not _play._suspended or _play._view.tick != held
				or _play._router.is_processing_input()):
			return _fail_recovery("cold authenticated return while play remains suspended")
		var installed := _play._recovery_baseline
		if _cold_sync and (installed == null or installed.baseline <= baseline or installed.tick < held):
			return _fail_recovery("install the recovered host's filtered baseline before resuming")
		if installed != null:
			print("WP24_COLD_GUEST_BASELINE ", JSON.stringify({"run": run, "tick": installed.tick,
				"baseline": installed.baseline, "suspended": _play._suspended}))
		if _cold_handoff:
			var token := await _panel._entry._custody.reopen()
			if (token == null or token.generation != generation + 1 or token.generation != _panel.game_generation()
					or installed == null or not _play._generation_acknowledged or not _play._suspended):
				return _fail_recovery("retain and acknowledge the reserved authority generation")
			token.bytes.fill(0)
			print("WP24_COLD_GUEST_GENERATION ", JSON.stringify({"run": run, "generation": token.generation,
				"ready": installed.publication_key(), "suspended": _play._suspended}))
		print("WP24_COLD_GUEST ", JSON.stringify({"run": run, "generation": generation, "held": held,
			"elapsed_msec": window._sync_due - RunRecoveryWindow.SYNC_MSEC - (window._return_due - RunRecoveryWindow.RETURN_MSEC),
			"remaining_msec": window.deadline() - Time.get_ticks_msec()}))
		if not _write(COLD_GUEST_READY, "ready"):
			return false
		if _cold_activation:
			return await _observe_resumed_movement(run, generation + 1)
		return await _expire_after_process_loss(run, before, held, generation)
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
	if not passed or not await _capture("guest-recovered.png"):
		return false
	if _drop == PROCESS_LOSS_AFTER_RETURN:
		return await _observe_second_loss(run, generation, resumed)
	return _write(AFTER_RETURN, "ready")


func _observe_preparation_recovery(run: StringName, generation: int, held: int) -> bool:
	var window := _panel._link_recovery
	var recovery_limit := RunRecoveryWindow.RETURN_MSEC + RunRecoveryWindow.SYNC_MSEC
	var recovery_done := await _until(func() -> bool:
		return _play._recovery_baseline != null or _play._ending, recovery_limit)
	if not recovery_done or _play._recovery_baseline == null:
		return _fail_recovery("install the normal application's recovered baseline")
	var installed := _play._recovery_baseline
	if not _play._suspended or _play._view.tick != held or installed.tick < held or window._sync_due <= 0:
		return false
	var returned_at := window._sync_due - RunRecoveryWindow.SYNC_MSEC
	var elapsed := returned_at - (window._return_due - RunRecoveryWindow.RETURN_MSEC)
	print("WP24_PREPARATION_GUEST_BASELINE ", JSON.stringify({"run": run, "generation": generation,
		"held": held, "tick": installed.tick, "baseline": installed.baseline, "elapsed_msec": elapsed}))
	if not _resume_cutoff.is_empty():
		if not await _exercise_resume_cutoff(run, generation + 1, held, window, installed):
			return false
		if _resume_cutoff == "after":
			return true
	if not await _observe_resumed_movement(run, generation + 1, returned_at if _park_after_tick > 0 else -1):
		return false
	if _repeat_recovery and generation == 1:
		if (not await _until(func() -> bool: return _play._suspended, 13000)
				or _play._view.tick < installed.tick or _play._router.is_processing_input()
				or not await _capture("guest-suspended-after-return.png")):
			return _fail_recovery("suspend the recovered room at its second loss")
		return await _observe_preparation_recovery(run, generation + 1, _play._view.tick)
	_order = "host-first"
	return await _until(func() -> bool: return _play._host_finished, 7000)


func _exercise_resume_cutoff(run: StringName, generation: int, held: int, window: RunRecoveryWindow,
		installed: SharedRecoveryFrame) -> bool:
	var target := window.deadline() + (1 if _resume_cutoff == "after" else 0)
	var retained: SharedRecoveryFrame
	var received := -1
	_panel.set_process(false)
	# Dispatch the normal admission and generation exchange. Retain only the
	# original matching RESUME at its ordinary receiving boundary.
	while Time.get_ticks_msec() + 35 < target and _panel._entry != null:
		var batch := _panel._entry.poll_guest()
		if batch == null or batch.ended or batch.failure:
			break
		var forward: Array[NativeSessionFrame] = []
		for frame: NativeSessionFrame in batch.frames:
			var wire := ReplicationMessage.read(frame)
			var recovery := SharedRecoveryFrame.read(wire.body, run) \
				if wire != null and wire.kind == ReplicationMessage.Kind.RUN_RECOVERY else null
			if recovery != null and recovery.stage == SharedRecoveryFrame.Stage.RESUME:
				if (retained == null and recovery.matches(installed) and frame.generation == generation
						and _play._binding.owns_reward_frame(frame)):
					retained = recovery
					received = Time.get_ticks_msec()
			else:
				forward.append(frame)
		_panel._advance_guest_binding(forward)
		await get_tree().process_frame
	if (retained == null or _panel.game_generation() != generation or not _play._generation_acknowledged
			or not _play._suspended or _play._view.tick != held or _play._router.is_processing_input()):
		_panel.set_process(true)
		return _fail_recovery("retain an authenticated generation RESUME with frozen input")
	# A single bounded spin avoids skipping the requested millisecond at the render cadence.
	while Time.get_ticks_msec() < target:
		pass
	_play.receive_recovery(retained)
	var sampled := window._last_sample
	var resumed := _play._network and not _play._suspended and _panel._link_recovery == null
	var expected := _resume_cutoff == "at"
	var passed := sampled == target and resumed == expected and window._expired == (not expected)
	if resumed:
		passed = passed and _play._observed_frontier.matches(installed) and _play._view.tick >= installed.tick
	else:
		passed = passed and _play._view.tick == held and not _play._router.is_processing_input()
	_panel.set_process(true)
	var origin := window.deadline() - RunRecoveryWindow.SYNC_MSEC
	print("WP24_RESUME_CUTOFF_GUEST ", JSON.stringify({"run": run, "mode": _resume_cutoff,
		"generation": generation, "held": held, "after": _play._view.tick,
		"baseline": installed.publication_key(), "received_msec": received - origin,
		"dispatch_msec": sampled - origin, "resumed": resumed, "passed": passed}))
	if not passed:
		return false
	if not resumed:
		if not await _until(func() -> bool: return _play._ending, 5000):
			return false
		if (not _play._status.text.begins_with("Run interrupted") or _play._view.tick != held
				or not await _capture("guest-interrupted.png")):
			return false
		_report_interruption(_app._profile, String(run), "guest")
	return _write(CUTOFF_RESULT, _resume_cutoff)


func _observe_real_expiry(run: StringName, generation: int, held: int) -> bool:
	var window := _panel._link_recovery
	if window == null or not await _until(func() -> bool: return _play._ending, 190000):
		return false
	var elapsed := Time.get_ticks_msec() - (window._return_due - RunRecoveryWindow.RETURN_MSEC)
	var after := _play._view.tick
	var passed := (after == held and elapsed >= RunRecoveryWindow.RETURN_MSEC
		and not _play._router.is_processing_input() and _play._status.text.begins_with("Run interrupted"))
	print("WP24_REAL_EXPIRY ", JSON.stringify({"run": run, "generation": generation,
		"held": held, "after": after, "elapsed_msec": elapsed, "passed": passed}))
	return passed and await _capture("guest-interrupted.png")


func _observe_generation_process_loss(run: StringName, generation: int, held: int) -> bool:
	if not await _until(func() -> bool:
		return _play._generation_acknowledged and _panel.game_generation() == generation, 18000):
		return _fail_recovery("acknowledge the generation before the host process stops")
	var window := _panel._link_recovery
	var deadline := window.deadline()
	var observed := _play._observed_frontier.publication_key()
	var profile: ProfileStore = _app._profile
	var common: int = profile.balance(ProfileShop.COMMON).native_at_scale(0)
	var baseline := _play._recovery_baseline
	if (baseline == null or not _play._suspended or _play._network or _play._router.is_processing_input()
			or _play._view.tick != held):
		return false
	print("WP24_GENERATION_PROCESS_GUEST ", JSON.stringify({"run": run, "generation": generation,
		"held": held, "baseline_tick": baseline.tick, "observed": observed, "common": common}))
	if not _write(GENERATION_GUEST_READY, "ready") or not await _observe_sync_expiry(run, generation, held):
		return false
	var unchanged: bool = (window.deadline() == deadline and _play._observed_frontier.publication_key() == observed
		and profile.balance(ProfileShop.COMMON).native_at_scale(0) == common)
	print("WP24_GENERATION_PROCESS_GUEST_RETAINED ", JSON.stringify({"run": run, "unchanged": unchanged}))
	return unchanged


func _observe_sync_expiry(run: StringName, generation: int, held: int, request_sent := true) -> bool:
	var window := _panel._link_recovery
	if window == null or not await _until(func() -> bool:
		return _play._recovery_link == request_sent and window._sync_due > 0, 18000):
		return _fail_recovery("observe the authentic original return")
	var returned := window._sync_due - RunRecoveryWindow.SYNC_MSEC
	var return_elapsed := returned - (window._return_due - RunRecoveryWindow.RETURN_MSEC)
	if not await _until(func() -> bool: return _play._ending, 35000):
		return _fail_recovery("wait for the real synchronization deadline")
	var elapsed := Time.get_ticks_msec() - returned
	var after := _play._view.tick
	var captured := await _capture("guest-interrupted.png")
	var clear_hud := not _play._status.get_global_rect().intersects(_play._run_clock.get_global_rect())
	var passed := (return_elapsed <= RunRecoveryWindow.RETURN_MSEC and elapsed > RunRecoveryWindow.SYNC_MSEC
		and after == held and not _play._network and not _play._router.is_processing_input()
		and _play._status.text.begins_with("Run interrupted") and captured and clear_hud)
	print("WP24_SYNC_EXPIRED_GUEST ", JSON.stringify({"run": run, "generation": generation,
		"held": held, "after": after, "return_elapsed_msec": return_elapsed, "sync_elapsed_msec": elapsed,
		"readable_hud": clear_hud, "passed": passed}))
	return passed


func _omit_recovery_observation(run: StringName, generation: int, held: int) -> bool:
	var observed := _play._observed_frontier
	var window := _panel._link_recovery
	if observed == null or not observed.valid() or window == null or _play._recovery_link:
		return _fail_recovery("prepare the missing observation control")
	var evidence := {"original": observed.publication_key(), "missing": true}
	if not _write(PARTITION_OBSERVATION, JSON.stringify(evidence)):
		return false
	_panel.set_process(false)
	# Service the real admission and deliver no application recovery request.
	var admitted := false
	var deadline := Time.get_ticks_msec() + 16000
	while Time.get_ticks_msec() < deadline and _panel._entry != null and not _play._ending:
		_panel._poll_live_recovery(Time.get_ticks_msec())
		var batch := _panel._entry.poll_guest()
		if batch != null and batch.admitted:
			admitted = _panel._entry.ready() and window.authenticated_return(Time.get_ticks_msec()) \
				and _play._binding.restore_live_link(_panel._identity, _panel._paired_fingerprint)
			break
		await get_tree().process_frame
	_panel.set_process(true)
	if not admitted:
		return _fail_recovery("authenticate the original guest without an application observation")
	print("WP24_PARTITION_OBSERVATION ", JSON.stringify(evidence))
	return await _observe_sync_expiry(run, generation, held, false)


func _observe_divergent_partition(run: StringName, generation: int, held: int) -> bool:
	var original := _play._observed_frontier
	if original == null or not original.valid() or _play._recovery_link:
		return false
	var altered := SharedRecoveryFrame.new()
	altered.epoch = original.epoch
	altered.tick = original.tick
	altered.baseline = original.baseline
	altered.digest = original.digest.duplicate()
	altered.digest[0] ^= 1
	_play._observed_frontier = altered
	var keys := {"original": original.publication_key(), "altered": altered.publication_key()}
	if not _write(PARTITION_OBSERVATION, JSON.stringify(keys)):
		return false
	print("WP24_PARTITION_OBSERVATION ", JSON.stringify(keys))
	return await _observe_sync_expiry(run, generation, held)


func _observe_resumed_movement(run: StringName, generation: int, returned_at := -1) -> bool:
	var wait_msec := 35000 if _hold_generation == "timely" else 6000
	if returned_at >= 0:
		wait_msec = RunRecoveryWindow.SYNC_MSEC
	if not await _until(func() -> bool: return _play._network and not _play._suspended, wait_msec):
		return _fail_recovery("activate the guest view on the reserved generation")
	if returned_at >= 0:
		print("WP24_LATE_SYNCHRONIZATION ", JSON.stringify({"run": run, "generation": generation,
			"elapsed_msec": Time.get_ticks_msec() - returned_at}))
	var cut := _play._movement.confirmed_scope()
	if cut == null or _panel.game_generation() != generation or not _play._router.is_processing_input():
		return false
	var before := cut.state.tick
	var acknowledged := cut.state.acknowledged
	_move_after_return()
	if not await _until(func() -> bool:
		var current := _play._movement.confirmed_scope()
		return current != null and current.state.tick > before and current.state.acknowledged > acknowledged, 6000):
		return _fail_recovery("confirm ordinary movement from the restored host")
	var after := _play._movement.confirmed_scope().state
	print("WP24_ACTIVE_GUEST ", JSON.stringify({"run": run, "generation": generation, "before": before,
		"tick": after.tick, "ack": after.acknowledged, "passed": true}))
	var capture := "guest-cold-resumed-%d.png" % generation if _repeat_recovery else "guest-cold-resumed.png"
	return await _capture(capture) and _write(_resumed_movement_marker(generation), "acknowledged")


func _resumed_movement_marker(generation: int) -> String:
	return "%s-%d" % [COLD_ACTIVE_DONE, generation] if _repeat_recovery else COLD_ACTIVE_DONE


func _observe_second_loss(run: StringName, generation: int, resumed: int) -> bool:
	if not await _until(func() -> bool:
		return _has_confirmed_guest_movement() and _play._observed_frontier.tick > resumed, 5500):
		return _fail_recovery("observe a newer published frontier after return")
	var published := _play._observed_frontier
	if (not _write(AFTER_RETURN, _encode_observation(run, published))
			or not await _until(func() -> bool: return _play._suspended, 35000)):
		return _fail_recovery("terminating the original host did not suspend the returned guest")
	if (_play._router.is_processing_input() or _play._movement.pending_count() != 0
			or not await _capture("guest-suspended-after-return.png")):
		return _fail_recovery("input during the second suspension")
	return await _expire_after_process_loss(run, published.tick, _play._view.tick, generation)


static func _encode_observation(run: StringName, published: SharedRecoveryFrame) -> String:
	return JSON.stringify({"run": run, "epoch": published.epoch, "tick": published.tick,
		"baseline": published.baseline, "digest": published.digest.hex_encode()})


func _exercise_prior_guest_loss(authority: StarterEncounter) -> bool:
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(FIRST_GUEST_READY)), 5000):
		return false
	var before := authority.next_tick() - 1
	if not _panel._begin_link_recovery(false):
		return false
	_panel._entry.drop_guest_link()
	if not await _until(func() -> bool:
		return authority.party_statuses().get(SharedStarterOpening.GUEST) == &"disconnected", 4000):
		return false
	var during := authority.next_tick() - 1
	var member := authority._party.view(SharedStarterOpening.GUEST, CombatInstant.at_tick(during))
	if during <= before or _play._suspended or member == null or not member.within_grace:
		return false
	if not await _until(func() -> bool:
		return (_play._network and _panel._link_recovery == null
			and FileAccess.file_exists(_folder.path_join(FIRST_GUEST_RETURNED))), 12000):
		return false
	var after := authority.next_tick() - 1
	print("WP24_PRIOR_GUEST_LOSS ", JSON.stringify({"before": before, "during": during, "after": after,
		"run": _play._binding.run_id, "role": "host", "within_grace": member.within_grace}))
	return after > during and authority.party_statuses().get(SharedStarterOpening.GUEST) != &"disconnected"


func _observe_prior_guest_loss() -> bool:
	if not await _until(_has_confirmed_guest_movement, 4000):
		return false
	var old := _play._movement.confirmed_scope().state.baseline
	if (not _write(FIRST_GUEST_READY, "ready")
			or not await _until(func() -> bool: return _play._suspended, 8000)):
		return false
	var held := _play._view.tick
	if not await _until(func() -> bool:
		var scope := _play._movement.confirmed_scope()
		return _play._network and not _play._suspended and scope != null and scope.state.baseline > old, 12000):
		return false
	var resumed := _play._view.tick
	var acknowledged := _play._movement.confirmed_scope().state.acknowledged
	_move_after_return()
	if not await _until(func() -> bool:
		return (_has_confirmed_guest_movement() and _play._view.tick > resumed
			and _play._movement.confirmed_scope().state.acknowledged > acknowledged), 5500):
		return false
	print("WP24_PRIOR_GUEST_LOSS ", JSON.stringify({"held": held, "resumed": resumed, "role": "guest",
		"run": _play._binding.run_id, "old_baseline": old, "new_baseline": _play._movement.confirmed_scope().state.baseline}))
	return await _capture("guest-prior-return.png") and _write(FIRST_GUEST_RETURNED, "ready")


func _observe_abrupt_suspension() -> bool:
	var start := Time.get_ticks_msec()
	var next_sample := start
	while not _play._suspended and Time.get_ticks_msec() - start < 80000:
		var now := Time.get_ticks_msec()
		if now >= next_sample:
			_report_abrupt_observation(now - start)
			next_sample = now + 5000
		await get_tree().process_frame
	_report_abrupt_observation(Time.get_ticks_msec() - start)
	return _play._suspended


func _report_abrupt_observation(elapsed_msec: int) -> void:
	var socket := _panel._entry.guest_socket() if _panel._entry != null else null
	var peer := socket._peer if socket != null else null
	var sample := {"elapsed_msec": elapsed_msec, "view_tick": _play._view.tick,
		"panel_processing": _panel.is_processing(), "suspended": _play._suspended,
		"network": _play._network, "socket_open": socket != null and socket.is_open(),
		"socket_ready": socket != null and socket.ready()}
	if peer != null:
		sample["peer_state"] = peer.get_state()
		sample["rtt_msec"] = peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
		sample["rtt_variance"] = peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME_VARIANCE)
		sample["packet_loss"] = peer.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS)
	print("WP24_ABRUPT_LOSS_SAMPLE ", JSON.stringify(sample))


func _expire_after_process_loss(run: StringName, before: int, held: int, generation: int) -> bool:
	var deadline := _panel._link_recovery.deadline()
	_panel._poll_live_recovery(deadline + 1)
	var passed := (_play._ending and not _play._network and not _play._router.is_processing_input()
		and not _play._end.disabled and _play._status.text.begins_with("Run interrupted")
		and before <= held and held == _play._view.tick)
	print("WP24_CRASH_GUEST ", JSON.stringify({"passed": passed, "run": run, "generation": generation,
		"observed": before, "held": held, "after": _play._view.tick,
		"verdict": _play._status.text, "deadline": deadline}))
	_report_interruption(_app._profile, String(run), "guest")
	return passed and await _capture("guest-interrupted.png")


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
	var header: Variant = bytes_to_var(payload["inputs"])
	if not header is Array or header.size() != 6 or not header[2] is int:
		return {}
	var first: int = header[2]
	var fields := SharedAdmissionSuffix.read_image(payload["inputs"], tick - first)
	if fields.is_empty():
		return {}
	var compressed: bool = fields[1] == SharedAdmissionSuffix.COMPRESSED_VERSION
	var blocks: Array = fields[5] if compressed else [fields[5]]
	var active := 0
	var link_changes: Array[Array] = []
	var through := first
	for block: Array in blocks:
		var frames := SharedAdmissionSuffix.read_block(block) if compressed else block
		for frame: Dictionary in frames:
			through += 1
			if frame["tick"] != through or frame["run"] != run:
				return {}
			active += int(not frame["accepted"].is_empty())
			for connected: bool in frame.get("guest_links", []):
				link_changes.append([through, connected])
	if through != tick:
		return {}
	var result := {"run": run, "generation": generation, "epoch": epoch, "first": first, "through": tick,
		"frames": through - first, "active": active, "end_digest": fields[4],
		"image_digest": ProfileMutation.sha256(saved["image"])}
	if compressed:
		result["compressed_blocks"] = blocks.size()
		result["input_bytes"] = payload["inputs"].size()
	if not link_changes.is_empty():
		result["guest_links"] = link_changes
	if payload.has("world"):
		result["world"] = payload["world"]
	if payload.has("combatants"):
		result["combatants"] = payload["combatants"]
	if payload.has("reclaim"):
		result["guest_reclaim"] = true
	if payload.has("publications"):
		result["publications"] = payload["publications"].size()
	if payload.has("rewards"):
		var rewards: Array = payload["rewards"]
		result["reward_offers"] = rewards.filter(func(row: SharedRewardWire.Publication) -> bool:
			return row.stage == SharedRewardWire.Stage.OFFER).size()
		result["reward_results"] = rewards.size() - result["reward_offers"]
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
