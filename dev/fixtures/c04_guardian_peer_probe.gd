extends "res://dev/fixtures/wp32_peer_encounter.gd"
## A directed hostile release and both familiar owners on an authenticated host.

const ATTACK := &"fixture/guardian-peer-approach"
const TARGET := &"guardian-approach"
const LAST_TICK := 76

var _guardian_owner: StringName
var _area := false
var _gesture_sent := false
var _captured_guardian := false
var _manual_count: int
var _guardian_hits: Array[Dictionary] = []
var _familiar_hits: Dictionary[StringName, int] = {}
var _hostile_hits: Array[Dictionary] = []


func _ready() -> void:
	_area = OS.get_environment("AGIP_R57_GUARDIAN_AREA") == "1"
	super._ready()
	if _screen != null:
		_screen._title.text = "%s · Guardian and Familiar" % _role.capitalize()
		_screen._control.text = "Intercept the hostile release"


func _assemble() -> bool:
	var catalog := ROSTER.compile()
	_guardian_owner = HOST if _preset == "bow" else GUEST
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = RUN
	setup.authority_id = HOST
	setup.seed = SEED
	setup.epoch = EPOCH
	setup.rules_revision = SoloStarterRun.RULES
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"guardian-peer-fixture"
	setup.initial_realms = {HOST: REALM, GUEST: REALM}
	_floor = WorldExploration.create(WorldTopology.generate(SEED), [HOST, GUEST])
	var builds: Dictionary[StringName, StarterEncounter.Build] = {}
	for seat: StringName in [HOST, GUEST]:
		var summoner := seat == _guardian_owner
		var hero := SharedEssence.HERO if summoner else StarterCombatRules.UNDYING
		var slots: Array[StringName] = []
		slots.resize(RunPreparation.CANDIDATE_SLOTS)
		slots.fill(&"")
		slots[0] = SketchFamiliar.FAMILY
		var build := StarterEncounter.Build.new()
		build.preparation = RunPreparation.select(catalog, hero, &"W01", [&"", &""], slots,
			{hero: true, SketchFamiliar.FAMILY: true})
		build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), seat)
		if build.powers == null:
			return _setup_failure("Familiar preparation", seat)
		for tick: int in range(1, 65):
			var offer := build.powers.read_offer(build.powers.earn(tick))
			if offer == null:
				return _setup_failure("Familiar offer", seat)
			if (offer.options.has(SketchFamiliar.FAMILY)
					and build.powers.select(offer.ordinal, SketchFamiliar.FAMILY) == RunRewardQueue.Selection.APPLIED):
				break
		if build.powers.rank(SketchFamiliar.FAMILY) != 1:
			return _setup_failure("Familiar rank", seat)
		build.start = RealmSweep.Point.new(90, 128) if summoner else RealmSweep.Point.new(100, 176)
		build.maximum_hp = Quantity.from_count(100)
		builds[seat] = build
	_encounter = StarterEncounter.assemble(setup, HOST, _floor, builds)
	if _encounter == null:
		return _setup_failure("encounter assembly", HOST)
	_bridge = HostMovementBridge.new(_encounter)
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"guardian-fixture"
	enemy.foes = [WorldEnemy.PARTY]
	enemy.family = ATTACK
	enemy.hp = Quantity.from_count(500)
	enemy.damage = Quantity.from_count(16)
	enemy.radius = 8.0
	enemy.sight = 110.0
	enemy.attack_range = 78.0
	enemy.attack_radius = 7.0
	enemy.windup_ticks = 30
	enemy.recovery_ticks = 120
	enemy.shield_interceptable = not _area
	if not _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(150, 128)):
		return _setup_failure("enemy placement", TARGET)
	if _screen != null:
		_screen.stage.prepare_floor(CELLS, StarterEncounterView.section_edges(CELLS, _floor.geometry()), PASSAGE, GOAL)
		_screen.present(_encounter.view_for(HOST))
	return true


func _setup_failure(stage: String, actor: StringName) -> bool:
	print("C04_GUARDIAN_SETUP ", stage, " ", actor)
	return false


func _send_baseline() -> bool:
	var sent := super._send_baseline()
	_started = _started or sent
	return sent


func _guest_step() -> void:
	if _preset != "bow" or _gesture_sent or _last_view_tick <= 0:
		return
	var view := _replica.encounter_view(GUEST, _last_view_tick)
	if view == null or not _gesture(view):
		return
	for command: PlayerCommand in _screen._router.drain():
		if command.action == PlayerCommand.MANUAL:
			if not _send_guest(_movement.interaction_packet(command), RELIABLE):
				_fail("guest Guardian input")


func _host_step() -> void:
	var tick := _encounter.next_tick()
	if _guardian_owner == HOST and tick == 2 and _gesture(_encounter.view_for(HOST)):
		for command: PlayerCommand in _screen._router.drain():
			if command.action == PlayerCommand.MANUAL:
				_local_seq += 1
				var intent := RunIntent.new(RUN, EPOCH, REALM, HOST, tick, _local_seq, command.action, command)
				if _encounter.submit(HOST, intent) != RunAuthority.Admission.QUEUED:
					_fail("host Guardian input")
					return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_fail("Guardian tick")
		return
	var closed := _encounter.closed_result()
	for outcome: Dictionary in closed.outcomes:
		if outcome.get("manual", false):
			_manual_count += 1
		if not outcome.get("damage", false):
			continue
		match outcome.family:
			ATTACK: _hostile_hits.append(outcome)
			LivingGuardian.STRIKE: _guardian_hits.append(outcome)
			SketchFamiliar.FAMILY:
				var owner: StringName = outcome.owner
				_familiar_hits[owner] = _familiar_hits.get(owner, 0) + 1
	var home := _encounter.view_for(HOST)
	_screen.present(home)
	_capture_guardian(home)
	var guest := _encounter.view_for(GUEST)
	_record({"tick": tick, "accepted": closed.accepted, "outcomes": closed.outcomes})
	var last := tick == LAST_TICK
	if last:
		_passed = _verdict()
		_ending = true
		_screen.capture("end.png")
	if tick % 3 == 0 or last:
		var state := _encounter.movement_state(GUEST, _baseline, tick + 1)
		if not _publish(Kinds.STATE, state.pack()) or not _send_view(guest, state, last):
			_fail("Guardian recipient scope")


func _accept_view(frame: NativeSessionFrame, wire: ReplicationMessage) -> bool:
	if not super._accept_view(frame, wire):
		return false
	var view := _replica.encounter_view(GUEST, _last_view_tick)
	if view != null:
		_capture_guardian(view)
		if wire.kind == Kinds.VIEW and view.tick == LAST_TICK and not _ending:
			_end_guest(_captured_guardian)
	return true


func _capture_guardian(view: StarterEncounter.View) -> void:
	if _captured_guardian:
		return
	if (not view.familiars.is_empty() and view.cues.any(
			func(cue: StarterCombat.Cue) -> bool: return cue.id == LivingGuardian.MANUAL)):
		_captured_guardian = true
		_screen.capture("guardian.png")


func _facts(view: StarterEncounter.View) -> Dictionary:
	var result := super._facts(view)
	var companions: Array[Array] = []
	for at: RealmSweep.Point in view.familiars:
		companions.append([roundi(at.x), roundi(at.y)])
	var wards: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == LivingGuardian.MANUAL:
			wards.append([roundi(cue.position.x), roundi(cue.position.y), cue.radius, cue.ends])
	result["familiars"] = companions
	result["guardians"] = wards
	return result


func _gesture(view: StarterEncounter.View) -> bool:
	for enemy: StarterEncounter.Fighter in view.others:
		if enemy.id != TARGET:
			continue
		var point := _screen.stage.get_global_transform_with_canvas() * Vector2(enemy.at.x, enemy.at.y)
		for pressed: bool in [true, false]:
			var input := InputEventMouseButton.new()
			input.position = point
			input.global_position = point
			input.pressed = pressed
			input.button_index = MOUSE_BUTTON_LEFT
			get_viewport().push_input(input, true)
		_gesture_sent = true
		return true
	return false


func _verdict() -> bool:
	var guardian: LivingGuardian = _encounter._seats[_guardian_owner].guardian
	var owner_body := _encounter._kernel.actor_vitals(_guardian_owner)
	var guardian_body := _encounter._kernel.actor_vitals(guardian.actor_id) if guardian != null else null
	var expected_hit := _guardian_owner if _area or guardian == null else guardian.actor_id
	var owner_hp: int = owner_body.hp.native_at_scale(0) if owner_body != null else -1
	var guardian_hp: int = guardian_body.hp.native_at_scale(0) if guardian_body != null else -1
	var passed: bool = (_manual_count == 1 and _captured_guardian
		and _hostile_hits.size() == 1 and _hostile_hits[0].target == expected_hit
		and not _guardian_hits.is_empty() and _guardian_hits.all(
			func(row: Dictionary) -> bool: return row.owner == _guardian_owner)
		and _familiar_hits.get(HOST, 0) > 0 and _familiar_hits.get(GUEST, 0) > 0
		and owner_hp == (84 if _area else 100) and guardian_hp == (70 if _area else 54))
	print("C04_GUARDIAN_PEER ", JSON.stringify({"passed": passed, "area": _area, "owner": _guardian_owner,
		"guardian": _guardian_hits, "familiar": _familiar_hits, "hostile": _hostile_hits, "manual": _manual_count,
		"owner_hp": owner_hp, "guardian_hp": guardian_hp}))
	return passed
