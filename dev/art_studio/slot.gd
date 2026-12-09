extends VBoxContainer
## A 60 Hz inspection timeline feeds the same editable resource as the runtime.
signal choice_changed
const TICKS := 120
const HEADINGS := [Vector2.DOWN, Vector2(1,1), Vector2.RIGHT, Vector2(1,-1),
	Vector2.UP, Vector2(-1,-1), Vector2.LEFT, Vector2(-1,1)]
var picker := OptionButton.new()
var view := SubViewport.new()
var world := Node3D.new()
var camera := Camera3D.new()
var backdrop := Environment.new()
var state_label := Label.new()
var candidates: Array = []
var subject: Node
var animator: AnimationPlayer
var key_light := DirectionalLight3D.new()
var tick := 0
var heading := 1
var weapon := 0
var lighting := 0
var pixels := 175
var motion := 1
var playing := true
var rate := 1.0
var remainder := 0.0
var active := true
var setup_done := false
var art: Dictionary = {}


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(picker)
	picker.item_selected.connect(func(_index: int) -> void: mount(); choice_changed.emit())
	var pane := SubViewportContainer.new()
	pane.stretch = true
	pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pane)
	view.own_world_3d = true
	view.gui_disable_input = true
	view.msaa_3d = Viewport.MSAA_2X
	pane.add_child(view)
	view.add_child(world)
	world.add_child(camera)
	world.add_child(key_light)
	key_light.rotation_degrees = Vector3(-55,-30,0)
	var environment := WorldEnvironment.new()
	environment.environment = backdrop
	backdrop.background_mode = Environment.BG_COLOR
	world.add_child(environment)
	add_child(state_label)
	view.size_changed.connect(frame_camera)
	setup_done = true


func configure(values: Array, index: int) -> void:
	candidates = values
	picker.clear()
	for item: Dictionary in values:
		picker.add_item("%s  ·  %s" % [item.label, item.revision.left(7)])
	picker.select(index)
	mount()


func mount() -> void:
	if is_instance_valid(subject):
		subject.free()
	animator = null
	art = candidates[picker.selected]
	var resource := load(art.resource)
	match str(art.adapter):
		"figure":
			subject = (resource as Script).new()
			world.add_child(subject)
		"texture":
			var tex := TextureRect.new()
			tex.texture = resource
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			subject = tex
			view.add_child(tex)
			tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		"clock":
			pass # seek creates a fresh monotonic clock for each replay.
		"scene":
			subject = (resource as PackedScene).instantiate()
			if subject is Node3D:
				world.add_child(subject)
			else:
				view.add_child(subject)
			if art.has("animation_player"):
				animator = subject.get_node_or_null(NodePath(art.animation_player)) as AnimationPlayer
				if animator != null:
					animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	frame_camera()
	seek(0)


func frame_camera() -> void:
	if not setup_done:
		return
	if is_design():
		var plate := subject as TextureRect
		var margins := 14.0
		var natural := plate.texture.get_size()
		var fit := minf(maxf(1.0,view.size.y-2*margins),maxf(1.0,view.size.x-2*margins)*natural.y/natural.x)
		var body_height := fit if pixels==175 else minf(fit,float(pixels))
		var extent := natural*(body_height/natural.y)
		plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		plate.size = extent
		plate.position = (Vector2(view.size)-extent)*0.5
		plate.modulate = Color.WHITE.lerp(Color("#aeb7df"),0.55 if lighting==2 else 0.0)
	var target := Vector3(0, 0.9, 0)
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	var distance := 25.5
	var projected := 1.8 / sqrt(2.0)
	var height := maxf(view.size.y, 1) * projected / pixels
	camera.fov = clampf(rad_to_deg(2*atan(height / (2*distance))), 1.0, 150.0)
	camera.look_at_from_position(target + Vector3(0,1,1).normalized()*distance, target)
	key_light.light_color = [Color.WHITE, Color("#fff0d7"), Color("#aeb7df")][lighting]
	key_light.light_energy = [1.0,1.1,0.55][lighting]
	backdrop.background_color = [Color("#45505a"), Color("#c2d5c7"), Color("#3e4c6b")][lighting]


func is_design() -> bool:
	return art.get("presentation","") == "design"


func seek(to: int) -> void:
	tick = 0
	remainder = 0
	if art.adapter == "clock":
		if is_instance_valid(subject):
			subject.free()
		subject = (load(art.resource) as Script).new()
		view.add_child(subject)
		(subject as Control).position = Vector2(16,32)
	if art.adapter == "scene" and animator != null:
		var clips: Array = art.get("clips",[])
		if motion < clips.size() and animator.has_animation(clips[motion]):
			animator.play(clips[motion])
			animator.seek(0,true)
	if art.adapter == "figure":
		subject.call("reset", int(art.kind), -1 if int(art.kind)==3 else weapon)
	paint(0.0)
	for i: int in clampi(to, 0, TICKS-1):
		advance()


func advance() -> void:
	if tick == TICKS-1:
		seek(0)
		return
	tick += 1
	paint(1.0/60.0)


func paint(delta: float) -> void:
	if is_design():
		state_label.text = "%s   ·   Design study" % art.id
		return
	state_label.text = "%s   ·   frame %03d / %d" % [art.id, tick, TICKS-1]
	if art.adapter == "scene":
		if subject is Node3D:
			(subject as Node3D).rotation.y = heading * TAU / 8.0
		if animator != null:
			animator.advance(delta)
	elif art.adapter == "clock":
		(subject as RunClockDisplay).present(90540 + tick, WorldTopology.OVERWORLD, true)
	elif art.adapter == "figure":
		var facing: Vector2 = (HEADINGS[heading] as Vector2).normalized()
		var kind := int(art.kind)
		if motion == 2 or motion == 5:
			subject.set("ready_tick", 20)
			subject.set("release_tick", 35)
			subject.set("attack_heading", facing)
			if "guard" in subject:
				subject.set("guard", facing)
		if motion == 3:
			subject.set("ability_tick", 28)
		if motion in [4,5] and tick >= 35:
			subject.set("hit_tick", 35)
		var vault := -1.0
		if motion == 3 and kind == 1 and tick >= 28 and tick <= 55:
			vault = float(tick-28)/27.0
		subject.call("play",tick,delta,float(lighting==2),facing,motion in [1,5],motion==5 and tick>=36,
			vault,motion==3 and kind==0,0.6 if motion==3 and kind==2 else 0.0,facing)


func elapse(delta: float) -> void:
	if not active or not playing or is_design():
		return
	remainder += delta * rate * 60.0
	var steps := int(remainder)
	remainder -= steps
	for i: int in steps:
		advance()


func snapshot() -> Dictionary:
	return {"id":art.id,"revision":art.revision,"resource":art.resource,"inputs":art.inputs,"tick":tick,
		"direction":heading,"weapon":weapon,"lighting":lighting,"pixels":pixels,"motion":motion,
		"playing":playing,"speed":rate}
