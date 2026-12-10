extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Drive the normal private-room reward and settlement flows with controlled XP.

const FORM := SpinningBlade.BLADE_TEMPEST
const APPLIED := "tempest-applied"
const OBSERVED := "tempest-observed"
const OBSERVER_READY := "observer-near-caster"
const OBSERVER_DISTANCE := 38.0
const FORM_PUBLICATION_WAIT_MS := 35000
# The ten-slot rotation can take four offers to return a desired card.
# Allow one catalyst choice, five base rank choices, and the evolution.
const MAX_OFFERS := 28

var _caster: StringName


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "read":
		_read_cold(args[1])
	else:
		super._ready()


func _read_cold(name: String) -> void:
	var store := ProfileStore.new()
	if store.open(name, AppPaths.profiles_root()) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var roster := preload("res://src/catalog/starter_roster.tres") as CatalogBundle
	var progression := ProfileProgression.open(store, roster.compile())
	if progression == null:
		store.close()
		get_tree().quit(1)
		return
	var stage := _knowledge(progression)
	print("C11_TEMPEST_NATIVE_COLD ", JSON.stringify({"profile": name,
		"verified": stage == ProfileProgression.Knowledge.VERIFIED,
		"unknown": stage == ProfileProgression.Knowledge.UNKNOWN,
		"clear": ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR,
		"pending": store.pending_grants().size()}))
	get_tree().quit(0 if store.close() else 1)


func _choose_shared_preparation() -> bool:
	_caster = StringName(OS.get_environment("AGIP_C11_TEMPEST_CASTER"))
	if _caster not in [SharedStarterOpening.HOST, SharedStarterOpening.GUEST]:
		return false
	if _role != String(_caster):
		return await super._choose_shared_preparation()
	var hosting := _role == "host"
	if (not _select(_app.get_node("%HeroChoice"), &"H01" if hosting else &"H03")
			or not _select(_app.get_node("%WeaponChoice"), &"W01" if hosting else &"W02")):
		return false
	_press(_app.get_node("%ChooseCandidates"))
	await get_tree().process_frame
	var editor: RunProgressionPanel = _app.get_node("CandidateEditor")
	if (not editor.visible or not _select(editor._candidates[0], SpinningBlade.ID)
			or not _select(editor._candidates[1], BattleTempo.ID)):
		return false
	_press(editor.find_child("ApplyCandidates", true, false))
	await get_tree().process_frame
	return not editor.visible


func _play_and_choose(label: String) -> bool:
	if await super._play_and_choose(label):
		return true
	return _reward_failed("ordinary opening")


func _initial_reward_card() -> Button:
	if _role == String(_caster):
		return _tempest_card()
	for child: Node in _play._panel._content.get_children():
		if child is Button and child.text.contains(" · Rank ") and not child.text.begins_with("Spinning Blade"):
			return child
	return null


func _tempest_card() -> Button:
	var blade: Button
	var tempo: Button
	var fallback: Button
	for child: Node in _play._panel._content.get_children():
		if not child is Button:
			continue
		if child.text == "Blade Tempest · Evolution":
			return child
		if child.text.begins_with("Spinning Blade · Rank "):
			blade = child
		if child.text == "Battle Tempo · Rank 1":
			tempo = child
		if child.text.contains(" · Rank ") and fallback == null:
			fallback = child
	return tempo if tempo != null else (blade if blade != null else fallback)


func _choose_pending() -> bool:
	if not await _until(func() -> bool: return _play._reward.visible, 8000):
		return _reward_failed("open reward")
	_press(_play._reward)
	await RenderingServer.frame_post_draw
	var ordinal := _play._shown_reward
	var card := _tempest_card()
	if ordinal <= 0 or card == null:
		return _reward_failed("read card")
	print("C11_TEMPEST_REWARD_CARD ", JSON.stringify({"role": _role, "ordinal": ordinal, "text": card.text}))
	if card.text == "Blade Tempest · Evolution":
		if not await _capture(String(_caster) + "-tempest-reward.png"):
			return false
		print("C11_TEMPEST_NATIVE_CHOICE ", JSON.stringify({"caster": _caster, "ordinal": ordinal, "text": card.text}))
	_press(card)
	if not await _until(func() -> bool: return _play._shown_reward != ordinal and ordinal not in _play._ordinals(), 7500):
		return _reward_failed("select card")
	return true


func _after_host_play(authority: StarterEncounter) -> bool:
	if not await _position_observer():
		return _reward_failed("observer movement")
	var progression := authority._progression
	var queue := progression.reward_queue(_caster)
	var saved := ProfileOrdinarySession.original_opening(_app._profile, String(_play._binding.run_id),
		String(SoloStarterRun.RULES), String(_app._catalog.revision), 1)
	if saved.is_empty():
		return _reward_failed("read opening")
	var envelope: Array = bytes_to_var(saved["image"])
	var recipe: Array = bytes_to_var(envelope[2])
	if recipe[2] != SoloStarterRun.BLADE_TEMPEST_VERSION:
		return _reward_failed("opening version")
	var fixture_grants := 0
	for attempt: int in range(MAX_OFFERS):
		if queue.active_form(SpinningBlade.ID) == FORM:
			break
		var pending := queue.pending_ordinals()
		if pending.is_empty():
			var tick := authority.next_tick() - 1
			var amount := PartyProgression.xp_to_next(progression.level())
			if progression.grant_xp(StringName("fixture/tempest/%d" % attempt), amount, tick) != PartyProgression.Award.APPLIED:
				return _reward_failed("controlled xp")
			fixture_grants += 1
			pending = queue.pending_ordinals()
			print("C11_TEMPEST_CONTROLLED_XP ", JSON.stringify({"tick": tick, "level": progression.level(),
				"caster": _caster, "offers": pending}))
		if pending.is_empty():
			return _reward_failed("award produced no offer")
		var ordinal: int = pending.front()
		if _caster == SharedStarterOpening.HOST and not await _choose_pending():
			return false
		if not await _until(func() -> bool: return ordinal not in queue.pending_ordinals(), 9000):
			return _reward_failed("authority confirm card")
	if (queue.active_form(SpinningBlade.ID) != FORM or queue.rank(SpinningBlade.ID) != 5
			or queue.rank(BattleTempo.ID) <= 0 or queue.active_form(BattleTempo.ID) != BattleTempo.ID
			or fixture_grants <= 0 or not authority.fault().is_empty()):
		return _reward_failed("active form")
	if not _write(APPLIED, "ready"):
		return false
	if not await _observe_ring():
		return false
	var observed := _folder.path_join(OBSERVED)
	if not await _until(func() -> bool: return FileAccess.file_exists(observed), 10000):
		return false
	if not await _until(_ordinary_awards_acknowledged.bind(authority), 6000):
		return _reward_failed("wait for ordinary reward acknowledgements")
	print("C11_TEMPEST_NATIVE_ACTIVE ", JSON.stringify({"caster": _caster, "recipe": recipe[2],
		"run": _play._binding.run_id, "fixture_grants": fixture_grants, "blade": queue.rank(SpinningBlade.ID),
		"tempo": queue.rank(BattleTempo.ID), "form": queue.active_form(SpinningBlade.ID)}))
	return true


func _ordinary_awards_acknowledged(authority: StarterEncounter) -> bool:
	for earnings: OrdinaryCurrency in authority._ordinary_currency:
		var amount := earnings.pending_amount()
		if amount == null or amount.sign_value > 0:
			return false
	return _app._profile.pending_grants().is_empty()


func _before_guest_exit() -> bool:
	if not await _position_observer():
		return _reward_failed("observer movement")
	var applied := _folder.path_join(APPLIED)
	if _caster == SharedStarterOpening.GUEST:
		for _attempt: int in range(MAX_OFFERS):
			if FileAccess.file_exists(applied):
				break
			if not await _until(func() -> bool: return FileAccess.file_exists(applied) or _play._reward.visible, 9000):
				return false
			if FileAccess.file_exists(applied):
				break
			if not await _choose_pending():
				return false
	if not await _until(func() -> bool: return FileAccess.file_exists(applied), FORM_PUBLICATION_WAIT_MS):
		return _reward_failed("wait for the authority to publish the learned form")
	return await _observe_ring() and _write(OBSERVED, "ready")


func _position_observer() -> bool:
	var ready := _folder.path_join(OBSERVER_READY)
	if _role == String(_caster):
		return await _until(func() -> bool: return FileAccess.file_exists(ready), 9000)
	var pivot := _caster_pose()
	if pivot == null:
		_move_to(_start_at)
		if not await _until(func() -> bool: return _caster_pose() != null, 4000):
			return false
		pivot = _caster_pose()
	if _distance_to(pivot) > OBSERVER_DISTANCE:
		_move_to(pivot)
		if not await _until(func() -> bool: return _distance_to(pivot) <= OBSERVER_DISTANCE, 4000):
			return false
	return _write(OBSERVER_READY, "ready")


func _move_to(at: RealmSweep.Point) -> void:
	var point := _play._stage.get_global_transform_with_canvas() * Vector2(at.x, at.y)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = pressed
		click.position = point
		click.global_position = point
		get_viewport().push_input(click, true)


func _distance_to(at: RealmSweep.Point) -> float:
	var observer := _play._view.player.at
	return Vector2(observer.x - at.x, observer.y - at.y).length()


func _caster_pose() -> RealmSweep.Point:
	if _role == String(_caster):
		return _play._view.player.at
	for fighter: StarterEncounter.Fighter in _play._view.others:
		if fighter.id == _caster:
			return fighter.at
	return null


func _observe_ring() -> bool:
	var progression := ProfileProgression.open(_app._profile, _app._catalog)
	if progression == null:
		return false
	var learned := _role == String(_caster)
	var expected := ProfileProgression.Knowledge.VERIFIED if learned else ProfileProgression.Knowledge.UNKNOWN
	if learned and not await _until(func() -> bool: return _knowledge(progression) == expected, 6500):
		return false
	if _knowledge(progression) != expected:
		return false
	if not await _until(_sees_outer_blade, 8500):
		return _reward_failed("outer ring visibility")
	var rings := _visible_rings()
	print("C11_TEMPEST_NATIVE_VIEW ", JSON.stringify({"caster": _caster, "role": _role,
		"run": _play._binding.run_id, "inner": rings.x, "outer": rings.y, "verified": learned}))
	return await _capture(_role + "-tempest-orbits.png")


func _sees_outer_blade() -> bool:
	var rings := _visible_rings()
	return rings.y > 0 and (_role != String(_caster) or rings.x > 0)


func _visible_rings() -> Vector2i:
	var pivot := _caster_pose()
	if pivot == null:
		return Vector2i.ZERO
	var rings := Vector2i.ZERO
	for cue: StarterCombat.Cue in _play._view.cues:
		if cue.id != SpinningBlade.ID:
			continue
		# View positions are quantized on the wire. The two nominal radii differ by eight units.
		var distance := Vector2(cue.position.x - pivot.x, cue.position.y - pivot.y).length()
		if absf(distance - SpinningBlade.REACH) < 2.0:
			rings.x += 1
		elif absf(distance - SpinningBlade.TEMPEST_OUTER_REACH) < 2.0:
			rings.y += 1
	return rings

func _knowledge(progression: ProfileProgression) -> ProfileProgression.Knowledge:
	var recipe := progression.recipe(FORM)
	return recipe.stage if recipe != null else ProfileProgression.Knowledge.UNKNOWN

func _reward_failed(stage: String) -> bool:
	var authority := _play._authority
	print("C11_TEMPEST_FIXTURE_FAILURE ", JSON.stringify({"phase": stage, "role": _role,
		"tick": _play._view.tick, "terminal": _play._view.terminal, "shown": _play._shown_reward,
		"panel": _play._panel.visible, "ordinals": _play._ordinals(),
		"fault": authority.fault() if authority != null else ""}))
	return false
