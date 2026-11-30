extends Node2D
## Controlled two-source encounter with a fixed target and a closed-line control.

const SEAT := &"player"
const TARGET := &"sentinel"
const REALM := WorldTopology.OVERWORLD
const SEED := 3207
const RANKS := {"plain": 0, "one": 1, "two": 2, "three": 3, "four": 4, "covered": 2,
	"lance-plain": 0, "lance-two": 2, "prepared": 0, "prepared-two": 2, "essence": 0, "essence-tempo": 2,
	"five": 5, "lance-five": 5, "retention-base": 3, "retention-one": 3, "retention-two": 3}
const PEAK_LEAVE := 138
const PEAK_RETURN := 240
const LINGERING := StarterCombatRules.LINGERING_ESSENCE
const RETENTION_RANK := {"retention-base": 0, "retention-one": 1, "retention-two": 2}
const OPPONENT_LEAVES := 68

var _authority: StarterEncounter
var _floor: WorldExploration
var _replica := GuestReplica.new()
var _display := StarterEncounterView.new()
var _title := Label.new()
var _family := SketchFamiliar.FAMILY
var _arm: String
var _capture: String
var _saved := false
var _essence_hp: Array[int] = []
var _previous_dart := false
var _launches: Array[int] = []
var _contacts: Array[int] = []
var _swings: Array[int] = []
var _travel: Array[float] = []
var _peak: bool
var _last_hp := 40000
var _damage: Array[Array] = []
var _lingering_rank: int
var _retention_ends: int
var _retention: Array[Array] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not RANKS.has(args[0]) or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_arm = args[0]
	_peak = RANKS[_arm] == 5
	_lingering_rank = RETENTION_RANK.get(_arm, 0)
	if _arm.begins_with("lance-"):
		_family = SpectralLance.FAMILY
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_floor = floor
	_display.position = Vector2(265, 42)
	_display.scale = Vector2(2.5, 2.5)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))
	_title.position = Vector2(320, 45)
	_title.add_theme_font_size_override("font_size", 24)
	add_child(_title)


func _assemble(floor: WorldExploration) -> bool:
	var roster: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := roster.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	slots[0] = _family
	slots[1] = BattleTempo.ID
	if _lingering_rank > 0:
		slots[2] = LINGERING
	var build := StarterEncounter.Build.new()
	var upgrades: Dictionary[StringName, int] = {}
	if _arm.begins_with("prepared"):
		upgrades[&"automatic_attack_frequency"] = 2500
	var hero := SharedEssence.HERO if _arm.begins_with("essence") else &"H01"
	var access: Dictionary[StringName, bool] = {hero: true}
	if _lingering_rank > 0:
		access[LINGERING] = true
	build.preparation = RunPreparation.select(catalog, hero, &"W01", [&"", &""], slots, access, upgrades)
	build.powers = RunRewardQueue.begin(build.preparation, RunRandom.new(SEED), SEAT)
	for tick: int in range(40):
		if (build.powers.rank(_family) == 1 and build.powers.rank(BattleTempo.ID) == RANKS[_arm]
				and build.powers.rank(LINGERING) == _lingering_rank):
			break
		var offer := build.powers.read_offer(build.powers.earn(tick))
		if offer == null:
			return false
		var pick: StringName
		if build.powers.rank(_family) == 0 and offer.options.has(_family):
			pick = _family
		elif build.powers.rank(BattleTempo.ID) < RANKS[_arm] and offer.options.has(BattleTempo.ID):
			pick = BattleTempo.ID
		elif build.powers.rank(LINGERING) < _lingering_rank and offer.options.has(LINGERING):
			pick = LINGERING
		if not pick.is_empty() and build.powers.select(offer.ordinal, pick) != RunRewardQueue.Selection.APPLIED:
			return false
	if (build.powers.rank(_family) != 1 or build.powers.rank(BattleTempo.ID) != RANKS[_arm]
			or build.powers.rank(LINGERING) != _lingering_rank):
		return false
	build.start = RealmSweep.Point.new(70, 128)
	build.maximum_hp = Quantity.from_count(100)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.SOLO
	setup.run_id = &"c08-tempo"
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = SEED
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	_authority = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
	var enemy := WorldEnemy.Rules.new()
	enemy.faction = &"fixture"
	enemy.family = &"fixture/tempo"
	enemy.hp = Quantity.from_count(400)
	enemy.damage = Quantity.from_count(1)
	enemy.radius = 8.0
	enemy.sight = 180.0
	enemy.attack_range = 20.0
	enemy.attack_radius = 8.0
	enemy.windup_ticks = 20
	enemy.recovery_ticks = 80
	if _authority == null or not _authority.place_enemy(TARGET, enemy, RealmSweep.Point.new(133, 128)):
		return false
	if _arm == "covered":
		var wall := RealmOutline.Edge.new()
		wall.first = RealmSweep.Point.new(110, 80)
		wall.last = RealmSweep.Point.new(110, 168)
		return floor.geometry().add_segment(&"wall", 0, wall, WorldExploration.SEALED_BLOCKER, true)
	return true


func _physics_process(_delta: float) -> void:
	var tick := _authority.next_tick()
	if _peak and tick in [PEAK_LEAVE, PEAK_RETURN]:
		if not _floor.geometry().commit_circle_pose(TARGET, 0,
				RealmSweep.Point.new(380 if tick == PEAK_LEAVE else 133, 128)):
			_finish(false, "target pose")
			return
	if RETENTION_RANK.has(_arm) and tick == OPPONENT_LEAVES:
		if (_contacts.size() != 2 or _swings.size() != 2 or not _floor.geometry().commit_circle_pose(
				TARGET, 0, RealmSweep.Point.new(400, 128))):
			_finish(false, "retention setup")
			return
		_retention_ends = maxi(_contacts[-1], _swings[-1]) + [90, 112, 135][_lingering_rank]
	if not _authority.close_tick() or not _authority.fault().is_empty():
		_finish(false, "tick")
		return
	var family: StringName
	for outcome: Dictionary in _authority.closed_result()["outcomes"]:
		if outcome.get("damage"):
			if outcome.family == &"W01":
				_swings.append(tick)
			elif outcome.family == _family:
				_contacts.append(tick)
			if _peak and outcome.target == TARGET:
				if not family.is_empty():
					_finish(false, "overlapping damage")
					return
				family = outcome.family
	var view := _read_view(tick)
	if view == null:
		_finish(false, "recipient")
		return
	_display.display(view)
	if _peak and not family.is_empty():
		if view.others.size() != 1:
			_finish(false, "damage target")
			return
		var hp: int = view.others[0].hp.native_at_scale(2)
		_damage.append([tick, family, _last_hp - hp])
		_last_hp = hp
	if _arm.begins_with("essence") and tick in [6, 60, 100, 180]:
		if view.others.size() != 1:
			_finish(false, "target")
			return
		_essence_hp.append(view.others[0].hp.native_at_scale(2))
	var projectiles := view.lances if _family == SpectralLance.FAMILY else view.darts
	var dart := not projectiles.is_empty()
	if dart and not _previous_dart:
		_launches.append(tick)
	if dart and _launches.size() == 1:
		_travel.append(projectiles[0].x)
	_previous_dart = dart
	_title.text = "Battle Tempo  /  Rank %d   Sword %d   %s %d" % [RANKS[_arm], _swings.size(),
		"Lance" if _family == SpectralLance.FAMILY else "Dart", _contacts.size()]
	if RETENTION_RANK.has(_arm):
		if _retention_ends > 0:
			_sample_retention(tick)
		return
	if (dart and _launches.size() == 2 and tick == _launches[1] + 1) or (_arm == "covered" and tick == 55):
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if _peak and not _capture.is_empty() and dart and _launches.size() == 3 and tick == _launches[2] + 1:
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if (not _peak and tick == 180) or (_peak and tick == PEAK_RETURN + 9):
		_finish(_matches() and (_capture.is_empty() or _saved), "complete")


func _sample_retention(tick: int) -> void:
	var rate: int = _authority._seats[SEAT].tempo_bonus
	_title.text = "Lingering Essence %d  /  Tempo +%.1f%%" % [_lingering_rank, float(rate) / 100.0]
	if tick in [_retention_ends, _retention_ends + 1, _retention_ends + 30, _retention_ends + 31]:
		_retention.append([tick - _retention_ends, rate])
	if tick == _retention_ends and not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	if tick == _retention_ends + 32:
		var expected := [[0, 3000], [1, 2250], [30, 2250], [31, 1500]]
		var matched := _retention == expected and _swings == [1, 54] and _contacts.size() == 2 and _launches == [1, 54]
		_finish(matched and (_capture.is_empty() or _saved), "complete")


func _matches() -> bool:
	if _arm == "covered":
		return _swings.is_empty() and _contacts.is_empty() and _launches.is_empty()
	if _swings.size() < 3 or _contacts.size() < 3 or _travel.size() < 2:
		return false
	var speed := SpectralLance.STEP if _family == SpectralLance.FAMILY else SketchFamiliar.DART_STEP
	for i: int in range(1, _travel.size()):
		if not is_equal_approx(_travel[i] - _travel[i - 1], speed):
			return false
	for i: int in _contacts.size():
		if i >= _launches.size() or _contacts[i] <= _launches[i] or _contacts[i] - _launches[i] > 7:
			return false
	if _peak:
		return _matches_peak()
	if _arm == "essence":
		return (_swings == [1, 61, 121] and _launches == [1, 59, 114, 167]
			and _contacts == [6, 65, 120, 173] and _essence_hp == [37200, 37200, 34360, 30560])
	if _arm == "essence-tempo":
		return (_swings == [1, 54, 101, 148] and _launches == [1, 52, 96, 138, 179]
			and _contacts == [6, 58, 102, 144] and _essence_hp == [37200, 34360, 34360, 28560])
	if _family == SpectralLance.FAMILY:
		if _arm == "lance-plain":
			return _swings == [1, 61, 121] and _launches == [1, 73, 145]
		return _swings == [1, 54, 101, 148] and _launches == [1, 64, 120, 176]
	var expected: Array = {"plain": [1, 61, 121], "one": [1, 56, 107, 157], "two": [1, 54, 101, 148],
		"three": [1, 54, 101, 148], "four": [1, 52, 96, 139],
		"prepared": [1, 49, 97, 145], "prepared-two": [1, 45, 84, 123, 162]}[_arm]
	return _swings == expected and _launches == expected and _contacts.size() == expected.size()


func _matches_peak() -> bool:
	if _damage.size() < 8 or _swings[-1] != PEAK_RETURN or _contacts[-1] <= PEAK_RETURN:
		return false
	var capped_after: int = _damage[3][0]
	var boosted: Dictionary[StringName, bool] = {}
	var recovered: Dictionary[StringName, bool] = {}
	var secondary := 0
	for sample: Array in _damage:
		var tick: int = sample[0]
		var family: StringName = sample[1]
		var commit := tick
		var damage := 2000
		if family == _family:
			commit = _launches[secondary]
			secondary += 1
			damage = 1200 if family == SpectralLance.FAMILY else 800
		if commit > capped_after and commit < PEAK_LEAVE:
			boosted[family] = true
			@warning_ignore("integer_division")
			damage = damage * 6 / 5
		elif commit >= PEAK_RETURN:
			recovered[family] = true
		if sample[2] != damage:
			return false
	return boosted.has(&"W01") and boosted.has(_family) and recovered.has(&"W01") and recovered.has(_family)


func _read_view(tick: int) -> StarterEncounter.View:
	var state := _authority.movement_state(SEAT, 1, tick)
	if tick == 1 and not _replica.install_scope(REALM, state):
		return null
	var body := RecipientView.pack_encounter(_authority.view_for(SEAT), state, REALM, _authority.party_statuses(), null)
	var kind := ReplicationMessage.Kind.VIEW_STATE
	var lane := ReplicationMessage.transport_kind(kind)
	var packet := NativeSessionFrame.pack(lane, 1, tick, ReplicationMessage.pack(kind, body))
	if _replica.receive_frame(NativeSessionFrame.read(packet, NativeSessionFrame.channel(lane))) != GuestReplica.Acceptance.APPLIED:
		return null
	return _replica.encounter_view(SEAT, tick)


func _save() -> void:
	_saved = get_viewport().get_texture().get_image().save_png(_capture.path_join("tempo.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var receipt := {"passed": passed, "stage": stage, "arm": _arm,
		"swings": _swings, "launches": _launches, "contacts": _contacts, "travel": _travel}
	if _arm.begins_with("essence"):
		receipt["target_hp_centi"] = _essence_hp
	if _peak:
		receipt["damage"] = _damage
	if RETENTION_RANK.has(_arm):
		receipt["retention_ends"] = _retention_ends
		receipt["rates"] = _retention
	print("C08_TEMPO ", JSON.stringify(receipt))
	get_tree().quit(0 if passed else 1)
