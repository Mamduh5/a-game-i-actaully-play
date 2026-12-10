extends Node
## Exercise both schedules through the ordinary encounter with an isolated Dev clock.

const Clock := preload("res://dev/fixtures/wp23_terminal_victory_probe.gd")
const SEAT := SoloStarterRun.SEAT

var _run: SoloStarterRun
var _stage: StarterEncounterView
var _capture_dir := OS.get_environment("AGIP_R285_CAPTURE")


func _ready() -> void:
	_trial.call_deferred()


func _trial() -> void:
	var passed := await _exercise()
	if _run != null:
		_run.free()
	print("WP27_HUNTERS ", JSON.stringify({"passed": passed}))
	get_tree().quit(0 if passed else 1)


func _exercise() -> bool:
	var catalog := SoloStarterRun.DISPLAY_NAMES.compile()
	var slots: Array[StringName] = []
	slots.resize(RunPreparation.CANDIDATE_SLOTS)
	slots.fill(&"")
	var preparation := RunPreparation.select(catalog, &"H01", &"W01", [&"", &""], slots, {})
	if preparation == null:
		return _fail("prepare starter")
	var setup := SoloStarterRun._opening_setup(&"wp27-hunter-witness", 122, preparation.catalog_revision)
	_run = SoloStarterRun._assemble_opening(null, preparation, setup)
	if _run == null:
		return _fail("assemble ordinary encounter")
	_stage = StarterEncounterView.new()
	_stage.scale = Vector2.ONE * 2.0
	add_child(_stage)
	var authority := _run.authority
	var citadel := _run._floor.module_center(&"fallen_citadel")
	var foundry := _run._floor.module_center(&"ancient_foundry")
	var unravel := WorldActivity.hunter_site(WorldActivity.HunterKind.UNRAVELLING, _rules(&"fixture_unravelling"),
		[RealmSweep.Point.new(citadel.x, citadel.y - 48.0)])
	var erasure := WorldActivity.hunter_site(WorldActivity.HunterKind.ERASURE, _rules(&"fixture_erasure"),
		[RealmSweep.Point.new(foundry.x, foundry.y - 48.0)])
	var untyped := WorldActivity.hunter_site(WorldActivity.HunterKind.ERASURE, erasure.rules, erasure.positions)
	untyped.id = &"untyped_hunter_fixture"
	untyped.hunter_kind = WorldActivity.HunterKind.NONE
	if authority.schedule_reinforcement(untyped, 0, 0):
		return _fail("refuse an untyped Hunter on the ordinary opening path")
	if not authority.schedule_reinforcement(unravel, 0, 0) or not authority.schedule_reinforcement(erasure, 0, 0):
		return _fail("register the two Hunter sources on the opening")
	var first := await _observe(unravel, "unravelling")
	if first.is_empty():
		return _fail("observe Unravelling")
	var before := authority._kernel.actor_vitals(first)
	var second := await _observe(erasure, "erasure")
	var retained := authority._kernel.actor_vitals(first)
	if (second.is_empty() or before == null or retained == null or retained.hp.compare(before.hp) != 0
			or retained.maximum.compare(before.maximum) <= 0):
		return _fail("retain the original Unravelling through Collapse")
	var view := authority.view_for(SEAT)
	var gateway := view.gateway
	if gateway == null or not authority._geometry.commit_circle_pose(SEAT, 0, gateway):
		return _fail("reach the revealed gateway")
	var command := PlayerCommand.new(PlayerCommand.INTERACT, gateway.x, gateway.y)
	var intent := RunIntent.new(setup.run_id, view.epoch, view.realm, SEAT, authority.next_tick(), 1, command.action, command)
	if authority.submit(SEAT, intent) != RunAuthority.Admission.QUEUED or not authority.close_tick():
		return _fail("accept the normal gateway interaction")
	view = authority.view_for(SEAT)
	var entered := (view.realm == RunSetup.FINAL_REALM and view.epoch == 2 and authority._activity._sites.is_empty()
		and not authority._activity.has_enemy(first) and not authority._activity.has_enemy(second))
	print("WP27_HUNTER_TRANSFER ", JSON.stringify({"tick": view.tick, "epoch": view.epoch, "realm": view.realm,
		"old_unravelling_hp": retained.hp.native_at_scale(6), "old_unravelling_maximum": retained.maximum.native_at_scale(6),
		"entered": entered}))
	return entered


func _observe(site: WorldActivity.SpawnSite, label: String) -> StringName:
	var authority := _run.authority
	var point := site.positions[0]
	var warning_tick := site.first_tick - site.warning_ticks
	var watch := RealmSweep.Point.new(point.x - 68.0, point.y)
	if (not authority._geometry.commit_circle_pose(SEAT, 0, watch)
			or not Clock._stage_collapse(authority, warning_tick - 2)
			or not authority.close_tick()):
		return &""
	for warning: WorldEnemy.Threat in authority.view_for(SEAT).threats:
		if warning.impact_tick == site.first_tick:
			return &""
	if not authority.close_tick():
		return &""
	var view := authority.view_for(SEAT)
	var seen: WorldEnemy.Threat
	for warning: WorldEnemy.Threat in view.threats:
		if warning.start_tick == warning_tick and warning.impact_tick == site.first_tick:
			seen = warning
			break
	if (seen == null or seen.center.x != point.x or seen.center.y != point.y
			or not await _capture(view, label + "-warning.png")):
		return &""
	while authority.next_tick() <= site.first_tick:
		if not authority.close_tick():
			return &""
	view = authority.view_for(SEAT)
	var id := StringName("spawn/%d:%s/%d" % [site.id.length(), site.id, site.first_tick])
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == id and fighter.enemy and fighter.hp.sign_value > 0:
			print("WP27_HUNTER_ARRIVAL ", JSON.stringify({"kind": label, "actor": id, "warning": warning_tick,
				"due": site.first_tick, "observed": view.tick, "position": [fighter.at.x, fighter.at.y],
				"maximum": fighter.maximum.native_at_scale(6)}))
			return id if await _capture(view, label + "-arrival.png") else &""
	return &""


func _capture(view: StarterEncounter.View, filename: String) -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	if _capture_dir.is_empty() or not DirAccess.dir_exists_absolute(_capture_dir):
		return false
	var at := Vector2(view.player.at.x, view.player.at.y)
	var cell := Vector2i((at / WorldTopology.MODULE_SIZE).floor())
	_stage.prepare([cell], _run.authority._geometry, [], Vector2.ZERO, Vector2.ZERO)
	_stage.position = get_viewport().get_visible_rect().size * 0.5 - at * _stage.scale
	_stage.display(view)
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	return frame != null and frame.save_png(_capture_dir.path_join(filename)) == OK


func _fail(phase: String) -> bool:
	var tick := _run.authority.next_tick() if _run != null else 0
	print("WP27_HUNTER_FAILURE ", JSON.stringify({"phase": phase, "next_tick": tick}))
	return false


static func _rules(faction: StringName) -> WorldEnemy.Rules:
	var rules := WorldEnemy.Rules.new()
	rules.faction = faction
	rules.family = &"hunter_arrival_fixture"
	rules.hp = Quantity.from_count(600)
	rules.damage = Quantity.from_count(4)
	rules.radius = 14.0
	rules.sight = 48.0
	rules.attack_range = 32.0
	rules.attack_radius = 16.0
	rules.windup_ticks = 10
	rules.recovery_ticks = 60
	rules.pursuit_ticks = 120
	rules.hunter = true
	return rules
