extends Node2D
## Exercise P01 physical contact, personal orbit and bounded acceleration.

const SEAT := &"player"
const TARGET := &"armored"
const RUN := &"c08-orbit"
const REALM := WorldTopology.OVERWORLD
const P01 := SpinningBlade.ID
const SPATIAL := StarterCombatRules.SPATIAL_REACH
const SEED := 3207
const RANKS := {"empty": 1, "moving": 1, "one": 1, "two": 2, "twin": 3, "four": 4, "momentum": 5,
	"covered": 3, "plain": 0, "tempo": 3, "reach-one": 1, "reach-four": 3, "reach-five": 3,
	"counter-bow": 3, "counter-late-target": 3}
const SPATIAL_RANKS := {"reach-one": 1, "reach-four": 4, "reach-five": 5}

var _encounter: StarterEncounter
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _mode: String
var _rank: int
var _spatial_rank: int
var _capture: String
var _captured: bool
var _hits: Array[int] = []
var _samples: Array[Array] = []
var _floor: WorldExploration
var _weapon_hits := 0
var _last_phase := 0
var _max_step := 0
var _second_phase_ok := true
var _reached_base_again := false
var _tempo_angle := 0.0
var _tempo_samples: Array[Array] = []
var _spatial_cue: Array[float] = []
var _spatial_hp: int
var _bonus_hits: Array[int] = []
var _bonus_cues: Array[int] = []
var _bonus_captured: bool


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not RANKS.has(args[0]) or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_rank = RANKS[_mode]
	_spatial_rank = SPATIAL_RANKS.get(_mode, 0)
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	_floor = WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if _floor == null or not _assemble(_floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(233, 22)
	_display.scale = Vector2(2.0, 2.0)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], _floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	var title := Label.new()
	title.position = Vector2(355, 36)
	title.add_theme_font_size_override("font_size", 22)
	title.text = "Spinning Blade  /  " + _mode.capitalize()
	add_child(title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = P01
	var tempo_rank := 1 if _mode == "tempo" else 0
	if tempo_rank > 0:
		slots[1] = BattleTempo.ID
	if _spatial_rank > 0:
		slots[1] = SPATIAL
	var build := StarterEncounter.Build.new()
	var unlocked: Dictionary[StringName, bool] = {}
	if _spatial_rank > 0:
		unlocked[SPATIAL] = true
	var weapon := &"W02" if _mode == "counter-bow" else &"W01"
	build.preparation = RunPreparation.select(catalog, &"H01", weapon, [&"", &""], slots, unlocked)
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	if build.powers == null:
		return false
	for tick: int in range(20 if _spatial_rank == 0 else 64):
		if (build.powers.rank(P01) == _rank and build.powers.rank(BattleTempo.ID) == tempo_rank
				and build.powers.rank(SPATIAL) == _spatial_rank):
			break
		var offer := build.powers.read_offer(build.powers.earn(tick))
		var pick: StringName
		if build.powers.rank(P01) < _rank and offer.options.has(P01):
			pick = P01
		elif build.powers.rank(BattleTempo.ID) < tempo_rank and offer.options.has(BattleTempo.ID):
			pick = BattleTempo.ID
		elif build.powers.rank(SPATIAL) < _spatial_rank and offer.options.has(SPATIAL):
			pick = SPATIAL
		if not pick.is_empty() and build.powers.select(offer.ordinal, pick) != RunRewardQueue.Selection.APPLIED:
			return false
	if (build.powers.rank(P01) != _rank or build.powers.rank(BattleTempo.ID) != tempo_rank
			or build.powers.rank(SPATIAL) != _spatial_rank):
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
	if _encounter == null:
		return false
	if _mode not in ["empty", "moving"] and not _place_target():
		return false
	if _mode in ["covered", "counter-late-target"]:
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(94, 102)
		wall.last = RealmSweep.Point.new(94, 154)
		return floor.geometry().add_segment(&"cover", 0, wall, WorldExploration.SEALED_BLOCKER, _mode == "covered")
	return true


func _place_target() -> bool:
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"duelists"
	enemy.family = &"fixture/armored"
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(16)
	enemy.radius = 10.0
	enemy.sight = 2.0
	enemy.attack_range = 2.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 18
	enemy.recovery_ticks = 300
	var target_x := 112.0
	if _spatial_rank > 0:
		enemy.radius = 2.0
		target_x = 122.0 if _spatial_rank == 1 else 125.0
	return _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(target_x, 128))


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if _mode == "moving" and tick in [3, 13]:
		var command := PlayerCommand.new(PlayerCommand.MOVE_AXES, 0.0, 1.0 if tick == 3 else 0.0)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, 1 if tick == 3 else 2, command.action, command)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "movement")
			return
	if _mode in ["momentum", "tempo"] and tick == 155:
		var at := RealmSweep.Point.new(225, 195)
		var motion := _floor.geometry().displace_circle(TARGET, 0, at, WorldExploration.BLOCKER)
		if motion == null or motion.finish.x != at.x or motion.finish.y != at.y:
			_finish(false, "inactivity")
			return
	if _mode == "counter-late-target" and tick == 122:
		if not _floor.geometry().remove_mutable(&"cover", 0):
			_finish(false, "open screen")
			return
		_display.prepare([Vector2i.ZERO], _floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	if not _encounter.close_tick() or not _encounter.fault().is_empty():
		_finish(false, "closure")
		return
	for outcome: Dictionary in _encounter.closed_result().outcomes:
		if outcome.get("damage") and outcome.get("target") == TARGET:
			if outcome.family == P01:
				_hits.append(tick)
			elif outcome.family in [&"W01", &"W02"]:
				_weapon_hits += 1
			elif outcome.family == StarterCombat.BLADE_BONUS_SLASH:
				_bonus_hits.append(tick)
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient")
		return
	_display.display(view)
	var blades: Array[StarterCombat.Cue] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == P01:
			blades.append(cue)
		elif cue.id == StarterCombat.BLADE_BONUS_SLASH and cue.impact == tick:
			_bonus_cues.append(tick)
			if _bonus_cues.size() == 1 and not _capture.is_empty():
				RenderingServer.frame_post_draw.connect(_save_bonus, CONNECT_ONE_SHOT)
	var wanted := 0 if _rank == 0 else (2 if _rank >= 3 else 1)
	var screened := _mode == "covered" or (_mode == "counter-late-target" and tick < 122)
	if blades.size() > wanted or (not screened and blades.size() != wanted):
		_finish(false, "visible members")
		return
	var owner := view.player.at
	var expected_orbit := 46.2 if _spatial_rank == 1 else (54.6 if _spatial_rank >= 4 else 42.0)
	var expected_radius := 5.5 if _spatial_rank == 1 else (6.5 if _spatial_rank >= 4 else 5.0)
	for cue: StarterCombat.Cue in blades:
		var radial := Vector2(cue.position.x - owner.x, cue.position.y - owner.y)
		if absf(radial.length() - expected_orbit) > 0.001 or not is_equal_approx(cue.reach, expected_radius):
			_finish(false, "owner orbit")
			return
		if _spatial_rank > 0 and _spatial_cue.is_empty():
			_spatial_cue = [snappedf(radial.length(), 0.001), cue.reach]
	if not screened and not blades.is_empty():
		var offset := Vector2(blades[0].position.x - owner.x, blades[0].position.y - owner.y)
		var phase := posmod(roundi(offset.angle() * SpinningBlade.TURN / TAU), SpinningBlade.TURN)
		if _mode == "counter-late-target" and tick == 122:
			_last_phase = phase - SpinningBlade.STEP
		var step := posmod(phase - _last_phase, SpinningBlade.TURN)
		if step < SpinningBlade.STEP or step > SpinningBlade.STEP + SpinningBlade.MOMENTUM_CAP:
			_finish(false, "speed")
			return
		_max_step = maxi(_max_step, step)
		_last_phase = phase
		if tick > 300 and step == SpinningBlade.STEP:
			_reached_base_again = true
		if blades.size() == 2:
			var opposite := Vector2(blades[1].position.x - owner.x, blades[1].position.y - owner.y)
			_second_phase_ok = _second_phase_ok and (opposite + offset).length() < 0.001
		if _mode == "tempo" and not _sample_tempo(tick, offset):
			_finish(false, "tempo phase")
			return
	if tick in [1, 8, 13, 30, 60, 61, 90, 154, 240, 349]:
		_samples.append([tick, owner.x, owner.y, blades.size(), _last_phase, _max_step])
	if tick == (2 if _spatial_rank > 0 else 8) and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == 10 and _spatial_rank > 0:
		_spatial_hp = _encounter._kernel.actor_vitals(TARGET).hp.native_at_scale(0)
		var damage := 15 if _spatial_rank == 5 else (12 if _spatial_rank == 4 else 10)
		_finish(_hits == [1] and _weapon_hits == 1 and _max_step == SpinningBlade.STEP and _second_phase_ok
			and _spatial_hp == 380 - damage and (_capture.is_empty() or _captured), "complete")
		return
	if tick == (350 if _mode in ["momentum", "tempo"] else (140 if _mode == "counter-late-target" else 95)):
		var pays := _mode not in ["empty", "moving", "plain", "covered"]
		var ok := (_hits.size() >= 2 if pays else _hits.is_empty()) and _second_phase_ok
		if _mode == "counter-late-target":
			ok = _weapon_hits == 1 and _hits.size() <= 1 and _second_phase_ok
		if _mode not in ["empty", "moving"]:
			var hp: Variant = _encounter._kernel.actor_snapshot(TARGET).hp.amount.native_at_scale(0)
			var power_damage := 10 + (2 if _rank >= 2 else 0) + (2 if _rank >= 4 else 0)
			var weapon_damage := 24 if _mode == "counter-bow" else 20
			ok = ok and hp == 400 - _hits.size() * power_damage - _weapon_hits * weapon_damage - _bonus_hits.size() * 10
		if _mode in ["one", "two", "twin", "four"]:
			ok = ok and _bonus_hits == [61] and _bonus_cues == [61]
		elif _mode not in ["momentum", "tempo"]:
			ok = ok and _bonus_hits.is_empty() and _bonus_cues.is_empty()
		if _mode == "moving":
			ok = ok and owner.y > 128.0
		if _mode == "momentum":
			ok = ok and _max_step == 8 and _reached_base_again
		elif _mode == "tempo":
			ok = ok and _max_step > SpinningBlade.STEP and _reached_base_again and _tempo_samples[-1][1] == 0
		elif _rank > 0 and _mode != "covered":
			ok = ok and _max_step == SpinningBlade.STEP
		for i: int in range(1, _hits.size()):
			ok = ok and _hits[i] - _hits[i-1] >= SpinningBlade.CONTACT_INTERVAL
		_finish(ok and (_capture.is_empty() or (_captured and (_bonus_cues.is_empty() or _bonus_captured))), "complete")


func _sample_tempo(tick: int, offset: Vector2) -> bool:
	var tempo: int = _encounter._seats[SEAT].tempo_bonus
	_tempo_angle += TAU / 60.0 * (1.0 + float(tempo) / RunPreparation.BASIS_POINTS)
	var expected := Vector2.from_angle(_tempo_angle) * SpinningBlade.REACH
	if tick in [1, 2, 8, 61, 154, 244, 349]:
		var degrees := fposmod(snappedf(rad_to_deg(offset.angle()), 0.001), 360.0)
		_tempo_samples.append([tick, tempo, degrees])
	return offset.distance_to(expected) < 0.001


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


func _save() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("orbit.png")) == OK


func _save_bonus() -> void:
	_bonus_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("bonus-slash.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var result := {"passed": passed, "stage": stage, "arm": _mode,
		"hits": _hits, "weapon_hits": _weapon_hits, "max_step": _max_step, "samples": _samples,
		"bonus_hits": _bonus_hits, "bonus_cues": _bonus_cues}
	if _mode == "tempo":
		result["tempo_samples"] = _tempo_samples
	if _spatial_rank > 0:
		result.merge({"spatial_rank": _spatial_rank, "geometry": _spatial_cue, "hp": _spatial_hp})
	print("C08_ORBIT ", JSON.stringify(result))
	get_tree().quit(0 if passed else 1)
