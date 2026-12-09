class_name OrdinaryCurrency
extends RefCounted
## One original run, recipient and currency account. A dispatch keeps its
## source occurrences and their original clock until the exact receipt exists.

enum Eligibility { QUEUED, DUPLICATE, CONFLICT, INVALID, FENCED }

const MAX_AGE_USEC := 5_000_000
const DISPATCH_AGE_USEC := 4_000_000
const MAX_BATCH := ProfileMutation.MAX_ITEMS >> 1 # Source and amount claim per occurrence.
const Commit := ProfileStore.CommitResult

class Earning:
	var occurrence: String
	var amount: Quantity
	var eligible_at: int
	var source_claim: String
	var value_claim: String
	var operation: String

class Batch:
	var mutation: ProfileMutation
	var digest: String
	var occurrences: Array[String] = []

var _store: ProfileStore
var _binding: ProfileGrant.Binding
var _issuer_profile: String
var _signer: CryptoKey
var _account: String
var _scope: Array[String]
var _facts_scope: Array[String]
var _clock: Callable
var _now := -1
var _oldest := -1
var _fault_since := -1
var _elapsed_fault := 0
var _ending := false
var _pending: Dictionary[String, Earning] = {}
var _in_flight: Dictionary[String, Batch] = {}


static func begin(store: ProfileStore, binding: ProfileGrant.Binding, issuer: CryptoKey, account: String,
		clock: Callable = Callable()) -> OrdinaryCurrency:
	if (store == null or store.identity().is_empty() or binding == null or issuer == null or issuer.is_public_only()
			or not ProfileGrant.valid_field(account) or not account.begins_with("currency/")):
		return null
	var paired := ProfileGrant.Binding.restore(binding.record())
	if paired == null or ProfileGrant.fingerprint(issuer) != ProfileGrant.fingerprint(paired.issuer):
		return null
	if paired.recipient == store.identity():
		if ProfileGrant.fingerprint(paired.issuer) != ProfileGrant.fingerprint(paired.recipient_key):
			return null
	else:
		var saved := store.grant_binding(paired.run, paired.recipient)
		if saved == null or saved.fields() != paired.fields():
			return null
	var tracker := _initialize(store, account, paired.fields(), clock)
	tracker._binding = paired
	tracker._signer = issuer
	return tracker


## A solo issuer applies only to its own opened profile. The persistent
## profile identity supplies its source scope, with no transferable grant.
static func begin_local(store: ProfileStore, setup: RunSetup, account: String,
		clock: Callable = Callable()) -> OrdinaryCurrency:
	if (store == null or store.identity().is_empty() or setup == null or setup.role != RunSetup.Role.SOLO
			or not setup.is_valid_for(setup.authority_id) or not ProfileGrant.valid_field(String(setup.run_id))
			or not ProfileGrant.valid_field(String(setup.rules_revision)) or not ProfileGrant.valid_field(String(setup.catalog_revision))
			or not ProfileGrant.valid_field(account) or not account.begins_with("currency/")):
		return null
	var profile_id := store.identity()
	var public_identity := "local/" + JSON.stringify(["profile", profile_id]).sha256_text()
	var facts: Array[String] = [String(setup.run_id), String(setup.rules_revision), String(setup.catalog_revision),
		profile_id, public_identity, public_identity]
	return _initialize(store, account, facts, clock)


static func _initialize(store: ProfileStore, account: String, facts: Array[String], clock: Callable) -> OrdinaryCurrency:
	var tracker := OrdinaryCurrency.new()
	tracker._store = store
	tracker._issuer_profile = store.identity()
	tracker._account = account
	tracker._facts_scope = facts
	tracker._scope = [facts[0], facts[3], facts[4], account]
	tracker._clock = clock
	return tracker


func belongs_to(run: StringName, rules: StringName, catalog: StringName, role: RunSetup.Role) -> bool:
	return (_facts_scope.size() == 6 and (_binding != null or role == RunSetup.Role.SOLO)
		and _facts_scope[0] == String(run) and _facts_scope[1] == String(rules) and _facts_scope[2] == String(catalog))


func recipient() -> String:
	return _facts_scope[3] if _facts_scope.size() == 6 else ""


func account() -> String:
	return _account


func issued_by(store: ProfileStore) -> bool:
	return store != null and store == _store and store.identity() == _issuer_profile


func is_local_recipient() -> bool:
	return not _issuer_profile.is_empty() and recipient() == _issuer_profile


func shares_issuer_with(other: OrdinaryCurrency) -> bool:
	return (other != null and _facts_scope.size() == 6 and other._facts_scope.size() == 6
		and _store == other._store and _facts_scope[4] == other._facts_scope[4])


func original_binding_digest() -> String:
	if _binding == null or not issued_by(_store):
		return ""
	var retained := _store.grant_binding(_binding.run, _binding.recipient)
	if retained == null or retained.fields() != _binding.fields():
		return ""
	return ProfileMutation.retain_binding(retained).record().sha256_text()


## A terminal award uses the same original recipient as ordinary settlement.
func append_victory_currency(mutation: ProfileMutation, amounts: Dictionary[String, Quantity],
		record: PackedByteArray = PackedByteArray()) -> bool:
	if not issued_by(_store):
		return false
	if is_local_recipient():
		mutation.deltas.assign(amounts)
		return true
	if original_binding_digest().is_empty():
		return false
	for account_id: String in amounts:
		var bytes := ProfileGrant.sign_authorization(_binding, _signer, mutation.id,
			ProfileGrant.Kind.CURRENCY, account_id, amounts[account_id])
		var grant := ProfileGrant.open_authorization(bytes, _binding)
		if grant == null:
			return false
		mutation.grants.append(_outbox_entry(grant, bytes))
	if not record.is_empty():
		var bytes := ProfileGrant.sign_victory_context(_binding, _signer, mutation.id, record)
		var grant := ProfileGrant.open_authorization(bytes, _binding)
		if grant == null:
			return false
		mutation.grants.append(_outbox_entry(grant, bytes))
	return true


## Use the run's paired currency recipients to prepare a discrete award. A
## released placement uses one ledger transaction for every eligible profile.
func draft_container_pickup(realm: StringName, stock: WorldExploration.ContainerContents,
		recipients: Array[OrdinaryCurrency]) -> ProfileMutation:
	if (not is_local_recipient() or not issued_by(_store) or realm.is_empty() or stock == null
			or stock.item != &"ordinary_currency" or stock.placement.is_empty() or stock.revision < 1
			or stock.amount == null or stock.amount.sign_value <= 0 or recipients.is_empty()):
		return null
	var mutation := ProfileMutation.new()
	mutation.id = "container/" + JSON.stringify([_facts_scope[0], _facts_scope[4], realm, stock.placement]).sha256_text()
	mutation.rules = _facts_scope[1]
	mutation.catalog = _facts_scope[2]
	mutation.claims.append(mutation.id)
	mutation.claims.append("container-value/" + JSON.stringify([mutation.id, mutation.rules, mutation.catalog,
		stock.revision, stock.item, QuantityCodec.encode(stock.amount).hex_encode()]).sha256_text())
	var seen: Dictionary[String, bool] = {}
	for tracker: OrdinaryCurrency in recipients:
		if (not shares_issuer_with(tracker) or tracker._account != _account
				or tracker._facts_scope.slice(0, 3) != _facts_scope.slice(0, 3) or seen.has(tracker.recipient())):
			return null
		seen[tracker.recipient()] = true
		if tracker == self:
			mutation.deltas[_account] = stock.amount
		else:
			var bytes := tracker._sign_currency(mutation.id, stock.amount)
			var grant := ProfileGrant.open_authorization(bytes, tracker._binding)
			if grant == null:
				return null
			mutation.grants.append(tracker._outbox_entry(grant, bytes))
	return mutation if not mutation.record().is_empty() else null


func settle_container_pickup(mutation: ProfileMutation, verify_existing := false) -> ProfileStore.CommitResult:
	if (mutation == null or not issued_by(_store) or not mutation.id.begins_with("container/")
			or mutation.claims.size() != 2 or mutation.claims[0] != mutation.id):
		return Commit.INVALID
	# Resolve this operation's uncertain write before reading its claims.
	var prior := _store.lookup(mutation.id)
	if verify_existing:
		if prior.status == Commit.COMMITTED and prior.digest != mutation.record().sha256_text():
			return Commit.CONFLICT
		return prior.status
	if prior.status == Commit.COMMITTED:
		# A repeated live pickup keeps the original recipient allocation.
		var value := _store.lookup_claim(mutation.claims[1])
		if value.status == Commit.COMMITTED:
			return Commit.DUPLICATE if value.id == prior.id else Commit.CONFLICT
		return Commit.CONFLICT if value.status == Commit.MISSING else value.status
	if prior.status != Commit.MISSING:
		return prior.status
	return _store.commit_confirmed(mutation).status


## The authoritative driver calls before opening another earning group.
## Service continues while this fence is raised.
func can_earn() -> bool:
	return not _ending and _poll() and _fault_since < 0


func end_earning() -> void:
	_ending = true


func accrue(occurrence: String, amount: Quantity) -> Eligibility:
	if not ProfileGrant.valid_field(occurrence) or amount == null or amount.sign_value <= 0:
		return Eligibility.INVALID
	if not can_earn():
		return Eligibility.FENCED
	var prior: Earning = _pending.get(occurrence)
	if prior != null:
		return Eligibility.DUPLICATE if prior.amount.compare(amount) == 0 else Eligibility.CONFLICT
	_enqueue(occurrence, amount)
	return Eligibility.QUEUED


## The authority has just checked its clock at combat publication. Validate
## the complete allocation before inserting any recipient's earning.
static func _accrue_closed_group(allocations: Dictionary[OrdinaryCurrency, Dictionary]) -> bool:
	for tracker: OrdinaryCurrency in allocations:
		if (tracker == null or tracker._ending or tracker._fault_since >= 0 or tracker._now < 0
				or tracker._store.identity() != tracker._issuer_profile):
			return false
		var sources: Dictionary[String, Quantity] = allocations[tracker]
		for occurrence: String in sources:
			var amount := sources[occurrence]
			if not ProfileGrant.valid_field(occurrence) or amount == null or amount.sign_value <= 0:
				return false
			var prior: Earning = tracker._pending.get(occurrence)
			if prior != null and prior.amount.compare(amount) != 0:
				return false
	for tracker: OrdinaryCurrency in allocations:
		var sources: Dictionary[String, Quantity] = allocations[tracker]
		for occurrence: String in sources:
			if not tracker._pending.has(occurrence):
				tracker._enqueue(occurrence, sources[occurrence])
	return true


func _enqueue(occurrence: String, amount: Quantity) -> void:
	var earned := _earning_record(occurrence, amount)
	_pending[occurrence] = earned
	if _oldest < 0:
		_oldest = _now


## Recovering a closed group requires the original amount and recipient's receipt.
func has_confirmed_earning(occurrence: String, amount: Quantity) -> bool:
	if (not issued_by(_store) or not ProfileGrant.valid_field(occurrence)
			or amount == null or amount.sign_value <= 0):
		return false
	var earned := _earning_record(occurrence, amount)
	var prior := _store.lookup_claim(earned.source_claim)
	if prior.status != Commit.COMMITTED:
		return false
	var facts := _store.lookup_claim(earned.value_claim)
	return facts.status == Commit.COMMITTED and facts.id == prior.id


func _earning_record(occurrence: String, amount: Quantity) -> Earning:
	var earned := Earning.new()
	earned.occurrence = occurrence
	earned.amount = amount
	earned.eligible_at = _now
	earned.source_claim = "ordinary-source/" + JSON.stringify([_scope, occurrence]).sha256_text()
	earned.value_claim = "ordinary-value/" + JSON.stringify(
		[earned.source_claim, _facts_scope, QuantityCodec.encode(amount).hex_encode()]).sha256_text()
	return earned


func oldest_eligible_usec() -> int:
	return _oldest


func fault_elapsed_usec() -> int:
	_poll()
	return _elapsed_fault if _fault_since < 0 else _elapsed_fault + (_now - _fault_since)


func pending_amount() -> Quantity:
	var total := Quantity.from_count(0)
	for earned: Earning in _pending.values():
		total = total.add(earned.amount)
		if total == null:
			return null
	return total


## Dispatch moves each selected occurrence to an immutable transaction draft.
## Another batch may finish first. Each stays pending until confirmation.
func dispatch(force: bool = false) -> String:
	if not _poll():
		return ""
	var queued: Array[Earning] = []
	for earned: Earning in _pending.values():
		if earned.operation.is_empty():
			queued.append(earned)
	if queued.is_empty():
		return ""
	queued.sort_custom(func(first: Earning, second: Earning) -> bool:
		return first.occurrence < second.occurrence if first.eligible_at == second.eligible_at else first.eligible_at < second.eligible_at)
	if not force and queued.size() < MAX_BATCH and _now - queued[0].eligible_at < DISPATCH_AGE_USEC:
		return ""
	var drafted: Array[Earning] = []
	var total := Quantity.from_count(0)
	for earned: Earning in queued:
		var prior := _store.lookup_claim(earned.source_claim)
		if prior.status == Commit.COMMITTED:
			if not _same_earning(earned, prior):
				return ""
			_pending.erase(earned.occurrence)
			_refresh_oldest()
			continue
		if prior.status != Commit.MISSING:
			return ""
		var sum := total.add(earned.amount)
		if sum == null:
			break
		drafted.append(earned)
		total = sum
		if drafted.size() == MAX_BATCH:
			break
	if drafted.is_empty():
		_release_if_settled()
		return ""
	var batch := _draft(drafted, total)
	if batch == null:
		return ""
	for earned: Earning in drafted:
		earned.operation = batch.mutation.id
	_in_flight[batch.mutation.id] = batch
	return batch.mutation.id


func write_batch(operation: String) -> ProfileStore.Receipt:
	var batch: Batch = _in_flight.get(operation)
	if batch == null or not _poll():
		return _verdict(Commit.INVALID, operation)
	var prior := _read_exact(batch)
	if prior.status == Commit.COMMITTED:
		prior.status = Commit.DUPLICATE
		return prior
	if prior.status != Commit.MISSING:
		return prior
	var posted := _store.commit_confirmed(batch.mutation)
	_poll()
	return posted


func confirm_batch(operation: String) -> ProfileStore.Receipt:
	var batch: Batch = _in_flight.get(operation)
	if batch == null or not _poll():
		return _verdict(Commit.INVALID, operation)
	var durable := _read_exact(batch)
	if durable.status == Commit.COMMITTED:
		for occurrence: String in batch.occurrences:
			_pending.erase(occurrence)
		_in_flight.erase(operation)
		_refresh_oldest()
		_release_if_settled()
	return durable


## Flush callers wait for true before leaving a mandatory boundary. A
## failure keeps the transaction and earning clock for service/retry.
func flush() -> bool:
	if not _poll():
		return false
	_service_in_flight()
	if not _in_flight.is_empty():
		return false
	while not _pending.is_empty():
		var operation := dispatch(true)
		if operation.is_empty():
			return _pending.is_empty()
		write_batch(operation)
		if confirm_batch(operation).status != Commit.COMMITTED:
			return false
	return true


func service() -> void:
	if not _poll():
		return
	if _fault_since >= 0:
		flush()
		return
	_service_in_flight()
	var operation := dispatch()
	if not operation.is_empty():
		write_batch(operation)
		confirm_batch(operation)


func _service_in_flight() -> void:
	# A later batch can own the store's unresolved commit fence and must
	# get its own receipt lookup even if an earlier draft remains pending.
	for operation: String in _in_flight.keys():
		write_batch(operation)
		confirm_batch(operation)


func _draft(entries: Array[Earning], total: Quantity) -> Batch:
	var batch := Batch.new()
	var mutation := ProfileMutation.new()
	var ids: Array[String] = []
	for earned: Earning in entries:
		ids.append(earned.source_claim)
		mutation.claims.append_array([earned.source_claim, earned.value_claim])
		batch.occurrences.append(earned.occurrence)
	ids.sort()
	var occurrence := "ordinary/" + JSON.stringify(ids).sha256_text()
	mutation.rules = _facts_scope[1]
	mutation.catalog = _facts_scope[2]
	if is_local_recipient():
		mutation.id = occurrence
		mutation.deltas[_account] = total
	else:
		var bytes := _sign_currency(occurrence, total)
		var grant := ProfileGrant.open_authorization(bytes, _binding)
		if grant == null:
			return null
		mutation.grants.append(_outbox_entry(grant, bytes))
		mutation.id = grant.issue_id()
	batch.mutation = mutation
	var recorded := mutation.record()
	if recorded.is_empty():
		return null
	batch.digest = recorded.sha256_text()
	return batch


func _sign_currency(occurrence: String, amount: Quantity) -> PackedByteArray:
	return ProfileGrant.sign_authorization(_binding, _signer, occurrence, ProfileGrant.Kind.CURRENCY, _account, amount)


func _outbox_entry(grant: ProfileGrant, bytes: PackedByteArray) -> ProfileMutation.Grant:
	var saved := ProfileMutation.Grant.new()
	saved.key = grant.key
	saved.recipient = _binding.recipient
	saved.envelope = bytes
	return saved


func _same_earning(earned: Earning, prior: ProfileStore.Receipt) -> bool:
	var facts := _store.lookup_claim(earned.value_claim)
	if facts.status == Commit.COMMITTED and facts.id == prior.id:
		return true
	if facts.status in [Commit.COMMITTED, Commit.MISSING] and _fault_since < 0:
		_fault_since = _now
	return false


func _read_exact(batch: Batch) -> ProfileStore.Receipt:
	var durable := _store.lookup(batch.mutation.id)
	if durable.status == Commit.COMMITTED and durable.digest != batch.digest:
		durable.status = Commit.CONFLICT
		if _fault_since < 0:
			_fault_since = _now
	return durable


func _poll() -> bool:
	if _store == null or _store.identity() != _issuer_profile:
		return false
	var sampled: Variant = _clock.call() if _clock.is_valid() else Time.get_ticks_usec()
	if not sampled is int or sampled < 0 or sampled < _now:
		return false
	_now = sampled
	if _fault_since < 0 and _oldest >= 0 and _now - _oldest >= MAX_AGE_USEC:
		_fault_since = _oldest + MAX_AGE_USEC
	return true


func _refresh_oldest() -> void:
	_oldest = -1
	for earned: Earning in _pending.values():
		_oldest = earned.eligible_at if _oldest < 0 else mini(_oldest, earned.eligible_at)


func _release_if_settled() -> void:
	if _pending.is_empty() and _fault_since >= 0:
		_elapsed_fault += _now - _fault_since
		_fault_since = -1


static func _verdict(status: ProfileStore.CommitResult, operation: String) -> ProfileStore.Receipt:
	var result := ProfileStore.Receipt.new()
	result.status = status
	result.id = operation
	return result
