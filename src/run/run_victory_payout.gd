class_name RunVictoryPayout
extends RefCounted
## Authored Legacy of Creation payment for the original initialized roster.

const COMMON := ProfileShop.COMMON
const RARE := ProfileShop.RARE
const RECEIPT_PREFIX := "creator-victory/"
const COMBINED_FRONTIER := 2
const SOLO_CONTEXT_FRONTIER := 3
const RECORDS_PER_PAGE := 12

var _profile: ProfileStore
var _profile_connection: int
var _run: String
var _rules: String
var _catalog: String
var _amounts: Dictionary[String, Quantity] = {}
var _recipients: Array[OrdinaryCurrency] = []
var _solo_progression: PartyProgression
var _solo_identity: Dictionary
var _solo_seat: StringName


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
	if progression != null and identity["role"] == RunSetup.Role.SOLO:
		payout._solo_progression = progression
		payout._solo_identity = identity.duplicate(true)
		payout._solo_seat = host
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
		payout._recipients.append(account)
	return payout


## The owning party calls this on the held closed causal group.
func draft(creator: StringName, life: int, epoch: int, tick: int) -> ProfileMutation:
	var terminal := [RECEIPT_PREFIX, 1, _run, _rules, _catalog, epoch, tick, creator, life]
	if _solo_progression != null:
		var context := _solo_progression.solo_victory_context(_solo_identity, _solo_seat, epoch, tick)
		if context.is_empty():
			return null
		terminal[1] = SOLO_CONTEXT_FRONTIER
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
	for recipient: OrdinaryCurrency in _recipients:
		if not recipient.append_victory_currency(mutation, _amounts):
			return null
	return mutation if not mutation.record().is_empty() else null


func confirm(mutation: ProfileMutation) -> bool:
	if _profile.open_connection_id() != _profile_connection:
		return false
	var receipt := _profile.commit_confirmed(mutation)
	return receipt.status in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]


static func receipt_id(run: String) -> String:
	return RECEIPT_PREFIX + run.sha256_text()


static func solo_victory_page(profile: ProfileStore, before_generation: int = 0) -> Dictionary:
	var records: Array[Dictionary] = []
	var older := 0
	if profile != null:
		var rows := profile.frontier_keys(RECEIPT_PREFIX, before_generation, RECORDS_PER_PAGE + 1)
		if rows.size() > RECORDS_PER_PAGE:
			older = rows[RECORDS_PER_PAGE - 1]["generation"]
		for index: int in mini(rows.size(), RECORDS_PER_PAGE):
			var run: String = rows[index]["run_id"]
			var context := solo_victory_context(profile, run)
			if not context.is_empty():
				records.append(context)
	return {"records": records, "older": older}


## Read a settled solo build from the original confirmed terminal projection.
static func solo_victory_context(profile: ProfileStore, run: String) -> Dictionary:
	if profile == null or not ProfileMutation.valid_id(run):
		return {}
	var saved := profile.verified_frontier(run)
	var operation := receipt_id(run)
	if saved.get("operation") != operation:
		return {}
	var claim := profile.lookup_claim(operation)
	if claim.status != ProfileStore.CommitResult.COMMITTED or claim.id != operation:
		return {}
	var terminal: Variant = bytes_to_var(saved["image"])
	if (terminal is Array and terminal.size() == 4 and terminal[0] == RECEIPT_PREFIX
			and terminal[1] == COMBINED_FRONTIER and terminal[2] is PackedByteArray):
		terminal = bytes_to_var(terminal[2])
	if (not terminal is Array or terminal.size() != 10 or terminal[0] != RECEIPT_PREFIX
			or terminal[1] != SOLO_CONTEXT_FRONTIER or terminal[2] != run or terminal[5] != saved["epoch"]
			or terminal[6] != saved["tick"] or not terminal[9] is Dictionary):
		return {}
	var context: Dictionary = terminal[9]
	var world_ticks: Variant = context.get("world_ticks")
	var arena_ticks: Variant = context.get("arena_ticks")
	if (context.get("role") != RunSetup.Role.SOLO or context.get("party_size") != 1
			or not world_ticks is int or world_ticks <= 0 or world_ticks > saved["tick"]
			or not arena_ticks is int or arena_ticks != saved["tick"] - world_ticks
			or not context.get("challenge") is StringName or not context.get("level") is int
			or not context.get("hero") is StringName or not context.get("weapon") is StringName
			or not context.get("runes") is Array or context["runes"].size() != RunPreparation.RUNE_SLOTS
			or not context.get("powers") is Array or context["powers"].size() > RunRewardQueue.POWER_SLOTS
			or not context.get("upgrades") is Dictionary or not context.get("overflow") is Dictionary):
		return {}
	for rune: Variant in context["runes"]:
		if not rune is StringName:
			return {}
	for power: Variant in context["powers"]:
		if (not power is Array or power.size() != 3 or not power[0] is StringName
				or not power[1] is int or not power[2] is StringName):
			return {}
	for bonuses: Dictionary in [context["upgrades"], context["overflow"]]:
		for stat: Variant in bonuses:
			if not stat is StringName or not bonuses[stat] is int:
				return {}
	return context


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
