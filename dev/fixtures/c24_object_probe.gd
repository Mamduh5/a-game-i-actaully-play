extends Node2D
## Controlled C24 evidence for warning, cover, exit and entry during a collapse.

const Catalog := preload("res://src/world/objects/world_objects.tres")
const Realm := &"silent_garden"
const CreatureMask := 2
const Scale := 3.25
const Pillar := &"pillar"
const Cover := &"cover"
const Escaping := &"escaping"
const Occluded := &"occluded"
const Arrival := &"arriving"
const Cause := &"collapse_fault"

var _world: WorldExploration
var _field: WorldObjectField
var _entry: RealmSweep.Point
var _effect: WorldObjectField.EffectContact
var _facts: Array[Array] = []
var _tick: int
var _captures: String
var _capture_ok := true


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] in ["release", "collect", "spent"]:
		set_physics_process(false)
		var passed := _stock_phase(args[0], args[1])
		print("C24_STOCK ", JSON.stringify({"phase": args[0], "passed": passed, "facts": _facts}))
		get_tree().quit(0 if passed else 1)
		return
	if args.size() != 1 or not DirAccess.dir_exists_absolute(args[0]):
		_finish(false)
		return
	if DisplayServer.get_name() != "headless":
		_captures = args[0]
	var layout := WorldTopology.generate_optional(7, Realm)
	_world = WorldExploration.create(layout, [&"host"])
	_field = WorldObjectField.create(_world, Catalog, CreatureMask)
	_entry = layout.center(WorldTopology.ENTRY)
	if (_field == null or not _field.place(Pillar, &"brittle_pillar", _point(-42, 42))
			or not _world.place_route_solid(Cover, _point(-16, 42), 5.0)
			or not _body(Escaping, -42, 15) or not _body(Occluded, 2, 42)):
		_finish(false)


## Each stock phase is a separate native process sharing only a Variant file.
func _stock_phase(phase: String, directory: String) -> bool:
	if not DirAccess.dir_exists_absolute(directory):
		return false
	if phase == "release":
		_world = WorldExploration.create(WorldTopology.generate_optional(7, Realm), [&"host"])
	else:
		var prior := "released.bin" if phase == "collect" else "spent.bin"
		var input := FileAccess.open(directory.path_join(prior), FileAccess.READ)
		if input == null:
			return false
		var saved: Variant = input.get_var(false)
		if not saved is Dictionary:
			return false
		_world = WorldExploration.restore(saved, [&"host"])
	if _world == null:
		return false
	_field = WorldObjectField.create(_world, Catalog, CreatureMask)
	_entry = _world.module_center(WorldTopology.ENTRY)
	if _field == null:
		return false
	var id := &"garden_cache"
	if phase == "release":
		if not _field.place(id, &"sealed_cache", _point(48, 0)) or not _field.discover(id):
			return false
		var proof := _world.geometry().certify_circle_snapshot(Realm, _point(48, 0), 0.0, WorldExploration.BLOCKER)
		if proof == null or not proof.unresolved.is_empty() or proof.contacts.size() != 1:
			return false
		var strike := WorldObjectField.ContactDamage.new()
		strike.contact = proof.contacts[0]
		strike.kind = CombatAction.Damage.PHYSICAL
		strike.amount = Quantity.from_count(20)
		strike.neutral_cause = &"fixture"
		var posted := _field.settle_contacts(Realm, CombatInstant.at_tick(1), 1, [strike])
		if posted == null or posted.damage.size() != 1 or not posted.damage[0].destroyed:
			return false
		_facts.append(["destroyed", String(id)])
	else:
		if _field.place(id, &"sealed_cache", _point(48, 0)) or not _body(&"host", 18, 0):
			return false
		if not _world.place_route_solid(Cover, _point(32, 0), 5.0):
			return false
		if _field.take_contents(id, &"host", 0, 30.0) != null or not _world.remove_route_solid(Cover):
			return false
		var contents := _field.take_contents(id, &"host", 0, 30.0)
		if phase == "spent":
			_facts.append(["spent", contents == null])
			return contents == null
		if contents == null or contents.item != &"ordinary_currency" or contents.amount.native_at_scale(0) != 8:
			return false
		_facts.append(["collected", String(contents.item), contents.amount.native_at_scale(0)])
	var filename := "released.bin" if phase == "release" else "spent.bin"
	var output := FileAccess.open(directory.path_join(filename), FileAccess.WRITE)
	return output != null and output.store_var(_world.checkpoint(), false)


func _physics_process(_delta: float) -> void:
	_tick += 1
	match _tick:
		2:
			if not _start_collapse():
				_finish(false)
				return
		20:
			if (not _world.geometry().commit_circle_pose(Escaping, 0, _point(-42, -36))
					or not _body(Arrival, -41, 70)):
				_finish(false)
				return
		38:
			if not _resolve_collapse():
				_finish(false)
				return
	queue_redraw()
	if _tick in [5, 33, 40] and not _captures.is_empty():
		RenderingServer.frame_post_draw.connect(_capture.bind(_tick), CONNECT_ONE_SHOT)
	if _tick == 44:
		_finish(_capture_ok and _facts == [["warning", 2, 38], ["contact", 38, "arriving", "collapse_fault"]])


func _start_collapse() -> bool:
	var geometry := _world.geometry()
	var proof := geometry.certify_circle_snapshot(Realm, geometry.circle_center(Pillar, 0),
		0.0, WorldExploration.BLOCKER)
	if proof == null or proof.contacts.size() != 1:
		return false
	var strike := WorldObjectField.ContactDamage.new()
	strike.contact = proof.contacts[0]
	strike.kind = CombatAction.Damage.PHYSICAL
	strike.amount = Quantity.from_count(30)
	strike.neutral_cause = Cause
	var result := _field.settle_contacts(Realm, CombatInstant.at_tick(_tick), _tick, [strike])
	var warnings := _field.warnings()
	if result == null or result.damage.size() != 1 or not result.damage[0].destroyed or warnings.size() != 1:
		return false
	_facts.append(["warning", _tick, warnings[0].due.tick])
	return true


func _resolve_collapse() -> bool:
	var result := _field.settle_reactions(CombatInstant.at_tick(_tick))
	if result == null or result.creature_effects.size() != 1 or not _field.warnings().is_empty():
		return false
	_effect = result.creature_effects[0]
	if (_effect.reaction.origin != null or _effect.reaction.kind != CombatAction.Damage.PHYSICAL
			or _effect.impulse.y <= 0.0 or _world.geometry().circle_center(Cover, 0) == null):
		return false
	_facts.append(["contact", _tick, String(_effect.contact.entity), String(_effect.reaction.neutral_cause)])
	return true


func _draw() -> void:
	if _field == null:
		return
	draw_rect(Rect2(0, 0, 1280, 720), Color("#252932"))
	draw_rect(Rect2(54, 135, 1172, 532), Color("#363d47"))
	_label(Vector2(54, 64), "Brittle Pillar", 28)
	var warnings := _field.warnings()
	if not warnings.is_empty():
		var area := warnings[0]
		draw_arc(_pixel(area.center), area.radius * Scale, 0, TAU, 96, Color("#eac89c"), 4.0, true)
		_label(Vector2(54, 104), "Collapse warning", 21)
	elif _effect != null:
		var reached := _world.geometry().circle_center(_effect.contact.entity, _effect.contact.shape)
		draw_circle(_pixel(reached), 22.0, Color("#edb382"), false, 4.0, true)
		_label(Vector2(54, 104), "Impact reached the arrival", 21)
	_draw_body(Pillar, "Pillar", Color("#d1baa3"), Vector2(-20, 35))
	_draw_body(Cover, "Cover", Color("#bab4a5"), Vector2(-17, 38))
	_draw_body(Escaping, "Escaping", Color("#99c5b5"), Vector2(18, -10))
	_draw_body(Occluded, "Behind cover", Color("#9cb5d2"), Vector2(20, 6))
	_draw_body(Arrival, "Arrival", Color("#e3a391"), Vector2(26, 6))


func _draw_body(id: StringName, name: String, color: Color, label_offset: Vector2) -> void:
	var geometry := _world.geometry()
	var center := geometry.circle_center(id, 0)
	if center != null:
		var at := _pixel(center)
		draw_circle(at, geometry.circle_radius(id, 0) * Scale, color, true, -1.0, true)
		_label(at + label_offset, name, 18)


func _label(at: Vector2, caption: String, size: int) -> void:
	draw_string(ThemeDB.fallback_font, at, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("#f2ead9"))


func _body(id: StringName, x: float, y: float) -> bool:
	return _world.geometry().add_circle(id, 0, _point(x, y), 4.0, CreatureMask)


func _point(x: float, y: float) -> RealmSweep.Point:
	return RealmSweep.Point.new(_entry.x + x, _entry.y + y)


func _pixel(point: RealmSweep.Point) -> Vector2:
	return Vector2(630, 308) + Vector2(point.x - _entry.x, point.y - _entry.y) * Scale


func _capture(tick: int) -> void:
	var file := _captures.path_join("collapse-%d.png" % tick)
	_capture_ok = get_viewport().get_texture().get_image().save_png(file) == OK and _capture_ok


func _finish(passed: bool) -> void:
	set_physics_process(false)
	print("C24_COLLAPSE ", JSON.stringify({"passed": passed, "facts": _facts}))
	get_tree().quit(0 if passed else 1)
