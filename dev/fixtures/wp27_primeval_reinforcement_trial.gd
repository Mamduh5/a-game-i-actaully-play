extends RefCounted
## Stage the clock before the authored opportunity using an ordinary opening.

const TerminalProbe := preload("res://dev/fixtures/wp23_terminal_victory_probe.gd")
const SOURCE := SoloStarterRun.PRIMEVAL_REINFORCEMENT
const ARRIVAL := SoloStarterRun.PRIMEVAL_FIRST_ARRIVAL
const WARNING_TICK := ARRIVAL - 90


static func ready(authority: StarterEncounter) -> bool:
	return authority._kernel.pending_count() == 0 and not authority._objects.has_projectile_steps()


static func stage(authority: StarterEncounter) -> bool:
	var site: WorldActivity.Schedule = authority._activity._sites.get(SOURCE)
	if site == null or site.next != ARRIVAL or not ready(authority):
		return false
	var center := authority._floor.module_center(WorldTopology.ANCHORS[0])
	var offset := 26
	for seat: StringName in authority._party.initialized_seats():
		authority._party._members[seat].controls.release_movement()
		if not authority._geometry.commit_circle_pose(seat, 0, RealmSweep.Point.new(center.x - 10, center.y + offset)):
			return false
		offset -= 52
	return TerminalProbe._stage_collapse(authority, WARNING_TICK - 1)


static func warning(view: StarterEncounter.View) -> WorldEnemy.Threat:
	if view != null:
		for threat: WorldEnemy.Threat in view.threats:
			if threat.start_tick == WARNING_TICK and threat.impact_tick == ARRIVAL:
				return threat
	return null


static func arrival(view: StarterEncounter.View) -> StarterEncounter.Fighter:
	var id := StringName("spawn/%d:%s/%d" % [SOURCE.length(), SOURCE, ARRIVAL])
	if view != null:
		for fighter: StarterEncounter.Fighter in view.others:
			if fighter.id == id:
				return fighter
	return null


static func report(role: String, recipe: int, shown: WorldEnemy.Threat, view: StarterEncounter.View) -> bool:
	var fighter := arrival(view)
	if shown == null or fighter == null:
		return false
	var distance := Vector2(fighter.at.x - shown.center.x, fighter.at.y - shown.center.y).length()
	var matches := view.tick >= ARRIVAL and distance <= float(view.tick - ARRIVAL + 2)
	print("WP27_PRIMEVAL_REINFORCEMENT ", JSON.stringify({"role": role, "recipe": recipe,
		"warning": shown.start_tick, "due": shown.impact_tick, "tick": view.tick, "actor": fighter.id,
		"location": [shown.center.x, shown.center.y], "distance": distance, "passed": matches}))
	return matches
