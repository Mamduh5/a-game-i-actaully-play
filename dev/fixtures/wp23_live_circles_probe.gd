extends "res://dev/fixtures/wp23_private_room_probe.gd"
## Use the authored room, real viewport controls and the installed guest baseline.

const HOST := SharedStarterOpening.HOST
const GUEST := SharedStarterOpening.GUEST
const TRAVEL := 105.0
const OBSTACLE := 60.0
const CONTACT_MEMBER := 2
const HOLD_TICKS := 12

var _play: SharedStarterPlay
var _caster: String
var _origin: Vector2
var _center: Vector2
var _stop: float


func _choose_shared_preparation() -> bool:
	_caster = OS.get_environment("AGIP_FORMATION_CASTER")
	if _role != _caster:
		return _caster in ["host", "guest"]
	var unlock := ProfileMutation.new()
	unlock.id = "fixture/live-formation-architect"
	unlock.rules = SoloStarterRun.RULES
	unlock.catalog = _app._catalog.revision
	unlock.claims = ["progression/discovery/H09", "progression/ownership/H09"]
	var receipt: ProfileStore.Receipt = _app._profile.commit_confirmed(unlock)
	if receipt.status not in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]:
		return false
	_app._refresh_equipment_choices()
	return _select(_app.get_node("%HeroChoice"), LivingFormation.HERO)


func _host() -> bool:
	_panel.get_node("%RoomAddress").text = "127.0.0.1"
	_press(_panel.get_node("%HostPrivate"))
	await get_tree().process_frame
	_press(_panel.get_node("%CopyInvitation"))
	await get_tree().process_frame
	var invitation := DisplayServer.clipboard_get()
	if invitation.is_empty() or not _write("invitation", invitation) or not _write("ready", "ready"):
		return false
	if not await _until(_is_connected, 17000):
		return false
	var start: Button = _panel.get_node("%StartSharedRun")
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(func() -> bool: return not start.disabled, 8000):
		return false
	_press(start)
	if not await _until(_visible_play, 8000):
		return false
	_play = _panel._play
	var authority := _play._authority
	var before := authority.view_for(GUEST)
	_origin = _vector(before.player.at)
	_center = _origin + Vector2(OBSTACLE, 0)
	_stop = _center.x - before.player.radius - LivingFormation.RADIUS
	if not _write("course", JSON.stringify([_origin.x, _origin.y, _stop])):
		return false
	var caster := StringName(_caster)
	if authority._seats[caster].manual != LivingFormation.ID:
		return _failed("architect preparation")
	var occupied := func() -> bool: return not authority._floor.formation_span(caster).is_empty()
	if _caster == "host":
		await _place_until(occupied)
	if not await _until(occupied, 5200):
		return _failed("formation placement")
	var span := authority._floor.formation_span(caster)
	var blocker := LivingFormation.ids(caster, span[0])[CONTACT_MEMBER]
	var actual := authority._geometry.circle_center(blocker, 0)
	if actual == null or _vector(actual).distance_to(_center) > 0.01:
		return _failed("authority circle")
	var resting := func() -> bool:
		var at := authority._geometry.circle_center(GUEST, 0)
		return absf(at.x - _stop) <= 0.05 and absf(at.y - _origin.y) <= 0.05
	if not await _until(resting, 7000):
		return _failed("authoritative contact")
	var stopped := authority.next_tick() - 1
	if not await _until(func() -> bool: return authority.next_tick() - 1 >= stopped + HOLD_TICKS, 7000):
		return _failed("authoritative hold")
	if not resting.call() or not occupied.call():
		return _failed("contact held before expiry")
	var released := func() -> bool:
		return authority._geometry.circle_center(GUEST, 0).x > _center.x + 16.0
	if not await _until(released, 11000) or occupied.call():
		return _failed("authoritative release")
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("guest-passed")), 3500):
		return _failed("recipient release")
	print("WP23_LIVE_CIRCLES ", JSON.stringify({"role": "host", "run": _play._binding.run_id,
		"caster": _caster, "placed": span[0], "expiry": span[1], "stopped": stopped, "center": _center.x,
		"stop": _stop, "end": authority._geometry.circle_center(GUEST, 0).x,
		"ack": authority.movement_acknowledgement(GUEST)}))
	print("WP23_NATIVE host-draining")
	_press(_play._end)
	return await _until(_back_at_preparation, 8500)


func _guest() -> bool:
	_panel.get_node("%RoomInvitation").text = FileAccess.get_file_as_string(_folder.path_join("invitation"))
	_press(_panel.get_node("%JoinPrivate"))
	if not await _until(_is_connected, 17000):
		return false
	_press(_panel.get_node("%ConfirmPreparation"))
	if not await _until(_visible_play, 15000):
		return false
	_play = _panel._play
	if not await _until(func() -> bool: return FileAccess.file_exists(_folder.path_join("course")), 4000):
		return _failed("course")
	var course: Array = JSON.parse_string(FileAccess.get_file_as_string(_folder.path_join("course")))
	_origin = Vector2(course[0], course[1])
	_center = _origin + Vector2(OBSTACLE, 0)
	_stop = course[2]
	if _caster == "guest":
		await _place_until(_has_circle)
	if not await _until(_has_circle, 4400):
		return _failed("circle baseline")
	var movement := _play._movement
	var installed := movement.confirmed_scope().state
	if movement.needs_baseline() or not installed.permits_prediction:
		return _failed("prediction while active")
	var target := _origin + Vector2(TRAVEL, 0)
	_click(target, MOUSE_BUTTON_RIGHT)
	var stopped := func() -> bool:
		var at := movement.position()
		return at != null and absf(at.x - _stop) <= 0.05 and absf(at.y - _origin.y) <= 0.05
	if not await _until(stopped, 7000) or not _has_circle():
		return _failed("predicted contact")
	var confirmed_stop := func() -> bool:
		var state := movement.confirmed_scope().state
		return absf(state.position.x - _stop) <= 0.05 and absf(state.position.y - _origin.y) <= 0.05
	if not await _until(confirmed_stop, 8000) or not _has_circle():
		return _failed("confirmed contact")
	var tick := movement.confirmed_scope().state.tick
	if not await _capture("guest-live-contact.png"):
		return _failed("contact capture")
	if not await _until(func() -> bool: return movement.confirmed_scope().state.tick >= tick + HOLD_TICKS, 7000):
		return _failed("predicted hold")
	if not stopped.call() or not confirmed_stop.call() or not _has_circle() or movement.needs_baseline():
		return _failed("contact held before expiry")
	var moved := func() -> bool:
		var at := movement.position()
		return at != null and at.x > _center.x + 16.0 and not _has_circle()
	if not await _until(moved, 11000) or movement.needs_baseline():
		return _failed("prediction after expiry")
	var removed := movement.confirmed_scope().state
	if removed.baseline <= installed.baseline or removed.revision <= installed.revision or removed.acknowledged <= 0:
		return _failed("replacement publication")
	print("WP23_LIVE_CIRCLES ", JSON.stringify({"role": "guest", "run": _play._binding.run_id,
		"caster": _caster, "installed": installed.baseline, "removed": removed.baseline,
		"placed_revision": installed.revision, "removed_revision": removed.revision,
		"contact_tick": tick, "end": movement.position().x, "ack": removed.acknowledged}))
	if not await _capture("guest-after-expiry.png") or not _write("guest-passed", "ready"):
		return false
	if not await _until(func() -> bool: return is_instance_valid(_play) and _play._host_finished, 8500):
		return false
	_press(_play._end)
	return await _until(_back_at_preparation, 8500)


func _place_until(settled: Callable) -> void:
	var aim := _center - LivingFormation.OFFSETS[CONTACT_MEMBER]
	for attempt: int in 5:
		if settled.call():
			return
		if _play._view.manual_ready:
			_click(aim, MOUSE_BUTTON_LEFT)
		await get_tree().create_timer(0.14).timeout


func _has_circle() -> bool:
	for blocker: GuestMovement.Blocker in _play._movement._known:
		if (blocker.center != null and blocker.radius == LivingFormation.RADIUS
				and _vector(blocker.center).distance_to(_center) <= 0.01):
			return true
	return false


func _visible_play() -> bool:
	return is_instance_valid(_panel._play) and _panel._play.visible and _panel._play._view != null


func _click(at: Vector2, button: MouseButton) -> void:
	var point := _play._stage.to_global(at)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.position = point
		click.global_position = point
		click.pressed = pressed
		get_viewport().push_input(click, true)


func _failed(stage: String) -> bool:
	print("WP23_LIVE_CIRCLES_FAILED ", _role, " ", stage, " tick=", _play._view.tick,
		" at=", _vector(_play._view.player.at), " origin=", _origin, " center=", _center, " stop=", _stop)
	return false


static func _vector(point: RealmSweep.Point) -> Vector2:
	return Vector2(point.x, point.y)
