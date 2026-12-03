extends Control
## Local art fixture. The logical plane feeds the same circle mover as the starter run.

const Actor := preload("res://dev/fixtures/art_01/preview_actor.gd")
const Reference := preload("scale_reference.gd")
const RULES: StarterCombatRules = preload("res://src/catalog/starter_combat.tres")

enum Station { YARD, PASSAGES, CANOPY }
enum Lens { WIDE, DEFAULT, CLOSE, INSPECT, PLATE, PRODUCTION }

const LENS_NAMES := ["Wide", "Default", "Close", "Inspection", "Tree study", "Current solo scale"]
const LENS_HEIGHTS := [60.0, 75.0, 90.0, 150.0, 48.0]
const STATION_NAMES := ["Scale yard", "Doorway & passages", "Ancient tree"]
const STATION_NOTES := ["Projected heights and starter encounter spacing",
	"Try each opening from the south. G shows the starter collision disk.",
	"Walk behind the trunk. O toggles foreground fade."]
const FRAME := Rect2(0, 96, 1280, 564)
const PLOT_METRES := Rect2(-18, -14, 36, 28)
const STARTER_STAGE_SCALE := 1.9 # SoloStarterRun._ready, prior to window stretch.
const STARTER_WARNING_RADIUS := 24.0 # SoloStarterRun._enemy, static example only.
const SOLID := WorldExploration.SEALED_BLOCKER
const DISK := WorldExploration.STARTER_RADIUS
const PLAYER := &"calibration_actor"
const REALM := &"art02_plot"
const DOOR_WIDTH_METRES := 1.35
const PASSAGE_WIDTH_METRES := 1.8
const TIGHT_WIDTH_METRES := 1.0
const TRUNK_RADIUS_METRES := 0.65
const DOOR_X := -4.4
const TIGHT_X := 4.4
const INK := Color("#343932")
const MUTED := Color("#696858")
const PAPER := Color("#f5f0e4")
const FIELD := Color("#f0e9db")
const RULE := Color("#c5bba6")
const SAGE := Color("#596d5c")
const THREAT := Color("#94513c")

@onready var canvas: SubViewport = $Canvas
@onready var _stage: Node2D = $Canvas/Stage
@onready var _paper: Node2D = $Canvas/Paper
@onready var _ground: Node2D = $Canvas/Stage/Ground
@onready var _subjects: Node2D = $Canvas/Stage/Subjects
@onready var _guides: Node2D = $Canvas/Stage/Guides
@onready var _hud: Node2D = $Canvas/Hud

var station := Station.YARD
var lens := Lens.DEFAULT
var show_guides := false
var fade_foreground := true
var idle_bounds: Rect2i
var _gameplay_lens := Lens.DEFAULT
var _previous_lens := Lens.DEFAULT
var _show_ranges := true
var _actor := Actor.new()
var _refs: Array[Reference] = []
var _trunk: Reference
var _edges: Array[RealmOutline.Edge] = []
var _geometry: RealmGeometry
var _controls := PlayerControlState.new()
var _heading := Vector2(1, 1).normalized()
var _stride := -1.0
var _title_font := SystemFont.new()


func _ready() -> void:
	var display: TextureRect = $Display
	display.texture = canvas.get_texture()
	_title_font.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	var idle: AtlasTexture = Actor.VESSEL.frames.get_frame_texture(&"idle_front", 0)
	var image := idle.atlas.get_image().get_region(Rect2i(idle.region))
	# Authored alpha at half coverage excludes translucent edge fringe from the sizing datum.
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a >= 0.5:
				var pixel := Vector2i(x, y)
				if idle_bounds.has_area():
					idle_bounds = idle_bounds.expand(pixel + Vector2i.ONE).expand(pixel)
				else:
					idle_bounds = Rect2i(pixel, Vector2i.ONE)
	if not idle_bounds.has_area():
		push_error("ART-02 needs the imported Undying front idle frame.")
		set_physics_process(false)
		return
	_paper.draw.connect(func() -> void: _paper.draw_rect(FRAME, FIELD))
	_ground.draw.connect(_draw_ground)
	_guides.draw.connect(_draw_guides)
	_hud.draw.connect(_draw_hud)
	_actor.name = "Undying"
	_subjects.add_child(_actor)
	select_station(Station.YARD)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_1: select_lens(Lens.WIDE)
		KEY_2: select_lens(Lens.DEFAULT)
		KEY_3: select_lens(Lens.CLOSE)
		KEY_0: select_lens(Lens.PRODUCTION)
		KEY_I: select_lens(_previous_lens if lens == Lens.INSPECT else Lens.INSPECT)
		KEY_G: show_guides = not show_guides
		KEY_O: fade_foreground = not fade_foreground
		KEY_T: _show_ranges = not _show_ranges
		KEY_TAB: select_station(((int(station) + 1) % STATION_NAMES.size()) as Station)
		KEY_R: place_actor(_station_start())
		_: return
	get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	var east := Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
	var west := Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
	var south := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var north := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var axis := Vector2(float(east) - float(west), float(south) - float(north))
	if axis != Vector2.ZERO:
		_heading = Reference.project_ground(axis).normalized()
	var before := player_position()
	_controls.apply(PlayerCommand.new(PlayerCommand.MOVE_AXES, axis.x, axis.y))
	var finish := _controls.step(_geometry, PLAYER, 0, WorldExploration.BLOCKER,
		PlayerControlState.REFERENCE_SPEED, 1.0 / 60.0)
	var moving := finish != null and Vector2(finish.x, finish.y).distance_squared_to(before) > 0.000001
	_stride = maxf(_stride, 0.0) + 1.0 / 60.0 if moving else -1.0
	_present()


func select_station(next: Station) -> void:
	station = next
	for reference: Reference in _refs:
		_subjects.remove_child(reference)
		reference.queue_free()
	_refs.clear()
	_trunk = null
	_edges.clear()
	_geometry = RealmGeometry.new(REALM)
	_register_box(PLOT_METRES)
	match station:
		Station.YARD: _build_yard()
		Station.PASSAGES: _build_passages()
		Station.CANOPY:
			_trunk = _reference(Reference.Kind.TREE, "Ancient tree", "25 m high", Vector2.ZERO, Vector3(8.8, 0, 25))
	var start := _station_start() * Reference.UNITS_PER_METRE
	var added := _geometry.add_circle(PLAYER, 0, RealmSweep.Point.new(start.x, start.y), DISK, StarterEncounter.PLAYER_BODY)
	assert(added)
	place_actor(_station_start())
	select_lens(Lens.PLATE if station == Station.CANOPY else _gameplay_lens)
	_ground.queue_redraw()


func select_lens(next: Lens) -> void:
	if lens != Lens.INSPECT:
		_previous_lens = lens
	lens = next
	if lens in [Lens.WIDE, Lens.DEFAULT, Lens.CLOSE, Lens.PRODUCTION]:
		_gameplay_lens = lens
	var base := float(idle_bounds.size.y) / Actor.VESSEL.pixels_per_unit
	var stretch := canvas.get_stretch_transform().get_scale().y
	var factor: float = STARTER_STAGE_SCALE if lens == Lens.PRODUCTION else LENS_HEIGHTS[lens] / (base * stretch)
	_stage.scale = Vector2.ONE * factor
	_present()


func place_actor(metres: Vector2) -> void:
	var point := metres * Reference.UNITS_PER_METRE
	var moved := _geometry.commit_circle_pose(PLAYER, 0, RealmSweep.Point.new(point.x, point.y))
	assert(moved)
	_heading = Vector2(1, 1).normalized()
	_stride = -1.0
	_present()


func player_position() -> Vector2:
	var point := _geometry.circle_center(PLAYER, 0)
	return Vector2(point.x, point.y)


func hero_screen_anchor() -> Vector2:
	return _stage.transform * _actor.position


func camera_scale() -> Vector2:
	return _stage.scale * canvas.get_stretch_transform().get_scale()


func tree_opacity() -> float:
	return _trunk.modulate.a


func _station_start() -> Vector2:
	match station:
		Station.PASSAGES: return Vector2(DOOR_X, 1.6)
		Station.CANOPY: return Vector2(-4.3, -0.84)
		_: return Vector2.ZERO


func _build_yard() -> void:
	_reference(Reference.Kind.HOUSE, "Small house", "6 × 8 m  /  5 m high", Vector2(-9.2, 3.5), Vector3(6, 8, 5))
	_reference(Reference.Kind.BUILDING, "Two-storey building", "8 m high", Vector2(10.25, 3.7), Vector3(3.8, 3.5, 8))
	_reference(Reference.Kind.TREE, "Ordinary tree", "12 m high", Vector2(6.1, 4.0), Vector3(3.7, 0, 12))
	_reference(Reference.Kind.CRATE, "Wooden crate", "0.8 m cube", Vector2(3.65, -3.45), Vector3(0.8, 0.8, 0.8))
	_reference(Reference.Kind.DOORWAY, "Human doorway", "2.2 m clear height", Vector2(-3.15, -0.6), Vector3(DOOR_WIDTH_METRES, 0.36, 2.2))
	_reference(Reference.Kind.SMALL, "Small enemy", "1 m", Vector2(-9.4, 6.55), Vector3(0.64, 0, 1))
	_reference(Reference.Kind.HUMAN, "Human-sized enemy", "1.8 m", Vector2(-5.2, 6.55), Vector3(0.60, 0, 1.8))
	_reference(Reference.Kind.MONSTER, "Large monster", "4 m", Vector2(-1.2, 6.55), Vector3(1.75, 0, 4))
	_reference(Reference.Kind.BOSS, "Large boss", "8 m", Vector2(3.05, 6.55), Vector3(3.2, 0, 8))


func _build_passages() -> void:
	_reference(Reference.Kind.DOORWAY, "Doorway", "2.2 m high  /  1.35 m gap", Vector2(DOOR_X, 0), Vector3(DOOR_WIDTH_METRES, 0.36, 2.2))
	_reference(Reference.Kind.PASSAGE, "Open passage", "1.80 m gap", Vector2.ZERO, Vector3(PASSAGE_WIDTH_METRES, 0.75, 0.58))
	_reference(Reference.Kind.PASSAGE, "Tight passage", "1.00 m gap", Vector2(TIGHT_X, 0), Vector3(TIGHT_WIDTH_METRES, 0.75, 0.58))


func _reference(kind: Reference.Kind, title: String, dimensions: String, at: Vector2,
		size_metres: Vector3) -> Reference:
	var sample := Reference.new()
	sample.kind = kind
	sample.title = title
	sample.dimensions = dimensions
	sample.size_metres = size_metres
	sample.position = Reference.project_ground(at * Reference.UNITS_PER_METRE)
	_subjects.add_child(sample)
	_refs.append(sample)
	var half := size_metres.x * 0.5
	match kind:
		Reference.Kind.HOUSE, Reference.Kind.BUILDING, Reference.Kind.CRATE:
			_register_box(Rect2(at - Vector2(half, size_metres.y), Vector2(size_metres.x, size_metres.y)))
		Reference.Kind.DOORWAY, Reference.Kind.PASSAGE:
			var jamb := Reference.DOOR_JAMB_METRES if kind == Reference.Kind.DOORWAY else Reference.PASSAGE_JAMB_METRES
			_register_box(Rect2(at - Vector2(half + jamb, size_metres.y), Vector2(jamb, size_metres.y)))
			_register_box(Rect2(at + Vector2(half, -size_metres.y), Vector2(jamb, size_metres.y)))
		Reference.Kind.TREE:
			var trunk := at * Reference.UNITS_PER_METRE
			var added := _geometry.add_circle(&"trunk", 0, RealmSweep.Point.new(trunk.x, trunk.y), _trunk_radius(sample), SOLID)
			assert(added)
	return sample


func _register_box(box: Rect2) -> void:
	var lo := box.position * Reference.UNITS_PER_METRE
	var hi := box.end * Reference.UNITS_PER_METRE
	var corners := [RealmSweep.Point.new(lo.x, lo.y), RealmSweep.Point.new(hi.x, lo.y),
		RealmSweep.Point.new(hi.x, hi.y), RealmSweep.Point.new(lo.x, hi.y)]
	for index: int in corners.size():
		var edge := RealmOutline.Edge.new()
		edge.first = corners[index]
		edge.last = corners[(index + 1) % corners.size()]
		var added := _geometry.add_segment(&"plot_walls", _edges.size(), edge, SOLID, true)
		assert(added)
		_edges.append(edge)


func _present() -> void:
	_actor.position = Reference.project_ground(player_position())
	_actor.present(maxf(_stride, 0.0), _heading, _stride, -1.0, false, -1.0, -1.0, show_guides)
	var focus := Vector2(640, 390 if station == Station.YARD else 400)
	if lens == Lens.PLATE:
		focus.y = 553
	_stage.position = focus - _actor.position * _stage.scale
	var view_bounds := _visual_bounds()
	for sample: Reference in _refs:
		var overlaps := sample.position.y > _actor.position.y and sample.overlaps_cover(view_bounds)
		sample.modulate.a = 0.28 if fade_foreground and overlaps else 1.0
	_guides.queue_redraw()
	_hud.queue_redraw()


func _visual_bounds() -> Rect2:
	var offset := (Vector2(idle_bounds.position) - Actor.VESSEL.foot_pixel) / Actor.VESSEL.pixels_per_unit
	return Rect2(_actor.position + offset, Vector2(idle_bounds.size) / Actor.VESSEL.pixels_per_unit)


func _draw_ground() -> void:
	var lo := PLOT_METRES.position
	var hi := PLOT_METRES.end
	var unit := Reference.UNITS_PER_METRE
	for x: int in range(int(lo.x), int(hi.x) + 1):
		_ground.draw_line(Reference.project_ground(Vector2(x, lo.y) * unit),
			Reference.project_ground(Vector2(x, hi.y) * unit), Color(RULE, 0.53 if x % 5 == 0 else 0.23), 0.55, true)
	for y: int in range(int(lo.y), int(hi.y) + 1):
		_ground.draw_line(Reference.project_ground(Vector2(lo.x, y) * unit),
			Reference.project_ground(Vector2(hi.x, y) * unit), Color(RULE, 0.53 if y % 5 == 0 else 0.23), 0.55, true)
	for sample: Reference in _refs:
		if sample.kind in [Reference.Kind.HOUSE, Reference.Kind.BUILDING]:
			var floor_size := Reference.project_ground(Vector2(sample.size_metres.x, sample.size_metres.y) * unit)
			_ground.draw_rect(Rect2(sample.position - Vector2(floor_size.x * 0.5, floor_size.y) + Vector2(3, 4), floor_size),
				Color(INK, 0.11))
			continue
		var radius := maxf(sample.size_metres.x * 0.36, 0.33) * unit
		if sample.kind == Reference.Kind.TREE:
			radius = _trunk_radius(sample) * 1.45
		_ring(_ground, sample.position + Vector2(1.7, 0.9), radius, Color(INK, 0.09), 0.0)
	if station == Station.PASSAGES:
		for x: float in [DOOR_X, 0.0, TIGHT_X]:
			var from := Reference.project_ground(Vector2(x, 2.15) * unit)
			var to := Reference.project_ground(Vector2(x, -2.15) * unit)
			_ground.draw_dashed_line(from, to, Color(SAGE, 0.54), 0.85, 2.8, true, true)


func _draw_guides() -> void:
	if station == Station.YARD and _show_ranges:
		_ring(_guides, _actor.position, RULES.siphon_radius, Color(SAGE, 0.65), 0.75)
		var strike := Reference.project_ground(Vector2(-0.67, -2.75) * Reference.UNITS_PER_METRE)
		_ring(_guides, strike, STARTER_WARNING_RADIUS, Color(THREAT, 0.13), 0.0)
		_ring(_guides, strike, STARTER_WARNING_RADIUS, Color(THREAT, 0.92), 1.25)
		_cross(strike, THREAT)
	if not show_guides:
		return
	for edge: RealmOutline.Edge in _edges:
		var first := Reference.project_ground(Vector2(edge.first.x, edge.first.y))
		var last := Reference.project_ground(Vector2(edge.last.x, edge.last.y))
		_guides.draw_line(first, last, THREAT, 0.7, true)
	for sample: Reference in _refs:
		_cross(sample.position, MUTED)
		if sample.kind == Reference.Kind.TREE:
			_ring(_guides, sample.position, _trunk_radius(sample), THREAT, 0.8)
	_ring(_guides, _actor.position, DISK, SAGE, 0.8)
	_cross(_actor.position, SAGE)
	_guides.draw_rect(_visual_bounds(), Color(SAGE, 0.75), false, 0.55, true)


func _ring(target: Node2D, at: Vector2, radius: float, color: Color, width: float) -> void:
	target.draw_set_transform(at, 0.0, Vector2(1.0, Reference.ELEVATION_FACTOR))
	if width == 0.0:
		target.draw_circle(Vector2.ZERO, radius, color, true, -1.0, true)
	else:
		target.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 72, color, width, true)
	target.draw_set_transform(Vector2.ZERO)


func _cross(at: Vector2, color: Color) -> void:
	_guides.draw_line(at - Vector2(2.3, 0), at + Vector2(2.3, 0), color, 0.8, true)
	_guides.draw_line(at - Vector2(0, 2.3), at + Vector2(0, 2.3), color, 0.8, true)


func _trunk_radius(sample: Reference) -> float:
	return (TRUNK_RADIUS_METRES if sample.size_metres.z > 15.0 else 0.24) * Reference.UNITS_PER_METRE


func _draw_hud() -> void:
	for sample: Reference in _refs:
		var label_at := _stage.transform * sample.position
		if station == Station.PASSAGES:
			var top := sample.size_metres.y + sample.size_metres.z
			if sample.kind == Reference.Kind.DOORWAY:
				top += 0.24
			label_at.y -= top * Reference.UNITS_PER_METRE * Reference.ELEVATION_FACTOR * _stage.scale.y + 43.0
		_caption(label_at, sample.title, sample.dimensions)
	if station != Station.PASSAGES or lens == Lens.INSPECT:
		var label_at := hero_screen_anchor()
		if show_guides:
			label_at.y += DISK * Reference.ELEVATION_FACTOR * _stage.scale.y
		_caption(label_at, "The Undying", "1.8 m reference")
	_hud.draw_rect(Rect2(0, 0, 1280, FRAME.position.y), PAPER)
	_hud.draw_rect(Rect2(0, FRAME.end.y, 1280, 720 - FRAME.end.y), PAPER)
	for y: float in [FRAME.position.y, FRAME.end.y]:
		_hud.draw_line(Vector2(0, y), Vector2(1280, y), RULE, 1.0, true)
	_text("ART-02   /   THE UNDYING", Vector2(34, 25), 12, SAGE)
	_hud.draw_string(_title_font, Vector2(32, 63), "World scale & camera", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, INK)
	_text("%s  ·  %s" % [STATION_NAMES[station], STATION_NOTES[station]], Vector2(34, 84), 13, MUTED)
	var height := camera_scale().y * idle_bounds.size.y / Actor.VESSEL.pixels_per_unit
	_text("UNDYING HEIGHT AT 1920 × 1080", Vector2(937, 26), 12, MUTED)
	_text("%.0f px  ·  %s" % [height, LENS_NAMES[lens]], Vector2(936, 57), 23, INK)
	var cover := "Fade on" if fade_foreground else "Opaque foreground"
	_text("45° oblique study  ·  %s" % cover, Vector2(937, 83), 13, MUTED)
	_text("WASD / Arrows   Move     Tab   Station     R   Reset     1–3   Zoom     0   Current solo scale",
		Vector2(33, 684), 13, INK)
	var note := "I   Inspect     G   Geometry     O   Fade     T   Ranges"
	if station == Station.YARD and _show_ranges:
		note += "     ·     Siphon 90 u radius   /   Starter strike 24 u radius"
	if station == Station.PASSAGES and show_guides:
		note += "     ·     Green disk = 28 u diameter   /   Rust = blockers"
	_text(note, Vector2(33, 704), 12, MUTED)
	var scale_metres := 2.0 if lens == Lens.INSPECT else 5.0
	_draw_scale_bar(scale_metres)


func _caption(anchor: Vector2, title: String, details: String) -> void:
	if not FRAME.grow(-8.0).has_point(anchor):
		return
	var font := ThemeDB.fallback_font
	var width := maxf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x,
		font.get_string_size(details, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 12.0
	var at := Vector2(clampf(anchor.x - width * 0.5, 4.0, 1276.0 - width), anchor.y + 8)
	_hud.draw_rect(Rect2(at, Vector2(width, 32)), PAPER)
	_text(title, at + Vector2(6, 12), 13, INK)
	_text(details, at + Vector2(6, 26), 11, MUTED)


func _draw_scale_bar(metres: float) -> void:
	var end := Vector2(1247, 697)
	var start := end - Vector2(metres * Reference.UNITS_PER_METRE * _stage.scale.x, 0)
	_hud.draw_line(start, end, INK, 1.4, true)
	for point: Vector2 in [start, end]:
		_hud.draw_line(point - Vector2(0, 4), point + Vector2(0, 4), INK, 1.4, true)
	_text("%d m along X" % int(metres), start - Vector2(0, 8), 12, MUTED)


func _text(value: String, at: Vector2, font_size: int, color: Color) -> void:
	_hud.draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
