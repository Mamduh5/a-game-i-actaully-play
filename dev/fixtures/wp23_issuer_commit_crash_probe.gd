extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Pause the original issuer at the SQLite commit for an earned guest grant.

var _require_interruption := OS.get_environment("AGIP_WP24_ISSUER_INTERRUPTION") == "1"

class IssuerStore extends ProfileStore:
	var boundary: String
	var signal_path: String
	var original_run: String
	var _issued: Dictionary

	func commit(mutation: ProfileMutation) -> ProfileStore.Receipt:
		_issued = _describe_ordinary_guest_issue(mutation)
		var receipt := super.commit(mutation)
		_issued.clear()
		return receipt

	func _describe_ordinary_guest_issue(mutation: ProfileMutation) -> Dictionary:
		if (mutation.grants.size() != 1 or mutation.claims.is_empty()
				or not mutation.claims[0].begins_with("ordinary-source/")):
			return {}
		var entry := mutation.grants[0]
		var authorization := ProfileGrant.open_authorization(entry.envelope, grant_binding(original_run, entry.recipient))
		if (authorization == null or authorization.kind != ProfileGrant.Kind.CURRENCY
				or authorization.award != ProfileShop.COMMON or authorization.issue_id() != mutation.id):
			return {}
		return {"boundary": boundary, "run": original_run, "recipient": entry.recipient,
			"key": entry.key, "operation": mutation.id, "issue_digest": mutation.record().sha256_text(),
			"signed": authorization.digest, "application_digest": authorization.application().record().sha256_text(),
			"amount": authorization.amount.native_at_scale(0), "claims": mutation.claims,
			"issuer_balance": balance(ProfileShop.COMMON).native_at_scale(0)}

	func _commit_io() -> bool:
		if not _issued.is_empty() and boundary == "before":
			_signal_and_pause()
		var committed := super._commit_io()
		if committed and not _issued.is_empty() and boundary == "after":
			_signal_and_pause()
		return committed

	func _signal_and_pause() -> void:
		var marker := FileAccess.open(signal_path, FileAccess.WRITE)
		if marker == null:
			return
		marker.store_line(JSON.stringify(_issued))
		marker.close()
		OS.delay_msec(20000)


func _choose_shared_preparation() -> bool:
	if _role == "host":
		var existing: ProfileStore = _app._profile
		var profile_name := existing.identity()
		if not existing.close():
			return false
		var replacement := IssuerStore.new()
		if replacement.open(profile_name) != ProfileStore.OpenResult.OPENED:
			return false
		replacement.boundary = OS.get_environment("AGIP_ISSUER_COMMIT_BOUNDARY")
		replacement.signal_path = _folder.path_join("issuer-boundary.json")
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
	var store := _app._profile as IssuerStore
	store.original_run = String(_panel.ready_binding().run_id)
	var start: Button = _panel.get_node("%StartSharedRun")
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(func() -> bool: return not start.disabled, 8000):
		return false
	_press(start)
	await get_tree().create_timer(30.0).timeout
	return false


func _guest() -> bool:
	_panel.get_node("%RoomInvitation").text = FileAccess.get_file_as_string(_folder.path_join("invitation"))
	_press(_panel.get_node("%JoinPrivate"))
	if not await _until(_is_connected, 17000):
		return false
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(_visible_play, 15000):
		return false
	_play = _panel._play
	var point := get_viewport().get_visible_rect().size * 0.5 + Vector2(-22, 0)
	for pressed: bool in [true, false]:
		var move := InputEventMouseButton.new()
		move.button_index = MOUSE_BUTTON_RIGHT
		move.pressed = pressed
		move.position = point
		move.global_position = point
		get_viewport().push_input(move, true)
	if _require_interruption:
		if not await _observe_interrupted_guest():
			return false
	elif not await _until(func() -> bool:
			return is_instance_valid(_play) and _play._status.text == "Connection to the host ended.", 40000):
		return false
	if not await _capture("issuer-disconnected.png"):
		return false
	print("WP23_ISSUER_DISCONNECTED ", JSON.stringify({"status": _play._status.text, "host_finished": _play._host_finished}))
	_press(_play._end)
	return await _until(_back_at_preparation, 11000)


func _observe_interrupted_guest() -> bool:
	if not await _until(func() -> bool: return _play._suspended and _panel._link_recovery != null, 30000):
		return false
	var held := _play._view.tick
	var run := _play._binding.run_id
	var deadline := _panel._link_recovery.deadline()
	if not await _until(func() -> bool: return _play._ending, 185000):
		return false
	var elapsed := Time.get_ticks_msec() - deadline + RunRecoveryWindow.RETURN_MSEC
	var balance: int = _app._profile.balance(ProfileShop.COMMON).native_at_scale(0)
	var passed := (elapsed >= RunRecoveryWindow.RETURN_MSEC and held == _play._view.tick and held > 0
		and balance == 0 and not _play._network and not _play._router.is_processing_input()
		and not _play._host_finished and _play._status.text.begins_with("Run interrupted"))
	print("WP24_ISSUER_GUEST_INTERRUPTION ", JSON.stringify({"run": run, "elapsed_msec": elapsed,
		"held": held, "after": _play._view.tick, "balance": balance, "passed": passed}))
	return passed
