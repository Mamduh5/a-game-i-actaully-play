extends "res://dev/fixtures/wp25_native_passage_probe.gd"
## One Sword hit on the authoritative host, followed by the caster's retreat.

const LANE_SEED := 3207
const ROSTER := preload("res://src/catalog/starter_roster.tres")
const TARGET := &"target"
const POWER := StarterCombatRules.LINGERING_ESSENCE
const LAST_TICK := 272
const BURN_CHILL_SAMPLES := [0, 1, 61, 121, 122, 131, 151, 152, 161, 181, 182, 191, 241, 251, LAST_TICK]
const BLEED_SAMPLES := [0, 1, 61, 121, 180, 181, 182, 225, 226, 227, 241, 270, 271, LAST_TICK]

var _encounter: StarterEncounter
var _caster: StringName
var _rank: int
var _capture: String
var _display: StarterEncounterView
var _retreat_queued := false
var _acks: Array[int] = []
var _strikes: Array[int] = []
var _pulses: Array[int] = []
var _observations: Array[Array] = []
var _frames_saved: Array[int] = []
var _bleed := false
var _sample_ticks := BURN_CHILL_SAMPLES
var _capture_ticks := [161, 241]
var _bleed_stacks: Array[Array] = []


func _ready() -> void:
	var rank_argument := OS.get_environment("AGIP_LINGERING_RANK")
	_rank = rank_argument.to_int()
	_caster = StringName(OS.get_environment("AGIP_LINGERING_CASTER"))
	_capture = OS.get_environment("AGIP_LINGERING_CAPTURE")
	var status_argument := OS.get_environment("AGIP_LINGERING_STATUS")
	_bleed = status_argument == "bleed"
	if _bleed:
		_sample_ticks = BLEED_SAMPLES
		_capture_ticks = [181, 241]
	super._ready()
	if not is_processing() or _role not in ["host", "guest"]:
		return
	if (rank_argument not in ["0", "1", "2"] or _caster not in [HOST, GUEST]
			or status_argument not in ["", "burn-chill", "bleed"]):
		_finish(false)
		return
	# The observation runs beyond the base probe's short admission window.
	_deadline = Time.get_ticks_msec() + 15000
	if _role == "guest" and DisplayServer.get_name() != "headless":
		var floor := WorldExploration.create(WorldTopology.generate(LANE_SEED), [GUEST])
		_display = StarterEncounterView.new()
		_display.position = Vector2(285, 43)
		_display.scale = Vector2(2, 2)
		add_child(_display)
		_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
		var title := Label.new()
		title.position = Vector2(330, 20)
		title.text = "Lingering Essence · rank %d · %s caster" % [_rank, _caster]
		if _bleed:
			title.text = "Bleed · Lingering Essence rank %d · %s caster" % [_rank, _caster]
		add_child(title)


func _start_run() -> bool:
	var catalog := ROSTER.compile()
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = RUN
	setup.authority_id = HOST
	setup.epoch = EPOCH
	setup.seed = LANE_SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {HOST: OUTSIDE, GUEST: OUTSIDE}
	var floor := WorldExploration.create(WorldTopology.generate(LANE_SEED), [HOST, GUEST])
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	for seat: StringName in [HOST, GUEST]:
		var casting := seat == _caster
		var slots: Array[StringName] = []
		slots.resize(RunPreparation.CANDIDATE_SLOTS)
		slots.fill(&"")
		var runes: Array[StringName] = [&"", &""]
		if casting:
			slots[0] = POWER
			runes.assign([&"R01", &""] if _bleed else [&"R04", &"R05"])
		var build := StarterEncounter.Build.new()
		build.preparation = RunPreparation.select(catalog, &"H01", &"W01", runes, slots,
			{&"R01": true, &"R04": true, &"R05": true, POWER: true})
		build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(LANE_SEED), seat)
		if build.powers == null or (casting and not _select_rank(build.powers)):
			return false
		build.start = RealmSweep.Point.new(62, 128) if casting else RealmSweep.Point.new(96, 226)
		build.maximum_hp = Quantity.from_count(100)
		builds[seat] = build
	_encounter = StarterEncounter.assemble(setup, HOST, floor, builds)
	if _encounter == null:
		return false
	_bridge = HostMovementBridge.new(_encounter)
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/target"
	enemy.hp = Quantity.from_count(200)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.sight = 10.0
	enemy.attack_range = 10.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	return _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(120, 128))


func _select_rank(queue: RunRewardQueue) -> bool:
	for _attempt: int in 20:
		if queue.rank(POWER) == _rank:
			return true
		var offer := queue.read_offer(queue.earn(0))
		if offer == null:
			return false
		if offer.options.has(POWER) and queue.select(offer.ordinal, POWER) != RunRewardQueue.Selection.APPLIED:
			return false
	return queue.rank(POWER) == _rank


func _publish_scope() -> bool:
	var baseline := MovementBaseline.new()
	baseline.realm = OUTSIDE
	baseline.state = _encounter.movement_state(GUEST, _baseline, 1)
	return (_bridge.bind(1, _connection, EPOCH, RUN, EPOCH, OUTSIDE, GUEST, _baseline)
		and _send(Kinds.BASELINE, baseline.pack()) and _publish_sample(0))


func _queue_command(command: NativeSessionHost.Command) -> bool:
	var tick := _encounter.next_tick()
	if not _received_motion and tick == 1:
		_received_motion = _bridge.submit(_encounter, command) == Queued
		return _received_motion
	if _caster == GUEST and not _retreat_queued and tick == 2:
		_retreat_queued = _bridge.submit(_encounter, command) == Queued
		return _retreat_queued
	return false


func _advance_host() -> bool:
	return true


func _physics_process(_delta: float) -> void:
	if _role != "host" or not _received_motion:
		return
	var tick := _encounter.next_tick()
	if tick > LAST_TICK:
		return
	if tick == 2:
		if _caster == GUEST and not _retreat_queued:
			return
		if _caster == HOST:
			var retreat := RunIntent.new(RUN, EPOCH, OUTSIDE, HOST, tick, 1, PlayerCommand.MOVE_TO, _retreat())
			if _encounter.submit(HOST, retreat) != Queued:
				_finish(false)
				return
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect_combat():
		_finish(false)
		return
	if tick == 1 or (_caster == GUEST and tick == 2):
		var snapshot := _encounter.movement_state(GUEST, _baseline, tick + 1)
		if snapshot.acknowledged != tick or not _send(Kinds.STATE, snapshot.pack()):
			_finish(false)
			return
	if tick in _sample_ticks and not _publish_sample(tick):
		_finish(false)


func _collect_combat() -> bool:
	var periodic_family := &"R01.bleed" if _bleed else CombatBurn.FAMILY
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if not hit.get("damage", false):
			continue
		if hit.owner != _caster or hit.target != TARGET or hit.eliminated:
			return false
		if hit.family == &"W01":
			_strikes.append(hit.at)
		elif hit.family == periodic_family:
			_pulses.append(hit.at)
		else:
			return false
	return true


func _publish_sample(tick: int) -> bool:
	if _bleed and not _observe_bleed_stacks(tick):
		return false
	var snapshot := _encounter.movement_state(GUEST, _baseline, tick + 1)
	var view := _encounter.view_for(GUEST)
	return (_observe(view, tick)
		and _send(Kinds.VIEW, RecipientView.pack_encounter(view, snapshot, OUTSIDE, _encounter.party_statuses(), null)))


func _observe_bleed_stacks(tick: int) -> bool:
	var ledger: CombatBleedLedger = _encounter._kernel._bleeds.get(TARGET)
	var stacks := 0
	if ledger != null:
		var origin := CombatOrigin.new()
		origin.owner = _caster
		if ledger.owners().size() != 1 or not ledger.capture(CombatInstant.at_tick(tick)).has_owner(origin):
			return false
		stacks = ledger.stack_count()
	_bleed_stacks.append([tick, stacks])
	return true


func _receive_view(peer: ENetPacketPeer, frame: NativeSessionFrame, _body: PackedByteArray) -> bool:
	if _replica.receive_frame(frame) != GuestReplica.Acceptance.APPLIED:
		return false
	var view := _replica.encounter_view(GUEST, RunAuthority.MAX_TICK)
	if (view == null or _observations.size() >= _sample_ticks.size()
			or view.tick != _sample_ticks[_observations.size()] or not _observe(view, view.tick)):
		return false
	if _display != null:
		_display.display(view)
		if view.tick in _capture_ticks:
			RenderingServer.frame_post_draw.connect(_save.bind(view.tick), CONNECT_ONE_SHOT)
	if view.tick == 0:
		return _send_motion(peer, 1, PlayerCommand.new(PlayerCommand.MOVE_AXES))
	if view.tick != LAST_TICK:
		return true
	_frames[RELIABLE] = true
	return (_acks == ([1, 2] if _caster == GUEST else [1])
		and (_display == null or _frames_saved == _capture_ticks)
		and _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) == OK)


func _finish_guest_move(peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	if scope.realm != OUTSIDE or scope.state.acknowledged != scope.state.tick:
		return false
	_acks.append(scope.state.tick)
	_frames[SEQUENCED] = true
	return _caster != GUEST or scope.state.tick != 1 or _send_motion(peer, 2, _retreat())


func _send_motion(peer: ENetPacketPeer, sequence: int, command: PlayerCommand) -> bool:
	var packet := _movement.issue(command)
	return not packet.is_empty() and _link.send(peer, SEQUENCED, EPOCH, sequence, packet) == OK


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var burn_cue := -1
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == CombatBurn.FAMILY and cue.position.x == 120.0 and cue.position.y == 128.0:
			if burn_cue >= 0 or cue.ends != cue.impact + 10:
				return false
			burn_cue = cue.impact
	var expected_cue := -1
	if not _bleed:
		for due: int in _expected_pulses():
			if tick >= due and tick < due + 10:
				expected_cue = due
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id != TARGET:
			continue
		_observations.append([tick, fighter.hp.native_at_scale(0), fighter.chilled, burn_cue])
		return (fighter.chilled == (not _bleed and tick > 0 and tick <= [121, 151, 181][_rank])
			and burn_cue == expected_cue)
	return false


func _expected_pulses() -> Array[int]:
	return [61, 121, 181, 241] if _rank == 2 else [61, 121, 181]


func _host_verdict() -> bool:
	var mover := _encounter.movement_state(_caster, _baseline, LAST_TICK + 1)
	return (_encounter.next_tick() == LAST_TICK + 1 and _strikes == [1] and _pulses == _expected_pulses()
		and _observations.size() == _sample_ticks.size() and mover.position.y == 215.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


static func _retreat() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 215)


func _save(tick: int) -> void:
	if get_viewport().get_texture().get_image().save_png(_capture.path_join("lingering-%d.png" % tick)) == OK:
		_frames_saved.append(tick)


func _finish(passed: bool) -> void:
	set_physics_process(false)
	var receipt := {"role": _role, "rank": _rank, "caster": _caster, "passed": passed,
		"strikes": _strikes, "acks": _acks, "observations": _observations}
	if _bleed:
		receipt["bleeds"] = _pulses
		receipt["bleed_stacks"] = _bleed_stacks
	else:
		receipt["burns"] = _pulses
	print("C10_LINGERING_PEER ", JSON.stringify(receipt))
	super._finish(passed)
