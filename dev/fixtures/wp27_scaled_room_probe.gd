extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Observe the new maximum in each recipient's ordinary private-room view.

const Primeval := preload("res://dev/fixtures/wp27_primeval_reinforcement_trial.gd")
const WARNING_CAPTURED := "primeval-guest-warning-captured"
const ARRIVAL_OBSERVED := "primeval-guest-observed"

var _guest_arrival_confirmed := false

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
	if not await _until(func() -> bool: return Primeval.ready(authority), 3000):
		return _primeval_failure("settle original motion")
	if not Primeval.stage(authority):
		return _primeval_failure("stage the authored opportunity")
	if not await _observe_primeval("host", SoloStarterRun.OPENING_VERSION):
		return false
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join(ARRIVAL_OBSERVED)), 5000):
		return _primeval_failure("confirm the guest arrival capture before departure")
	return true


func _before_guest_exit() -> bool:
	return await _observe_primeval("guest", 0) and _write(ARRIVAL_OBSERVED, "ready")


func _has_confirmed_guest_movement() -> bool:
	return _guest_arrival_confirmed or super._has_confirmed_guest_movement()


func _observe_primeval(role: String, recipe: int) -> bool:
	if not await _until(func() -> bool: return Primeval.warning(_play._view) != null, 5000):
		return _primeval_failure("receive the authored warning")
	var shown := Primeval.warning(_play._view)
	if not await _capture_warning(role):
		return false
	if not await _until(func() -> bool: return Primeval.arrival(_play._view) != null, 5000):
		return _primeval_failure("receive the authored arrival")
	if role == "guest":
		var scope := _play._movement.confirmed_scope()
		_guest_arrival_confirmed = (scope != null and scope.state.acknowledged > 0
			and scope.state.epoch == _play._view.epoch and scope.state.tick >= _play._view.tick)
		if not _guest_arrival_confirmed:
			return _primeval_failure("confirm the guest arrival on an acknowledged scope")
	return Primeval.report(role, recipe, shown, _play._view) and await _capture(role + "-primeval-arrival.png")


func _capture_warning(role: String) -> bool:
	if role == "guest":
		return await _capture("guest-primeval-warning.png") and _write(WARNING_CAPTURED, "ready")
	# Keep the warning observable while the guest renders and writes its evidence.
	_play.set_physics_process(false)
	_play._resend = true
	_play._publish_host(true)
	var captured := await _capture("host-primeval-warning.png")
	var confirmed := captured and await _until(func() -> bool:
		return not FileAccess.get_file_as_string(_folder.path_join(WARNING_CAPTURED)).is_empty(), 5000)
	_play.set_physics_process(true)
	return confirmed or _primeval_failure("confirm the guest warning capture before arrival")


func _primeval_failure(stage: String) -> bool:
	var authority := _play._authority
	var view := _play._view
	var facts := {"stage": stage, "role": _role, "view_tick": view.tick, "threats": view.threats.size(),
		"ending": _play._ending, "network": _play._network, "defeated": view.defeated}
	if authority != null:
		facts["fault"] = authority.fault()
		facts["next_tick"] = authority.next_tick()
		facts["pending"] = authority._kernel.pending_count()
		facts["projectiles"] = authority._objects.has_projectile_steps() if authority._objects != null else false
		facts["source_due"] = authority._activity.snapshot().get("opportunities", {}).get(Primeval.SOURCE)
	print("WP27_PRIMEVAL_FAILURE ", JSON.stringify(facts))
	return false
