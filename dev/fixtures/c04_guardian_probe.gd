extends "res://dev/fixtures/c04_essence_probe.gd"
## Simulate the same already committed hostile strike across three defenses.

const ATTACK := &"fixture/guardian-approach"
const GUARD := &"guardian/player"

var _guard_hits: Array[Array] = []
var _hostile_hits: Array[StringName] = []
var _familiar_hits: Array[int] = []
var _view_sample: Array = []
var _cast_count: int


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["front", "flank", "area"] or not DirAccess.dir_exists_absolute(args[1]):
		_finish(false, "arguments")
		return
	_mode = args[0]
	_capture = "" if DisplayServer.get_name() == "headless" else args[1]
	var floor := WorldExploration.create(WorldTopology.generate(SEED), [SEAT])
	if floor == null or not _assemble(floor):
		_finish(false, "assembly")
		return
	_display.position = Vector2(184, 22)
	_display.scale = Vector2(2.0, 2.0)
	add_child(_display)
	_display.prepare([Vector2i.ZERO], floor.geometry(), [], Vector2(-200, -200), Vector2(-200, -200))


func _enemy_rules() -> WorldEnemy.Rules:
	var enemy := super._enemy_rules()
	enemy.family = ATTACK
	enemy.foes = [WorldEnemy.PARTY]
	enemy.sight = 110.0
	enemy.attack_range = 83.0
	enemy.attack_radius = 7.0
	enemy.windup_ticks = 2
	enemy.shield_interceptable = _mode != "area"
	return enemy


func _physics_process(_delta: float) -> void:
	var tick := _encounter.next_tick()
	if tick in [2, 4]:
		var aim := PlayerCommand.new(PlayerCommand.MANUAL,
			70 if _mode == "flank" else 126, 190 if _mode == "flank" else 128)
		var intent := RunIntent.new(RUN, 1, REALM, SEAT, tick, tick, aim.action, aim)
		if _encounter.submit(SEAT, intent) != RunAuthority.Admission.QUEUED:
			_finish(false, "admission")
			return
	if not _encounter.close_tick() or not _encounter.fault().is_empty() or not _collect(tick):
		_finish(false, "closed-tick")
		return
	var view := _encounter.view_for(SEAT)
	if tick == 3:
		var movement := _encounter.movement_state(SEAT, 1, tick + 1)
		var packet := RecipientView.pack_encounter(view, movement, REALM, _encounter.party_statuses(), null)
		var recipient := RecipientView.read(packet)
		if recipient == null or not _sample(recipient.encounter):
			_finish(false, "recipient")
			return
		_display.display(recipient.encounter)
		if not _capture.is_empty():
			RenderingServer.frame_post_draw.connect(_save, CONNECT_ONE_SHOT)
	else:
		_display.display(view)
	if tick == 64:
		_finish(_verdict() and (_capture.is_empty() or _captured), "complete")


func _collect(tick: int) -> bool:
	for outcome: Dictionary in _encounter.closed_result()["outcomes"]:
		if outcome.get("manual", false):
			_cast_count += 1
		if not outcome.get("damage", false):
			continue
		match outcome.family:
			ATTACK:
				_hostile_hits.append(outcome.target)
				if outcome.owner != TARGET:
					return false
			LivingGuardian.STRIKE:
				_guard_hits.append([tick, outcome.pushed])
				if outcome.owner != SEAT or outcome.target != TARGET:
					return false
			SketchFamiliar.FAMILY:
				_familiar_hits.append(tick)
				if outcome.owner != SEAT or outcome.target != TARGET:
					return false
	return true


func _sample(view: StarterEncounter.View) -> bool:
	if view == null or view.familiars.size() != 1 or view.darts.is_empty() or view.manual_ready:
		return false
	var body := _encounter._kernel.actor_vitals(GUARD)
	var body_pose := _encounter._geometry.circle_center(GUARD, 0)
	if body == null or body_pose == null:
		return false
	for cue: StarterCombat.Cue in view.cues:
		if cue.id != LivingGuardian.MANUAL:
			continue
		_view_sample = [view.tick, view.player.hp.native_at_scale(0), body.hp.native_at_scale(0),
			cue.position.x, cue.position.y, cue.radius, cue.ends, view.familiars[0].x, view.familiars[0].y]
		return (is_equal_approx(cue.position.x, body_pose.x) and is_equal_approx(cue.position.y, body_pose.y)
			and cue.radius == LivingGuardian.SHIELD_RADIUS and cue.ends == LivingGuardian.LIFETIME + 2)
	return false


func _verdict() -> bool:
	var front := _mode == "front"
	return (_cast_count == 1 and not _guard_hits.is_empty() and not _familiar_hits.is_empty()
		and _guard_hits[0][1] and _hostile_hits == ([GUARD] if front else [SEAT])
		and _view_sample.size() == 9 and _view_sample[1] == (100 if front else 84)
		and _view_sample[2] == (54 if front else 70))


func _save() -> void:
	_captured = get_viewport().get_texture().get_image().save_png(_capture.path_join("guardian-3.png")) == OK


func _finish(passed: bool, stage: String) -> void:
	set_physics_process(false)
	print("C04_GUARDIAN ", JSON.stringify({"passed": passed, "stage": stage, "arm": _mode,
		"view": _view_sample, "guard_hits": _guard_hits, "familiar_hits": _familiar_hits,
		"hostile_targets": _hostile_hits, "casts": _cast_count}))
	get_tree().quit(0 if passed else 1)
