extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Confirm the real oldest earning deadline against a temporary issuer write refusal.

const COMMON := StarterEncounter.COMMON_CURRENCY
const HOLD := "currency-held.json"
const RELEASE := "currency-released"
const GUEST_HELD := "guest-observed-hold"
const Remove := "DROP TRIGGER r153_refuse"

var _stalled: StringName


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 4 and args[0] == "cold":
		_read_cold(args[1], args[2], args[3])
		return
	_stalled = StringName(OS.get_environment("AGIP_DEADLINE_TARGET"))
	if _stalled not in [SharedStarterOpening.HOST, SharedStarterOpening.GUEST]:
		get_tree().quit(1)
		return
	super._ready()


func _choose_shared_preparation() -> bool:
	# Isolate the ordinary deadline from a separate immediate discovery hold.
	if not _select(_app.get_node("%WeaponChoice"), &"W02"):
		return false
	_press(_app.get_node("%ChooseCandidates"))
	await get_tree().process_frame
	var editor := _app.get_node("CandidateEditor") as RunProgressionPanel
	if not editor.visible or not _select(editor._candidates[0], &"P06"):
		return false
	_press(editor.find_child("ApplyCandidates", true, false))
	await get_tree().process_frame
	return not editor.visible and _app.get_node("Layout").visible


func _exercise_opening_manual() -> bool:
	return false


func _opening_manual_complete() -> bool:
	return true


func _play_and_choose(label: String) -> bool:
	if label == "host":
		var store: ProfileStore = _app._profile
		var pattern := "ordinary/%" if _stalled == SharedStarterOpening.HOST else "issue/%"
		var refusal := ("CREATE TEMP TRIGGER r153_refuse BEFORE INSERT ON main.receipts "
			+ "WHEN NEW.operation LIKE '%s' BEGIN SELECT RAISE(ABORT, 'R153 currency receipt refused'); END") % pattern
		if not ProfileStore._query(store._db, refusal):
			return _failure("install local issuer refusal")
		if not await super._play_and_choose(label):
			return _failure("host ordinary reward")
		return await _host_storage_wait(store)
	if not await super._play_and_choose(label):
		return _failure("guest ordinary reward")
	return await _guest_storage_wait()


func _host_storage_wait(store: ProfileStore) -> bool:
	var authority := _play._authority
	var tracker: OrdinaryCurrency = authority._earning_accounts[_stalled]
	var oldest := tracker.oldest_eligible_usec()
	if oldest < 0 or not await _until(func() -> bool:
			return _play._status.text.begins_with("Saving run progress"), 6500):
		return _failure("oldest eligible amount at the real deadline")
	var age := Time.get_ticks_usec() - oldest
	var held := _play._view.tick
	var acknowledgement := authority.movement_acknowledgement(SharedStarterOpening.GUEST)
	var owed := tracker.pending_amount()
	var staged: Array[String] = tracker._in_flight.keys()
	if (not _play._network or held < 1 or age < OrdinaryCurrency.MAX_AGE_USEC
			or age > OrdinaryCurrency.MAX_AGE_USEC + 500_000 or owed.sign_value <= 0
			or not authority.fault().is_empty() or staged.size() != 1):
		return _failure("fault holds an exact unpublished earning group")
	var display := _play._status.text
	var expect_amount := _stalled == SharedStarterOpening.HOST
	if (display.contains("Common currency pending") != expect_amount
			or (expect_amount and not display.ends_with(SoloStarterRun._amount(owed)))):
		return _failure("host status shows only its own pending amount")
	var operation: String = staged.front()
	var batch: OrdinaryCurrency.Batch = tracker._in_flight[operation]
	var before := store.lookup(operation)
	var balance_before := _balance(store)
	if before.status != ProfileStore.CommitResult.MISSING:
		return _failure("refused issuer operation has no receipt")
	var grant_key := "" if batch.mutation.grants.is_empty() else batch.mutation.grants[0].key
	var info := {"target": _stalled, "grant_key": grant_key, "held": held, "age_usec": age, "oldest": oldest, "pending": owed.native_at_scale(0),
		"operation": operation, "digest": batch.digest, "earner_count": batch.occurrences.size(),
		"guest_ack": acknowledgement, "balance_before": balance_before, "run": _play._binding.run_id}
	if not _write(HOLD, JSON.stringify(info)) or not await _capture("host-held.png"):
		return _failure("record held native boundary")
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(GUEST_HELD)), 5500):
		return _failure("guest observed the held publication")
	if (_play._view.tick != held or authority.movement_acknowledgement(SharedStarterOpening.GUEST) != acknowledgement
			or tracker.oldest_eligible_usec() != oldest or tracker._in_flight.get(operation) != batch
			or _balance(store) != balance_before or store.lookup(operation).status != ProfileStore.CommitResult.MISSING):
		return _failure("input, public frontier and original pending identity stayed fenced")
	if not ProfileStore._query(store._db, Remove):
		return _failure("remove the issuer refusal")
	if not await _until(func() -> bool:
			return _play._view.tick >= held + 9 and store.lookup(operation).status == ProfileStore.CommitResult.COMMITTED,
			4500):
		return _failure("release after the original receipt")
	var receipt := store.lookup(operation)
	var paid: Quantity = receipt.balances.get(COMMON)
	if receipt.digest != batch.digest:
		return _failure("confirm the exact held receipt")
	if _stalled == SharedStarterOpening.HOST:
		if paid == null or paid.native_at_scale(0) != balance_before + owed.native_at_scale(0):
			return _failure("confirm the held host balance")
	elif grant_key.is_empty() or store.grant(grant_key).get("issue_op") != operation or _balance(store) != balance_before:
		return _failure("confirm the original remote outbox grant")
	if not grant_key.is_empty() and not await _until(func() -> bool:
			return store.lookup("ack/" + grant_key).status == ProfileStore.CommitResult.COMMITTED, 4000):
		return _failure("recipient acknowledged the resumed grant")
	if not _write(RELEASE, "ready") or not await _capture("host-released.png"):
		return _failure("record the resumed application")
	info.merge({"passed": true, "resumed": _play._view.tick, "receipt_generation": receipt.generation,
		"balance_from_receipt": paid.native_at_scale(0) if paid != null else balance_before, "elapsed_fault_usec": tracker.fault_elapsed_usec()})
	print("WP23_ROOM_CURRENCY_HOLD ", JSON.stringify(info))
	return true


func _guest_storage_wait() -> bool:
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(HOLD)), 9000):
		return _failure("original issuer reported the hold")
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join(HOLD)))
	if not info is Dictionary or info.get("run") != String(_play._binding.run_id):
		return _failure("match the original run")
	if not await _until(func() -> bool: return _play._storage_wait != null, 3000):
		return _failure("guest sees the authenticated storage notice")
	var expect_amount := _stalled == SharedStarterOpening.GUEST
	if not expect_amount and not await _until(func() -> bool:
			return _play._storage_wait != null and _play._storage_wait.pending.sign_value == 0, 3000):
		return _failure("healthy guest issuance settles during the host hold")
	var display := _play._status.text
	if (not display.begins_with("Saving run progress") or display.contains("Common currency pending") != expect_amount
			or int(_play._storage_wait.pending.native_at_scale(0)) != (int(info.pending) if expect_amount else 0)
			or (expect_amount and not display.ends_with(str(int(info.pending))))):
		return _failure("guest status shows only its own pending amount")
	await get_tree().create_timer(0.20).timeout
	var old_tick := _play._view.tick
	var previous := _play._movement.confirmed_scope()
	if previous == null or old_tick > int(info.held) or int(info.held) - old_tick > 30:
		return _failure("guest holds the last public view")
	var balance_before := _balance(_app._profile)
	_move_sideways()
	await get_tree().create_timer(0.35).timeout
	var stable := _play._movement.confirmed_scope()
	if (not _play._network or _play._view.tick != old_tick or stable == null
			or stable.state.tick != previous.state.tick or stable.state.acknowledged != previous.state.acknowledged):
		return _failure("guest input did not advance authority during storage wait")
	if not await _capture("guest-held.png") or not _write(GUEST_HELD, "ready"):
		return _failure("retain the guest hold witness")
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(RELEASE)), 5500):
		return _failure("host reported repaired storage")
	if not await _until(func() -> bool: return _play._storage_wait == null and _play._view.tick > old_tick, 4500):
		return _failure("guest publishes the post-repair view")
	_move_sideways()
	if not await _until(func() -> bool:
			var live := _play._movement.confirmed_scope()
			return (live != null
				and live.state.acknowledged > previous.state.acknowledged),
			4500):
		return _failure("guest view and ordinary movement resumed")
	if not await _capture("guest-released.png"):
		return _failure("retain the guest resume witness")
	print("WP23_ROOM_CURRENCY_GUEST ", JSON.stringify({"passed": true, "run": _play._binding.run_id,
		"held": old_tick, "resumed": _play._view.tick, "pending_visible": expect_amount, "ack_before": previous.state.acknowledged,
		"ack_after": _play._movement.confirmed_scope().state.acknowledged, "balance_during": balance_before,
		"balance_on_resume": _balance(_app._profile)}))
	return true


func _move_sideways() -> void:
	var cursor := get_viewport().get_visible_rect().size * 0.5 + Vector2(0, 54)
	for pressed: bool in [true, false]:
		var input := InputEventMouseButton.new()
		input.position = cursor
		input.global_position = cursor
		input.pressed = pressed
		input.button_index = MOUSE_BUTTON_RIGHT
		get_viewport().push_input(input, true)


func _read_cold(profile_id: String, operation: String, grant_key: String) -> void:
	var store := ProfileStore.new()
	if store.open(profile_id, AppPaths.profiles_root()) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var receipt := store.lookup(operation)
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := clear and _balance(store) > 0
	var grant := {}
	if ProfileMutation.valid_digest(grant_key):
		var apply := store.lookup("apply/" + grant_key)
		var ack := store.lookup("ack/" + grant_key)
		grant = {"applied": apply.status == ProfileStore.CommitResult.COMMITTED,
			"acknowledged": ack.status == ProfileStore.CommitResult.COMMITTED}
	var facts := {"grant": grant, "profile": profile_id, "balance": _balance(store), "clear": clear, "status": receipt.status,
		"digest": receipt.digest, "generation": receipt.generation, "pending_delivery": store.pending_grants().size()}
	passed = store.close() and passed
	facts["passed"] = passed
	print("WP23_ROOM_CURRENCY_COLD ", JSON.stringify(facts))
	get_tree().quit(0 if passed else 1)


func _failure(stage: String) -> bool:
	print("WP23_ROOM_CURRENCY_DIAGNOSTIC ", stage, " tick=", _play._view.tick,
		" status=", _play._status.text, " network=", _play._network)
	return false


static func _balance(store: ProfileStore) -> int:
	return store.balance(COMMON).native_at_scale(0)
