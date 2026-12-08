class_name RunVictoryPayout
extends RefCounted
## Authored Legacy of Creation payment for the original initialized roster.

const COMMON := ProfileShop.COMMON
const RARE := ProfileShop.RARE
const RECEIPT_PREFIX := "creator-victory/"
const COMBINED_FRONTIER := 2
const SOLO_CONTEXT_FRONTIER := 3
const SHARED_CONTEXT_FRONTIER := 4
const SHARED_CONTEXT_VERSION := 1
const GUEST_CONTEXT_PREFIX := "shared-victory-context/"
const RECORDS_PER_PAGE := 12
const VICTORY_SEARCH_BATCH := 64

var _profile: ProfileStore
var _profile_connection: int
var _run: String
var _rules: String
var _catalog: String
var _amounts: Dictionary[String, Quantity] = {}
var _recipients: Dictionary[StringName, OrdinaryCurrency] = {}
var _progression: PartyProgression
var _identity: Dictionary
var _host: StringName


static func prepare(profile: ProfileStore, identity: Dictionary, host: StringName,
		accounts: Dictionary[StringName, OrdinaryCurrency], common: Quantity, rare: Quantity,
		bonus_account: String, bonus: Quantity, progression: PartyProgression = null) -> RunVictoryPayout:
	if (profile == null or profile.open_connection_id() == 0
			or not accounts.has(host) or accounts.size() != identity["initial_realms"].size()
			or common == null or rare == null or bonus == null
			or common.sign_value <= 0 or rare.sign_value <= 0 or bonus.sign_value <= 0
			or bonus_account not in [COMMON, RARE]):
		return null
	var issuer := accounts[host]
	if issuer == null or not issuer.is_local_recipient():
		return null
	var payout := RunVictoryPayout.new()
	payout._profile = profile
	payout._profile_connection = profile.open_connection_id()
	payout._run = String(identity["run"])
	payout._rules = String(identity["rules"])
	payout._catalog = String(identity["catalog"])
	if progression != null and (identity["role"] == RunSetup.Role.SOLO or accounts.size() > 1):
		payout._progression = progression
		payout._identity = identity.duplicate(true)
		payout._host = host
	payout._amounts = {COMMON: common, RARE: rare}
	payout._amounts[bonus_account] = payout._amounts[bonus_account].add(bonus)
	if payout._amounts[bonus_account] == null:
		return null
	var seen: Dictionary[String, bool] = {}
	for seat: StringName in identity["initial_realms"]:
		var account: OrdinaryCurrency = accounts.get(seat)
		if (account == null or not account.issued_by(profile) or not account.shares_issuer_with(issuer)
				or not account.belongs_to(identity["run"], identity["rules"], identity["catalog"], identity["role"])
				or seen.has(account.recipient()) or (seat != host and account.original_binding_digest().is_empty())):
			return null
		seen[account.recipient()] = true
		payout._recipients[seat] = account
	return payout


## The owning party calls this on the held closed causal group.
func draft(creator: StringName, life: int, epoch: int, tick: int) -> ProfileMutation:
	var terminal := [RECEIPT_PREFIX, 1, _run, _rules, _catalog, epoch, tick, creator, life]
	var shared_context: bool = _progression != null and _identity["role"] == RunSetup.Role.HOST
	if _progression != null:
		var context := _progression.victory_context(_identity, _host, epoch, tick)
		if context.is_empty() or (shared_context and not _valid_shared_context(context, tick)):
			return null
		terminal[1] = SHARED_CONTEXT_FRONTIER if shared_context else SOLO_CONTEXT_FRONTIER
		terminal.append(context)
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = _run
	frontier.epoch = epoch
	frontier.tick = tick
	frontier.image = var_to_bytes(terminal)
	var mutation := ProfileMutation.new()
	mutation.id = receipt_id(_run)
	mutation.rules = _rules
	mutation.catalog = _catalog
	mutation.claims.append(mutation.id)
	mutation.frontier = frontier
	for seat: StringName in _recipients:
		var record := PackedByteArray()
		if shared_context and seat != _host:
			var context := _progression.victory_context(_identity, seat, epoch, tick)
			record = var_to_bytes([SHARED_CONTEXT_VERSION, epoch, tick, context])
		if not _recipients[seat].append_victory_currency(mutation, _amounts, record):
			return null
	return mutation if not mutation.record().is_empty() else null


func confirm(mutation: ProfileMutation) -> bool:
	if _profile.open_connection_id() != _profile_connection:
		return false
	var receipt := _profile.commit_confirmed(mutation)
	return receipt.status in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]


static func receipt_id(run: String) -> String:
	return RECEIPT_PREFIX + run.sha256_text()


static func guest_context_id(run: String) -> String:
	return GUEST_CONTEXT_PREFIX + run.sha256_text()


## Read the host's committed terminal context or the original guest's signed record.
static func shared_victory_context(profile: ProfileStore, run: String) -> Dictionary:
	var local := _terminal_context(profile, run, [SHARED_CONTEXT_FRONTIER])
	if not local.is_empty():
		return local
	if profile == null or not ProfileGrant.valid_field(run):
		return {}
	return _signed_guest_context(profile, guest_context_id(run), run)


static func _signed_guest_context(profile: ProfileStore, id: String, run := "") -> Dictionary:
	var claim := profile.lookup_claim(id)
	if claim.status != ProfileStore.CommitResult.COMMITTED:
		return {}
	var saved := profile.verified_frontier(id)
	if saved.get("operation") != claim.id:
		return {}
	var occurrence := profile.committed_occurrence(claim)
	var envelope: PackedByteArray = occurrence.get("bytes", PackedByteArray())
	if run.is_empty():
		run = ProfileGrant.victory_context_run_hint(envelope, profile.identity())
		if run.is_empty() or guest_context_id(run) != id:
			return {}
	var binding := profile.grant_binding(run, profile.identity())
	var grant := ProfileGrant.open_authorization(envelope, binding)
	if grant == null or grant.kind != ProfileGrant.Kind.VICTORY_CONTEXT:
		return {}
	var applied := grant.application()
	var frontier := applied.frontier
	if (claim.id != applied.id or claim.digest != applied.record().sha256_text()
			or saved["image"] != frontier.image or saved["tick"] != frontier.tick or saved["epoch"] != frontier.epoch):
		return {}
	var fields: Array = bytes_to_var(frontier.image)
	return fields[3]


static func shared_context_frontier(run: String, record: PackedByteArray) -> ProfileMutation.Frontier:
	if not ProfileGrant.valid_field(run) or record.is_empty() or record.size() > ProfileGrant.MAX_BODY:
		return null
	var fields: Variant = bytes_to_var(record)
	if (not fields is Array or fields.size() != 4 or not fields[0] is int or fields[0] != SHARED_CONTEXT_VERSION
			or not fields[1] is int or fields[1] < 2 or not fields[2] is int or fields[2] > RunAuthority.MAX_TICK
			or not fields[3] is Dictionary or not _valid_shared_context(fields[3], fields[2])):
		return null
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = guest_context_id(run)
	frontier.epoch = fields[1]
	frontier.tick = fields[2]
	frontier.image = record
	return frontier


static func _valid_shared_context(context: Dictionary, tick: int) -> bool:
	var seats: Variant = context.get("party_size")
	if (context.size() != 12 or not context.get("role") is int or context.get("role") != RunSetup.Role.HOST
			or not seats is int or seats < 2 or seats > RunSetup.MAX_SEATS
			or not _valid_context_fields(context, tick) or context["level"] < 1
			or context["challenge"].is_empty() or context["hero"].is_empty() or context["weapon"].is_empty()):
		return false
	var powers: Dictionary[StringName, bool] = {}
	for power: Variant in context["powers"]:
		if power[0].is_empty() or power[1] <= 0 or powers.has(power[0]):
			return false
		powers[power[0]] = true
	for bonuses: Dictionary in [context["upgrades"], context["overflow"]]:
		for stat: Variant in bonuses:
			if bonuses[stat] <= 0:
				return false
	return true


static func victory_page(profile: ProfileStore, before_generation: int = 0) -> Dictionary:
	var records: Array[Dictionary] = []
	var older := 0
	if profile != null:
		var rows := profile.frontier_keys(RECEIPT_PREFIX, before_generation, RECORDS_PER_PAGE + 1, GUEST_CONTEXT_PREFIX)
		if rows.size() > RECORDS_PER_PAGE:
			older = rows[RECORDS_PER_PAGE - 1]["generation"]
		for index: int in mini(rows.size(), RECORDS_PER_PAGE):
			var key: String = rows[index]["run_id"]
			var context := (_signed_guest_context(profile, key) if key.begins_with(GUEST_CONTEXT_PREFIX)
				else _terminal_context(profile, key, [SOLO_CONTEXT_FRONTIER, SHARED_CONTEXT_FRONTIER]))
			if not context.is_empty():
				records.append(context)
	return {"records": records, "older": older}


## Read a settled solo build from the original confirmed terminal projection.
static func solo_victory_context(profile: ProfileStore, run: String) -> Dictionary:
	return _terminal_context(profile, run, [SOLO_CONTEXT_FRONTIER])


## Recognize the original settled achievement even on profiles that predate final build records.
static func foundational_challenges_available(profile: ProfileStore) -> bool:
	if profile == null:
		return false
	var before := 0
	while true:
		var rows := profile.frontier_keys(RECEIPT_PREFIX, before, VICTORY_SEARCH_BATCH, GUEST_CONTEXT_PREFIX)
		for row: Dictionary in rows:
			var key: String = row["run_id"]
			if key.begins_with(GUEST_CONTEXT_PREFIX):
				if not _signed_guest_context(profile, key).is_empty():
					return true
			elif not _terminal_record(profile, key).is_empty():
				return true
		if rows.size() < VICTORY_SEARCH_BATCH:
			break
		before = rows.back()["generation"]
	return _has_historical_guest_victory(profile)


static func _has_historical_guest_victory(profile: ProfileStore) -> bool:
	var before := 0
	while true:
		var rows := profile.grant_binding_keys(before, VICTORY_SEARCH_BATCH)
		for row: Dictionary in rows:
			var receipt := profile.lookup(row["operation"])
			var binding := receipt.grant_binding
			if binding == null or binding.recipient != profile.identity():
				continue
			var victory := receipt_id(binding.run)
			if (_historic_currency_application(profile, binding, victory, COMMON)
					and _historic_currency_application(profile, binding, victory, RARE)):
				return true
		if rows.size() < VICTORY_SEARCH_BATCH:
			break
		before = rows.back()["generation"]
	return false


static func _historic_currency_application(profile: ProfileStore, binding: ProfileGrant.Binding,
		victory: String, account: String) -> bool:
	var operation := ProfileGrant.application_id(binding, victory, ProfileGrant.Kind.CURRENCY, account)
	var receipt := profile.lookup(operation)
	var claim := profile.sole_committed_claim(receipt)
	return claim.begins_with("grant-body/") and ProfileMutation.valid_digest(claim.trim_prefix("grant-body/"))


static func _terminal_record(profile: ProfileStore, run: String) -> Array:
	if profile == null or not ProfileMutation.valid_id(run):
		return []
	var saved := profile.verified_frontier(run)
	var operation := receipt_id(run)
	if saved.get("operation") != operation:
		return []
	var claim := profile.lookup_claim(operation)
	if claim.status != ProfileStore.CommitResult.COMMITTED or claim.id != operation:
		return []
	var terminal: Variant = bytes_to_var(saved["image"])
	if (terminal is Array and terminal.size() == 4 and terminal[0] == RECEIPT_PREFIX
			and terminal[1] == COMBINED_FRONTIER and terminal[2] is PackedByteArray):
		terminal = bytes_to_var(terminal[2])
	if (not terminal is Array or terminal.size() not in [9, 10] or terminal[0] != RECEIPT_PREFIX
			or not terminal[1] is int or terminal[2] != run or terminal[5] != saved["epoch"] or terminal[6] != saved["tick"]
			or not terminal[7] is StringName or terminal[7].is_empty() or not terminal[8] is int or terminal[8] < 1):
		return []
	if terminal[1] == 1 and terminal.size() == 9:
		return terminal
	if terminal[1] in [SOLO_CONTEXT_FRONTIER, SHARED_CONTEXT_FRONTIER] and terminal.size() == 10 and terminal[9] is Dictionary:
		return terminal
	return []


static func _terminal_context(profile: ProfileStore, run: String, versions: Array[int]) -> Dictionary:
	var terminal := _terminal_record(profile, run)
	if terminal.is_empty() or terminal[1] not in versions:
		return {}
	var context: Dictionary = terminal[9]
	if terminal[1] == SHARED_CONTEXT_FRONTIER:
		return context if _valid_shared_context(context, terminal[6]) else {}
	return context if (context.get("role") == RunSetup.Role.SOLO and context.get("party_size") == 1
		and _valid_context_fields(context, terminal[6])) else {}


static func _valid_context_fields(context: Dictionary, tick: int) -> bool:
	var world_ticks: Variant = context.get("world_ticks")
	var arena_ticks: Variant = context.get("arena_ticks")
	if (not world_ticks is int or world_ticks <= 0 or world_ticks > tick
			or not arena_ticks is int or arena_ticks != tick - world_ticks
			or not context.get("challenge") is StringName or not context.get("level") is int
			or not context.get("hero") is StringName or not context.get("weapon") is StringName
			or not context.get("runes") is Array or context["runes"].size() != RunPreparation.RUNE_SLOTS
			or not context.get("powers") is Array or context["powers"].size() > RunRewardQueue.POWER_SLOTS
			or not context.get("upgrades") is Dictionary or not context.get("overflow") is Dictionary):
		return false
	for rune: Variant in context["runes"]:
		if not rune is StringName:
			return false
	for power: Variant in context["powers"]:
		if (not power is Array or power.size() != 3 or not power[0] is StringName
				or not power[1] is int or not power[2] is StringName):
			return false
	for bonuses: Dictionary in [context["upgrades"], context["overflow"]]:
		for stat: Variant in bonuses:
			if not stat is StringName or not bonuses[stat] is int:
				return false
	return true


## Merge the two proofs without replacing the terminal occurrence or the
## original award envelopes. Both consumers touch the same durable cut.
static func with_discovery(victory: ProfileMutation, discovery: ProfileMutation.Frontier) -> ProfileMutation:
	var terminal := victory.frontier if victory != null else null
	if (terminal == null or discovery == null or victory.id != receipt_id(discovery.run)
			or terminal.run != discovery.run or terminal.epoch != discovery.epoch or terminal.tick != discovery.tick):
		return null
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = terminal.run
	frontier.epoch = terminal.epoch
	frontier.tick = terminal.tick
	frontier.image = var_to_bytes([RECEIPT_PREFIX, COMBINED_FRONTIER, terminal.image, discovery.image])
	var merged := ProfileMutation.new()
	merged.id = victory.id
	merged.rules = victory.rules
	merged.catalog = victory.catalog
	merged.claims.assign(victory.claims)
	merged.deltas.assign(victory.deltas)
	merged.grants.assign(victory.grants)
	merged.frontier = frontier
	return merged


static func discovery_image(image: PackedByteArray) -> PackedByteArray:
	var fields: Variant = bytes_to_var(image)
	if (fields is Array and fields.size() == 4 and fields[0] == RECEIPT_PREFIX
			and fields[1] == COMBINED_FRONTIER and fields[2] is PackedByteArray and fields[3] is PackedByteArray):
		return fields[3]
	return image
