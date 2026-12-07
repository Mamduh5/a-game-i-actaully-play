extends "res://dev/fixtures/wp23_solo_entry_probe.gd"
## Sample the scaled actor after the ordinary opening fight, before settling the run.

func _exercise_advanced_owner(run: SoloStarterRun) -> bool:
	var saved := run._profile.verified_frontier(String(run._setup.run_id))
	if saved.get("tick") != 0 or saved.get("image") != run._opening_image:
		return false
	var recipe: Array = bytes_to_var(run._opening_image)
	var enemy := run.authority._kernel.actor_vitals(SoloStarterRun.OPENING_ENEMIES[1])
	if recipe[0] != SoloStarterRun.WORLD_SCALING_VERSION or enemy == null or enemy.hp.sign_value != 0:
		return false
	print("WP27_SCALED_SOLO ", JSON.stringify({"recipe": recipe[0], "tick": run.authority.next_tick() - 1,
		"maximum": enemy.maximum.native_at_scale(6), "hp": enemy.hp.native_at_scale(6)}))
	return true
