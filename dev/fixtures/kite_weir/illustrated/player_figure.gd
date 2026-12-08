extends "figure.gd"
## Converts published delivery state to animation timing. All motion is local artwork.

const Trial := preload("../trial.gd")
const WEAPONS: Array[StringName] = [&"W01", &"W02", &"W03"]
const HEROES: Array[StringName] = [&"H01", &"H02", &"H03"]
var _ability_axis := Vector2.ZERO
var _sigil := -1000
var _last_vault := false


func loadout(hero_id: StringName, weapon_id: StringName) -> void:
	reset(HEROES.find(hero_id), WEAPONS.find(weapon_id))
	_ability_axis = Vector2.ZERO
	_sigil = -1000
	_last_vault = false


func observe(view: StarterEncounter.View, trial: Trial) -> void:
	var at := trial.to_site(view.player.at)
	var vault := view.vault_progress >= 0.0
	if vault and not _last_vault:
		ability_tick = view.tick
		_ability_axis = Vector2.ZERO
	_last_vault = vault
	# A visible nearby opponent changes the idle guard. It cannot release a delivery.
	guard = Vector2.ZERO
	var nearest := [2.0, 6.0, 4.3][weapon] as float
	for fighter: StarterEncounter.Fighter in view.others:
		if not fighter.enemy:
			continue
		var difference := trial.to_site(fighter.at) - at
		if difference.length_squared() < nearest * nearest:
			nearest = difference.length()
			guard = difference.normalized()
	for cue: StarterCombat.Cue in view.cues:
		var axis := Vector2(cue.heading.x, cue.heading.y) if cue.heading != null else Vector2.ZERO
		var toward := trial.to_site(cue.position) - at
		if cue.id == StarterCombatRules.SIPHON or cue.id == StarterCombatRules.HARMONIC_BURST:
			if cue.impact > ability_tick:
				ability_tick = cue.impact
				_ability_axis = axis
		if weapon < 0 or cue.id != WEAPONS[weapon]:
			continue
		match weapon:
			0:
				if cue.impact > release_tick and toward.length_squared() < 0.20:
					_deliver(cue.impact, view.tick - 2, axis)
			1:
				if toward.length_squared() < 0.34 and view.tick - release_tick > 14:
					_deliver(view.tick, view.tick - 2, axis)
			2:
				if cue.impact > _sigil:
					_sigil = cue.impact
					_deliver(cue.impact, view.tick, toward.normalized())


func _deliver(impact: int, starts: int, axis: Vector2) -> void:
	release_tick = impact
	ready_tick = starts
	attack_heading = axis if axis.length_squared() > 0.04 else _facing
	alternate = not alternate


func pose(view: StarterEncounter.View, delta: float, night: float, heading: Vector2,
		moving: bool) -> void:
	var charge := float(view.resonance) / maxf(1.0, view.resonance_cap)
	play(view.tick, delta, night, heading, moving, view.defeated, view.vault_progress,
		view.harvest.sign_value > 0 or view.siphon.sign_value > 0, charge, _ability_axis)
