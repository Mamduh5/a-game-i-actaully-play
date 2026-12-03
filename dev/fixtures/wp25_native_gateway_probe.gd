extends "res://dev/fixtures/wp25_native_passage_probe.gd"
## An authenticated guest enters the normal or early gateway with the host down in another realm.

const Arena := RunSetup.FINAL_REALM
const Collapse := RunParty.COLLAPSE_TICK
const Settlement := RunAuthority.GatewayResult
const Currency := "currency/common"

class GatewayView extends Node2D:
	var sample: RecipientView.Snapshot

	func _draw() -> void:
		if sample == null:
			return
		var arena := sample.realm == String(RunSetup.FINAL_REALM)
		var size := get_viewport_rect().size
		var ink := Color("#353548") if arena else Color("#eee7d9")
		draw_rect(Rect2(Vector2.ZERO, size), Color("#eee9dc") if arena else Color("#233644"))
		var font := ThemeDB.fallback_font
		var title := "The Unfinished Canvas" if arena else "Gateway approach"
		draw_string(font, Vector2(44, 56), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, ink)
		draw_string(font, Vector2(44, 95), "Guest view   /   Tick %d" % sample.tick, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
		var guest := sample.actors["guest"]
		for id: String in sample.actors:
			var at := sample.actors[id]
			var offset := Vector2(at.x - guest.x, at.y - guest.y)
			var point := size * 0.5 + offset * 4.0
			if id == String(RunObservatoryGateway.GATE):
				draw_arc(point, 20, 0.0, TAU, 48, Color("#efc383"), 4.0, true)
			elif sample.party[id] == "down":
				draw_line(point - Vector2(6, 6), point + Vector2(6, 6), ink, 3.0, true)
				draw_line(point - Vector2(-6, 6), point + Vector2(-6, 6), ink, 3.0, true)
				draw_string(font, point + Vector2(-26, 37), "Host down", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
			else:
				draw_circle(point, 12.0, Color("#56a994"), true, -1.0, true)
				draw_string(font, point + Vector2(-20, -24), "Guest", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)

class RefusedStore extends ProfileStore:
	var first := true

	func _commit_io() -> bool:
		if first:
			first = false
			return false
		return super._commit_io()

var _display: GatewayView
var _capture := OS.get_environment("AGIP_WP25_GATEWAY_CAPTURE")
var _early := OS.get_environment("AGIP_WP25_EARLY_GATEWAY") == "1"
var _entry_tick: int = 8 if _early else Collapse
var _observatory: RunObservatoryGateway
var _gateway: RunFinalGateway
var _catalog: DefinitionCatalog
var _progression: PartyProgression
var _frozen_choices: Array
var _overworld_award_frontier: ProfileMutation.Frontier
var _award_binding: ProfileGrant.Binding
var _store := RefusedStore.new()
var _waiting := false
var _body_wait: int
var _trial: RunRealmTrial
var _trial_held := false


func _start_run() -> bool:
	var bundle: CatalogBundle = load("res://src/catalog/starter_roster.tres")
	_catalog = bundle.compile()
	if _early:
		_layout_seed = 3
	if not super._start_run():
		return false
	var source := _rooms[OUTSIDE]
	var arena := RealmGeometry.new(Arena)
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var prepared := RunPreparation.select(_catalog, &"H02", &"W01", [&"", &""], slots, {})
	_progression = PartyProgression.begin(_setup, {HOST: prepared, GUEST: prepared})
	if _progression == null:
		return false
	var arrivals: Dictionary[StringName, RealmSweep.Point] = {
		HOST: RealmSweep.Point.new(124, 128), GUEST: RealmSweep.Point.new(148, 128)}
	var handle := source.module_center(WorldTopology.ANCHORS[0])
	var gate := source.module_center(WorldTopology.GATEWAY)
	if _early:
		_observatory = RunObservatoryGateway.register(_authority, _party, source, arena, arrivals, _progression)
		gate = source.early_observatory_center()
		if _observatory == null or not _align_conduits(source, gate) or not _stage_host_at(source, handle):
			return false
	else:
		_gateway = RunFinalGateway.register(_authority, _party, source, arena, arrivals, 36.0, 10.0, _progression)
		if _gateway == null:
			return false
	var entry := _host_click(handle)
	if entry == null or not _passages.interact(entry):
		return false
	if not _early:
		# The ordinary-gateway control starts just before Collapse.
		_authority._closed_tick = Collapse - 2
		_party._tick = Collapse - 2
	var guest_at := RealmSweep.Point.new(gate.x - 12.0, gate.y)
	if not source.geometry().commit_circle_pose(GUEST, 0, guest_at):
		return false
	return _create_body() and _freeze_choices() and _bind_earnings()


func _stage_host_at(world: WorldExploration, point: RealmSweep.Point) -> bool:
	return world.geometry().commit_circle_pose(HOST, 0, point) and world.observe_seat(HOST, OUTSIDE, point)


func _host_click(point: RealmSweep.Point) -> RunIntent:
	var tick := _authority.next_tick()
	var command := PlayerCommand.new(PlayerCommand.INTERACT, point.x, point.y)
	var intent := RunIntent.new(RUN, EPOCH, OUTSIDE, HOST, tick, tick, command.action, command)
	if _authority.submit(HOST, intent) != Queued or not _authority.close_tick() or not _authority.valid:
		return null
	return intent


func _align_conduits(world: WorldExploration, center: RealmSweep.Point) -> bool:
	if center == null or not _stage_host_at(world, center):
		return false
	var premature := _host_click(center)
	if premature == null or _observatory.enter(premature) != Settlement.REFUSED:
		return false
	var turns := 0
	for id: StringName in [RunObservatoryGateway.WEST_CONDUIT, RunObservatoryGateway.EAST_CONDUIT,
			RunObservatoryGateway.EAST_CONDUIT, RunObservatoryGateway.EAST_CONDUIT]:
		if not _stage_host_at(world, center):
			return false
		var position: RealmSweep.Point
		for mark: RunObservatoryGateway.Mark in _observatory.view_for(HOST):
			if mark.id == RunObservatoryGateway.GATE:
				return false
			if mark.id == id:
				position = mark.position
		if position == null or not _stage_host_at(world, position):
			return false
		var turn := _host_click(position)
		if turn == null or not _observatory.turn(turn) or _observatory.turn(turn):
			return false
		turns += 1
	for mark: RunObservatoryGateway.Mark in _observatory.view_for(HOST):
		if mark.id == RunObservatoryGateway.GATE and mark.position.x == center.x and mark.position.y == center.y:
			_facts["turns"] = turns
			_facts["premature_refused"] = true
			return true
	return false


func _preparation() -> RunAuthority.ArenaPreparation:
	return _observatory.preparation() if _early else _gateway.preparation()


func _enter(intent: RunIntent) -> RunAuthority.GatewayResult:
	return _observatory.enter(intent) if _early else _gateway.interact(intent)


func _catalog_revision() -> StringName:
	return _catalog.revision


func _create_body() -> bool:
	var floor := _rooms[GARDEN].geometry()
	var at := floor.circle_center(HOST, 0)
	_trial = RunRealmTrial.declare(_party, _rooms[GARDEN], at, 30.0, true, true)
	if (_trial == null or not _trial.start(HOST, CombatInstant.at_tick(_party.closed_tick))
			or not _authority.register_gateway_trial(&"garden/native-trial", _trial)):
		return false
	var enemy := CombatantState.new()
	enemy.id = &"garden-spawn"
	enemy.owner = enemy.id
	enemy.realm = GARDEN
	enemy.life = 1
	enemy.provenance = CombatOrigin.Provenance.SPAWN
	enemy.max_hp = Quantity.from_count(20)
	enemy.hp = QuantityLayerLedger.Pool.new(enemy.max_hp, QuantityErrorBounds.new())
	if not _kernel.add_actor(enemy) or not floor.add_circle(enemy.id, 0, RealmSweep.Point.new(at.x + 18, at.y), RADIUS, 2):
		return false
	var tick := _authority.next_tick()
	var now := CombatInstant.at_tick(tick)
	var action := CombatAction.new()
	action.source = enemy.id
	action.source_life = 1
	action.family = &"fixture-attack"
	action.origin = CombatOrigin.new()
	action.origin.owner = enemy.id
	action.origin.provenance = enemy.provenance
	action.origin.activation = tick
	action.origin.committed_at = now
	var part := CombatAction.Component.new()
	part.base = Quantity.from_count(20)
	action.components = [part]
	var delivery := CombatDelivery.activate(_kernel, action, GARDEN)
	var proof := floor.certify_circle_snapshot(GARDEN, at, 0.0, 2)
	if (delivery == null or proof == null or proof.contacts.size() != 1
			or delivery.admit(tick, proof.contacts[0], 1, true) != CombatDelivery.Result.ADMITTED
			or not delivery.finish() or not _party.observe_combat(_kernel.resolve_next(now))
			or not _authority.close_tick() or not _authority.valid):
		return false
	var body := _party.view(HOST, now)
	if body.alive or body.wait_until == null:
		return false
	_body_wait = body.wait_until.tick
	return true


func _bind_earnings() -> bool:
	if _store.open("gateway-fixture") != ProfileStore.OpenResult.OPENED:
		return false
	var key := Crypto.new().generate_rsa(2048)
	var binding := ProfileGrant.Binding.new()
	binding.issuer = key
	binding.recipient_key = key
	binding.recipient = _store.identity()
	binding.run = String(RUN)
	binding.rules = "V42.6/R1"
	binding.catalog = String(_catalog.revision)
	_award_binding = binding
	var earnings := OrdinaryCurrency.begin(_store, binding, key, Currency)
	return (_authority.attach_ordinary_currency(earnings)
		and earnings.accrue("before-gateway", Quantity.from_count(17)) == OrdinaryCurrency.Eligibility.QUEUED)


func _freeze_choices() -> bool:
	var closed := _authority.next_tick() - 1
	var xp := Quantity.from_count(PartyProgression.BASE_XP)
	if _progression.grant_xp(&"fixture-before-gateway", xp, closed) != PartyProgression.Award.APPLIED:
		return false
	_frozen_choices = _choice_snapshot(_progression)
	_overworld_award_frontier = _progression.frontier(closed)
	return _frozen_choices.size() == 2 and _overworld_award_frontier != null


static func _choice_snapshot(progression: PartyProgression) -> Array:
	var snapshot: Array = []
	for seat: StringName in [HOST, GUEST]:
		var offer := progression.offer(seat, 1)
		if offer == null or offer.options.is_empty():
			return []
		snapshot.append([offer.ordinal, offer.earned_at, offer.kind, offer.evolution, offer.fusion, offer.options])
	return snapshot


func _verify_carried_choices_and_awards() -> bool:
	if _choice_snapshot(_progression) != _frozen_choices:
		return false
	var award := ProfileGrantSettlement.Entitlement.new()
	award.binding = _award_binding
	award.kind = ProfileGrant.Kind.CURRENCY
	award.award = Currency
	award.amount = Quantity.from_count(2)
	award.occurrence = "fixture-retired-award"
	var settled := _store.checkpoint()
	var old := ProfileGrantSettlement.issue(_store, _award_binding.issuer, [award], _overworld_award_frontier, _authority)
	if (old.status != ProfileStore.CommitResult.INVALID or _store.checkpoint() != settled
			or _store.balance(Currency).native_at_scale(0) != 17):
		return false
	var arena := _progression.frontier(_entry_tick)
	award.occurrence = "fixture-arena-award"
	var current := ProfileGrantSettlement.issue(_store, _award_binding.issuer, [award], arena, _authority)
	if current.status != ProfileStore.CommitResult.COMMITTED or current.generation != 2:
		return false
	var recovered := PartyProgression.reopen(_setup, _catalog, _store.frontier(String(RUN)))
	if recovered == null or _choice_snapshot(recovered) != _frozen_choices or _store.balance(Currency).native_at_scale(0) != 19:
		return false
	print("WP25_GATEWAY_REWARDS ", JSON.stringify({"entry_tick": _entry_tick, "retired_payout": 0,
		"arena_payout": 2, "generation": current.generation, "preserved_choices": _frozen_choices.size(),
		"old_epoch": _overworld_award_frontier.epoch, "arena_epoch": arena.epoch}))
	return true


func _run_host() -> void:
	if _waiting:
		_waiting = false
		if _authority.retry_gateway() != Settlement.ENTERED:
			_finish(false)
			return
		var preparation := _preparation()
		if (preparation == null or preparation.entered_at != _entry_tick or preparation.ready_at != _entry_tick + 600
				or preparation.remaining_ticks != 600):
			_finish(false)
			return
		if _early:
			_facts["early_marker"] = _authority.checkpoint().get("early_gateway_tick", 0)
		_world_epoch += 1
		_baseline = 2
		var corpse := _party.view(HOST, CombatInstant.at_tick(_entry_tick))
		_facts["body_wait_preserved"] = not corpse.alive and corpse.realm == Arena and corpse.wait_until.tick == _body_wait
		_facts["settled"] = _store.balance(Currency).native_at_scale(0)
		_facts["generation"] = _store.checkpoint()["generation"]
		if not _verify_carried_choices_and_awards():
			_finish(false)
			return
		var trial_outcomes := _authority.gateway_trial_outcomes()
		var saved := _authority.checkpoint()
		var reopened := RunAuthority.new()
		if (not _trial_held or _trial.phase != RunRealmTrial.Phase.DORMANT
				or trial_outcomes != {&"garden/native-trial": RunRealmTrial.GATEWAY_RESET}
				or not reopened.restore(_setup, HOST, saved) or reopened.gateway_trial_outcomes() != trial_outcomes):
			_finish(false)
			return
		print("WP25_GATEWAY_TRIALS ", JSON.stringify({"waiting": _trial_held, "outcomes": trial_outcomes,
			"entry_tick": _entry_tick, "reopened": true}))
		if not _publish_scope():
			_finish(false)
			return
	super._run_host()


func _close_and_publish() -> bool:
	_received_click = false
	_received_motion = false
	if not _authority.close_tick() or not _authority.valid:
		return false
	var state := _snapshot()
	if _baseline == 1:
		if (_authority.clicks.size() != 1 or state.tick != _entry_tick or state.acknowledged != 1
				or _kernel.advance_survival(CombatInstant.at_tick(state.tick)).result != CombatKernel.Result.CLOSED
				or _enter(_authority.clicks[0]) != Settlement.SETTLEMENT_WAIT):
			return false
		_facts["gated_before_rebaseline"] = (_authority.next_tick() == _entry_tick + 1
			and not _authority.can_open_earning_group() and _store.balance(Currency).sign_value == 0
			and _preparation() == null
			and _party.view(HOST, CombatInstant.at_tick(_entry_tick)).realm == GARDEN
			and _choice_snapshot(_progression) == _frozen_choices)
		_trial_held = (_trial.observe(CombatInstant.at_tick(_entry_tick)) == RunRealmTrial.Observation.RETAINED
			and _authority.gateway_trial_outcomes().is_empty())
		_waiting = true
		return _facts["gated_before_rebaseline"] and _trial_held
	_facts["arena_movement_ack"] = state.acknowledged
	return state.acknowledged == 2 and _authority.clicks.is_empty() and _send(Kinds.STATE, state.pack())


func _host_verdict() -> bool:
	var preparation := _preparation()
	return (preparation != null and preparation.remaining_ticks == 599
		and _authority.next_tick() == _entry_tick + 2 and _facts.get("stale_refused", false)
		and _facts.get("body_wait_preserved", false) and _facts.get("settled", 0) == 17
		and _facts.get("generation", 0) == 1)


func _actors_for_scope(scope: RecipientView.Scope, now: CombatInstant) -> Array[RecipientView.Actor]:
	var actors := super._actors_for_scope(scope, now)
	if _early and scope.realm == OUTSIDE:
		for mark: RunObservatoryGateway.Mark in _observatory.view_for(scope.seat):
			if mark.id == RunObservatoryGateway.GATE:
				_facts["visible_gate"] = [mark.position.x, mark.position.y]
				scope.actors[mark.id] = true
				actors.append(_actor(mark.id, scope.realm, mark.position))
	return actors


func _receive_view(peer: ENetPacketPeer, frame: NativeSessionFrame, body: PackedByteArray) -> bool:
	if _replica.receive_frame(frame) != GuestReplica.Acceptance.APPLIED:
		return false
	var view := RecipientView.read(body)
	if view == null or view.party != {"host": "down", "guest": "living"}:
		return false
	if view.baseline == 1:
		var visible := ["guest", String(RunObservatoryGateway.GATE)] if _early else ["guest"]
		if view.epoch != EPOCH or view.realm != String(OUTSIDE) or view.tick != _entry_tick - 1 or _replica.actor_ids() != visible:
			return false
		var at := _movement.position()
		var target := RealmSweep.Point.new(at.x + 12.0, at.y)
		if _early:
			target = _replica.actor_pose(String(RunObservatoryGateway.GATE), view.tick)
			if target == null:
				return false
			_facts["clicked_visible_gate"] = [target.x, target.y]
		_sent_click = _movement.interaction_packet(PlayerCommand.new(PlayerCommand.INTERACT, target.x, target.y))
	else:
		if (view.baseline != 2 or view.epoch != EPOCH + 1 or view.realm != String(Arena) or view.tick != _entry_tick
				or _replica.actor_ids() != ["guest", "host"] or not view.explored.is_empty()):
			return false
		_facts["arena_epoch"] = view.epoch
		_facts["arrival_tick"] = view.tick
		_facts["party"] = view.party
		_facts["visible"] = _replica.actor_ids()
		_frames[RELIABLE] = true
	if not _capture.is_empty() and DisplayServer.get_name() != "headless":
		_capture_and_send(peer, view)
		return true
	return _send_view_commands(peer, view.baseline)


func _capture_and_send(peer: ENetPacketPeer, view: RecipientView.Snapshot) -> void:
	if _display == null:
		_display = GatewayView.new()
		add_child(_display)
	_display.sample = view
	_display.queue_redraw()
	await RenderingServer.frame_post_draw
	var name := "approach.png" if view.baseline == 1 else "arena.png"
	if get_viewport().get_texture().get_image().save_png(_capture.path_join(name)) != OK or not _send_view_commands(peer, view.baseline):
		_finish(false)


func _send_view_commands(peer: ENetPacketPeer, baseline: int) -> bool:
	var movement := _movement.issue(PlayerCommand.new(PlayerCommand.MOVE_AXES, 1.0))
	return (_link.send(peer, SEQUENCED, EPOCH, baseline, movement) == OK
		and _link.send(peer, RELIABLE, EPOCH, baseline, _sent_click) == OK)


func _finish_guest_move(peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	if scope.realm != Arena or scope.state.epoch != EPOCH + 1 or scope.state.acknowledged != 2 or scope.state.tick != _entry_tick + 1:
		return false
	_facts["arena_movement_ack"] = scope.state.acknowledged
	_frames[SEQUENCED] = true
	return _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) == OK


func _finish(passed: bool) -> void:
	var closed := _store.close()
	super._finish(passed and closed)
