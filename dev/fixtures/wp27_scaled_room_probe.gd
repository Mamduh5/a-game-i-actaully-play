extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Observe the new maximum in each recipient's ordinary private-room view.

const Primeval := preload("res://dev/fixtures/wp27_primeval_reinforcement_trial.gd")

func _play_and_choose(label: String) -> bool:
	var version := 0
	if label == "host":
		var store: ProfileStore = _app._profile
		var saved := store.verified_frontier(String(_play._binding.run_id))
		if saved.get("tick") != 0:
			return false
		var envelope: Array = bytes_to_var(saved["image"])
		var recipe: Array = bytes_to_var(envelope[2])
		version = recipe[2]
		if version != SoloStarterRun.OPENING_VERSION:
			return false
		for seat: StarterEncounter.Seat in _play._authority._seats.values():
			if not seat.combat._transmutation_resonance:
				return false
	var view := _play._view
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id != SoloStarterRun.OPENING_ENEMIES[1]:
			continue
		print("WP27_SCALED_ROOM ", JSON.stringify({"role": label, "recipe": version, "tick": view.tick,
			"maximum": fighter.maximum.native_at_scale(6), "hp": fighter.hp.native_at_scale(6)}))
		return await super._play_and_choose(label)
	return false


func _after_host_play(authority: StarterEncounter) -> bool:
	if not await _until(func() -> bool: return Primeval.ready(authority), 3000) or not Primeval.stage(authority):
		return false
	return await _observe_primeval("host", SoloStarterRun.OPENING_VERSION)


func _before_guest_exit() -> bool:
	return await _observe_primeval("guest", 0)


func _observe_primeval(role: String, recipe: int) -> bool:
	if not await _until(func() -> bool: return Primeval.warning(_play._view) != null, 5000):
		return false
	var shown := Primeval.warning(_play._view)
	if not await _capture(role + "-primeval-warning.png"):
		return false
	if not await _until(func() -> bool: return Primeval.arrival(_play._view) != null, 5000):
		return false
	return Primeval.report(role, recipe, shown, _play._view) and await _capture(role + "-primeval-arrival.png")
