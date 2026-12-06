extends "res://dev/fixtures/wp23_room_currency_deadline_probe.gd"
## Repair the guest issuer while the host still has an overdue local receipt.

const PARTIAL_ISSUED := "partial-issued"
const PARTIAL_OBSERVED := "partial-observed"
const GUEST_RELEASED := "guest-applied-release"
const REMOTE_REFUSAL := ("CREATE TEMP TRIGGER r157_refuse_guest BEFORE INSERT ON main.receipts "
	+ "WHEN NEW.operation LIKE 'issue/%' BEGIN SELECT RAISE(ABORT, 'R153 currency receipt refused'); END")


func _play_and_choose(label: String) -> bool:
	if label == "host" and not ProfileStore._query(_app._profile._db, REMOTE_REFUSAL):
		return _failure("install the guest receipt refusal")
	return await super._play_and_choose(label)


func _host_storage_wait(store: ProfileStore) -> bool:
	var authority := _play._authority
	var local: OrdinaryCurrency = authority._earning_accounts[SharedStarterOpening.HOST]
	var remote: OrdinaryCurrency = authority._earning_accounts[SharedStarterOpening.GUEST]
	var oldest := local.oldest_eligible_usec()
	if oldest < 0 or not await _until(func() -> bool:
			return _play._status.text.begins_with("Saving run progress"), 6500):
		return _failure("hold on the actual deadline")
	var age := Time.get_ticks_usec() - oldest
	var held := _play._view.tick
	var guest_amount := remote.pending_amount()
	var host_amount := local.pending_amount()
	var local_keys: Array[String] = local._in_flight.keys()
	var remote_keys: Array[String] = remote._in_flight.keys()
	if (age < OrdinaryCurrency.MAX_AGE_USEC or guest_amount.sign_value <= 0 or host_amount.sign_value <= 0
			or local_keys.size() != 1 or remote_keys.size() != 1):
		return _failure("both exact drafts remain pending")
	var local_batch: OrdinaryCurrency.Batch = local._in_flight[local_keys[0]]
	var remote_batch: OrdinaryCurrency.Batch = remote._in_flight[remote_keys[0]]
	var guest_key: String = remote_batch.mutation.grants[0].key
	if (store.lookup(local_keys[0]).status != ProfileStore.CommitResult.MISSING
			or store.lookup(remote_keys[0]).status != ProfileStore.CommitResult.MISSING
			or not _write(HOLD, JSON.stringify({"guest_pending": guest_amount.native_at_scale(0), "tick": held}))
			or not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(GUEST_HELD)), 5500)):
		return _failure("guest observed the original pending amount")
	if not ProfileStore._query(store._db, "DROP TRIGGER r157_refuse_guest"):
		return _failure("repair the guest issuer")
	if not await _until(func() -> bool:
			return (remote.pending_amount().sign_value == 0
				and store.lookup("ack/" + guest_key).status == ProfileStore.CommitResult.COMMITTED), 5000):
		return _failure("guest applies and acknowledges while the host waits")
	if (_play._view.tick != held or local._in_flight.get(local_keys[0]) != local_batch
			or store.lookup(local_keys[0]).status != ProfileStore.CommitResult.MISSING
			or store.lookup(remote_keys[0]).digest != remote_batch.digest
			or not _write(PARTIAL_ISSUED, "ready")):
		return _failure("original guest receipt committed without reopening the host tick")
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(PARTIAL_OBSERVED)), 5000):
		return _failure("guest read the partial repair")
	if not ProfileStore._query(store._db, Remove):
		return _failure("repair the host issuer")
	if not await _until(func() -> bool:
			return (_play._view.tick > held and store.lookup(local_keys[0]).status == ProfileStore.CommitResult.COMMITTED),
			5000):
		return _failure("resume from the original local receipt")
	if store.lookup(local_keys[0]).digest != local_batch.digest or not _write(RELEASE, "ready"):
		return _failure("confirm the original local receipt")
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(GUEST_RELEASED)), 7000):
		return _failure("guest observed the resumed room before host departure")
	print("WP23_PARTIAL_REPAIR_ISSUER ", JSON.stringify({"age_usec": age, "held": held, "resumed": _play._view.tick,
		"operation": local_keys[0], "local_digest": local_batch.digest, "guest_key": guest_key,
		"guest_issue": remote_keys[0], "guest_digest": remote_batch.digest,
		"host_pending": host_amount.native_at_scale(0), "guest_pending": guest_amount.native_at_scale(0)}))
	return true


func _guest_storage_wait() -> bool:
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(HOLD)), 8500):
		return _failure("issuer reported the initial wait")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join(HOLD)))
	if not await _until(func() -> bool:
			return _play._storage_wait != null and _play._storage_wait.pending.sign_value > 0, 4000):
		return _failure("guest initially sees pending currency")
	var initial: int = _play._storage_wait.pending.native_at_scale(0)
	var tick := _play._view.tick
	if (initial != int(info["guest_pending"]) or _balance(_app._profile) != 0
			or not await _capture("guest-before-partial.png") or not _write(GUEST_HELD, "ready")):
		return _failure("guest holds its pre-application frame")
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(PARTIAL_ISSUED)), 5500):
		return _failure("issuer reported the partial repair")
	var refreshed := await _until(func() -> bool:
			return _play._storage_wait != null and _play._storage_wait.pending.sign_value == 0, 1800)
	if (_play._storage_wait == null or _play._view.tick != tick or _balance(_app._profile) != initial
			or not _play._status.text.begins_with("Saving run progress")
			or not await _capture("guest-after-partial.png") or not _write(PARTIAL_OBSERVED, "ready")):
		return _failure("guest balance settles while the original frame stays held")
	var shown: int = _play._storage_wait.pending.native_at_scale(0)
	if _play._status.text.contains("Common currency pending") != (shown > 0):
		return _failure("guest text agrees with the scoped pending amount")
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(RELEASE)), 6500):
		return _failure("issuer reported the final repair")
	if not await _until(func() -> bool: return _play._storage_wait == null and _play._view.tick > tick, 4500):
		return _failure("release the guest view once both transactions commit")
	print("WP23_PARTIAL_REPAIR_GUEST ", JSON.stringify({"held": tick, "resumed": _play._view.tick,
		"initial_pending": initial, "after_partial": shown, "balance": _balance(_app._profile), "refreshed": refreshed}))
	return _write(GUEST_RELEASED, "ready")
