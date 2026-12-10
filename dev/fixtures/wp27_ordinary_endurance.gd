extends "res://dev/fixtures/wp23_solo_entry_probe.gd"
## Drive the stock solo shell with the existing isolated visible-input pilot.

const Policy := preload("res://dev/fixtures/visible_pilot/pilot_policy_client.gd")
const Actuator := preload("res://dev/fixtures/visible_pilot/pilot_actuator.gd")
const Evidence := preload("res://dev/fixtures/visible_pilot/pilot_evidence.gd")
const MOVEMENT: Array[StringName] = [PlayerInputRouter.LEFT, PlayerInputRouter.RIGHT,
	PlayerInputRouter.UP, PlayerInputRouter.DOWN]
const SMOKE_SECONDS := 75
const LATE_SECONDS := 29 * 60 + 5

var _policy := Policy.new()
var _evidence := Evidence.new()
var _actuator: Actuator
var _shell: Control
var _run: SoloStarterRun
var _smoke := false
var _ending := false
var _started_usec: int
var _profile_name: String
var _weapon_name: String
var _last_tick := -1
var _requested := -1
var _last_sample := -1
var _last_reward := -120
var _entry_tick := -1
var _commands := 0
var _last_axes := Vector2i.ZERO
var _decision_view: Dictionary = {}
var _reward_focus := false
var _cells: Dictionary[Vector2i, bool] = {}


func _ready() -> void:
	set_physics_process(false)
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "cold-read":
		_read_closed_profile.call_deferred(args[1])
		return
	process_physics_priority = 20
	_launch.call_deferred()


func _launch() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 4 or args[3] not in ["smoke", "long"] or DisplayServer.get_name() == "headless":
		_fail("expected a rendered pilot launch")
		return
	_capture_dir = args[0]
	_smoke = args[3] == "smoke"
	if not _evidence.open(_capture_dir.path_join("timeline.jsonl")) or not _policy.start(args[1], args[2]):
		_fail("open the observer and isolated policy")
		return
	_shell = SHELL.instantiate()
	get_tree().root.add_child(_shell)
	await get_tree().process_frame
	await get_tree().process_frame
	var name_box := _shell.get_node("%ProfileName") as LineEdit
	var open := _shell.get_node("%OpenProfile") as Button
	var start := _shell.get_node("%StartSolo") as Button
	_profile_name = name_box.text.strip_edges()
	if not name_box.is_visible_in_tree() or _profile_name.is_empty():
		_fail("find the default profile in the isolated application")
		return
	await _capture("profile.png")
	_click_control(open)
	await get_tree().process_frame
	if not start.is_visible_in_tree() or start.disabled:
		_fail("open a fresh profile and see ordinary preparation")
		return
	var weapon := _shell.get_node("%WeaponChoice") as OptionButton
	if not await _select_bow(weapon):
		_fail("select the visible starter Bow")
		return
	_weapon_name = weapon.get_item_text(weapon.selected)
	await _capture("preparation.png")
	_started_usec = Time.get_ticks_usec()
	_click_control(start)
	_run = _shell._solo as SoloStarterRun
	if _run == null:
		_fail("start ordinary solo")
		return
	_actuator = Actuator.new(get_viewport(), MOVEMENT, false)
	var aim := get_viewport().get_visible_rect().size * 0.5
	_pointer(aim)
	_click(aim, MOUSE_BUTTON_RIGHT)
	_evidence.record("start", 0, {"mode": args[3], "profile": _profile_name, "opening_gesture": [aim.x, aim.y],
		"weapon": _weapon_name, "recipe": SoloStarterRun.OPENING_VERSION, "seed": str(_run._setup.seed), "run": String(_run._setup.run_id)})
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	if _ending or _run == null or _run._stage._view == null:
		return
	var view := _run._stage._view
	if view.tick < _last_tick or (_last_tick >= 0 and view.tick > _last_tick + 1):
		_fail("closed clock skipped or reversed")
		return
	if view.tick == _last_tick:
		return
	_last_tick = view.tick
	@warning_ignore("integer_division")
	var seconds := view.tick / 60
	if _run._status.text.contains("Defeated") or _run._status.text.contains("Run interrupted"):
		_fail("ordinary terminal or interrupted result")
		return
	if view.realm == RunSetup.FINAL_REALM:
		_actuator.release()
		if _entry_tick < 0:
			_entry_tick = view.tick
			if _smoke or seconds < LATE_SECONDS or view.preparation == null or view.preparation.remaining_ticks != 600:
				_fail("unexpected gateway deadline or preparation interval")
				return
			_evidence.record("gateway", view.tick, {"epoch": view.epoch, "entered_at": view.preparation.entered_at,
				"ready_at": view.preparation.ready_at, "remaining": view.preparation.remaining_ticks})
			_sample(view)
			_capture("late-arena.png")
		if _run._status.text.contains("Preparation complete"):
			_sample(view)
			_finish.call_deferred()
		return
	var cell := _run._stage._cells[0]
	if not _cells.has(cell):
		_cells[cell] = true
		_evidence.record("visited", view.tick, {"cell": [cell.x, cell.y]})
	if seconds != _last_sample and seconds % 30 == 0:
		_last_sample = seconds
		_sample(view)
		if seconds in [0, 60, 480, 1200, 1500, 1620, 1740]:
			_capture("at-%04d.png" % seconds)
	if _smoke and seconds >= SMOKE_SECONDS:
		_finish.call_deferred()
		return
	if _policy.failed():
		_fail("isolated policy failed")
		return
	var reply := _policy.poll()
	if _take_visible_reward(view):
		return
	if not reply.is_empty() and not _apply(reply, view.tick):
		_fail("policy returned an invalid input")
		return
	if not _policy.pending() and view.tick - _requested >= 7:
		_requested = view.tick
		_decision_view = _observe(view, cell, seconds)
		if not _policy.send(_decision_view):
			_fail("visible observation exceeded the pipe boundary")


func _observe(view: StarterEncounter.View, cell: Vector2i, seconds: int) -> Dictionary:
	var stage := _run._stage
	var center := (Vector2(cell) + Vector2.ONE * 0.5) * stage._cell_size
	var seams: Array[Array] = []
	for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var midpoint := center + Vector2(direction) * stage._cell_size * 0.5
		if not _visible(midpoint):
			continue
		var opened := true
		for edge: RealmOutline.Edge in stage._edges:
			var closest := Geometry2D.get_closest_point_to_segment(midpoint, _point(edge.first), _point(edge.last))
			if closest.distance_to(midpoint) < view.player.radius + 7.0:
				opened = false
				break
		seams.append([direction.x, direction.y, 1 if opened else 0])
	var enemies: Array[Array] = []
	for body: StarterEncounter.Fighter in view.others:
		if body.enemy and _visible(_point(body.at)) and enemies.size() < 12:
			enemies.append([roundi(body.at.x), roundi(body.at.y), roundi(body.radius)])
	var warnings: Array[Array] = []
	for threat: WorldEnemy.Threat in view.threats:
		var at := _point(threat.center)
		var origin := _point(threat.origin) if threat.origin != null else at
		if _visible(at) and _visible(origin) and warnings.size() < 12:
			warnings.append([roundi(origin.x), roundi(origin.y), roundi(at.x), roundi(at.y), roundi(threat.radius)])
	var gate_cell: Array[int] = []
	var gate: Array[int] = []
	if _run._collapse_map.visible and view.gateway != null:
		var at := _point(view.gateway)
		var home := Vector2i((at / stage._cell_size).floor())
		gate_cell = [home.x, home.y]
		if _visible(at):
			gate = [roundi(at.x), roundi(at.y)]
	return {"seconds": seconds, "cell": [cell.x, cell.y],
		"player": [roundi(view.player.at.x), roundi(view.player.at.y), roundi(view.player.radius)],
		"foes": enemies, "warnings": warnings, "seams": seams, "gate_cell": gate_cell, "gate": gate,
		"health": [view.player.hp.native_at_scale(Quantity.ORDINARY_SCALE),
			view.player.maximum.native_at_scale(Quantity.ORDINARY_SCALE)]}


func _apply(reply: Dictionary, tick: int) -> bool:
	if reply.size() != 5 or not reply.has("click") or not reply["click"] is Array or not reply.has("interact") or not reply["interact"] is bool:
		return false
	var click: Array = reply["click"]
	var at := Vector2.ZERO
	if not click.is_empty():
		if click.size() != 2 or not (click[0] is float or click[0] is int) or not (click[1] is float or click[1] is int):
			return false
		var world := Vector2(click[0], click[1])
		if not world.is_finite():
			return false
		if _visible(world):
			at = _run._stage.to_global(world).round()
		else:
			click = []
	var command := {"horizontal": reply.get("horizontal"), "vertical": reply.get("vertical"),
		"manual": reply.get("manual"), "click": [] if click.is_empty() else [int(at.x), int(at.y)]}
	if command["manual"] != false or not _actuator.apply(command):
		return false
	if reply["interact"]:
		var gate := _run._stage._view.gateway
		if gate == null or not _run._collapse_map.visible or not _visible(_point(gate)):
			return false
		_pointer(_run._stage.to_global(_point(gate)))
		var bound := InputMap.action_get_events(PlayerInputRouter.INTERACT)[0] as InputEventKey
		_press(bound.physical_keycode)
	var axes := Vector2i(command["horizontal"], command["vertical"])
	if axes != _last_axes or not click.is_empty() or reply["interact"]:
		_last_axes = axes
		_commands += 1
		_evidence.record("input", tick, {"gesture": command, "interact": reply["interact"],
			"observed_at": _requested, "visible": _decision_view})
	return true


func _take_visible_reward(view: StarterEncounter.View) -> bool:
	var panel := _run._reward_panel
	var button := _run._reward_button
	if not panel.visible and (not button.visible or view.tick - _last_reward < 90):
		if _reward_focus:
			_reward_focus = false
			var aim := _run._stage.to_global(_point(view.player.at))
			_pointer(aim)
			_click(aim, MOUSE_BUTTON_RIGHT)
			_evidence.record("focus", view.tick, {"position": [aim.x, aim.y]})
		return false
	var player := _point(view.player.at)
	var unsafe := false
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.enemy and _visible(_point(fighter.at)) and player.distance_to(_point(fighter.at)) < 108.0:
			unsafe = true
			break
	for threat: WorldEnemy.Threat in view.threats:
		if _visible(_point(threat.center)) and player.distance_to(_point(threat.center)) < threat.radius + 38.0:
			unsafe = true
			break
	var choice: Button
	if panel.visible:
		for child: Node in panel._content.get_children():
			if child is Button and not child is OptionButton and child.is_visible_in_tree() and not child.disabled:
				if unsafe == (child.text == "Choose later"):
					choice = child
					break
	elif not unsafe and not button.disabled:
		choice = button
	if choice == null:
		return false
	if _last_axes != Vector2i.ZERO:
		_last_axes = Vector2i.ZERO
		_evidence.record("release", view.tick, {"reason": "reward focus"})
	_actuator.release()
	_reward_focus = true
	_last_reward = view.tick
	_click_control(choice)
	_evidence.record("reward", view.tick, {"button": choice.text})
	return true


func _sample(view: StarterEncounter.View) -> void:
	var wall_msec := (Time.get_ticks_usec() - _started_usec) / 1000.0
	var sample := {"tick": view.tick, "wall_msec": wall_msec, "realm": view.realm, "epoch": view.epoch,
		"position": [view.player.at.x, view.player.at.y], "hp": view.player.hp.native_at_scale(6),
		"barrier": view.barrier.native_at_scale(6), "cells": _cells.size(), "inputs": _commands,
		"warnings": view.threats.size(), "status": _run._status.text, "clock": _run._run_clock._time_label.text}
	_evidence.record("sample", view.tick, sample)
	print("WP27_ENDURANCE_SAMPLE ", JSON.stringify(sample))


func _finish() -> void:
	if _ending:
		return
	_ending = true
	set_physics_process(false)
	_actuator.release()
	_policy.close()
	if not _smoke:
		await _capture("arena-ready.png")
	var elapsed := (Time.get_ticks_usec() - _started_usec) / 1_000_000.0
	var tick := _last_tick
	var passed := _captures_ok and elapsed >= float(tick) / 60.0 - 1.0 and _commands > 10 and _cells.size() >= 2
	if not _smoke:
		passed = passed and _entry_tick >= LATE_SECONDS * 60 and tick >= _entry_tick + 600
	_click_control(_run._end)
	for _step: int in 180:
		if _shell._solo == null:
			break
		await get_tree().physics_frame
	passed = passed and _shell._solo == null
	var profile: ProfileStore = _shell._profile
	var balance: int = profile.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var result := {"passed": passed, "mode": "smoke" if _smoke else "long", "tick": tick,
		"seconds": elapsed, "entry_tick": _entry_tick, "profile": _profile_name, "currency": balance,
		"generation": profile.checkpoint().generation, "cells": _cells.size(),
		"inputs": _commands, "returned": _shell._solo == null}
	_evidence.record("result", tick, result)
	_evidence.close()
	print("WP27_ENDURANCE_RESULT ", JSON.stringify(result))
	get_tree().quit(0 if passed else 1)


func _read_closed_profile(profile_name: String) -> void:
	var store := ProfileStore.new()
	if store.open(profile_name) != ProfileStore.OpenResult.OPENED:
		_fail("reopen the settled profile in a fresh process")
		return
	var clear := ProfileOrdinarySession.reopen_status(store) == ProfileOrdinarySession.ReopenStatus.CLEAR
	var balance: int = store.balance(StarterEncounter.COMMON_CURRENCY).native_at_scale(0)
	var generation: int = store.checkpoint().generation
	var closed := store.close()
	print("WP27_ENDURANCE_COLD ", JSON.stringify({"clear": clear and closed, "profile": profile_name,
		"currency": balance, "generation": generation}))
	get_tree().quit(0 if clear and closed else 1)


func _visible(world: Vector2) -> bool:
	var pixel := _run._stage.to_global(world)
	if not get_viewport().get_visible_rect().grow(-6).has_point(pixel) or pixel.y < 115.0:
		return false
	var map := _run._collapse_map
	return not map.visible or not Rect2(map.global_position, Vector2(240, 146)).has_point(pixel)


func _select_bow(weapon: OptionButton) -> bool:
	if not weapon.visible or weapon.selected < 0:
		return false
	if weapon.get_item_text(weapon.selected) == "Bow":
		return true
	_click_control(weapon)
	await get_tree().process_frame
	var menu := weapon.get_popup()
	for _attempt: int in weapon.item_count + 1:
		if not menu.visible:
			return false
		var focused := menu.get_focused_item()
		var key := KEY_ENTER if focused >= 0 and menu.get_item_text(focused) == "Bow" else KEY_DOWN
		for pressed: bool in [true, false]:
			var event := InputEventKey.new()
			event.keycode = key
			event.pressed = pressed
			Input.parse_input_event(event)
		Input.flush_buffered_events()
		_evidence.record("selection_key", 0, {"key": key})
		await get_tree().process_frame
		if key == KEY_ENTER:
			return not menu.visible and weapon.get_item_text(weapon.selected) == "Bow"
	return false


func _click_control(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	_pointer(at)
	_click(at)
	_evidence.record("control", maxi(_last_tick, 0), {"name": String(control.name), "position": [at.x, at.y]})


func _pointer(at: Vector2) -> void:
	var moved := InputEventMouseMotion.new()
	moved.position = at
	moved.global_position = at
	get_viewport().push_input(moved, true)


func _press(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = pressed
		get_viewport().push_input(event, true)


func _fail(reason: String) -> void:
	if _ending:
		return
	_ending = true
	set_physics_process(false)
	if _actuator != null:
		_actuator.release()
	_policy.close()
	if _run != null and _run._stage._view != null:
		_sample(_run._stage._view)
	var result := {"passed": false, "reason": reason, "tick": _last_tick}
	_evidence.record("result", _last_tick, result)
	_evidence.close()
	print("WP27_ENDURANCE_RESULT ", JSON.stringify(result))
	get_tree().quit(1)


static func _point(at: RealmSweep.Point) -> Vector2:
	return Vector2(at.x, at.y)
