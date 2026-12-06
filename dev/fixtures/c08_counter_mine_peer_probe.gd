extends "res://dev/fixtures/c10_lingering_peer_probe.gd"
## A paid Blade bonus and a Mine Echo share one seat and original activation tick.

const ECHO := StarterCombat.ECHO_STRIKE
const BLADE := SpinningBlade.ID
const MINE := RunicMines.FAMILY
const PLACEMENT := 61
const END_TICK := 105

var _contacts: Array[Array] = []


func _configure_case() -> bool:
	_caster = StringName(OS.get_environment("AGIP_COUNTER_MINE_CASTER"))
	_capture = OS.get_environment("AGIP_COUNTER_MINE_CAPTURE")
	_capture_name = "counter-mine"
	_sample_ticks = [0, 1, 2, 25, 60, 61, 62, 73, 85, 96, 97, 98, END_TICK]
	_capture_ticks = [62, 98]
	return _caster in [HOST, GUEST]


func _case_title() -> String:
	return "Sword and Blade counter with Mine Echo / %s caster" % _caster


func _reward_power() -> StringName:
	return ECHO


func _fill_caster_slots(slots: Array[StringName], power: StringName) -> void:
	super._fill_caster_slots(slots, power)
	slots[1] = BLADE
	slots[2] = MINE


func _runes_for(_seat: StringName) -> Array[StringName]:
	return [&"", &""]


func _select_rank(queue: RunRewardQueue) -> bool:
	return _learn(queue, BLADE, 3, 0) and _learn(queue, ECHO, 1, 0)


static func _learn(queue: RunRewardQueue, power: StringName, rank: int, tick: int) -> bool:
	for _attempt: int in 64:
		if queue.rank(power) == rank:
			return true
		var offer := queue.read_offer(queue.earn(tick))
		if offer == null:
			return false
		if offer.options.has(power) and queue.select(offer.ordinal, power) != RunRewardQueue.Selection.APPLIED:
			return false
	return queue.rank(power) == rank


func _caster_motion() -> PlayerCommand:
	return PlayerCommand.new(PlayerCommand.MOVE_TO, 62, 128)


func _place_targets(enemy: WorldEnemy.Rules) -> bool:
	enemy.sight = 2.0
	enemy.attack_range = 2.0
	return _encounter.place_enemy(TARGET, enemy, RealmSweep.Point.new(121, 128))


func _physics_process(delta: float) -> void:
	if _role == "host" and _received_motion:
		var tick := _encounter.next_tick()
		if tick == PLACEMENT and not _learn(_encounter._seats[_caster].powers, MINE, 1, PLACEMENT):
			_finish(false)
			return
		if tick == PLACEMENT + RunicMines.ARM_DELAY:
			if not _encounter._geometry.commit_circle_pose(TARGET, 0, RealmSweep.Point.new(70, 128)):
				_finish(false)
				return
	super._physics_process(delta)


func _collect_combat() -> bool:
	var group := _encounter._kernel._last_published_group
	if group == null or group.due.tick != _encounter.next_tick() - 1:
		return true
	for hit: CombatKernel.Hit in group.hits:
		if not hit.dealt_hostile_damage() or hit.target != TARGET:
			continue
		if hit.origin.owner != _caster or hit.components.size() != 1:
			return false
		var debit: int = hit.components[0].hostile_hp_removed.native_at_scale(0)
		_contacts.append([group.due.tick, hit.family, hit.origin.source_slot, hit.origin.activation,
			hit.origin.delivery_part, hit.origin.occurrence_key(), debit])
	return true


func _observe(view: StarterEncounter.View, tick: int) -> bool:
	var bonus := false
	var mine := false
	for cue: StarterCombat.Cue in view.cues:
		if cue.id == StarterCombat.BLADE_BONUS_SLASH:
			bonus = true
		elif cue.id == StarterCombat.ECHO_MINE:
			mine = true
	for fighter: StarterEncounter.Fighter in view.others:
		if fighter.id == TARGET:
			_observations.append([tick, fighter.hp.native_at_scale(0), bonus, mine, view.mines.size()])
			return true
	return false


func _host_verdict() -> bool:
	var bonus := _contacts.filter(func(row: Array) -> bool: return row[1] == StarterCombat.BLADE_BONUS_SLASH)
	var mines := _contacts.filter(func(row: Array) -> bool: return row[1] == MINE)
	if bonus.size() != 1 or mines.size() != 2:
		return false
	var parent: Array = mines[0]
	var copy: Array = mines[1]
	return (_encounter.next_tick() == END_TICK + 1 and _observations.size() == _sample_ticks.size()
		and bonus[0].slice(0, 5) == [61, StarterCombat.BLADE_BONUS_SLASH, StarterCombat.BLADE_BONUS_SLOT, 61, 1]
		and parent.slice(0, 5) == [73, MINE, RunicMines.FIRST_SLOT, 61, 1]
		and copy.slice(0, 5) == [97, MINE, WeaponEchoStrike.FIRST_MINE_COPY_SLOT, 61, 1]
		and bonus[0][5] != copy[5] and bonus[0][6] == 10 and parent[6] == 16 and copy[6] == 8)


func _print_receipt(passed: bool) -> void:
	print("C08_COUNTER_MINE_PEER ", JSON.stringify({"passed": passed, "caster": _caster, "role": _role,
		"acks": _acks, "observations": _observations, "contacts": _contacts}))
