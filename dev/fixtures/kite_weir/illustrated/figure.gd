extends Node3D
## Articulated, layered silhouettes in one depth-tested mesh per figure.
## Artwork coordinates are local to a joint. The polygons are the editable master.

const Keys := preload("poses.gd")
const COLORS := [
	["22202e", "672b43", "ad463f", "e88a53", "3c253d", "f7cf91"],
	["182d35", "286c6b", "aed4bb", "f8e3a7", "1d424b", "e9a65c"],
	["241a38", "4c326b", "8857a6", "d3a9d1", "342549", "e8d7f1"],
	["271e3a", "473657", "915378", "d5907f", "42304e", "ffb568"],
]
const LENGTHS := [
	Vector4(0.43, 0.43, 0.30, 0.28), Vector4(0.37, 0.49, 0.33, 0.31),
	Vector4(0.40, 0.40, 0.24, 0.35), Vector4(0.29, 0.44, 0.18, 0.27),
]
const GAIT_HZ := [1.71, 2.32, 1.19, 1.85]
const IDLE_HZ := [0.37, 0.52, 0.31, 0.46]

var kind := 0
var weapon := -1
var strike_tick := -1000
var release_tick := -1000
var ready_tick := -1000
var ability_tick := -1000
var hit_tick := -1000
var hurt_started := -1.0
var guard := Vector2.ZERO
var _guard_amount := 0.0
var _last_hit_tick := -1000
var death_age := 0.0
var alternate := false
var attack_heading := Vector2.RIGHT
var _facing := Vector2(0.72, 0.42)
var _clock := 0.0
var _gait := 0.0
var _pace := 0.0
var _vertices := PackedVector3Array()
var _pigments := PackedColorArray()
var _mesh := ArrayMesh.new()
var _triangulations: Dictionary = {}
var _ink := StandardMaterial3D.new()
var _poly_order := 0.0
var _body_vertices := 0
var _local_x := 1.0
var _light := Color.WHITE
var _alpha := 1.0
var _colors: Array[Color] = []


func _ready() -> void:
	var model := MeshInstance3D.new()
	model.mesh = _mesh
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ink.vertex_color_use_as_albedo = true
	_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	model.material_override = _ink
	add_child(model)


func reset(figure_kind: int, weapon_kind: int) -> void:
	kind = figure_kind
	weapon = weapon_kind
	strike_tick = -1000
	release_tick = -1000
	ready_tick = -1000
	ability_tick = -1000
	hit_tick = -1000
	hurt_started = -1.0
	guard = Vector2.ZERO
	_guard_amount = 0.0
	_last_hit_tick = -1000
	death_age = 0.0
	alternate = false
	_facing = Vector2(0.72, 0.42)
	_clock = 0.0
	_gait = 0.0
	_pace = 0.0
	_colors.clear()
	for pigment: String in COLORS[kind]:
		_colors.append(Color.html(pigment))


func play(tick: int, delta: float, night: float, direction: Vector2, moving: bool, defeated: bool,
		vault: float = -1.0, ward: bool = false, resonance: float = 0.0, ability_heading: Vector2 = Vector2.ZERO,
		tick_fraction: float = 0.0) -> void:
	if _colors.is_empty():
		return
	_clock += delta
	_pace = move_toward(_pace, float(moving), delta * (11.0 if moving else 7.5))
	_gait += delta * lerpf(0.28, 1.0, _pace) * GAIT_HZ[kind]
	var since_hit := float(tick - hit_tick) + tick_fraction
	if hit_tick > _last_hit_tick:
		hurt_started = 0.0
		_last_hit_tick = hit_tick
	if hurt_started >= 0.0:
		hurt_started += delta
	if since_hit > 12.0:
		hurt_started = -1.0
	if defeated:
		death_age += delta
	var base := Keys.loop(Keys.REST[kind], _clock * IDLE_HZ[kind])
	var walk := Keys.loop(Keys.GAIT[kind], _gait)
	var pose := base if defeated else Keys.blend(base, walk, smoothstep(0.05, 0.92, _pace))
	var facing := direction
	_guard_amount = move_toward(_guard_amount, float(guard.length_squared() > 0.1), delta * 8.0)
	if not defeated and kind < 3 and weapon >= 0 and _guard_amount > 0.0:
		var loading: Array = Keys.ARMS[weapon][0]
		for joint: int in range(6, 12):
			pose[joint] = lerpf(pose[joint], float(loading[joint]), _guard_amount * (0.68 if weapon == 1 else 0.47))
		facing = facing.lerp(guard, _guard_amount * (0.86 if not moving else 0.44))
	var release := float(tick - release_tick) + tick_fraction
	var motion := 0.0
	var length_ticks := 14.0 if weapon == 0 else 18.0
	if kind == 3:
		length_ticks = 13.0
	var prepping := tick >= ready_tick and tick < release_tick
	if not defeated and (prepping or (release >= 0.0 and release < length_ticks)):
		var action: Array = Keys.ARMS[3 if kind == 3 else weapon]
		var prep := clampf((tick + tick_fraction - ready_tick) / maxf(1.0, release_tick - ready_tick), 0.0, 1.0)
		var attack_phase := lerpf(0.0, 0.29, prep) if prepping else lerpf(0.34, 1.0, release / length_ticks)
		var swing := Keys.action(action, attack_phase, [0.0, 0.34, 0.61, 1.0])
		if alternate:
			# Offset the free arm and legs on alternating repeats. Grip stays registered.
			swing[2] -= 11.0
			swing[4] += 13.0
			swing[6] -= 18.0
			swing[10] += 7.0
		var weight := (0.55 + prep * 0.45) if prepping else 1.0 - smoothstep(0.57, 1.0, release / length_ticks)
		pose = Keys.blend(pose, swing, weight)
		facing = attack_heading
		motion = weight
	var age := float(tick - ability_tick) + tick_fraction
	if not defeated and kind < 3 and (vault >= 0.0 or (age >= 0.0 and age < 22.0)):
		var phase := vault if vault >= 0.0 else age / 22.0
		var gesture := Keys.action(Keys.ABILITY[kind], phase, [0.0, 0.27, 0.61, 1.0])
		pose = Keys.blend(pose, gesture, 1.0 - smoothstep(0.74, 1.0, phase) * 0.62)
		if ability_heading.length_squared() > 0.04:
			facing = ability_heading
	if not defeated and hurt_started >= 0.0 and hurt_started < 0.20:
		var flinch := Keys.action(Keys.HURT[kind], hurt_started / 0.20, [0.0, 1.0])
		pose = Keys.blend(pose, flinch, 1.0 - smoothstep(0.02, 0.20, hurt_started))
	if defeated:
		var fall := Keys.action(Keys.FALL[kind], death_age / 0.55, [0.0, 0.52, 1.0])
		pose = Keys.blend(pose, fall, smoothstep(0.0, 0.14, death_age))
	_facing = _facing.lerp(facing, minf(1.0, delta * 18.0)) if delta > 0.0 else facing
	_alpha = 1.0 - smoothstep(0.65, 1.10, death_age)
	visible = _alpha > 0.005
	if not visible:
		return
	var bruise := 0.33 * (1.0 - smoothstep(0.0, 7.0, since_hit))
	_light = Color.WHITE.lerp(Color("#aeb7df"), night * 0.55).lerp(Color("#ff9992"), bruise)
	_local_x = (-1.0 if _facing.x < -0.06 else 1.0) * 0.78
	_draw(pose, motion, vault, ward, resonance, minf(absf(_facing.y), 1.0), _facing.y < -0.54)


func _draw(pose: PackedFloat32Array, action: float, vault: float, ward: bool,
		resonance: float, foreshorten: float, rear: bool) -> void:
	_vertices.clear()
	_pigments.clear()
	_poly_order = 0.0
	var proportions: Vector4 = LENGTHS[kind]
	var rise := 0.0 if vault < 0.0 else sin(vault * PI) * 0.43
	var hip := Vector2(0.0, (0.84 if kind != 3 else 0.78) - pose[1] * 0.01 + rise)
	var lean := deg_to_rad(pose[0])
	var chest := hip + Vector2(0.0, 0.43 if kind != 3 else 0.32).rotated(lean)
	var shoulder := chest + Vector2(0.025, 0.036).rotated(lean)
	var width := lerpf(0.115, 0.21, foreshorten)
	var near_hip := hip + Vector2(width * 0.54, -0.02)
	var far_hip := hip + Vector2(-width * 0.42, 0.018)
	var near_shoulder := shoulder + Vector2(width, -0.065).rotated(lean)
	var far_shoulder := shoulder + Vector2(-width, 0.005).rotated(lean)
	var near_elbow := near_shoulder + _down(pose[8], proportions.z)
	var far_elbow := far_shoulder + _down(pose[6], proportions.z * 0.95)
	var grip := near_elbow + _down(pose[8] + pose[9], proportions.w)
	var far_hand := far_elbow + _down(pose[6] + pose[7], proportions.w)
	var neck := chest + Vector2(0.015, 0.105 if kind != 3 else 0.045).rotated(lean)
	var head_tilt := deg_to_rad(pose[10] * 0.65 + pose[0] * 0.27)
	var after_wave := deg_to_rad(pose[11] + sin(_clock * (5.4 if kind == 1 else 3.1)) * 6.0)
	if kind != 2:
		_leg(far_hip, pose[4], pose[5], proportions, true, rise)
		_limb(far_shoulder, far_elbow, far_hand, true)
	else:
		_wraith_folds(hip, shoulder, lean, after_wave, resonance)
	if kind == 0:
		_hair(neck, after_wave, rear)
	if kind == 3:
		_watcher_tail(hip, after_wave)
	_torso(hip, lean, rear, foreshorten)
	if kind != 2:
		_leg(near_hip, pose[2], pose[3], proportions, false, rise)
	_head(neck, head_tilt, rear)
	if kind != 2:
		_limb(near_shoulder, near_elbow, grip, false)
	else:
		_fold_grip(near_shoulder, near_elbow, grip, lean)
	_body_vertices = _vertices.size()
	if weapon >= 0:
		_weapon(grip, far_hand, action)
	if ward and kind == 0:
		for side: float in [-1.0, 1.0]:
			_layer(chest + Vector2(side * 0.26, -0.18), side * 0.48, Vector2(0.58, 0.64), 5,
				[0.0,0.32, 0.033,0.21, 0.055,0.03, 0.006,-0.11, 0.018,0.09])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_COLOR] = _pigments
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _torso(hip: Vector2, lean: float, rear: bool, depth: float) -> void:
	var broad := lerpf(0.88, 1.12, depth)
	var scale_at := Vector2(broad, 1.0)
	match kind:
		0:
			_layer(hip, lean, scale_at, 0, [-0.23,0.33,-0.13,0.54,0.14,0.52,0.25,0.38,0.16,0.12,0.18,-0.10,0.10,-0.22,-0.01,-0.11,-0.16,-0.18,-0.18,0.09])
			_layer(hip, lean, scale_at, 1, [-0.20,0.35,-0.12,0.51,0.12,0.49,0.21,0.38,0.12,0.13,0.15,-0.13,0.08,-0.17,0.01,-0.065,-0.13,-0.14,-0.15,0.14])
			_layer(hip, lean, scale_at, 2, [-0.16,0.40,-0.105,0.49,0.025,0.49,0.11,0.37,0.055,0.27,-0.095,0.15,-0.10,0.28])
			_layer(hip, lean, scale_at, 3, [-0.12,0.48,-0.079,0.49,-0.057,0.38,-0.082,0.27,-0.114,0.36])
			_layer(hip, lean, scale_at, 4, [-0.152,0.14,0.137,0.14,0.145,0.088,-0.151,0.071])
			if not rear:
				_layer(hip, lean, scale_at, 5, [0.046,0.38,0.098,0.32,0.062,0.25,0.034,0.31])
		1:
			_layer(hip, lean, scale_at, 0, [-0.25,0.37,-0.14,0.59,0.11,0.56,0.25,0.37,0.12,0.26,0.08,0.11,0.16,0.00,0.02,-0.10,-0.13,0.01,-0.08,0.13,-0.12,0.27])
			_layer(hip, lean, scale_at, 2, [-0.21,0.40,-0.13,0.55,0.10,0.52,0.21,0.39,0.085,0.29,-0.03,0.31,-0.055,0.39])
			_layer(hip, lean, scale_at, 3, [-0.19,0.43,-0.13,0.54,0.10,0.50,0.07,0.461,-0.062,0.48])
			_layer(hip, lean, scale_at, 1, [-0.055,0.28,0.08,0.28,0.065,0.10,0.128,0.012,0.020,-0.063,-0.092,0.013,-0.04,0.114])
			for band: int in 3:
				var y := float(band) * 0.076 + 0.075
				_layer(hip, lean, scale_at, 2, [-0.088,y,-0.033,y+0.029,0.094,y+0.035,0.081,y+0.004,-0.023,y-0.017])
			_layer(hip, lean, scale_at, 5, [0.037,0.40,0.077,0.43,0.118,0.385,0.07,0.353])
		2:
			_layer(hip, lean, scale_at, 0, [-0.29,0.18,-0.33,0.41,-0.21,0.59,0.082,0.57,0.24,0.68,0.14,0.44,0.33,0.29,0.16,0.21,0.26,-0.06,-0.10,0.03,-0.23,-0.10])
			_layer(hip, lean, scale_at, 1, [-0.25,0.19,-0.29,0.42,-0.18,0.55,0.044,0.51,0.19,0.61,0.09,0.43,0.27,0.30,0.08,0.24,0.17,0.02,-0.10,0.14,-0.18,-0.03])
			_layer(hip, lean, scale_at, 2, [-0.22,0.42,-0.17,0.54,0.054,0.49,0.182,0.59,0.091,0.445,-0.06,0.37,0.076,0.29,-0.106,0.28,-0.21,0.09,-0.15,0.33])
			_layer(hip, lean, scale_at, 3, [-0.21,0.465,-0.17,0.528,0.034,0.5,0.124,0.539,0.05,0.469,-0.091,0.435,-0.138,0.363])
		3:
			_layer(hip, lean, scale_at, 0, [-0.32,0.14,-0.28,0.39,-0.076,0.52,0.19,0.54,0.32,0.38,0.24,0.07,0.107,-0.088,-0.17,-0.044])
			_layer(hip, lean, scale_at, 1, [-0.29,0.16,-0.23,0.39,-0.055,0.48,0.179,0.51,0.272,0.373,0.195,0.06,-0.10,-0.008])
			_layer(hip, lean, scale_at, 2, [-0.29,0.37,-0.17,0.47,0.04,0.49,0.242,0.40,0.17,0.30,-0.01,0.33,-0.24,0.23])
			_layer(hip, lean, scale_at, 3, [-0.26,0.38,-0.15,0.459,0.053,0.474,0.184,0.421,0.076,0.429,-0.13,0.384,-0.225,0.27])


func _head(neck: Vector2, tilt: float, rear: bool) -> void:
	match kind:
		0:
			_layer(neck, tilt, Vector2.ONE, 0, [-0.12,-0.028,-0.146,0.146,-0.056,0.282,0.079,0.275,0.15,0.17,0.121,0.036,0.046,0.017,-0.009,-0.058])
			if not rear:
				_layer(neck, tilt, Vector2.ONE, 3, [-0.056,0.159,0.057,0.242,0.112,0.186,0.112,0.142,0.147,0.112,0.108,0.091,0.083,0.032,0.012,0.045,-0.037,0.09])
				_layer(neck, tilt, Vector2.ONE, 5, [0.03,0.174,0.101,0.163,0.098,0.137,0.054,0.145])
			_layer(neck, tilt, Vector2.ONE, 2, [-0.124,0.137,-0.063,0.262,0.08,0.261,0.033,0.223,-0.035,0.184,-0.072,0.085,-0.09,0.157])
		1:
			_layer(neck, tilt, Vector2.ONE, 0, [-0.121,0.057,-0.102,0.213,0.022,0.29,0.172,0.133,0.186,0.094,0.05,0.084,-0.057,0.009])
			_layer(neck, tilt, Vector2.ONE, 2, [-0.098,0.088,-0.087,0.195,0.023,0.26,0.154,0.132,0.065,0.126,-0.036,0.054])
			_layer(neck, tilt, Vector2.ONE, 3, [-0.083,0.173,0.023,0.26,0.129,0.155,0.029,0.186,-0.078,0.136])
			if not rear:
				_layer(neck, tilt, Vector2.ONE, 4, [-0.019,0.145,0.144,0.136,0.093,0.116,0.003,0.107])
		2:
			_layer(neck, tilt, Vector2.ONE, 0, [-0.16,0.03,-0.14,0.188,0.003,0.292,0.222,0.254,0.121,0.182,0.105,0.073,0.206,-0.06,0.065,-0.012,-0.045,0.089])
			_layer(neck, tilt, Vector2.ONE, 2, [-0.142,0.109,-0.108,0.205,0.01,0.271,0.189,0.248,0.096,0.195,0.044,0.188,0.06,0.107,0.132,0.046,0.011,0.066,-0.073,0.123])
			_layer(neck, tilt, Vector2.ONE, 3, [-0.119,0.159,-0.089,0.215,0.012,0.266,0.164,0.248,0.044,0.228,-0.039,0.198,-0.062,0.133])
			if not rear:
				_layer(neck, tilt, Vector2.ONE, 5, [0.049,0.154,0.083,0.17,0.078,0.117,0.047,0.094])
		3:
			_layer(neck, tilt, Vector2.ONE, 0, [-0.10,0.047,-0.094,0.24,0.035,0.37,0.21,0.333,0.247,0.243,0.394,0.126,0.387,0.028,0.338,-0.036,0.324,0.058,0.185,0.092,0.114,0.022])
			_layer(neck, tilt, Vector2.ONE, 2, [-0.066,0.153,-0.055,0.242,0.038,0.339,0.187,0.312,0.219,0.241,0.375,0.118,0.36,0.065,0.33,0.092,0.179,0.129,0.086,0.077])
			_layer(neck, tilt, Vector2.ONE, 3, [-0.049,0.24,0.031,0.325,0.183,0.298,0.205,0.236,0.133,0.264,0.031,0.272,-0.013,0.195])
			_layer(neck, tilt, Vector2.ONE, 5, [0.108,0.224,0.202,0.211,0.166,0.174,0.125,0.183])


func _hair(neck: Vector2, turn: float, rear: bool) -> void:
	var at := neck + Vector2(-0.07, 0.21)
	_layer(at, turn, Vector2.ONE, 0, [-0.04,0.04,0.11,0.025,0.019,-0.18,0.013,-0.29,-0.174,-0.49,-0.106,-0.30,-0.19,-0.39,-0.14,-0.226,-0.16,-0.072])
	_layer(at, turn, Vector2.ONE, 1 if rear else 4, [-0.05,0.016,0.046,0.019,-0.035,-0.11,-0.033,-0.256,-0.137,-0.421,-0.090,-0.256,-0.129,-0.263,-0.108,-0.075])
	_layer(at, turn, Vector2.ONE, 2, [-0.062,0.006,-0.016,0.012,-0.075,-0.129,-0.075,-0.261,-0.131,-0.348,-0.109,-0.24,-0.104,-0.108])


func _watcher_tail(at: Vector2, turn: float) -> void:
	_layer(at, turn, Vector2.ONE, 0, [0.0,0.28,-0.20,0.33,-0.63,0.038,-0.52,0.036,-0.63,-0.097,-0.24,0.004,0.08,0.11])
	_layer(at, turn, Vector2.ONE, 2, [-0.04,0.256,-0.23,0.272,-0.521,0.058,-0.20,0.156,0.029,0.123])


func _wraith_folds(hip: Vector2, shoulder: Vector2, lean: float, turn: float, charge: float) -> void:
	var stretch := 1.0 + charge * 0.22
	_layer(hip, turn * 0.24, Vector2(stretch,1.0), 0, [-0.19,0.43,0.145,0.29,0.24,0.09,0.158,-0.26,0.263,-0.53,0.51,-0.61,0.19,-0.66,0.013,-0.56,-0.154,-0.33,-0.042,-0.66,-0.317,-0.79,-0.428,-0.74,-0.239,-0.56,-0.289,-0.23])
	_layer(hip, turn * 0.29, Vector2(stretch,1.0), 1, [-0.166,0.27,0.138,0.223,0.18,0.058,0.127,-0.258,0.244,-0.53,0.425,-0.604,0.201,-0.604,0.047,-0.545,-0.047,-0.344,-0.163,-0.253,-0.108,-0.607,-0.313,-0.733,-0.226,-0.557,-0.26,-0.232])
	_layer(hip, turn * 0.36, Vector2(stretch,1.0), 2, [-0.171,0.17,-0.059,0.187,-0.113,-0.082,-0.208,-0.296,-0.175,-0.53,-0.281,-0.681,-0.228,-0.545,-0.253,-0.27,-0.225,-0.062])
	_layer(hip, turn * 0.48, Vector2(stretch,1.0), 3, [0.097,-0.268,0.173,-0.473,0.306,-0.562,0.192,-0.554,0.125,-0.492])
	_layer(shoulder, lean + turn * 0.51, Vector2.ONE, 2, [-0.032,0.064,-0.12,0.169,-0.44,0.089,-0.57,-0.112,-0.374,-0.013,-0.215,-0.05,-0.055,-0.108])


func _fold_grip(start: Vector2, bend: Vector2, grip: Vector2, lean: float) -> void:
	_segment(start, bend, 0.17, 0.80, false)
	_segment(bend, grip, 0.12, 0.58, false)
	_layer(grip, lean, Vector2.ONE, 3, [-0.064,0.04,0.04,0.072,0.096,0.003,0.036,-0.077,-0.047,-0.031])


func _leg(start: Vector2, thigh: float, knee_angle: float, lengths: Vector4, far: bool, rise: float) -> void:
	var knee := start + _down(thigh, lengths.x)
	var foot := knee + _down(thigh + knee_angle, lengths.y)
	foot.y = maxf(foot.y, 0.046 + rise * 0.43)
	var breadth := 0.13 if kind == 0 else 0.093
	_segment(start, knee, breadth, 0.76, far)
	_segment(knee, foot, breadth * 0.94, 0.57, far)
	var toes := 0.58 * sin(deg_to_rad(thigh + knee_angle)) if foot.y > 0.12 else 0.0
	_layer(foot, toes, Vector2(1.0 if kind == 0 else 1.13, 1.0), 0,
		[-0.083,0.058,0.012,0.08,0.176,0.006,0.179,-0.039,0.017,-0.046,-0.103,-0.024])
	_layer(foot, toes, Vector2.ONE, 4 if far else 2,
		[-0.074,0.043,0.01,0.059,0.158,0.001,0.122,-0.024,-0.054,-0.015])


func _limb(start: Vector2, elbow: Vector2, end: Vector2, far: bool) -> void:
	_segment(start, elbow, 0.145 if kind == 0 else 0.105, 0.69, far)
	_segment(elbow, end, 0.119 if kind == 0 else 0.095, 0.72 if kind == 1 else 0.58, far)
	_layer(end, 0.0, Vector2.ONE, 0, [-0.071,0.03,-0.021,0.079,0.073,0.028,0.064,-0.059,-0.016,-0.074])
	_layer(end, 0.0, Vector2.ONE, 2 if far else 3, [-0.057,0.027,-0.017,0.057,0.052,0.02,0.044,-0.035,-0.031,-0.039])


func _segment(a: Vector2, b: Vector2, width: float, taper: float, far: bool) -> void:
	var delta := b - a
	var scale_at := Vector2(width, delta.length())
	var angle := delta.angle() + PI * 0.5
	_layer(a, angle, scale_at, 0, [-1.0,0.044,-0.68,0.16,0.58,0.125,1.0,-0.19,
		taper,-0.92,0.38,-1.09,-0.60,-1.07,-taper,-0.86,-0.96,-0.45])
	_layer(a, angle, scale_at, 4 if far else 1, [-0.83,-0.006,-0.55,0.116,0.45,0.087,0.79,-0.18,
		taper*0.84,-0.87,0.32,-1.0,-0.47,-0.98,-taper*0.79,-0.83,-0.79,-0.45])
	if kind == 1:
		# The spring has open-looking deep slots and a reflected leaf edge.
		_layer(a, angle, scale_at, 2 if far else 3, [-0.49,0.038,0.38,0.021,0.64,-0.24,0.12,-0.54,
			0.18,-0.71,0.42,-0.82,-0.18,-0.98,-0.42,-0.86,-0.18,-0.64,-0.43,-0.46,-0.57,-0.21])
	else:
		_layer(a, angle, scale_at, 1 if far else 2, [-0.80,-0.06,-0.53,0.075,0.42,0.034,0.44,-0.24,
			0.038,-0.54,-0.20,-0.87,-0.43,-0.78,-0.56,-0.37])
		if not far:
			_layer(a, angle, scale_at, 3, [-0.72,-0.075,-0.49,0.077,0.32,0.023,-0.20,-0.16,-0.42,-0.39,-0.57,-0.28])


func _weapon(grip: Vector2, back: Vector2, action: float) -> void:
	var angle := -0.46 if weapon == 2 else -0.54
	if weapon == 0:
		angle = lerpf(0.62, (grip - back).angle() - PI * 0.5, action)
		_layer(grip, angle, Vector2.ONE, Color("#29283a"), [-0.036,-0.23,0.045,-0.23,0.046,0.08,0.115,0.12,0.129,0.22,0.076,0.22,0.108,0.81,0.033,1.01,-0.046,0.87,-0.064,0.21,-0.149,0.165,-0.13,0.104,-0.037,0.103])
		_layer(grip, angle, Vector2.ONE, Color("#a6c4c8"), [-0.032,0.192,0.05,0.209,0.078,0.804,0.033,0.956,-0.024,0.846])
		_layer(grip, angle, Vector2.ONE, Color("#f0eee0"), [0.027,0.216,0.06,0.212,0.079,0.797,0.035,0.947,0.042,0.772])
		_layer(grip, angle, Vector2.ONE, Color("#dc9b59"), [-0.133,0.156,0.103,0.206,0.101,0.149,-0.107,0.124])
	elif weapon == 1:
		angle = lerpf(-0.46, -0.09, action)
		_layer(grip, angle, Vector2.ONE, Color("#2f313d"), [-0.351,0.552,-0.218,0.474,-0.035,0.371,0.063,0.216,0.073,0.015,0.037,-0.231,-0.071,-0.383,-0.304,-0.51,-0.33,-0.489,-0.133,-0.327,-0.036,-0.191,0.006,0.023,-0.006,0.192,-0.095,0.333,-0.249,0.424])
		_layer(grip, angle, Vector2.ONE, Color("#daa667"), [-0.324,0.523,-0.214,0.448,-0.058,0.354,0.044,0.208,0.055,0.01,0.021,-0.22,-0.097,-0.373,-0.301,-0.49,-0.113,-0.345,-0.009,-0.219,0.024,0.015,0.012,0.196,-0.076,0.344,-0.233,0.45])
		var top := grip + Vector2(-0.32, 0.51).rotated(angle)
		var bottom := grip + Vector2(-0.31, -0.48).rotated(angle)
		var rest := grip + Vector2(-0.32, 0.018).rotated(angle)
		var pulled := rest.lerp(back, clampf(_guard_amount * (1.0 - action), 0.0, 0.51))
		pulled.x = clampf(pulled.x, grip.x - 0.57, grip.x - 0.29)
		pulled.y = clampf(pulled.y, grip.y - 0.14, grip.y + 0.14)
		var draw_at := pulled + Vector2(-0.025 * sin(action * 18.0) * action, 0.0)
		_thread(top, draw_at)
		_thread(draw_at, bottom)
	else:
		angle = lerpf(-0.37, -0.83, action)
		_layer(grip, angle, Vector2.ONE, Color("#272b44"), [-0.057,-0.77,0.032,-0.768,0.043,0.69,0.192,0.826,0.223,1.04,0.145,1.17,0.11,0.99,0.047,0.885,-0.077,0.947,-0.151,1.134,-0.194,1.007,-0.168,0.835,-0.053,0.706])
		_layer(grip, angle, Vector2.ONE, Color("#b78a66"), [-0.032,-0.72,-0.005,-0.719,0.021,0.701,-0.028,0.713])
		_layer(grip, angle, Vector2.ONE, Color("#c8b4e0"), [0.027,0.822,0.119,0.962,0.052,1.078,-0.038,0.978])
		_layer(grip, angle, Vector2.ONE, Color("#eff0ff"), [0.026,0.895,0.068,0.972,0.05,1.054,0.018,0.967])


func _thread(a: Vector2, b: Vector2) -> void:
	var offset := (b - a).normalized().orthogonal() * 0.009
	var ink := Color("#e8d5a4")
	_push(a - offset, ink)
	_push(a + offset, ink)
	_push(b + offset, ink)
	_push(a - offset, ink)
	_push(b + offset, ink)
	_push(b - offset, ink)
	_poly_order += 0.001


func _layer(origin: Vector2, angle: float, scale_at: Vector2, color: Variant, points: Array) -> void:
	var topology: PackedInt32Array = _triangulations.get(points, PackedInt32Array())
	var vertices := PackedVector2Array()
	for index: int in range(0, points.size(), 2):
		var local := Vector2(float(points[index]), float(points[index + 1]))
		vertices.append(origin + (local * scale_at).rotated(angle))
	if topology.is_empty():
		topology = Geometry2D.triangulate_polygon(vertices)
		_triangulations[points] = topology
	var pigment: Color = _colors[color] if color is int else color
	for index: int in topology:
		_push(vertices[index], pigment)
	_poly_order += 0.001


func _push(p: Vector2, color: Color) -> void:
	_vertices.append(Vector3(p.x * _local_x, maxf(p.y, 0.012) * (1.08 if kind < 3 else 1.0), _poly_order))
	_pigments.append(Color(color * _light, _alpha))


static func _down(angle: float, length_at: float) -> Vector2:
	var radians := deg_to_rad(angle)
	return Vector2(sin(radians), -cos(radians)) * length_at


func projected_body_height(camera: Camera3D) -> float:
	var top := INF
	var bottom := -INF
	for index: int in _body_vertices:
		var screen_y := camera.unproject_position(to_global(_vertices[index])).y
		top = minf(top, screen_y)
		bottom = maxf(bottom, screen_y)
	return bottom - top if _body_vertices > 0 else 0.0
