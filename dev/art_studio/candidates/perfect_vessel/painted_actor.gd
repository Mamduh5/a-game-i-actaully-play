extends "res://dev/fixtures/kite_weir/illustrated/player_figure.gd"
## Artist-drawn views are indexed in gameplay space, clockwise from toward camera.
## Foot position and deliveries remain owned by the encounter.
const TILE := Vector2i(224,256)
const METRES_PER_PIXEL := 1.80/244.0
var stand_sheet: Texture2D
var acting_sheet: Texture2D
var walk_sheet: Texture2D
var stride_cardinal: Texture2D
var stride_diagonal: Texture2D
var hit_cardinal: Texture2D
var hit_diagonal: Texture2D
var attachment_data: Dictionary
var cycle_seconds := 0.88
var sample_name := ""
var travel_facing := 0
var delivery_facing := 0
var frame_index := 0
var source_sheet := ""
var harvest_armor := false
var siphon_armor := false
var _body := Sprite3D.new()
var _phase := 0.0
var _elapsed := 0.0
var _was_moving := false
var _settle := 0.0
var _tool_pivot := Vector2.ZERO
var _tool_angle := 0.0
var _tool_scale := 1.0
var _tool_flip := 1.0
var _hold_z := 0.0

func _ready() -> void:
	super()
	_body.centered = true
	_body.scale.x = 0.70710678
	_body.region_enabled = true
	_body.pixel_size = METRES_PER_PIXEL
	_body.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_body.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_body.alpha_scissor_threshold = 0.3
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.position = Vector3(0, (TILE.y*0.5-5)*METRES_PER_PIXEL, 0)
	add_child(_body)

func reset(figure_kind: int, weapon_kind: int) -> void:
	super(figure_kind,weapon_kind)
	_phase = 0.0
	_elapsed = 0.0
	_was_moving = false
	_settle = 0.0
	harvest_armor = false
	siphon_armor = false

func pose(view: StarterEncounter.View, delta: float, night: float, direction: Vector2, moving: bool) -> void:
	harvest_armor = view.harvest.sign_value>0
	siphon_armor = view.siphon.sign_value>0
	super(view,delta,night,direction,moving)

static func sector(axis: Vector2, fallback: int) -> int:
	return fallback if axis.length_squared()<0.001 else posmod(roundi(atan2(axis.x,axis.y)*4/PI),8)

func play(tick: int, delta: float, night: float, direction: Vector2, moving: bool, defeated: bool,
		vault: float = -1.0, ward: bool = false, resonance: float = 0, axis: Vector2 = Vector2.ZERO,
		fraction: float = 0.0) -> void:
	if _colors.is_empty():
		return
	_elapsed += delta
	if moving!=_was_moving:
		_settle = 0.0
		_was_moving = moving
	_settle += delta
	if moving:
		_phase = fposmod(_phase+delta/cycle_seconds,1.0)
	travel_facing = sector(direction,travel_facing)
	delivery_facing = sector(attack_heading,travel_facing)
	var age := float(tick-release_tick)+fraction
	var prep := tick>=ready_tick and tick<release_tick
	var attack := prep or (age>=0 and age<19)
	var power_age := float(tick-ability_tick)+fraction
	var powered := power_age>=0.0 and power_age<23.0 or vault>=0
	var bruised := tick>=hit_tick and tick-hit_tick<12
	if defeated:
		death_age += delta
	hurt_started = float(tick-hit_tick)/60.0 if bruised else -1.0
	_alpha = 1.0-smoothstep(0.48,0.85,death_age)
	visible = _alpha>0.005
	if not visible:
		return
	var face := travel_facing
	var action_key := -1
	if attack:
		face = delivery_facing
		if prep:
			action_key = 0 if (tick-ready_tick)*2<release_tick-ready_tick else 1
		else:
			action_key = 2 if age < (8 if alternate else 6) else 3
	if powered:
		face = sector(axis,travel_facing)
		var phase := vault if vault>=0 else power_age/23.0
		action_key = 1 if phase<0.20 else (2 if phase<0.61 else 3)
	if bruised or defeated:
		action_key = 3 if defeated or tick-hit_tick>=5 else 1
	var tex := stand_sheet
	frame_index = face
	source_sheet = "turn"
	if action_key>=0:
		var cardinal := face%2==0
		tex = hit_cardinal if cardinal else hit_diagonal
		source_sheet = "cardinalstrike" if cardinal else "diagonalstrike"
		frame_index = floori(face/2.0)*4+action_key
	elif moving and face==1:
		tex = walk_sheet
		source_sheet = "walk"
		frame_index = mini(11,floori(_phase*12))
	elif moving:
		var cardinal := face%2==0
		tex = stride_cardinal if cardinal else stride_diagonal
		source_sheet = "cardinal" if cardinal else "diagonal"
		frame_index = floori(face/2.0)*4+mini(3,floori(_phase*4))
	if face==1 and acting_sheet!=null and not defeated:
		var special := -1
		if bruised:
			special = 8 if tick-hit_tick<5 else 9
		elif powered:
			special = 4+clampi(floori(power_age/6.0),0,3)
		elif attack and alternate and action_key in [1,2]:
			special = 9+action_key
		elif not attack and not moving:
			var idle_beat := fmod(_elapsed,4.2)
			special = 0 if _settle<0.16 or idle_beat<1.4 else (1 if idle_beat<2.2 else (2 if idle_beat<3.2 else 3))
		if special>=0:
			tex = acting_sheet
			source_sheet = "acting"
			frame_index = special
	_body.texture = tex
	_body.region_rect = Rect2(Vector2(frame_index%4,floori(frame_index/4.0))*Vector2(TILE),Vector2(TILE))
	_body.modulate = Color.WHITE.lerp(Color("#aeb7df"),night*0.55)
	if bruised:
		_body.modulate = _body.modulate.lerp(Color("#ffadad"),0.3*(1.0-float(tick-hit_tick)/12.0))
	_body.modulate.a = _alpha
	_light = _body.modulate
	_vertices.clear()
	_pigments.clear()
	_poly_order = 0.0
	_local_x = 1.0
	var marks: Array = attachment_data[source_sheet][frame_index]
	var grip := _socket(marks,0)
	var back := _socket(marks,2)
	var magnitude := 0.88 if face in [0,4] else 1.0
	var turn_sign := -1.0 if face>=5 else 1.0
	var key_angle := [0.30,1.00,-0.96,-0.47][action_key] as float if action_key>=0 else -0.29
	_tool_pivot = grip
	_tool_flip = turn_sign
	_tool_scale = 0.79*magnitude
	_tool_angle = key_angle
	_hold_z = -0.045 if marks.size()>4 and marks[4]==0 else 0.05
	if weapon>=0:
		# Geometry and the representative equipment catalog come from the accepted figure.
		_weapon(grip,back,1.0 if action_key==2 else 0.0)
	_tool_scale = 1.0
	_tool_angle = 0.0
	_tool_flip = 1.0
	_hold_z = 0.09
	if kind==0:
		if harvest_armor:
			for i: int in 3:
				_layer(Vector2(-0.22+i*0.085,1.27-i*0.075),0.1,Vector2.ONE,Color("#f3c27c"),[-0.048,0.045,0.0,0.075,0.055,0.029,0.011,-0.037])
		if siphon_armor:
			for side: float in [-1.0,1.0]:
				_layer(Vector2(side*0.38,0.94),side*-0.29,Vector2.ONE,Color("#b9eade"),[-0.047,0.19,0.048,0.11,0.046,-0.04,-0.018,-0.17,-0.025,0.02])
	_mesh.clear_surfaces()
	if not _vertices.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _vertices
		arrays[Mesh.ARRAY_COLOR] = _pigments
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

func _socket(values: Array, start: int) -> Vector2:
	return Vector2((float(values[start])-TILE.x/2.0)*0.70710678,TILE.y-5-float(values[start+1]))*METRES_PER_PIXEL

func _push(point: Vector2, pigment: Color) -> void:
	var local := (point-_tool_pivot)*_tool_scale
	local = local.rotated(_tool_angle)
	local.x *= _tool_flip
	var at := _tool_pivot+local
	_vertices.append(Vector3(at.x,at.y,_hold_z+_poly_order*0.12))
	_pigments.append(Color(pigment*_light,_alpha))

func projected_body_height(camera: Camera3D) -> float:
	return absf(camera.unproject_position(to_global(Vector3.UP*1.8)).y-camera.unproject_position(global_position).y)
