extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Earn Unified Offensive with starter controls and a normal Wildborn elite.

const Pilot := preload("res://dev/fixtures/c27_wildborn_pounce_probe.gd")
const ELITES := [WildbornBites.RAZOR, WildbornPounces.DREADSTALKER, WildbornQuills.QUILLSTORM]
const DISCOVERY := CombatConvergence.ID

var _run: SoloStarterRun
var _seen_hits := {}
var _found := {}
var _last_tick: int


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE_ID
	_click(shell.get_node("%OpenProfile").get_global_rect().get_center())
	await get_tree().process_frame
	if shell._profile == null or _capture_dir.is_empty():
		_fail("open fresh profile")
		return
	var attempts := 0
	for index: int in 20:
		attempts = index + 1
		_click(shell.get_node("%StartSolo").get_global_rect().get_center())
		_run = shell._solo as SoloStarterRun
		if _run == null:
			_fail("open ordinary run")
			return
		if _run.authority._seats[PLAYER].unified_offensive == null:
			_fail("fresh solo opening has no Unified Offensive tracker")
			return
		_seen_hits.clear()
		_last_tick = 0
		if await _play_pack():
			break
		print("WP21_P18_ATTEMPT ", JSON.stringify({"attempt": attempts, "tick": _last_tick,
			"contacts": _seen_hits, "at": str(Pilot._player_at(_run))}))
		_click(_run._end.get_global_rect().get_center())
		await get_tree().process_frame
		if shell._solo != null:
			_fail("settle unsuccessful attempt")
			return
	if _found.is_empty():
		_fail("no three eligible sources on an elite")
		return
	var run_id := String(_run._setup.run_id)
	var profile: ProfileStore = shell._profile
	var saved := profile.verified_frontier(run_id)
	if saved.get("tick") != _last_tick:
		_fail("discover before publication")
		return
	await _capture("unified-offensive.png")
	_click(_run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var progression: ProfileProgression = shell._progression
	var discovered: bool = progression.access_to(DISCOVERY) == ProfileProgression.Access.DISCOVERED
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var file := FileAccess.open(_capture_dir.path_join("unified-run.txt"), FileAccess.WRITE)
	if file == null or not file.store_line(run_id):
		_fail("record run ID")
		return
	var passed: bool = discovered and clear and shell._solo == null and _captures_ok
	print("WP21_UNIFIED_OFFENSIVE ", JSON.stringify({"passed": passed, "attempts": attempts, "run": run_id,
		"tick": _last_tick, "fact": _found, "discovered": discovered, "clear": clear}))
	get_tree().quit(0 if passed else 1)


func _play_pack() -> bool:
	if not await _until(_run, func() -> bool: return _run._reward_button.visible, 120):
		return false
	var offer := _run.authority.reward_offer(PLAYER, 1)
	if offer == null:
		return false
	var choice: StringName
	for power: StringName in [FAMILIAR, LANCE, SpinningBlade.ID]:
		if offer.options.has(power):
			choice = power
			break
	if choice.is_empty():
		return false
	_click(_run._reward_button.get_global_rect().get_center())
	await get_tree().process_frame
	var names: Dictionary[StringName, String] = REPLAY_ROSTER.display_names
	var card := _button(_run._reward_panel, "%s · Rank 1" % names[choice])
	if card == null:
		return false
	_click(card.get_global_rect().get_center())
	if not await _until(_run, func() -> bool:
		return _run.authority._seats[PLAYER].powers.rank(choice) == 1, 14):
		return false
	var rear := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[1])
	if rear.is_finite():
		_move(_run, rear)
	if not await _until(_run, _run.opening_encounter_cleared, 270):
		return false
	var anchor := _run._floor.module_center(WorldTopology.ANCHORS[0])
	var center := Vector2(anchor.x, anchor.y)
	var axis := Vector2(_run._wildborn_direction)
	for distance: float in [0.0, 105.0, 151.0, 182.0]:
		if not await _walk_near(center + axis * distance, 170):
			return false
	for step: int in 760:
		var view := _run.authority.view_for(PLAYER)
		if view == null or view.defeated or not _run.authority.fault().is_empty():
			return false
		_observe(choice)
		if not _found.is_empty():
			return true
		var actor := Vector2(view.player.at.x, view.player.at.y)
		var elite := _target_elite(view, actor)
		var goal := center + axis * 267.0
		if elite != null:
			goal = Vector2(elite.at.x, elite.at.y)
			var evidence: Dictionary = _seen_hits.get(elite.id, {})
			if (view.manual_ready and actor.distance_to(goal) < 85.0
					and view.tick - mini(int(evidence.get(choice, -200)), int(evidence.get(&"W01", -200))) <= 37):
				_click(_run._stage.to_global(goal))
		if step % 5 == 0:
			var horizon := Pilot._threat_horizon(view, actor)
			_move(_run, Pilot._escape(_run, view, actor, goal) if horizon > view.tick else goal)
		await get_tree().physics_frame
	return false


func _walk_near(at: Vector2, ticks: int) -> bool:
	_move(_run, at)
	return await _until(_run, func() -> bool: return Pilot._player_at(_run).distance_to(at) < 7.0, ticks)


func _target_elite(view: StarterEncounter.View, actor: Vector2) -> StarterEncounter.Fighter:
	var nearest: StarterEncounter.Fighter
	var distance := INF
	for foe: StarterEncounter.Fighter in view.others:
		if foe.id not in ELITES:
			continue
		var space := actor.distance_squared_to(Vector2(foe.at.x, foe.at.y))
		if space < distance:
			distance = space
			nearest = foe
	return nearest


func _observe(power: StringName) -> void:
	var tick := _run.authority.next_tick() - 1
	if tick <= _last_tick:
		return
	_last_tick = tick
	for outcome: Dictionary in _run.authority.closed_result().outcomes:
		var target: StringName = outcome.get("target", &"")
		if target in ELITES and outcome.get("damage") and outcome.get("owner") == PLAYER:
			var family: StringName = outcome["family"]
			if family == power or family == &"W01":
				var evidence: Dictionary = _seen_hits.get_or_add(target, {})
				evidence[family] = tick
		var fact: Variant = outcome.get("discovery")
		if fact is Dictionary and fact.get("discovery") == DISCOVERY:
			_found = fact


func _read_back() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("cold run ID")
		return
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold profile")
		return
	var catalog := REPLAY_ROSTER.compile()
	var progression := ProfileProgression.open(profile, catalog)
	var balance_before := profile.checkpoint()
	var replay := SoloStarterRun.replay_discoveries(profile, catalog, StringName(args[1]))
	var facts: Array = replay.get("discoveries", [])
	var unified := facts.filter(func(fact: Dictionary) -> bool: return fact.get("discovery") == DISCOVERY)
	var exact := profile.checkpoint() == balance_before
	var discovered := progression.access_to(DISCOVERY) == ProfileProgression.Access.DISCOVERED
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := profile.close() and exact and discovered and clear and unified.size() == 1
	print("WP21_UNIFIED_COLD ", JSON.stringify({"passed": passed, "tick": replay.get("tick"),
		"facts": unified, "exact": exact, "discovered": discovered, "clear": clear}))
	get_tree().quit(0 if passed else 1)
