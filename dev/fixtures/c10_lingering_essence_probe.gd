extends Node2D
## One authentic weapon application followed by ordinary movement out of range.

const SEAT := &"player"
const TARGET := &"target"
const RUN := &"c10-lingering-essence"
const REALM := WorldTopology.OVERWORLD
const POWER := StarterCombatRules.LINGERING_ESSENCE
const SEED := 3207
const LAST_TICK := 272

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _rank: int
var _capture: String
var _captured := 0
var _strikes: Array[int] = []
var _burns: Array[int] = []
var _chill_samples: Array[Array] = []
var _resonances: Array[int] = []
var _resonance_cue: bool
var _target_hp: int


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["0", "1", "2", "3", "4", "5"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_rank = args[0].to_int()
	var caption := "Lingering Essence · rank %d" % _rank if _rank > 0 else "Sword with Flame and Frost"
	_start_display(args[1], caption)


func _start_display(folder: String, caption: String) -> void:
	_capture = "" if DisplayServer.get_name() == "headless" else folder
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(320, 112)
	_display.scale = Vector2(2, 2)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(320, 38)
	title.add_theme_font_size_override("font_size", 26)
	title.text = caption
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = POWER
	var build := StarterEncounter.Build.new()
	build.preparation = _prepare(catalog, slots)
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if build.powers == null or not _select_rank(build.powers):
		return false
	build.start = RealmSweep.Point.new(62, 128)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = RUN
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	_encounter = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
	return _encounter != null and _populate(floor)


func _prepare(catalog: DefinitionCatalog, slots: Array[StringName]) -> RunPreparation:
	return RunPreparation.select(catalog, &"H01", &"W01", [&"R04", &"R05"], slots,
		{&"R04": true, &"R05": true, POWER: true})


func _populate(_floor: WorldExploration) -> bool:
	return _place_target(RealmSweep.Point.new(120, 128))


func _place_target(at: RealmSweep.Point) -> bool:
	var target := WorldEnemy.Rules.new()
	target.faction = &"fixture"
	target.family = &"fixture/target"
	target.hp = Quantity.from_count(200)
	target.damage = Quantity.from_count(1)
	target.radius = 8.0
	target.sight = 10.0
	target.attack_range = 10.0
	target.attack_radius = 8.0
	target.windup_ticks = 1
	target.recovery_ticks = 1
	return _encounter.place_enemy(TARGET, target, at)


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


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick == 2:
		var move := PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 215)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1, move.action, move)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "movement")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("target") != TARGET or outcome.get("owner") != SEAT or not outcome.get("damage", false):
			continue
		match outcome.get("family"):
			&"W01": _strikes.append(outcome.at)
			CombatBurn.FAMILY: _burns.append(outcome.at)
			CombatBurn.FINAL_RESONANCE: _resonances.append(outcome.at)
	var view := _read_view(tick)
	if view == null or view.others.size() != 1 or view.others[0].id != TARGET:
		_finish(false, "recipient_view")
		return
	_display.display(view)
	var last_chilled: int = [121, 151, 181, 181, 211, 211][_rank]
	var chilled := view.others[0].chilled
	if tick in [1, 121, 122, 151, 152, 161, 181, 182, 241, LAST_TICK] or (_rank >= 3 and tick in [211, 212, 316]):
		_chill_samples.append([tick, chilled, view.others[0].hp.native_at_scale(0)])
	if chilled != (tick <= last_chilled):
		_finish(false, "chill_expiry")
		return
	if tick == 316:
		_resonance_cue = view.cues.any(func(cue: StarterCombat.Cue) -> bool:
			return cue.id == CombatBurn.FINAL_RESONANCE and cue.position.x == 120 and cue.position.y == 128)
		_target_hp = view.others[0].hp.native_at_scale(0)
	var captures := [211, 316] if _rank >= 3 else [161, 241]
	if not _capture.is_empty() and tick in captures:
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == (318 if _rank >= 3 else LAST_TICK):
		var expected := [61, 121, 181]
		if _rank >= 2:
			expected.append(241)
		if _rank >= 4:
			expected.append(301)
		var passed := (_strikes == [1] and _burns == expected and _encounter.movement_acknowledgement(SEAT) == 1
			and (_capture.is_empty() or _captured == 2))
		if _rank >= 3:
			passed = (passed and _resonances == ([316] if _rank == 5 else [])
				and _resonance_cue == (_rank == 5) and _target_hp == [149, 141, 127][_rank - 3])
		_finish(passed, "complete")


func _read_view(tick: int) -> StarterEncounter.View:
	var state := _encounter.movement_state(SEAT, 1, tick)
	if tick == 1 and not _replica.install_scope(REALM, state):
		return null
	var body := RecipientView.pack_encounter(_encounter.view_for(SEAT), state, REALM, _encounter.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var packet := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, body))
	if _replica.receive_frame(NativeSessionFrame.read(packet, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		return null
	return _replica.encounter_view(SEAT, tick)


func _save(tick: int) -> void:
	if get_viewport().get_texture().get_image().save_png(_capture.path_join("lingering-%d.png" % tick)) == OK:
		_captured += 1


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "stage": stage, "rank": _rank,
		"strikes": _strikes, "burns": _burns, "chill": _chill_samples}
	if _rank >= 3:
		receipt.merge({"resonances": _resonances, "resonance_cue": _resonance_cue, "target_hp": _target_hp})
	print("C10_LINGERING_ESSENCE ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
