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
	var contacts: Array[Dictionary] = []
	var verified_hit := false
	var first_orbit := -1
	var last_offset := Vector2.ZERO
	var moved_blade := false
	var hp := 40
	for _step: int in 240:
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			print("C08_BLADE_STOPPED ", authority.next_tick(), " ", authority.fault())
			return {}
		if view.tick == close_at:
			_move(run, rear)
		var blades := view.cues.filter(func(cue: StarterCombat.Cue) -> bool: return cue.id == SpinningBlade.ID)
		if blades.size() > 1 or (not learned and not blades.is_empty()):
			print("C08_BLADE_COUNT ", view.tick, " ", blades.size())
			return {}
		if not blades.is_empty():
			var blade: StarterCombat.Cue = blades.front()
			var offset := Vector2(blade.position.x - view.player.at.x, blade.position.y - view.player.at.y)
			if not is_equal_approx(offset.length(), SpinningBlade.REACH) or blade.impact != view.tick:
				print("C08_BLADE_SAMPLE ", view.tick, " ", blade.impact, " ", offset.length())
				return {}
			if first_orbit >= 0 and not offset.is_equal_approx(last_offset):
				moved_blade = true
			last_offset = offset
			if first_orbit < 0:
				first_orbit = view.tick
		var families: Array[StringName] = []
		var due: Array[int] = []
		for outcome: Dictionary in authority.closed_result().outcomes:
			if outcome.get("target") != REAR or not outcome.get("damage", false):
				continue
			families.append(outcome.family)
			due.append(outcome.at)
			if outcome.family == SpinningBlade.ID:
				if (not learned or outcome.owner != PLAYER or first_orbit < 0
						or (not blade_hits.is_empty() and outcome.at - blade_hits.back() < SpinningBlade.CONTACT_INTERVAL)):
					print("C08_BLADE_ACTIVATION ", [first_orbit, outcome, blade_hits])
					return {}
				blade_hits.append(outcome.at)
			elif not learned and outcome.family == StarterCombat.BLADE_BONUS_SLASH:
				return {}
		var remaining: int = authority._kernel.actor_vitals(REAR).hp.native_at_scale(0)
		if remaining > hp or (remaining == hp) != families.is_empty():
			print("C08_BLADE_HP ", [view.tick, hp, remaining, families])
			return {}
		if not families.is_empty():
			contacts.append({"frontier": view.tick, "due": due, "families": families, "before": hp, "after": remaining})
			print("C08_BLADE_CONTACT ", JSON.stringify(contacts.back()))
		if families.has(SpinningBlade.ID) and not families.has(&"object_reaction"):
			var expected := 0
			for family: StringName in families:
				match family:
					SpinningBlade.ID, StarterCombat.BLADE_BONUS_SLASH: expected += 10
					&"W01": expected += 20
					_: return {}
			if hp - remaining != mini(hp, expected):
				return {}
			if not verified_hit:
				verified_hit = true
				await _capture("blade-contact.png")
		hp = remaining
		if run.opening_encounter_cleared():
			if hp != 0 or learned != (moved_blade and verified_hit):
				print("C08_BLADE_COMBAT ", JSON.stringify({"orbit": first_orbit, "contacts": contacts}))
				return {}
			return {"first_orbit": first_orbit, "blade_hits": blade_hits, "contacts": contacts}
		await get_tree().physics_frame
	print("C08_BLADE_TIMEOUT ", [first_orbit, contacts, authority.next_tick()])
	return {}
