extends "res://dev/fixtures/wp21_starter_rewards_probe.gd"
## Ordinary Familiar kills, personal discovery, and cold paid Summoner preparation.

const SUMMONER := CompanionMastery.DISCOVERY
const COMMON := ProfileShop.COMMON
const PRICE := 40
const MAX_ATTEMPTS := 20
const Pilot := preload("res://dev/fixtures/c27_wildborn_pounce_probe.gd")

var _run: SoloStarterRun
var _sampled := 0
var _finishers: Array[StringName] = []
var _discovery: Dictionary
var _discovery_tick: int


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE_ID
	_press(shell.get_node("%OpenProfile"))
	await get_tree().process_frame
	if shell._profile == null:
		_fail("open profile")
		return
	if "purchase" in OS.get_cmdline_user_args():
		await _purchase(shell)
	elif "equip" in OS.get_cmdline_user_args():
		await _equip(shell)
	else:
		await _discover(shell)


func _discover(shell: Node) -> void:
	var profile: ProfileStore = shell._profile
	var progression: ProfileProgression = shell._progression
	if (_balance(profile) != 0 or progression.access_to(SUMMONER) != ProfileProgression.Access.LOCKED
			or _option(shell.get_node("%HeroChoice"), SUMMONER) >= 0):
		_fail("fresh profile and locked hero")
		return
	get_tree().physics_frame.connect(_observe)
	var unlearned := "unlearned" in OS.get_cmdline_user_args()
	for attempt: int in range(1, MAX_ATTEMPTS + 1):
		_run = _start(shell)
		_sampled = 0
		_finishers.clear()
		_discovery.clear()
		_discovery_tick = 0
		if _run == null or not await _until(_run, func() -> bool: return _run._reward_button.visible, 140):
			_fail("earn opening reward")
			return
		var offer := _run.authority.reward_offer(PLAYER, 1)
		if offer == null:
			_fail("read frozen ordinary offer")
			return
		var eligible: bool = offer.options.get(FAMILIAR) == 1
		if unlearned:
			if not await _clear_without_familiar():
				_fail("ordinary weapon control")
				return
		elif eligible:
			if not await _choose_familiar():
				_fail("select the earned Familiar card")
				return
			await _hunt()
		var run_id := _run._setup.run_id
		var rank := _run.authority._seats[PLAYER].powers.rank(FAMILIAR)
		var earned_at := offer.earned_at
		var frontier := profile.verified_frontier(String(run_id))
		var finishers := _finishers.duplicate()
		var passed: bool = (rank == 0 and _discovery.is_empty() and finishers.is_empty()) if unlearned else (
			rank == 1 and _discovery.get("finishers", []).size() == 3 and frontier.get("tick") == _discovery_tick)
		if passed and not unlearned:
			await _capture("companion-mastery.png")
		if not await _return(shell):
			_fail("settle ordinary run")
			return
		if passed:
			var expected := ProfileProgression.Access.LOCKED if unlearned else ProfileProgression.Access.DISCOVERED
			if progression.access_to(SUMMONER) != expected or _option(shell.get_node("%HeroChoice"), SUMMONER) >= 0:
				_fail("discovery and ownership must remain separate")
				return
			_finish("WP21_SUMMONER_DISCOVERY ", {"unlearned": unlearned, "attempts": attempt,
				"run": run_id, "rank": rank, "earned_at": earned_at, "balance": _balance(profile),
				"fact": _discovery, "finishers": finishers, "tick": _discovery_tick}, profile)
			return
		print("WP21_SUMMONER_ATTEMPT ", JSON.stringify({"attempt": attempt, "eligible": eligible,
			"finishers": finishers, "earned_at": earned_at, "balance": _balance(profile)}))
		if unlearned:
			break
	_fail("three ordinary Familiar finishers")


func _choose_familiar() -> bool:
	_press(_run._reward_button)
	await get_tree().process_frame
	await get_tree().process_frame
	var rank_one := _button(_run._reward_panel, "Sketch Familiar %s Rank 1" % char(183))
	if rank_one == null or not rank_one.is_visible_in_tree():
		return false
	await _capture("familiar-offer.png")
	_press(rank_one)
	return await _until(_run, func() -> bool: return _run.authority.reward_offer(PLAYER, 1) == null, 20)


func _clear_without_familiar() -> bool:
	_press(_run._reward_button)
	await get_tree().process_frame
	await get_tree().process_frame
	var defer := _button(_run._reward_panel, "Choose later")
	if defer == null:
		return false
	_press(defer)
	var target := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[1])
	if target.is_finite():
		_move(_run, target)
	return await _until(_run, _run.opening_encounter_cleared, 285)


func _hunt() -> void:
	var center := _run._floor.module_center(WorldTopology.ANCHORS[0])
	var core := Vector2(center.x, center.y)
	var forward := Vector2(_run._followup_direction)
	var wild := Vector2(_run._wildborn_direction)
	var routes: Array[Vector2] = [core, core + forward * 114.0, core + forward * 163.0,
		core + forward * 235.0, core + forward * 278.0, core + forward * 163.0, core, core + wild * 114.0,
		core + wild * 163.0, core + wild * 215.0, core + wild * 270.0]
	var index := 0
	for step: int in 1020:
		if not _discovery.is_empty():
			return
		var view := _run.authority.view_for(PLAYER)
		if view == null or view.defeated or not _run.authority.fault().is_empty():
			return
		if step % 8 == 0:
			var at := Vector2(view.player.at.x, view.player.at.y)
			if index + 1 < routes.size() and at.distance_to(routes[index]) < 12.0:
				index += 1
			var goal := routes[index]
			var target := _visible_enemy(view)
			if target.is_finite():
				var distance := at.distance_to(target)
				if distance < 100.0:
					goal = _retreat(view, at, target)
				elif distance < 156.0:
					goal = at
				elif not Pilot._near_visible_wall(_run._stage, at, target, view.player.radius):
					goal = at.move_toward(target, minf(53.0, distance - 136.0))
			_move(_run, goal)
		await get_tree().physics_frame


static func _visible_enemy(view: StarterEncounter.View) -> Vector2:
	var at := Vector2(view.player.at.x, view.player.at.y)
	var target := Vector2.INF
	var nearest := 212.0
	for foe: StarterEncounter.Fighter in view.others:
		var point := Vector2(foe.at.x, foe.at.y)
		var distance := at.distance_to(point)
		if foe.enemy and foe.hp.sign_value > 0 and distance < nearest:
			target = point
			nearest = distance
	return target


func _retreat(view: StarterEncounter.View, at: Vector2, enemy: Vector2) -> Vector2:
	var direction := enemy.direction_to(at)
	for angle: float in [0.0, PI / 5.0, -PI / 5.0, PI / 2.1, -PI / 2.1]:
		var point := at + direction.rotated(angle) * 52.0
		if not Pilot._near_visible_wall(_run._stage, at, point, view.player.radius):
			return point
	return at


func _observe() -> void:
	if not is_instance_valid(_run):
		return
	var closed := _run.authority.closed_result()
	var tick: int = closed.get("tick", 0)
	if tick <= _sampled:
		return
	_sampled = tick
	for hit: Dictionary in closed["outcomes"]:
		if hit.get("family") == FAMILIAR and hit.get("owner") == PLAYER and hit.get("eliminated", false):
			_finishers.append(hit["target"])
		var discovered: Variant = hit.get("discovery")
		if discovered is Dictionary and discovered.get("discovery") == SUMMONER:
			_discovery = discovered
			_discovery_tick = tick


func _read_back() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		_fail("cold run argument")
		return
	var store := ProfileStore.new()
	if store.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold profile")
		return
	var catalog := REPLAY_ROSTER.compile()
	var progression := ProfileProgression.open(store, catalog)
	var before := store.checkpoint()
	var proof := SoloStarterRun.replay_discoveries(store, catalog, StringName(args[1]))
	var records: Array = proof.get("discoveries", [])
	var facts := records.filter(func(fact: Dictionary) -> bool: return fact.get("discovery") == SUMMONER)
	var receipt := store.lookup_claim(progression.discovery_claim(SUMMONER))
	var owned := progression.access_to(SUMMONER) == ProfileProgression.Access.DISCOVERED
	if facts.size() != 1 or receipt.status != ProfileStore.CommitResult.COMMITTED or not owned or store.checkpoint() != before:
		_fail("cold detached replay of the exact personal discovery")
		return
	_finish("WP21_SUMMONER_COLD ", {"facts": facts, "tick": proof.get("tick"), "receipt": receipt.digest,
		"balance": _balance(store)}, store)


func _purchase(shell: Node) -> void:
	var store: ProfileStore = shell._profile
	var shop: ProfileShop = shell._shop
	var opening := _balance(store)
	if shop.equipment_access(SUMMONER) != ProfileProgression.Access.DISCOVERED or _option(shell.get_node("%HeroChoice"), SUMMONER) >= 0:
		_fail("cold discovered hero unavailable in preparation")
		return
	var panel := await _equipment(shell)
	if panel == null or panel._offer.price.native_at_scale(0) != PRICE:
		_fail("authored Summoner offer")
		return
	if opening < PRICE:
		var initial := store.checkpoint()
		_press(panel._buy)
		if not panel._buy.disabled or store.checkpoint() != initial:
			_fail("insufficient funds do not change the profile")
			return
		await _capture("summoner-insufficient.png")
	_press(panel._back)
	var funded := opening
	while funded < PRICE:
		_run = _start(shell)
		if _run == null or not await _until(_run, func() -> bool: return _run._reward_button.visible, 140):
			_fail("earn the purchase funds through ordinary combat")
			return
		if not await _return(shell) or _balance(store) != funded + 3:
			_fail("settle one ordinary funding run")
			return
		funded = _balance(store)
	panel = await _equipment(shell)
	if panel == null or panel._buy.disabled:
		_fail("funded purchase available")
		return
	var before: int = store.checkpoint().generation
	_press(panel._buy)
	await get_tree().process_frame
	var committed := store.checkpoint()
	_press(panel._buy)
	if (shop.equipment_access(SUMMONER) != ProfileProgression.Access.OWNED or not panel._buy.disabled
			or _balance(store) != funded - PRICE or committed.generation != before + 1 or store.checkpoint() != committed):
		_fail("one confirmed debit and permanent ownership")
		return
	await _capture("summoner-owned.png")
	_finish("WP21_SUMMONER_PURCHASE ", {"opening": opening, "funded": funded, "paid": _balance(store),
		"price": PRICE, "generation": committed.generation}, store)


func _equip(shell: Node) -> void:
	var store: ProfileStore = shell._profile
	var progression: ProfileProgression = shell._progression
	var choice: OptionButton = shell.get_node("%HeroChoice")
	var index := _option(choice, SUMMONER)
	if progression.access_to(SUMMONER) != ProfileProgression.Access.OWNED or index < 0:
		_fail("cold ownership permits Summoner selection")
		return
	var before := _balance(store)
	var generation: int = store.checkpoint().generation
	choice.select(index)
	choice.item_selected.emit(index)
	_run = _start(shell)
	if _run == null or _run.authority._seats[PLAYER].guardian == null:
		_fail("start ordinary run as the purchased Summoner")
		return
	var at := _run.authority.view_for(PLAYER).player.at
	_click(_run._stage.to_global(Vector2(at.x + 52.0, at.y + 10.0)))
	var guardian := _run.authority._seats[PLAYER].guardian
	if not await _until(_run, func() -> bool: return _run.authority._kernel.actor_snapshot(guardian.actor_id) != null, 30):
		_fail("cast Manifest Guardian through the viewport")
		return
	await _capture("summoner-guardian.png")
	if not await _return(shell):
		_fail("close equipped run")
		return
	_finish("WP21_SUMMONER_EQUIPPED ", {"hero": SUMMONER, "guardian": true,
		"cold_balance": before, "cold_generation": generation}, store)


func _equipment(shell: Node) -> ProfileUpgradePanel:
	_press(shell.get_node("%OpenEquipment"))
	await get_tree().process_frame
	var panel: ProfileUpgradePanel = shell._upgrade_panel
	for index: int in panel._branches.item_count:
		if panel._branches.get_item_metadata(index) == SUMMONER:
			panel._branches.select(index)
			panel._branches.item_selected.emit(index)
			return panel if panel.visible and panel._offer != null and panel._offer.id == SUMMONER else null
	return null


func _start(shell: Node) -> SoloStarterRun:
	_press(shell.get_node("%StartSolo"))
	return shell._solo as SoloStarterRun


func _return(shell: Node) -> bool:
	_press(_run._end)
	_run = null
	await get_tree().process_frame
	return shell._solo == null


func _press(button: Button) -> void:
	_click(button.get_global_rect().get_center())


static func _option(choice: OptionButton, id: StringName) -> int:
	for index: int in choice.item_count:
		if choice.get_item_metadata(index) == id and not choice.is_item_disabled(index):
			return index
	return -1


static func _balance(store: ProfileStore) -> int:
	return store.balance(COMMON).native_at_scale(0)


func _finish(marker: String, data: Dictionary, store: ProfileStore) -> void:
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var passed := store.close() and clear and _captures_ok
	data["passed"] = passed
	print(marker, JSON.stringify(data))
	get_tree().quit(0 if passed else 1)
