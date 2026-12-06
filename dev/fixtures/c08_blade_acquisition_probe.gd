extends "res://dev/fixtures/c08_echo_acquisition_probe.gd"
## Observe the earned Blade in the opening encounter without moving combat actors directly.


func _reward_power() -> StringName:
	return SpinningBlade.ID


func _reward_slug() -> String:
	return "blade"


func _fight_rear(run: SoloStarterRun, learned: bool) -> Dictionary:
	var authority := run.authority
	var rear := _foe_at(authority, REAR)
	if rear == Vector2.INF:
		return {}
	var player := authority.view_for(PLAYER).player.at
	var approach := Vector2(player.x, player.y) - rear
	_move(run, rear + approach.normalized() * SpinningBlade.REACH)
	var close_at := authority.next_tick() + SpinningBlade.TURN / SpinningBlade.STEP
	var blade_hits: Array[int] = []
	var contacts: Array[Array] = []
	var first_orbit := -1
	var last_offset := Vector2.ZERO
	var moved_blade := false
	var hp := 40
	for _step: int in 240:
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			return {}
		if view.tick == close_at:
			_move(run, rear)
		var blades := view.cues.filter(func(cue: StarterCombat.Cue) -> bool: return cue.id == SpinningBlade.ID)
		if blades.size() > 1 or (not learned and not blades.is_empty()):
			return {}
		if not blades.is_empty():
			var blade: StarterCombat.Cue = blades.front()
			var offset := Vector2(blade.position.x - view.player.at.x, blade.position.y - view.player.at.y)
			if not is_equal_approx(offset.length(), SpinningBlade.REACH) or blade.impact != view.tick:
				return {}
			if first_orbit >= 0 and not offset.is_equal_approx(last_offset):
				moved_blade = true
			last_offset = offset
			if first_orbit < 0:
				first_orbit = view.tick
		var first_hit := false
		for outcome: Dictionary in authority.closed_result().outcomes:
			if outcome.get("target") != REAR or not outcome.get("damage", false):
				continue
			var contact := _rear_contact(authority, outcome)
			if contact == null or contact.components.size() != 1:
				return {}
			var component := contact.components[0]
			var incoming: int = component.incoming.native_at_scale(0)
			var removed: int = component.hp_removed.native_at_scale(0)
			if removed <= 0 or removed != mini(hp, incoming):
				return {}
			hp -= removed
			contacts.append([outcome.at, outcome.family, contact.origin.source_slot, incoming, removed, hp])
			if outcome.family == SpinningBlade.ID:
				if (not learned or incoming != 10 or contact.origin.source_slot != SpinningBlade.SLOT
					or first_orbit < 0 or contact.origin.committed_at.tick > outcome.at
						or (not blade_hits.is_empty() and outcome.at - blade_hits.back() < SpinningBlade.CONTACT_INTERVAL)):
					return {}
				first_hit = blade_hits.is_empty()
				blade_hits.append(outcome.at)
			elif not learned and outcome.family == StarterCombat.BLADE_BONUS_SLASH:
				return {}
		if authority._kernel.actor_vitals(REAR).hp.native_at_scale(0) != hp:
			return {}
		if first_hit:
			await _capture("blade-contact.png")
		if run.opening_encounter_cleared():
			if hp != 0 or learned != (moved_blade and not blade_hits.is_empty()):
				print("C08_BLADE_COMBAT ", JSON.stringify({"orbit": first_orbit, "contacts": contacts}))
				return {}
			return {"first_orbit": first_orbit, "blade_hits": blade_hits, "contacts": contacts}
		await get_tree().physics_frame
	return {}
