extends "res://dev/fixtures/kite_weir/illustrated/player_figure.gd"
## Joint-attached front and rear paintings in the original foot plane. Weapon and
## delivery joints use the selected STYLE-01B figure's native animation clock.
var paint: Texture2D
var cut := 0
var pigments: Array = []
var head_size := Vector2(0.34, 0.39)
var coat_size := Vector2(0.59, 1.04)
var idle_offsets: Array = []
var stride_offsets: Array = []
var tempo := 1.0
var _portrait := Sprite3D.new()
var _costume := Sprite3D.new()
var harvest_present := false
var siphon_present := false
var passive_flash := 0.0
var pulse_age := -1.0
var _prior_harvest: Quantity
var _idle_ph := 0.0

func _ready() -> void:
	super()
	for piece: Sprite3D in [_costume, _portrait]:
		piece.texture = paint
		piece.region_enabled = true
		piece.pixel_size = 1.0 / 504
		piece.double_sided = true
		piece.shaded = false
		piece.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		piece.alpha_scissor_threshold = 0.28
		piece.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)

func reset(figure_kind: int, weapon_kind: int) -> void:
	super(figure_kind,weapon_kind)
	_idle_ph = 0.0
	_prior_harvest = null
	harvest_present = false
	siphon_present = false
	passive_flash = 0.0
	pulse_age = -1.0
	if not pigments.is_empty():
		_colors.clear()
		for pigment: String in pigments:
			_colors.append(Color.html(pigment))

func pose(view: StarterEncounter.View, delta: float, night: float, direction: Vector2, moving: bool) -> void:
	harvest_present = view.harvest.sign_value > 0
	siphon_present = view.siphon.sign_value > 0
	if _prior_harvest != null and view.harvest.compare(_prior_harvest) > 0:
		passive_flash = 1.0
	_prior_harvest = view.harvest
	super(view,delta,night,direction,moving)

func play(tick: int, delta: float, night: float, direction: Vector2, moving: bool, defeated: bool,
		vault: float = -1.0, ward: bool = false, resonance: float = 0.0, axis: Vector2 = Vector2.ZERO,
		fraction: float = 0.0) -> void:
	_idle_ph += delta * tempo
	passive_flash = maxf(0.0, passive_flash - delta * 2.5)
	pulse_age = float(tick - ability_tick) + fraction
	super(tick,delta,night,direction,moving,defeated,vault,ward,resonance,axis,fraction)

func _draw(pose_keys: PackedFloat32Array, action: float, vault: float, ward: bool,
		resonance: float, depth: float, rear: bool) -> void:
	var joints := pose_keys.duplicate()
	if not idle_offsets.is_empty():
		var idle := _offset(idle_offsets, _idle_ph * 0.48)
		var step := _offset(stride_offsets, _gait)
		var strength := (1.0 - action) * (1.0 - smoothstep(0.0,0.14,death_age))
		if vault >= 0.0 or (pulse_age >= 0 and pulse_age < 22) or hurt_started >= 0:
			strength *= 0.18
		for i: int in [0,1,2,4,6,8,10,11]:
			joints[i] += lerpf(idle[i],step[i],_pace) * strength
	super(joints,action,vault,ward,resonance,depth,rear)

func _offset(keys: Array, phase: float) -> PackedFloat32Array:
	var index := fposmod(phase,1.0) * keys.size()
	var a: Array = keys[int(index)]
	var b: Array = keys[(int(index)+1)%keys.size()]
	var out := PackedFloat32Array()
	out.resize(12)
	var columns := [0,1,2,4,6,8,10,11]
	for j: int in columns.size():
		out[columns[j]] = lerpf(float(a[j]),float(b[j]),smoothstep(0,1,fmod(index,1.0)))
	return out

func _place(piece: Sprite3D, at: Vector2, tilt: float, size_at: Vector2, rear: bool, row: int) -> void:
	piece.region_rect = Rect2(516 if rear else 4, 4+512*row, 504,504)
	piece.position = Vector3(at.x*_local_x, at.y*1.08, _poly_order)
	piece.rotation.z = tilt * signf(_local_x)
	piece.scale = Vector3(size_at.x*absf(_local_x),size_at.y*1.08,1)
	piece.flip_h = _local_x < 0
	piece.modulate = Color(_light,_alpha)
	_poly_order += 0.001

func _head(neck: Vector2, tilt: float, rear: bool) -> void:
	_place(_portrait,neck+Vector2(0,head_size.y*0.39).rotated(tilt),tilt,head_size,rear,0)

func _torso(hip: Vector2, lean: float, rear: bool, depth: float) -> void:
	var dimensions := coat_size * Vector2(lerpf(0.78,1.04,depth),1.0)
	_place(_costume,hip+Vector2(0,0.57-coat_size.y*0.5).rotated(lean),lean,dimensions,rear,1)
