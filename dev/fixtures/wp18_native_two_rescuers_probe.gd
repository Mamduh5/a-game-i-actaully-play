extends "res://dev/fixtures/wp06_session_probe.gd"
## Two native guests and one local host exercise one real party rescue meter.

const HOST := &"host"
const ALLY := &"ally"
const BODY := &"body"
const GUARDIAN := &"guardian"
const REALM := &"silent_garden"
const RUN := &"wp18-two-native-rescuers"
const SEED := 2507
const BODY_MASK := 2
const SPEED := 60.0
const RADIUS := 4.0
const WIRE := ReplicationMessage.Kind
const WAITING := {301: WIRE.INTERACTION, 322: WIRE.MOVEMENT, 327: WIRE.INTERACTION}
const SAMPLES := [0, 1, 300, 301, 302, 321, 322, 326, 327, 381, 382]

class Authority extends RunAuthority:
	var party: RunParty
	var world: WorldActivity
	var frame: WorldActivity.Frame
	var passed := true

	func _supports_action(action: StringName) -> bool:
		return action in [PlayerCommand.INTERACT, PlayerCommand.MOVE_TO]

	func _resolve_tick(tick: int, accepted: Array[RunIntent], _streams: RunRandom) -> Array[Dictionary]:
		for intent: RunIntent in accepted:
			passed = passed and party.apply_input(intent.seat_id, intent.command)
		for seat: StringName in party.initialized_seats():
			passed = passed and party.step_movement(seat, SPEED, 1.0 / 60.0) != null
		if passed:
			frame = world.advance(tick, self, Callable(), party.observe_combat)
		passed = passed and frame != null and party.close_tick(tick)
		return []

var _authority := Authority.new()
var _bridge := HostMovementBridge.new(_authority)
var _guest := NativeSessionGuest.new()
var _movement := GuestMovement.new()
var _replica := GuestReplica.new()
var _kernel := CombatKernel.new()
var _floor: WorldExploration
var _party: RunParty
var _center: RealmSweep.Point
var _connections: Dictionary[int, int] = {}
var _public_seats: Dictionary[String, int] = {}
var _ready_path: String
var _mine: int
var _proposed: PackedByteArray
var _serial: int
var _command_ready := false
var _guest_samples: Array[Array] = []
var _host_samples: Array[Array] = []
var _native_inputs: Array[Array] = []
var _draw_view: RecipientView.Snapshot
var _canvas: Node2D
var _capture: String
var _finished := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() in [3, 4] and args[0] in ["keygen", "pair"]:
		super._ready()
		return
	if args.size() != 9 or args[0] not in ["host", "guest"]:
		_finish(false)
		return
	_role = args[0]
	_deadline = Time.get_ticks_msec() + 30_000
	if _role == "host":
		_ready_path = args[6]
		if not _assemble() or not _listen(args):
			_finish(false)
	else:
		_mine = args[8].to_int()
		_capture = OS.get_environment("AGIP_TWO_HELPERS_CAPTURE") if DisplayServer.get_name() != "headless" else ""
		if not _capture.is_empty():
			_canvas = Node2D.new()
			add_child(_canvas)
			_canvas.draw.connect(_draw_sample)
		if not _dial(args):
			_finish(false)


func _listen(args: PackedStringArray) -> bool:
	var key := CryptoKey.new()
	var certificate := X509Certificate.new()
	var host_id := NativeHostPin.fingerprint(FileAccess.get_file_as_bytes(args[2]))
	if host_id.is_empty() or certificate.load(args[2]) != OK or key.load(args[3]) != OK:
		return false
	var now := Time.get_ticks_msec()
	var admission := NativeAdmission.new(host_id, _run_id, EPOCH)
	var inputs := [args[4], args[8]]
	for seat: int in [1, 2]:
		var public_key := _load_peer_key(inputs[seat - 1])
		if public_key == null or _public_seats.has(public_key.save_to_string(true)):
			return false
		var ticket := admission.offer(seat, public_key, now, now + 12_000)
		if ticket.is_empty() or not _write(args[5] + ".%d" % seat, ticket):
			return false
		_public_seats[public_key.save_to_string(true)] = seat
	_session = NativeSessionHost.new(admission, EPOCH, 12_000)
	if _session.listen(ADDRESS, args[1].to_int(), key, certificate) != OK:
		return false
	print("WP06_SESSION_PHASE host-ready")
	return _write(_ready_path, PackedByteArray([1]))


func _dial(args: PackedStringArray) -> bool:
	var pin := NativeHostPin.reopen(args[2], PAIRED_NAME, args[3].hex_decode())
	return (_mine in [1, 2] and pin != null and _guest_key.load(args[4]) == OK
		and _guest.dial(ADDRESS, args[1].to_int(), pin, EPOCH, _run_id, _mine, INITIAL,
			FileAccess.get_file_as_bytes(args[5]), _guest_key, 12_000) == OK)


func _assemble() -> bool:
	var layout := WorldTopology.generate_optional(SEED, REALM)
	_floor = WorldExploration.create(layout, [HOST, ALLY, BODY])
	if _floor == null:
		return false
	_center = layout.center(WorldTopology.ENTRY)
	var floor := _floor.geometry()
	if not _kernel.attach_geometry(floor, WorldExploration.BLOCKER):
		return false
	var starts := {HOST: _point(-20), ALLY: _point(20), BODY: _point(0), GUARDIAN: _point(0, 45)}
	for id: StringName in starts:
		var fighter := CombatantState.new()
		fighter.id = id
		fighter.owner = id
		fighter.realm = REALM
		fighter.life = 1
		fighter.provenance = CombatOrigin.Provenance.SPAWN if id == GUARDIAN else CombatOrigin.Provenance.SEAT
		fighter.max_hp = Quantity.from_count(20)
		fighter.hp = QuantityLayerLedger.Pool.new(fighter.max_hp, QuantityErrorBounds.new())
		if not _kernel.add_actor(fighter) or not floor.add_circle(id, 0, starts[id], RADIUS, BODY_MASK):
			return false
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = RUN
	setup.authority_id = HOST
	setup.epoch = EPOCH
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = &"wp18-rescue-fixture"
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: REALM, ALLY: REALM, BODY: REALM}
	_party = RunParty.begin(setup, HOST, _kernel, {REALM: floor}, {HOST: HOST, ALLY: ALLY, BODY: BODY}, WorldExploration.BLOCKER)
	_authority.party = _party
	_authority.world = WorldActivity.new(_kernel, SEED)
	return (_party != null and _authority.start(setup, HOST) and _authority.world.register_realm(_floor)
		and _scripted_guardian_hit())


func _scripted_guardian_hit() -> bool:
	var action := CombatAction.new()
	action.source = GUARDIAN
	action.source_life = 1
	action.family = &"fixture/rescue-guardian"
	action.origin = CombatOrigin.new()
	action.origin.provenance = CombatOrigin.Provenance.SPAWN
	action.origin.owner = GUARDIAN
	action.origin.activation = 1
	action.origin.committed_at = CombatInstant.at_tick(1)
	var component := CombatAction.Component.new()
	component.base = Quantity.from_count(20)
	action.components = [component]
	var delivery := CombatDelivery.activate(_kernel, action, REALM)
	var overlap := _floor.geometry().certify_circle_snapshot(REALM, _center, 0.0, BODY_MASK)
	return (delivery != null and overlap != null and overlap.unresolved.is_empty() and overlap.contacts.size() == 1
		and overlap.contacts[0].entity == BODY
		and delivery.admit(1, overlap.contacts[0], 1, true) == CombatDelivery.Result.ADMITTED and delivery.finish())


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() >= _deadline:
		_finish(false)
	elif _role == "host":
		_run_host()
	else:
		_run_guest()


func _run_host() -> void:
	var batch := _session.pump()
	_admitted += batch.admitted.size()
	_departures += batch.departures
	_rejected += batch.rejected
	_lost += batch.lost_seats.size()
	if batch.failure or _rejected != 0 or _lost != 0 or _admitted > 2 or (_departures > 0 and not _finished):
		_finish(false)
		return
	for connection: int in batch.admitted:
		var public_key := _session.authenticated_public_key(connection)
		var seat: int = _public_seats.get(public_key.save_to_string(true), 0) if public_key != null else 0
		if (seat == 0 or _connections.has(seat) or not _install_scope(seat, connection)
				or not _write(_ready_path + ".%d" % seat, PackedByteArray([1]))):
			_finish(false)
			return
		_connections[seat] = connection
		print("WP18_HELPER_ADMISSION ", seat)
	if not batch.admitted.is_empty() and _connections.size() == 2 and not _publish(0):
		_finish(false)
		return
	for command: NativeSessionHost.Command in batch.commands:
		if not _admit_helper_input(command):
			_finish(false)
			return
	if _departures == 2 and not _closing:
		_closing = true
		print("WP06_SESSION_PHASE host-draining")
		_session.request_close()
	if _closing and not _session.is_open():
		_finish(_finished and _host_samples.size() == SAMPLES.size() - 1)


func _install_scope(seat: int, connection: int) -> bool:
	var id := _seat(seat)
	if not _bridge.bind(seat, connection, EPOCH, RUN, EPOCH, REALM, id, 1):
		return false
	var baseline := MovementBaseline.new()
	baseline.realm = REALM
	baseline.state = MovementSnapshot.new()
	baseline.state.epoch = EPOCH
	baseline.state.baseline = 1
	baseline.state.serial = 1
	baseline.state.position = _floor.geometry().circle_center(id, 0)
	baseline.state.radius = RADIUS
	baseline.state.speed = SPEED
	baseline.state.movement = PlayerCommand.new(PlayerCommand.MOVE_AXES)
	return _send(connection, WIRE.BASELINE, baseline.pack())


func _admit_helper_input(command: NativeSessionHost.Command) -> bool:
	var tick := _authority.next_tick()
	var wire := ReplicationMessage.read(command.frame)
	if (_command_ready or wire == null or command.seat != 1 or _connections.get(1) != command.connection
			or wire.kind != WAITING.get(tick, -1) or not _session.controls_command(command)):
		return false
	var verdict := (_bridge.submit(_authority, command) if wire.kind == WIRE.MOVEMENT else _bridge.submit_interaction(command))
	_command_ready = verdict == RunAuthority.Admission.QUEUED
	if _command_ready:
		_native_inputs.append([tick, command.seat, String(_seat(command.seat)), command.frame.sequence])
	return _command_ready


func _physics_process(_delta: float) -> void:
	if _role != "host" or _connections.size() != 2 or _finished or _closing:
		return
	var tick := _authority.next_tick()
	if WAITING.has(tick) and not _command_ready:
		return
	_command_ready = false
	if tick == 302:
		var click := PlayerCommand.new(PlayerCommand.INTERACT, _center.x, _center.y)
		var intent := RunIntent.new(RUN, EPOCH, REALM, HOST, tick, 1, click.action, click)
		if _authority.submit(HOST, intent) != RunAuthority.Admission.QUEUED:
			_finish(false)
			return
	if not _authority.close_tick() or not _authority.passed:
		_finish(false)
		return
	if tick in SAMPLES:
		var now := CombatInstant.at_tick(tick)
		var body := _party.view(BODY, now)
		var ally := _party.view(ALLY, now)
		var vitals := _kernel.actor_vitals(BODY)
		if tick == 1 and (body.alive or body.wait_until == null or body.wait_until.tick != 301 or _authority.frame.combat.size() != 1
				or _authority.frame.combat[0].eliminations.size() != 1
				or _authority.frame.combat[0].eliminations[0].source != GUARDIAN):
			_finish(false)
			return
		_host_samples.append([tick, body.rescue_progress, body.alive, vitals.life, vitals.hp.native_at_scale(0),
			body.position.x, body.position.y, ally.position.x, ally.rescue_interruption == RunParty.RescueInterruption.MOVED_AWAY])
		_finished = tick == SAMPLES[-1]
		if not _publish(tick):
			_finish(false)


func _publish(tick: int) -> bool:
	var actors: Array[RecipientView.Actor] = []
	for id: StringName in _party.initialized_seats():
		var row := RecipientView.Actor.new()
		row.id = id
		row.realm = REALM
		row.position = _floor.geometry().circle_center(id, 0)
		actors.append(row)
	for seat: int in [1, 2]:
		var scope := RecipientView.Scope.new()
		scope.seat = _seat(seat)
		scope.realm = REALM
		scope.actors = {HOST: true, ALLY: true, BODY: true}
		var bytes := RecipientView.pack(scope, EPOCH, 1, tick, 1, "0", _party.status_ids(), actors, [], _floor)
		if bytes.is_empty() or not _send(_connections[seat], WIRE.VIEW, bytes):
			return false
	return true


func _send(connection: int, kind: ReplicationMessage.Kind, bytes: PackedByteArray) -> bool:
	_serial += 1
	return _session.send(connection, ReplicationMessage.transport_kind(kind), _serial, ReplicationMessage.pack(kind, bytes)) == OK


func _run_guest() -> void:
	var batch := _guest.pump()
	if batch.failure:
		_finish(false)
		return
	if batch.proposal:
		_proposed = _guest.proposed_credential()
		if _proposed.is_empty() or _guest.acknowledge() != OK:
			_finish(false)
			return
	for frame: NativeSessionFrame in batch.frames:
		if not _receive_guest(frame):
			_finish(false)
			return
	if batch.ended:
		_finished = _guest_samples.size() == SAMPLES.size()
		if not _finished:
			_finish(false)
	if _finished and not _guest.is_open():
		_finish(true)


func _receive_guest(frame: NativeSessionFrame) -> bool:
	var wire := ReplicationMessage.read(frame)
	if wire == null:
		return false
	if wire.kind == WIRE.BASELINE:
		return (_movement.receive_frame(frame) == GuestMovement.Acceptance.APPLIED
			and _replica.install_scope(REALM, _movement.confirmed_scope().state))
	if wire.kind != WIRE.VIEW:
		return false
	var view := RecipientView.read(wire.body)
	if (view == null or _replica.receive_frame(frame) != GuestReplica.Acceptance.APPLIED
			or _guest_samples.size() >= SAMPLES.size() or view.tick != SAMPLES[_guest_samples.size()]):
		return false
	var body := _replica.actor_pose(String(BODY), view.tick)
	var ally := _replica.actor_pose(String(ALLY), view.tick)
	if body == null or ally == null:
		return false
	_guest_samples.append([view.tick, view.party[String(BODY)], body.x, body.y, ally.x])
	if _mine == 1 and not _helper_action(view.tick, body):
		return false
	if not _capture.is_empty() and view.tick in [1, SAMPLES[-1]]:
		_capture_sample(view)
		return true
	return view.tick != SAMPLES[-1] or _guest.leave() == OK


func _helper_action(tick: int, body: RealmSweep.Point) -> bool:
	if tick in [300, 326]:
		var click := PlayerCommand.new(PlayerCommand.INTERACT, body.x, body.y)
		return _guest.send(RELIABLE, 1 if tick == 300 else 2, _movement.interaction_packet(click)) == OK
	if tick == 321:
		var travel := PlayerCommand.new(PlayerCommand.MOVE_TO, body.x + 24.0, body.y)
		return _guest.send(SEQUENCED, 1, _movement.issue(travel)) == OK
	return true


func _capture_sample(view: RecipientView.Snapshot) -> void:
	_draw_view = view
	_canvas.queue_redraw()
	await RenderingServer.frame_post_draw
	var file := _capture.path_join("rescue-%d.png" % view.tick)
	if (get_viewport().get_texture().get_image().save_png(file) != OK
			or (view.tick == SAMPLES[-1] and _guest.leave() != OK)):
		_finish(false)


func _draw_sample() -> void:
	if _draw_view == null:
		return
	_canvas.draw_rect(_canvas.get_viewport_rect(), Color("#30403e"))
	var body := _draw_view.actors[String(BODY)]
	for id: String in _draw_view.actors:
		var at := _draw_view.actors[id]
		var point := Vector2(480, 260) + Vector2(at.x - body.x, at.y - body.y) * 9.0
		var down := _draw_view.party[id] == "down"
		var ink := Color("#e3b291") if down else Color("#a0d7bf")
		_canvas.draw_circle(point, 15, ink, not down, 3.0, true)
		var label := id.capitalize() + (" down" if down else "")
		_canvas.draw_string(ThemeDB.fallback_font, point + Vector2(-20, 43), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)


func _point(x: float, y: float = 0.0) -> RealmSweep.Point:
	return RealmSweep.Point.new(_center.x + x, _center.y + y)


static func _seat(seat: int) -> StringName:
	return ALLY if seat == 1 else BODY


func _finish(passed: bool) -> void:
	set_physics_process(false)
	print("WP18_TWO_RESCUERS ", JSON.stringify({"passed": passed, "role": String(_seat(_mine)) if _role == "guest" else _role,
		"host": _host_samples, "guest": _guest_samples, "inputs": _native_inputs}))
	super._finish(passed)
