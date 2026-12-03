extends "res://dev/fixtures/wp25_live_normal_gateway_probe.gd"
## Pin only the layout seed and use the ordinary shell's admitted movement and interactions.

const SEED_WITH_GATE := 3
const CLUE := "The gateway opens when the two conduits face each other."


func _exercise() -> void:
	var early := "--without-early" not in OS.get_cmdline_user_args()
	var seed := SEED_WITH_GATE if early else _closed_layout_seed()
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var input := shell.get_node("%ProfileName") as LineEdit
	var open := shell.get_node("%OpenProfile") as Button
	var start := shell.get_node("%StartSolo") as Button
	input.text = PROFILE_ID
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	if shell._profile == null or seed < 0 or WorldTopology.generate(seed).has_early_observatory() != early:
		_fail("pinned layout or profile")
		return
	var runes: Array[StringName] = [&"", &""]
	var preparation: RunPreparation = shell._shop.prepare(&"H01", &"W01", runes, shell._candidate_pool)
	if preparation == null:
		_fail("starter preparation")
		return
	var setup := SoloStarterRun._opening_setup(&"solo-observatory-witness", seed, preparation.catalog_revision)
	shell._starting = SoloStarterRun._assemble_opening(shell._profile, preparation, setup)
	if shell._starting == null:
		_fail("seeded ordinary composition")
		return
	_click(start.get_global_rect().get_center())
	_run = shell._solo as SoloStarterRun
	if _run == null or not _run.authority.view_for(PLAYER).observatory.is_empty():
		_fail("initial clue disclosure")
		return
	var rear := _foe_at(_run.authority, SoloStarterRun.OPENING_ENEMIES[1])
	if rear == Vector2.INF:
		_fail("opening foe")
		return
	_move(_run, rear)
	if not await _until(_run, _run.opening_encounter_cleared, 300):
		_fail("clear opening")
		return
	var realm_before := _run.authority.view_for(PLAYER).realm
	var module_id := _run._floor.module_at(_run.authority.view_for(PLAYER).player.at)
	var route := _run._floor.route(module_id, WorldTopology.OBSERVATORY)
	if route.size() < 2:
		_fail("route to Observatory")
		return
	for index: int in route.size() - 1:
		if (not await _walk_to(_point(_run._floor.module_center(route[index])))
				or not _run.authority.view_for(PLAYER).observatory.is_empty()):
			_fail("travel or hidden route")
			return
	var center := _point(_run._floor.module_center(WorldTopology.OBSERVATORY))
	if not await _walk_to(center):
		_fail("local approach")
		return
	var entered_tick := 0
	var turns: Array[int] = []
	if early:
		entered_tick = await _align_and_enter(center, turns)
		if entered_tick <= 0:
			return
	else:
		if (not _run.authority.view_for(PLAYER).observatory.is_empty() or not await _interact(center)
				or _run.authority.view_for(PLAYER).realm != realm_before
				or _run.authority.view_for(PLAYER).epoch != 1):
			_fail("ineligible layout")
			return
		await _capture("no-gateway.png")
	if "replay-proof" in OS.get_cmdline_user_args() and not _write_replay_proof(_run, shell._profile):
		_fail("commit Observatory replay image")
		return
	_click(_run._end.get_global_rect().get_center())
	_run = null
	await get_tree().process_frame
	var balance: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var passed: bool = _captures_ok and shell._solo == null and balance in [6, 9, 12]
	print("WP25_LIVE_OBSERVATORY ", JSON.stringify({"passed": passed, "early": early, "seed": seed,
		"reached": route.back(), "turns": turns, "entry_tick": entered_tick, "balance": balance,
		"route": route}))
	get_tree().quit(0 if passed else 1)


func _read_back() -> void:
	if "replay-proof" not in OS.get_cmdline_user_args():
		super._read_back()
		return
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold Observatory profile")
		return
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var clear := ProfileOrdinarySession.reopen_status(profile) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var proof := _read_replay_proof(profile)
	var closed := profile.close()
	var passed: bool = clear and closed and proof.get("epoch") == 2
	if passed:
		print("WP21_DISCOVERY_REPLAY ", JSON.stringify(proof))
	print("WP25_REPLAY_READ ", JSON.stringify({"passed": passed, "balance": balance, "clear": clear}))
	get_tree().quit(0 if passed else 1)


func _align_and_enter(center: Vector2, turns: Array[int]) -> int:
	var view := _run.authority.view_for(PLAYER)
	var clue := _mark(RunObservatoryGateway.INSCRIPTION)
	if (clue == null or clue.inscription != CLUE or not _run._status.text.contains(CLUE)
			or view.gateway != null or _mark(RunObservatoryGateway.GATE) != null or _run._collapse_map.visible):
		_fail("local clue and hidden unaligned gate")
		return 0
	await _capture("inscription.png")
	var west := _mark(RunObservatoryGateway.WEST_CONDUIT)
	if (west == null or not await _interact(center) or _run.authority.view_for(PLAYER).epoch != 1
			or not await _interact(_point(west.position)) or _direction(RunObservatoryGateway.WEST_CONDUIT) != Vector2i.UP):
		_fail("premature or distant interaction")
		return 0
	if (not await _walk_to(center - Vector2(22, 0)) or not await _interact(_point(west.position))
			or _direction(RunObservatoryGateway.WEST_CONDUIT) != Vector2i.RIGHT):
		_fail("west conduit")
		return 0
	turns.append(_run.authority.view_for(PLAYER).tick)
	var east := _mark(RunObservatoryGateway.EAST_CONDUIT)
	if east == null or not await _walk_to(center + Vector2(22, 0)):
		_fail("east approach")
		return 0
	for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		if (not await _interact(_point(east.position)) or _direction(RunObservatoryGateway.EAST_CONDUIT) != direction
				or (_mark(RunObservatoryGateway.GATE) != null) != (direction == Vector2i.LEFT)):
			_fail("east conduit and reveal")
			return 0
		turns.append(_run.authority.view_for(PLAYER).tick)
	var gate := _mark(RunObservatoryGateway.GATE)
	if gate == null or _run._collapse_map.visible:
		_fail("local aligned gate")
		return 0
	await _capture("aligned.png")
	var before := _run.authority.view_for(PLAYER)
	if not await _interact(_point(gate.position)):
		_fail("intentional early entry")
		return 0
	var after := _run.authority.view_for(PLAYER)
	if (after.realm != RunSetup.FINAL_REALM or after.epoch != 2 or after.tick >= RunParty.COLLAPSE_TICK
			or after.player.hp.compare(before.player.hp) != 0 or after.barrier.compare(before.barrier) != 0
			or after.preparation == null or after.preparation.remaining_ticks != 600 or not after.observatory.is_empty()
			or _run.authority.checkpoint().get("early_gateway_tick", 0) != after.tick):
		_fail("early arena state")
		return 0
	await _capture("early-arena.png")
	if not await _walk_to(Vector2(158, 128)):
		_fail("arena movement")
		return 0
	return after.tick


func _mark(id: StringName) -> RunObservatoryGateway.Mark:
	for mark: RunObservatoryGateway.Mark in _run.authority.view_for(PLAYER).observatory:
		if mark.id == id:
			return mark
	return null


func _direction(id: StringName) -> Vector2i:
	var mark := _mark(id)
	return mark.direction if mark != null else Vector2i.ZERO


static func _closed_layout_seed() -> int:
	for seed: int in 128:
		var layout := WorldTopology.generate(seed)
		if layout.center(WorldTopology.OBSERVATORY) != null and not layout.has_early_observatory():
			return seed
	return -1
