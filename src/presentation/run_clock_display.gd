class_name RunClockDisplay
extends VBoxContainer
## A recipient's closed clock. Cue duration is local presentation time.

const NOTICE_SECONDS := 2.0
const NOTICE_COLOR := Color("#f3c58b")
const CUE_RATE := 24_000
const CUE_FRAMES := 14_400

var _time_label: Label
var _tier_label: Label
var _notice: Timer
var _chime: AudioStreamPlayer
var _tick := -1
var _tier: int
var _world_active := false


func _ready() -> void:
	position = Vector2(410, 30)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	_time_label = Label.new()
	_tier_label = Label.new()
	for label: Label in [_time_label, _tier_label]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 18)
		add_child(label)
	_tier_label.hide()
	_notice = Timer.new()
	_notice.one_shot = true
	_notice.ignore_time_scale = true
	_notice.timeout.connect(_normal_tier_label)
	add_child(_notice)
	_chime = AudioStreamPlayer.new()
	_chime.bus = &"Effects"
	_chime.stream = _make_chime()
	add_child(_chime)


func present(tick: int, realm: StringName, active: bool) -> void:
	if tick < 0 or tick < _tick:
		return
	var world := active and realm != RunSetup.FINAL_REALM
	var tier := RunParty.collapse_tier_at(tick) if world else 0
	if world and _world_active and tier > _tier:
		_notice.start(NOTICE_SECONDS)
		_chime.play()
		_tier_label.add_theme_color_override("font_color", NOTICE_COLOR)
	elif _world_active and not world:
		end_escalation()
	_tick = tick
	_tier = tier
	_world_active = world
	@warning_ignore("integer_division")
	var elapsed := _as_minutes(tick / RunParty.LOGICAL_HZ)
	_time_label.text = "Run time %s" % elapsed
	_tier_label.visible = tier > 0
	if tier > 0:
		_show_tier()


func end_escalation() -> void:
	_world_active = false
	_notice.stop()
	_chime.stop()
	_tier_label.remove_theme_color_override("font_color")
	_tier_label.hide()


func _normal_tier_label() -> void:
	_tier_label.remove_theme_color_override("font_color")
	_show_tier()


func _show_tier() -> void:
	var remaining := RunParty.ticks_until_collapse_tier(_tick)
	@warning_ignore("integer_division")
	var countdown := _as_minutes(1 + (remaining - 1) / RunParty.LOGICAL_HZ)
	var title := "Collapse tier %d" % _tier
	if not _notice.is_stopped():
		title += " begins"
	_tier_label.text = "%s\nNext tier in %s" % [title, countdown]


static func _as_minutes(seconds: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [seconds / 60, seconds % 60]


## Original two-note, non-spatial cue. The damped harmonics give each note a
## short strike and a soft tail, using the Effects bus for the player mix.
static func _make_chime() -> AudioStreamWAV:
	var samples := PackedByteArray()
	samples.resize(CUE_FRAMES * 2)
	for frame: int in CUE_FRAMES:
		var seconds := float(frame) / float(CUE_RATE)
		var fade := clampf((0.60 - seconds) * 25.0, 0.0, 1.0)
		var signal_level := _bell(seconds, 220.0) + 0.75 * _bell(seconds - 0.16, 164.81)
		samples.encode_s16(frame * 2, roundi(4_200.0 * fade * signal_level))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = CUE_RATE
	stream.data = samples
	return stream


static func _bell(seconds: float, frequency: float) -> float:
	if seconds < 0.0:
		return 0.0
	var phase := TAU * frequency * seconds
	var envelope := minf(seconds / 0.009, 1.0) * exp(-15.0 * seconds)
	return (sin(phase) + 0.28 * sin(phase * 2.83)) * envelope
