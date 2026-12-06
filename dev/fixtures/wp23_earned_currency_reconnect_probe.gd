extends "res://dev/fixtures/wp23_private_room_probe.gd"
## Reconnect the original issuer and recipient after ordinary play left earned grants queued.

const ISSUER := "alice"
const RECIPIENT := "bob"
const COMMON := ProfileShop.COMMON
const COMMITTED := ProfileStore.CommitResult.COMMITTED
const MISSING := ProfileStore.CommitResult.MISSING

var _instructions := {}
var _reported := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var path := OS.get_environment("AGIP_RECONNECT_EARNED_SPEC")
	var body: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not body is Dictionary or not body.get("awards") is Array or body["awards"].size() != 2:
		get_tree().quit(1)
		return
	_instructions = body
	if args.size() == 2 and args[0] == "cold":
		_cold(args[1])
		return
	super._ready()


func _is_connected() -> bool:
	return super._is_connected() and not _result(_app._profile, true).is_empty()


func _back_at_preparation() -> bool:
	if not super._back_at_preparation():
		return false
	if _reported:
		return true
	var store: ProfileStore = _app._profile
	var result := _result(store, true)
	var status := _app.get_node("%ProfileStatus") as Label
	if result.is_empty() or not status.text.contains("Common currency %d" % result["balance"]):
		return false
	_reported = true
	print("WP23_EARNED_RECONNECT ", JSON.stringify({"passed": true, "role": _role, "result": result}))
	return true


func _cold(profile_id: String) -> void:
	var store := ProfileStore.new()
	if store.open(profile_id, AppPaths.profiles_root()) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var final := OS.get_environment("AGIP_RECONNECT_EARNED_FINAL") == "1"
	var result := _result(store, final)
	var closed := store.close()
	var passed := not result.is_empty() and closed
	print("WP23_EARNED_COLD ", JSON.stringify({"passed": passed, "result": result}))
	get_tree().quit(0 if passed else 1)


func _result(store: ProfileStore, final: bool) -> Dictionary:
	var original_run: String = _instructions["run"]
	var binding := store.grant_binding(original_run, RECIPIENT)
	var local := store.identity()
	var issuer := local == ISSUER
	if (binding == null or local not in [ISSUER, RECIPIENT]
			or ProfileOrdinarySession.reopen_status(store) != ProfileOrdinarySession.ReopenStatus.CLEAR):
		return {}
	var ledger := {}
	for item: Dictionary in _instructions["awards"]:
		var key: String = item["key"]
		var digest: String = item["digest"]
		var operation := ("ack/" if issuer else "apply/") + key
		var receipt := store.lookup(operation)
		var other := store.lookup(("apply/" if issuer else "ack/") + key)
		var settled := final or not issuer
		if other.status != MISSING or receipt.status != (COMMITTED if settled else MISSING):
			return {}
		var row := {"receipt": receipt.id if settled else "", "generation": receipt.generation,
			"receipt_digest": receipt.digest}
		if issuer:
			if not _check_issued(store, binding, key, digest, receipt, final, row):
				return {}
		elif not store.grant(key).is_empty() or store.lookup_claim("grant-body/" + digest).id != receipt.id:
			return {}
		ledger[key] = row
	return {"profile": local, "balance": store.balance(COMMON).native_at_scale(0), "awards": ledger,
		"run": original_run, "pending": store.pending_grants().size()}


static func _check_issued(store: ProfileStore, binding: ProfileGrant.Binding, key: String, digest: String,
		receipt: ProfileStore.Receipt, final: bool, row: Dictionary) -> bool:
	var outbox := store.grant(key)
	if (outbox.get("recipient") != RECIPIENT or outbox.get("digest") != digest
			or store.lookup(outbox.get("issue_op", "")).status != COMMITTED):
		return false
	row["issue"] = outbox.issue_op
	row["signed"] = digest
	row["queued"] = outbox.get("body") != null
	if final:
		return not row["queued"] and outbox.get("ack_op") == receipt.id
	var grant := ProfileGrant.open_authorization(outbox.get("body", PackedByteArray()), binding)
	if grant == null or grant.key != key or grant.digest != digest or grant.kind != ProfileGrant.Kind.CURRENCY or grant.award != COMMON:
		return false
	row["common"] = grant.amount.native_at_scale(0)
	return row["common"] > 0
