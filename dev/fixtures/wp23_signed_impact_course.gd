extends "res://dev/fixtures/wp23_private_room_probe.gd"
## Controlled wall course inside the real private-room shell. Only the stage is supplied by the fixture.

const Lane := preload("res://dev/fixtures/wp21_impact_discovery_peer_probe.gd")
const ROSTER := preload("res://src/catalog/starter_roster.tres")
const HOST := SharedStarterOpening.HOST
const GUEST := SharedStarterOpening.GUEST
const DISCOVERY := GeometryOfImpact.DISCOVERY
const ACCOUNT := "discovery/P13"
const WALL := &"impact-wall"
const START_HP := 300
const DESTINATION := Vector2(62, 215)
const COMMITTED := ProfileStore.CommitResult.COMMITTED

var _learner: StringName
var _arm: String
var _last_tick := -1
var _contacts := {}
var _move := {}
var _fact := {}
var _opening_digest: String
var _boundary := {}


func _ready() -> void:
	_learner = StringName(OS.get_environment("AGIP_DISCOVERY_EARNER"))
	_arm = OS.get_environment("AGIP_IMPACT_ARM")
	if _learner not in [HOST, GUEST] or _arm not in ["force", "resting"]:
		get_tree().quit(1)
		return
	var args := OS.get_cmdline_user_args()
	if args.size() == 6 and args[0] == "cold":
		_read_cold(args)
		return
	get_tree().physics_frame.connect(_observe_contacts)
	super._ready()


func _choose_shared_preparation() -> bool:
	return (_app._progression.access_to(DISCOVERY) == ProfileProgression.Access.LOCKED
		and _select(_app.get_node("%HeroChoice"), &"H01")
		and _select(_app.get_node("%WeaponChoice"), &"W01")
		and _select(_app.get_node("%FirstRune"), &"R03" if String(_learner) == _role else &""))


func _host() -> bool:
	_panel.get_node("%RoomAddress").text = "127.0.0.1"
	_press(_panel.get_node("%HostPrivate"))
	await get_tree().process_frame
	if not _panel.draining():
		return _failed("host invitation controls")
	_press(_panel.get_node("%CopyInvitation"))
	await get_tree().process_frame
	var invitation := DisplayServer.clipboard_get()
	if invitation.is_empty() or not _write("invitation", invitation) or not _write("ready", "ready"):
		return _failed("copy room invitation")
	if not await _until(_is_connected, 16000):
		return _failed("host retained binding")
	_press(_panel.get_node("%ConfirmPreparation"))
	var launch: Button = _panel.get_node("%StartSharedRun")
	if not await _until(func() -> bool: return not launch.disabled, 8000):
		return _failed("both frozen preparations")
	var binding := _panel.ready_binding()
	var opening := _course(binding, _app._catalog)
	if opening == null:
		return _failed("assemble controlled room")
	var store: ProfileStore = _app._profile
	var run := String(binding.run_id)
	if not store.verified_frontier(run).is_empty():
		return _failed("unopened run")
	_panel._opening = opening
	_press(launch)
	if not await _until(_playing, 8000):
		return _failed("host live room")
	var play := _panel._play
	var frontier := store.verified_frontier(run)
	if frontier.get("tick") != 0:
		return _failed("opening frontier")
	_opening_digest = ProfileMutation.sha256(frontier.image)
	if not await _learn_from_course(play) or not await _until(_boundary_ready.bind(play, store, run), 8500):
		return _failed("authority contacts or settlement")
	var local := _local_state(store, _boundary.key, _role)
	if not _matches_local(local, _role, _boundary.key, _boundary.issue):
		return _failed("host original claim")
	if (not await _capture_course(play, "host-impact.png") or not _write("boundary.json", JSON.stringify(_boundary))
			or not _write("course-ready", "ready") or not await _until(_guest_observed, 8500)):
		return _failed("retain both rendered roles")
	print("WP23_IMPACT_COURSE ", JSON.stringify({"role": _role, "local": local, "boundary": _boundary}))
	print("WP23_NORMAL_PLAY host-draining")
	_press(play._end)
	return await _until(_back_at_preparation, 8500)


func _guest() -> bool:
	_panel.get_node("%RoomInvitation").text = FileAccess.get_file_as_string(_folder.path_join("invitation"))
	_press(_panel.get_node("%JoinPrivate"))
	if not await _until(_is_connected, 16000):
		return _failed("guest retained binding")
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(_playing, 14000):
		return _failed("guest live room")
	var play := _panel._play
	if not await _learn_from_course(play) or not await _until(_course_ready, 14000):
		return _failed("guest course result")
	var received: Variant = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join("boundary.json")))
	if not received is Dictionary or received.get("run") != String(play._binding.run_id):
		return _failed("original guest run")
	_boundary = received
	var local := _local_state(_app._profile, _boundary.key, _role)
	if not _matches_local(local, _role, _boundary.key, _boundary.issue):
		return _failed("guest original claim")
	var scope := play._movement.confirmed_scope()
	if scope == null or (_learner == GUEST and scope.state.acknowledged < int(_boundary.move.sequence)):
		return _failed("guest movement acknowledgement")
	if not await _capture_course(play, "guest-impact.png") or not _write("guest-observed", "ready"):
		return _failed("guest render")
	print("WP23_IMPACT_COURSE ", JSON.stringify({"role": _role, "local": local, "ack": scope.state.acknowledged}))
	if not await _until(func() -> bool: return is_instance_valid(play) and play._host_finished, 8500):
		return _failed("host end notice")
	_press(play._end)
	return await _until(_back_at_preparation, 8500)


func _course(binding: PrivateRunBinding, catalog: DefinitionCatalog) -> SharedStarterOpening:
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = binding.run_id
	setup.authority_id = HOST
	setup.epoch = 1
	setup.seed = binding._entry.run.decode_s64(0)
	setup.rules_revision = StringName(binding._local.rules)
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: WorldTopology.OVERWORLD, GUEST: WorldTopology.OVERWORLD}
	var preps: Dictionary[StringName, RunPreparation] = {HOST: binding._frozen_host, GUEST: binding._frozen_guest}
	var progression := PartyProgression.begin(setup, preps)
	var floor := WorldExploration.create(WorldTopology.generate(setup.seed), [HOST, GUEST])
	if progression == null or floor == null:
		return null
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	for seat: StringName in [HOST, GUEST]:
		var build := StarterEncounter.Build.new()
		build.preparation = preps[seat]
		build.powers = progression.reward_queue(seat)
		build.start = RealmSweep.Point.new(62, 128 if seat == _learner else 35)
		build.maximum_hp = Quantity.from_count(100)
		builds[seat] = build
	var authority := StarterEncounter.assemble(setup, HOST, floor, builds, progression)
	var profile := binding._profile
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {
		HOST: OrdinaryCurrency.begin(profile, binding._local, binding._signer, StarterEncounter.COMMON_CURRENCY),
		GUEST: OrdinaryCurrency.begin(profile, binding._remote, binding._signer, StarterEncounter.COMMON_CURRENCY),
	}
	var discoveries := SharedStarterDiscoveries.create(profile, binding._signer, catalog, binding._local, binding._remote)
	if (authority == null or not _place_targets(authority) or not authority.bind_enemy_currency(accounts)
			or not authority.require_shared_opening(var_to_bytes([&"signed_impact_course", 1, _arm, _learner]))
			or not authority.bind_shared_discoveries(discoveries)):
		return null
	var opening := SharedStarterOpening.new()
	opening._encounter = authority
	opening._profile = profile
	opening._connection_current = binding._current
	binding._opening = opening
	return opening


func _place_targets(authority: StarterEncounter) -> bool:
	var target := WorldEnemy.Rules.new()
	target.faction = &"fixture"
	target.family = &"fixture/target"
	target.hp = Quantity.from_count(START_HP)
	target.damage = Quantity.from_count(1)
	target.radius = 8.0
	target.sight = 4.0
	target.attack_range = 4.0
	target.attack_radius = 8.0
	target.windup_ticks = 1
	target.recovery_ticks = 1
	var x := 119.0 if _arm == "force" else 132.0
	if (not authority.place_enemy(Lane.FIRST, target, RealmSweep.Point.new(x, 128))
			or not authority.place_enemy(Lane.SECOND, target, RealmSweep.Point.new(x, DESTINATION.y))):
		return false
	var edge := RealmOutline.Edge.new()
	edge.first = RealmSweep.Point.new(Lane.WALL_TOP.x, Lane.WALL_TOP.y)
	edge.last = RealmSweep.Point.new(Lane.WALL_BOTTOM.x, Lane.WALL_BOTTOM.y)
	return authority._geometry.add_segment(WALL, 0, edge, WorldExploration.SEALED_BLOCKER, true)


func _playing() -> bool:
	return _panel._play != null and _panel._play.visible and _panel._play._view != null


func _course_ready() -> bool:
	return FileAccess.file_exists(_folder.path_join("course-ready"))


func _guest_observed() -> bool:
	return FileAccess.file_exists(_folder.path_join("guest-observed"))


func _learn_from_course(play: SharedStarterPlay) -> bool:
	if _role != String(_learner):
		return true
	if not await _until(_saw_first_hit.bind(play), 5000):
		return _failed("see first paid hit")
	for _attempt: int in 10:
		if _at_destination(play._view.player.at):
			return true
		var at := Vector2(play._view.player.at.x, play._view.player.at.y)
		var point := get_viewport().get_visible_rect().get_center() + (DESTINATION - at) * play._stage.scale
		for pressed: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_RIGHT
			click.pressed = pressed
			click.position = point
			click.global_position = point
			get_viewport().push_input(click, true)
		if await _until(func() -> bool: return _at_destination(play._view.player.at), 350):
			return true
	return _failed("move to second target")


func _saw_first_hit(play: SharedStarterPlay) -> bool:
	for fighter: StarterEncounter.Fighter in play._view.others:
		if fighter.id == Lane.FIRST:
			return fighter.hp.native_at_scale(0) < START_HP
	return false


func _observe_contacts() -> void:
	if _panel == null or _panel._play == null or _panel._play._authority == null:
		return
	var authority := _panel._play._authority
	var closed := authority.next_tick() - 1
	if closed <= _last_tick:
		return
	_last_tick = closed
	var result := authority.closed_result()
	for input: Dictionary in result.get("accepted", []):
		if _move.is_empty() and input.get("seat") == _learner and input.get("action") == PlayerCommand.MOVE_TO:
			_move = input
	for outcome: Dictionary in result.get("outcomes", []):
		var target: StringName = outcome.get("target", &"")
		if outcome.get("damage") and target in [Lane.FIRST, Lane.SECOND] and not _contacts.has(target):
			var at := authority._geometry.circle_center(target, 0)
			_contacts[target] = {"tick": closed, "owner": outcome.owner, "source": outcome.family,
				"alive": not outcome.eliminated, "at": [at.x, at.y]}
		var fact: Variant = outcome.get("discovery")
		if fact is Dictionary and fact.get("discovery") == DISCOVERY:
			_fact = fact


func _boundary_ready(play: SharedStarterPlay, store: ProfileStore, run: String) -> bool:
	var authority := play._authority
	var mover := authority.view_for(_learner)
	var movement := authority.movement_acknowledgement(_learner)
	if _contacts.size() != 2 or _move.is_empty() or movement < _move.sequence or not _at_destination(mover.player.at):
		return false
	var observer := authority.view_for(GUEST if _learner == HOST else HOST)
	if Vector2(observer.player.at.x, observer.player.at.y) != Vector2(62, 35):
		return false
	var frontier := store.verified_frontier(run)
	var digest := ProfileMutation.sha256(frontier.image)
	var result := {"run": run, "contacts": _contacts, "move": _move, "movement_ack": movement, "opening": _opening_digest,
		"tick": frontier.tick, "frontier": digest, "fact": _fact, "key": "", "issue": "", "digest": "", "ack": -1}
	if _arm == "resting":
		if not _fact.is_empty() or frontier.tick != 0 or digest != _opening_digest or not store.pending_grants().is_empty():
			return false
	else:
		if _fact.get("owner") != _learner or frontier.tick != _fact.get("second", {}).get("at"):
			return false
		var image: Variant = bytes_to_var(frontier.image)
		if not image is Array or image.size() != 6 or image[1] != _opening_digest or image[5] != [_fact]:
			return false
		var binding := play._binding._local if _learner == HOST else play._binding._remote
		var occurrence := "mastery/" + ProfileMutation.sha256(var_to_bytes(_fact))
		var fields := binding.fields()
		var key := ProfileGrant._identity([fields[4], run, occurrence, str(ProfileGrant.Kind.DISCOVERY),
			String(DISCOVERY), fields[3], fields[5]])
		var issued := store.lookup_claim("discovery-issue/" + key)
		if issued.status != COMMITTED or frontier.get("operation") != issued.id:
			return false
		var grant := store.grant(key)
		if _learner == GUEST:
			var ack := store.lookup("ack/" + key)
			if (grant.is_empty() or grant.get("body") != null or grant.get("recipient") != binding.recipient
					or grant.get("issue_op") != issued.id or ack.status != COMMITTED or grant.get("ack_op") != ack.id):
				return false
			result.ack = ack.generation
			result["envelope_digest"] = grant.digest
		elif not grant.is_empty():
			return false
		result.merge({"key": key, "issue": issued.id, "digest": issued.digest, "recipient": binding.recipient}, true)
	_boundary = result
	return true


func _matches_local(local: Dictionary, role: String, key: String, issue: String) -> bool:
	var earned := _arm == "force" and role == String(_learner)
	var applied := "apply/" + key if earned and role == "guest" else ""
	var claim := (issue if role == "host" else applied) if earned else ""
	return (local.count == int(earned) and local.discovered == earned and not local.eligible
		and local.claim == claim and local.apply == applied)


static func _local_state(store: ProfileStore, key: String, role: String) -> Dictionary:
	var progression := ProfileProgression.open(store, ROSTER.compile())
	var applied := store.lookup("apply/" + key) if not key.is_empty() and role == "guest" else null
	return {"profile": store.identity(), "count": store.balance(ACCOUNT).native_at_scale(0),
		"discovered": progression.access_to(DISCOVERY) == ProfileProgression.Access.DISCOVERED,
		"eligible": progression.preparation_unlocks().get(DISCOVERY, false), "claim": store.lookup_claim(ACCOUNT).id,
		"apply": applied.id if applied != null and applied.status == COMMITTED else "",
		"apply_digest": applied.digest if applied != null and applied.status == COMMITTED else ""}


func _read_cold(args: PackedStringArray) -> void:
	var store := ProfileStore.new()
	if store.open(args[1], AppPaths.profiles_root()) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var local := _local_state(store, args[3], args[5])
	var frontier := store.verified_frontier(args[2])
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var issued := store.lookup(args[4]) if not args[4].is_empty() else null
	var ack := store.lookup("ack/" + args[3]) if not args[3].is_empty() else null
	print("WP23_IMPACT_COLD ", JSON.stringify({"local": local, "run": args[2], "clear": clear,
		"tick": frontier.get("tick", -1), "frontier": ProfileMutation.sha256(frontier["image"]) if not frontier.is_empty() else "",
		"issue_digest": issued.digest if issued != null and issued.status == COMMITTED else "",
		"ack": ack.generation if ack != null and ack.status == COMMITTED else -1, "pending": store.pending_grants().size()}))
	var closed := store.close()
	get_tree().quit(0 if closed and clear and _matches_local(local, args[5], args[3], args[4]) else 1)


func _capture_course(play: SharedStarterPlay, file: String) -> bool:
	var wall := Line2D.new()
	wall.width = 2.0
	wall.default_color = Color("#8da99f")
	wall.points = PackedVector2Array([Lane.WALL_TOP, Lane.WALL_BOTTOM])
	play._stage.add_child(wall)
	var caption := Label.new()
	caption.position = Vector2(38, 72)
	caption.text = "Controlled impact course | %s | %s learner" % [_arm, _learner]
	play._status.get_parent().add_child(caption)
	return await _capture(file)


func _failed(stage: String) -> bool:
	print("WP23_IMPACT_COURSE_WAIT ", JSON.stringify({"stage": stage, "role": _role,
		"contacts": _contacts, "move": _move, "fact": _fact, "boundary": _boundary}))
	return false


static func _at_destination(at: RealmSweep.Point) -> bool:
	return Vector2(at.x, at.y).distance_to(DESTINATION) < 0.5
