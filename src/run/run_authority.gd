class_name RunAuthority
extends RefCounted
## One owner of the admission queue, logical tick and last closed observation.
## This core sits behind local and authenticated input adapters.

enum Admission {
	QUEUED, INACTIVE, WRONG_RUN, WRONG_EPOCH, WRONG_SEAT, WRONG_REALM,
	WRONG_TICK, STALE_SEQUENCE, UNSUPPORTED_ACTION, DUPLICATE, CONFLICT, QUEUE_FULL,
}
enum Exit { ACTIVE, QUIT, SUSPEND }
enum GatewayResult { REFUSED, SETTLEMENT_WAIT, ENTERED }

const CHECKPOINT_VERSION := 1
const MAX_OPEN_INTENTS_PER_SEAT := 64
const MAX_TICK := 9223372036854775806
const ARENA_PREPARATION_TICKS := 600

class InputStream:
	var through: int
	var pending: Dictionary[int, RunIntent] = {}

class SeatInputs:
	var primary := InputStream.new()
	var reliable := InputStream.new()
	var overflowed := false
	var published_movement: int

class ClosingTick:
	var important_grants_confirmed := false
	var accepted: Array[Dictionary] = []
	var conflicts: Array[Dictionary] = []
	var overflowed: Array[StringName] = []
	var watermarks: Dictionary[StringName, Array] = {}
	var outcomes: Array[Dictionary] = []
	var resolved := false

class PendingGateway:
	var party: RunParty
	var progression: PartyProgression
	var transfer: CombatKernel.ArenaTransfer
	var entrant: StringName
	var early: bool

class ArenaPreparation:
	var entered_at: int
	var ready_at: int
	var remaining_ticks: int

var _identity: Dictionary = {}
var _epoch: int
var _realms: Dictionary[StringName, StringName] = {}
var _inputs: Dictionary[StringName, SeatInputs] = {}
var _random: RunRandom
var _closed_tick: int
var _observation: Dictionary = {}
var _closed_input_epoch: int
var _closed_input_watermarks: Dictionary[StringName, Array] = {}
var _ordinary_currency: Array[OrdinaryCurrency] = []
var _ordinary_session: ProfileOrdinarySession
var _ordinary_opening_required := false
var _host_opening: ProfileMutation.Frontier
var _exit := Exit.ACTIVE
var _ordinary_ending := false
var _ordinary_settled := false
var _victory_write_pending := false
var _resolving := false
var _closing: ClosingTick
var _gateway: PendingGateway
var _early_gateway_tick: int
var _gateway_party: RunParty
var _gateway_trials: Dictionary[StringName, RunRealmTrial] = {}
var _gateway_trial_outcomes: Dictionary[StringName, StringName] = {}
var _detached_replay := false
var _replay_staged := false


func start(setup: RunSetup, local_authority_id: StringName) -> bool:
	if not _identity.is_empty() or setup == null or not setup.is_valid_for(local_authority_id):
		return false
	_install(setup, RunRandom.new(setup.seed), 0, {})
	return true


func next_tick() -> int:
	return _closed_tick + 1


func movement_acknowledgement(seat: StringName) -> int:
	var inputs: SeatInputs = _inputs.get(seat)
	return inputs.published_movement if inputs != null else -1


func belongs_to(run: StringName, epoch: int) -> bool:
	return not _identity.is_empty() and _identity["run"] == run and _epoch == epoch


func matches_world_seed(seed: int) -> bool:
	return not _identity.is_empty() and _identity["seed"] == seed


func attach_ordinary_currency(earnings: OrdinaryCurrency) -> bool:
	return _attach_ordinary_currency_batch([earnings])


func _attach_ordinary_currency_batch(accounts: Array[OrdinaryCurrency]) -> bool:
	if (_identity.is_empty() or _exit != Exit.ACTIVE or _ordinary_ending or _closing != null
			or _gateway != null or _host_opening != null):
		return false
	var combined := _ordinary_currency.duplicate()
	for earnings: OrdinaryCurrency in accounts:
		if (earnings == null or not earnings.belongs_to(_identity["run"], _identity["rules"], _identity["catalog"], _identity["role"])
				or (_ordinary_session != null and not _ordinary_session.tracks(earnings))):
			return false
		for existing: OrdinaryCurrency in combined:
			if existing.recipient() == earnings.recipient() and existing.account() == earnings.account():
				return false
		combined.append(earnings)
	_ordinary_currency = combined
	return true


func _accrue_closed_ordinary(allocations: Dictionary[OrdinaryCurrency, Dictionary]) -> bool:
	if not _resolving or _closing == null or _ordinary_session == null or not _ordinary_session.is_open():
		return false
	for account: OrdinaryCurrency in allocations:
		if account not in _ordinary_currency:
			return false
	return OrdinaryCurrency._accrue_closed_group(allocations)


## The playable solo composition starts only after its opening image is durable.
func require_ordinary_opening() -> bool:
	if (_identity.get("role") != RunSetup.Role.SOLO or _closed_tick != 0
			or _closing != null or _ordinary_session != null):
		return false
	_ordinary_opening_required = true
	return true


## A host composition supplies the completed opening before admitting either seat.
func _require_host_opening(image: PackedByteArray) -> bool:
	if (_identity.get("role") != RunSetup.Role.HOST or _closed_tick != 0 or _closing != null
			or _exit != Exit.ACTIVE or _ordinary_session != null or _ordinary_opening_required
			or image.is_empty() or image.size() > ProfileMutation.MAX_OCCURRENCE_BYTES):
		return false
	for input: SeatInputs in _inputs.values():
		if not input.primary.pending.is_empty() or not input.reliable.pending.is_empty() or input.overflowed:
			return false
	_host_opening = ProfileMutation.Frontier.new()
	_host_opening.run = String(_identity["run"])
	_host_opening.epoch = _epoch
	_host_opening.image = image.duplicate()
	_ordinary_opening_required = true
	return true


func _host_opening_pending() -> bool:
	return _host_opening != null and (_ordinary_session == null or not _ordinary_session.is_open())


## The live shell confirms the issuer's activity before opening earning groups.
func begin_ordinary_session(profile: ProfileStore, opening: ProfileMutation.Frontier = null) -> bool:
	if (_identity.is_empty() or _exit != Exit.ACTIVE or _ordinary_ending or _gateway != null
			or _resolving or _detached_replay or profile == null):
		return false
	if _host_opening != null:
		if opening != null:
			return false
		opening = _host_opening
	if _ordinary_opening_required and opening == null:
		return false
	if (opening != null and ((_host_opening == null and _identity["role"] != RunSetup.Role.SOLO)
			or _closing != null or _closed_tick != 0
			or opening.run != _identity["run"] or opening.epoch != _epoch or opening.tick != 0)):
		return false
	if _ordinary_session != null:
		if not _ordinary_session.uses(profile) or not _ordinary_session.matches_opening(opening):
			return false
	else:
		for earnings: OrdinaryCurrency in _ordinary_currency:
			if not earnings.issued_by(profile) or earnings.oldest_eligible_usec() >= 0:
				return false
		_ordinary_session = ProfileOrdinarySession.prepare(profile, _identity["run"], _identity["rules"],
			_identity["catalog"], opening, _host_opening != null)
		if _ordinary_session == null:
			return false
	return _ordinary_session.open()


## Also used by the group owner before opening an earning boundary within a tick.
func can_open_earning_group() -> bool:
	if (_exit != Exit.ACTIVE or _ordinary_ending or (_closing != null and not _resolving) or _gateway != null
			or (_ordinary_session != null and not _ordinary_session.is_open())
			or (_ordinary_opening_required and _ordinary_session == null)):
		return false
	var permitted := true
	for earnings: OrdinaryCurrency in _ordinary_currency:
		if not earnings.can_earn():
			permitted = false
	return permitted


## An empty recipient flushes the run. A purchase or personal settlement
## can require the recipient's own pending earnings before it commits.
func flush_ordinary_currency(recipient: String = "") -> bool:
	var settled := true
	for earnings: OrdinaryCurrency in _ordinary_currency:
		if (recipient.is_empty() or earnings.recipient() == recipient) and not earnings.flush():
			settled = false
	return settled


func service_ordinary_currency() -> void:
	for earnings: OrdinaryCurrency in _ordinary_currency:
		earnings.service()


func settle_orderly_quit() -> bool:
	return _settle_exit(Exit.QUIT)


## Supply the closed authority component after all ordinary earnings settle.
## WP24 owns the full recovery image and the durable suspension acknowledgement.
func prepare_orderly_suspension() -> Dictionary:
	if (_gateway != null or _closing != null or (_ordinary_ending and _exit == Exit.ACTIVE)
			or _identity.get("role") != RunSetup.Role.HOST or not _settle_exit(Exit.SUSPEND)):
		return {}
	return _closed_checkpoint()


## Fence every account before flushing the first, so a partial success
## cannot admit new earnings before the remaining accounts settle.
func _settle_exit(requested: Exit) -> bool:
	if (_identity.is_empty() or _resolving or _victory_write_pending or (_ordinary_ending and _closing != null)
			or (_exit == Exit.QUIT and requested != Exit.QUIT)):
		return false
	_exit = requested
	return _close_ordinary_session()


## The party calls this only after combat or survival has decided a terminal result.
func settle_terminal_currency() -> bool:
	return not _identity.is_empty() and not _victory_write_pending and _close_ordinary_session()


func _settle_victory_award(payout: RunVictoryPayout, mutation: ProfileMutation) -> bool:
	_victory_write_pending = true
	_seal_ordinary_session()
	if (mutation == null or not belongs_to(StringName(mutation.frontier.run), mutation.frontier.epoch)
			or not flush_ordinary_currency() or not payout.confirm(mutation)):
		return false
	_victory_write_pending = false
	return true


func victory_award_pending() -> bool:
	return _victory_write_pending


func _seal_ordinary_session() -> void:
	if not _ordinary_ending:
		_ordinary_ending = true
		for earnings: OrdinaryCurrency in _ordinary_currency:
			earnings.end_earning()


func _close_ordinary_session() -> bool:
	_seal_ordinary_session()
	if not _ordinary_settled:
		_ordinary_settled = flush_ordinary_currency() and (_ordinary_session == null or _ordinary_session.settle())
	return _ordinary_settled


## Apply the accepted interact at its closed boundary. Revoke any input
## already queued for this seat's old realm and keep the shared clock.
func transfer_seat(intent: RunIntent, party: RunParty, source: RealmGeometry, destination: RealmGeometry,
		at: RealmSweep.Point) -> bool:
	if not accepted_interaction(intent, party) or source == null or destination == null or source.realm_id != intent.realm_id:
		return false
	var seat := intent.seat_id
	if not party.transfer_living(seat, _closed_tick, source, destination, at):
		return false
	_retire_scope(seat)
	_realms[seat] = destination.realm_id
	_observation["outcomes"].append({"seat": seat, "realm_entered": destination.realm_id})
	return true


## Reserve the route before binding the party. An incomplete assembly leaves
## the previous owner and previously reserved approaches intact.
func bind_gateway_party(party: RunParty, world: WorldExploration,
		approaches: Dictionary[StringName, RealmSweep.Point], exclusive: bool) -> bool:
	if (party == null or world == null or not party.owns_geometry(world.geometry())
			or approaches.is_empty() or (not exclusive and approaches.size() != 1)
			or _identity.is_empty()
			or not party.belongs_to(_identity["run"], _epoch)
			or _epoch != _identity["epoch"] or _exit != Exit.ACTIVE or _ordinary_ending
			or _closing != null or _resolving or _gateway != null
			or (_gateway_party != null and _gateway_party != party)):
		return false
	var reserved: Array[StringName] = []
	for id: StringName in approaches:
		if not world.reserve_route_approach(id, approaches[id], exclusive):
			for prior: StringName in reserved:
				world.release_route_approach(prior)
			return false
		reserved.append(id)
	_gateway_party = party
	return true


## Authored PR11 activities register with the bound party. The owner
## cannot change this roster during a held transfer.
func register_gateway_trial(id: StringName, trial: RunRealmTrial) -> bool:
	if (_identity.is_empty() or _epoch != _identity["epoch"] or _exit != Exit.ACTIVE
			or _ordinary_ending or _closing != null or _resolving or _gateway != null
			or not ProfileMutation.valid_id(String(id)) or trial == null or _gateway_trials.has(id)
			or _gateway_trials.find_key(trial) != null or not trial.is_for(_gateway_party)):
		return false
	_gateway_trials[id] = trial
	return true


func gateway_trial_outcomes() -> Dictionary[StringName, StringName]:
	return _gateway_trial_outcomes.duplicate()


## The normal owner checks its handle. An early request also needs live PR04
## proof from the Observatory bound to this authority and party.
func request_gateway(intent: RunIntent, party: RunParty, arena: RealmGeometry,
		arrivals: Dictionary[StringName, RealmSweep.Point], progression: PartyProgression,
		observatory: RunObservatoryGateway = null) -> GatewayResult:
	if (party != _gateway_party or not accepted_interaction(intent, party)
			or _epoch != _identity["epoch"] or _epoch == Quantity.INT_MAX
			or _closed_tick > MAX_TICK - ARENA_PREPARATION_TICKS
			or intent.realm_id != WorldTopology.OVERWORLD or arena == null or arena.realm_id != RunSetup.FINAL_REALM
			or not _progression_can_cross(progression)):
		return GatewayResult.REFUSED
	if observatory != null:
		if not observatory.permits_entry(self, party, intent):
			return GatewayResult.REFUSED
	elif _closed_tick < RunParty.COLLAPSE_TICK:
		return GatewayResult.REFUSED
	var transfer := party.stage_gateway(intent.seat_id, _closed_tick, arena, arrivals)
	if transfer == null:
		return GatewayResult.REFUSED
	_gateway = PendingGateway.new()
	_gateway.party = party
	_gateway.progression = progression
	_gateway.transfer = transfer
	_gateway.entrant = intent.seat_id
	_gateway.early = observatory != null
	return retry_gateway()


## A settled prefix never changes the old tick or clears its commands.
## Only the completed transition publishes the new epoch and all seat scopes.
func retry_gateway() -> GatewayResult:
	if _gateway == null or _exit != Exit.ACTIVE or _resolving:
		return GatewayResult.REFUSED
	_resolving = true
	var settled := flush_ordinary_currency()
	_resolving = false
	if not settled:
		return GatewayResult.SETTLEMENT_WAIT
	var attempt := _gateway
	_gateway = null
	if not _progression_can_cross(attempt.progression) or not attempt.party.enter_gateway(attempt.transfer, _epoch + 1):
		return GatewayResult.REFUSED
	attempt.progression.enter_gateway(_closed_tick, attempt.early)
	if attempt.early:
		_early_gateway_tick = _closed_tick
	_epoch += 1
	for seat: StringName in _realms:
		_retire_scope(seat)
		_realms[seat] = RunSetup.FINAL_REALM
	var ids: Array[StringName] = _gateway_trials.keys()
	ids.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	for id: StringName in ids:
		var outcome := _gateway_trials[id].finish_gateway_exit()
		if not outcome.is_empty():
			_gateway_trial_outcomes[id] = outcome
	_gateway_trials.clear()
	_gateway_party = null
	_observation["world_epoch"] = _epoch
	var entry := {"seat": attempt.entrant, "gateway_entered": RunSetup.FINAL_REALM}
	if not _gateway_trial_outcomes.is_empty():
		entry["trial_outcomes"] = gateway_trial_outcomes()
	_observation["outcomes"].append(entry)
	return GatewayResult.ENTERED


## Both gateways commit one entry tick to the same progression frontier.
## Read only the closed clock. Rescue and reward choices share that clock.
func arena_preparation(progression: PartyProgression) -> ArenaPreparation:
	if (_identity.is_empty() or _epoch == _identity["epoch"] or _exit != Exit.ACTIVE or _ordinary_ending
			or _closing != null or _gateway != null or _resolving or progression == null):
		return null
	var entered := progression.gateway_tick_for(_identity, _epoch)
	if entered <= 0 or entered > _closed_tick or entered > MAX_TICK - ARENA_PREPARATION_TICKS:
		return null
	if (_early_gateway_tick > 0 and entered != _early_gateway_tick
			or _early_gateway_tick == 0 and entered < RunParty.COLLAPSE_TICK):
		return null
	var preparation := ArenaPreparation.new()
	preparation.entered_at = entered
	preparation.ready_at = entered + ARENA_PREPARATION_TICKS
	preparation.remaining_ticks = maxi(0, preparation.ready_at - _closed_tick)
	return preparation


func _progression_can_cross(progression: PartyProgression) -> bool:
	return progression != null and progression.can_cross_gateway(_identity, _epoch, _closed_tick)


func accepted_interaction(intent: RunIntent, party: RunParty) -> bool:
	return (_exit == Exit.ACTIVE and not _ordinary_ending and _gateway == null and _closing == null and not _resolving
		and intent != null and party != null
		and intent.action == PlayerCommand.INTERACT and intent.valid_payload() and intent.tick == _closed_tick
		and belongs_to(intent.run_id, intent.epoch) and party.belongs_to(intent.run_id, intent.epoch)
		and _realms.get(intent.seat_id) == intent.realm_id and intent.receipt() in _observation["accepted"])


func _retire_scope(seat: StringName) -> void:
	var inputs := _inputs[seat]
	for sequence: int in inputs.primary.pending:
		inputs.primary.through = maxi(inputs.primary.through, sequence)
	inputs.published_movement = inputs.primary.through
	inputs.primary.pending.clear()
	inputs.reliable = InputStream.new()
	inputs.overflowed = false


## The trusted adapter retires the reliable stream when its binding ends.
## Movement keeps its existing watermark through connection and scope changes.
func retire_reliable_interactions(run: StringName, epoch: int, seat: StringName, realm: StringName) -> void:
	if belongs_to(run, epoch) and _realms.get(seat) == realm:
		_inputs[seat].reliable = InputStream.new()


## The binding is supplied by the adapter. The intent alone cannot nominate its sender.
func submit(bound_seat: StringName, intent: RunIntent) -> Admission:
	if (_detached_replay or _identity.is_empty() or _exit != Exit.ACTIVE or _ordinary_ending or _closing != null or _resolving
			or _gateway != null or intent == null or _closed_tick >= MAX_TICK
			or (_ordinary_opening_required and (_ordinary_session == null or not _ordinary_session.is_open()))):
		return Admission.INACTIVE
	if intent.run_id != _identity["run"]:
		return Admission.WRONG_RUN
	if intent.epoch != _epoch:
		return Admission.WRONG_EPOCH
	if bound_seat != intent.seat_id or not _realms.has(bound_seat):
		return Admission.WRONG_SEAT
	if intent.realm_id != _realms[bound_seat]:
		return Admission.WRONG_REALM
	if intent.tick != next_tick():
		return Admission.WRONG_TICK
	var inputs := _inputs[bound_seat]
	var stream := inputs.reliable if intent.reliable else inputs.primary
	if intent.sequence <= stream.through:
		return Admission.STALE_SEQUENCE
	if not _supports_action(intent.action) or not intent.valid_payload():
		return Admission.UNSUPPORTED_ACTION

	if inputs.overflowed:
		return Admission.QUEUE_FULL
	if stream.pending.has(intent.sequence):
		var previous := stream.pending[intent.sequence]
		if previous != null and previous.matches_payload(intent):
			return Admission.DUPLICATE
		# Neither of two conflicting envelopes can win by arriving first.
		stream.pending[intent.sequence] = null
		return Admission.CONFLICT
	if inputs.primary.pending.size() + inputs.reliable.pending.size() >= MAX_OPEN_INTENTS_PER_SEAT:
		# Reject this seat's whole batch. Arrival order cannot select the survivors.
		inputs.overflowed = true
		inputs.primary.pending.clear()
		inputs.reliable.pending.clear()
		return Admission.QUEUE_FULL
	stream.pending[intent.sequence] = intent.copy()
	return Admission.QUEUED


## Called by the authoritative fixed-step driver. No signals or view callbacks run here.
func close_tick() -> bool:
	if (_identity.is_empty() or _closed_tick >= MAX_TICK or _resolving or _exit != Exit.ACTIVE
			or (_detached_replay and not _replay_staged)):
		return false
	if _closing == null and not can_open_earning_group():
		return false
	_resolving = true
	var tick := next_tick()
	if _closing == null:
		_closing = _resolve_open_tick(tick)
	if not _closing.resolved:
		_closing.resolved = _finish_resolved_tick(tick, _closing.outcomes)
	var published := _closing.resolved and _confirm_resolved_tick(tick, _closing)
	if published:
		_closed_tick = tick
		_closed_input_epoch = _epoch
		_closed_input_watermarks = _closing.watermarks
		_publish(_closing.accepted, _closing.conflicts, _closing.overflowed, _closing.outcomes)
		_closing = null
		_replay_staged = false
	_resolving = false
	return published


func has_unpublished_tick() -> bool:
	return _closing != null


func _resolve_open_tick(tick: int) -> ClosingTick:
	var accepted: Array[RunIntent] = []
	var closing := _take_inputs(_inputs, accepted)
	closing.outcomes = _resolve_tick(tick, accepted, _random)
	return closing


func _take_inputs(input_by_seat: Dictionary[StringName, SeatInputs], accepted: Array[RunIntent]) -> ClosingTick:
	var closing := ClosingTick.new()
	for seat: StringName in _realms:
		var inputs := input_by_seat[seat]
		if inputs.overflowed:
			closing.overflowed.append(seat)
			inputs.overflowed = false
		# The two streams keep independent sequence domains. Movement resolves
		# first and reliable interactions retain their own admitted order.
		for stream: InputStream in [inputs.primary, inputs.reliable]:
			var sequences := stream.pending.keys()
			sequences.sort()
			for sequence: int in sequences:
				var intent := stream.pending[sequence]
				if intent == null:
					var conflict := {"seat": seat, "sequence": sequence}
					if stream == inputs.reliable:
						conflict["reliable"] = true
					closing.conflicts.append(conflict)
				else:
					accepted.append(intent)
				stream.through = sequence
			stream.pending.clear()
		closing.watermarks[seat] = [inputs.primary.through, inputs.reliable.through]

	for intent: RunIntent in accepted:
		closing.accepted.append(intent.receipt())
	return closing


## Detached authority result. View adapters must project their permitted subset.
func closed_result() -> Dictionary:
	return _observation.duplicate(true)


## The last admitted batch, including idle ticks and exhausted sequences.
## These cursors precede any subsequent realm or connection retirement.
func closed_input_frame() -> Dictionary:
	if _closed_input_watermarks.is_empty():
		return {}
	var frame := {"run": _identity["run"], "epoch": _closed_input_epoch, "tick": _observation["tick"],
		"accepted": _observation["accepted"], "conflicts": _observation["conflicts"],
		"overflowed": _observation["overflowed"], "watermarks": _closed_input_watermarks}
	return frame.duplicate(true)


## Stage one already proved local frame on a detached restored authority.
## Close it through the normal causal driver once the input projection agrees.
func stage_recovered_inputs(frame: Dictionary) -> bool:
	if (not _detached_replay or _replay_staged or _resolving or not can_open_earning_group() or _closed_tick >= MAX_TICK
			or frame.size() != 7 or not frame.get("run") is StringName or frame["run"] != _identity["run"]
			or not frame.get("epoch") is int or frame["epoch"] != _epoch
			or not frame.get("tick") is int or frame["tick"] != next_tick()):
		return false
	var accepted: Variant = frame.get("accepted")
	var conflicts: Variant = frame.get("conflicts")
	var overflowed: Variant = frame.get("overflowed")
	var watermarks: Variant = frame.get("watermarks")
	if (not accepted is Array or not conflicts is Array or not overflowed is Array or not watermarks is Dictionary
			or accepted.size() + conflicts.size() > _inputs.size() * MAX_OPEN_INTENTS_PER_SEAT
			or overflowed.size() > _inputs.size() or watermarks.size() != _inputs.size()):
		return false

	var staged: Dictionary[StringName, SeatInputs] = {}
	for seat: StringName in _inputs:
		var current := _inputs[seat]
		var through: Variant = watermarks.get(seat)
		if (current.overflowed or not current.primary.pending.is_empty() or not current.reliable.pending.is_empty()
				or not through is Array or through.size() != 2 or not through[0] is int or not through[1] is int):
			return false
		staged[seat] = _copy_admission(current)
	for seat: Variant in overflowed:
		if not seat is StringName or not staged.has(seat) or staged[seat].overflowed:
			return false
		staged[seat].overflowed = true
	for receipt: Variant in accepted:
		var intent := RunIntent.from_receipt(_identity["run"], _epoch, next_tick(), receipt)
		if (intent == null or _realms.get(intent.seat_id) != intent.realm_id or not _supports_action(intent.action)
				or not _append_replay_intent(staged.get(intent.seat_id), intent.sequence, intent.reliable, intent)):
			return false
	for conflict: Variant in conflicts:
		if not conflict is Dictionary or not conflict.get("seat") is StringName or not conflict.get("sequence") is int:
			return false
		var reliable: Variant = conflict.get("reliable", false)
		if not reliable is bool or not _append_replay_intent(staged.get(conflict["seat"]), conflict["sequence"], reliable):
			return false

	var preview: Dictionary[StringName, SeatInputs] = {}
	for seat: StringName in staged:
		preview[seat] = _copy_admission(staged[seat])
	var intents: Array[RunIntent] = []
	var expected := _take_inputs(preview, intents)
	if (expected.accepted != accepted or expected.conflicts != conflicts
			or expected.overflowed != overflowed or expected.watermarks != watermarks):
		return false
	_inputs.assign(staged)
	_replay_staged = true
	return true


static func _append_replay_intent(input: SeatInputs, sequence: int, reliable: bool, intent: RunIntent = null) -> bool:
	if (input == null or input.overflowed
			or input.primary.pending.size() + input.reliable.pending.size() >= MAX_OPEN_INTENTS_PER_SEAT):
		return false
	var stream := input.reliable if reliable else input.primary
	if sequence <= stream.through or stream.pending.has(sequence):
		return false
	stream.pending[sequence] = intent
	return true


static func _copy_admission(input: SeatInputs) -> SeatInputs:
	var result := SeatInputs.new()
	result.primary.through = input.primary.through
	result.primary.pending = input.primary.pending.duplicate()
	result.reliable.through = input.reliable.through
	result.reliable.pending = input.reliable.pending.duplicate()
	result.published_movement = input.published_movement
	result.overflowed = input.overflowed
	return result


## The last closed admission/RNG frontier. Pending intents are never checkpointed.
func checkpoint() -> Dictionary:
	if _identity.is_empty() or _exit != Exit.ACTIVE or _closing != null or _resolving or _gateway != null:
		return {}
	return _closed_checkpoint()


func _closed_checkpoint() -> Dictionary:
	return _checkpoint_at(_closed_tick)


func _checkpoint_at(tick: int) -> Dictionary:
	var sequences: Dictionary[StringName, int] = {}
	var reliable_sequences: Dictionary[StringName, int] = {}
	var shared: bool = _identity["role"] == RunSetup.Role.HOST
	for seat: StringName in _inputs:
		sequences[seat] = _inputs[seat].primary.through
		if shared:
			reliable_sequences[seat] = _inputs[seat].reliable.through
	var saved := {
		"version": CHECKPOINT_VERSION,
		"engine": Engine.get_version_info()["hash"],
		"identity": _identity.duplicate(true),
		"tick": tick,
		"sequences": sequences,
		"random": _random.checkpoint(),
	}
	if shared:
		saved["reliable_sequences"] = reliable_sequences
	if _realms != _identity["initial_realms"]:
		saved["current_realms"] = _realms.duplicate()
	if _epoch != _identity["epoch"]:
		saved["world_epoch"] = _epoch
	if _early_gateway_tick > 0:
		saved["early_gateway_tick"] = _early_gateway_tick
	if not _gateway_trial_outcomes.is_empty():
		saved["gateway_trial_outcomes"] = gateway_trial_outcomes()
	return saved


## Restores locally supplied, same-build data into a new authority. WP24 owns recovery proof.
func restore(setup: RunSetup, local_authority_id: StringName, saved: Dictionary, detached_replay: bool = false) -> bool:
	if not _identity.is_empty() or setup == null or not setup.is_valid_for(local_authority_id):
		return false
	if saved.get("version") != CHECKPOINT_VERSION or saved.get("engine") != Engine.get_version_info()["hash"]:
		return false
	if saved.get("identity") != setup.identity() or not saved.get("tick") is int:
		return false
	var tick: int = saved["tick"]
	if tick < 0 or tick > MAX_TICK or not saved.get("sequences") is Dictionary:
		return false
	var sequences: Dictionary = saved["sequences"]
	var has_reliable := saved.has("reliable_sequences")
	var reliable_sequences: Variant = saved.get("reliable_sequences", {})
	if detached_replay and not has_reliable:
		return false
	if (has_reliable and (setup.role != RunSetup.Role.HOST or not reliable_sequences is Dictionary
			or reliable_sequences.size() != setup.initial_realms.size())):
		return false
	var realms: Variant = saved.get("current_realms", setup.initial_realms)
	var epoch: Variant = saved.get("world_epoch", setup.epoch)
	if not epoch is int or epoch < setup.epoch or epoch - setup.epoch > 1:
		return false
	var early_tick := 0
	if saved.has("early_gateway_tick"):
		var entry: Variant = saved["early_gateway_tick"]
		if epoch == setup.epoch or not RunObservatoryGateway.valid_early_tick(setup.seed, entry, tick):
			return false
		early_tick = entry
	var trial_outcomes: Variant = saved.get("gateway_trial_outcomes", {})
	if not trial_outcomes is Dictionary:
		return false
	if saved.has("gateway_trial_outcomes") and (epoch == setup.epoch or trial_outcomes.is_empty()):
		return false
	for id: Variant in trial_outcomes:
		var outcome: Variant = trial_outcomes[id]
		if (not id is StringName or not ProfileMutation.valid_id(String(id))
				or not outcome is StringName or outcome not in RunRealmTrial.GATEWAY_OUTCOMES):
			return false
	if sequences.size() != setup.initial_realms.size():
		return false
	if (not realms is Dictionary or realms.size() != setup.initial_realms.size()
			or (tick == 0 and realms != setup.initial_realms)):
		return false
	for seat: StringName in setup.initial_realms:
		var sequence: Variant = sequences.get(seat)
		var reliable: Variant = reliable_sequences.get(seat) if has_reliable else 0
		var realm: Variant = realms.get(seat)
		if (not sequence is int or sequence < 0 or (tick == 0 and sequence != 0)
				or not reliable is int or reliable < 0 or (tick == 0 and reliable != 0)
				or not realm is StringName or realm.is_empty()):
			return false
		if epoch != setup.epoch and ((early_tick == 0 and tick < RunParty.COLLAPSE_TICK) or realm != RunSetup.FINAL_REALM):
			return false
		if epoch == setup.epoch and realm == RunSetup.FINAL_REALM and setup.initial_realms[seat] != realm:
			return false
	var random := RunRandom.new(setup.seed)
	if not saved.get("random") is Dictionary or not random.restore(saved["random"]):
		return false
	if tick == 0 and not saved["random"].is_empty():
		return false
	_install(setup, random, tick, sequences, reliable_sequences)
	_detached_replay = detached_replay
	_epoch = epoch
	_early_gateway_tick = early_tick
	_gateway_trial_outcomes.assign(trial_outcomes)
	for seat: StringName in _realms:
		_realms[seat] = realms[seat]
	_publish([], [], [], [])
	return true


func _install(setup: RunSetup, random: RunRandom, tick: int, sequences: Dictionary,
		reliable_sequences: Dictionary = {}) -> void:
	_identity = setup.identity()
	_epoch = setup.epoch
	_realms.assign(_identity["initial_realms"])
	_random = random
	_closed_tick = tick
	for seat: StringName in _realms:
		var inputs := SeatInputs.new()
		inputs.primary.through = sequences.get(seat, 0)
		inputs.reliable.through = reliable_sequences.get(seat, 0)
		_inputs[seat] = inputs
	_publish([], [], [], [])


func _publish(
		accepted: Array[Dictionary],
		conflicts: Array[Dictionary],
		overflowed: Array[StringName],
		outcomes: Array[Dictionary]
) -> void:
	for inputs: SeatInputs in _inputs.values():
		inputs.published_movement = inputs.primary.through
	_observation = _observation_at(_closed_tick, accepted, conflicts, overflowed, outcomes)


func _observation_at(tick: int, accepted: Array[Dictionary], conflicts: Array[Dictionary],
		overflowed: Array[StringName], outcomes: Array[Dictionary]) -> Dictionary:
	var observation := {
		"tick": tick,
		"accepted": accepted,
		"conflicts": conflicts,
		"overflowed": overflowed,
		"outcomes": outcomes.duplicate(true),
	}
	if _epoch != _identity["epoch"]:
		observation["world_epoch"] = _epoch
	return observation


## Rules supply supported semantic actions and resolve a whole canonical batch.
## Outcomes are closed facts containing value data, with no live object references.
func _supports_action(_action: StringName) -> bool:
	return false


func _resolve_tick(_tick: int, _accepted: Array[RunIntent], _streams: RunRandom) -> Array[Dictionary]:
	return []


## A storage wait can keep the admitted batch private until it can close.
func _finish_resolved_tick(_tick: int, _outcomes: Array[Dictionary]) -> bool:
	return true


## A resolved batch waits here without running its simulation again.
func _confirm_resolved_tick(_tick: int, _closing_tick: ClosingTick) -> bool:
	return true
