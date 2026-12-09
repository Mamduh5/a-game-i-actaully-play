extends Control
## Local development entry point binding the Kite Weir to the solo authority.

const Site := preload("illustrated/court.gd")
const Trial := preload("trial.gd")
const CombatView := preload("illustrated/ink.gd")
const Figure := preload("illustrated/player_figure.gd")
const SHADOW := preload("shadow.gdshader")
const HD := Vector2(1920.0, 1080.0)
const FACTOR := 0.7071067811865476
const RULER := 1.80
const DISTANCE := 25.5
const FOOT_Y := 0.741
const VIEW_SIZES := [60.0, 75.0, 90.0]
const HEROES: Array[StringName] = [&"H01", &"H02", &"H03"]
const WEAPONS: Array[StringName] = [&"W01", &"W02", &"W03"]
const RUNES: Array[Array] = [[&"", &""], [&"R01", &""], [&"R02", &""], [&"R03", &""],
	[&"R01", &"R02"], [&"R01", &"R03"], [&"R02", &"R03"]]

var stage := SubViewport.new()
var site := Site.new()
var camera := Camera3D.new()
var trial := Trial.new()
var combat := CombatView.new()
var view: StarterEncounter.View
var group_size := 1
var hero := &"H01"
var weapon := &"W01"
var runes: Array[StringName] = [&"", &""]
var accepted_hits: Array[Dictionary] = []
var review_frame := false
var adapter_failed := false
var scene_light := Environment.new()
var night := 0.0
var after_dark := false
var reduced := false
var lens := 1
var cover_count := 0
var travel := 0.0
var walk_frames: Dictionary[int, bool] = {}
var heading := Vector2.DOWN

var _world := Node3D.new()
var _view := TextureRect.new()
var _foot := Node3D.new()
var candidate_script: Script
var candidate_label := ""
var candidate_identity: Dictionary = {}
var _figure: Figure
var _shade := MeshInstance3D.new()
var _info := RichTextLabel.new()
var _badge := Label.new()
var _settings := HBoxContainer.new()
var _encounter: OptionButton
var _router := PlayerInputRouter.new()
var _review_point := Vector2.INF
var _stride := 0.0
var _clock := 0.0
var _follow := Vector3.ZERO


func _ready() -> void:
	get_window().title = "Kite Weir | Expressive Illustrated Fantasy"
	stage.size = Vector2i(HD)
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.msaa_3d = Viewport.MSAA_2X
	add_child(stage)
	stage.add_child(_world)
	_world.add_child(site)
	var environment := WorldEnvironment.new()
	scene_light.background_mode = Environment.BG_COLOR
	environment.environment = scene_light
	_world.add_child(environment)
	_world.add_child(camera)
	camera.near = 0.12
	camera.far = 96.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.current = true
	_world.add_child(_foot)
	_build_character()
	_figure = candidate_script.new() as Figure if candidate_script != null else Figure.new()
	_foot.add_child(_figure)
	_world.add_child(combat)
	combat.site = site
	combat.trial = trial
	_router.world_from_viewport = _world_from_viewport
	add_child(_router)
	_view.texture = stage.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_make_interface()
	restart(group_size)
	if "--style-smoke" in OS.get_cmdline_user_args() and not adapter_failed:
		print("STYLE-01B ready profile=%s render=%s watchers=%d diagnostics=%s" % [
			OS.get_user_data_dir().get_file(), RenderingServer.get_current_rendering_method(),
			view.others.size(), str(combat.diagnostics)])


func restart(count: int) -> void:
	group_size = count
	_router.clear_focus()
	accepted_hits.clear()
	if not trial.open(count, hero, weapon, runes):
		_fail("Could not assemble the production encounter.")
		return
	combat.setup(count)
	_figure.loadout(hero, weapon)
	view = trial.authority.view_for(Trial.SEAT)
	if view == null:
		_fail("The authority did not publish an opening view.")
		return
	heading = Vector2.DOWN
	_stride = 0.0
	_follow = player_foot()
	if _encounter != null:
		_encounter.select([1, 3, 6].find(count))
	_present(0.0)


func lock_review_frame(at: Vector2, clock: float = 12.0) -> void:
	set_process(false)
	set_physics_process(false)
	review_frame = true
	_review_point = at
	_follow = Site.world(at)
	_clock = clock
	_present(0.0)


func _fail(message: String) -> void:
	adapter_failed = true
	set_physics_process(false)
	set_process(false)
	push_error(message)
	_badge.text = message


func _build_character() -> void:
	var ellipse := PlaneMesh.new()
	ellipse.size = Vector2(1.33, 0.84)
	_shade.mesh = ellipse
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = SHADOW
	_shade.material_override = mat
	_foot.add_child(_shade)
	_shade.position = Vector3(0.16, 0.033, 0.07)


func _make_interface() -> void:
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.scroll_active = false
	_info.add_theme_font_size_override("normal_font_size", 16)
	_info.add_theme_color_override("default_color", Color("#f7e9d9"))
	_info.add_theme_color_override("font_outline_color", Color("#33323e"))
	_info.add_theme_constant_override("outline_size", 6)
	_info.position = Vector2(26.0, 18.0)
	_info.size.x = 760.0
	_info.text = "[font_size=28][color=#f2d39d]Kite Weir[/color][/font_size]\nWASD / right-click move · Q selects · Left-click hero ability · Auto weapon attacks\nN light · K graphics · 1–3 framing · F4 diagnostics · H hide · Esc exit"
	add_child(_info)
	var panel := PanelContainer.new()
	panel.position = Vector2(26.0, 113.0)
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color("#213948f0")
	backing.set_content_margin_all(8.0)
	backing.set_corner_radius_all(3)
	backing.border_color = Color("#9d8061")
	backing.border_width_bottom = 2
	panel.add_theme_stylebox_override("panel", backing)
	add_child(panel)
	panel.add_child(_settings)
	_settings.add_theme_constant_override("separation", 8)
	var hero_picker := _selector(["The Undying", "The Acrobat", "The Conductor"], _choose_hero)
	hero_picker.select(HEROES.find(hero))
	if candidate_script != null:
		hero_picker.set_item_text(hero_picker.selected, candidate_label)
		hero_picker.disabled = true
	_selector(["Sword", "Bow", "Magic Staff"], _choose_weapon).select(WEAPONS.find(weapon))
	_selector(["No runes", "Bleed", "Lightning", "Force", "Bleed + Lightning", "Bleed + Force", "Lightning + Force"], _choose_runes).select(RUNES.find(runes))
	_encounter = _selector(["Single Watcher", "Three Watchers", "Six Watchers"], _choose_encounter)
	var reset := Button.new()
	reset.text = "Restart"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func() -> void: restart(group_size))
	_settings.add_child(reset)
	add_child(_badge)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.add_theme_color_override("font_color", Color("#f5e2cc"))
	_badge.add_theme_color_override("font_outline_color", Color("#33313c"))
	_badge.add_theme_constant_override("outline_size", 6)
	_badge.position = Vector2(28.0, 170.0)


func _selector(labels: PackedStringArray, use: Callable) -> OptionButton:
	var control := OptionButton.new()
	control.focus_mode = Control.FOCUS_NONE
	for label: String in labels:
		control.add_item(label)
	control.item_selected.connect(use)
	_settings.add_child(control)
	return control


func _choose_hero(index: int) -> void:
	hero = HEROES[index]
	restart(group_size)


func _choose_weapon(index: int) -> void:
	weapon = WEAPONS[index]
	restart(group_size)


func _choose_runes(index: int) -> void:
	runes.assign(RUNES[index])
	restart(group_size)


func _choose_encounter(index: int) -> void:
	restart([1, 3, 6][index])


func show_controls(value: bool) -> void:
	_info.visible = value
	_settings.get_parent().visible = value
	_badge.visible = value


func player() -> Vector2:
	return trial.to_site(view.player.at)


func player_foot() -> Vector3:
	return Site.world(player())


func set_graphics(value: bool) -> void:
	reduced = value
	stage.msaa_3d = Viewport.MSAA_DISABLED if reduced else Viewport.MSAA_2X
	stage.size = Vector2i(1440, 810) if reduced else Vector2i(HD)


func set_night(value: bool, instant: bool = false) -> void:
	after_dark = value
	if instant:
		night = float(value)


func _physics_process(delta: float) -> void:
	if view.defeated:
		return
	var previous := player()
	if not trial.step(_router.drain()):
		_fail("Solo authority failed at tick %d (%s)." % [trial.authority.next_tick(), trial.authority.fault()])
		return
	view = trial.authority.view_for(Trial.SEAT)
	if view == null:
		_fail("The authority did not publish its closed view.")
		return
	_figure.observe(view, trial)
	var step := player() - previous
	if step.length_squared() > 0.000001:
		heading = step.normalized()
		travel += step.length()
		_stride += delta
		walk_frames[floori(_stride * 12.0) % 6] = true
	else:
		_stride = 0.0
	for event: Dictionary in trial.authority.closed_result()["outcomes"]:
		if event.has("family") and event.get("damage", false):
			accepted_hits.append(event)
	for impact: StarterEncounter.ImpactInk in view.impact_ink:
		if impact.target == Trial.SEAT:
			_figure.hit_tick = view.tick
	combat.observe(view)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_N: set_night(not after_dark)
		KEY_F1: restart(1)
		KEY_F2: restart(3)
		KEY_F3: restart(6)
		KEY_F4: combat.diagnostics = not combat.diagnostics
		KEY_K: set_graphics(not reduced)
		KEY_H: show_controls(not _info.visible)
		KEY_1: lens = 0
		KEY_2: lens = 1
		KEY_3: lens = 2
		KEY_ESCAPE: get_tree().quit()


func _process(delta: float) -> void:
	_clock += delta
	night = move_toward(night, float(after_dark), delta * 0.60)
	_present(delta)


func _present(delta: float) -> void:
	var foot := Site.world(_review_point) if review_frame else player_foot()
	_follow = _follow.lerp(foot, 1.0 - exp(-delta * 13.5))
	var rise := RULER * FACTOR
	var focal := float(VIEW_SIZES[lens]) * (DISTANCE - rise) / rise + HD.y * (FOOT_Y - 0.5)
	var view_height := HD.y * DISTANCE / focal
	var focus := _follow + Vector3(0.0, FACTOR, -FACTOR) * view_height * (FOOT_Y - 0.5)
	camera.fov = rad_to_deg(2.0 * atan(view_height / (2.0 * DISTANCE)))
	camera.look_at_from_position(focus + Vector3(0.0, FACTOR, FACTOR) * DISTANCE, focus, Vector3.UP)
	_foot.position = foot
	_shade.visible = hero != &"H03"
	_figure.pose(view, delta, night, heading, _stride > 0.0)
	scene_light.background_color = Color("#c2d5c7").lerp(Color("#3e4c6b"), night)
	site.present(_clock, night, reduced)
	cover_count = site.update_cover(camera, foot, delta)
	combat.draw_closed_view(view, reduced, night, review_frame, delta)
	var status := "%s   ·   %s   ·   HP %.1f/%.0f" % ["Night" if after_dark else "Day",
		"Reduced" if reduced else "Full", display_amount(view.player.hp), display_amount(view.player.maximum)]
	if hero == &"H01":
		status += "   ·   Harvest %.1f   ·   Siphon %.1f" % [display_amount(view.harvest), display_amount(view.siphon)]
	elif hero == &"H03":
		status += "   ·   Resonance %d/%d" % [view.resonance, view.resonance_cap]
	status += "   ·   Ability ready" if view.manual_ready else "   ·   Ability recovering"
	var remaining := group_size
	for event: Dictionary in accepted_hits:
		if event.get("eliminated", false) and event["target"] != Trial.SEAT:
			remaining -= 1
	if view.cleared:
		status += "   ·   Court clear"
	elif view.defeated:
		status += "   ·   Defeated"
	else:
		status += "   ·   %d remaining" % remaining
	_badge.text = status


static func display_amount(value: Quantity) -> float:
	return float(Quantity.round_ratio(value, Quantity.from_count(1), 1).native_at_scale(1)) / 10.0


func _display_area() -> Rect2:
	var fit := minf(size.x / HD.x, size.y / HD.y)
	return Rect2((size - HD * fit) * 0.5, HD * fit)


func window_point(p: Vector2) -> Vector2:
	var drawn := _display_area()
	return drawn.position + camera.unproject_position(Site.world(p)) * drawn.size / Vector2(stage.size)


func _world_from_viewport(window_position: Vector2) -> RealmSweep.Point:
	var site_point := _pick(window_position)
	return trial.to_game(site_point) if Trial.BOUNDS.has_point(site_point) else null


func _pick(window_position: Vector2) -> Vector2:
	var drawn := _display_area()
	if not drawn.has_point(window_position):
		return Vector2.INF
	var view_at := (window_position - drawn.position) * Vector2(stage.size) / drawn.size
	var origin := camera.project_ray_origin(view_at)
	var ray := camera.project_ray_normal(view_at)
	var previous := 0.0
	for step: int in range(1, 251):
		var distance := float(step) * 0.28
		var at := origin + distance * ray
		if at.y <= Site.height(Vector2(at.x, at.z)):
			for index: int in 10:
				var mid := (previous + distance) * 0.5
				at = origin + ray * mid
				if at.y > Site.height(Vector2(at.x, at.z)):
					previous = mid
				else:
					distance = mid
			return Vector2(at.x, at.z)
		previous = distance
	return Vector2.INF
