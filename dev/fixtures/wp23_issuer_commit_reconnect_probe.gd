extends "res://dev/fixtures/wp23_private_room_probe.gd"
## Observe the original operation without starting another earning run.

const COMMITTED := ProfileStore.CommitResult.COMMITTED
const MISSING := ProfileStore.CommitResult.MISSING

var _spec: Dictionary


func _ready() -> void:
	var path := OS.get_environment("AGIP_ISSUER_COMMIT_SPEC")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		get_tree().quit(1)
		return
	_spec = data
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "interrupt-original":
		_interrupt_original.call_deferred(args[1])
		return
	if args.size() == 3 and args[0] == "cold":
		_cold(args[1], args[2] == "reconciled")
		return
	super._ready()


func _is_connected() -> bool:
	return super._is_connected() and not _inspect(_app._profile, true).is_empty()


func _interrupt_original(identity: String) -> void:
	_app = SHELL.instantiate()
	get_tree().root.add_child(_app)
	await get_tree().process_frame
	_app.get_node("%ProfileName").text = identity
	_press(_app.get_node("%OpenProfile"))
	var store: ProfileStore = _app._profile
	if store == null or _app._unfinished_host_run != _spec["run"]:
		get_tree().quit(2)
		return
	var before := _inspect(store, false)
	_press(_app.get_node("%PrepareIdentity"))
	if not await _until(func() -> bool: return _app._local_identity != null, 15000):
		get_tree().quit(2)
		return
	var run: String = _spec["run"]
	var cut := SharedRunInterruption.confirmed_cut(store, run)
	var victory := store.lookup_claim(RunVictoryPayout.receipt_id(run)).status
	var passed: bool = (not before.is_empty() and before == _inspect(store, false)
		and cut.get("reason") == SharedRunInterruption.UNPROVED_RESTART and cut.get("tick") == 0
		and victory == MISSING and _app._layout.visible and "interrupted" in _app._status.text)
	print("WP24_ISSUER_INTERRUPTED_COLD ", JSON.stringify({"profile": identity, "run": run, "cut": cut.get("tick"),
		"queued": before.get("queued", false), "issue_generation": before.get("issue_generation", 0),
		"status": _app._status.text, "passed": passed}))
	_app.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if passed and store.open_connection_id() == 0 else 2)


func _inspect(store: ProfileStore, reconciled: bool) -> Dictionary:
	var key: String = _spec["key"]
	var recipient: String = _spec["recipient"]
	var profile := store.identity()
	var binding := store.grant_binding(_spec["run"], recipient)
	if binding == null or profile not in ["alice", recipient]:
		return {}
	var host := profile == "alice"
	var durable: bool = _spec["boundary"] == "after"
	var applied := store.lookup("apply/" + key)
	var acknowledged := store.lookup("ack/" + key)
	var balance: int = store.balance(ProfileShop.COMMON).native_at_scale(0)
	var session := ProfileOrdinarySession.reopen_status(store)
	if host:
		var issued := store.lookup(_spec["operation"])
		var row := store.grant(key)
		var ack_expected := durable and reconciled
		if (session != ProfileOrdinarySession.ReopenStatus.POSSIBLE_EXPOSURE
				or balance != _spec["issuer_balance"] or applied.status != MISSING
				or issued.status != (COMMITTED if durable else MISSING)
				or acknowledged.status != (COMMITTED if ack_expected else MISSING)
				or row.is_empty() == durable):
			return {}
		if durable:
			if (issued.digest != _spec["issue_digest"] or row.get("digest") != _spec["signed"]
					or row.get("issue_op") != issued.id or (row.get("body") != null) == ack_expected):
				return {}
			if not ack_expected and ProfileMutation.sha256(row["body"]) != _spec["signed"]:
				return {}
			if ack_expected and row.get("ack_op") != acknowledged.id:
				return {}
		for claim: String in _spec["claims"]:
			var held := store.lookup_claim(claim)
			if held.status != issued.status or (durable and held.id != issued.id):
				return {}
		return {"profile": profile, "balance": balance, "session": session, "issue": issued.id,
			"issue_digest": issued.digest, "issue_generation": issued.generation, "queued": row.get("body") != null,
			"ack": acknowledged.id if ack_expected else "", "ack_digest": acknowledged.digest,
			"ack_generation": acknowledged.generation}

	var received := durable and reconciled
	if (session != ProfileOrdinarySession.ReopenStatus.CLEAR or acknowledged.status != MISSING
			or not store.grant(key).is_empty() or applied.status != (COMMITTED if received else MISSING)
			or balance != (_spec["amount"] if received else 0)):
		return {}
	if received and (applied.digest != _spec["application_digest"]
			or store.lookup_claim("grant-body/" + String(_spec["signed"])).id != applied.id):
		return {}
	return {"profile": profile, "balance": balance, "session": session,
		"application": applied.id if received else "", "application_digest": applied.digest,
		"application_generation": applied.generation}


func _cold(profile: String, reconciled: bool) -> void:
	var store := ProfileStore.new()
	if store.open(profile) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var facts := _inspect(store, reconciled)
	var passed := store.close() and not facts.is_empty()
	print("WP23_ISSUER_COMMIT_COLD ", JSON.stringify({"passed": passed, "facts": facts}))
	get_tree().quit(0 if passed else 1)
