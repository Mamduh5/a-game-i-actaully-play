extends "painted.gd"
## Three cuts of the Perfect Vessel. Separate articulated silk, cuff and
## reconstruction marks carry the texture's material language into the joints.
func _hair(neck: Vector2, turn: float, rear: bool) -> void:
	var at := neck + Vector2(-0.04,0.22)
	var length_at := [0.78,0.64,0.91][cut] as float
	var width := [0.19,0.105,0.23][cut] as float
	var shift := [-0.13,-0.29,-0.17][cut] as float
	var hair := [Color("#27212b"),Color("#30282b"),Color("#c4aec1")][cut] as Color
	for i: int in 3:
		var spread := (i-1)*width*0.48
		var tip := Vector2(shift+spread, -length_at+absf(spread)*1.3)
		var scale_at := Vector2(width,length_at)
		var angle := turn*(0.35+i*0.22)+sin(_clock*2.9+i*0.65)*0.07
		_layer(at+Vector2(spread,0),angle,scale_at,0,[-0.32,0.04,0.5,0.02,0.68,-0.20,0.34,-0.46,-0.18,-0.68,tip.x/width,-1.0,-0.60,-0.63,-0.49,-0.41,-0.67,-0.24])
		_layer(at+Vector2(spread,0),angle,scale_at,hair,[-0.25,0.01,0.40,0.0,0.49,-0.20,0.2,-0.45,-0.23,-0.66,tip.x/width*0.82,-0.92,-0.42,-0.59,-0.35,-0.40,-0.5,-0.23])

func _limb(start: Vector2, elbow: Vector2, end: Vector2, far: bool) -> void:
	var width := [0.103,0.122,0.094][cut] as float
	_segment(start,elbow,width,0.65,far)
	var bone := end-elbow
	var ang := bone.angle()+PI/2
	var tone := _colors[4] if far else _colors[5]
	_layer(elbow,ang,Vector2(width*0.72,bone.length()),0,[-0.68,0.08,0.48,0.10,0.77,-0.16,0.58,-0.46,0.28,-0.85,0.41,-1.03,-0.24,-1.08,-0.51,-0.78,-0.74,-0.29])
	_layer(elbow,ang,Vector2(width*0.72,bone.length()),tone,[-0.48,0.01,0.40,0.05,0.62,-0.16,0.38,-0.51,0.19,-0.82,-0.18,-0.98,-0.39,-0.72,-0.57,-0.28])
	if not far:
		_layer(elbow,ang,Vector2(width*0.72,bone.length()),_colors[1],[-0.48,-0.18,0.12,-0.39,-0.04,-0.51,0.29,-0.65,-0.14,-0.52,0.00,-0.40,-0.50,-0.23])
	_layer(end,ang,Vector2.ONE,tone,[-0.041,0.031,0.028,0.045,0.062,0.013,0.048,-0.059,0.015,-0.083,-0.036,-0.056])

func _torso(hip: Vector2, lean: float, rear: bool, depth: float) -> void:
	var swing := sin(_gait*TAU+0.7) * _pace * 0.16 + sin(_clock*2.1)*0.025
	# A single split train, folded shoulder mantle, or open pleated fan.
	if cut == 0:
		_layer(hip,lean+swing,Vector2.ONE,1,[-0.11,0.12,-0.22,0.14,-0.27,-0.11,-0.47,-0.48,-0.36,-0.53,-0.18,-0.36,-0.05,-0.14])
		_layer(hip,lean+swing,Vector2.ONE,3,[-0.204,0.07,-0.22,-0.10,-0.42,-0.47,-0.36,-0.45,-0.18,-0.12])
	elif cut == 1:
		var collar := hip + Vector2(-0.01,0.41)
		_layer(collar,lean-swing,Vector2.ONE,4,[-0.39,0.19,-0.17,0.21,0.15,0.11,0.26,-0.01,0.08,-0.09,-0.07,-0.08,-0.29,-0.28,-0.33,-0.03])
		_layer(collar,lean-swing,Vector2.ONE,2,[-0.38,0.18,-0.17,0.19,0.13,0.10,-0.05,0.01,-0.29,-0.19,-0.30,0.01])
	else:
		for i: int in 4:
			var at := hip+Vector2(-0.11+0.048*i,0.06)
			var tilt := lean+swing+0.13*(i-1)
			_layer(at,tilt,Vector2.ONE,1 if i%2==0 else 2,[-0.08,0.01,0.07,0.05,0.05,-0.17,-0.08,-0.52,-0.32,-0.64,-0.16,-0.32])
	super(hip,lean,rear,depth)
	# Life Harvest builds a lasting armor seam. Siphon's temporary shield has paired
	# suspended plates. Both read the closed view independently of hit points.
	if harvest_present:
		for i: int in 3:
			var at := hip+Vector2(-0.16+0.05*i,0.26-0.08*i)
			_layer(at,lean,Vector2.ONE,Color("#f5d18d").lerp(Color.WHITE,passive_flash),[-0.056,0.05,-0.004,0.081,0.059,0.037,0.009,-0.045])
	if siphon_present:
		for side: float in [-1.0,1.0]:
			_layer(hip+Vector2(side*0.29,0.25),lean+side*0.35,Vector2.ONE,Color("#a9dbe0"),[-0.017,0.16,0.025,0.105,0.036,-0.02,-0.011,-0.11,0.006,-0.004])
