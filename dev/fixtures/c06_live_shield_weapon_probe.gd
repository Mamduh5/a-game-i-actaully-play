extends Node2D
## Paid weapon delivery against the actual forward shape of a manifest Guardian.

const ROSTER: CatalogBundle = preload("res://src/catalog/starter_roster.tres")
const REALM := WorldTopology.OVERWORLD
const ATTACKER := &"attacker"
const DEFENDER := &"summoner"
const ENEMY := 1 << 9
const PARTY := 1 << 10
const ENTRANCE := Vector2(128, 128)
const CAPTURE_SHIFT := Vector2(38, -90)
const CAPTURE_SCALE := Vector2(2.6, 2.6)

var _floor := RealmGeometry.new(REALM)
var _kernel := CombatKernel.new()
var _display := StarterCombatCues.new()
var _weapon: StarterCombat
var _guardian: LivingGuardian
var _targets: Array[PlayerTargeting.Candidate] = []
var _targeting := PlayerTargeting.new()
var _weapon_id: StringName
var _arm: String
var _output: String
var _tick: int
var _captured := false
var _hits: Array[int] = []
var _paid := false
var _ready_after_commit := true


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[0] not in ["W04", "W09"] or args[1] not in ["front", "flank", "incompatible"]:
		_finish(false, "arguments")
		return
	_weapon_id = StringName(args[0])
	_arm = args[1]
	_output = "" if DisplayServer.get_name() == "headless" else args[2]
	if not _assemble():
		_finish(false, "assembly")
		return
	RenderingServer.set_default_clear_color(Color("#26322e"))
	_display.position = CAPTURE_SHIFT
	_display.scale = CAPTURE_SCALE
	add_child(_display)
	var caption := Label.new()
	caption.position = Vector2(32, 30)
	caption.add_theme_font_size_override("font_size", 27)
	caption.text = "%s · %s" % ["Spear" if _weapon_id == &"W04" else "Arcane Focus", _arm.capitalize()]
	add_child(caption)


func _assemble() -> bool:
	var catalog := ROSTER.compile()
	var tuning: StarterCombatRules = load("res://src/catalog/starter_combat.tres")
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var caster := RunPreparation.select(catalog, &"H01", _weapon_id, [&"", &""], slots, {_weapon_id: true})
	var summoner := RunPreparation.select(catalog, SharedEssence.HERO, &"W01", [&"", &""], slots, {SharedEssence.HERO: true})
	var owner := _actor(DEFENDER, CombatOrigin.Provenance.SEAT)
	var striker := _actor(ATTACKER, CombatOrigin.Provenance.SPAWN)
	var start := RealmSweep.Point.new(204, 205) if _arm == "flank" else RealmSweep.Point.new(229, 128)
	if (caster == null or summoner == null or not _kernel.add_actor(striker) or not _kernel.add_actor(owner)
			or not _floor.add_circle(ATTACKER, 0, start, 10.0, ENEMY)
			or not _floor.add_circle(DEFENDER, 0, RealmSweep.Point.new(ENTRANCE.x, ENTRANCE.y), 12.0, PARTY)
			or not _kernel.attach_geometry(_floor, WorldExploration.BLOCKER)):
		return false
	var blockers := WorldExploration.BLOCKER
	if _arm != "incompatible":
		blockers |= LivingGuardian.SHIELD
	_weapon = StarterCombat.create(tuning, catalog, caster, _kernel, _floor, ATTACKER, PARTY, PARTY, blockers)
	var powers := RunRewardQueue.begin(summoner, RunRandom.new(3207), DEFENDER)
	_guardian = LivingGuardian.new(_kernel, _floor, DEFENDER, powers, SharedEssence.new(DEFENDER, &"W01"), 0, ENEMY | PARTY)
	var candidate := PlayerTargeting.Candidate.new()
	candidate.id = DEFENDER
	candidate.kind = PlayerTargeting.Kind.HOSTILE
	candidate.known = true
	candidate.compatible = true
	candidate.position = _floor.circle_center(DEFENDER, 0)
	_targets.append(candidate)
	return _weapon != null


func _physics_process(_delta: float) -> void:
	_tick += 1
	if _tick == 1 and _guardian.summon(_tick, RealmSweep.Point.new(280, 128)) != StarterCombat.Attempt.COMMITTED:
		_finish(false, "manifest")
		return
	if not _guardian.advance(_tick, []):
		_finish(false, "guardian")
		return
	if _tick == 2:
		_paid = _weapon.try_weapon(_tick, _targeting, _targets) == StarterCombat.Attempt.COMMITTED
		_ready_after_commit = _weapon.try_weapon(_tick, _targeting, _targets) == StarterCombat.Attempt.COMMITTED
	if not _weapon.advance(_tick) or not _settle():
		_finish(false, "delivery")
		return
	var cues := _weapon.cues()
	cues.append_array(_guardian.cues())
	_display.present(cues, _tick)
	queue_redraw()
	if _tick == 2 and not _output.is_empty():
		_capture()
	if _tick == 51:
		var expected_ticks: Array[int] = []
		if _arm != "front":
			expected_ticks.assign([2, 17, 32, 47] if _weapon_id == &"W09" else [2])
		var guard := _kernel.actor_vitals(_guardian.actor_id)
		var body := _kernel.actor_vitals(DEFENDER)
		var expected_hp := 100 if _arm == "front" else (76 if _weapon_id == &"W09" else 80)
		_finish(_paid and not _ready_after_commit and _hits == expected_ticks and body.hp.native_at_scale(0) == expected_hp
			and guard.hp.native_at_scale(0) == LivingGuardian.HP and (_output.is_empty() or _captured), "complete")


func _settle() -> bool:
	var now := CombatInstant.at_tick(_tick)
	while _kernel.pending_count() > 0 and _kernel.next_due().order_against(now) != RealmCircleTime.Order.AFTER:
		var closed := _kernel.resolve_next(now)
		if closed.result == CombatKernel.Result.YIELDED:
			continue
		if closed.result != CombatKernel.Result.CLOSED:
			return false
		_weapon.observe_closed_group(closed)
		for hit: CombatKernel.Hit in closed.hits:
			if hit.family != _weapon_id or hit.source != ATTACKER or hit.target != DEFENDER:
				return false
			if hit.dealt_hostile_damage():
				_hits.append(closed.due.tick)
	return true


func _draw() -> void:
	if _guardian == null:
		return
	draw_set_transform(CAPTURE_SHIFT, 0.0, CAPTURE_SCALE)
	for actor: StringName in [ATTACKER, DEFENDER, _guardian.actor_id]:
		var at := _floor.circle_center(actor, 0)
		if at != null:
			draw_circle(Vector2(at.x, at.y), _floor.circle_radius(actor, 0),
				Color("#e29b78") if actor == ATTACKER else Color("#6fb6a7"))


func _capture() -> void:
	await RenderingServer.frame_post_draw
	_captured = get_viewport().get_texture().get_image().save_png(_output.path_join("shield.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	var hp: Variant = _kernel.actor_vitals(DEFENDER).hp.native_at_scale(0) if _kernel.actor_vitals(DEFENDER) != null else -1
	print("C06_LIVE_SHIELD ", JSON.stringify({"passed": passed, "stage": stage, "weapon": _weapon_id,
		"arm": _arm, "hits": _hits, "hp": hp, "paid": _paid}))
	get_tree().quit(0 if passed else 1)


static func _actor(id: StringName, provenance: CombatOrigin.Provenance) -> CombatantState:
	var result := CombatantState.new()
	result.id = id
	result.owner = id
	result.life = 1
	result.realm = REALM
	result.provenance = provenance
	result.max_hp = Quantity.from_count(100)
	result.hp = QuantityLayerLedger.Pool.new(result.max_hp, QuantityErrorBounds.new())
	return result
