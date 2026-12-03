extends "res://dev/fixtures/wp25_live_normal_gateway_probe.gd"
## Pin the generated layout while keeping all movement, targeting and interactions ordinary.

const SEED := 3


func _exercise() -> void:
	var shell := SHELL.instantiate()
	get_tree().root.add_child(shell)
	await get_tree().process_frame
	await get_tree().process_frame
	shell.get_node("%ProfileName").text = PROFILE_ID
	var open: Button = shell.get_node("%OpenProfile")
	_click(open.get_global_rect().get_center())
	await get_tree().process_frame
	var weapons: OptionButton = shell.get_node("%WeaponChoice")
	for index: int in weapons.item_count:
		if weapons.get_item_metadata(index) == &"W03":
			weapons.select(index)
			break
	if shell._profile == null or weapons.get_selected_metadata() != &"W03":
		_fail("profile and Staff")
		return
	var runes: Array[StringName] = [&"", &""]
	var prep: RunPreparation = shell._shop.prepare(&"H01", &"W03", runes, shell._candidate_pool)
	var setup := SoloStarterRun._opening_setup(&"solo-reliquary-witness", SEED, prep.catalog_revision)
	shell._starting = SoloStarterRun._assemble_opening(shell._profile, prep, setup)
	var start: Button = shell.get_node("%StartSolo")
	_click(start.get_global_rect().get_center())
	_run = shell._solo
	if _run == null:
		_fail("regional solo opening")
		return
	var encounter := _run.authority
	var geometry := _run._floor.geometry()
	var relic := encounter._reliquary_site
	var clue := encounter._reliquary_clue
	if (relic == null or clue == null or _cache_targeted(encounter)
			or geometry.circle_center(StarterEncounter.RELIQUARY, 0) != null):
		_fail("unrevealed reliquary")
		return
	var rear := _foe_at(encounter, SoloStarterRun.OPENING_ENEMIES[1])
	_move(_run, rear)
	if not await _until(_run, _run.opening_encounter_cleared, 520):
		_fail("clear the opening")
		return
	var current := _run._floor.module_at(encounter.view_for(PLAYER).player.at)
	for waypoint: RealmSweep.Point in _run._floor.physical_route(current, WorldTopology.ANCHORS[2]):
		if not await _walk_to(_point(waypoint)):
			_fail("travel to Fallen Citadel")
			return
	if not await _walk_to(_point(clue)) or not _run._status.text.contains("Reliquary clue"):
		_fail("approach the visible clue")
		return
	await _capture("reliquary-clue.png")
	if not await _interact(_point(relic)) or _cache_targeted(encounter):
		_fail("wrong pointer must keep the cache concealed")
		return
	if (not await _interact(_point(clue)) or not _cache_targeted(encounter)
			or geometry.circle_center(StarterEncounter.RELIQUARY, 0) == null):
		_fail("normal clue interaction must reveal the reliquary")
		return
	await _capture("reliquary-revealed.png")
	if not await _until(_run, func() -> bool:
			var pending := _run._earnings.pending_amount()
			return pending == null or pending.sign_value == 0, 320):
		_fail("ordinary earnings settled before the cache strike")
		return
	var before: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	_target_reliquary(_point(relic))
	if not await _until(_run, func() -> bool: return geometry.circle_center(StarterEncounter.RELIQUARY, 0) == null, 170):
		_fail("paid Staff break")
		return
	var broken_tick: int = encounter.closed_result()["tick"]
	_move(_run, _point(relic))
	var collected := await _until(_run, func() -> bool: return encounter.closed_result()["outcomes"].any(
		func(row: Dictionary) -> bool: return row.get("container") == StarterEncounter.RELIQUARY and row.get("issued")), 120)
	if not collected or not _write_replay_proof(_run, shell._profile):
		_fail("finite pickup and same-tick replay image")
		return
	var pickup_tick: int = encounter.closed_result()["tick"]
	var after: int = shell._profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	await _capture("reliquary-collected.png")
	_click(_run._end.get_global_rect().get_center())
	await get_tree().process_frame
	var passed := _captures_ok and shell._solo == null and after - before == 11
	print("C24_RELIQUARY ", JSON.stringify({"passed": passed, "seed": SEED, "pickup": after - before,
		"before": before, "saved": after, "broken_tick": broken_tick, "pickup_tick": pickup_tick}))
	get_tree().quit(0 if passed else 1)


func _read_back() -> void:
	var profile := ProfileStore.new()
	if profile.open(PROFILE_ID) != ProfileStore.OpenResult.OPENED:
		_fail("cold reliquary profile")
		return
	var proof := _read_replay_proof(profile)
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var passed: bool = (not proof.is_empty() and ProfileOrdinarySession.reopen_status(profile)
		== ProfileOrdinarySession.ReopenStatus.CLEAR and profile.close())
	print("C24_RELIQUARY_COLD ", JSON.stringify({"passed": passed, "through": proof.get("tick", -1), "balance": balance}))
	get_tree().quit(0 if passed else 1)


func _target_reliquary(at: Vector2) -> void:
	var cursor := InputEventMouseMotion.new()
	cursor.position = _run._stage.to_global(at)
	get_viewport().push_input(cursor, true)
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_Q
		key.pressed = pressed
		get_viewport().push_input(key, true)


static func _cache_targeted(encounter: StarterEncounter) -> bool:
	return encounter._objects.attack_candidates(CombatAction.Damage.MAGICAL).any(
		func(candidate: PlayerTargeting.Candidate) -> bool: return candidate.id == StarterEncounter.RELIQUARY)
