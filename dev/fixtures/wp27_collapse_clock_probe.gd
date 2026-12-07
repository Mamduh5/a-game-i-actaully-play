extends "res://dev/fixtures/wp25_live_normal_gateway_probe.gd"
## Reuse the ordinary movement and interaction route with a staged clock.

const Pilot := preload("res://dev/fixtures/c27_wildborn_pounce_probe.gd")

var _effects_capture: AudioEffectCapture


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		var effects := AudioServer.get_bus_index(&"Effects")
		if effects < 0:
			_fail("Effects bus")
			return
		_effects_capture = AudioEffectCapture.new()
		_effects_capture.buffer_length = 8.0
		AudioServer.add_bus_effect(effects, _effects_capture)
	super._ready()


func _stage_collapse_clock(tick: int) -> bool:
	if _effects_capture != null:
		_effects_capture.clear_buffer()
	return super._stage_collapse_clock(tick)


func _capture(filename: String) -> void:
	var clock := _run._run_clock
	if filename == "collapse.png":
		_check("reveal", clock, clock._tick == 90_000 and clock._time_label.text == "Run time 25:00"
			and clock._tier_label.visible and clock._tier_label.text == "Collapse tier 1 · Next 2:00"
			and not clock._notice.is_stopped()
			and clock._tier_label.get_theme_color("font_color") == RunClockDisplay.NOTICE_COLOR)
	elif filename == "preparation.png":
		_check("arrival", clock, clock._time_label.text.begins_with("Run time 25:")
			and not clock._tier_label.visible and clock._notice.is_stopped() and not clock._chime.playing)
		if _effects_capture != null:
			_capture_mixed_cue()
	await super._capture(filename)
	if filename == "collapse.png" and _effects_capture != null:
		await _wait_for_steady(clock)
		_check("steady", clock, clock._tier_label.visible and clock._notice.is_stopped()
			and not clock._chime.playing and not clock._tier_label.has_theme_color_override("font_color")
			and clock._tier_label.text.begins_with("Collapse tier 1 · Next "))
		await super._capture("tier-steady.png")


func _wait_for_steady(clock: RunClockDisplay) -> void:
	var origin := _position()
	var deadline := Time.get_ticks_msec() + ceili((RunClockDisplay.NOTICE_SECONDS + 0.25) * 1000.0)
	var last_move := -4
	while not clock._notice.is_stopped() and Time.get_ticks_msec() < deadline:
		await get_tree().physics_frame
		var view := _run.authority.view_for(PLAYER)
		if view == null or view.defeated or view.gateway == null:
			return
		var at := _point(view.player.at)
		if view.tick - last_move >= 4 and Pilot._threat_horizon(view, at) > view.tick:
			var goal := Pilot._escape(_run, view, at, origin)
			_move(_run, goal)
			last_move = view.tick
	# The next interaction must still test the far side of the gate's reach.
	if _position().distance_to(origin) > 0.15:
		_captures_ok = await _walk_to(origin) and _captures_ok


func _check(phase: String, clock: RunClockDisplay, passed: bool) -> void:
	_captures_ok = _captures_ok and passed
	print("WP27_CLOCK_SOLO ", JSON.stringify({"passed": passed, "phase": phase, "tick": clock._tick,
		"clock": clock._time_label.text, "tier": clock._tier_label.text if clock._tier_label.visible else "",
		"notice": not clock._notice.is_stopped(), "playing": clock._chime.playing}))


func _capture_mixed_cue() -> void:
	var frames := _effects_capture.get_buffer(_effects_capture.get_frames_available())
	var samples := PackedByteArray()
	samples.resize(frames.size() * 4)
	var peak := 0.0
	var stereo_delta := 0.0
	for index: int in frames.size():
		var frame := frames[index]
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
		stereo_delta = maxf(stereo_delta, absf(frame.x - frame.y))
		samples.encode_s16(index * 4, roundi(clampf(frame.x, -1.0, 1.0) * 32_767.0))
		samples.encode_s16(index * 4 + 2, roundi(clampf(frame.y, -1.0, 1.0) * 32_767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = int(AudioServer.get_mix_rate())
	stream.stereo = true
	stream.data = samples
	var passed := (peak > 0.01 and peak < 0.35 and stereo_delta < 0.0001
		and stream.save_to_wav(_capture_dir.path_join("collapse-effects.wav")) == OK)
	_captures_ok = _captures_ok and passed
	print("WP27_CLOCK_AUDIO ", JSON.stringify({"passed": passed, "bus": "Effects", "frames": frames.size(),
		"rate": stream.mix_rate, "peak": peak, "stereo_delta": stereo_delta}))
