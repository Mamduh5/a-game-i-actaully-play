extends Node2D
## ART-01 demonstration input. Ability events here are authored fixtures.

const Actor := preload("preview_actor.gd")
const STAGE := Rect2(48, 159, 720, 424)
const STUDY := Rect2(788, 159, 444, 424)
const GAME_ZOOM := 1.9 # SoloStarterRun._stage
const DETAIL_ZOOM := 10.4
const PAPER := Color("#efebe2")
const LIGHT := Color("#f8f5ed")
const DARK := Color("#b6ad9c")
const INK := Color("#322b25")
const MUTED := Color("#66594c")
const RULE := Color("#cabdaa")
const GOLD := Color("#7f693f")
const REEL_END := 18.20
const SHOTS := {
	"01-gameplay-idle.png": 1.02,
	"02-gameplay-walk.png": 2.38,
	"03-rear-walk.png": 3.76,
	"04-life-harvest.png": 7.60,
	"04b-life-harvest-motion.png": 7.92,
	"05-life-harvest-persistent.png": 9.03,
	"06-siphon-miss.png": 9.64,
	"07-siphon-formation.png": 10.55,
	"08-living-sheath.png": 11.62,
	"09-shedding.png": 14.78,
	"10-restoration.png": 15.62,
	"11-weapon-socket.png": 16.82,
	"12-dark-paper.png": 17.70,
}

var _rules := StarterCombatRules.new()
var _game := Actor.new()
var _study := Actor.new()
var _map := Node2D.new()
var _serif := SystemFont.new()
var _plain: Font
var _now := 0.0
var _stride := -1.0
var _heading := Vector2(1, 1).normalized()
var _ground := Vector2(-67, -14)
var _harvest_at := -100.0
var _harvest_pool := 0
var _shell_at := -100.0
var _shell_until := -1.0
var _shed_at := -100.0
var _miss_at := -100.0
var _witness_frames: Dictionary[int, bool] = {}
var _witness_both := false
var _witness_moved_during_harvest := false
var _witness_miss := false
var _witness_shed := false
var _witness_coalesced := false
var _witness_anchor := false
var _captured: Dictionary[String, bool] = {}
var _evidence := ""
var _recording := false
var _reel := false
var _attached := false
var _dark := false


func _ready() -> void:
	_plain = ThemeDB.fallback_font
	_serif.font_names = PackedStringArray(["Georgia", "Cambria"])
	_map.position = Vector2(408, 414)
	_map.scale = Vector2.ONE * GAME_ZOOM
	add_child(_map)
	_map.add_child(_game)
	_game.show_footprint = true
	var study_window := Control.new()
	study_window.position = STUDY.position
	study_window.size = STUDY.size
	study_window.clip_contents = true
	study_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(study_window)
	_study.position = Vector2(1010, 531) - STUDY.position
	_study.scale = Vector2.ONE * DETAIL_ZOOM
	study_window.add_child(_study)
	_button("Harvest  H", 48, 128, _register_harvest)
	_button("Siphon  J", 188, 122, _register_pulse.bind(true))
	_button("Shed  K", 322, 108, _release_sheath)
	_button("Sockets  F", 442, 128, _toggle_sockets)
	_button("Paper  L", 582, 116, _toggle_paper)
	_button("Replay  Space", 1059, 173, _start_reel)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--art01-evidence="):
			_evidence = argument.trim_prefix("--art01-evidence=").simplify_path()
	if not _evidence.is_empty():
		_recording = true
		_start_reel()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _recording:
		return
	if key.physical_keycode == KEY_SPACE:
		_start_reel()
		return
	if _reel:
		_reel = false
	match key.physical_keycode:
		KEY_H: _register_harvest()
		KEY_J: _register_pulse(true)
		KEY_K: _release_sheath()
		KEY_M: _register_pulse(false)
		KEY_F: _toggle_sockets()
		KEY_L: _toggle_paper()


func _process(delta: float) -> void:
	var before := _now
	_now += delta
	var direction := Vector2.ZERO
	if _reel:
		if not _recording and _direction_input() != Vector2.ZERO:
			_reel = false
		else:
			direction = _film(before, _now)
	else:
		direction = _direction_input()
		_ground = (_ground + direction * delta * 100.0).clamp(Vector2(-160, -52), Vector2(160, 65))
	if direction != Vector2.ZERO:
		_heading = direction.normalized()
		_stride = maxf(_stride, 0.0) + delta
	else:
		_stride = -1.0
	if _shell_until >= 0.0 and _now >= _shell_until:
		_release_sheath()
	var shell_age := _now - _shell_at if _shell_until >= 0.0 else -1.0
	var intake_age := _now - _harvest_at
	_game.position = _ground
	_game.present(_now, _heading, _stride, intake_age, _harvest_pool > 0, shell_age, _now - _shed_at, _attached)
	_study.present(_now, _heading, _stride, intake_age, _harvest_pool > 0, shell_age, _now - _shed_at, _attached)
	if _recording:
		_record_witnesses(intake_age, shell_age)
		_schedule_capture()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), PAPER)
	draw_rect(STAGE, DARK if _dark else LIGHT)
	draw_rect(STUDY, DARK if _dark else LIGHT)
	draw_rect(STAGE, RULE, false, 1)
	draw_rect(STUDY, RULE, false, 1)
	draw_line(Vector2(48, 118), Vector2(1232, 118), RULE, 1.0, true)
	_text(_serif, "The Undying", Vector2(46, 88), 61, INK)
	_text(_plain, "PERFECT VESSEL", Vector2(428, 84), 17, GOLD)
	_text(_plain, "ART-01   /   CHARACTER PREVIEW", Vector2(978, 83), 14, MUTED)
	_text(_plain, "Gameplay scale  ·  1.9× encounter zoom", Vector2(48, 146), 16, MUTED)
	_text(_plain, "Close inspection", Vector2(788, 146), 16, MUTED)
	_stage_marks()
	_text(_plain, _phase_caption(), Vector2(66, 190), 16, INK)
	_text(_plain, "Harvest  %d     /     Siphon  %d" % [_harvest_pool, _shell_pool()], Vector2(66, 543), 16, MUTED)
	if _attached:
		_text(_plain, "Near-hand socket", Vector2(807, 569), 14, INK)
	draw_line(Vector2(48, 591), Vector2(1232, 591), RULE, 1.0, true)
	_text(_plain, "WASD or arrows to move  ·  M to sample a missed pulse", Vector2(48, 690), 15, MUTED)
	_text(_plain, "Preview inputs", Vector2(1110, 690), 15, MUTED)


func _stage_marks() -> void:
	var track := Color(INK, 0.15)
	for point: Vector2 in [Vector2(67, 211), Vector2(747, 211), Vector2(67, 512), Vector2(747, 512)]:
		draw_line(point - Vector2(4, 0), point + Vector2(4, 0), track, 1.0, true)
		draw_line(point - Vector2(0, 4), point + Vector2(0, 4), track, 1.0, true)


func _text(font: Font, value: String, at: Vector2, size: int, color: Color) -> void:
	if font != null:
		draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


func _button(title: String, x: float, width: float, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.position = Vector2(x, 613)
	button.size = Vector2(width, 43)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_stylebox_override("normal", _button_style(LIGHT))
	button.add_theme_stylebox_override("hover", _button_style(Color("#e7dfce")))
	button.add_theme_stylebox_override("pressed", _button_style(Color("#dbcfb9")))
	button.pressed.connect(action)
	add_child(button)


func _button_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = RULE
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	return style


func _direction_input() -> Vector2:
	var east := Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
	var west := Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
	var south := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var north := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	return Vector2(float(east) - float(west), float(south) - float(north)).normalized()


func _register_harvest() -> void:
	var previous := _harvest_pool
	_harvest_pool = mini(_rules.harvest_cap, _harvest_pool + _rules.harvest_per_kill)
	if _harvest_pool > previous and _now - _harvest_at >= Actor.HARVEST_SECONDS:
		_harvest_at = _now


func _register_pulse(eligible: bool) -> void:
	if not eligible:
		_miss_at = _now
	elif _shell_until < 0.0:
		_shell_at = _now
		_shell_until = _now + float(_rules.siphon_lifetime) / 60.0
		_shed_at = -100.0


func _release_sheath() -> void:
	if _shell_until >= 0.0:
		_shed_at = _now
		_shell_until = -1.0


func _shell_pool() -> int:
	if _shell_until < 0.0:
		return 0
	var decay := floori((_now - _shell_at) * 60.0 / float(_rules.siphon_decay_interval))
	return maxi(0, 24 - decay)


func _phase_caption() -> String:
	if _attached:
		return "Attachment view  /  Weapon-independent sprite"
	if _now - _shed_at < Actor.SHED_SECONDS:
		return "Siphon Pulse  /  Outer vessel shedding"
	if _shell_until >= 0.0:
		if _now - _shell_at < Actor.FORM_SECONDS:
			return "Siphon Pulse  /  Second body forming"
		return "Siphon Pulse  /  Living sheath"
	if _now - _harvest_at < Actor.HARVEST_SECONDS:
		return "Life Harvest  /  Intake opens and reseals"
	if _now - _miss_at < 1.2:
		return "Siphon Pulse  /  No eligible damage"
	if _harvest_pool > 0:
		return "Life Harvest  /  Persistent protection"
	return "Pristine form"


func _toggle_sockets() -> void:
	_attached = not _attached


func _toggle_paper() -> void:
	_dark = not _dark


func _start_reel() -> void:
	_reel = true
	_now = 0.0
	_stride = -1.0
	_ground = Vector2(-67, -14)
	_heading = Vector2(1, 1).normalized()
	_harvest_at = -100.0
	_harvest_pool = 0
	_shell_at = -100.0
	_shell_until = -1.0
	_shed_at = -100.0
	_miss_at = -100.0
	_attached = false
	_dark = false


func _film(before: float, at: float) -> Vector2:
	if before < 7.20 and at >= 7.20:
		_register_harvest()
	if before < 7.47 and at >= 7.47:
		var started := _harvest_at
		_register_harvest()
		_witness_coalesced = started == _harvest_at and _harvest_pool == _rules.harvest_per_kill * 2
	if before < 9.40 and at >= 9.40:
		_register_pulse(false)
		_witness_miss = _shell_pool() == 0 and _shell_until < 0.0
	if before < 10.40 and at >= 10.40:
		_register_pulse(true)
	_attached = at >= 16.32 and at < 17.30
	_dark = at >= 17.30

	if at < 1.33:
		return Vector2.ZERO
	if at < 3.08:
		return _travel(at, 1.33, 3.08, Vector2(-67, -14), Vector2(39, 45))
	if at < 4.76:
		return _travel(at, 3.08, 4.76, Vector2(39, 45), Vector2(114, -31))
	if at < 6.33:
		return _travel(at, 4.76, 6.33, Vector2(114, -31), Vector2(-53, -31))
	if at < 7.68:
		_heading = Vector2(1, 1).normalized()
		return Vector2.ZERO
	if at < 8.18:
		return _travel(at, 7.68, 8.18, Vector2(-53, -31), Vector2(-1, 8))
	if at >= 12.20 and at < 13.65:
		return _travel(at, 12.20, 13.65, Vector2(-1, 8), Vector2(-69, -39))
	if at >= 13.65:
		_heading = Vector2(1, 1).normalized()
	if at >= 16.50 and at < 17.24:
		return _travel(at, 16.50, 17.24, Vector2(-69, -39), Vector2(-9, -3))
	if at >= REEL_END and not _recording:
		_reel = false
	return Vector2.ZERO


func _travel(at: float, start: float, end: float, from: Vector2, to: Vector2) -> Vector2:
	_ground = from.lerp(to, clampf((at - start) / (end - start), 0.0, 1.0))
	return to - from


func _record_witnesses(intake_age: float, shell_age: float) -> void:
	var walking := _stride >= 0.0
	if walking:
		_witness_frames[_game.frame_index()] = true
	_witness_moved_during_harvest = _witness_moved_during_harvest or (walking and intake_age < Actor.HARVEST_SECONDS)
	_witness_both = _witness_both or (_harvest_pool > 0 and shell_age >= Actor.FORM_SECONDS)
	_witness_shed = _witness_shed or (_shell_pool() == 0 and _now - _shed_at < Actor.SHED_SECONDS)
	if _attached:
		_witness_anchor = _game.attachment_position().is_equal_approx(_study.attachment_position())


func _schedule_capture() -> void:
	for path: String in SHOTS:
		if _now >= float(SHOTS[path]) and not _captured.has(path):
			_captured[path] = true
			RenderingServer.frame_post_draw.connect(_save_frame.bind(path), CONNECT_ONE_SHOT)
	if _now >= REEL_END:
		var passed := (_witness_frames.size() == 4 and _witness_both and _witness_moved_during_harvest
			and _witness_miss and _witness_shed and _witness_coalesced and _witness_anchor
			and _captured.size() == SHOTS.size())
		print("ART01 ", JSON.stringify({"walk_frames": _witness_frames.size(), "both_barriers": _witness_both,
			"intake_while_walking": _witness_moved_during_harvest, "miss_has_no_shell": _witness_miss,
			"shedding_after_expiry": _witness_shed, "rapid_intakes_coalesced": _witness_coalesced,
			"socket_matches_at_both_zooms": _witness_anchor, "captures": _captured.size(), "passed": passed}))
		get_tree().quit(0 if passed else 1)


func _save_frame(path: String) -> void:
	var result := get_viewport().get_texture().get_image().save_png(_evidence.path_join(path))
	if result != OK:
		push_error("ART-01 capture failed: %s" % path)
		get_tree().quit(1)
