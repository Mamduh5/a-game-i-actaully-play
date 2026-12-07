extends GutTest

const SEAT := &"player"
const REALM := WorldTopology.OVERWORLD

var _view: StarterEncounter.View
var _scope: RecipientView.Scope
var _actors: Array[RecipientView.Actor]
var _warnings: Array[RecipientView.Warning]


func before_each() -> void:
	var at := RealmSweep.Point.new(52, 80)
	var fighter := StarterEncounter.Fighter.new()
	fighter.id = SEAT
	fighter.at = at
	fighter.radius = 4
	fighter.hp = Quantity.from_count(83)
	fighter.maximum = Quantity.from_count(100)
	_view = StarterEncounter.View.new()
	_view.tick = 10
	_view.player = fighter
	_view.barrier = Quantity.from_count(4)
	_scope = RecipientView.Scope.new()
	_scope.seat = SEAT
	_scope.realm = REALM
	_scope.actors[SEAT] = true
	_scope.warnings[&"known-warning"] = true
	var actor := RecipientView.Actor.new()
	actor.id = SEAT
	actor.realm = REALM
	actor.position = at
	_actors = [actor]
	var warning := RecipientView.Warning.new()
	warning.id = &"known-warning"
	warning.realm = REALM
	warning.origin = at
	warning.end = at
	warning.radius = 8
	warning.activation = 9
	warning.impact = 12
	_warnings = [warning]


func test_tight_byte_budget_preserves_mandatory_view_and_optional_prefix() -> void:
	var attack := _cue(&"W01")
	var first := _cue(StarterCombatRules.THERMAL_SHOCK)
	var later := _cue(StarterCombatRules.FLASHFIRE)
	_view.cues = [attack]
	var essential := _pack()
	_view.cues = [first, attack]
	var first_fits := _pack()
	_view.cues = [first, attack, later]
	var complete := _pack()
	assert_gt(complete.size(), first_fits.size())
	assert_gt(first_fits.size(), essential.size())
	assert_eq(_pack(complete.size()), complete)
	assert_eq(_pack(complete.size() - 1), first_fits)
	assert_eq(_pack(essential.size()), essential)
	assert_true(_pack(essential.size() - 1).is_empty())
	assert_eq(_view.cues, [first, attack, later])
	var decoded := RecipientView.read(_pack(first_fits.size()))
	assert_not_null(decoded)
	if decoded == null:
		return
	assert_true(decoded.warnings.has("known-warning"))
	assert_eq(decoded.encounter.player.hp.native_at_scale(0), 83)
	assert_eq(decoded.encounter.barrier.native_at_scale(0), 4)
	assert_eq(decoded.encounter.cues[0].id, &"W01")
	assert_eq(decoded.encounter.cues[1].id, first.id)


func test_removing_only_optional_cue_matches_the_empty_array_boundary() -> void:
	var essential := _pack()
	_view.cues = [_cue(CombatBurn.FAMILY)]
	# Burn is part of this codec's required cue set.
	assert_true(_pack(essential.size()).is_empty())
	_view.cues = [_cue(StarterCombatRules.THERMAL_SHOCK)]
	assert_eq(_pack(essential.size()), essential)
	assert_true(_pack(essential.size() - 1).is_empty())
	_view.cues = [_cue(RicochetShard.FAMILY)]
	assert_eq(_pack(essential.size()), essential)
	var full := RecipientView.read(_pack())
	assert_not_null(full)
	if full != null:
		assert_eq(full.encounter.cues[0].id, RicochetShard.FAMILY)
		assert_eq(full.encounter.cues[0].heading.x, 1.0)


func test_mixed_catalytic_blade_and_collision_rows_preserve_the_fitting_prefix() -> void:
	var sword := _cue(&"W01")
	var catalyst := _cue(StarterCombatRules.CATALYTIC_REACTION)
	var blade := _cue(SpinningBlade.ID)
	var burst := _cue(CombatCollisionBurst.ID)
	var mixed: Array[StarterCombat.Cue] = [catalyst, sword, blade, burst]
	_view.lances.append(RealmSweep.Point.new(-17.5, 123.25))
	_view.cues = [sword]
	var expected: Array[PackedByteArray] = [_pack()]
	for optional: StarterCombat.Cue in [catalyst, blade, burst]:
		_view.cues.append(optional)
		expected.append(_pack())
	_view.cues = mixed
	for index: int in expected.size():
		var start := expected[index].size()
		var end := expected[index + 1].size() if index + 1 < expected.size() else start + 1
		assert_gt(end, start)
		for cap: int in range(start, end):
			assert_eq(_pack(cap), expected[index])
	assert_true(_pack(expected[0].size() - 1).is_empty())
	var decoded := RecipientView.read(_pack(expected[-1].size()))
	assert_not_null(decoded)
	if decoded == null:
		return
	assert_eq(decoded.encounter.cues.map(func(cue: StarterCombat.Cue) -> StringName: return cue.id),
		[&"W01", catalyst.id, blade.id, burst.id])
	assert_eq(decoded.encounter.lances[0].x, -17.5)
	assert_true(decoded.warnings.has("known-warning"))
	assert_eq(_view.cues, [catalyst, sword, blade, burst])


func test_terminal_snapshot_distinguishes_encounter_clear_defeat_and_final_victory() -> void:
	_view.cleared = true
	var active := RecipientView.read(_pack())
	assert_not_null(active)
	if active != null:
		assert_eq(active.encounter.terminal, CombatKernel.Terminal.ACTIVE)
		assert_true(active.encounter.cleared)
	_view.defeated = true
	var defeat := RecipientView.read(_pack())
	assert_not_null(defeat)
	if defeat != null:
		assert_eq(defeat.encounter.terminal, CombatKernel.Terminal.DEFEAT)
	_view.defeated = false
	_view.terminal = CombatKernel.Terminal.VICTORY
	_view.realm = REALM
	assert_true(_pack().is_empty(), "Victory is restricted to the final realm")
	_view.realm = RunSetup.FINAL_REALM
	_scope.realm = _view.realm
	_actors[0].realm = _view.realm
	var bytes := _pack()
	var victory := RecipientView.read(bytes)
	assert_not_null(victory)
	if victory == null:
		return
	assert_eq(victory.encounter.terminal, CombatKernel.Terminal.VICTORY)
	assert_false(victory.encounter.defeated)
	var wire: Dictionary = JSON.parse_string(bytes.get_string_from_utf8())
	wire.encounter.defeated = true
	assert_null(RecipientView.read(JSON.stringify(wire).to_utf8_buffer()), "Conflicting results are invalid")
	wire.encounter.defeated = false
	wire.encounter.victory = false
	assert_null(RecipientView.read(JSON.stringify(wire).to_utf8_buffer()), "The victory marker is affirmative")
	wire.encounter.victory = true
	wire.realm = String(REALM)
	assert_null(RecipientView.read(JSON.stringify(wire).to_utf8_buffer()), "Victory cannot be received in the overworld")


func _pack(limit: int = ReplicationMessage.MAX_BODY) -> PackedByteArray:
	return RecipientView.pack(_scope, 1, 1, _view.tick, 1, "0", {SEAT: &"living"},
		_actors, _warnings, null, limit, &"", {}, _view)


func _cue(id: StringName) -> StarterCombat.Cue:
	var cue := StarterCombat.Cue.new()
	cue.id = id
	cue.position = RealmSweep.Point.new(62, 80)
	cue.heading = RealmSweep.Point.new(1, 0)
	cue.reach = 10
	cue.impact = 10
	cue.ends = 15
	return cue
