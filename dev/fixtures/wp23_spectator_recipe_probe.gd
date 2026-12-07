extends "res://dev/fixtures/wp23_signed_recipe_room_probe.gd"
## Keep the earned recipe and the final recipient view through a controlled defeat.

const HOST := SharedStarterOpening.HOST
const GUEST := SharedStarterOpening.GUEST


func _choose_recipe(label: String) -> bool:
	if label == "host":
		var authority := _play._authority
		var tick := authority.next_tick()
		if not _knock_down(authority, GUEST, &"fixture/spectator-guest-strike", tick):
			return _failed_recipe("controlled lethal guest hit")
		if not await _until(func() -> bool:
				return (not authority._party.can_control(GUEST) and authority._party.can_choose_reward(GUEST)
					and authority._party.can_control(HOST)), 4000):
			return _failed_recipe("connected guest down and teammate active")
		print("WP23_RECIPE_DOWNED ", JSON.stringify({"role": label, "tick": tick,
			"can_control": authority._party.can_control(GUEST), "can_choose": authority._party.can_choose_reward(GUEST)}))
		if not await super._choose_recipe(label):
			return false
		var installed := authority._progression.active_power_form(GUEST, BASE) == RECIPE
		var guest_alive := authority._party.can_control(GUEST)
		print("WP23_RECIPE_DOWNED_APPLIED ", JSON.stringify({"installed": installed, "guest_alive": guest_alive,
			"defeated": _play._view.defeated}))
		return installed and not guest_alive and not _play._view.defeated

	if not await _until(func() -> bool:
			return _play._view.player.hp.sign_value == 0 and not _play._view.defeated, 4000):
		return _failed_recipe("recipient sees downed state and active party")
	if not _play._panel.visible or not await _capture("guest-downed-offer.png"):
		return _failed_recipe("recover the frozen offer while downed")
	print("WP23_RECIPE_DOWNED ", JSON.stringify({"role": label, "tick": _play._view.tick,
		"own_hp_zero": _play._view.player.hp.sign_value == 0, "visible": _play._panel.visible}))
	return await super._choose_recipe(label)


func _after_host_play(authority: StarterEncounter) -> bool:
	if not await _until(func() -> bool:
			return authority.next_tick() % SharedStarterPlay.SNAPSHOT_PERIOD != 0, 3000):
		return _failed_recipe("off-cadence terminal tick")
	var target_tick := authority.next_tick()
	var guest_view := authority.view_for(GUEST)
	if guest_view == null or authority._reliquary_clue == null:
		return _failed_recipe("authored clue available")
	var at := guest_view.player.at
	var clue := RealmSweep.Point.new(at.x + 1.0, at.y)
	if not authority._visible(at, clue):
		return _failed_recipe("clue in the guest's line of sight")
	authority._reliquary_clue = clue
	if not _knock_down(authority, HOST, &"fixture/spectator-host-strike", target_tick):
		return _failed_recipe("controlled lethal host hit")
	if (not await _until(_shows_defeat, 4000) or _play._view.tick != target_tick
			or ProfileOrdinarySession.reopen_status(_app._profile) != ProfileOrdinarySession.ReopenStatus.CLEAR
			or not _record_defeat(authority.view_for(GUEST)) or not await _capture("host-terminal.png")):
		return _failed_recipe("authority settled defeat")
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("guest-terminal")), 5500):
		return _failed_recipe("guest's reliable defeat receipt missing")
	return not _play._reward.visible and not _play._panel.visible


func _before_guest_exit() -> bool:
	if not await _until(_shows_defeat, 5000):
		var scope := _play._movement.confirmed_scope()
		print("WP23_TERMINAL_MISSED ", JSON.stringify({"view": _play._view.tick, "defeated": _play._view.defeated,
			"scope_tick": scope.state.tick if scope != null else -1, "status": _play._status.text}))
		return false
	var scope := _play._movement.confirmed_scope()
	if (scope == null or scope.state.tick != _play._view.tick or _play._reward.visible or _play._panel.visible
			or not _record_defeat(_play._view)
			or not await _capture("guest-terminal.png")):
		return _failed_recipe("guest final view and baseline")
	if not await _replay_defeat(scope):
		return _failed_recipe("resynchronized final view")
	if not _write("guest-terminal", "ready") or not await _until(func() -> bool: return _play._host_finished, 8500):
		return _failed_recipe("host departed after settlement")
	return _shows_defeat()


func _replay_defeat(scope: GuestMovement.Scope) -> bool:
	var baseline := scope.state.baseline
	var tick := scope.state.tick
	var clue := _clue_fields(_play._view)
	var request := PackedByteArray()
	request.resize(16)
	if not _play._room.send_game(ReplicationMessage.pack(ReplicationMessage.Kind.RESYNC, request), true):
		return false
	if not await _until(func() -> bool:
			var next := _play._movement.confirmed_scope()
			return (next != null and next.state.baseline > baseline
				and _play._replica.encounter_view(GUEST, tick) != null), 4500):
		return false
	var next := _play._movement.confirmed_scope()
	var exact := (_shows_defeat() and _play._view.tick == tick and next.state.tick == tick
		and _clue_fields(_play._view) == clue and not _play._reward.visible and not _play._panel.visible)
	print("WP23_TERMINAL_REPLAY ", JSON.stringify({"passed": exact, "tick": tick, "clue": clue,
		"old_baseline": baseline, "new_baseline": next.state.baseline}))
	return exact


func _shows_defeat() -> bool:
	return (is_instance_valid(_play) and _play._view != null and _play._view.defeated
		and _play._status.text.ends_with("Defeated") and _play._end.text == "Return to preparation")


func _record_defeat(view: StarterEncounter.View) -> bool:
	if view == null or not view.defeated:
		return false
	var clue := _clue_fields(view)
	if clue.is_empty():
		return false
	print("WP23_TERMINAL_PRESENT ", JSON.stringify({"role": _role, "tick": view.tick, "status": "Defeated",
		"clue": clue}))
	return true


static func _clue_fields(view: StarterEncounter.View) -> Array:
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == WorldObjectField.CACHE_CLUE_CUE:
			return [cue.position.x, cue.position.y, cue.impact, cue.ends]
	return []


func _cold(profile: String, expected: bool, ack: String) -> void:
	var store := ProfileStore.new()
	if store.open(profile) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(1)
		return
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var closed := store.close()
	print("WP23_DOWNED_COLD_ACTIVITY ", JSON.stringify({"passed": clear and closed, "profile": profile}))
	if clear and closed:
		super._cold(profile, expected, ack)
	else:
		get_tree().quit(1)


static func _knock_down(authority: StarterEncounter, seat: StringName, source: StringName, tick: int) -> bool:
	var foe := CombatantState.new()
	foe.id = source
	foe.owner = source
	foe.realm = authority.world_scope(seat)
	foe.provenance = CombatOrigin.Provenance.SPAWN
	foe.life = 1
	foe.max_hp = Quantity.from_count(100)
	foe.hp = QuantityLayerLedger.Pool.new(foe.max_hp, QuantityErrorBounds.new())
	var kernel := authority._kernel
	if not kernel.add_actor(foe):
		return false
	var delivery := CombatAction.new()
	delivery.source = source
	delivery.source_life = foe.life
	delivery.family = &"fixture/terminal-strike"
	delivery.origin = CombatOrigin.new()
	delivery.origin.owner = source
	delivery.origin.provenance = foe.provenance
	delivery.origin.source_slot = 200
	delivery.origin.activation = tick
	delivery.origin.committed_at = CombatInstant.at_tick(tick)
	var damage := CombatAction.Component.new()
	damage.base = Quantity.from_count(1000)
	delivery.components = [damage]
	var held := kernel.commit(delivery)
	var arena := authority._geometry
	var at := arena.circle_center(seat, 0)
	var contact := arena.certify_circle_snapshot(arena.realm_id, at, 0,
		WorldActivity.ACTORS | StarterEncounter.PLAYER_BODY)
	if contact == null or not contact.unresolved.is_empty():
		return false
	for hit: RealmGeometry.Contact in contact.contacts:
		if hit.entity == seat:
			return (kernel.admit_contact(held, 1, arena.realm_id, tick, hit, 1, true) == CombatRootQueue.Result.ACCEPTED
				and kernel.finish_delivery(held))
	return false
