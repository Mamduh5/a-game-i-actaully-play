extends "res://dev/fixtures/wp23_private_room_probe.gd"
## Native grant dispatch from a genuine Piercing Mastery input lane.

const Trial := preload("res://dev/fixtures/wp23_shared_discovery_trial.gd")
const ACCOUNT := "discovery/W04"
const Commit := ProfileStore.CommitResult


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 3 and args[0] == "read":
		_read_cold(args[1], args[2])
	else:
		super._ready()


func _exercise_shared_host() -> bool:
	var binding := _panel.ready_binding()
	var learner := StringName(OS.get_environment("AGIP_DISCOVERY_EARNER"))
	var store: ProfileStore = _app._profile
	var encounter := Trial.create(store, binding._signer, binding._local, binding._remote, learner)
	if encounter == null or learner not in [Trial.HOST, Trial.GUEST]:
		return false
	var opening := store.verified_frontier(String(binding.run_id))
	var fact := {}
	while encounter.next_tick() <= 60 and fact.is_empty():
		if not encounter.close_tick():
			return false
		for outcome: Dictionary in encounter.closed_result()["outcomes"]:
			if outcome.has("discovery"):
				fact = outcome["discovery"]
	if fact.get("owner") != learner or fact.get("discovery") != Trial.SPEAR:
		return false
	var saved := store.verified_frontier(String(binding.run_id))
	var group := store.lookup(saved.get("operation", ""))
	if opening.get("tick") != 0 or saved.get("tick") != encounter.next_tick() - 1 or group.status != Commit.COMMITTED:
		return false
	var issuer := {"tick": saved.tick, "run": binding.run_id, "earner": learner, "key": ""}
	if learner == Trial.GUEST:
		var pending := store.pending_grants()
		if pending.size() != 1 or pending[0].recipient != binding._remote.recipient:
			return false
		var item := ProfileGrant.open_authorization(pending[0].body, binding._remote)
		if item == null or item.award != String(Trial.SPEAR):
			return false
		issuer["key"] = item.key
		if not await _until(func() -> bool: return store.pending_grants().is_empty(), 6500):
			return false
		var ack := store.lookup("ack/" + item.key)
		if ack.status != Commit.COMMITTED or store.grant(item.key)["body"] != null:
			return false
		issuer["ack_generation"] = ack.generation
	var local: int = store.balance(ACCOUNT).native_at_scale(0)
	issuer["local"] = local
	print("WP23_SHARED_DISCOVERY ", JSON.stringify(issuer))
	return local == int(learner == Trial.HOST) and encounter.settle_orderly_quit()


func _guest() -> bool:
	_panel.get_node("%RoomInvitation").text = FileAccess.get_file_as_string(_folder.path_join("invitation"))
	_press(_panel.get_node("%JoinPrivate"))
	if not await _until(_is_connected, 14000) or not await _capture("guest-connected.png"):
		return false
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("connected")), 8500):
		return false
	var store: ProfileStore = _app._profile
	var balance: int = store.balance(ACCOUNT).native_at_scale(0)
	var learner := StringName(OS.get_environment("AGIP_DISCOVERY_EARNER"))
	var progression := ProfileProgression.open(store, _app._catalog)
	var discovered := progression.access_to(Trial.SPEAR) == ProfileProgression.Access.DISCOVERED
	var run := _panel.ready_binding().run_id
	print("WP23_SHARED_DISCOVERY_GUEST ", JSON.stringify({"run": run, "local": balance, "discovered": discovered}))
	if balance != int(learner == Trial.GUEST) or discovered != (learner == Trial.GUEST):
		return false
	_press(_panel.get_node("%LeaveRoom"))
	return await _until(_back_at_preparation, 6000)


func _read_cold(name: String, run: String) -> void:
	var store := ProfileStore.new()
	if store.open(name, AppPaths.profiles_root()) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var catalog := Trial.ROSTER.compile()
	var progression := ProfileProgression.open(store, catalog)
	var frontier := store.verified_frontier(run)
	var status := ProfileOrdinarySession.reopen_status(store)
	var facts := {"profile": name, "local": store.balance(ACCOUNT).native_at_scale(0),
		"clear": status == ProfileOrdinarySession.ReopenStatus.CLEAR,
		"frontier": frontier.get("tick", -1), "pending": store.pending_grants().size(),
		"discovered": progression.access_to(Trial.SPEAR) == ProfileProgression.Access.DISCOVERED}
	print("WP23_SHARED_DISCOVERY_COLD ", JSON.stringify(facts))
	get_tree().quit(0 if store.close() else 1)
