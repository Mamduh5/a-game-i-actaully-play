extends Node2D
## Controlled native witness for the compound solid and its physical limit.

const PILLAR := &"fallen"
const FOE := &"foe"
const CREATURE := 2
const SCALE := 1.92
const INK := Color("#ddd7c6")
const STONE := Color("#ab815b")

var _layout := WorldTopology.generate_optional(7, &"silent_garden")
var _world := WorldExploration.create(_layout, [&"host"])
var _entry := _layout.center(WorldTopology.ENTRY)
var _field: WorldObjectField
var _target: RealmSweep.Point
var _start: RealmSweep.Point
var _capture: String
var _mode: String
var _tick: int
var _facts: Dictionary
var _capture_ok := true


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["impact", "route"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false)
		return
	_mode = args[0]
	_capture = args[1] if DisplayServer.get_name() != "headless" else ""
	var catalog: WorldObjectCatalog = preload("res://src/world/objects/world_objects.tres")
	_field = WorldObjectField.create(_world, catalog, CREATURE)
	if _mode == "impact":
		_start = _point(-10, 39)
		_target = _point(12, 80)
		if not _world.geometry().add_circle(FOE, 0, _target, 3.0, CREATURE):
			_finish(false)
			return
	else:
		_start = _point(-72, 58)
		_target = _point(0, 58)
		if not _world.reserve_route_approach(&"corpse", _target):
			_finish(false)
			return
	if _field == null or not _field.place(PILLAR, &"fallen_pillar", _start):
		_finish(false)


func _physics_process(_delta: float) -> void:
	_tick += 1
	match _tick:
		1:
			_capture_frame("before.png")
		2:
			var good := _impact() if _mode == "impact" else _route()
			if not good or not _same_shape_after_reopen():
				_finish(false)
				return
			_capture_frame("stopped.png")
		4:
			_finish(_capture_ok)


func _impact() -> bool:
	var cause := CombatOrigin.new()
	cause.provenance = CombatOrigin.Provenance.SEAT
	cause.owner = &"host"
	cause.activation = 1
	cause.committed_at = CombatInstant.at_tick(1)
	if not _field.apply_impulse(PILLAR, RealmSweep.Point.new(0, 30000), cause.committed_at, cause):
		return false
	var revision := _world.geometry().revision
	var checkpoint := _world.checkpoint()
	var preview := _field.preview_movable(PILLAR, 2)
	if (preview == null or preview.motion.stopped_by.size() != 1 or not preview.impacts.is_empty()
			or preview.motion.revision != revision or _world.geometry().revision != revision
			or _world.checkpoint() != checkpoint):
		return false
	var body := WorldMomentum.create(2.0, 0.0)
	var moved := _field.advance_movable(PILLAR, 2, {FOE: body})
	if moved == null or moved.collisions.size() != 1:
		return false
	var hit := moved.collisions[0]
	if (preview.motion.stopped_by[0].proof.order_against(hit.contact.proof) != RealmCircleTime.Order.SAME
			or preview.motion.stopped_by[0].mover_shape != hit.contact.mover_shape
			or preview.motion.finish.y != moved.route.motion.finish.y):
		return false
	var at := CombatInstant.at_contact(2, hit.contact.proof)
	var step := _field.plan_contact_step(2, [], moved.collisions)
	if step == null or step.next_due() == null or step.next_due().order_against(at) != RealmCircleTime.Order.SAME:
		return false
	var settled := step.settle_next()
	if step.next_due() != null or step.settle_next() != null:
		return false
	var resting := _field.advance_movable(PILLAR, 3, {FOE: body})
	if settled == null or settled.creature_impacts.size() != 1 or resting == null:
		return false
	_facts["mover_shape"] = hit.contact.mover_shape
	_facts["target"] = hit.contact.entity
	_facts["credit"] = hit.impact.primary.owner
	_facts["debit_amount"] = settled.creature_impacts[0].damage.native_at_scale(0)
	_facts["resting_impacts"] = resting.collisions.size()
	_facts["delta"] = snappedf(moved.route.motion.finish.y - _start.y, 0.000001)
	return (hit.contact.entity == FOE and hit.contact.mover_shape == 2 and hit.impact.primary.owner == &"host"
		and hit.transferred and body.velocity().y > 0.0 and resting.collisions.is_empty()
		and is_equal_approx(moved.route.motion.finish.y - _start.y, 16.0))


func _route() -> bool:
	var moved := _world.move_route_solid(PILLAR, _point(75, 58))
	if moved == null:
		return false
	var exit := _world.physical_route(WorldTopology.ENTRY, WorldTopology.RETURN_EXIT)
	_facts["clamped"] = moved.route_limited
	_facts["contacts"] = moved.motion.stopped_by.size()
	_facts["exit_reachable"] = not exit.is_empty()
	_facts["delta"] = snappedf(moved.motion.finish.x - _start.x, 0.000001)
	return moved.route_limited and moved.motion.stopped_by.is_empty() and not exit.is_empty() and _facts["delta"] > 0.0


func _same_shape_after_reopen() -> bool:
	var saved := _world.checkpoint()
	var reopened := WorldExploration.restore(saved, [&"host"])
	var centers: Array[Array] = []
	for slot: int in _world.geometry().circle_slots(PILLAR):
		var at := _world.geometry().circle_center(PILLAR, slot)
		centers.append([at.x, at.y])
	_facts["centers"] = centers
	_facts["reopened"] = reopened != null and reopened.checkpoint() == saved
	return centers.size() == 3 and _facts["reopened"]


func _capture_frame(file: String) -> void:
	queue_redraw()
	if not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save.bind(file), CONNECT_ONE_SHOT)


func _save(file: String) -> void:
	_capture_ok = get_viewport().get_texture().get_image().save_png(_capture.path_join(file)) == OK and _capture_ok


func _draw() -> void:
	if _target == null:
		return
	var title := "Fallen Pillar / Tip impact" if _mode == "impact" else "Fallen Pillar / Rescue clearance"
	draw_string(ThemeDB.fallback_font, Vector2(305, 69), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, INK)
	draw_rect(Rect2(_screen(_point(-128, -128)), Vector2.ONE * 256 * SCALE), Color("#30403e"))
	for mark: int in range(-96, 128, 32):
		draw_line(_screen(_point(mark, -128)), _screen(_point(mark, 128)), Color("#394946"))
		draw_line(_screen(_point(-128, mark)), _screen(_point(128, mark)), Color("#394946"))
	var geometry := _world.geometry()
	for slot: int in geometry.circle_slots(PILLAR):
		var at := geometry.circle_center(PILLAR, slot)
		draw_circle(_screen(at), geometry.circle_radius(PILLAR, slot) * SCALE, STONE, true, -1.0, true)
	for slot: int in geometry.circle_slots(PILLAR):
		var at := geometry.circle_center(PILLAR, slot)
		draw_circle(_screen(at), 3.0, Color("#f1c48f"), true, -1.0, true)
	var creature := _mode == "impact"
	var radius := 3.0 if creature else WorldExploration.STARTER_RADIUS
	draw_circle(_screen(_target), radius * SCALE, Color("#83d9aa"), creature, -1.0 if creature else 2.0, true)


func _point(x: float, y: float) -> RealmSweep.Point:
	return RealmSweep.Point.new(_entry.x + x, _entry.y + y)


func _screen(at: RealmSweep.Point) -> Vector2:
	return Vector2(640, 382) + SCALE * Vector2(at.x - _entry.x, at.y - _entry.y)


func _finish(passed: bool) -> void:
	set_physics_process(false)
	print("C24_PILLAR ", JSON.stringify({"passed": passed, "mode": _mode, "facts": _facts}, "", true, true))
	get_tree().quit(0 if passed else 1)
