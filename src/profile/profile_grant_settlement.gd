class_name ProfileGrantSettlement
extends RefCounted
## Durable operations for important permanent grants. Remote applications
## use the original run's paired keys. Local awards post with issuance.

class Entitlement:
	var binding: ProfileGrant.Binding
	var occurrence: String
	var kind: ProfileGrant.Kind
	var award: String
	var amount: Quantity

class Application:
	var receipt: ProfileStore.Receipt
	var acknowledgement: PackedByteArray


## Called at original pairing from the local identity and authenticated peer
## identities. Receiving an envelope never enrolls or replaces a binding.
static func retain_original_binding(store: ProfileStore, binding: ProfileGrant.Binding,
		local_key: CryptoKey) -> ProfileStore.Receipt:
	if store == null or binding == null or not binding.is_valid() or local_key == null or local_key.is_public_only():
		return _invalid()
	var expected := binding.recipient_key if store.identity() == binding.recipient else binding.issuer
	if ProfileGrant.fingerprint(local_key) != ProfileGrant.fingerprint(expected):
		return _invalid()
	return store.commit_confirmed(ProfileMutation.retain_binding(binding))


## One transaction records the shared occurrence, each personal envelope
## and the replayable authoritative frontier. The caller owns eligibility.
static func issue(store: ProfileStore, issuer: CryptoKey, entitlements: Array[Entitlement],
		frontier: ProfileMutation.Frontier, authority: RunAuthority = null) -> ProfileStore.Receipt:
	if (store == null or frontier == null or entitlements.is_empty()
			or entitlements.size() > ProfileMutation.MAX_ITEMS
			or (authority != null and not authority.belongs_to(StringName(frontier.run), frontier.epoch))):
		return _invalid()
	var mutation := ProfileMutation.new()
	mutation.frontier = frontier
	var local: ProfileGrant
	for entitlement: Entitlement in entitlements:
		if entitlement == null or entitlement.binding == null or entitlement.binding.run != frontier.run:
			return _invalid()
		var bound := entitlement.binding
		var bytes := ProfileGrant.sign_authorization(bound, issuer, entitlement.occurrence,
			entitlement.kind, entitlement.award, entitlement.amount)
		var grant := ProfileGrant.open_authorization(bytes, bound)
		if grant == null:
			return _invalid()
		if mutation.id.is_empty():
			mutation.id = grant.issue_id()
			mutation.rules = bound.rules
			mutation.catalog = bound.catalog
			mutation.claims.append(mutation.id)
		elif mutation.id != grant.issue_id() or mutation.rules != bound.rules or mutation.catalog != bound.catalog:
			return _invalid()
		if bound.recipient == store.identity():
			if local != null or ProfileGrant.fingerprint(bound.recipient_key) != ProfileGrant.fingerprint(issuer):
				return _invalid()
			local = grant
			continue
		var saved := ProfileMutation.Grant.new()
		saved.key = grant.key
		saved.recipient = bound.recipient
		saved.envelope = bytes
		mutation.grants.append(saved)
	if authority != null:
		for entitlement: Entitlement in entitlements:
			if not authority.flush_ordinary_currency(entitlement.binding.recipient):
				var pending := ProfileStore.Receipt.new()
				pending.id = mutation.id
				pending.status = ProfileStore.CommitResult.UNAVAILABLE
				return pending
	return _issue_with_local(store, mutation, local) if local != null else store.commit_confirmed(mutation)


## A closed group can contain discoveries and recipes for different recipients.
## The exact run boundary owns one issuer receipt for the entire group.
static func issue_discovery_group(store: ProfileStore, issuer: CryptoKey, entitlements: Array[Entitlement],
		frontier: ProfileMutation.Frontier, victory: ProfileMutation = null,
		verify_existing := false) -> ProfileStore.Receipt:
	if (store == null or issuer == null or frontier == null or frontier.tick < 1 or frontier.epoch < 1
			or not ProfileGrant.valid_field(frontier.run) or frontier.image.is_empty()
			or frontier.image.size() > ProfileMutation.MAX_BYTES or entitlements.is_empty()
			or entitlements.size() > ProfileMutation.MAX_ITEMS or (verify_existing and victory != null)):
		return _invalid()
	var signer_fingerprint := ProfileGrant.fingerprint(issuer)
	if signer_fingerprint.is_empty() or issuer.is_public_only():
		return _invalid()
	var mutation: ProfileMutation
	if victory == null:
		mutation = ProfileMutation.new()
		mutation.id = "discovery-group/" + JSON.stringify([signer_fingerprint, frontier.run,
			str(frontier.epoch), str(frontier.tick)]).sha256_text()
		mutation.frontier = frontier
	else:
		mutation = RunVictoryPayout.with_discovery(victory, frontier)
		if mutation == null:
			return _invalid()
	var previous := store.lookup(mutation.id)
	if verify_existing and previous.status != ProfileStore.CommitResult.COMMITTED:
		return previous
	if previous.status not in [ProfileStore.CommitResult.MISSING, ProfileStore.CommitResult.COMMITTED]:
		return previous
	var local_accounts: Dictionary[String, Quantity] = {}
	for entitlement: Entitlement in entitlements:
		if not _add_discovery(store, issuer, entitlement, mutation, local_accounts, previous):
			return _invalid()
	if verify_existing:
		if previous.digest != mutation.record().sha256_text():
			previous.status = ProfileStore.CommitResult.CONFLICT
		return previous
	return store.commit_confirmed(mutation)


static func _add_discovery(store: ProfileStore, issuer: CryptoKey, entitlement: Entitlement,
		mutation: ProfileMutation, local_accounts: Dictionary[String, Quantity], previous: ProfileStore.Receipt) -> bool:
	if (entitlement == null or entitlement.binding == null
			or entitlement.kind not in [ProfileGrant.Kind.DISCOVERY, ProfileGrant.Kind.RECIPE]):
		return false
	var bound := entitlement.binding
	if bound.run != mutation.frontier.run:
		return false
	var retained := store.grant_binding(bound.run, bound.recipient)
	if retained == null or not bound.is_valid() or retained.fields() != bound.fields():
		return false
	if mutation.rules.is_empty():
		mutation.rules = bound.rules
		mutation.catalog = bound.catalog
	elif mutation.rules != bound.rules or mutation.catalog != bound.catalog:
		return false
	var bytes := ProfileGrant.sign_authorization(retained, issuer, entitlement.occurrence,
		entitlement.kind, entitlement.award, entitlement.amount)
	var grant := ProfileGrant.open_authorization(bytes, retained)
	if grant == null:
		return false
	mutation.claims.append("discovery-issue/" + grant.key)
	if bound.recipient != store.identity():
		var queued := ProfileMutation.Grant.new()
		queued.key = grant.key
		queued.recipient = bound.recipient
		queued.envelope = bytes
		mutation.grants.append(queued)
		return true
	if ProfileGrant.fingerprint(bound.recipient_key) != ProfileGrant.fingerprint(issuer):
		return false
	if grant.kind == ProfileGrant.Kind.RECIPE:
		mutation.claims.append_array(grant.application(true).claims)
		return _record_local_recipe(store, mutation, grant.verified_recipe_claim())
	var account := "discovery/" + grant.award
	if not local_accounts.has(account):
		var current := store.balance(account)
		if current == null or (current.sign_value != 0 and current.compare(Quantity.from_count(1)) != 0):
			return false
		local_accounts[account] = current
		if (previous.balances.has(account) if previous.status == ProfileStore.CommitResult.COMMITTED
				else current.sign_value == 0):
			mutation.claims.append(account)
			mutation.deltas[account] = grant.amount
	mutation.claims.append_array(grant.application(true).claims)
	return true


static func _issue_with_local(store: ProfileStore, mutation: ProfileMutation, local: ProfileGrant) -> ProfileStore.Receipt:
	var application := local.application()
	mutation.deltas = application.deltas
	mutation.claims.append_array(application.claims)
	if local.kind == ProfileGrant.Kind.RECIPE:
		mutation.claims.erase(local.verified_recipe_claim())
		if not _record_local_recipe(store, mutation, local.verified_recipe_claim()):
			return _unavailable(mutation.id)
		return store.commit_confirmed(mutation)
	if local.kind == ProfileGrant.Kind.CURRENCY:
		return store.commit_confirmed(mutation)
	var previous := store.lookup(mutation.id)
	if previous.status == ProfileStore.CommitResult.COMMITTED:
		if previous.digest == mutation.record().sha256_text():
			previous.status = ProfileStore.CommitResult.DUPLICATE
			return previous
		# The original transaction may have recorded an already known discovery.
	elif previous.status == ProfileStore.CommitResult.MISSING:
		var known := store.balance("discovery/" + local.award)
		if known == null:
			previous.status = ProfileStore.CommitResult.UNAVAILABLE
			return previous
		if known.sign_value == 0:
			return store.commit_confirmed(mutation)
		if known.compare(Quantity.from_count(1)) != 0:
			previous.status = ProfileStore.CommitResult.CORRUPT
			return previous
	else:
		return previous
	mutation.claims.erase("discovery/" + local.award)
	mutation.deltas.clear()
	return store.commit_confirmed(mutation)


static func _record_local_recipe(store: ProfileStore, mutation: ProfileMutation, claim: String) -> bool:
	var known := store.lookup_claim(claim)
	if known.status not in [ProfileStore.CommitResult.MISSING, ProfileStore.CommitResult.COMMITTED]:
		return false
	if (known.status == ProfileStore.CommitResult.MISSING or known.id == mutation.id) and claim not in mutation.claims:
		mutation.claims.append(claim)
	return true


static func _unavailable(operation: String) -> ProfileStore.Receipt:
	var result := ProfileStore.Receipt.new()
	result.id = operation
	result.status = ProfileStore.CommitResult.UNAVAILABLE
	return result


static func apply(store: ProfileStore, binding: ProfileGrant.Binding, recipient: CryptoKey,
		bytes: PackedByteArray) -> Application:
	var applied := Application.new()
	applied.receipt = _invalid()
	if (store == null or binding == null or store.identity() != binding.recipient or recipient == null
			or recipient.is_public_only() or ProfileGrant.fingerprint(recipient) != ProfileGrant.fingerprint(binding.recipient_key)):
		return applied
	var grant := ProfileGrant.open_authorization(bytes, binding)
	if grant == null:
		return applied
	var request := grant.application()
	var previous := store.lookup(request.id)
	match previous.status:
		ProfileStore.CommitResult.COMMITTED:
			previous.status = (
				ProfileStore.CommitResult.DUPLICATE if grant.matches_application(previous.digest)
				else ProfileStore.CommitResult.CONFLICT)
			applied.receipt = previous
		ProfileStore.CommitResult.MISSING:
			if grant.kind == ProfileGrant.Kind.DISCOVERY:
				var discovered := store.balance("discovery/" + grant.award)
				if discovered == null:
					applied.receipt.status = ProfileStore.CommitResult.UNAVAILABLE
					return applied
				if discovered.sign_value > 0:
					if discovered.compare(Quantity.from_count(1)) != 0:
						applied.receipt.status = ProfileStore.CommitResult.CORRUPT
						return applied
					request = grant.application(true)
			elif grant.kind == ProfileGrant.Kind.RECIPE:
				var known := store.lookup_claim(grant.verified_recipe_claim())
				match known.status:
					ProfileStore.CommitResult.COMMITTED:
						request = grant.application(true)
					ProfileStore.CommitResult.MISSING:
						pass
					_:
						applied.receipt = known
						return applied
			applied.receipt = store.commit_confirmed(request)
		_:
			applied.receipt = previous
	applied.acknowledgement = grant.sign_acknowledgement(applied.receipt, recipient)
	return applied


static func acknowledge(store: ProfileStore, binding: ProfileGrant.Binding,
		bytes: PackedByteArray) -> ProfileStore.Receipt:
	var facts := ProfileGrant.open_acknowledgement(bytes, binding)
	if store == null or facts.is_empty():
		return _invalid()
	var mutation := ProfileMutation.new()
	mutation.id = "ack/" + facts[0]
	mutation.rules = binding.rules
	mutation.catalog = binding.catalog
	mutation.claims.append("application-proof/" + facts[2])
	mutation.claims.append("ack-binding/" + JSON.stringify([binding.fields(), facts]).sha256_text())
	mutation.acknowledgements[facts[0]] = facts[1]
	var previous := store.lookup(mutation.id)
	if previous.status == ProfileStore.CommitResult.COMMITTED:
		previous.status = (
			ProfileStore.CommitResult.DUPLICATE if previous.digest == mutation.record().sha256_text()
			else ProfileStore.CommitResult.CONFLICT)
		return previous
	if previous.status != ProfileStore.CommitResult.MISSING:
		return previous
	var prior := store.grant(facts[0])
	if prior.is_empty() or prior.recipient != binding.recipient or prior.digest != facts[1] or prior.body == null:
		return _invalid()
	var grant := ProfileGrant.open_authorization(prior.body, binding)
	if grant == null or not grant.matches_application(facts[2]):
		return _invalid()
	return store.commit_confirmed(mutation)


static func _invalid() -> ProfileStore.Receipt:
	var receipt := ProfileStore.Receipt.new()
	receipt.status = ProfileStore.CommitResult.INVALID
	return receipt
