extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Observe the new maximum in each recipient's ordinary private-room view.

const Primeval := preload("res://dev/fixtures/wp27_primeval_reinforcement_trial.gd")
const TerminalProbe := preload("res://dev/fixtures/wp23_terminal_victory_probe.gd")
const WARNING_CAPTURED := "primeval-guest-warning-captured"
const ARRIVAL_OBSERVED := "primeval-guest-observed"
const HAZARD_GUEST_READY := "hazard-warning-and-move"
const HAZARD_GUEST_RESOLVED := "hazard-guest-escaped"

var _guest_arrival_confirmed := false
var _foundry_vent := OS.get_environment("AGIP_WP27_COOP_VENT") == "1"
var _citadel_collapse := OS.get_environment("AGIP_WP27_COOP_CITADEL") == "1"
var _hazard_site := "citadel" if _citadel_collapse else "foundry"
var _hazard_cause := WorldActivity.CITADEL_COLLAPSE if _citadel_collapse else WorldActivity.FOUNDRY_FLAME_VENT
var _hazard_warning := WorldActivity.CITADEL_COLLAPSE_FIRST_WARNING if _citadel_collapse else RunParty.COLLAPSE_TICK
var _hazard_duration := WorldActivity.CITADEL_COLLAPSE_WARNING if _citadel_collapse else WorldActivity.FLAME_VENT_WARNING
var _hazard_radius := WorldActivity.CITADEL_COLLAPSE_RADIUS if _citadel_collapse else WorldActivity.FLAME_VENT_RADIUS
var _hazard_due := _hazard_warning + _hazard_duration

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
	return (not _foundry_vent and not _citadel_collapse) or await _exercise_hazard_as_host(authority)


func _before_guest_exit() -> bool:
	if not await _observe_primeval("guest", 0) or not _write(ARRIVAL_OBSERVED, "ready"):
		return false
	return (not _foundry_vent and not _citadel_collapse) or await _exercise_hazard_as_guest()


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


func _exercise_hazard_as_host(authority: StarterEncounter) -> bool:
	if not await _until(func() -> bool: return Primeval.ready(authority), 5000):
		return _primeval_failure("settle original motion before the hazard")
	var strike: WorldActivity.CollapseStrike = authority._activity._collapse_strikes.get(_hazard_cause)
	if strike == null or strike.due != _hazard_due:
		return _primeval_failure("find the authored warning site")
	var center := strike.center
	var offset := -17.0
	for id: StringName in [SharedStarterOpening.HOST, SharedStarterOpening.GUEST]:
		authority._party._members[id].controls.release_movement()
		var at := (RealmSweep.Point.new(center.x, center.y - offset) if _citadel_collapse
			else RealmSweep.Point.new(center.x + offset, center.y))
		if not authority._geometry.commit_circle_pose(id, 0, at):
			return false
		offset = -offset
	var old_ack := authority.movement_acknowledgement(SharedStarterOpening.GUEST)
	if not TerminalProbe._stage_collapse(authority, RunParty.COLLAPSE_TICK - 1):
		return _primeval_failure("stage the approach to Collapse")
	# The Citadel witness steps through the earlier Foundry strike and then
	# observes the full 12 seconds of logical time before the Citadel warning.
	if not await _until(func() -> bool: return _strike_warning(_play._view) != null, 42000 if _citadel_collapse else 6000):
		return _primeval_failure("observe the authored warning")
	var warning := _strike_warning(_play._view)
	_play.set_physics_process(false)
	_play._resend = true
	_play._publish_host(true)
	var ready := await _capture("host-" + _hazard_site + "-warning.png") and await _until(func() -> bool:
		return not FileAccess.get_file_as_string(_folder.path_join(HAZARD_GUEST_READY)).is_empty(), 6500)
	_play.set_physics_process(true)
	if not ready:
		return _primeval_failure("observe the guest's warning and movement input")
	var host_before: Quantity
	var guest_before: Quantity
	for _step: int in 180:
		await get_tree().physics_frame
		var local := authority.view_for(SharedStarterOpening.HOST)
		var remote := authority.view_for(SharedStarterOpening.GUEST)
		if local == null or remote == null:
			return false
		if local.tick == _hazard_due - 1:
			host_before = local.player.hp.add(local.barrier)
			guest_before = remote.player.hp.add(remote.barrier)
		if local.tick >= _hazard_due:
			var host_after := local.player.hp.add(local.barrier)
			var guest_after := remote.player.hp.add(remote.barrier)
			var ack := authority.movement_acknowledgement(SharedStarterOpening.GUEST)
			var distance := _hazard_distance(remote.player.at, center)
			var damage := 15 if _citadel_collapse else 10
			var passed := (local.tick == _hazard_due and host_before != null and guest_before != null
				and host_before.subtract(host_after).compare(Quantity.from_count(damage)) == 0
				and guest_after.compare(guest_before) == 0 and ack > old_ack
				and distance > warning.radius + remote.player.radius)
			print("WP27_COOP_VENT_HOST ", JSON.stringify({"site": _hazard_site, "warning": warning.start_tick, "due": warning.impact_tick,
				"tick": local.tick, "position": [center.x, center.y], "radius": warning.radius,
				"host_before": host_before.native_at_scale(6) if host_before != null else null,
				"host_after": host_after.native_at_scale(6), "guest_before": guest_before.native_at_scale(6) if guest_before != null else null,
				"guest_after": guest_after.native_at_scale(6), "guest_ack": ack, "distance": distance, "passed": passed}))
			return passed and await _capture("host-" + _hazard_site + "-resolved.png") and await _until(func() -> bool:
				return not FileAccess.get_file_as_string(_folder.path_join(HAZARD_GUEST_RESOLVED)).is_empty(), 6500)
	return _primeval_failure("resolve the authored hazard")


func _exercise_hazard_as_guest() -> bool:
	if not await _until(func() -> bool: return _strike_warning(_play._view) != null, 44000 if _citadel_collapse else 8000):
		return _primeval_failure("receive the authored warning in the guest view")
	var warning := _strike_warning(_play._view)
	var original := _play._movement.confirmed_scope()
	if original == null or not await _capture("guest-" + _hazard_site + "-warning.png"):
		return false
	var destination := (Vector2(warning.center.x - 55.0, warning.center.y - 17.0) if _citadel_collapse
		else Vector2(warning.center.x + 17.0, warning.center.y - 55.0))
	var position_at := _play._stage.to_global(destination)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = pressed
		click.position = position_at
		click.global_position = position_at
		get_viewport().push_input(click, true)
	if not _write(HAZARD_GUEST_READY, "ready") or not await _until(func() -> bool:
		var scope := _play._movement.confirmed_scope()
		return _play._view.tick >= _hazard_due and scope != null and scope.state.acknowledged > original.state.acknowledged,
		10000 if _citadel_collapse else 6500):
		return _primeval_failure("receive the resolved guest position")
	var view := _play._view
	var distance := _hazard_distance(view.player.at, warning.center)
	var confirmed := _play._movement.confirmed_scope()
	var passed := distance > warning.radius + view.player.radius and _strike_warning(view) == null
	print("WP27_COOP_VENT_GUEST ", JSON.stringify({"site": _hazard_site, "warning": warning.start_tick, "due": warning.impact_tick,
		"tick": view.tick, "position": [warning.center.x, warning.center.y], "radius": warning.radius,
		"ack": confirmed.state.acknowledged, "distance": distance, "passed": passed}))
	return passed and await _capture("guest-" + _hazard_site + "-resolved.png") and _write(HAZARD_GUEST_RESOLVED, "ready")


func _strike_warning(view: StarterEncounter.View) -> WorldEnemy.Threat:
	if view != null:
		for tell: WorldEnemy.Threat in view.threats:
			if tell.start_tick == _hazard_warning and tell.impact_tick == _hazard_due and tell.radius == _hazard_radius:
				return tell
	return null


static func _hazard_distance(at: RealmSweep.Point, center: RealmSweep.Point) -> float:
	return Vector2(at.x - center.x, at.y - center.y).length()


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
