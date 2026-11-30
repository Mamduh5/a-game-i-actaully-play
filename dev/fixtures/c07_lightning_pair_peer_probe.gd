extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## Run the real Lightning children through the native recipient view path.

const ALPHA := &"alpha"
const BETA := &"beta"
const THIRD := &"third"
const FIRE := StarterCombatRules.FLASHFIRE
const RIME := StarterCombatRules.CONDUCTIVE_RIME
const LIGHTNING := &"R02.lightning"
const TARGETS: Array[StringName] = [ALPHA, BETA, THIRD]
const COMPANIONS := {"flashfire": &"R04", "rime": &"R05", "lightning": &"", "rime-cover": &"R05",
	"flashfire-team": &"R04", "rime-team": &"R05"}

var _arm: String
var _team := false
var _hits: Array[Array] = []
var _settled_hp: Array[Array] = []
var _beta_status: Array[Array] = []


func _configure_case() -> bool:
	_arm = OS.get_environment("AGIP_LIGHTNING_PAIR_ARM")
	_caster = StringName(OS.get_environment("AGIP_LIGHTNING_PAIR_CASTER"))
	_capture = OS.get_environment("AGIP_LIGHTNING_PAIR_CAPTURE")
	_capture_name = "lightning-pair"
	_team = _arm.ends_with("-team")
	_sample_ticks = [0, 1, 2, 10, 11, 12, 16]
	_capture_ticks = [2]
	return COMPANIONS.has(_arm) and _caster in [HOST, GUEST]


func _case_title() -> String:
	var label := {"flashfire": "Flashfire", "rime": "Conductive Rime", "lightning": "Lightning only",
		"rime-cover": "Conductive Rime with cover", "flashfire-team": "Teammate Burn",
		"rime-team": "Teammate Chill"}
	return "%s · %s caster" % [label[_arm], _caster]


func _runes_for(seat: StringName) -> Array[StringName]:
	var runes: Array[StringName] = [&"", &""]
	if seat == _caster:
		runes[0] = &"R02"
		runes[1] = COMPANIONS[_arm]
	elif _team:
		runes[0] = COMPANIONS[_arm]
	return runes


func _start_for(seat: StringName) -> RealmSweep.Point:
	if _team:
		return RealmSweep.Point.new(42 if seat == _caster else 219, 128)
	return super._start_for(seat)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.hp = Quantity.from_count(100)
	var alpha := RealmSweep.Point.new(118, 128) if _team else RealmSweep.Point.new(122, 106)
	var beta := RealmSweep.Point.new(162, 128) if _team else RealmSweep.Point.new(122, 150)
	var third := RealmSweep.Point.new(152, 188) if _team else RealmSweep.Point.new(173, 128)
	if (not _encounter.place_enemy(ALPHA, enemy, alpha) or not _encounter.place_enemy(BETA, enemy, beta)
			or not _encounter.place_enemy(THIRD, enemy, third)):
		return false
	if _arm == "rime-cover":
		var cover := RealmOutline.Edge.new()
		cover.first = RealmSweep.Point.new(155, 113)
		cover.last = RealmSweep.Point.new(155, 142)
		return _encounter._geometry.add_segment(&"arc-screen", 0, cover, WorldExploration.SEALED_BLOCKER, true)
	return true


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 46, 128) if _team else super._caster_motion()


func _collect_combat() -> bool:
	var tick := _encounter.next_tick() - 1
	for hit: Dictionary in _encounter.closed_result()["outcomes"]:
		if hit.get("damage", false):
			if hit.target not in TARGETS or hit.eliminated:
				return false
			_hits.append([hit.at, String(hit.owner), String(hit.family), String(hit.target)])
	if tick in [1, 2]:
		var hp: Array[int] = []
		for target: StringName in TARGETS:
			hp.append(_encounter._kernel.actor_vitals(target).hp.native_at_scale(0))
		_settled_hp.append([tick, hp])
		if _team:
			var teammate := GUEST if _caster == HOST else HOST
			_beta_status.append([tick, _owned_companion(teammate, tick), _owned_companion(_caster, tick)])
	return true


func _owned_companion(seat: StringName, tick: int) -> bool:
	var origin := CombatOrigin.new()
	origin.owner = seat
	var now := CombatInstant.at_tick(tick)
	if COMPANIONS[_arm] == &"R05":
		var beta := _encounter._kernel.actor_snapshot(BETA)
		return beta.chill != null and beta.chill.owned_at(origin, now)
	for burn: CombatBurn in _encounter._kernel._burns.get(BETA, {}).values():
		if burn.active_for(origin, now):
			return true
	return false


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var figures := {}
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id in TARGETS:
			figures[fighter.id] = [fighter.hp.native_at_scale(0), fighter.chilled]
	var actors: Array[Array] = []
	for target: StringName in TARGETS:
		if figures.has(target):
			actors.append([String(target), figures[target][0], figures[target][1]])
	var arcs: Array[Array] = []
	var bursts: Array[Array] = []
	for cue: StarterCombat.Cue in view.cues:
		if cue.id in [LIGHTNING, RIME]:
			arcs.append([String(cue.id), roundi(cue.position.x), roundi(cue.position.y),
				roundi(cue.position.x + cue.heading.x * cue.reach),
				roundi(cue.position.y + cue.heading.y * cue.reach), cue.impact, cue.ends])
		elif cue.id == FIRE:
			bursts.append([roundi(cue.position.x), roundi(cue.position.y), roundi(cue.reach), cue.impact, cue.ends])
	_observations.append([tick, actors, arcs, bursts])
	return true


func _host_verdict() -> bool:
	var last_tick := int(_sample_ticks.back())
	var movement := _encounter.movement_state(_caster, _baseline, last_tick + 1)
	return (_encounter.next_tick() == last_tick + 1 and _observations.size() == _sample_ticks.size()
		and movement.acknowledged == (2 if _caster == GUEST else 1)
		and (movement.position.x == 46.0 if _team else movement.position.y > 150.0))


func _print_receipt(passed: bool) -> void:
	print("C07_LIGHTNING_PAIR_PEER ", JSON.stringify({"passed": passed, "role": _role, "arm": _arm, "caster": _caster,
		"hits": _hits, "settled_hp": _settled_hp, "beta_status": _beta_status, "acks": _acks,
		"observations": _observations}))
