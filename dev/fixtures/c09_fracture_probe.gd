extends Node2D
## Compare ordinary Sword strikes on a stationary creature with armor.

const SEAT := &"player"
const TARGET := &"armored"
const RUN := &"c09-fracture"
const REALM := WorldTopology.OVERWORLD
const P08 := CombatFracture.ID
const SEED := 3207
const RANKS := {"plain": 0, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "covered": 2}

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _mode: String
var _rank: int
var _capture: String
var _captured: bool
var _hits: Array[int] = []
var _samples: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not RANKS.has(args[0]) or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_rank = RANKS[_mode]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(233, 22)
	_display.scale = Vector2(2.0, 2.0)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(355, 36)
	title.add_theme_font_size_override("font_size", 22)
	title.text = "Fracture  /  " + _mode.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P08
	var build := StarterEncounter.Build.new()
	build.preparation = RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if build.powers == null:
		return false
	for tick: int in range(20):
		if build.powers.rank(P08) == _rank:
			break
		var offer := build.powers.read_offer(build.powers.earn(tick))
		if offer.options.has(P08) and build.powers.select(offer.ordinal, P08) != RunRewardQueue.Selection.APPLIED:
			return false
	if build.powers.rank(P08) != _rank:
		return false
	build.start = RealmSweep.Point.new(70, 128)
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
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"duelists"
	enemy.family = &"fixture/armored"
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(16)
	enemy.radius = 10.0
	enemy.sight = 240.0
	enemy.attack_range = 48.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 18
	enemy.recovery_ticks = 300
	var defense := CombatantState.Defense.new()
	defense.rating = Quantity.from_count(100)
	if (_encounter == null or not _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(118, 128))
			or not _encounter._kernel.set_defense(TARGET, 1, CombatAction.Damage.PHYSICAL, defense)):
		return false
	if _mode == "covered":
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(94, 102)
		wall.last = RealmSweep.Point.new(94, 154)
		return floor.geometry().add_segment(&"cover", 0, wall, WorldExploration.SEALED_BLOCKER, true)
	return true


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "tick")
		return
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("damage") and outcome.get("family") == &"W01" and outcome.get("target") == TARGET:
			_hits.append(tick)
	var view := _read_view(tick)
	if view == null:
		_finish(false, "view")
		return
	_display.display(view)
	if tick in [1, 61, 121, 181] and not _sample(tick, view):
		_finish(false, "settled state")
		return
	var last_hit := 181 if _rank >= 3 else 61
	if tick == last_hit and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(tick), CONNECT_ONE_SHOT)
	if tick == last_hit + 3:
		var expected := [1, 61, 121, 181] if _rank >= 3 else [1, 61]
		var valid_hits := _hits.is_empty() if _mode == "covered" else _hits == expected
		_finish(valid_hits and (_capture.is_empty() or _captured), "complete")


func _sample(tick: int, view: StarterEncounter.View) -> bool:
	var target := _encounter._kernel.actor_snapshot(TARGET)
	var hp := target.hp.amount
	var stacks := target.fracture.stacks_at(SEAT, CombatInstant.at_tick(tick)) if target.fracture != null else 0
	var marker := view.cues.any(func(cue: StarterCombat.Cue) -> bool: return cue.id == P08)
	var expected_stacks := 0 if _rank == 0 or _mode == "covered" else mini(_hits.size(), 3)
	_samples.append([tick, hp.magnitude_text(), hp.scale, stacks, marker, view.others.size()])
	if stacks != expected_stacks or marker != (expected_stacks > 0):
		return false
	if _mode == "covered":
		return view.others.is_empty() and hp.compare(Quantity.from_count(400)) == 0
	if view.others.size() != 1 or view.others[0].id != TARGET or view.others[0].hp.compare(hp) != 0:
		return false
	if tick == 1 or _rank == 0:
		return hp.compare(Quantity.from_count(390 if tick == 1 else 380)) == 0
	var lower: int = 37974 if _rank == 1 else 37961
	if _rank >= 3:
		var bounds := [37961, 36871, 35715] if _rank == 3 else [37958, 36859, 35682]
		if _rank == 5:
			bounds = [37958, 36859, 35506]
		lower = bounds[_hits.size() - 2]
	return hp.compare(Quantity.from_count(lower, 2)) >= 0 and hp.compare(Quantity.from_count(lower + 1, 2)) < 0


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
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("fracture-%d.png" % tick)) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C09_FRACTURE ", JSON.stringify({"passed": passed, "stage": stage, "mode": _mode,
		"hits": _hits, "samples": _samples}))
	get_tree().quit(0 if passed else 1)
