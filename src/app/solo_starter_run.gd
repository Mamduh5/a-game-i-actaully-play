class_name SoloStarterRun
extends Node2D
## Native solo composition. Input and display only see the public tick frontier.

signal end_requested

const SEAT := &"solo"
const REALM := WorldTopology.OVERWORLD
const RULES := &"V42.6/R1"
const DISPLAY_NAMES := preload("res://src/catalog/starter_roster.tres")
const OPENING_ENEMIES: Array[StringName] = [&"starter/first", &"starter/second"]
const FOLLOWUP_ENEMIES: Array[StringName] = [&"starter/followup-front", &"starter/followup-rear"]
const FIRST_ENEMY_XP := 100
const SECOND_ENEMY_XP := 110
const FOLLOWUP_DISTANCE := [278.0, 338.0]
const DIRECTIONS := ["north", "east", "south", "west"]

var authority: StarterEncounter
var _setup: RunSetup
var _floor: WorldExploration
var _profile: ProfileStore
var _earnings: OrdinaryCurrency
var _stage: StarterEncounterView
var _router: PlayerInputRouter
var _status: Label
var _end: Button
var _recipes_button: Button
var _recipes: ProfileCodexPanel
var _reward_button: Button
var _reward_panel: RunProgressionPanel
var _shown_reward: int
var _shown_ordinals: Array[int] = []
var _progression: ProfileProgression
var _catalog: DefinitionCatalog
var _cells: Array[Vector2i] = []
var _sequence: int
var _retry_at: int
var _saved: Quantity
var _finished: bool
var _followup_direction: Vector2i


static func assemble(profile: ProfileStore, preparation: RunPreparation) -> SoloStarterRun:
	if profile == null or preparation == null:
		return null
	var nonce := Crypto.new().generate_random_bytes(16)
	if nonce.size() != 16:
		return null
	var setup := RunSetup.new()
	setup.run_id = StringName("solo-" + nonce.hex_encode())
	setup.authority_id = SEAT
	setup.epoch = 1
	setup.seed = nonce.decode_s64(0)
	setup.rules_revision = RULES
	setup.catalog_revision = preparation.catalog_revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {SEAT: REALM}
	var floor := WorldExploration.create(WorldTopology.generate(setup.seed), [SEAT])
	var progression := PartyProgression.begin(setup, {SEAT: preparation})
	if floor == null or progression == null:
		return null
	var center := floor.module_center(WorldTopology.ANCHORS[0])
	var cell := Vector2i(floori(center.x / WorldTopology.MODULE_SIZE), floori(center.y / WorldTopology.MODULE_SIZE))
	var ring_index := WorldTopology.RING.find(cell)
	if ring_index < 0:
		return null
	var followup_direction: Vector2i = WorldTopology.RING[(ring_index + 1) % WorldTopology.RING.size()] - cell
	var build := StarterEncounter.Build.new()
	build.preparation = preparation
	build.powers = progression.reward_queue(SEAT)
	build.start = RealmSweep.Point.new(center.x - 78.0, center.y)
	build.maximum_hp = Quantity.from_count(100)
	var encounter := StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build}, progression)
	var earnings := OrdinaryCurrency.begin_local(profile, setup, StarterEncounter.COMMON_CURRENCY)
	if encounter == null or earnings == null or not encounter.bind_enemy_currency({SEAT: earnings}):
		return null
	if (not encounter.place_enemy(OPENING_ENEMIES[0], _enemy(20, 8),
				RealmSweep.Point.new(center.x - 12.0, center.y), 3, FIRST_ENEMY_XP)
			or not encounter.place_enemy(OPENING_ENEMIES[1], _enemy(40, 12),
				RealmSweep.Point.new(center.x + 56.0, center.y + 38.0), 3, SECOND_ENEMY_XP)):
		return null
	for index: int in FOLLOWUP_ENEMIES.size():
		var distance: float = FOLLOWUP_DISTANCE[index]
		var at := RealmSweep.Point.new(center.x + followup_direction.x * distance, center.y + followup_direction.y * distance)
		if not encounter.place_enemy(FOLLOWUP_ENEMIES[index], _enemy(40, 12), at, 3, SECOND_ENEMY_XP):
			return null
	var run := SoloStarterRun.new()
	run.authority = encounter
	run._setup = setup
	run._floor = floor
	run._profile = profile
	run._catalog = preparation.catalog
	run._progression = ProfileProgression.open(profile, preparation.catalog)
	run._earnings = earnings
	run._followup_direction = followup_direction
	return run


static func _enemy(hp: int, damage: int) -> WorldEnemy.Rules:
	var rules := WorldEnemy.Rules.new()
	rules.faction = &"starter"
	rules.foes = [WorldEnemy.PARTY]
	rules.family = &"starter/ground_strike"
	rules.hp = Quantity.from_count(hp)
	rules.damage = Quantity.from_count(damage)
	rules.radius = 12.0
	rules.sight = 184.0
	rules.stride = 0.55
	rules.attack_range = 83.0
	rules.attack_radius = 24.0
	rules.windup_ticks = 32
	rules.recovery_ticks = 78
	return rules


func _ready() -> void:
	_saved = _profile.balance(StarterEncounter.COMMON_CURRENCY)
	_stage = StarterEncounterView.new()
	_stage.scale = Vector2.ONE * 1.9
	add_child(_stage)
	_router = PlayerInputRouter.new()
	_router.world_from_viewport = _stage.world_from_viewport
	add_child(_router)
	_status = Label.new()
	_status.position = Vector2(38, 30)
	_status.add_theme_font_size_override("font_size", 21)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status)
	_end = Button.new()
	_end.text = "End run"
	_end.position = Vector2(1030, 30)
	_end.size = Vector2(210, 44)
	_end.pressed.connect(func() -> void: end_requested.emit())
	add_child(_end)
	_recipes_button = Button.new()
	_recipes_button.text = "Recipes"
	_recipes_button.position = Vector2(870, 30)
	_recipes_button.size = Vector2(142, 44)
	_recipes_button.pressed.connect(_inspect_recipes)
	add_child(_recipes_button)
	_reward_button = Button.new()
	_reward_button.text = "Power reward"
	_reward_button.position = Vector2(692, 30)
	_reward_button.size = Vector2(160, 44)
	_reward_button.hide()
	_reward_button.pressed.connect(_open_rewards)
	add_child(_reward_button)
	var rewards := CanvasLayer.new()
	add_child(rewards)
	_reward_panel = RunProgressionPanel.new()
	_reward_panel.position = Vector2(692, 84)
	_reward_panel.hide()
	rewards.add_child(_reward_panel)
	_reward_panel.offer_requested.connect(_show_reward)
	_reward_panel.choice_requested.connect(_request_reward)
	_reward_panel.compensation_requested.connect(func(ordinal: int) -> void: _request_reward(ordinal, &""))
	_reward_panel.dismissed.connect(_close_rewards)
	_present()


func _open_rewards() -> void:
	var pending := authority.reward_ordinals(SEAT)
	if not pending.is_empty():
		_show_reward(pending.front())


func _show_reward(ordinal: int) -> void:
	var offer := authority.reward_offer(SEAT, ordinal)
	if offer == null:
		return
	if _recipes != null and _recipes.visible:
		_recipes.hide()
		_recipes_button.show()
	_shown_reward = ordinal
	_shown_ordinals = authority.reward_ordinals(SEAT)
	_reward_panel.show_offer(offer, DISPLAY_NAMES.display_names, _shown_ordinals)
	_reward_button.hide()


func _close_rewards() -> void:
	_reward_panel.hide()
	_shown_reward = 0
	_refresh_rewards()
	if _reward_button.visible:
		_reward_button.grab_focus()


func _request_reward(ordinal: int, option: StringName) -> void:
	if not authority.request_local_reward(SEAT, ordinal, option):
		_reward_panel.show_feedback("This reward cannot be selected right now.")


func _refresh_rewards() -> void:
	var pending := authority.reward_ordinals(SEAT)
	if _reward_panel.visible:
		if _shown_reward not in pending:
			_reward_panel.hide()
			_shown_reward = 0
		elif pending != _shown_ordinals:
			_show_reward(_shown_reward)
	_reward_button.visible = not pending.is_empty() and not _reward_panel.visible


func _inspect_recipes() -> void:
	if _reward_panel.visible:
		_close_rewards()
	if _recipes == null:
		var hud := CanvasLayer.new()
		add_child(hud)
		_recipes = preload("res://src/presentation/profile_codex_panel.tscn").instantiate()
		hud.add_child(_recipes)
		_recipes.configure_recipe_sidebar()
		_recipes.back_requested.connect(_close_recipes)
	if _recipes.show_profile(_progression, _catalog, DISPLAY_NAMES.display_names):
		_recipes_button.hide()


func _close_recipes() -> void:
	_recipes.hide()
	_recipes_button.show()
	_recipes_button.grab_focus()


func _draw() -> void:
	draw_rect(get_viewport_rect(), Color("#202b29"))


func freeze_for_exit() -> void:
	set_physics_process(false)
	_router.clear_focus()
	_end.disabled = true
	_recipes_button.disabled = true
	_reward_button.hide()
	_reward_panel.hide()
	if _recipes != null:
		_recipes.hide()
	_status.text = "Saving earned currency…"


func _physics_process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now < _retry_at:
		return
	var before := _earnings.pending_amount()
	authority.service_ordinary_currency()
	var after := _earnings.pending_amount()
	var settled := before != null and after != null and before.compare(after) != 0
	if settled:
		_saved = _profile.balance(StarterEncounter.COMMON_CURRENCY)
	if _finished:
		if settled:
			_present()
		return
	if not authority.has_unpublished_tick() and authority.can_open_earning_group():
		var tick := authority.next_tick()
		for command: PlayerCommand in _router.drain():
			_sequence += 1
			var intent := RunIntent.new(_setup.run_id, _setup.epoch, REALM, SEAT, tick, _sequence, command.action, command)
			authority.submit(SEAT, intent)
	if not authority.close_tick():
		_router.clear_focus()
		_retry_at = now + 125
		_status.text = "Saving earned currency. Play will resume after storage recovers."
		return
	_refresh_rewards()
	if _reward_panel.visible:
		for outcome: Dictionary in authority.closed_result()["outcomes"]:
			if outcome.get("reward") == _shown_reward:
				_reward_panel.show_feedback("Choose an available option.")
	_present()


func _present() -> void:
	var view := authority.view_for(SEAT)
	if view == null:
		return
	var point := Vector2(view.player.at.x, view.player.at.y)
	var cell := Vector2i((point / WorldTopology.MODULE_SIZE).floor())
	if _cells.is_empty() or _cells[0] != cell:
		_cells.assign([cell])
		var offscreen := point + Vector2(0, 16384)
		_stage.prepare_floor(_cells, StarterEncounterView.section_edges(_cells, _floor.geometry()), offscreen, offscreen)
	_stage.position = get_viewport_rect().size * 0.5 - point * _stage.scale
	_stage.display(view)
	if view.defeated:
		_saved = _profile.balance(StarterEncounter.COMMON_CURRENCY)
	var pending := _earnings.pending_amount()
	var waiting := "  ·  %s pending" % _amount(pending) if pending != null and pending.sign_value > 0 else ""
	_status.text = "HP %s / %s    Barrier %s\nCommon currency  %s%s" % [
		_amount(view.player.hp), _amount(view.player.maximum), _amount(view.barrier), _amount(_saved), waiting]
	if not authority.fault().is_empty() or view.defeated or view.cleared:
		var verdict := "Run interrupted" if not authority.fault().is_empty() else ("Defeated" if view.defeated else "Encounter cleared")
		_status.text += "\n" + verdict
		_end.text = "Return to preparation"
		_finished = (view.defeated or not authority.fault().is_empty()
			or authority.reward_ordinals(SEAT).is_empty())
	elif opening_encounter_cleared():
		if _floor.module_at(view.player.at) == WorldTopology.ANCHORS[0]:
			var direction: String = DIRECTIONS[WorldTopology.CARDINAL.find(_followup_direction)]
			_status.text += "\nOpening encounter cleared. The next encounter is to the %s." % direction
		_end.text = "Return to preparation"
	if _finished:
		_reward_button.hide()
		_reward_panel.hide()


func opening_encounter_cleared() -> bool:
	return authority != null and authority.enemies_defeated(OPENING_ENEMIES)


static func _amount(amount: Quantity) -> String:
	if amount == null:
		return "Unavailable"
	var digits := amount.magnitude_text()
	if amount.scale == 0:
		return digits
	digits = digits.pad_zeros(amount.scale + 1)
	var whole := digits.length() - amount.scale
	return digits.left(whole) + "." + digits.substr(whole)
