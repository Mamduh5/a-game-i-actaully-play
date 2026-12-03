extends "res://dev/fixtures/wp25_native_gateway_probe.gd"
## A paid old-realm mine has a certified blast due on the first arena tick.

const Entrant := &"fixture-mine-entrant"
const EntrantMask := 64
const EntrantHP := 20
const Blast := 16

var _mine: CombatMineCharge
var _guest_hp: Quantity
var _hazard_held := false
var _hazard_retired := false
var _crossed_blast_tick := false


func _start_run() -> bool:
	if not super._start_run():
		return false
	var floor := _rooms[OUTSIDE].geometry()
	var center := floor.circle_center(GUEST, 0)
	_guest_hp = _kernel.actor_vitals(GUEST).hp
	_mine = _stage_hazard(_kernel, floor, center)
	return _mine != null and _no_transfer_control(center)


func _stage_hazard(kernel: CombatKernel, floor: RealmGeometry, center: RealmSweep.Point) -> CombatMineCharge:
	var entrant := CombatantState.new()
	entrant.id = Entrant
	entrant.owner = Entrant
	entrant.realm = OUTSIDE
	entrant.life = 1
	entrant.provenance = CombatOrigin.Provenance.SPAWN
	entrant.max_hp = Quantity.from_count(EntrantHP)
	entrant.hp = QuantityLayerLedger.Pool.new(entrant.max_hp, QuantityErrorBounds.new())
	if not kernel.add_actor(entrant) or not floor.add_circle(Entrant, 0, center, RADIUS, EntrantMask):
		return null
	var placed := CombatInstant.at_tick(_entry_tick)
	var action := CombatAction.new()
	action.source = GUEST
	action.source_life = 1
	action.family = RunicMines.FAMILY
	action.origin = CombatOrigin.new()
	action.origin.owner = GUEST
	action.origin.provenance = CombatOrigin.Provenance.SEAT
	action.origin.activation = _entry_tick
	action.origin.committed_at = placed
	var part := CombatAction.Component.new()
	part.kind = CombatAction.Damage.MAGICAL
	part.base = Quantity.from_count(Blast)
	action.components = [part]
	# Start armed so both the compressed early and normal clocks can carry the same paid hazard.
	var mine := CombatMineCharge.create(placed, 0, RunicMines.LIFETIME, part.base, Quantity.from_count(0), part.base)
	var delivery := CombatDelivery.activate(kernel, action, OUTSIDE, 0, true)
	var sample := floor.certify_circle_snapshot(OUTSIDE, center, RunicMines.TRIGGER_RADIUS, EntrantMask)
	if (delivery == null or mine == null or sample == null or sample.contacts.size() != 1
			or not sample.unresolved.is_empty()
			or not delivery.bind_mine(mine, center, RunicMines.TRIGGER_RADIUS, RunicMines.BLAST_RADIUS, EntrantMask)
			or not delivery.offer_mine_entry(_entry_tick + 1, sample.contacts[0])):
		return null
	return mine


func _no_transfer_control(center: RealmSweep.Point) -> bool:
	var control := CombatKernel.new()
	var floor := RealmGeometry.new(OUTSIDE)
	var guest := _kernel.actor_snapshot(GUEST)
	if (not control.attach_geometry(floor, WorldExploration.BLOCKER) or not control.add_actor(guest)
			or not floor.add_circle(GUEST, 0, center, RADIUS, WorldActivity.ACTORS)):
		return false
	var mine := _stage_hazard(control, floor, center)
	if mine == null:
		return false
	var wave := control.resolve_next(CombatInstant.at_tick(_entry_tick + 1))
	return (wave.result == CombatKernel.Result.CLOSED and wave.hits.size() == 1
		and wave.hits[0].family == RunicMines.FAMILY and wave.hits[0].target == Entrant
		and mine.end_reason == CombatMineCharge.End.DETONATED
		and control.actor_vitals(Entrant).hp.native_at_scale(0) == EntrantHP - Blast)


func _close_and_publish() -> bool:
	if not super._close_and_publish():
		return false
	if _baseline == 1:
		var at := CombatInstant.at_tick(_entry_tick)
		var due := _kernel.next_due()
		_hazard_held = (_waiting and _mine.armed_at(at) and _kernel.pending_count() == 1
			and due != null and due.order_against(CombatInstant.at_tick(_entry_tick + 1)) == RealmCircleTime.Order.SAME
			and _kernel.actor_vitals(Entrant).hp.native_at_scale(0) == EntrantHP)
		return _hazard_held
	var through := CombatInstant.at_tick(_entry_tick + 1)
	_crossed_blast_tick = (_hazard_retired and _kernel.resolve_next(through).result == CombatKernel.Result.IDLE
		and _kernel.advance_survival(through).result == CombatKernel.Result.CLOSED
		and _kernel.actor_vitals(GUEST).hp.compare(_guest_hp) == 0
		and _mine.end_reason != CombatMineCharge.End.DETONATED and _store.balance(Currency).native_at_scale(0) == 19)
	return _crossed_blast_tick


func _verify_carried_choices_and_awards() -> bool:
	_hazard_retired = (_hazard_held and _kernel.arena_started() and _kernel.pending_count() == 0
		and _kernel.next_due() == null and _kernel.actor_vitals(Entrant) == null)
	return _hazard_retired and super._verify_carried_choices_and_awards()


func _host_verdict() -> bool:
	if not _crossed_blast_tick or not super._host_verdict():
		return false
	print("WP25_GATEWAY_HAZARD ", JSON.stringify({"entry_tick": _entry_tick, "old_due": _entry_tick + 1,
		"held_with_contact": _hazard_held, "retired_at_commit": _hazard_retired,
		"no_hit_through_due": _crossed_blast_tick, "no_transfer_damage": Blast}))
	return true
