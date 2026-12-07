extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Observe each recipient's clock through the normal private-room viewport.

const GUEST_CLOCK_READ := "guest-clock-read"


func _play_and_choose(label: String) -> bool:
	return _check_recipient_clock(label, "opening") and await super._play_and_choose(label)


func _after_host_play(_authority: StarterEncounter) -> bool:
	if not await _until(func() -> bool:
		return _play._view.tick >= 60 and FileAccess.file_exists(_folder.path_join(GUEST_CLOCK_READ)), 5500):
		return false
	return _check_recipient_clock("host", "live") and await _capture("host-clock.png")


func _before_guest_exit() -> bool:
	if not await _until(func() -> bool:
		var scope := _play._movement.confirmed_scope()
		return _play._view.tick >= 60 and scope != null and scope.state.acknowledged > 0, 5000):
		return false
	return (_check_recipient_clock("guest", "live") and await _capture("guest-clock.png")
		and _write(GUEST_CLOCK_READ, "ready"))


func _check_recipient_clock(label: String, phase: String) -> bool:
	var view := _play._view
	var clock := _play._run_clock
	@warning_ignore("integer_division")
	var seconds := view.tick / 60
	@warning_ignore("integer_division")
	var expected := "Run time %d:%02d" % [seconds / 60, seconds % 60]
	var passed := (clock._tick == view.tick and clock._time_label.text == expected
		and clock._time_label.is_visible_in_tree() and not clock._tier_label.visible
		and clock.mouse_filter == Control.MOUSE_FILTER_IGNORE and clock._notice.is_stopped())
	print("WP27_CLOCK_ROOM ", JSON.stringify({"passed": passed, "role": label, "phase": phase, "tick": view.tick,
		"clock_tick": clock._tick, "clock": clock._time_label.text}))
	return passed
