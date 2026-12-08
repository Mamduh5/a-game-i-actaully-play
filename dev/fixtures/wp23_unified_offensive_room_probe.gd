extends "res://dev/fixtures/c27_wildborn_room_probe.gd"
## Two ordinary seats share combat and XP. Only the seat with all three sources earns P18.

const ROSTER := preload("res://src/catalog/starter_roster.tres")
const DISCOVERY := CombatConvergence.ID
const POWERS := [SketchFamiliar.FAMILY, SpinningBlade.ID, SpectralLance.FAMILY, RunicMines.FAMILY]
const ELITES := [WildbornBites.RAZOR, WildbornPounces.DREADSTALKER, WildbornQuills.QUILLSTORM]
const WITNESS := "unified-offensive.json"
const CONTACTS := "original-contacts.json"
const DISCOVERY_RECOVERY_VIEW := "guest-discovery-recovery-view"
const DISCOVERY_PARKED := "host-discovery-parked"

var _earner_role: String
var _active: StringName
var _witness := {}
var _witness_error: String
var _contacts := {}
var _contact_tick := -1
var _park_discovery := OS.get_environment("AGIP_WP24_SETTLED_DISCOVERY_PARK") == "1"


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
	if (not _select(_app.get_node("%HeroChoice"), &"H01" if learner else &"H03")
			or not _select(_app.get_node("%WeaponChoice"), &"W01" if learner else &"W02")):
		return false
	_press(_app.get_node("%ChooseCandidates"))
	await get_tree().process_frame
	var editor := _app.get_node("CandidateEditor") as RunProgressionPanel
	var powers: Array = POWERS if learner else [SpectralLance.FAMILY]
	for index: int in powers.size():
		if not _select(editor._candidates[index], powers[index]):
			return false
	_press(editor.find_child("ApplyCandidates", true, false))
	await get_tree().process_frame
	return not editor.visible


func _initial_reward_card() -> Button:
	if _role != _earner_role:
		return super._initial_reward_card()
	for power: StringName in POWERS:
		var title := "%s · Rank 1" % ROSTER.display_names[power]
		for child: Node in _play._panel._content.get_children():
			if child is Button and child.text == title:
				_active = power
				return child
	print("WP23_P18_NO_ACTIVE_OFFER ", _role)
	return null


func _exercise_opening_manual() -> bool:
	return _role != _earner_role


func _opening_manual_complete() -> bool:
	var observer := SharedStarterOpening.HOST if _earner_role == "guest" else SharedStarterOpening.GUEST
	return _manual.has(observer)


func _after_host_play(authority: StarterEncounter) -> bool:
	if not _park_discovery:
		return true
	var observation := _folder.path_join(DISCOVERY_RECOVERY_VIEW)
	if not await _until(func() -> bool: return FileAccess.file_exists(observation), 6500):
		return _failed("guest discovery recovery observation")
	var run := _play._binding.run_id
	var generation := _panel.game_generation()
	var epoch := _play._view.epoch
	var tick := authority.next_tick() - 1
	print("WP24_DISCOVERY_PARKING")
	if not _panel._begin_link_recovery(true):
		return _failed("host park after the signed discovery")
	_panel._next_recovery_attempt = Time.get_ticks_msec() + 1000
	if (not await _until(func() -> bool: return _play._parked_admission_saved, 4000)
			or not _play._suspended or authority.next_tick() - 1 != tick):
		return _failed("parked discovery cut")
	print("WP24_DISCOVERY_PARK ", JSON.stringify({"run": run, "generation": generation, "epoch": epoch,
		"tick": tick, "request": FileAccess.get_file_as_string(observation)}))
	if not _write(DISCOVERY_PARKED, "ready"):
		return false
	return await _until(func() -> bool:
		return _play._network and not _play._suspended and authority.next_tick() > tick + 1, 18000)


func _before_guest_exit() -> bool:
	if not _park_discovery:
		return true
	var observed := _play._observed_frontier
	if observed == null or observed.tick <= 0:
		return _failed("closed guest discovery view")
	var request := observed.packet(SharedRecoveryFrame.Stage.REQUEST, _play._binding.run_id)
	if not _write(DISCOVERY_RECOVERY_VIEW, request.hex_encode()):
		return false
	var parked := _folder.path_join(DISCOVERY_PARKED)
	return await _until(func() -> bool:
		return (FileAccess.file_exists(parked) and _play._network and not _play._suspended
			and _play._observed_frontier.baseline > observed.baseline), 20000)


func _walk(target: Vector2, deadline_msec: int) -> bool:
	if target.distance_to(_core) < 100.0:
		return await super._walk(target, deadline_msec)
	if _role != _earner_role:
		return true
	var axis := _core.direction_to(target)
	for point: Vector2 in [_core + axis * 105.0, _core + axis * 151.0, target]:
		var deadline := Time.get_ticks_msec() + deadline_msec
		while Time.get_ticks_msec() < deadline and _position().distance_to(point) > 12.0:
			_click_at(point, MOUSE_BUTTON_RIGHT)
			await get_tree().create_timer(0.16).timeout
		if _position().distance_to(point) > 12.0:
			print("WP23_P18_ROUTE ", JSON.stringify({"role": _role, "goal": point, "core": _core, "at": _position()}))
			return false
	return true


func _fight(label: String, direction: Vector2) -> bool:
	var deadline := Time.get_ticks_msec() + 22000
	var manual_until := 0
	var last_stall := -1
	while Time.get_ticks_msec() < deadline and not _play._ending:
		if not _witness_error.is_empty():
			return _failed(_witness_error)
		_read_witness()
		var local := _settled_result(label)
		if not local.is_empty():
			return await _capture_result(label, local, "unified")
		var view := _play._view
		if view == null or view.defeated:
			return _failed("learner attempt ended before the signed discovery")
		if label == "guest":
			var scope := _play._movement.confirmed_scope()
			if scope != null and scope.state.tick - view.tick > 40 and scope.state.tick > last_stall + 50:
				last_stall = scope.state.tick
				print("WP23_P18_STALE_VIEW ", JSON.stringify({"view": view.tick, "state": scope.state.tick,
					"baseline": scope.state.baseline, "resync": _play._movement.needs_baseline()}))
		var at := _position()
		if label != _earner_role:
			_click_at(_core + direction * 118.0, MOUSE_BUTTON_RIGHT)
		elif _witness.is_empty():
			var elite := _closest_elite(view, at)
			var goal := _core + direction * 265.0 if elite == null else Vector2(elite.at.x, elite.at.y)
			if view.manual_ready and view.tick >= manual_until:
				for target: StarterEncounter.Fighter in view.others:
					if target.id not in ELITES:
						continue
					var center := Vector2(target.at.x, target.at.y)
					if at.distance_to(center) < 85.0 and _sources_aligned(target.id, view.tick):
						_click_at(center, MOUSE_BUTTON_LEFT)
						manual_until = view.tick + 9
						print("WP23_P18_MANUAL ", JSON.stringify({"tick": view.tick, "target": target.id,
							"contacts": _contacts.get(target.id)}))
						break
			var horizon := Pilot._threat_horizon(view, at)
			_click_at(_escape(view, at) if horizon > view.tick else goal, MOUSE_BUTTON_RIGHT)
		await get_tree().create_timer(0.07).timeout
	return _failed("discovery deadline for %s, contacts %s" % [_active, _contacts])


func _read_witness() -> void:
	if _witness.is_empty() and FileAccess.file_exists(_folder.path_join(WITNESS)):
		var received: Variant = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join(WITNESS)))
		if received is Dictionary and received.get("run") == String(_play._binding.run_id):
			_witness = received


func _settled_result(label: String) -> Dictionary:
	if _witness.is_empty():
		return {}
	var store: ProfileStore = _app._profile
	var local := _local_result(store, _witness.key, label, _earner_role)
	return local if not local.is_empty() and (label == "guest" or _acknowledged(store)) else {}


func _capture_result(label: String, local: Dictionary, image: String) -> bool:
	if not await _capture("%s-%s.png" % [label, image]):
		return false
	print("WP23_%s_ROOM " % _discovery_id(), JSON.stringify({"role": label, "earner": _earner_role, "local": local,
		"active": _active, "authority": _witness if label == "host" else {}}))
	return true


func _discovery_id() -> StringName:
	return DISCOVERY


func _eligible_discovery(fact: Dictionary, _outcomes: Array) -> bool:
	return fact.get("target") in ELITES


func _observe_closed_inputs() -> void:
	super._observe_closed_inputs()
	if not _watch_pack or not _witness.is_empty() or not is_instance_valid(_play) or _play._authority == null:
		return
	var store: ProfileStore = _app._profile
	var expected := SharedStarterOpening.HOST if _earner_role == "host" else SharedStarterOpening.GUEST
	var closed := _play._authority.next_tick() - 1
	if closed <= _contact_tick:
		return
	_contact_tick = closed
	var changed := false
	var outcomes: Array = _play._authority.closed_result().outcomes
	for outcome: Dictionary in outcomes:
		var target: StringName = outcome.get("target", &"")
		var family: StringName = outcome.get("family", &"")
		if (target in ELITES and outcome.get("damage") and outcome.get("owner") == expected
				and (family == &"W01" or family in POWERS)):
			var contacts: Dictionary = _contacts.get_or_add(target, {})
			contacts[family] = closed
			changed = true
		var fact: Variant = outcome.get("discovery")
		if not fact is Dictionary or fact.get("discovery") != _discovery_id():
			continue
		var run := String(_play._binding.run_id)
		var frontier := store.verified_frontier(run)
		var binding: ProfileGrant.Binding = _play._binding._local if _earner_role == "host" else _play._binding._remote
		var occurrence := "mastery/" + ProfileMutation.sha256(var_to_bytes(fact))
		var fields := binding.fields()
		var key := ProfileGrant._identity([fields[4], run, occurrence, str(ProfileGrant.Kind.DISCOVERY),
			String(_discovery_id()), fields[3], fields[5]])
		var issued := store.lookup_claim("discovery-issue/" + key)
		if (fact.get("owner") != expected or not _eligible_discovery(fact, outcomes)
				or frontier.get("tick") != closed or frontier.get("operation") != issued.id
				or issued.status != ProfileStore.CommitResult.COMMITTED):
			print("WP23_P18_BOUNDARY ", JSON.stringify({"fact": fact, "closed": closed,
				"frontier_tick": frontier.get("tick"), "frontier_operation": frontier.get("operation"),
				"issue": issued.id, "issue_status": issued.status}))
			_witness_error = "wrong source, recipient or discovery boundary"
			return
		_witness = {"run": run, "fact": fact, "tick": frontier["tick"], "issue": issued.id, "key": key,
			"recipient": binding.recipient, "digest": issued.digest}
		if not _write(WITNESS, JSON.stringify(_witness)):
			_witness_error = "write witnessed discovery boundary"
	if changed and _earner_role == "guest":
		var temp := _folder.path_join("contacts-pending")
		if _write("contacts-pending", JSON.stringify(_contacts)):
			DirAccess.rename_absolute(temp, _folder.path_join(CONTACTS))


func _sources_aligned(target: StringName, tick: int) -> bool:
	if _role == "guest" and FileAccess.file_exists(_folder.path_join(CONTACTS)):
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join(CONTACTS)))
		if read is Dictionary:
			_contacts = read
	var contacts: Dictionary = _contacts.get(target, {})
	var weapon: int = contacts.get(&"W01", -200)
	var power: int = contacts.get(_active, -200)
	return absi(tick - weapon) <= 37 and absi(tick - power) <= 37


func _acknowledged(store: ProfileStore) -> bool:
	var key: String = _witness.key
	var outbox := store.grant(key)
	if _earner_role == "host":
		return outbox.is_empty()
	var ack := store.lookup("ack/" + key)
	if ack.status != ProfileStore.CommitResult.COMMITTED or outbox.is_empty():
		return false
	if (outbox.get("body") != null or outbox.get("issue_op") != _witness.issue
			or outbox.get("ack_op") != ack.id or outbox.get("recipient") != _witness.recipient):
		_witness_error = "issuer outbox lost the original recipient"
		return false
	_witness["ack_generation"] = ack.generation
	_witness["envelope_digest"] = outbox.digest
	return true


func _local_result(store: ProfileStore, key: String, label: String, earner: String) -> Dictionary:
	var discovery := _discovery_id()
	var account := "discovery/" + String(discovery)
	var progression := ProfileProgression.open(store, ROSTER.compile())
	var count: int = store.balance(account).native_at_scale(0)
	var applied := store.lookup("apply/" + key)
	var status := progression.access_to(discovery)
	var eligible: bool = progression.preparation_unlocks().get(discovery, false)
	var earned := label == earner
	if (eligible or count != int(earned)
			or status != (ProfileProgression.Access.DISCOVERED if earned else ProfileProgression.Access.LOCKED)):
		return {}
	if label == "guest" and applied.status != (
			ProfileStore.CommitResult.COMMITTED if earned else ProfileStore.CommitResult.MISSING):
		return {}
	return {"profile": store.identity(), "count": count, "discovered": earned, "candidate_eligible": eligible,
		"discovery_receipt": store.lookup_claim(account).id, "apply": applied.id if applied.status == ProfileStore.CommitResult.COMMITTED else "",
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
	print("WP23_%s_COLD " % _discovery_id(), JSON.stringify({"local": result, "run": args[2], "clear": clear,
		"issue": issuer.digest, "ack_generation": ack_generation, "pending": store.pending_grants().size()}))
	get_tree().quit(0 if clear and not result.is_empty() and store.close() else 1)


static func _closest_elite(view: StarterEncounter.View, actor: Vector2) -> StarterEncounter.Fighter:
	var best: StarterEncounter.Fighter
	var distance := INF
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id not in ELITES:
			continue
		var target := Vector2(fighter.at.x, fighter.at.y)
		var space := actor.distance_squared_to(target)
		if space < distance:
			distance = space
			best = fighter
	return best
