class_name LivingFormation
extends RefCounted
## H09's personal manual action. WorldExploration owns each physical collider and durability.

const HERO := &"H09"
const ID := &"H09.living_formation"
const RESONANCE := &"H09.structural_resonance"
const RADIUS := 8.0
const DURABILITY := 40
const REACH := 160.0
const COOLDOWN := 120
const LIFETIME := 180
const RESONANCE_THRESHOLD := 3
const RESONANCE_RADIUS := 48.0
const RESONANCE_DAMAGE := 30
const RESONANCE_SLOT := 13
const RESONANCE_MIN_APPROACH := 1.0
const OFFSETS := [Vector2(0, -32), Vector2(28, 16), Vector2(-28, 16)]

var _owner: StringName
var _floor: WorldExploration
var _powers: RunRewardQueue
var _pulse_cues: Dictionary[StringName, StarterCombat.Cue] = {}


func _init(owner: StringName, floor: WorldExploration, powers: RunRewardQueue = null) -> void:
	_owner = owner
	_floor = floor
	_powers = powers


func place(tick: int, point: RealmSweep.Point, occupied: Array[RealmSweep.Point], commit: Callable,
		owner_life: int = 1) -> bool:
	var rank := _powers.rank(StarterCombatRules.LINGERING_ESSENCE) if _powers != null else 0
	var duration := StarterCombatRules.lingering_duration(LIFETIME, rank)
	if (point == null or not is_finite(point.x) or not is_finite(point.y) or not commit.is_valid()
			or tick <= 0 or tick > RunAuthority.MAX_TICK - duration):
		return false
	var geometry := _floor.geometry()
	var from := geometry.circle_center(_owner, 0)
	if from == null or (from.x - point.x) ** 2 + (from.y - point.y) ** 2 > REACH ** 2:
		return false
	var sight := geometry.certify_frozen_path(geometry.realm_id, from, point, 0.0, WorldExploration.BLOCKER)
	if sight == null or not sight.contacts.is_empty() or not sight.unresolved.is_empty():
		return false
	var centers: Array[RealmSweep.Point] = []
	for i: int in OFFSETS.size():
		var offset: Vector2 = OFFSETS[i]
		centers.append(RealmSweep.Point.new(point.x + offset.x, point.y + offset.y))
	return _floor.settle_formation(_owner, tick, centers, occupied, commit, owner_life, duration)


static func supports_lifetime(duration: int) -> bool:
	return duration in [LIFETIME, StarterCombatRules.lingering_duration(LIFETIME, 1),
		StarterCombatRules.lingering_duration(LIFETIME, 2), StarterCombatRules.lingering_duration(LIFETIME, 4)]


static func ids(owner: StringName, placed: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for slot: int in OFFSETS.size():
		result.append(StringName("H09/%s/%d/%d" % [owner, placed, slot]))
	return result


func observe_pulse(member: StringName, center: RealmSweep.Point, tick: int) -> void:
	for id: StringName in _pulse_cues.keys():
		if _pulse_cues[id].ends < tick:
			_pulse_cues.erase(id)
	var cue := StarterCombat.Cue.new()
	cue.id = RESONANCE
	cue.position = PlayerControlState.copy_point(center)
	cue.reach = RESONANCE_RADIUS
	cue.impact = tick
	cue.ends = mini(tick + 9, RunAuthority.MAX_TICK)
	_pulse_cues[member] = cue


func visible_cues(from: RealmSweep.Point, reach: float, tick: int) -> Array[StarterCombat.Cue]:
	var result: Array[StarterCombat.Cue] = []
	var span := _floor.formation_span(_owner)
	if not span.is_empty():
		for id: StringName in ids(_owner, span[0]):
			var at := _floor.geometry().circle_center(id, 0)
			if not _visible(id, from, at, reach):
				continue
			var cue := StarterCombat.Cue.new()
			cue.id = ID
			cue.position = PlayerControlState.copy_point(at)
			cue.reach = RADIUS
			cue.impact = span[0]
			cue.ends = span[1]
			result.append(cue)
	for id: StringName in _pulse_cues:
		var cue := _pulse_cues[id]
		if tick <= cue.ends and _visible(id, from, cue.position, reach):
			result.append(cue)
	return result


func _visible(id: StringName, from: RealmSweep.Point, at: RealmSweep.Point, reach: float) -> bool:
	if at == null or (from.x - at.x) ** 2 + (from.y - at.y) ** 2 > reach ** 2:
		return false
	var geometry := _floor.geometry()
	var sight := geometry.certify_frozen_path(geometry.realm_id, from, at, 0.0, WorldExploration.BLOCKER, id)
	return sight != null and sight.unresolved.is_empty() and sight.contacts.is_empty()
