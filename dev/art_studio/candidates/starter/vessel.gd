extends "painted.gd"
## Joint-bound painted garment, limb and hair layers. Coordinates share the
## original metre plane and closed-view event clock with the equipped weapon.
var articulation: Texture2D
var pieces: Array[Sprite3D] = []
var _weapon_turn := 0.0
var _weapon_pivot := Vector2.ZERO
var _bow_hand := Vector2.ZERO

func _ready() -> void:
	super()
	for i: int in 10:
		var sprite := Sprite3D.new()
		sprite.texture = articulation
		sprite.pixel_size = 1.0
		sprite.region_enabled = true
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.alpha_scissor_threshold = 0.3
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sprite)
		pieces.append(sprite)


func _draw(joints: PackedFloat32Array, action: float, vault: float, ward: bool,
		resonance: float, depth: float, rear: bool) -> void:
	var pose_keys := joints.duplicate()
	match cut:
		0: # Measure the first step, then lead the blade with the shoulder.
			pose_keys[0] += -6.0*action
			pose_keys[6] += 18.0*(1.0-_pace)+10.0*action
			pose_keys[7] -= 16.0
			pose_keys[3] += 8.0*_pace
		1: # Tall compact stride and deliberate, drawn-back shoulders.
			pose_keys[0] = pose_keys[0]*0.57+4.0
			pose_keys[2] *= 0.73
			pose_keys[4] *= 0.74
			pose_keys[6] -= 19.0
			pose_keys[7] += 24.0
			pose_keys[9] += 15.0*(1.0-action)
		2: # A low passing pose with a long release and heavier pleat follow-through.
			pose_keys[1] += 3.8*_pace
			pose_keys[2] *= 1.19
			pose_keys[5] -= 9.0*_pace
			pose_keys[6] += 20.0*action
			pose_keys[8] -= 13.0*(1.0-action)
			pose_keys[11] += 15.0*sin(_gait*TAU-0.8)
	super(pose_keys,action,vault,ward,resonance,depth,rear)

func _piece(n: int, cell: int, at: Vector2, turn: float, dims: Vector2, far: bool = false) -> void:
	var p := pieces[n]
	p.region_rect = Rect2(3+256*(cell%3),3+512*floori(cell/3.0),250,506)
	var x_axis := Vector3(cos(turn)*_local_x,sin(turn)*1.08,0)*dims.x/250.0
	var y_axis := Vector3(-sin(turn)*_local_x,cos(turn)*1.08,0)*dims.y/506.0
	p.transform = Transform3D(Basis(x_axis,y_axis,Vector3.BACK),Vector3(at.x*_local_x,at.y*1.08,_poly_order))
	p.modulate = Color(_light.darkened(0.23) if far else _light,_alpha)
	_poly_order += 0.001

func _bone(n: int, cell: int, top: Vector2, end: Vector2, width: float, far: bool) -> void:
	var span := end-top
	_piece(n,cell,(top+end)*0.5,span.angle()+PI/2,Vector2(width,span.length()+0.055),far)

func _leg(start: Vector2, thigh: float, knee_angle: float, lengths: Vector4, far: bool, rise: float) -> void:
	var knee := start+_down(thigh,lengths.x)
	var foot := knee+_down(thigh+knee_angle,lengths.y)
	foot.y = maxf(0.018+rise*0.43,foot.y)
	var i := 0 if far else 2
	_bone(i,2,start,knee,0.22 if cut==1 else 0.19,far)
	# The ankle sits left of the pointed toe inside the boot painting.
	_bone(i+1,3,knee+Vector2(0.028,0),foot+Vector2(0.065,0.012),0.245,far)

func _limb(start: Vector2, elbow: Vector2, end: Vector2, far: bool) -> void:
	var i := 4 if far else 6
	if far:
		_bow_hand = end
	_bone(i,0,start,elbow,0.20 if cut==1 else 0.17,far)
	_bone(i+1,1,elbow,end,0.14,far)

func _hair(neck: Vector2, turn: float, _rear: bool) -> void:
	var length_at := [0.68,0.83,0.78][cut] as float
	var width := [0.275,0.205,0.37][cut] as float
	var angle := -0.17+turn*(0.42+cut*0.09)+0.045*sin(_clock*3.2)
	var root_at := neck+Vector2(-0.072,0.20)
	_piece(8,4,root_at+Vector2(-0.08,-length_at*0.47).rotated(angle),angle,Vector2(width,length_at))

func _torso(hip: Vector2, lean: float, rear: bool, depth: float) -> void:
	var swing := sin(_gait*TAU+0.7)*_pace*0.16+sin(_clock*2.1)*0.035
	var width := [0.51,0.89,0.78][cut] as float
	var height := [0.79,0.42,0.83][cut] as float
	var from := [Vector2(-0.10,0.08),Vector2(-0.045,0.54),Vector2(-0.10,0.14)][cut] as Vector2
	var angle := lean+swing*([1.1,0.35,0.82][cut] as float)
	if cut==1:
		super(hip,lean,rear,depth)
	var drape_at := hip+from+Vector2(-0.07 if cut!=1 else 0.0,-height*0.46).rotated(angle)
	_piece(9,5,drape_at,angle,Vector2(width,height))
	if cut!=1:
		super(hip,lean,rear,depth)
	if harvest_present:
		# Permanent gold scutes fasten across the breast only for earned protection.
		for i: int in 4:
			var at := hip+Vector2(-0.15+0.05*i,0.41-0.078*i)
			_layer(at,lean,Vector2.ONE,Color("#67402b"),[-0.077,0.05,-0.004,0.095,0.076,0.041,0.009,-0.06])
			_layer(at,lean,Vector2.ONE,Color("#f4d393").lerp(Color.WHITE,passive_flash),[-0.055,0.05,-0.004,0.080,0.056,0.042,0.010,-0.02])
	if siphon_present:
		for side: float in [-1.0,1.0]:
			var plate := hip+Vector2(side*0.41,0.24)
			_layer(plate,lean+side*0.36,Vector2.ONE,Color("#426571"),[-0.044,0.24,0.068,0.15,0.071,-0.06,-0.016,-0.19,-0.028,0.038])
			_layer(plate,lean+side*0.36,Vector2.ONE,Color("#acf1df"),[-0.031,0.23,0.041,0.145,0.039,-0.05,-0.005,-0.14,0.005,0.06])

func _weapon(grip: Vector2, back: Vector2, action: float) -> void:
	_weapon_pivot = grip
	_weapon_turn = -1.14*(1.0-action) if weapon==0 else 0.0
	if weapon==1:
		var angle := lerpf(-0.46,-0.09,action)
		var top := grip+Vector2(-0.32,0.51).rotated(angle)
		var bottom := grip+Vector2(-0.31,-0.48).rotated(angle)
		# The bow branch draws its own two string spans to the painted draw hand.
		_draw_own_string = true
		super(grip,back,action)
		_draw_own_string = false
		_thread(top,_bow_hand)
		_thread(_bow_hand,bottom)
	else:
		super(grip,back,action)
	_weapon_turn = 0.0

var _draw_own_string := false

func _thread(a: Vector2,b: Vector2) -> void:
	if not _draw_own_string:
		super(a,b)

func _push(p: Vector2,color: Color) -> void:
	if _weapon_turn!=0.0:
		p = _weapon_pivot+(p-_weapon_pivot).rotated(_weapon_turn)
	super(p,color)

func projected_body_height(camera: Camera3D) -> float:
	var top := INF
	var bottom := -INF
	for piece: Sprite3D in pieces+[_portrait,_costume]:
		var aabb := piece.get_aabb()
		for idx: int in 8:
			var y := camera.unproject_position(piece.to_global(aabb.get_endpoint(idx))).y
			top = minf(top,y)
			bottom = maxf(bottom,y)
	return bottom-top
