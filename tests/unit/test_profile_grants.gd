extends GutTest

const Commit := ProfileStore.CommitResult
const Currency := "currency/permanent"

class UnconfirmedStore extends ProfileStore:
	var persist := false

	func _commit_io() -> bool:
		if persist:
			super._commit_io()
		return false

class GrantSession extends NativeSessionHost:
	func open_attempt(connection: int, deadline: int) -> bool:
		return _driver.attach(connection, deadline - 50, deadline)

	func admission(connection: int, sequence: int, payload: PackedByteArray, tick: int) -> NativePeerAdmission.Action:
		var kind := NativeSessionFrame.Kind.ADMISSION
		var frame := NativeSessionFrame.read(NativeSessionFrame.pack(kind, 3, sequence, payload),
			NativeSessionFrame.channel(kind))
		return _driver.receive(connection, frame, tick)

class GuestGrantSession extends NativeSessionGuest:
	func _init(certificate: PackedByteArray) -> void:
		_host_certificate = certificate.duplicate()
		_generation = 3
		_admission = NativeGuestAdmission.new()
		_admission._state = NativeGuestAdmission.State.ACCEPTED

	func confirm_ready() -> void:
		_admission._state = NativeGuestAdmission.State.READY

	func begin_departure() -> void:
		_leaving = true

var _issuer: CryptoKey
var _guest: CryptoKey
var _outsider: CryptoKey


func before_all() -> void:
	var crypto := Crypto.new()
	_issuer = crypto.generate_rsa(2048)
	_guest = crypto.generate_rsa(2048)
	_outsider = crypto.generate_rsa(2048)


func test_signed_envelope_binds_original_run_recipient_and_rules() -> void:
	var paired := _binding()
	var amount := Quantity.from_canonical(false, 0, "1" + "0".repeat(400))
	var signed := ProfileGrant.sign_authorization(paired, _issuer, "regional-boss-61", ProfileGrant.Kind.CURRENCY,
		Currency, amount)
	var grant := ProfileGrant.open_authorization(signed, paired)
	assert_not_null(grant)
	assert_eq(grant.amount.compare(amount), 0)
	assert_eq(grant.digest, ProfileMutation.sha256(signed))
	assert_true(ProfileGrant.sign_authorization(paired, _outsider, "regional-boss-61", ProfileGrant.Kind.CURRENCY,
		Currency, amount).is_empty())
	var other := _binding()
	other.run = "another-run"
	assert_null(ProfileGrant.open_authorization(signed, other))
	other = _binding()
	other.rules = "another-rule"
	assert_null(ProfileGrant.open_authorization(signed, other))
	other = _binding()
	other.recipient = "eve"
	assert_null(ProfileGrant.open_authorization(signed, other))
	other = _binding()
	other.issuer = _public(_outsider)
	assert_null(ProfileGrant.open_authorization(signed, other))
	other = _binding()
	other.recipient_key = _public(_outsider)
	assert_null(ProfileGrant.open_authorization(signed, other))
	var changed := signed.duplicate()
	changed[30] ^= 1
	assert_null(ProfileGrant.open_authorization(changed, paired))
	assert_null(ProfileGrant.open_authorization(signed.slice(0, signed.size() - 1), paired))
	assert_true(grant.sign_acknowledgement(null, _guest).is_empty())


func test_important_issue_applies_once_after_reopen_and_ack_compacts_exact_receipt() -> void:
	if not OS.has_feature("windows"):
		return
	var host_root := DirAccess.create_temp("agip-grant-host")
	var guest_root := DirAccess.create_temp("agip-grant-guest")
	var host := ProfileStore.new()
	var guest := ProfileStore.new()
	var paired := _binding()
	assert_eq(host.open("alice", host_root.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("bob", guest_root.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var entitlement := _entitlement(paired, "quest-92", 17)
	var frontier := _frontier(paired.run, 10)
	var issue := ProfileGrantSettlement.issue(host, _issuer, [entitlement], frontier)
	assert_eq(issue.status, Commit.COMMITTED)
	assert_eq(host.frontier(paired.run)["image"], frontier.image)
	assert_eq(host.balance(Currency).native_at_scale(0), 0)
	assert_eq(ProfileGrantSettlement.issue(host, _issuer, [entitlement], frontier).status, Commit.DUPLICATE)
	assert_eq(host.pending_grants().size(), 1)
	var packet: PackedByteArray = host.pending_grants()[0].body
	var item := ProfileGrant.open_authorization(packet, paired)
	var applied := ProfileGrantSettlement.apply(guest, paired, _guest, packet)
	assert_eq(applied.receipt.status, Commit.COMMITTED)
	assert_true(not applied.acknowledgement.is_empty())
	assert_eq(guest.balance(Currency).native_at_scale(0), 17)
	assert_eq(host.pending_grants().size(), 1)
	assert_true(host.close())
	assert_true(guest.close())
	assert_eq(guest.open("bob", guest_root.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(host.open("alice", host_root.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var redelivered := ProfileGrantSettlement.apply(guest, paired, _guest, host.pending_grants()[0].body)
	assert_eq(redelivered.receipt.status, Commit.DUPLICATE)
	assert_eq(redelivered.receipt.generation, applied.receipt.generation)
	assert_eq(redelivered.acknowledgement, applied.acknowledgement)
	assert_eq(guest.balance(Currency).native_at_scale(0), 17)
	assert_eq(ProfileGrantSettlement.acknowledge(host, paired, redelivered.acknowledgement).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.acknowledge(host, paired, redelivered.acknowledgement).status, Commit.DUPLICATE)
	assert_true(host.pending_grants().is_empty())
	assert_null(host.grant(item.key)["body"])
	assert_eq(host.grant(item.key)["digest"], item.digest)
	assert_true(host.close())
	assert_true(guest.close())


func test_shared_victory_context_retains_each_final_build_with_the_original_award() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-shared-victory-context")
	var root := scratch.get_current_dir()
	var host := UnconfirmedStore.new()
	var guest := ProfileStore.new()
	assert_eq(host.open("alice", root), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("bob", root), ProfileStore.OpenResult.OPENED)
	var catalog := SoloStarterRun.DISPLAY_NAMES.compile()
	var recipient := _binding()
	recipient.catalog = String(catalog.revision)
	var local := _binding()
	local.catalog = recipient.catalog
	local.recipient = host.identity()
	local.recipient_key = local.issuer
	host.persist = true
	assert_eq(ProfileGrantSettlement.retain_original_binding(host, local, _issuer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(host, recipient, _issuer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(guest, recipient, _guest).status, Commit.COMMITTED)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = StringName(recipient.run)
	setup.authority_id = &"host"
	setup.epoch = 1
	setup.rules_revision = StringName(recipient.rules)
	setup.catalog_revision = catalog.revision
	setup.challenge_id = &"normal"
	setup.initial_realms = {&"host": &"overworld", &"guest": &"overworld"}
	var candidates: Array[StringName] = []
	candidates.resize(RunPreparation.CANDIDATE_SLOTS)
	candidates.fill(&"")
	var host_build := RunPreparation.select(catalog, &"H01", &"W01", [&"R01", &""], candidates, {})
	var guest_build := RunPreparation.select(catalog, &"H03", &"W02", [&"R01", &""], candidates, {})
	var progression := PartyProgression.begin(setup, {&"host": host_build, &"guest": guest_build})
	assert_not_null(progression)
	if progression == null:
		return
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {
		&"host": OrdinaryCurrency.begin(host, local, _issuer, ProfileShop.COMMON),
		&"guest": OrdinaryCurrency.begin(host, recipient, _issuer, ProfileShop.COMMON),
	}
	progression.enter_gateway(100)
	var payout := RunVictoryPayout.prepare(host, setup.identity(), &"host", accounts,
		Quantity.from_count(70), Quantity.from_count(5), ProfileShop.COMMON, Quantity.from_count(100), progression)
	var queue := progression.reward_queue(&"guest")
	var offer := queue.read_offer(queue.earn(108))
	assert_not_null(offer)
	assert_eq(offer.kind, RunRewardQueue.Kind.POWER)
	var power: StringName = offer.options.keys()[0]
	assert_eq(queue.select(offer.ordinal, power), RunRewardQueue.Selection.APPLIED)
	var draft := payout.draft(&"creator", 1, 2, 700)
	assert_not_null(draft)
	if draft == null:
		return
	host.persist = false
	assert_false(payout.confirm(draft))
	assert_true(host.pending_grants().is_empty())
	assert_true(RunVictoryPayout.shared_victory_context(host, recipient.run).is_empty())
	assert_false(RunVictoryPayout.foundational_challenges_available(host))
	host.persist = true
	assert_true(payout.confirm(draft))
	assert_true(payout.confirm(draft))
	assert_eq(host.pending_grants().size(), 3)
	var record: PackedByteArray
	for row: Dictionary in host.pending_grants():
		var grant := ProfileGrant.open_authorization(row.body, recipient)
		if grant.kind == ProfileGrant.Kind.VICTORY_CONTEXT:
			record = row.body
		else:
			assert_eq(ProfileGrantSettlement.apply(guest, recipient, _guest, row.body).receipt.status, Commit.COMMITTED)
	assert_false(record.is_empty())
	assert_eq(ProfileGrantSettlement.apply(guest, recipient, _outsider, record).receipt.status, Commit.INVALID)
	var application := ProfileGrantSettlement.apply(guest, recipient, _guest, record)
	assert_eq(application.receipt.status, Commit.COMMITTED)
	assert_true(host.close())
	assert_true(guest.close())
	assert_eq(host.open("alice", root), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("bob", root), ProfileStore.OpenResult.OPENED)
	var host_context := RunVictoryPayout.shared_victory_context(host, recipient.run)
	var guest_context := RunVictoryPayout.shared_victory_context(guest, recipient.run)
	assert_eq(host_context.get("weapon"), &"W01")
	assert_eq(host_context.get("powers"), [])
	assert_eq(guest_context.get("weapon"), &"W02")
	assert_eq(guest_context.get("powers"), [[power, 1, power]])
	assert_eq(guest_context.get("world_ticks"), 100)
	assert_eq(guest_context.get("arena_ticks"), 600)
	assert_true(RunVictoryPayout.solo_victory_context(host, recipient.run).is_empty())
	assert_true(RunVictoryPayout.shared_victory_context(guest, "another-run").is_empty())
	assert_eq(RunVictoryPayout.victory_page(host), {"records": [host_context], "older": 0})
	assert_eq(RunVictoryPayout.victory_page(guest), {"records": [guest_context], "older": 0})
	assert_true(RunVictoryPayout.foundational_challenges_available(host))
	assert_true(RunVictoryPayout.foundational_challenges_available(guest))
	var solo := host_context.duplicate(true)
	solo["role"] = RunSetup.Role.SOLO
	solo["party_size"] = 1
	var solo_run := "guest-earns-solo-victory"
	var recent := ProfileMutation.new()
	recent.id = RunVictoryPayout.receipt_id(solo_run)
	recent.rules = recipient.rules
	recent.catalog = recipient.catalog
	recent.claims.append(recent.id)
	recent.frontier = ProfileMutation.Frontier.new()
	recent.frontier.run = solo_run
	recent.frontier.epoch = 2
	recent.frontier.tick = 700
	recent.frontier.image = var_to_bytes([RunVictoryPayout.RECEIPT_PREFIX, RunVictoryPayout.SOLO_CONTEXT_FRONTIER,
		solo_run, recent.rules, recent.catalog, 2, 700, &"creator", 1, solo])
	assert_eq(guest.commit_confirmed(recent).status, Commit.COMMITTED)
	var before_browsing := guest.checkpoint()
	assert_eq(RunVictoryPayout.victory_page(guest), {"records": [solo, guest_context], "older": 0})
	assert_eq(guest.checkpoint(), before_browsing)
	var retry := ProfileGrantSettlement.apply(guest, recipient, _guest, record)
	assert_eq(retry.receipt.status, Commit.DUPLICATE)
	assert_eq(retry.acknowledgement, application.acknowledgement)
	var original := ProfileGrant.open_authorization(record, recipient)
	var changed: Array = bytes_to_var(original.application().frontier.image)
	changed[3]["hero"] = &"H01"
	var conflicting := ProfileGrant.sign_victory_context(recipient, _issuer, original.occurrence, var_to_bytes(changed))
	assert_false(conflicting.is_empty())
	assert_eq(ProfileGrantSettlement.apply(guest, recipient, _guest, conflicting).receipt.status, Commit.CONFLICT)
	assert_eq(RunVictoryPayout.shared_victory_context(guest, recipient.run), guest_context)
	assert_eq(ProfileGrantSettlement.acknowledge(host, recipient, retry.acknowledgement).status, Commit.COMMITTED)
	assert_eq(guest.balance(ProfileShop.COMMON).native_at_scale(0), 170)
	assert_eq(guest.balance(ProfileShop.RARE).native_at_scale(0), 5)
	assert_true(host.close())
	assert_true(guest.close())


func test_terminal_and_shared_discovery_commit_as_one_original_frontier() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-terminal-discovery")
	var host := UnconfirmedStore.new()
	assert_eq(host.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var recipient := _binding()
	var local := _binding()
	local.recipient = "alice"
	local.recipient_key = local.issuer
	host.persist = true
	assert_eq(ProfileGrantSettlement.retain_original_binding(host, recipient, _issuer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(host, local, _issuer).status, Commit.COMMITTED)
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = StringName(local.run)
	setup.rules_revision = StringName(local.rules)
	setup.catalog_revision = StringName(local.catalog)
	setup.initial_realms = {&"host": &"overworld", &"guest": &"overworld"}
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {
		&"host": OrdinaryCurrency.begin(host, local, _issuer, ProfileShop.COMMON),
		&"guest": OrdinaryCurrency.begin(host, recipient, _issuer, ProfileShop.COMMON),
	}
	var payout := RunVictoryPayout.prepare(host, setup.identity(), &"host", accounts,
		Quantity.from_count(70), Quantity.from_count(5), ProfileShop.COMMON, Quantity.from_count(100))
	var victory := payout.draft(&"creator", 1, 2, 17)
	var frontier := _frontier(local.run, 17)
	var awards: Array[ProfileGrantSettlement.Entitlement] = []
	for binding: ProfileGrant.Binding in [local, recipient]:
		var personal := _entitlement(binding, "aligned-activation", 1)
		personal.kind = ProfileGrant.Kind.DISCOVERY
		personal.award = "W04"
		awards.append(personal)
	var local_recipe := _entitlement(local, "closed-recipe/17/5", 1)
	local_recipe.kind = ProfileGrant.Kind.RECIPE
	local_recipe.award = "E07A"
	awards.append(local_recipe)
	var guest_recipe := _entitlement(recipient, "closed-recipe/17/9", 1)
	guest_recipe.kind = ProfileGrant.Kind.RECIPE
	guest_recipe.award = "F06"
	awards.append(guest_recipe)
	var local_claim := ProfileProgression.verified_recipe_claim(&"E07A")
	var guest_claim := ProfileProgression.verified_recipe_claim(&"F06")
	assert_eq(ProfileGrantSettlement.issue_discovery_group(host, _issuer, awards, frontier, victory).status, Commit.INVALID)
	frontier.epoch = 2
	host.persist = false
	assert_eq(ProfileGrantSettlement.issue_discovery_group(host, _issuer, awards, frontier, victory).status, Commit.MISSING)
	assert_true(host.verified_frontier(local.run).is_empty())
	assert_true(host.pending_grants().is_empty())
	assert_eq(host.balance(ProfileShop.COMMON).native_at_scale(0), 0)
	assert_eq(host.lookup_claim("discovery/W04").status, Commit.MISSING)
	assert_eq(host.lookup_claim(local_claim).status, Commit.MISSING)
	assert_eq(host.lookup_claim(guest_claim).status, Commit.MISSING)
	host.persist = true
	var saved := ProfileGrantSettlement.issue_discovery_group(host, _issuer, awards, frontier, victory)
	assert_eq(saved.status, Commit.COMMITTED)
	assert_eq(saved.id, RunVictoryPayout.receipt_id(local.run))
	assert_eq(ProfileGrantSettlement.issue_discovery_group(host, _issuer, awards, frontier, victory).status, Commit.DUPLICATE)
	assert_true(host.close())
	assert_eq(host.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var verified := host.verified_frontier(local.run)
	assert_eq(verified.get("operation"), saved.id)
	assert_eq(RunVictoryPayout.discovery_image(verified.image), frontier.image)
	assert_eq(bytes_to_var(verified.image)[2], victory.frontier.image)
	assert_eq(host.balance(ProfileShop.COMMON).native_at_scale(0), 170)
	assert_eq(host.balance(ProfileShop.RARE).native_at_scale(0), 5)
	assert_eq(host.lookup_claim("discovery/W04").generation, saved.generation)
	assert_eq(host.lookup_claim(local_claim).generation, saved.generation)
	assert_eq(host.lookup_claim(guest_claim).status, Commit.MISSING)
	assert_true(RunVictoryPayout.foundational_challenges_available(host))
	assert_true(RunVictoryPayout.victory_page(host)["records"].is_empty())
	var recipe_envelope: PackedByteArray
	var currency_envelopes: Dictionary[String, PackedByteArray] = {}
	var signed: Dictionary[String, int] = {}
	for row: Dictionary in host.pending_grants():
		var grant := ProfileGrant.open_authorization(row.body, recipient)
		assert_not_null(grant)
		signed[grant.award] = grant.amount.native_at_scale(0)
		if grant.kind == ProfileGrant.Kind.RECIPE:
			recipe_envelope = row.body
		elif grant.kind == ProfileGrant.Kind.CURRENCY:
			currency_envelopes[grant.award] = row.body
	assert_eq(signed, {ProfileShop.COMMON: 170, ProfileShop.RARE: 5, "W04": 1, "F06": 1})
	assert_true(host.close())
	var guest := ProfileStore.new()
	assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(guest, recipient, _guest).status, Commit.COMMITTED)
	var applied := ProfileGrantSettlement.apply(guest, recipient, _guest, recipe_envelope)
	assert_eq(applied.receipt.status, Commit.COMMITTED)
	assert_eq(guest.lookup_claim(guest_claim).generation, applied.receipt.generation)
	assert_eq(guest.lookup_claim(local_claim).status, Commit.MISSING)
	assert_eq(guest.balance(ProfileShop.COMMON).sign_value, 0)
	assert_eq(ProfileGrantSettlement.apply(guest, recipient, _guest, recipe_envelope).receipt.status, Commit.DUPLICATE)
	var regular := ProfileGrant.sign_authorization(recipient, _issuer, "ordinary-discovery-payout",
		ProfileGrant.Kind.CURRENCY, ProfileShop.RARE, Quantity.from_count(5))
	assert_eq(ProfileGrantSettlement.apply(guest, recipient, _guest, regular).receipt.status, Commit.COMMITTED)
	assert_false(RunVictoryPayout.foundational_challenges_available(guest))
	var common := ProfileGrantSettlement.apply(guest, recipient, _guest, currency_envelopes[ProfileShop.COMMON])
	assert_eq(common.receipt.status, Commit.COMMITTED)
	assert_false(RunVictoryPayout.foundational_challenges_available(guest))
	var rare := ProfileGrantSettlement.apply(guest, recipient, _guest, currency_envelopes[ProfileShop.RARE])
	assert_eq(rare.receipt.status, Commit.COMMITTED)
	assert_eq(host.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(ProfileGrantSettlement.acknowledge(host, recipient, common.acknowledgement).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.acknowledge(host, recipient, rare.acknowledgement).status, Commit.COMMITTED)
	assert_true(host.close())
	assert_true(guest.close())
	assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var before_browsing := guest.checkpoint()
	assert_true(RunVictoryPayout.victory_page(guest)["records"].is_empty())
	assert_true(RunVictoryPayout.foundational_challenges_available(guest))
	assert_eq(guest.checkpoint(), before_browsing)
	assert_true(guest.close())


func test_receipts_keep_out_of_order_gaps_and_reject_changed_grant_or_ack() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-grant-gap")
	var host := ProfileStore.new()
	var guest := ProfileStore.new()
	assert_eq(host.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var binding := _binding()
	for index: int in range(1, 4):
		var item := _entitlement(binding, "bounty-%d" % index, index)
		assert_eq(ProfileGrantSettlement.issue(host, _issuer, [item], _frontier(binding.run, index)).status, Commit.COMMITTED)
	var queued := host.pending_grants()
	var middle: PackedByteArray = queued[1].body
	var original := ProfileGrant.open_authorization(middle, binding)
	var unpaid := ProfileGrantSettlement.apply(guest, binding, _outsider, middle)
	assert_eq(unpaid.receipt.status, Commit.INVALID)
	assert_true(unpaid.acknowledgement.is_empty())
	var applied := ProfileGrantSettlement.apply(guest, binding, _guest, middle)
	assert_eq(applied.receipt.status, Commit.COMMITTED)
	var altered := ProfileGrant.sign_authorization(binding, _issuer, original.occurrence, original.kind, original.award,
		original.amount.add(Quantity.from_count(9)))
	assert_eq(ProfileGrant.open_authorization(altered, binding).key, original.key)
	var duplicate_with_new_value := ProfileGrantSettlement.apply(guest, binding, _guest, altered)
	assert_eq(duplicate_with_new_value.receipt.status, Commit.CONFLICT)
	assert_true(duplicate_with_new_value.acknowledgement.is_empty())
	var forged_fields: Array = binding.fields()
	forged_fields.append_array([original.key, original.digest, "a".repeat(64)])
	var wrong_proof := ProfileGrant._sign(ProfileGrant.ACK_DOMAIN, forged_fields, _guest)
	assert_eq(ProfileGrantSettlement.acknowledge(host, binding, wrong_proof).status, Commit.INVALID)
	assert_eq(ProfileGrantSettlement.acknowledge(host, binding, applied.acknowledgement).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.acknowledge(host, binding, wrong_proof).status, Commit.CONFLICT)
	var different_run := _binding()
	different_run.run = "another-run"
	var rebound: Array = different_run.fields()
	rebound.append_array([original.key, original.digest, applied.receipt.digest])
	var wrong_run := ProfileGrant._sign(ProfileGrant.ACK_DOMAIN, rebound, _guest)
	assert_eq(ProfileGrantSettlement.acknowledge(host, different_run, wrong_run).status, Commit.CONFLICT)
	assert_eq(host.pending_grants().size(), 2)
	for row: Dictionary in host.pending_grants():
		var remaining := ProfileGrantSettlement.apply(guest, binding, _guest, row.body)
		assert_eq(remaining.receipt.status, Commit.COMMITTED)
		assert_eq(ProfileGrantSettlement.acknowledge(host, binding, remaining.acknowledgement).status, Commit.COMMITTED)
	assert_true(host.pending_grants().is_empty())
	assert_eq(guest.balance(Currency).native_at_scale(0), 6)
	assert_true(host.close())
	assert_true(guest.close())


func test_issuance_is_replay_stable_for_several_recipients_and_rolls_back_on_stale_frontier() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-grant-recipients")
	var issuer_store := ProfileStore.new()
	assert_eq(issuer_store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var first := _binding()
	var other := _binding()
	other.recipient = "ruth"
	other.recipient_key = _public(_outsider)
	var bob := _entitlement(first, "boss-82", 3)
	var ruth := _entitlement(other, "boss-82", 5)
	var frontier := _frontier(first.run, 9)
	assert_eq(ProfileGrantSettlement.issue(issuer_store, _issuer, [bob, ruth], frontier).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.issue(issuer_store, _issuer, [ruth, bob], frontier).status, Commit.DUPLICATE)
	ruth.amount = Quantity.from_count(6)
	assert_eq(ProfileGrantSettlement.issue(issuer_store, _issuer, [bob, ruth], frontier).status, Commit.CONFLICT)
	assert_eq(ProfileGrantSettlement.issue(issuer_store, _issuer, [_entitlement(first, "old-event", 11)],
		_frontier(first.run, 8)).status, Commit.STALE_FRONTIER)
	assert_eq(issuer_store.pending_grants().size(), 2)
	assert_eq(issuer_store.checkpoint()["generation"], 1)
	assert_eq(issuer_store.frontier(first.run)["tick"], 9)
	assert_true(issuer_store.close())


func test_unknown_application_only_acknowledges_a_durable_match() -> void:
	if not OS.has_feature("windows"):
		return
	for committed: bool in [false, true]:
		var scratch := DirAccess.create_temp("agip-grant-unconfirmed")
		var guest := UnconfirmedStore.new()
		assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
		var binding := _binding()
		var packet := ProfileGrant.sign_authorization(binding, _issuer, "victory", ProfileGrant.Kind.CURRENCY,
			Currency, Quantity.from_count(11))
		guest.persist = committed
		var applied := ProfileGrantSettlement.apply(guest, binding, _guest, packet)
		assert_eq(applied.receipt.status, Commit.COMMITTED if committed else Commit.MISSING)
		assert_eq(applied.acknowledgement.is_empty(), not committed)
		assert_eq(guest.balance(Currency).native_at_scale(0), 11 if committed else 0)
		guest.persist = true
		var retried := ProfileGrantSettlement.apply(guest, binding, _guest, packet)
		assert_eq(retried.receipt.status, Commit.DUPLICATE if committed else Commit.COMMITTED)
		assert_false(retried.acknowledgement.is_empty())
		assert_eq(guest.balance(Currency).native_at_scale(0), 11)
		assert_true(guest.close())


func test_discovery_is_unique_across_issuer_and_occurrence() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-grant-discovery")
	var guest := ProfileStore.new()
	assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var first := _binding()
	var late := _binding()
	late.issuer = _public(_outsider)
	late.run = "later-run"
	var one := Quantity.from_count(1)
	var earned := ProfileGrant.sign_authorization(first, _issuer, "forge-1", ProfileGrant.Kind.DISCOVERY, "rune-R04", one)
	var later_issuer := ProfileStore.new()
	assert_eq(later_issuer.open("ruth", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var discovered := _entitlement(late, "forge-2", 1)
	discovered.kind = ProfileGrant.Kind.DISCOVERY
	discovered.award = "rune-R04"
	assert_eq(ProfileGrantSettlement.issue(later_issuer, _outsider, [discovered], _frontier(late.run, 1)).status, Commit.COMMITTED)
	var repeated: PackedByteArray = later_issuer.pending_grants()[0].body
	assert_eq(ProfileGrantSettlement.apply(guest, first, _guest, earned).receipt.status, Commit.COMMITTED)
	var duplicate := ProfileGrantSettlement.apply(guest, late, _guest, repeated)
	assert_eq(duplicate.receipt.status, Commit.COMMITTED)
	assert_false(duplicate.acknowledgement.is_empty())
	var replay := ProfileGrantSettlement.apply(guest, late, _guest, repeated)
	assert_eq(replay.receipt.status, Commit.DUPLICATE)
	assert_eq(replay.acknowledgement, duplicate.acknowledgement)
	assert_eq(guest.balance("discovery/rune-R04").native_at_scale(0), 1)
	assert_eq(guest.checkpoint()["generation"], 2)
	assert_eq(ProfileGrantSettlement.acknowledge(later_issuer, late, replay.acknowledgement).status, Commit.COMMITTED)
	assert_true(later_issuer.pending_grants().is_empty())
	assert_true(later_issuer.close())
	assert_true(guest.close())


func test_original_pairing_survives_backup_and_conflicting_reenrollment() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-grant-trust")
	var guest := ProfileStore.new()
	assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var binding := _binding()
	assert_eq(ProfileGrantSettlement.retain_original_binding(guest, binding, _issuer).status, Commit.INVALID)
	var first := ProfileGrantSettlement.retain_original_binding(guest, binding, _guest)
	assert_eq(first.status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(guest, binding, _guest).status, Commit.DUPLICATE)
	var other := _binding()
	other.issuer = _public(_outsider)
	assert_eq(ProfileGrantSettlement.retain_original_binding(guest, other, _guest).status, Commit.CONFLICT)
	other = _binding()
	other.catalog = "new-catalog"
	assert_eq(ProfileGrantSettlement.retain_original_binding(guest, other, _guest).status, Commit.CONFLICT)
	assert_eq(guest.checkpoint()["generation"], 1)
	assert_eq(guest.save_backup("paired"), ProfileStore.BackupResult.SAVED)
	assert_eq(guest.restore_backup("paired", first.generation, first.anchor), ProfileStore.BackupResult.RESTORED)
	assert_true(guest.close())
	assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var retained := guest.grant_binding(binding.run, binding.recipient)
	assert_eq(retained.fields(), binding.fields())
	assert_true(retained.issuer.is_public_only())
	assert_true(retained.recipient_key.is_public_only())
	assert_null(guest.grant_binding("new-run", binding.recipient))
	assert_null(guest.grant_binding(binding.run, "eve"))
	assert_true(guest.close())


func test_native_exchange_requires_retained_pairing_and_identical_durable_payload() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-grant-exchange")
	var issuer := ProfileStore.new()
	var guest := ProfileStore.new()
	assert_eq(issuer.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var binding := _binding()
	var issuing := ProfileGrantExchange.new(issuer, _issuer)
	var receiving := ProfileGrantExchange.new(guest, _guest)
	var item := _entitlement(binding, "quest-11", 17)
	assert_eq(ProfileGrantSettlement.issue(issuer, _issuer, [item], _frontier(binding.run, 7)).status, Commit.COMMITTED)
	var row: Dictionary = issuer.pending_grants()[0]
	assert_true(issuing.delivery(binding.run, "bob", row.grant_key).is_empty())
	assert_eq(ProfileGrantSettlement.retain_original_binding(issuer, binding, _issuer).status, Commit.COMMITTED)
	assert_true(issuing.delivery(binding.run, "eve", row.grant_key).is_empty())
	var payload := issuing.delivery(binding.run, "bob", row.grant_key)
	var decoded := _grant_frame(payload)
	assert_true(ProfileGrantExchange.recognizes(decoded))
	assert_eq(receiving.receive(decoded).receipt.status, Commit.INVALID)
	assert_eq(guest.balance(Currency).native_at_scale(0), 0)
	assert_eq(ProfileGrantSettlement.retain_original_binding(guest, binding, _guest).status, Commit.COMMITTED)
	var wrong_channel := _grant_frame(payload, NativeSessionFrame.Kind.SEQUENCED)
	assert_eq(receiving.receive(wrong_channel).receipt.status, Commit.INVALID)
	var changed := payload.duplicate()
	changed[changed.size() - 1] ^= 1
	assert_eq(receiving.receive(_grant_frame(changed)).receipt.status, Commit.INVALID)
	var changed_route := payload.duplicate()
	changed_route[ProfileGrantExchange.HEADER] = 97
	assert_eq(receiving.receive(_grant_frame(changed_route)).receipt.status, Commit.INVALID)
	assert_eq(guest.checkpoint()["generation"], 1)
	var accepted := receiving.receive(decoded)
	var duplicated := receiving.receive(decoded)
	assert_eq(accepted.receipt.status, Commit.COMMITTED)
	assert_eq(duplicated.receipt.status, Commit.DUPLICATE)
	assert_eq(duplicated.reply, accepted.reply)
	assert_eq(guest.balance(Currency).native_at_scale(0), 17)
	assert_eq(issuer.pending_grants().size(), 1)
	assert_eq(issuing.receive(_grant_frame(duplicated.reply)).receipt.status, Commit.COMMITTED)
	assert_eq(issuing.receive(_grant_frame(accepted.reply)).receipt.status, Commit.DUPLICATE)
	assert_true(issuer.pending_grants().is_empty())
	assert_true(issuing.delivery(binding.run, "bob", row.grant_key).is_empty())
	assert_eq(issuer.grant(row.grant_key)["digest"], row.digest)
	assert_true(issuer.close())
	assert_true(guest.close())


func test_background_grant_dispatch_filters_peer_keys_and_retries_the_same_page() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-grant-dispatch")
	var issuer := ProfileStore.new()
	var guest := ProfileStore.new()
	assert_eq(issuer.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	for entry: int in 12:
		var binding := _binding()
		binding.run = "dispatch-run-%02d" % entry
		if entry >= 10:
			binding.recipient_key = _public(_outsider)
		if entry == 11:
			binding.recipient = "eve"
		assert_eq(ProfileGrantSettlement.retain_original_binding(issuer, binding, _issuer).status, Commit.COMMITTED)
		if entry < 10:
			assert_eq(ProfileGrantSettlement.retain_original_binding(guest, binding, _guest).status, Commit.COMMITTED)
		var item := _entitlement(binding, "award", 1)
		assert_eq(ProfileGrantSettlement.issue(issuer, _issuer, [item], _frontier(binding.run, 1)).status, Commit.COMMITTED)
	var issuing := ProfileGrantExchange.new(issuer, _issuer)
	var receiving := ProfileGrantExchange.new(guest, _guest)
	var dispatch := issuing.begin_dispatch("bob", _public(_guest))
	var refused: Array[PackedByteArray] = []
	var staged: Array[PackedByteArray] = []
	var failed_send := func(payload: PackedByteArray) -> Error:
		refused.append(payload)
		return ERR_CONNECTION_ERROR
	var sent := func(payload: PackedByteArray) -> Error:
		staged.append(payload)
		return OK
	assert_eq(dispatch.poll(100, failed_send), ERR_CONNECTION_ERROR)
	assert_eq(refused.size(), 1)
	assert_eq(dispatch.poll(99, sent), ERR_INVALID_PARAMETER)
	assert_eq(dispatch.poll(349, sent), OK)
	assert_true(staged.is_empty())
	assert_eq(dispatch.poll(350, sent), OK)
	assert_between(staged.size(), 6, 8)
	if not staged.is_empty() and not refused.is_empty():
		assert_eq(staged[0], refused[0])
	assert_eq(dispatch.poll(600, sent), OK)
	assert_eq(staged.size(), 10)
	for payload: PackedByteArray in staged:
		var applied := receiving.receive(_grant_frame(payload))
		assert_eq(applied.receipt.status, Commit.COMMITTED)
		assert_eq(issuing.receive(_grant_frame(applied.reply)).receipt.status, Commit.COMMITTED)
	assert_eq(guest.balance(Currency).native_at_scale(0), 10)
	assert_eq(issuer.pending_grants().size(), 2)
	staged.clear()
	assert_eq(dispatch.poll(850, sent), OK)
	assert_true(staged.is_empty())
	assert_true(issuer.close())
	assert_eq(dispatch.poll(1100, sent), ERR_UNAUTHORIZED)
	assert_true(guest.close())


func test_host_grants_follow_the_local_pair_and_current_acknowledged_controller() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-host-grant-pair")
	var issuer := ProfileStore.new()
	var guest := ProfileStore.new()
	assert_eq(issuer.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var host_id := "host-certificate".sha256_buffer()
	var run_id := "original-run".sha256_buffer()
	var owner := NativeAdmission.new(host_id, run_id, 3)
	var transport := GrantSession.new(owner, 3, 50)
	var host := ProfileGrantHost.create(transport, issuer, _issuer)
	assert_not_null(host)
	assert_true(host.pair_profile("bob", _public(_guest)))
	assert_true(host.pair_profile("bob", _public(_guest)))
	assert_false(host.pair_profile("eve", _public(_guest)))
	assert_false(host.pair_profile("bob", _public(_outsider)))
	assert_false(host.pair_profile("alice", _public(_outsider)))
	assert_false(host.pair_profile("eve", _guest))
	assert_false(host.pair_profile("eve", _public(_issuer)))
	assert_false(host.attach(1))
	var invitation := owner.offer(1, _public(_guest), 0, 100)
	assert_true(transport.open_attempt(1, 50))
	var reclaim := _grant_peer_proof(transport, 1, 1, invitation, NativeJoinChallenge.Purpose.INITIAL, 1, host_id, run_id, _guest)
	assert_false(reclaim.is_empty())
	assert_false(host.attach(1))
	assert_eq(host.retain_original(1, "original-run", "V42.6/R1", "catalog-1").status, Commit.INVALID)
	assert_eq(transport.admission(1, 3, NativeAdmissionMessage.acknowledge(), 3).seat, 1)
	assert_true(host.attach(1))
	assert_eq(host.paired_profile(1), "bob")
	var other_invite := owner.offer(2, _public(_outsider), 0, 100)
	assert_true(transport.open_attempt(7, 50))
	var other_key := _grant_peer_proof(transport, 7, 2, other_invite, NativeJoinChallenge.Purpose.INITIAL,
		1, host_id, run_id, _outsider)
	assert_false(other_key.is_empty())
	assert_eq(transport.admission(7, 3, NativeAdmissionMessage.acknowledge(), 3).seat, 2)
	assert_true(transport.controls(7))
	assert_false(host.attach(7), "An admitted guest also needs a locally paired recipient profile.")
	assert_eq(host.paired_profile(7), "")
	assert_eq(host.retain_original(1, "original-run", "V42.6/R1", "catalog-1").status, Commit.COMMITTED)
	assert_eq(host.retain_original(1, "original-run", "V42.6/R1", "other-catalog").status, Commit.CONFLICT)
	var binding := issuer.grant_binding("original-run", "bob")
	assert_eq(binding.fields(), _binding().fields())
	assert_eq(ProfileGrantSettlement.retain_original_binding(guest, binding, _guest).status, Commit.COMMITTED)
	var award := _entitlement(binding, "host-pair", 17)
	assert_eq(ProfileGrantSettlement.issue(issuer, _issuer, [award], _frontier(binding.run, 1)).status, Commit.COMMITTED)
	var delivered: Array[PackedByteArray] = []
	var target_connections: Array[int] = []
	var send := func(connection: int, payload: PackedByteArray) -> Error:
		target_connections.append(connection)
		delivered.append(payload)
		return OK
	var fail_send := func(connection: int, payload: PackedByteArray) -> Error:
		target_connections.append(connection)
		delivered.append(payload)
		return ERR_CONNECTION_ERROR
	assert_eq(host.poll(100, fail_send), ERR_CONNECTION_ERROR)
	assert_eq(host.poll(349, send), OK)
	assert_eq(delivered.size(), 1)
	assert_eq(host.poll(350, send), OK)
	assert_eq(target_connections, [1, 1])
	if delivered.size() != 2:
		assert_true(issuer.close())
		assert_true(guest.close())
		return
	assert_eq(delivered[0], delivered[1])
	var received := ProfileGrantExchange.new(guest, _guest).receive(_grant_frame(delivered[1]))
	assert_eq(received.receipt.status, Commit.COMMITTED)
	assert_eq(guest.balance(Currency).native_at_scale(0), 17)
	var reply := NativeSessionHost.Command.new()
	reply.connection = 1
	reply.seat = 2
	reply.frame = _grant_frame(received.reply)
	assert_null(host.receive(reply), "A different seat cannot use this admitted connection.")
	reply.seat = 1
	reply.frame.generation = 2
	assert_null(host.receive(reply), "A stale generation cannot acknowledge the award.")
	reply.frame.generation = 3
	reply.connection = 7
	reply.seat = 2
	assert_null(host.receive(reply), "An unpaired controller cannot route a grant acknowledgement.")
	reply.connection = 1
	reply.seat = 1
	var left := transport.admission(1, 4, NativeAdmissionMessage.leave(), 400)
	assert_true(left.disconnect and left.voluntary)
	assert_null(host.receive(reply))
	assert_eq(host.paired_profile(1), "")
	assert_eq(host.poll(600, send), OK)
	assert_eq(target_connections, [1, 1])
	assert_eq(issuer.pending_grants().size(), 1)
	assert_true(transport.open_attempt(2, 500))
	var rotated := _grant_peer_proof(transport, 2, 1, reclaim, NativeJoinChallenge.Purpose.RECLAIM, 451, host_id, run_id, _guest)
	assert_false(rotated.is_empty())
	assert_eq(transport.admission(2, 3, NativeAdmissionMessage.acknowledge(), 453).seat, 1)
	assert_true(host.attach(2))
	assert_eq(host.paired_profile(2), "bob")
	assert_eq(host.poll(650, send), OK)
	assert_eq(target_connections, [1, 1, 2])
	assert_null(host.receive(reply), "The departed controller cannot compact after reclaim.")
	reply.connection = 2
	assert_eq(host.receive(reply).receipt.status, Commit.COMMITTED)
	assert_eq(host.receive(reply).receipt.status, Commit.DUPLICATE)
	assert_true(issuer.pending_grants().is_empty())
	assert_true(issuer.close())
	assert_eq(host.poll(900, send), ERR_UNAUTHORIZED)
	assert_true(guest.close())


func test_guest_grant_route_requires_selected_host_current_generation_and_open_profile() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-guest-grant-route")
	var separate := DirAccess.create_temp("agip-guest-grant-other-root")
	var issued := ProfileStore.new()
	var received := ProfileStore.new()
	assert_eq(issued.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(received.open("bob", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var binding := _binding()
	assert_eq(ProfileGrantSettlement.retain_original_binding(issued, binding, _issuer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.issue(issued, _issuer, [_entitlement(binding, "guest-pair", 17)],
		_frontier(binding.run, 1)).status, Commit.COMMITTED)
	var grant := ProfileGrant.open_authorization(issued.pending_grants()[0].body, binding)
	var exchange := ProfileGrantExchange.new(issued, _issuer)
	var frame := _grant_frame(exchange.delivery(binding.run, binding.recipient, grant.key))
	assert_not_null(frame)
	var certificate := "selected-host".sha256_buffer()
	var socket := GuestGrantSession.new(certificate)
	var route := ProfileGrantGuest.create(socket, received, _guest, "alice", certificate, _public(_issuer))
	var wrong := ProfileGrantGuest.create(socket, received, _guest, "alice", "different-host".sha256_buffer(), _public(_issuer))
	assert_not_null(route)
	assert_not_null(wrong)
	var sent: Array[PackedByteArray] = []
	var send := func(payload: PackedByteArray) -> Error:
		sent.append(payload)
		return OK
	assert_null(route.receive(frame))
	assert_eq(route.retain_original(binding.run, binding.rules, binding.catalog).status, Commit.INVALID)
	assert_eq(route.poll(1, send), ERR_UNAUTHORIZED)
	assert_eq(received.checkpoint().generation, 0)
	certificate.fill(0)
	socket.confirm_ready()
	assert_null(wrong.receive(frame))
	assert_eq(wrong.retain_original(binding.run, binding.rules, binding.catalog).status, Commit.INVALID)
	assert_eq(wrong.poll(2, send), ERR_UNAUTHORIZED)
	assert_eq(route.retain_original(binding.run, binding.rules, binding.catalog).status, Commit.COMMITTED)
	assert_eq(received.grant_binding(binding.run, binding.recipient).fields(), binding.fields())
	frame.generation = 2
	assert_null(route.receive(frame))
	frame.generation = 3
	var applied := route.receive(frame)
	assert_not_null(applied)
	assert_eq(applied.receipt.status, Commit.COMMITTED)
	assert_eq(route.receive(frame).receipt.status, Commit.DUPLICATE)
	assert_eq(received.balance(Currency).native_at_scale(0), 17)
	assert_eq(route.poll(3, send), OK)
	assert_true(sent.is_empty())
	var departing := GuestGrantSession.new("selected-host".sha256_buffer())
	departing.confirm_ready()
	var departing_route := ProfileGrantGuest.create(departing, received, _guest, "alice",
		"selected-host".sha256_buffer(), _public(_issuer))
	departing.begin_departure()
	assert_null(departing_route.receive(frame))
	assert_eq(departing_route.poll(4, send), ERR_UNAUTHORIZED)
	assert_true(received.close())
	assert_eq(received.open("bob", separate.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(route.poll(5, send), ERR_UNAUTHORIZED)
	assert_null(route.receive(frame))
	assert_eq(route.retain_original(binding.run, binding.rules, binding.catalog).status, Commit.INVALID)
	assert_eq(received.checkpoint().generation, 0)
	assert_true(received.close())
	assert_true(issued.close())


static func _grant_peer_proof(session: GrantSession, connection: int, seat: int, credential: PackedByteArray,
		purpose: NativeJoinChallenge.Purpose, tick: int, host_id: PackedByteArray,
		run_id: PackedByteArray, key: CryptoKey) -> PackedByteArray:
	var opening := NativeAdmissionMessage.open_for(seat, purpose, credential)
	var challenge := NativeAdmissionMessage.decode(session.admission(connection, 1, opening, tick).reply)
	if challenge == null:
		return PackedByteArray()
	var attempt := challenge.bytes.decode_s64(NativeJoinChallenge.ATTEMPT_OFFSET)
	var signed := NativeJoinChallenge.sign_challenge(challenge.bytes, purpose, 3, attempt, host_id, run_id, key)
	var accepted := session.admission(connection, 2, NativeAdmissionMessage.proof(signed), tick + 1)
	var message := NativeAdmissionMessage.decode(accepted.reply)
	return message.bytes if message != null and message.operation == NativeAdmissionMessage.Operation.ACCEPT else PackedByteArray()


func test_local_and_remote_issue_share_the_same_atomic_frontier_receipt() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-grant-local")
	var store := UnconfirmedStore.new()
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var local_binding := _binding()
	local_binding.recipient = "alice"
	local_binding.recipient_key = _public(_issuer)
	var local := _entitlement(local_binding, "local-quest", 9)
	var remote := _entitlement(_binding(), local.occurrence, 17)
	var frontier := _frontier(local_binding.run, 3)
	assert_eq(ProfileGrantSettlement.issue(store, _issuer, [local, remote], frontier).status, Commit.MISSING)
	assert_eq(store.balance(Currency).native_at_scale(0), 0)
	assert_true(store.pending_grants().is_empty())
	assert_true(store.frontier(local_binding.run).is_empty())
	store.persist = true
	var committed := ProfileGrantSettlement.issue(store, _issuer, [local, remote], frontier)
	assert_eq(committed.status, Commit.COMMITTED)
	assert_eq(committed.balances[Currency].native_at_scale(0), 9)
	assert_eq(committed.generation, 1)
	assert_eq(store.pending_grants().size(), 1)
	assert_eq(store.pending_grants()[0].recipient, "bob")
	assert_eq(store.frontier(local_binding.run)["operation"], committed.id)
	assert_true(store.close())
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(ProfileGrantSettlement.issue(store, _issuer, [remote, local], frontier).status, Commit.DUPLICATE)
	local.amount = Quantity.from_count(19)
	assert_eq(ProfileGrantSettlement.issue(store, _issuer, [local, remote], frontier).status, Commit.CONFLICT)
	local.occurrence = "stale"
	assert_eq(ProfileGrantSettlement.issue(store, _issuer, [local], _frontier(local_binding.run, 2)).status,
		Commit.STALE_FRONTIER)
	assert_eq(store.balance(Currency).native_at_scale(0), 9)
	assert_eq(store.pending_grants().size(), 1)
	assert_true(store.close())


func test_solo_discovery_posts_once_with_its_source_and_recoverable_receipt() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-grant-solo")
	var store := ProfileStore.new()
	assert_eq(store.open("alice", scratch.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var binding := _binding()
	binding.recipient = "alice"
	binding.recipient_key = _public(_issuer)
	var local := _entitlement(binding, "forge-1", 1)
	local.kind = ProfileGrant.Kind.DISCOVERY
	local.award = "rune-R04"
	var first := ProfileGrantSettlement.issue(store, _issuer, [local], _frontier(binding.run, 1))
	assert_eq(first.status, Commit.COMMITTED)
	assert_eq(first.balances["discovery/rune-R04"].native_at_scale(0), 1)
	assert_eq(ProfileGrantSettlement.issue(store, _issuer, [local], _frontier(binding.run, 1)).status, Commit.DUPLICATE)
	local.occurrence = "forge-2"
	var repeated := ProfileGrantSettlement.issue(store, _issuer, [local], _frontier(binding.run, 2))
	assert_eq(repeated.status, Commit.COMMITTED)
	assert_true(repeated.balances.is_empty())
	assert_eq(store.frontier(binding.run)["operation"], repeated.id)
	assert_eq(ProfileGrantSettlement.issue(store, _issuer, [local], _frontier(binding.run, 2)).status, Commit.DUPLICATE)
	assert_eq(store.balance("discovery/rune-R04").native_at_scale(0), 1)
	assert_true(store.pending_grants().is_empty())
	assert_true(store.close())


func test_different_discoveries_share_one_retained_group_and_reopen_exactly_once() -> void:
	if not OS.has_feature("windows"):
		return
	var folder := DirAccess.create_temp("agip-discovery-group")
	var store := UnconfirmedStore.new()
	var receiver := ProfileStore.new()
	var local := _binding()
	local.recipient = "alice"
	local.recipient_key = _public(_issuer)
	var remote := _binding()
	assert_eq(store.open("alice", folder.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(receiver.open("bob", folder.get_current_dir()), ProfileStore.OpenResult.OPENED)
	store.persist = true
	assert_eq(ProfileGrantSettlement.retain_original_binding(store, local, _issuer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(store, remote, _issuer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(receiver, remote, _guest).status, Commit.COMMITTED)
	var hero := _entitlement(local, "familiar-3", 1)
	var weapon := _entitlement(remote, "lance-1", 1)
	var rune := _entitlement(local, "rune-3", 1)
	for item: ProfileGrantSettlement.Entitlement in [hero, weapon, rune]:
		item.kind = ProfileGrant.Kind.DISCOVERY
	hero.award = "H06"
	weapon.award = "W04"
	rune.award = "R04"
	var head := _frontier(local.run, 3)
	var before := store.checkpoint()
	var changed := _binding()
	changed.recipient_key = _public(_outsider)
	weapon.binding = changed
	assert_eq(ProfileGrantSettlement.issue_discovery_group(store, _issuer, [hero, weapon, rune], head).status, Commit.INVALID)
	assert_eq(store.checkpoint(), before)
	weapon.binding = remote
	var absent_replay := ProfileGrantSettlement.issue_discovery_group(store, _issuer, [hero, weapon, rune], head, null, true)
	assert_eq(absent_replay.status, Commit.MISSING)
	assert_eq(store.checkpoint(), before)
	store.persist = false
	assert_eq(ProfileGrantSettlement.issue_discovery_group(store, _issuer, [hero, weapon, rune], head).status, Commit.MISSING)
	assert_eq(store.checkpoint(), before)
	assert_eq(store.balance("discovery/H06").sign_value, 0)
	assert_eq(store.balance("discovery/R04").sign_value, 0)
	assert_true(store.pending_grants().is_empty())
	assert_true(store.verified_frontier(local.run).is_empty())
	store.persist = true
	var issued := ProfileGrantSettlement.issue_discovery_group(store, _issuer, [hero, weapon, rune], head)
	assert_eq(issued.status, Commit.COMMITTED)
	assert_eq(issued.generation, before.generation + 1)
	assert_eq(store.balance("discovery/H06").native_at_scale(0), 1)
	assert_eq(store.balance("discovery/R04").native_at_scale(0), 1)
	assert_eq(store.balance("discovery/W04").sign_value, 0)
	assert_eq(store.verified_frontier(local.run).get("operation"), issued.id)
	assert_eq(store.pending_grants().size(), 1)
	var bytes: PackedByteArray = store.pending_grants()[0].body
	var applied := ProfileGrantSettlement.apply(receiver, remote, _guest, bytes)
	assert_eq(applied.receipt.status, Commit.COMMITTED)
	assert_eq(receiver.balance("discovery/W04").native_at_scale(0), 1)
	assert_eq(receiver.balance("discovery/H06").sign_value, 0)
	assert_true(receiver.close())
	assert_true(store.close())
	assert_eq(store.open("alice", folder.get_current_dir()), ProfileStore.OpenResult.OPENED)
	assert_eq(receiver.open("bob", folder.get_current_dir()), ProfileStore.OpenResult.OPENED)
	var reopened := store.checkpoint()
	var replayed := ProfileGrantSettlement.issue_discovery_group(store, _issuer, [weapon, rune, hero], head, null, true)
	assert_eq(replayed.status, Commit.COMMITTED)
	assert_eq(replayed.digest, issued.digest)
	var different_cut := _frontier(local.run, head.tick)
	different_cut.image = "changed cut".to_utf8_buffer()
	var rejected := ProfileGrantSettlement.issue_discovery_group(store, _issuer, [hero, weapon, rune], different_cut, null, true)
	assert_eq(rejected.status, Commit.CONFLICT)
	assert_eq(store.checkpoint(), reopened)
	var repeated := ProfileGrantSettlement.issue_discovery_group(store, _issuer, [weapon, rune, hero], head)
	assert_eq(repeated.status, Commit.DUPLICATE)
	assert_eq(repeated.generation, issued.generation)
	rune.award = "R05"
	assert_eq(ProfileGrantSettlement.issue_discovery_group(store, _issuer, [weapon, rune, hero], head).status, Commit.CONFLICT)
	var resend := ProfileGrantSettlement.apply(receiver, remote, _guest, bytes)
	assert_eq(resend.receipt.status, Commit.DUPLICATE)
	assert_eq(resend.acknowledgement, applied.acknowledgement)
	assert_eq(ProfileGrantSettlement.acknowledge(store, remote, resend.acknowledgement).status, Commit.COMMITTED)
	assert_true(store.pending_grants().is_empty())
	assert_eq(receiver.balance("discovery/W04").native_at_scale(0), 1)
	assert_eq(store.balance("discovery/R05").sign_value, 0)
	assert_true(store.close())
	assert_true(receiver.close())


static func _grant_frame(payload: PackedByteArray,
		kind: NativeSessionFrame.Kind = NativeSessionFrame.Kind.RELIABLE) -> NativeSessionFrame:
	var packet := NativeSessionFrame.pack(kind, 3, 1, payload)
	return NativeSessionFrame.read(packet, NativeSessionFrame.channel(kind))


func _binding() -> ProfileGrant.Binding:
	var result := ProfileGrant.Binding.new()
	result.recipient = "bob"
	result.run = "original-run"
	result.rules = "V42.6/R1"
	result.catalog = "catalog-1"
	result.issuer = _public(_issuer)
	result.recipient_key = _public(_guest)
	return result


static func _public(key: CryptoKey) -> CryptoKey:
	var copy := CryptoKey.new()
	copy.load_from_string(key.save_to_string(true), true)
	return copy


static func _entitlement(binding: ProfileGrant.Binding, occurrence: String, value: int) -> ProfileGrantSettlement.Entitlement:
	var result := ProfileGrantSettlement.Entitlement.new()
	result.binding = binding
	result.occurrence = occurrence
	result.kind = ProfileGrant.Kind.CURRENCY
	result.award = Currency
	result.amount = Quantity.from_count(value)
	return result


static func _frontier(run: String, tick: int) -> ProfileMutation.Frontier:
	var result := ProfileMutation.Frontier.new()
	result.run = run
	result.epoch = 1
	result.tick = tick
	result.image = var_to_bytes({"closed_tick": tick})
	return result


func test_signed_recipe_verifies_only_the_original_recipient_and_survives_redelivery() -> void:
	if not OS.has_feature("windows"):
		return
	var scratch := DirAccess.create_temp("agip-signed-recipe")
	var root := scratch.get_current_dir()
	var host := ProfileStore.new()
	var guest := ProfileStore.new()
	assert_eq(host.open("alice", root), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("bob", root), ProfileStore.OpenResult.OPENED)
	var bundle := preload("res://dev/fixtures/catalog_reciprocal.tres") as CatalogBundle
	var catalog := bundle.compile()
	assert_true(catalog.is_valid(), str(catalog.issues()))
	var first := _binding()
	first.recipient = "alice"
	first.recipient_key = _public(_issuer)
	first.catalog = String(catalog.revision)
	var second := _binding()
	second.catalog = String(catalog.revision)
	assert_eq(ProfileGrantSettlement.retain_original_binding(host, first, _issuer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(host, second, _issuer).status, Commit.COMMITTED)
	assert_eq(ProfileGrantSettlement.retain_original_binding(guest, second, _guest).status, Commit.COMMITTED)
	var awards := SharedStarterDiscoveries.create(host, _issuer, catalog, first, second)
	assert_not_null(awards)
	if awards == null:
		host.close()
		guest.close()
		return
	var own := ProfileProgression.open(host, catalog)
	var remote := ProfileProgression.open(guest, catalog)
	var captures: Array[Dictionary] = [
		{"owner": SharedStarterOpening.HOST, "recipe": &"E07A", "ordinal": 5, "tick": 12},
		{"owner": SharedStarterOpening.GUEST, "recipe": &"F06", "ordinal": 9, "tick": 12},
	]
	var image := PackedByteArray([4, 7])
	assert_null(own.recipe(&"E07A"))
	assert_null(remote.recipe(&"F06"))
	assert_false(awards.confirm(1, 11, image, {"tick": 11}, image, [], captures))
	assert_true(awards.confirm(1, 12, image, {"tick": 12}, image, [], captures))
	var frontier := host.verified_frontier(first.run)
	assert_eq(frontier.get("tick"), 12)
	assert_eq(bytes_to_var(frontier["image"])[5], captures)
	assert_true(awards.confirm(1, 12, image, {"tick": 12}, image, [], captures))
	assert_eq(host.verified_frontier(first.run), frontier)
	assert_true(own.has_claim(own.recipe_claim(&"E07A", ProfileProgression.Knowledge.VERIFIED)))
	assert_null(own.recipe(&"F06"), "Issuing the teammate's recipe grants no local knowledge.")
	assert_null(remote.recipe(&"F06"), "Issuance and application are separate.")
	var queued := host.pending_grants()
	assert_eq(queued.size(), 1)
	if queued.size() != 1:
		host.close()
		guest.close()
		return
	var encoded: PackedByteArray = queued.front().body
	var grant := ProfileGrant.open_authorization(encoded, second)
	assert_not_null(grant)
	assert_null(ProfileGrant.open_authorization(encoded, first))
	assert_eq(ProfileGrantSettlement.apply(guest, second, _issuer, encoded).receipt.status, Commit.INVALID)
	assert_eq(ProfileGrantSettlement.apply(host, second, _guest, encoded).receipt.status, Commit.INVALID)
	var applied := ProfileGrantSettlement.apply(guest, second, _guest, encoded)
	assert_eq(applied.receipt.status, Commit.COMMITTED)
	assert_eq(grant.kind, ProfileGrant.Kind.RECIPE)
	assert_true(applied.receipt.balances.is_empty())
	assert_true(remote.has_claim(remote.recipe_claim(&"F06", ProfileProgression.Knowledge.VERIFIED)))
	assert_null(remote.recipe(&"E07A"), "The teammate's Evolution conveys no knowledge.")
	assert_eq(ProfileGrantSettlement.acknowledge(host, second, applied.acknowledgement).status, Commit.COMMITTED)
	assert_true(host.pending_grants().is_empty())
	assert_true(guest.close())
	assert_true(host.close())

	assert_eq(host.open("alice", root), ProfileStore.OpenResult.OPENED)
	assert_eq(guest.open("bob", root), ProfileStore.OpenResult.OPENED)
	var duplicate := ProfileGrantSettlement.apply(guest, second, _guest, encoded)
	assert_eq(duplicate.receipt.status, Commit.DUPLICATE)
	assert_eq(duplicate.receipt.digest, applied.receipt.digest)
	assert_eq(duplicate.acknowledgement, applied.acknowledgement)
	assert_eq(ProfileGrantSettlement.acknowledge(host, second, duplicate.acknowledgement).status, Commit.DUPLICATE)
	assert_eq(own.recipe(&"E07A").stage, ProfileProgression.Knowledge.VERIFIED)
	assert_eq(remote.recipe(&"F06").stage, ProfileProgression.Knowledge.VERIFIED)
	var repeated := ProfileGrant.sign_authorization(second, _issuer, "recipe/subsequent-acquisition",
		ProfileGrant.Kind.RECIPE, "F06", Quantity.from_count(1))
	var reaffirmed := ProfileGrantSettlement.apply(guest, second, _guest, repeated)
	assert_eq(reaffirmed.receipt.status, Commit.COMMITTED)
	assert_true(reaffirmed.receipt.balances.is_empty())
	assert_false(reaffirmed.acknowledgement.is_empty())
	assert_ne(reaffirmed.receipt.id, applied.receipt.id)
	assert_eq(guest.lookup_claim(remote.recipe_claim(&"F06", ProfileProgression.Knowledge.VERIFIED)).id,
		applied.receipt.id)
	assert_true(guest.close())
	assert_true(host.close())
