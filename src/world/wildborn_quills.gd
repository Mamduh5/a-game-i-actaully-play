class_name WildbornQuills
extends RefCounted
## A paid sequence of separately committed, non-homing spines.

const THORNBACK := &"wildborn/thornback/0"
const QUILLSTORM := &"wildborn/quillstorm/0"
const PAIR: Array[StringName] = [THORNBACK, QUILLSTORM]
const SPINE := &"wildborn/quill_spine"
const THORNBACK_XP := 105
const QUILLSTORM_XP := 165
const MIN_RANGE := 68.0
const FLIGHT_RANGE := 144.0
const SPINE_RADIUS := 2.0
const STRIDE := 12.0
const STAGGER := 18
const SPREAD := 0.48

class Spine:
	var delivery: CombatDelivery
	var at: RealmSweep.Point
	var heading: RealmSweep.Point
	var launch: int
	var warning_end: RealmSweep.Point
	var remaining := FLIGHT_RANGE
	var released: bool

var _action: CombatAction
var _origin: RealmSweep.Point
var _windup: int
var _spines: Array[Spine] = []
var _last_release: int


static func rules(elite: bool) -> WorldEnemy.Rules:
	var result := WorldEnemy.Rules.new()
	result.rank = WorldEnemy.Rank.ELITE if elite else WorldEnemy.Rank.ORDINARY
	result.faction = &"wildborn"
	result.foes = [WorldEnemy.PARTY, &"runebound", &"hollow_legion"]
	result.family = &"wildborn/staggered_volley" if elite else &"wildborn/quill_volley"
	result.hp = Quantity.from_count(68 if elite else 45)
	result.damage = Quantity.from_count(11 if elite else 8)
	result.radius = 13.0 if elite else 11.0
	result.displacement_resistance = 0.38 if elite else 0.32
	result.effective_mass = 1.1 if elite else 0.95
	result.sight = 186.0 if elite else 170.0
	result.stride = 1.09 if elite else 1.0
	result.attack_range = 128.0 if elite else 118.0
	result.attack_radius = SPINE_RADIUS
	result.windup_ticks = 28 if elite else 25
	result.recovery_ticks = 73 if elite else 58
	result.quill_spreads = 2 if elite else 1
	return result


static func populate(encounter: StarterEncounter, core: RealmSweep.Point, common: int) -> bool:
	var direction := approach_from(core)
	if direction == Vector2i.ZERO:
		return false
	var flank := Vector2i(-direction.y, direction.x)
	var center := RealmSweep.Point.new(core.x + direction.x * WorldTopology.MODULE_SIZE,
		core.y + direction.y * WorldTopology.MODULE_SIZE)
	var thorn := RealmSweep.Point.new(center.x - direction.x * 66.0 - flank.x * 76.0,
		center.y - direction.y * 66.0 - flank.y * 76.0)
	var elite := RealmSweep.Point.new(center.x + direction.x * 83.0 + flank.x * 74.0,
		center.y + direction.y * 83.0 + flank.y * 74.0)
	return (encounter.place_enemy(THORNBACK, rules(false), thorn, common, THORNBACK_XP)
		and encounter.place_enemy(QUILLSTORM, rules(true), elite, common, QUILLSTORM_XP))


static func approach_from(core: RealmSweep.Point) -> Vector2i:
	var size := WorldTopology.MODULE_SIZE
	var cell := Vector2i(floori(core.x / size), floori(core.y / size))
	var index := WorldTopology.RING.find(cell)
	if index < 0:
		return Vector2i.ZERO
	return WorldTopology.RING[(index - 1 + WorldTopology.RING.size()) % WorldTopology.RING.size()] - cell


static func commit(kernel: CombatKernel, action: CombatAction, geometry: RealmGeometry, start: RealmSweep.Point,
		aim: RealmSweep.Point, windup: int, spreads: int) -> WildbornQuills:
	var volley := WildbornQuills.new()
	volley._action = action
	volley._origin = start
	volley._windup = windup
	var forward := atan2(aim.y - start.y, aim.x - start.x)
	for wave: int in spreads:
		var launch := action.origin.committed_at.tick + windup + wave * STAGGER
		for index: int in 3:
			var heading := forward + float(index - 1) * SPREAD + float(wave) * SPREAD * 0.5
			var spine := Spine.new()
			spine.launch = launch
			spine.heading = RealmSweep.Point.new(cos(heading), sin(heading))
			spine.at = start
			var root := action.copy()
			root.origin.source_slot = wave * 3 + index + 1
			spine.delivery = CombatDelivery.activate(kernel, root, geometry.realm_id, 0, true)
			if spine.delivery == null:
				volley._cancel()
				return null
			var preview := spine.delivery.plan_sweep(geometry, start, _end(spine, FLIGHT_RANGE), SPINE_RADIUS,
				WorldActivity.ACTORS, WorldExploration.BLOCKER, true)
			if preview == null:
				spine.delivery.finish()
				volley._cancel()
				return null
			spine.warning_end = preview.finish
			if preview.blocker != null:
				spine.remaining = sqrt((preview.finish.x - start.x) ** 2 + (preview.finish.y - start.y) ** 2)
			if spine.remaining == 0.0:
				if not spine.delivery.finish():
					volley._cancel()
					return null
				continue
			volley._spines.append(spine)
		volley._last_release = launch
	return volley


func _cancel() -> void:
	for spine: Spine in _spines:
		spine.delivery.finish()


func last_release() -> int:
	return _last_release


func active() -> bool:
	return not _spines.is_empty()


func warnings(tick: int, source: CombatKernel.ActorVitals) -> Array[WorldEnemy.Threat]:
	var tells: Array[WorldEnemy.Threat] = []
	if source == null or source.hp.sign_value <= 0 or source.life != _action.source_life:
		return tells
	for spine: Spine in _spines:
		var began := spine.launch - (_windup if spine.launch == _action.origin.committed_at.tick + _windup else STAGGER)
		if spine.released or tick < began:
			continue
		var tell := WorldEnemy.Threat.new()
		tell.origin = PlayerControlState.copy_point(_origin)
		tell.center = PlayerControlState.copy_point(spine.warning_end)
		tell.radius = SPINE_RADIUS
		tell.start_tick = began
		tell.impact_tick = spine.launch
		tells.append(tell)
	return tells


func visible_spines(tick: int) -> Array[StarterCombat.Cue]:
	var cues: Array[StarterCombat.Cue] = []
	for spine: Spine in _spines:
		if spine.released:
			var cue := StarterCombat.Cue.new()
			cue.id = SPINE
			cue.position = PlayerControlState.copy_point(spine.at)
			cue.heading = PlayerControlState.copy_point(spine.heading)
			cue.reach = 7.0
			cue.radius = SPINE_RADIUS
			cue.impact = tick
			cue.ends = tick
			cues.append(cue)
	return cues


func advance(kernel: CombatKernel, geometry: RealmGeometry, subjects: Dictionary[StringName, WorldEnemy.Subject],
		ruleset: WorldEnemy, tick: int, blockers: int, targets: int) -> bool:
	var source := kernel.actor_vitals(_action.source)
	var pose := geometry.circle_center(_action.source, 0)
	var can_launch := (source != null and source.hp.sign_value > 0 and source.realm == geometry.realm_id
		and source.life == _action.source_life and pose != null and pose.x == _origin.x and pose.y == _origin.y)
	var remaining: Array[Spine] = []
	for spine: Spine in _spines:
		if not spine.released:
			if not can_launch:
				if not spine.delivery.finish():
					return false
				continue
			if tick < spine.launch:
				remaining.append(spine)
				continue
			spine.released = true
		if not _fly(spine, geometry, subjects, ruleset, tick, blockers, targets):
			return false
		if spine.delivery != null:
			remaining.append(spine)
	_spines = remaining
	return true


func _fly(spine: Spine, geometry: RealmGeometry, subjects: Dictionary[StringName, WorldEnemy.Subject],
		enemy: WorldEnemy, tick: int, blockers: int, targets: int) -> bool:
	var span := minf(STRIDE, spine.remaining)
	var finish := spine.warning_end if span >= spine.remaining else _end(spine, span)
	var sweep := spine.delivery.plan_sweep(geometry, spine.at, finish, SPINE_RADIUS, targets, blockers)
	if sweep == null:
		return false
	var terminate := sweep.blocker != null
	for contact: RealmGeometry.Contact in sweep.contacts:
		var target: WorldEnemy.Subject = subjects.get(contact.entity)
		if target == null or target.realm != geometry.realm_id or target.hp.sign_value <= 0 or not enemy.hostile_to(target.faction):
			continue
		if spine.delivery.admit(tick, contact, target.life, true) != CombatDelivery.Result.ADMITTED:
			return false
		terminate = true
		break
	spine.at = finish
	spine.remaining -= span
	if terminate or spine.remaining <= 0.0:
		if not spine.delivery.finish():
			return false
		spine.delivery = null
	return true


func state() -> Array:
	var rows: Array[Array] = []
	for spine: Spine in _spines:
		rows.append([spine.launch, spine.released, spine.at.x, spine.at.y, spine.heading.x, spine.heading.y, spine.remaining])
	return [_action.source_life, _origin.x, _origin.y, _last_release, rows]


static func _end(spine: Spine, distance: float) -> RealmSweep.Point:
	return RealmSweep.Point.new(spine.at.x + spine.heading.x * distance, spine.at.y + spine.heading.y * distance)
