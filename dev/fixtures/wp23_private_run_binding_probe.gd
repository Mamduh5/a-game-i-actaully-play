extends "res://dev/fixtures/wp23_private_entry_probe.gd"
## Retain the same run binding over the READY connection in both native roles.

const CATALOG := &"V42.6-R1-starter-21-architect-expanded"
const RULES := SoloStarterRun.RULES

var _binding: PrivateRunBinding
var _wrong_binding: PrivateRunBinding
var _fingerprint: String
var _refused := false
var _scope_refused := false


func _open_entry() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 4 and args[0] == "read-binding":
		_read_binding(args[1], args[2], args[3])
		return
	await super._open_entry()


func _run_token(host_profile: String) -> PackedByteArray:
	return ("wp23-private-run-binding/" + host_profile).sha256_buffer()


func _read_binding(profile_id: String, authority: String, recipient: String) -> void:
	var store := ProfileStore.new()
	if store.open(profile_id) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var run := "coop-" + _run_token(authority).hex_encode()
	var receipt := store.lookup(ProfileGrant.binding_id(run, recipient))
	var binding := receipt.grant_binding
	var passed := (receipt.status == ProfileStore.CommitResult.COMMITTED and binding != null
		and binding.run == run and binding.rules == String(RULES) and binding.catalog == String(CATALOG)
		and binding.recipient == recipient and store.close())
	print("WP23_PRIVATE_RUN_BINDING_COLD ", JSON.stringify({"passed": passed, "profile": profile_id,
		"authority": authority, "recipient": recipient, "digest": receipt.digest}))
	get_tree().quit(0 if passed else 1)


func _poll_host() -> void:
	var batch := _entry.poll_host()
	if batch.failure or batch.rejected > 0:
		_finish(false)
		return
	if not batch.admitted.is_empty() and not _begin_binding(true):
		_finish(false)
		return
	if _binding != null and not _sent:
		var offer := _binding.host_offer()
		if not offer.is_empty():
			_sent = _entry.host_socket().send(_entry.guest_connection, LINK, 1, offer) == OK
			if not _sent or _binding.host_grants() != null:
				_finish(false)
				return
	for command: NativeSessionHost.Command in batch.commands:
		if not _sent or _received or not _binding.receive_acknowledgement(command):
			_finish(false)
			return
		_received = true
		var profile: ProfileStore = _app._profile
		var local := profile.lookup(ProfileGrant.binding_id(String(_binding.run_id), profile.identity()))
		var remote_peer := _binding.host_grants().paired_profile(_entry.guest_connection)
		var remote := profile.lookup(ProfileGrant.binding_id(String(_binding.run_id), remote_peer))
		_retained = local.status == ProfileStore.CommitResult.COMMITTED and remote.status == ProfileStore.CommitResult.COMMITTED
		if not _retained or _entry.host_socket().send(_entry.guest_connection, LINK, 2, _probe) != OK:
			_finish(false)
			return
	if batch.departures > 0:
		_departed = true
		print("WP23_PRIVATE_RUN_BINDING host-draining")
		_entry.close()
	if _departed and not _entry.is_open():
		_finish(_retained and _received and _binding.host_grants() == null)


func _poll_guest() -> void:
	var batch := _entry.poll_guest()
	if batch.failure:
		_finish(false)
		return
	if batch.admitted and not _begin_binding(false):
		_finish(false)
		return
	for frame: NativeSessionFrame in batch.frames:
		if _sent:
			_received = frame.payload == _probe
			_entry.close()
		elif not _hold_then_confirm(frame):
			_finish(false)
			return
	if batch.ended:
		_departed = true
		_finish(_retained and _sent and _received and _refused and _scope_refused and _binding.guest_grants() == null)


func _begin_binding(hosting: bool) -> bool:
	var profile: ProfileStore = _app._profile
	var identity: ProfileLocalIdentity = _app._local_identity
	_fingerprint = OS.get_cmdline_user_args()[3]
	if (not _entry.owns_pairing(profile, identity, _fingerprint)
			or _entry.owns_pairing(profile, null, _fingerprint)
			or _entry.owns_pairing(profile, identity, "0".repeat(64))):
		return false
	if hosting:
		_binding = PrivateRunBinding.host(_entry, profile, identity, _fingerprint, RULES, CATALOG)
		return (_binding != null and _binding.host_grants() == null
			and PrivateRunBinding.guest(_entry, profile, identity, _fingerprint, RULES, CATALOG) == null)
	_binding = PrivateRunBinding.guest(_entry, profile, identity, _fingerprint, RULES, CATALOG)
	_wrong_binding = PrivateRunBinding.guest(_entry, profile, identity, _fingerprint, RULES, &"different-roster")
	return (_binding != null and _wrong_binding != null and _binding.guest_grants() == null
		and PrivateRunBinding.host(_entry, profile, identity, _fingerprint, RULES, CATALOG) == null)


func _hold_then_confirm(frame: NativeSessionFrame) -> bool:
	var profile: ProfileStore = _app._profile
	var operation := ProfileGrant.binding_id(String(_binding.run_id), profile.identity())
	var stale := NativeSessionFrame.read(NativeSessionFrame.pack(LINK, _entry.generation + 1, 1, frame.payload),
		NativeSessionFrame.channel(LINK))
	_scope_refused = (_wrong_binding.receive_offer(frame).is_empty() and _binding.receive_offer(stale).is_empty()
		and profile.lookup(operation).status == ProfileStore.CommitResult.MISSING)
	if not profile._db.call(&"query", "BEGIN IMMEDIATE"):
		return false
	_refused = _binding.receive_offer(frame).is_empty() and _binding.guest_grants() == null
	if not profile._db.call(&"query", "ROLLBACK"):
		return false
	var ack := _binding.receive_offer(frame)
	var receipt := profile.lookup(operation)
	_retained = (not ack.is_empty() and _binding.guest_grants() != null and receipt.status == ProfileStore.CommitResult.COMMITTED
		and _binding.receive_offer(frame) == ack and profile.lookup(operation).generation == receipt.generation)
	_sent = _retained and _entry.guest_socket().send(LINK, 1, ack) == OK
	return _sent


func _finish(passed: bool) -> void:
	if _finished:
		return
	_finished = true
	set_process(false)
	print("WP23_PRIVATE_RUN_BINDING ", JSON.stringify({"passed": passed, "role": _role, "retained": _retained,
		"sent": _sent, "received": _received, "departed": _departed, "refused": _refused, "scope_refused": _scope_refused}))
	if passed:
		_app.request_orderly_quit()
	else:
		if _entry != null:
			_entry.close()
		get_tree().quit(1)
