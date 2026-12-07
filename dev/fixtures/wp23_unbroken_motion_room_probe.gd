extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Earn a signed P17 claim using the normal opening, room and movement controls.

const ROSTER := preload("res://src/catalog/starter_roster.tres")
const PouncePilot := preload("res://dev/fixtures/c27_wildborn_pounce_probe.gd")
const DISCOVERY := UnbrokenMotion.ID
const ACCOUNT := "discovery/P17"
const WITNESS := "motion-witness.json"

var _earner_role: String
var _witness: Dictionary = {}
var _witness_error := false
var _observed_tick := -1
var _driven_tick := -1
var _tried_evades: Array[int] = []
var _escaped_windups: Array[int] = []
var _evade: WorldEnemy.Threat
var _motion_counts := Vector2i.ZERO
var _core: Vector2
var _start: Vector2
var _hold := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 7 and args[0] == "cold":
		_cold(args)
		return
	_earner_role = OS.get_environment("AGIP_DISCOVERY_EARNER")
	if _earner_role not in ["host", "guest"]:
		get_tree().quit(1)
		return
	super._ready()


func _choose_shared_preparation() -> bool:
	var learner := _role == _earner_role
	return (_select(_app.get_node("%HeroChoice"), &"H01" if learner else &"H03")
		and _select(_app.get_node("%WeaponChoice"), &"W01" if learner else &"W02"))


func _host() -> bool:
	_panel.get_node("%RoomAddress").text = "127.0.0.1"
	_press(_panel.get_node("%HostPrivate"))
	await get_tree().process_frame
	if not _panel.draining():
		return false
	_press(_panel.get_node("%CopyInvitation"))
	await get_tree().process_frame
	var invitation := DisplayServer.clipboard_get()
	if (invitation.is_empty() or not _write("invitation", invitation) or not _write("ready", "ready")
			or not await _until(_is_connected, 17000)):
		return false
	_press(_panel.get_node("%ConfirmPreparation"))
	var start: Button = _panel.get_node("%StartSharedRun")
	if not await _until(func() -> bool: return not start.disabled, 8000):
		return false
	_press(start)
	if not await _until(_visible_play, 8000) or not await _play_to_receipt():
		return false
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("guest-witness")), 5000):
		return false
	print("WP23_NORMAL_PLAY host-draining")
	_press(_play._end)
	return await _until(_back_at_preparation, 8500)


func _guest() -> bool:
	_panel.get_node("%RoomInvitation").text = FileAccess.get_file_as_string(_folder.path_join("invitation"))
	_press(_panel.get_node("%JoinPrivate"))
	if not await _until(_is_connected, 17000):
		return false
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(_visible_play, 15000) or not await _play_to_receipt():
		return false
	if (not _write("guest-witness", "ready") or not await _until(func() -> bool:
			return is_instance_valid(_play) and _play._host_finished, 8500)):
		return false
	_press(_play._end)
	return await _until(_back_at_preparation, 8500)


func _play_to_receipt() -> bool:
	_play = _panel._play
	_start = _position(_play._view.player)
	var size := float(WorldTopology.MODULE_SIZE)
	_core = (_start / size).floor() * size + Vector2.ONE * size * 0.5
	var profile: ProfileStore = _app._profile
	var deadline := Time.get_ticks_msec() + 16000
	while Time.get_ticks_msec() < deadline and not _play._ending:
		if _witness_error:
			return false
		if _role == "guest" and _witness.is_empty() and FileAccess.file_exists(_folder.path_join(WITNESS)):
			var row: Variant = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join(WITNESS)))
			if row is Dictionary and row.get("run") == String(_play._binding.run_id):
				_witness = row
		if not _witness.is_empty():
			var result := _local_result(profile, _witness.key, _role, _earner_role)
			if not result.is_empty() and (_role == "guest" or _acknowledged(profile)):
				if not await _capture(_role + "-motion.png"):
					return false
				print("WP23_P17_ROOM ", JSON.stringify({"role": _role, "earner": _earner_role,
					"local": result, "authority": _witness if _role == "host" else {}, "evade_inputs": _tried_evades}))
				return true
		elif _role == _earner_role:
			_drive(_play._view)
		elif not _hold:
			_hold = true
			_move_to(_core + Vector2(-113, -104))
		await get_tree().physics_frame
	print("WP23_P17_FAILED ", JSON.stringify({"role": _role, "tick": _play._view.tick,
		"at": str(_position(_play._view.player)), "evade_inputs": _tried_evades,
		"visible_escapes": _escaped_windups, "witness": _witness}))
	return false


func _drive(view: StarterEncounter.View) -> void:
	if view.tick <= _driven_tick:
		return
	_driven_tick = view.tick
	var at := _position(view.player)
	if _evade != null:
		if view.tick <= _evade.impact_tick:
			return
		if at.distance_to(Vector2(_evade.center.x, _evade.center.y)) > _evade.radius + view.player.radius:
			_escaped_windups.append(_evade.start_tick)
		_evade = null
	var threat := _held_threat(view, at)
	var foe := _nearest_starter(view, at)
	if threat != null:
		var escape := _escape(view, at, threat, foe)
		if escape.is_finite():
			_tried_evades.append(threat.impact_tick)
			_evade = threat
			_move_to(escape)
		return
	if view.tick % 3 != 0:
		return
	if not foe.is_finite():
		_move_to(_core + Vector2(55, 38))
		return
	while not _escaped_windups.is_empty() and _escaped_windups[0] < view.tick - UnbrokenMotion.WINDOW:
		_escaped_windups.pop_front()
	if _escaped_windups.size() >= UnbrokenMotion.REQUIRED or view.tick < 22 and foe.distance_to(at) <= 90.0:
		_move_to(foe)
	else:
		_move_to(foe + foe.direction_to(at) * 81.0)


func _held_threat(view: StarterEncounter.View, at: Vector2) -> WorldEnemy.Threat:
	for tell: WorldEnemy.Threat in view.threats:
		if (tell.origin == null and tell.impact_tick > view.tick and tell.impact_tick not in _tried_evades
				and at.distance_to(Vector2(tell.center.x, tell.center.y)) < tell.radius):
			return tell
	return null


func _escape(view: StarterEncounter.View, at: Vector2, tell: WorldEnemy.Threat, foe: Vector2) -> Vector2:
	var threat := Vector2(tell.center.x, tell.center.y)
	var away := foe.direction_to(at) if foe.is_finite() else threat.direction_to(at)
	if away == Vector2.ZERO:
		away = Vector2.LEFT
	for angle: float in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0]:
		var target := at + away.rotated(angle) * 46.0
		if (target.distance_to(threat) > tell.radius + view.player.radius + 3.0
				and not PouncePilot._near_visible_wall(_play._stage, at, target, view.player.radius)
				and not PouncePilot._near_visible_wall(_play._stage, threat, target, 0.0)):
			return target
	return Vector2.INF


static func _nearest_starter(view: StarterEncounter.View, at: Vector2) -> Vector2:
	var nearest := Vector2.INF
	for fighter: StarterEncounter.Fighter in view.others:
		if not fighter.enemy or not String(fighter.id).begins_with("starter/"):
			continue
		var point := _position(fighter)
		if not nearest.is_finite() or at.distance_squared_to(point) < at.distance_squared_to(nearest):
			nearest = point
	return nearest


static func _position(fighter: StarterEncounter.Fighter) -> Vector2:
	return Vector2(fighter.at.x, fighter.at.y)


func _move_to(world: Vector2) -> void:
	var rect := get_viewport().get_visible_rect().grow(-95.0)
	var point := _play._stage.to_global(world).clamp(rect.position, rect.end)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = pressed
		click.position = point
		click.global_position = point
		get_viewport().push_input(click, true)


func _observe_closed_inputs() -> void:
	if not is_instance_valid(_play) or _play._authority == null or not _witness.is_empty():
		return
	var encounter := _play._authority
	var tick := encounter.next_tick() - 1
	if tick <= _observed_tick:
		return
	_observed_tick = tick
	for outcome: Dictionary in encounter.closed_result().outcomes:
		var fact: Variant = outcome.get("discovery")
		if fact is Dictionary and fact.get("discovery") == DISCOVERY:
			_witness_error = not _record_discovery(tick, fact)
			return
	var seat := SharedStarterOpening.HOST if _earner_role == "host" else SharedStarterOpening.GUEST
	var tracker: UnbrokenMotion = encounter._seats[seat].unbroken_motion
	if tracker != null:
		var counts := Vector2i(tracker._strikes.size(), tracker._evasions.size())
		if counts != _motion_counts:
			_motion_counts = counts
			print("WP23_P17_OPEN_WINDOW ", JSON.stringify({"tick": tick, "earner": _earner_role,
				"strikes": counts.x, "evasions": counts.y}))


func _record_discovery(tick: int, fact: Dictionary) -> bool:
	var expected := SharedStarterOpening.HOST if _earner_role == "host" else SharedStarterOpening.GUEST
	var store: ProfileStore = _app._profile
	var run := String(_play._binding.run_id)
	var frontier := store.verified_frontier(run)
	var binding: ProfileGrant.Binding = _play._binding._local if _earner_role == "host" else _play._binding._remote
	var occurrence := "mastery/" + ProfileMutation.sha256(var_to_bytes(fact))
	var fields := binding.fields()
	var key := ProfileGrant._identity([fields[4], run, occurrence, str(ProfileGrant.Kind.DISCOVERY),
		String(DISCOVERY), fields[3], fields[5]])
	var issued := store.lookup_claim("discovery-issue/" + key)
	if (fact.get("owner") != expected or fact.get("verified_at") != tick or frontier.get("tick") != tick
			or frontier.get("operation") != issued.id or issued.status != ProfileStore.CommitResult.COMMITTED):
		print("WP23_P17_BAD_BOUNDARY ", JSON.stringify({"fact": fact, "tick": tick, "frontier": frontier.get("tick")}))
		return false
	_witness = {"run": run, "fact": fact, "tick": tick, "issue": issued.id, "key": key,
		"recipient": binding.recipient, "digest": issued.digest}
	return _write(WITNESS, JSON.stringify(_witness))


func _acknowledged(store: ProfileStore) -> bool:
	var key: String = _witness.key
	var outbox := store.grant(key)
	if _earner_role == "host":
		return outbox.is_empty()
	var ack := store.lookup("ack/" + key)
	if ack.status != ProfileStore.CommitResult.COMMITTED or outbox.is_empty():
		return false
	if outbox.body != null or outbox.issue_op != _witness.issue or outbox.ack_op != ack.id or outbox.recipient != _witness.recipient:
		_witness_error = true
		return false
	_witness["ack_generation"] = ack.generation
	_witness["envelope_digest"] = outbox.digest
	return true


static func _local_result(store: ProfileStore, key: String, role: String, earner: String) -> Dictionary:
	var progression := ProfileProgression.open(store, ROSTER.compile())
	var count: int = store.balance(ACCOUNT).native_at_scale(0)
	var applied := store.lookup("apply/" + key)
	var expected := role == earner
	var status := ProfileProgression.Access.DISCOVERED if expected else ProfileProgression.Access.LOCKED
	if progression.access_to(DISCOVERY) != status or count != int(expected) or progression.preparation_unlocks().get(DISCOVERY, false):
		return {}
	if role == "guest" and applied.status != (ProfileStore.CommitResult.COMMITTED if expected else ProfileStore.CommitResult.MISSING):
		return {}
	return {"profile": store.identity(), "count": count, "discovered": expected, "candidate_eligible": false,
		"discovery_receipt": store.lookup_claim(ACCOUNT).id, "apply": applied.id if applied.status == ProfileStore.CommitResult.COMMITTED else "",
		"apply_digest": applied.digest}


func _cold(args: PackedStringArray) -> void:
	var store := ProfileStore.new()
	if store.open(args[1], AppPaths.profiles_root()) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var result := _local_result(store, args[3], args[5], args[6])
	var issuer := store.lookup(args[4])
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var ack := store.lookup("ack/" + args[3])
	var ack_generation := ack.generation if ack.status == ProfileStore.CommitResult.COMMITTED else -1
	print("WP23_P17_COLD ", JSON.stringify({"local": result, "run": args[2], "clear": clear,
		"issue": issuer.digest, "ack_generation": ack_generation, "pending": store.pending_grants().size()}))
	get_tree().quit(0 if clear and not result.is_empty() and store.close() else 1)
