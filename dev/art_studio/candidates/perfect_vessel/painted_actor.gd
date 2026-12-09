extends "res://dev/fixtures/kite_weir/illustrated/player_figure.gd"
## Artist-drawn views are indexed in gameplay space, clockwise from toward camera.
## Foot position and deliveries remain owned by the encounter.
const TILE := Vector2i(320,256)
const METRES_PER_PIXEL := 1.80/244.0
var stand_sheet: Texture2D
var acting_sheet: Texture2D
var directions: Array[Texture2D] = []
var stride_bases: Array[Texture2D] = []
var walk_sheet: Texture2D
var stride_cardinal: Texture2D
var stride_diagonal: Texture2D
var bow_cardinal: Texture2D
var bow_diagonal: Texture2D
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
var _legs := Sprite3D.new()
var _last_root := Vector2.ZERO
var _root_known := false
var support_contact := false
var _anchor_plane := Vector2.ZERO
var _contact_half := -1
var _contact_face := -1
var planted_error := 0.0
var _phase := 0.0
var _elapsed := 0.0
var _was_moving := false
var _settle := 0.0
var _tool_pivot := Vector2.ZERO
var _tool_angle := 0.0
var _tool_scale := 1.0
var _tool_flip := 1.0
var _hold_z := 0.0
var _ground_depth := 0.0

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
	_legs.centered = true
	_legs.scale = _body.scale
	_legs.region_enabled = true
	_legs.pixel_size = METRES_PER_PIXEL
	_legs.texture_filter = _body.texture_filter
	_legs.alpha_cut = _body.alpha_cut
	_legs.alpha_scissor_threshold = _body.alpha_scissor_threshold
	_legs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_legs.visible = false
	add_child(_legs)

func reset(figure_kind: int, weapon_kind: int) -> void:
	super(figure_kind,weapon_kind)
	_contact_half = -1
	_contact_face = -1
	_root_known = false
	support_contact = false
	planted_error = 0.0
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
		if weapon==1 and attack and not powered and not bruised:
			tex = bow_cardinal if cardinal else bow_diagonal
			source_sheet = "cardinalbow" if cardinal else "diagonalbow"
		frame_index = floori(face/2.0)*4+action_key
	elif moving and directions.size()==8:
		tex = directions[face]
		source_sheet = "walk" if face==1 else "walk"+str(face)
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
		elif attack and weapon!=1 and alternate and action_key in [1,2]:
			special = 9+action_key
		elif not attack and not moving:
			var idle_beat := fmod(_elapsed,4.2)
			special = 0 if _settle<0.16 or idle_beat<1.4 else (1 if idle_beat<2.2 else (2 if idle_beat<3.2 else 3))
		if special>=0:
			tex = acting_sheet
			source_sheet = "acting"
			frame_index = special
	var moving_frame := mini(11,floori(_phase*12))
	var leg_source := "walk" if travel_facing==1 else "walk"+str(travel_facing)
	var shoulder_shift := Vector2.ZERO
	var support := Vector2.ZERO
	if moving and directions.size()==8 and not defeated and not powered:
		support = _plant(moving_frame,leg_source,delta)
	else:
		_contact_half = -1
		_root_known = false
		support_contact = false
		planted_error = 0.0
	# Deliveries use the aimed arm and shoulders over the continuously travelling base.
	_legs.visible = moving and attack and not powered and not bruised and not defeated and directions.size()==8
	if _legs.visible:
		var torso_mark: Array = attachment_data[source_sheet][frame_index]
		var hip_mark: Array = attachment_data[leg_source][moving_frame]
		var pelvic_line := int(torso_mark[6])
		var stride_line := int(hip_mark[6])
		shoulder_shift = Vector2(float(hip_mark[5])-float(torso_mark[5]),float(pelvic_line-stride_line))
		_set_piece(_legs,stride_bases[travel_facing],moving_frame,stride_line-3,TILE.y,Vector2.ZERO,support,-0.002)
		_set_piece(_body,tex,frame_index,0,pelvic_line+3,shoulder_shift,support,0.003)
	else:
		_set_piece(_body,tex,frame_index,0,TILE.y,Vector2.ZERO,support,0.0)
	_body.modulate = Color.WHITE.lerp(Color("#aeb7df"),night*0.55)
	if bruised:
		_body.modulate = _body.modulate.lerp(Color("#ffadad"),0.3*(1.0-float(tick-hit_tick)/12.0))
	_body.modulate.a = _alpha
	_legs.modulate = _body.modulate
	_light = _body.modulate
	_vertices.clear()
	_pigments.clear()
	_poly_order = 0.0
	_local_x = 1.0
	var marks: Array = attachment_data[source_sheet][frame_index]
	# A change in projected support height represents ground depth at this camera
	# angle. Moving the artwork below the floor would occlude the painted soles.
	_ground_depth = -support.y
	var ground_x := Vector2(support.x,0.0)
	var displacement := ground_x+Vector2(shoulder_shift.x*0.70710678,shoulder_shift.y)*METRES_PER_PIXEL
	var grip := _socket(marks,0)+displacement
	var back := _socket(marks,2)+displacement
	var forward := Vector2(sin(float(face)*PI/4.0),cos(float(face)*PI/4.0))
	var carrying := not attack or powered or bruised or defeated
	var blade_axis := Vector2(forward.x*0.86, -forward.y*0.54)
	if carrying:
		# The sword hangs at a frog on the outside hip, the bow and staff are
		# slung against the back. Neither follows the free gesturing hand.
		var x_side := -cos(float(face)*PI/4.0)
		grip = ground_x+Vector2(x_side*0.17,0.77 if weapon==0 else 0.99)
		back = grip
		blade_axis = Vector2(-0.28*forward.x+x_side*0.22,-1.0) if weapon==0 else Vector2(0.32+0.15*forward.x,1.0)
	else:
		match action_key:
			0: blade_axis = Vector2(0.37*forward.x+0.13,0.94)
			1: blade_axis = Vector2(-0.66*forward.x+0.20,0.86)
			2: blade_axis = Vector2(forward.x,-forward.y*0.63+0.11)
			3: blade_axis = Vector2(0.77*forward.x+0.12,-0.63)
	if weapon==1 and not carrying:
		blade_axis = Vector2(-0.18*forward.x,1.0)
	_tool_pivot = grip
	_tool_flip = 1.0
	_tool_scale = 0.62 if weapon==0 else 0.65
	_tool_angle = atan2(-blade_axis.x,blade_axis.y) - ([0.62,-0.46,-0.37][weapon] as float) if weapon>=0 else 0.0
	_hold_z = -0.07 if (carrying and face in [0,1,2,7]) or (not carrying and marks.size()>4 and marks[4]==0) else 0.05
	if weapon==1 and not carrying:
		_draw_bow(back,grip,forward,action_key)
	elif weapon>=0:
		_weapon(grip,back,0.0)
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

func _draw_bow(palm: Vector2, draw_hand: Vector2, aim: Vector2, pose_key: int) -> void:
	# World-space painted palm and nock locations, before the equipment layer is drawn.
	_tool_pivot = Vector2.ZERO
	_tool_angle = 0.0
	_tool_scale = 1.0
	var side := Vector2(aim.x,-0.48*aim.y)
	var up := Vector2(-0.13*aim.x,1.0).normalized()
	var dark := Color("#3b3541")
	var wood := Color("#cd9963")
	var ends: Array[Vector2] = []
	for sign_at: float in [-1.0,1.0]:
		var mid := palm+up*0.22*sign_at-side*0.014
		var tip := palm+up*0.49*sign_at-side*0.15
		var knot := palm+up*0.40*sign_at-side*0.075
		_strip(palm,mid,0.022,dark)
		_strip(mid,knot,0.018,dark)
		_strip(knot,tip,0.012,dark)
		_strip(palm,mid,0.012,wood)
		_strip(mid,knot,0.009,wood)
		_strip(knot,tip,0.005,wood)
		ends.append(tip)
	var neutral := (ends[0]+ends[1])*0.5
	var nock := draw_hand if pose_key in [0,1] else neutral
	for tip: Vector2 in ends:
		_strip(tip,nock,0.005,Color("#e9d8ad"))
	_poly_order += 0.001

func _strip(a: Vector2,b: Vector2,radius: float,color: Color) -> void:
	var normal := (b-a).normalized().orthogonal()*radius
	for v: Vector2 in [a-normal,a+normal,b+normal,a-normal,b+normal,b-normal]:
		_push(v,color)
	_poly_order += 0.001

func _set_piece(sprite: Sprite3D, atlas: Texture2D, index: int, first_y: int, end_y: int,
		pixels: Vector2, support: Vector2, z: float) -> void:
	var top := Vector2(index%4,floori(index/4.0))*Vector2(TILE)
	sprite.texture = atlas
	sprite.region_rect = Rect2(top+Vector2(0,first_y),Vector2(TILE.x,end_y-first_y))
	sprite.position = Vector3(pixels.x*0.70710678*METRES_PER_PIXEL+support.x,
		(TILE.y-5-(first_y+end_y)*0.5+pixels.y)*METRES_PER_PIXEL,z-support.y)

func _plant(index: int, sheet: String, delta: float) -> Vector2:
	var marks: Array = attachment_data[sheet][index]
	var foot := _socket(marks,7)
	var site := global_position
	var ground := Vector2(site.x,site.y-site.z)
	var fresh := not _root_known or ground.distance_to(_last_root)>2.5
	var velocity := (ground-_last_root)/delta if not fresh and delta>0.0 else Vector2.ZERO
	_last_root = ground
	_root_known = true
	var plane := ground+foot
	var half := floori(index/6.0)
	var progress := fposmod(_phase*2.0,1.0)
	if fresh or _contact_half!=half or _contact_face!=travel_facing:
		# Place the planted sole under the passing pelvis at midstance. Predict
		# from this actor's actual travel and this drawing's support foot.
		var end_foot := _socket(attachment_data[sheet][half*6+5],7)
		var left := (1.0-progress)*cycle_seconds*0.5
		_anchor_plane = plane+(velocity*left+end_foot-foot)*0.5
		_contact_face = travel_facing
		_contact_half = -1 if fresh else half
	# At contact and toe-off the weight passes between feet. Keep the flat
	# part of the stance locked and ease the body through both transfers.
	var weight := smoothstep(0.0,0.16,progress)*(1.0-smoothstep(0.80,1.0,progress))
	var shift := (_anchor_plane-plane)*weight
	support_contact = progress>=0.16 and progress<=0.80
	planted_error = (_anchor_plane-(plane+shift)).length()
	return shift

func _socket(values: Array, start: int) -> Vector2:
	return Vector2((float(values[start])-TILE.x/2.0)*0.70710678,TILE.y-5-float(values[start+1]))*METRES_PER_PIXEL

func _push(point: Vector2, pigment: Color) -> void:
	var local := (point-_tool_pivot)*_tool_scale
	local = local.rotated(_tool_angle)
	local.x *= _tool_flip
	var at := _tool_pivot+local
	_vertices.append(Vector3(at.x,at.y,_ground_depth+_hold_z+_poly_order*0.12))
	_pigments.append(Color(pigment*_light,_alpha))

func projected_body_height(camera: Camera3D) -> float:
	return absf(camera.unproject_position(to_global(Vector3.UP*1.8)).y-camera.unproject_position(global_position).y)
