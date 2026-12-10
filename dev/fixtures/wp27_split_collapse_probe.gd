extends "res://dev/fixtures/wp25_native_passage_probe.gd"
## Native recipient views at the staged 25:00 boundary after a real optional passage.

const CUT := RunParty.COLLAPSE_TICK
const WORLD_OLD := &"split-foundry-resident"
const GARDEN_OLD := &"split-garden-resident"
const WORLD_SITE := &"split-foundry-arrival"
const GARDEN_SITE := &"split-garden-arrival"

var _samples: Array[Dictionary] = []
var _clock: RunClockDisplay
var _display: StarterEncounterView
var _ready_file: String
var _capture_folder: String
var _finished := false


func _ready() -> void:
	_ready_file = OS.get_environment("AGIP_R290_READY")
	_capture_folder = OS.get_environment("AGIP_R290_CAPTURE")
	super._ready()
	# Key generation uses the original fixture's separate command.
	if is_processing() and _ready_file.is_empty():
		_finish(false)


func _start_run() -> bool:
	if not super._start_run():
		return false
	var foundry := _rooms[OUTSIDE].module_center(&"ancient_foundry")
	var garden := _rooms[GARDEN].module_center(WorldTopology.ENTRY)
	if foundry == null or garden == null:
		return false
	var outside := _rooms[OUTSIDE].geometry()
	if not outside.commit_circle_pose(HOST, 0, foundry):
		return false
	_rooms[OUTSIDE].observe_seat(HOST, OUTSIDE, foundry)
	var activity := WorldActivity.new(_kernel, SEED)
	if (not activity.enable_enemy_scaling(_party.initialized_seats().size())
			or not activity.register_realm(_rooms[OUTSIDE]) or not activity.register_realm(_rooms[GARDEN])
			or not activity.track_player(HOST) or not activity.track_player(GUEST)):
		return false
	_authority.activity = activity
	var world_rules := _rules(&"foundry", 20)
	var garden_rules := _rules(&"garden", 24)
	var world_resident := RealmSweep.Point.new(foundry.x + 56.0, foundry.y)
	var garden_resident := RealmSweep.Point.new(garden.x + 56.0, garden.y)
	if (_rooms[OUTSIDE].spawn_region(world_resident) != &"runic_expanse"
			or not activity.introduce_enemy(WORLD_OLD, OUTSIDE, world_rules, world_resident)
			or not activity.introduce_enemy(GARDEN_OLD, GARDEN, garden_rules, garden_resident)):
		return false
	# Stage existing wounds before either recipient observes a Collapse sample.
	_kernel._actors[WORLD_OLD].hp.amount = Quantity.from_count(17)
	_kernel._actors[GARDEN_OLD].hp.amount = Quantity.from_count(13)
	return (_schedule(WORLD_SITE, OUTSIDE, world_rules, RealmSweep.Point.new(foundry.x - 56.0, foundry.y))
		and _schedule(GARDEN_SITE, GARDEN, garden_rules, RealmSweep.Point.new(garden.x - 56.0, garden.y)))


func _advance_host() -> bool:
	if _authority.next_tick() <= 2:
		return super._advance_host()
	if not _samples.is_empty() or FileAccess.get_file_as_string(_ready_file) != "passage-acknowledged":
		return true
	if (_authority.next_tick() != 3 or not super._host_verdict() or _kernel.pending_count() != 0
			or _kernel.advance_survival(CombatInstant.at_tick(CUT - 2)).result != CombatKernel.Result.CLOSED):
		return _failure("stage only after native passage and movement")
	_authority._closed_tick = CUT - 2
	_party._tick = CUT - 2
	_authority.activity._tick = CUT - 2
	for tick: int in range(CUT - 1, CUT + 2):
		if not _authority.close_tick() or not _authority.valid or _authority.next_tick() != tick + 1:
			return _failure("close each boundary tick")
		var host := RecipientView.read(_projection(HOST, OUTSIDE, tick))
		if (not _sample(host, HOST, OUTSIDE)
				or not _send(Kinds.VIEW, _projection(GUEST, GARDEN, tick))):
			return _failure("publish the filtered boundary")
	return true


func _host_verdict() -> bool:
	return (_samples.size() == 3 and _authority.next_tick() == CUT + 2
		and _facts.get("stale_refused", false) and _facts.get("movement_ack") == 2
		and _facts.get("host_realm") == OUTSIDE and _facts.get("guest_realm") == GARDEN)


func _finish_guest_move(_peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	if scope.realm != GARDEN or scope.state.acknowledged != 2 or scope.state.tick != 2:
		return false
	_frames[SEQUENCED] = true
	_facts["movement_ack"] = scope.state.acknowledged
	return _write(_ready_file, "passage-acknowledged".to_utf8_buffer())


func _receive_view(peer: ENetPacketPeer, frame: NativeSessionFrame, body: PackedByteArray) -> bool:
	var snapshot := RecipientView.read(body)
	if snapshot == null:
		return _failure("decode the native view")
	if snapshot.tick < CUT - 1:
		return super._receive_view(peer, frame, body)
	if (_facts.get("movement_ack") != 2 or _replica.receive_frame(frame) != GuestReplica.Acceptance.APPLIED
			or not _sample(snapshot, GUEST, GARDEN)):
		return _failure("receive each local Collapse sample")
	if snapshot.tick == CUT + 1:
		return _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) == OK
	return true


func _projection(seat: StringName, realm: StringName, tick: int) -> PackedByteArray:
	var scope := RecipientView.Scope.new()
	scope.seat = seat
	scope.realm = realm
	var actors := _seat_actors(CombatInstant.at_tick(tick))
	var view := StarterEncounter.View.new()
	view.player = _fighter(seat, realm, false)
	view.tick = tick
	view.realm = realm
	view.epoch = EPOCH
	view.barrier = Quantity.from_count(0)
	# Supply the other realm's subjects too, so its absence is a filter control.
	for pair: Array in [[WORLD_OLD, OUTSIDE], [GARDEN_OLD, GARDEN],
			[_arrived(WORLD_SITE), OUTSIDE], [_arrived(GARDEN_SITE), GARDEN]]:
		var id: StringName = pair[0]
		if _kernel.actor_vitals(id) != null:
			var fighter := _fighter(id, pair[1], true)
			actors.append(_actor(id, pair[1], fighter.at))
			view.others.append(fighter)
	for actor: RecipientView.Actor in actors:
		scope.actors[actor.id] = true
	return RecipientView.pack(scope, EPOCH, _baseline, tick, 1, "0", _party.status_ids(),
		actors, [], _rooms[realm], ReplicationMessage.MAX_BODY, &"", {}, view)


func _fighter(id: StringName, realm: StringName, enemy: bool) -> StarterEncounter.Fighter:
	var vitals := _kernel.actor_vitals(id)
	var geometry := _rooms[realm].geometry()
	var fighter := StarterEncounter.Fighter.new()
	fighter.id = id
	fighter.at = geometry.circle_center(id, 0)
	fighter.radius = geometry.circle_radius(id, 0)
	fighter.hp = vitals.hp
	fighter.maximum = vitals.maximum
	fighter.enemy = enemy
	return fighter


func _sample(snapshot: RecipientView.Snapshot, seat: StringName, realm: StringName) -> bool:
	if (snapshot == null or snapshot.encounter == null or snapshot.encounter.player.id != seat
			or snapshot.tick != CUT - 1 + _samples.size() or snapshot.realm != String(realm)
			or snapshot.party != {"host": "living", "guest": "living"} or snapshot.baseline != 2):
		return false
	var view := snapshot.encounter
	if _role == "guest":
		view = _replica.encounter_view(seat, snapshot.tick)
	if view == null:
		return false
	if _clock == null:
		_clock = RunClockDisplay.new()
		add_child(_clock)
	_clock.present(view.tick, realm, true)
	var enemies := {}
	for fighter: StarterEncounter.Fighter in view.others:
		enemies[fighter.id] = [fighter.hp.native_at_scale(6), fighter.maximum.native_at_scale(6)]
	_samples.append({"tick": view.tick, "realm": realm, "seats": snapshot.party,
		"actors": snapshot.actors.keys(), "enemies": enemies, "clock": _clock._time_label.text,
		"tier": _clock._tier, "tier_label": _clock._tier_label.text if _clock._tier_label.visible else ""})
	if not _capture_folder.is_empty() and DisplayServer.get_name() != "headless":
		_render(view, realm)
	return true


func _render(view: StarterEncounter.View, realm: StringName) -> void:
	if _display == null:
		_display = StarterEncounterView.new()
		add_child(_display)
		move_child(_display, 0)
		_display.scale = Vector2.ONE * 1.6
		var point := Vector2(view.player.at.x, view.player.at.y)
		_display.position = get_viewport().get_visible_rect().size * 0.5 - point * _display.scale
		var cell := Vector2i((point / WorldTopology.MODULE_SIZE).floor())
		var layout := WorldTopology.generate(SEED) if realm == OUTSIDE else WorldTopology.generate_optional(SEED, realm)
		var floor := layout.realize(WorldExploration.SEALED_BLOCKER)
		var away := point + Vector2(0, 480)
		_display.prepare_floor([cell], StarterEncounterView.section_edges([cell], floor), away, away)
	_display.display(view)


func _finish(passed: bool) -> void:
	if _finished:
		return
	_finished = true
	set_process(false)
	if _display != null:
		await RenderingServer.frame_post_draw
		passed = (get_viewport().get_texture().get_image().save_png(
			_capture_folder.path_join("collapse.png")) == OK and passed)
	print("WP27_SPLIT_COLLAPSE ", JSON.stringify({"played": passed, "passage": _facts, "samples": _samples}))
	super._finish(passed)


func _failure(stage: String) -> bool:
	print("WP27_SPLIT_COLLAPSE_FAILURE ", stage, " ", JSON.stringify(_facts))
	return false


func _schedule(site_id: StringName, realm: StringName, rules: WorldEnemy.Rules, at: RealmSweep.Point) -> bool:
	var site := WorldActivity.SpawnSite.new()
	site.realm = realm
	site.id = site_id
	site.first_tick = CUT
	site.period = 120
	site.limit = 1
	site.rules = rules
	site.positions = [at]
	return _authority.activity.schedule_spawn(site)


static func _arrived(site: StringName) -> StringName:
	return StringName("spawn/%d:%s/%d" % [site.length(), site, CUT])


static func _rules(faction: StringName, maximum: int) -> WorldEnemy.Rules:
	var rules := WorldEnemy.Rules.new()
	rules.faction = faction
	rules.family = &"fixture/split-collapse"
	rules.hp = Quantity.from_count(maximum)
	rules.damage = Quantity.from_count(1)
	rules.radius = 4.0
	rules.sight = 48.0
	rules.attack_range = 40.0
	rules.attack_radius = 6.0
	rules.windup_ticks = 1
	rules.recovery_ticks = 6
	return rules
