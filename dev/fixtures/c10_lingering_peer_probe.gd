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
var _motion_queued := false
var _motion_tick := 2
var _ack_ticks: Array[int] = [1]
var _acks: Array[int] = []
var _strikes: Array[int] = []
var _pulses: Array[int] = []
var _observations: Array[Array] = []
var _resonances: Array[int] = []
var _frames_saved: Array[int] = []
var _bleed := false
var _sample_ticks := BURN_CHILL_SAMPLES
var _capture_ticks := [161, 241]
var _capture_name := "lingering"
var _bleed_stacks: Array[Array] = []
var _target_slow_resistance: int


func _ready() -> void:
	var configured := _configure_case()
	super._ready()
	if not is_processing() or _role not in ["host", "guest"]:
		return
	if not configured:
		_finish(false)
		return
	if _caster == GUEST:
		if _motion_tick > 2:
			_ack_ticks.append(_motion_tick - 1)
		_ack_ticks.append(_motion_tick)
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
		title.text = _case_title()
		add_child(title)


func _configure_case() -> bool:
	var rank_argument := OS.get_environment("AGIP_LINGERING_RANK")
	_rank = rank_argument.to_int()
	_caster = StringName(OS.get_environment("AGIP_LINGERING_CASTER"))
	_capture = OS.get_environment("AGIP_LINGERING_CAPTURE")
	var status_argument := OS.get_environment("AGIP_LINGERING_STATUS")
	_bleed = status_argument == "bleed"
	if _bleed and rank_argument in ["4", "5"]:
		_sample_ticks = [0, 1, 61, 121, 181, 241, 301, 315, 316, 318]
		_capture_ticks = [301, 316]
		return _caster in [HOST, GUEST]
	if _bleed:
		_sample_ticks = BLEED_SAMPLES
		_capture_ticks = [181, 241]
	return (rank_argument in ["0", "1", "2"] and _caster in [HOST, GUEST]
		and status_argument in ["", "burn-chill", "bleed"])


func _case_title() -> String:
	return ("Bleed · Lingering Essence rank %d · %s caster" if _bleed
		else "Lingering Essence · rank %d · %s caster") % [_rank, _caster]


func _reward_power() -> StringName:
	return _prepared_power()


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
	var power := _reward_power()
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	for seat: StringName in [HOST, GUEST]:
		var learns_power := _learns_fixture_power(seat)
		var slots: Array[StringName] = []
		slots.resize(RunPreparation.CANDIDATE_SLOTS)
		slots.fill(&"")
		if learns_power:
			_fill_caster_slots(slots, power)
		var build := StarterEncounter.Build.new()
		var hero := _hero_for(seat)
		build.preparation = RunPreparation.select(catalog, hero, _weapon_for(seat), _runes_for(seat), slots,
			_fixture_unlocks(hero, power))
		build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(LANE_SEED), seat)
		if build.powers == null or (learns_power and not _select_rank(build.powers)):
			return false
		build.start = _start_for(seat)
		build.maximum_hp = Quantity.from_count(100)
		_configure_build(build)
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
	enemy.slow_resistance_basis_points = _target_slow_resistance
	enemy.windup_ticks = 1
	enemy.recovery_ticks = 1
	return _place_targets(enemy)


func _configure_build(_build: StarterEncounter.Build) -> void:
	pass


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	return _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(120, 128))


func _hero_for(_seat: StringName) -> StringName:
	return &"H01"


func _learns_fixture_power(seat: StringName) -> bool:
	return seat == _caster


func _fill_caster_slots(slots: Array[StringName], power: StringName) -> void:
	slots[0] = power


func _fixture_unlocks(hero: StringName, power: StringName) -> Dictionary[StringName, bool]:
	return {hero: true, &"R01": true, &"R04": true, &"R05": true, power: true}


func _weapon_for(_seat: StringName) -> StringName:
	return &"W01"


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster:
		runes.assign([&"R01", &""] if _bleed else [&"R04", &"R05"])
	return runes


func _start_for(seat: StringName) -> RealmSweep.Point:
	return RealmSweep.Point.new(62, 128) if seat == _caster else RealmSweep.Point.new(96, 226)


func _select_rank(queue: RunRewardQueue) -> bool:
	var power := _reward_power()
	for _attempt: int in 20:
		if queue.rank(power) == _rank:
			return true
		var offer := queue.read_offer(queue.earn(0))
		if offer == null:
			return false
		if offer.options.has(power) and queue.select(offer.ordinal, power) != RunRewardQueue.Selection.APPLIED:
			return false
	return queue.rank(power) == _rank


func _prepared_power() -> StringName:
	return POWER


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
	if _caster == GUEST and not _motion_queued and tick == _motion_tick:
		_motion_queued = _bridge.submit(_encounter, command) == Queued
		return _motion_queued
	return false


func _advance_host() -> bool:
	return true


func _physics_process(_delta: float) -> void:
	if _role != "host" or not _received_motion:
		return
	var tick := _encounter.next_tick()
	if tick > int(_sample_ticks.back()):
		return
	if tick == _motion_tick:
		if _caster == GUEST and not _motion_queued:
			return
		if _caster == HOST:
			var motion := RunIntent.new(RUN, EPOCH, OUTSIDE, HOST, tick, 1, PlayerCommand.MOVE_TO, _caster_motion())
			if _encounter.submit(HOST, motion) != Queued:
				_finish(false)
				return
	if (not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect_combat()
			or not _before_publish_tick(tick)):
		_finish(false)
		return
	if tick in _ack_ticks:
		var snapshot := _encounter.movement_state(GUEST, _baseline, tick + 1)
		if snapshot.acknowledged != _guest_sequence_at(tick) or not _send(Kinds.STATE, snapshot.pack()):
			_finish(false)
			return
	if tick in _sample_ticks and not _publish_sample(tick):
		_finish(false)


func _before_publish_tick(_tick: int) -> bool:
	return true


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
		elif _bleed and hit.family == CombatBurn.FINAL_RESONANCE:
			_resonances.append(hit.at)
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
	if view.tick != int(_sample_ticks.back()):
		return true
	_frames[RELIABLE] = true
	return (_acks == _ack_ticks
		and (_display == null or _frames_saved == _capture_ticks)
		and _link.send(peer, ADMISSION, EPOCH, 4, NativeAdmissionMessage.leave()) == OK)


func _finish_guest_move(peer: ENetPacketPeer, scope: GuestMovement.Scope) -> bool:
	var tick := scope.state.tick
	if (scope.realm != OUTSIDE or _acks.size() >= _ack_ticks.size() or tick != _ack_ticks[_acks.size()]
			or scope.state.acknowledged != _guest_sequence_at(tick)):
		return false
	_acks.append(tick)
	_frames[SEQUENCED] = true
	return _caster != GUEST or tick != _motion_tick - 1 or _send_motion(peer, 2, _caster_motion())


func _guest_sequence_at(tick: int) -> int:
	return 2 if _caster == GUEST and tick == _motion_tick else 1


func _send_motion(peer: ENetPacketPeer, sequence: int, command: PlayerCommand) -> bool:
	var packet := _movement.issue(command)
	return not packet.is_empty() and _link.send(peer, SEQUENCED, EPOCH, sequence, packet) == OK


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var status_cue := -1
	var cue_family := CombatBurn.FINAL_RESONANCE if _bleed else CombatBurn.FAMILY
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == cue_family and cue.position.x == 120.0 and cue.position.y == 128.0:
			if status_cue >= 0 or cue.ends != cue.impact + 10:
				return false
			status_cue = cue.impact
	var expected_cue := 316 if _bleed and _rank == 5 and tick >= 316 else -1
	if not _bleed:
		for due: int in _expected_pulses():
			if tick >= due and tick < due + 10:
				expected_cue = due
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id != TARGET:
			continue
		var scale := 6 if _bleed and _rank >= 4 else 0
		_observations.append([tick, fighter.hp.native_at_scale(scale), fighter.chilled, status_cue])
		return (fighter.chilled == (not _bleed and tick > 0 and tick <= [121, 151, 181][_rank])
			and status_cue == expected_cue)
	return false


func _expected_pulses() -> Array[int]:
	if _bleed and _rank >= 4:
		return [61, 121, 181, 241, 301]
	return [61, 121, 181, 241] if _rank == 2 else [61, 121, 181]


func _host_verdict() -> bool:
	var after_last_sample: int = _sample_ticks.back() + 1
	var mover := _encounter.movement_state(_caster, _baseline, after_last_sample)
	return (_encounter.next_tick() == after_last_sample and _strikes == [1] and _pulses == _expected_pulses()
		and _resonances == ([316] if _bleed and _rank == 5 else []) and _observations.size() == _sample_ticks.size() and mover.position.y == 215.0
		and mover.acknowledged == (2 if _caster == GUEST else 1))


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 215)


func _save(tick: int) -> void:
	if get_viewport().get_texture().get_image().save_png(_capture.path_join("%s-%d.png" % [_capture_name, tick])) == OK:
		_frames_saved.append(tick)


func _finish(passed: bool) -> void:
	set_physics_process(false)
	_print_receipt(passed)
	super._finish(passed)


func _print_receipt(passed: bool) -> void:
	var receipt := {"role": _role, "rank": _rank, "caster": _caster, "passed": passed,
		"strikes": _strikes, "acks": _acks, "observations": _observations}
	if _bleed:
		receipt["bleeds"] = _pulses
		receipt["bleed_stacks"] = _bleed_stacks
		if _rank >= 4:
			receipt["resonances"] = _resonances
	else:
		receipt["burns"] = _pulses
	print("C10_LINGERING_PEER ", JSON.stringify(receipt))
