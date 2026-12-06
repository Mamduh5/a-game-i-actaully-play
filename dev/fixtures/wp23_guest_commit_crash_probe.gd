extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Stop the disposable recipient at its actual SQLite application commit.

const COMMITTED := ProfileStore.CommitResult.COMMITTED

class BoundaryStore extends ProfileStore:
	var boundary: String
	var signal_path: String
	var original_run: String
	var _award: ProfileMutation

	func commit(mutation: ProfileMutation) -> ProfileStore.Receipt:
		if mutation.id.begins_with("apply/") and mutation.deltas.has(ProfileShop.COMMON):
			_award = mutation
		var receipt := super.commit(mutation)
		_award = null
		return receipt

	func _commit_io() -> bool:
		if _award != null and boundary == "before":
			_pause_for_termination()
		var committed := super._commit_io()
		if committed and _award != null and boundary == "after":
			_pause_for_termination()
		return committed

	func _pause_for_termination() -> void:
		var marker := FileAccess.open(signal_path, FileAccess.WRITE)
		if marker == null:
			return
		var body := ""
		for claim: String in _award.claims:
			if claim.begins_with("grant-body/"):
				body = claim.trim_prefix("grant-body/")
		marker.store_line(JSON.stringify({"boundary": boundary, "run": original_run,
			"operation": _award.id, "amount": _award.deltas[ProfileShop.COMMON].native_at_scale(0),
			"hash": _award.record().sha256_text(), "signed": body}))
		marker.close()
		OS.delay_msec(20000)


func _choose_shared_preparation() -> bool:
	if _role == "guest":
		var existing: ProfileStore = _app._profile
		var profile_name := existing.identity()
		if not existing.close():
			return false
		var replacement := BoundaryStore.new()
		if replacement.open(profile_name) != ProfileStore.OpenResult.OPENED:
			return false
		replacement.boundary = OS.get_environment("AGIP_GUEST_COMMIT_BOUNDARY")
		replacement.signal_path = _folder.path_join("guest-boundary.json")
		var catalog: DefinitionCatalog = _app._catalog
		_app._profile = replacement
		_app._progression = ProfileProgression.open(replacement, catalog)
		_app._shop = ProfileShop.open(replacement, catalog, String(SoloStarterRun.RULES), _app.UPGRADES.build(catalog))
		if _app._progression == null or _app._shop == null or replacement.boundary not in ["before", "after"]:
			return false
	return await super._choose_shared_preparation()


func _host() -> bool:
	_panel.get_node("%RoomAddress").text = "127.0.0.1"
	_press(_panel.get_node("%HostPrivate"))
	await get_tree().process_frame
	if not _panel.draining():
		return false
	_press(_panel.get_node("%CopyInvitation"))
	await get_tree().process_frame
	var invitation := DisplayServer.clipboard_get()
	if invitation.is_empty() or not _write("invitation", invitation) or not _write("ready", "ready"):
		return false
	if not await _until(_is_connected, 17000):
		return false
	var start: Button = _panel.get_node("%StartSharedRun")
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(func() -> bool: return not start.disabled, 8000):
		return false
	_press(start)
	if not await _until(_visible_play, 8000):
		return false
	_play = _panel._play
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("guest-terminated")), 21000):
		return false
	var cut: Variant = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join("guest-boundary.json")))
	if not cut is Dictionary or cut.get("run") != String(_play._binding.run_id):
		return false
	var key: String = cut["operation"].trim_prefix("apply/")
	var store: ProfileStore = _app._profile
	var pending := store.grant(key)
	var issue := store.lookup(pending.get("issue_op", ""))
	if (issue.status != COMMITTED or pending.get("digest") != cut["signed"]
			or not pending.get("body") is PackedByteArray
			or store.lookup("ack/" + key).status != ProfileStore.CommitResult.MISSING):
		return false
	print("WP23_GUEST_COMMIT_ISSUER ", JSON.stringify({"run": cut["run"], "key": key,
		"issue": issue.id, "receipt": issue.digest, "signed": cut["signed"], "pending": true}))
	if not await _capture("issuer-before-reconnect.png"):
		return false
	print("WP23_NORMAL_PLAY host-draining")
	_press(_play._end)
	return await _until(_back_at_preparation, 20000)


func _guest() -> bool:
	_panel.get_node("%RoomInvitation").text = FileAccess.get_file_as_string(_folder.path_join("invitation"))
	_press(_panel.get_node("%JoinPrivate"))
	if not await _until(_is_connected, 17000):
		return false
	var store := _app._profile as BoundaryStore
	store.original_run = String(_panel.ready_binding().run_id)
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(_visible_play, 15000):
		return false
	_play = _panel._play
	var viewport := get_viewport().get_visible_rect()
	var point := viewport.size * 0.5 + Vector2(-22, 0)
	for pressed: bool in [true, false]:
		var move := InputEventMouseButton.new()
		move.button_index = MOUSE_BUTTON_RIGHT
		move.pressed = pressed
		move.position = point
		move.global_position = point
		get_viewport().push_input(move, true)
	await get_tree().create_timer(25.0).timeout
	return false
