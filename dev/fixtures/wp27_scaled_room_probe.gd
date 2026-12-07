extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Observe the new maximum in each recipient's ordinary private-room view.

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
		if version != SoloStarterRun.SCALED_TRANSMUTATION_VERSION:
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
