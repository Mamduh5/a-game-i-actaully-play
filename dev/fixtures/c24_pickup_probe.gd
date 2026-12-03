extends Node2D
## Export witness for a released placement, normal movement and cold receipt.

const SEAT := &"collector"
const RUN := &"finite-pickup-probe"
const REALM := WorldTopology.OVERWORLD
const STOCK := &"supply"
const START := Vector2(48, 128)
const DROP := Vector2(94, 128)
const CURRENCY := StarterEncounter.COMMON_CURRENCY

class HeldStore extends ProfileStore:
	var hold_write: bool

	func _commit_io() -> bool:
		return not hold_write and super._commit_io()

var _store := HeldStore.new()
var _encounter: StarterEncounter
var _directory: DirAccess
var _capture: String
var _held_tick: int
var _frames: int
var _facts: Dictionary
var _passed_capture := true
var _settled: bool


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not DirAccess.dir_exists_absolute(args[0]):
		_finish(false)
		return
	_capture = args[0] if DisplayServer.get_name() != "headless" else ""
	if not _assemble():
		_facts["setup_failed"] = true
		_finish(false)
		return
	if not _release_stock():
		_finish(false)
		return
	if not _encounter.close_tick() or _encounter.fault() != &"":
		_facts["initial_tick_failed"] = _encounter.fault()
		_finish(false)
		return
	var move := PlayerCommand.new(PlayerCommand.MOVE_TO, DROP.x, DROP.y)
	var intent := RunIntent.new(RUN, 1, REALM, SEAT, _encounter.next_tick(), 1, move.action, move)
	if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
		_finish(false)


func _assemble() -> bool:
	var bundle: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
	var catalog := bundle.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var preparation := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {&"H01": true, &"W01": true})
	if preparation == null:
		return false
	var setup := RunSetup.new()
	setup.run_id = RUN
	setup.epoch = 1
	setup.seed = 3207
	setup.authority_id = SEAT
	setup.rules_revision = &"V42.6/R1"
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"test"
	setup.role = RunSetup.Role.SOLO
	setup.initial_realms[SEAT] = REALM
	var build := StarterEncounter.Build.new()
	build.preparation = preparation
	build.powers = RunRewardQueue.begin(preparation, RunRandom.new(setup.seed), SEAT)
	build.start = RealmSweep.Point.new(START.x, START.y)
	build.maximum_hp = Quantity.from_count(100)
	var floor := WorldExploration.create(WorldTopology.generate(setup.seed), [SEAT])
	_encounter = StarterEncounter.assemble(setup, SEAT, floor, {SEAT: build})
	_directory = DirAccess.create_temp("agip-pickup-export")
	if _encounter == null or _directory == null or _store.open("collector", _directory.get_current_dir()) != ProfileStore.OpenResult.OPENED:
		return false
	var ordinary := OrdinaryCurrency.begin_local(_store, setup, CURRENCY)
	return _encounter.bind_enemy_currency({SEAT: ordinary}) and _encounter.begin_ordinary_session(_store)


func _release_stock() -> bool:
	var at := RealmSweep.Point.new(DROP.x, DROP.y)
	if not _encounter.place_object(STOCK, &"supply_container", at):
		_facts["placement_refused"] = true
		return false
	var query := _encounter._geometry.certify_circle_snapshot(REALM, at, 0.0, WorldExploration.BLOCKER)
	if query == null or not query.unresolved.is_empty():
		_facts["uncertified_snapshot"] = true
		return false
	for contact: RealmGeometry.Contact in query.contacts:
		if contact.entity != STOCK:
			continue
		var hit := WorldObjectField.ContactDamage.new()
		hit.contact = contact
		hit.contact.proof = RealmCircleTime.Contact.new(RealmCircleTime.Result.HIT, 0.0, 0.0)
		hit.kind = CombatAction.Damage.PHYSICAL
		hit.amount = Quantity.from_count(30)
		hit.neutral_cause = &"fixture_release"
		var result := _encounter._objects.settle_contacts(REALM, CombatInstant.at_tick(0), 0, [hit])
		if result == null or result.damage.size() != 1 or not result.damage[0].destroyed:
			_facts["contact_refused"] = true
			return false
		return true
	_facts["contact_absent"] = true
	return false


func _physics_process(_delta: float) -> void:
	_frames += 1
	queue_redraw()
	if _frames == 1:
		_capture_frame("released.png")
		_store.hold_write = true
		return
	if _settled:
		_finish(_passed_capture)
		return
	if _frames >= 90:
		_facts["movement_timeout"] = _encounter._geometry.circle_center(SEAT, 0).x
		_finish(false)
		return
	if _encounter.close_tick():
		if _held_tick != 0:
			_complete_receipt()
		return
	if _encounter.fault() != &"" or not _encounter.has_unpublished_tick():
		_facts["authority_fault"] = _encounter.fault()
		_finish(false)
		return
	var tick := _encounter.next_tick()
	if _held_tick == 0:
		_held_tick = tick
		_facts["held_tick"] = tick
		_facts["held_balance"] = _store.balance(CURRENCY).native_at_scale(0)
		_facts["held_unspent"] = not _encounter._floor.checkpoint().released_containers[0].taken
		_capture_frame("held.png")
	elif _held_tick == tick:
		_store.hold_write = false
	else:
		_finish(false)


func _complete_receipt() -> void:
	_facts["settled_tick"] = _encounter.view_for(SEAT).tick
	_facts["saved"] = _store.balance(CURRENCY).native_at_scale(0)
	_facts["spent"] = _encounter._floor.checkpoint().released_containers[0].taken
	if (not _encounter.close_tick() or not _encounter.settle_orderly_quit() or not _store.close()
			or _store.open("collector", _directory.get_current_dir()) != ProfileStore.OpenResult.OPENED):
		_finish(false)
		return
	_facts["reopened_balance"] = _store.balance(CURRENCY).native_at_scale(0)
	_settled = (int(_facts.held_balance) == 0 and _facts.held_unspent and _facts.settled_tick == _held_tick
		and int(_facts.saved) == 3 and _facts.spent and int(_facts.reopened_balance) == 3 and _store.close())
	if not _settled:
		_finish(false)
		return
	_capture_frame("settled.png")


func _capture_frame(file: String) -> void:
	if not _capture.is_empty():
		RenderingServer.frame_post_draw.connect(_save_frame.bind(file), CONNECT_ONE_SHOT)


func _save_frame(file: String) -> void:
	_passed_capture = get_viewport().get_texture().get_image().save_png(_capture.path_join(file)) == OK and _passed_capture


func _draw() -> void:
	if _encounter == null:
		return
	draw_rect(Rect2(260, 140, 440, 248), Color("#30403e"))
	var actor := _encounter._geometry.circle_center(SEAT, 0)
	draw_circle(Vector2(330 + (actor.x - START.x) * 4.0, 264), 16, Color("#83d9aa"))
	if not _settled:
		draw_circle(Vector2(330 + (DROP.x - START.x) * 4.0, 264), 9, Color("#e3ba68"))
	var label := "Restored profile  3 currency" if _settled else "Saving pickup" if _held_tick != 0 else "Released stock  3 currency"
	draw_string(ThemeDB.fallback_font, Vector2(260, 111), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("#ddd7c6"))


func _finish(passed: bool) -> void:
	set_physics_process(false)
	print("C24_PICKUP ", JSON.stringify({"passed": passed, "facts": _facts}, "", true, true))
	get_tree().quit(0 if passed else 1)
