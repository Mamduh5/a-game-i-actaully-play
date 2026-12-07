extends "res://dev/fixtures/wp23_shared_play_probe.gd"
## Observe each recipient's clock through the normal private-room viewport.


func _play_and_choose(label: String) -> bool:
	var view := _play._view
	var clock := _play._run_clock
	@warning_ignore("integer_division")
	var seconds := view.tick / 60
	@warning_ignore("integer_division")
	var expected := "Run time %d:%02d" % [seconds / 60, seconds % 60]
	var passed := (clock._tick == view.tick and clock._time_label.text == expected
		and clock._time_label.is_visible_in_tree() and not clock._tier_label.visible
		and clock.mouse_filter == Control.MOUSE_FILTER_IGNORE and clock._notice.is_stopped())
	print("WP27_CLOCK_ROOM ", JSON.stringify({"passed": passed, "role": label, "tick": view.tick,
		"clock_tick": clock._tick, "clock": clock._time_label.text}))
	return passed and await super._play_and_choose(label)
