extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Earn Unbroken Motion with the unmodified starter Sword and ordinary ground movement.

const DISCOVERY := UnbrokenMotion.ID
const REAR := &"starter/second"
const REACH := 81.0

var _run: SoloStarterRun
var _fact := {}
var _closed_tick := -1


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE_ID
	_click(shell.get_node("%OpenProfile").get_global_rect().get_center())
	await get_tree().process_frame
	if shell._profile == null or _capture_dir.is_empty():
		_fail("open the normal starter profile")
		return
	var profile: ProfileStore = shell._profile
	var tries := 0
	for attempt: int in 6:
		tries = attempt + 1
		_click(shell.get_node("%StartSolo").get_global_rect().get_center())
		_run = shell._solo as SoloStarterRun
		if _run == null or _run.authority._seats[PLAYER].weapon.id != &"W01":
			_fail("start an ordinary Sword run")
			return
		if await _evade_and_strike():
			break
		_click(_run._end.get_global_rect().get_center())
		await get_tree().process_frame
		if shell._solo != null:
			_fail("settle an ordinary attempt")
			return
	if _fact.is_empty():
		_fail("two real evasions and two Sword activations")
		return
	var run_id := String(_run._setup.run_id)
	var frontier := profile.verified_frontier(run_id)
	if frontier.get("tick") != _closed_tick:
		_fail("persist the exact discovery boundary")
		return
	await _capture("unbroken-motion.png")
	_click(_run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var progression: ProfileProgression = shell._progression
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var discovered := progression.access_to(DISCOVERY) == ProfileProgression.Access.DISCOVERED
	var passed: bool = _captures_ok and clear and discovered and shell._solo == null
	print("WP21_ORDINARY_MOTION ", JSON.stringify({"passed": passed, "run": run_id, "tick": _closed_tick,
		"attempts": tries, "fact": _fact, "discovered": discovered, "clear": clear}))
	get_tree().quit(0 if passed else 1)


func _evade_and_strike() -> bool:
	var saved_tick := -1
	var last_tell := -1
	var evaded := 0
	for step: int in 255:
		var authority := _run.authority
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			return false
		var tick := authority.next_tick() - 1
		if tick > saved_tick:
			saved_tick = tick
			for outcome: Dictionary in authority.closed_result().outcomes:
				var discovery: Variant = outcome.get("discovery")
				if discovery is Dictionary and discovery.get("discovery") == DISCOVERY:
					_fact = discovery
					_closed_tick = tick
					return true
		var track: UnbrokenMotion = authority._seats[PLAYER].unbroken_motion
		if track != null:
			evaded = track._evasions.size()
		var rear := _foe_at(authority, REAR)
		if not rear.is_finite():
			break
		var at := Vector2(view.player.at.x, view.player.at.y)
		var held := _threat_at(view, at, last_tell)
		if held != null:
			last_tell = held.impact_tick
			var escape := _safe_ground_target(view, held, at, rear)
			if escape.is_finite():
				_move(_run, escape)
				await _capture("evasion-%d.png" % held.impact_tick)
		elif view.tick >= last_tell and step % 3 == 0:
			var spacing := rear + rear.direction_to(at) * REACH
			if evaded >= 2:
				_move(_run, rear)
			elif at.distance_squared_to(spacing) > 1.0:
				_move(_run, spacing)
		await get_tree().physics_frame
	print("WP21_MOTION_ATTEMPT ", JSON.stringify({"tick": saved_tick, "last_tell": last_tell, "evasions": evaded}))
	return false


func _safe_ground_target(view: StarterEncounter.View, tell: WorldEnemy.Threat, at: Vector2, foe: Vector2) -> Vector2:
	var geometry := _run.authority._geometry
	var threat := Vector2(tell.center.x, tell.center.y)
	var away := foe.direction_to(at)
	for angle: float in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0]:
		var target := at + away.rotated(angle) * 47.0
		if target.distance_to(threat) < tell.radius + view.player.radius + 3.0:
			continue
		var finish := RealmSweep.Point.new(target.x, target.y)
		var travel := geometry.certify_frozen_path(view.realm, view.player.at, finish, view.player.radius,
			WorldExploration.BLOCKER, PLAYER)
		var visible := geometry.certify_frozen_path(view.realm, tell.center, finish, 0.0,
			WorldExploration.BLOCKER, PLAYER)
		if (travel != null and visible != null and not travel.unresolved and not visible.unresolved
				and travel.contacts.is_empty() and visible.contacts.is_empty()):
			return target
	return Vector2.INF


static func _threat_at(view: StarterEncounter.View, at: Vector2, previous: int) -> WorldEnemy.Threat:
	for tell: WorldEnemy.Threat in view.threats:
		var center := Vector2(tell.center.x, tell.center.y)
		if tell.impact_tick > previous and tell.impact_tick > view.tick and at.distance_to(center) < tell.radius:
			return tell
	return null


func _read_back() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("cold run identifier")
		return
	var store := ProfileStore.new()
	if store.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold profile")
		return
	var catalog := REPLAY_ROSTER.compile()
	var progression := ProfileProgression.open(store, catalog)
	var before := store.checkpoint()
	var replay := SoloStarterRun.replay_discoveries(store, catalog, StringName(args[1]))
	var facts: Array = replay.get("discoveries", [])
	var motion := facts.filter(func(fact: Dictionary) -> bool: return fact.get("discovery") == DISCOVERY)
	var exact := store.checkpoint() == before
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var discovered := progression.access_to(DISCOVERY) == ProfileProgression.Access.DISCOVERED
	var passed := motion.size() == 1 and exact and clear and discovered and store.close()
	print("WP21_MOTION_COLD ", JSON.stringify({"passed": passed, "tick": replay.get("tick"),
		"facts": motion, "exact": exact, "clear": clear, "discovered": discovered}))
	get_tree().quit(0 if passed else 1)
