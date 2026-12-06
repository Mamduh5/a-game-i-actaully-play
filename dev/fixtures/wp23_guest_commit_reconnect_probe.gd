extends "res://dev/fixtures/wp23_private_room_probe.gd"
## Verify the original application and acknowledgement in a later room.

const COMMITTED := ProfileStore.CommitResult.COMMITTED
const MISSING := ProfileStore.CommitResult.MISSING

var _spec: Dictionary
var _reported := false


func _ready() -> void:
	var path := OS.get_environment("AGIP_GUEST_COMMIT_SPEC")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		get_tree().quit(1)
		return
	_spec = data
	var args := OS.get_cmdline_user_args()
	if args.size() == 3 and args[0] == "cold":
		_cold(args[1], args[2] == "after")
		return
	super._ready()


func _is_connected() -> bool:
	return super._is_connected() and not _inspect(_app._profile, true).is_empty()


func _back_at_preparation() -> bool:
	if not super._back_at_preparation():
		return false
	if _reported:
		return true
	var visible := _inspect(_app._profile, true)
	if visible.is_empty():
		return false
	_reported = true
	print("WP23_GUEST_COMMIT_RECONNECT ", JSON.stringify(visible))
	return true


func _inspect(store: ProfileStore, final: bool) -> Dictionary:
	var original_run: String = _spec["run"]
	var key: String = _spec["key"]
	var binding := store.grant_binding(original_run, "bob")
	if binding == null or store.identity() not in ["alice", "bob"]:
		return {}
	var host := store.identity() == "alice"
	var applied := store.lookup("apply/" + key)
	var acknowledged := store.lookup("ack/" + key)
	var balance: int = store.balance(ProfileShop.COMMON).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	if not clear:
		return {}
	if host:
		var row := store.grant(key)
		var issue := store.lookup(row.get("issue_op", ""))
		if (applied.status != MISSING or acknowledged.status != (COMMITTED if final else MISSING)
				or row.get("digest") != _spec["signed"] or issue.id != _spec["issue"]
				or issue.digest != _spec["receipt"] or issue.status != COMMITTED):
			return {}
		return {"profile": "alice", "balance": balance, "clear": clear, "generation": acknowledged.generation,
			"digest": acknowledged.digest, "receipt": acknowledged.id,
			"issued": issue.id, "queued": row.get("body") != null}
	var committed: bool = final or _spec["boundary"] == "after"
	if (acknowledged.status != MISSING or not store.grant(key).is_empty()
			or applied.status != (COMMITTED if committed else MISSING)
			or (committed and (applied.digest != _spec["hash"]
				or store.lookup_claim("grant-body/" + String(_spec["signed"])).id != applied.id))):
		return {}
	return {"profile": "bob", "balance": balance, "clear": clear, "generation": applied.generation,
		"digest": applied.digest, "receipt": applied.id, "applied": committed}


func _cold(profile: String, final: bool) -> void:
	var store := ProfileStore.new()
	if store.open(profile) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var receipt := _inspect(store, final)
	var passed := store.close() and not receipt.is_empty()
	print("WP23_GUEST_COMMIT_COLD ", JSON.stringify({"passed": passed, "facts": receipt}))
	get_tree().quit(0 if passed else 1)
