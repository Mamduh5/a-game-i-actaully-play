extends Node3D
## A repeatable presentation witness. Warnings and responses live only in this art scene.

const SITE := preload("site.gd")
const TELL := preload("tell.gdshader")
const SHADOW := preload("shadow.gdshader")
const STROKE := preload("stroke.gdshader")
const ORIGINS := [Vector2(-6.85, -3.6), Vector2(5.2, 0.2), Vector2(2.62, 10.6)]
const NEAR := [Vector2(-4.6, 0.5), Vector2(2.7, 3.0), Vector2(0.8, 7.6)]
const PERIOD := 5.7
const TELL_BEGIN := 2.42
const BEAT := 3.38
const RELEASE := 3.65

var active := false
var elapsed := 0.0
var visible_tells := 0
var phases_seen: Dictionary[String, bool] = {}
var threat_contacts := 0
var clock := 0.0
var _site: SITE
var _feet: Array[Node3D] = []
var _figures: Array[MeshInstance3D] = []
var _warnings: Array[MeshInstance3D] = []
var _targets: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _cycle_index: Array[int] = [-1, -1, -1]
var _contact_checked: Array[bool] = [false, false, false]
var _move := Vector2(1.0, 0.0)
var _slash: MeshInstance3D
var _slash_at := -5.0


func setup(site: SITE) -> void:
	_site = site
	for index: int in ORIGINS.size():
		var foot := Node3D.new()
		add_child(foot)
		_feet.append(foot)
		var figure := site.card("watcher", Vector2.ZERO, 2.03, Vector2(0.57, 0.96),
			0.0, false, 0.03, Color(0.92, 0.94, 0.99), foot)
		figure.position = figure.get_meta(&"foot_offset")
		_figures.append(figure)
		var shade := _plane(Vector2(1.54, 0.97), SHADOW, foot)
		shade.position.y = 0.021
		shade.position.x = 0.18
		_warnings.append(_plane(Vector2(4.5, 1.47) if index == 1 else Vector2(3.9, 3.9), TELL, self))
		(_warnings[index].material_override as ShaderMaterial).set_shader_parameter("lane", index == 1)
	_slash = _plane(Vector2(3.5, 3.5), STROKE, self)
	enable(false)


func enable(value: bool) -> void:
	active = value
	elapsed = 0.0
	visible_tells = 0
	visible = value
	for i: int in _cycle_index.size():
		_cycle_index[i] = -1
		_contact_checked[i] = false
		_warnings[i].hide()
	_slash.hide()


func _plane(size: Vector2, shader: Shader, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	node.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = shader
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func brush(direction: Vector2) -> void:
	if not active or clock - _slash_at < 0.29:
		return
	_slash_at = clock
	_move = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT


func advance(dt: float, player: Vector2) -> void:
	clock += dt
	if not active:
		return
	elapsed += dt
	visible_tells = 0
	for index: int in _feet.size():
		var phase := elapsed - float(index) * 0.30
		var period := floori(phase / PERIOD)
		var beat := fposmod(phase, PERIOD)
		var origin: Vector2 = ORIGINS[index]
		var near: Vector2 = NEAR[index]
		var displayed := phase >= 0.0
		_feet[index].visible = displayed
		var approach := smoothstep(0.25, 1.93, beat)
		var recoil := smoothstep(BEAT, RELEASE, beat)
		var retreat := smoothstep(4.15, 5.55, beat)
		var foot := origin.lerp(near, maxf(0.0, approach - retreat))
		var facing := signf(player.x - foot.x)
		if facing == 0.0:
			facing = 1.0
		_figures[index].scale.x = facing
		_figures[index].position = _figures[index].get_meta(&"foot_offset")
		_figures[index].position.x *= facing
		_figures[index].position.y += sin(beat * 17.0) * 0.04 * (1.0 - absf(approach - retreat))
		_figures[index].position.y -= (smoothstep(2.0, BEAT, beat) - recoil) * 0.18
		_figures[index].rotation.z = (smoothstep(2.0, BEAT, beat) - recoil) * 0.19 * facing
		_feet[index].position = SITE.world(foot)
		var warning := displayed and beat >= TELL_BEGIN and beat < RELEASE
		var tell := _warnings[index]
		tell.visible = warning
		if not warning:
			continue
		visible_tells += 1
		var target := _targets[index]
		if _cycle_index[index] != period:
			_cycle_index[index] = period
			_contact_checked[index] = false
			target = Vector2(-1.55, 2.77) if index == 0 else Vector2(0.68, 4.90)
			if index == 2:
				target = Vector2(2.64, 5.5)
			_targets[index] = target
		var angle := -near.angle_to_point(target)
		var impact := beat >= BEAT
		var mat := tell.material_override as ShaderMaterial
		mat.set_shader_parameter("progress", smoothstep(TELL_BEGIN, BEAT, beat))
		mat.set_shader_parameter("strike", impact)
		tell.position = SITE.world(target, 0.048 + float(index) * 0.006)
		tell.rotation.y = angle if index == 1 else 0.0
		phases_seen["impact" if impact else "warning"] = true
		if impact and not _contact_checked[index]:
			_contact_checked[index] = true
			var local := (player - target).rotated(angle)
			if (index == 1 and absf(local.x) < 2.25 and absf(local.y) < 0.74) or (
					index != 1 and local.length() < 1.95):
				threat_contacts += 1
		# Move a short distance in the committed direction on impact, then recoil.
		_feet[index].position = SITE.world(foot.move_toward(target, sin(recoil * PI) * 0.52))
	_slash.visible = clock - _slash_at < 0.31
	if _slash.visible:
		_slash.position = SITE.world(player + _move * 0.36, 0.16)
		_slash.rotation.y = -_move.angle() + 1.9
		(_slash.material_override as ShaderMaterial).set_shader_parameter("phase", (clock - _slash_at) / 0.31)
