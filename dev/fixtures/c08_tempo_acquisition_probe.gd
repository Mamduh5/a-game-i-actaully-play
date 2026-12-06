extends "res://dev/fixtures/c08_echo_acquisition_probe.gd"
## Compare the ordinary Sword clock after an earned Rank 1 Tempo choice.

const SWORD := &"W01"


func _reward_power() -> StringName:
	return BattleTempo.ID


func _reward_slug() -> String:
	return "tempo"


func _fight_rear(run: SoloStarterRun, learned: bool) -> Dictionary:
	var authority := run.authority
	var rear := _foe_at(authority, REAR)
	if rear == Vector2.INF:
		return {}
	_move(run, rear)
	var swings: Array[int] = []
	var hits: Array[int] = []
	var bonuses: Array[int] = []
	var contacts: Array[StringName] = []
	for _step: int in 240:
		var view := authority.view_for(PLAYER)
		if view == null or view.defeated or not authority.fault().is_empty():
			return {}
		var bonus := authority._seats[PLAYER].tempo_bonus
		if not bonuses.has(bonus):
			bonuses.append(bonus)
		for outcome: Dictionary in authority.closed_result().outcomes:
			if outcome.get("seat") == PLAYER and outcome.get("weapon") == SWORD:
				swings.append(view.tick)
			if outcome.get("target") == REAR and outcome.get("damage", false):
				contacts.append(outcome.family)
				if outcome.family == SWORD and outcome.owner == PLAYER:
					hits.append(outcome.at)
		if run.opening_encounter_cleared():
			print("C08_TEMPO_COMBAT ", JSON.stringify({"swings": swings, "hits": hits, "bonuses": bonuses,
				"contacts": contacts}))
			if (authority._kernel.actor_vitals(REAR).hp.sign_value != 0 or swings.size() != 2
					or swings != hits or bonuses != ([0, 500] if learned else [0])
					or swings[1] - swings[0] != (58 if learned else 60)):
				return {}
			await _capture("tempo-finish.png")
			return {"swings": swings, "hits": hits, "bonuses": bonuses, "contacts": contacts}
		await get_tree().physics_frame
	return {}
