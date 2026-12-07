extends GutTest


func test_closed_clock_starts_and_counts_down_the_world_tiers() -> void:
	var clock := RunClockDisplay.new()
	add_child_autofree(clock)
	clock.present(89_999, WorldTopology.OVERWORLD, true)
	assert_eq(clock._time_label.text, "Run time 24:59")
	assert_false(clock._tier_label.visible)
	assert_true(clock._notice.is_stopped())
	assert_eq(clock._chime.bus, &"Effects")
	assert_gte(AudioServer.get_bus_index(&"Effects"), 1)

	clock.present(90_000, WorldTopology.OVERWORLD, true)
	assert_eq(clock._time_label.text, "Run time 25:00")
	assert_eq(clock._tier_label.text, "Collapse tier 1 · Next 2:00")
	assert_false(clock._notice.is_stopped())
	assert_eq(clock._tier_label.get_theme_color("font_color"), RunClockDisplay.NOTICE_COLOR)
	clock._notice.stop()
	clock._normal_tier_label()
	clock.present(90_000, WorldTopology.OVERWORLD, true)
	clock.present(89_999, WorldTopology.OVERWORLD, true)
	assert_eq(clock._tier_label.text, "Collapse tier 1 · Next 2:00")
	assert_true(clock._notice.is_stopped(), "Repeated or older views must not replay the cue.")
	assert_false(clock._tier_label.has_theme_color_override("font_color"))

	clock.present(97_199, WorldTopology.OVERWORLD, true)
	assert_eq(clock._tier_label.text, "Collapse tier 1 · Next 0:01")
	clock.present(97_200, WorldTopology.OVERWORLD, true)
	assert_eq(clock._time_label.text, "Run time 27:00")
	assert_eq(clock._tier_label.text, "Collapse tier 2 · Next 2:00")
	assert_false(clock._notice.is_stopped())


func test_late_view_only_notices_future_tiers_and_final_entry_clears_the_cue() -> void:
	var clock := RunClockDisplay.new()
	add_child_autofree(clock)
	clock.present(104_400, WorldTopology.OVERWORLD, true)
	assert_eq(clock._tier_label.text, "Collapse tier 3 · Next 2:00")
	assert_true(clock._notice.is_stopped())

	clock.present(118_800, WorldTopology.OVERWORLD, true)
	assert_eq(clock._tier_label.text, "Collapse tier 5 · Next 2:00")
	assert_false(clock._notice.is_stopped())
	clock.present(118_800, RunSetup.FINAL_REALM, true)
	clock.present(118_799, WorldTopology.OVERWORLD, true)
	assert_eq(clock._time_label.text, "Run time 33:00")
	assert_false(clock._tier_label.visible)
	assert_true(clock._notice.is_stopped())
	assert_false(clock._chime.playing)

	clock.present(126_001, WorldTopology.OVERWORLD, false)
	assert_eq(clock._time_label.text, "Run time 35:00")
	assert_false(clock._tier_label.visible)
	assert_true(clock._notice.is_stopped())
