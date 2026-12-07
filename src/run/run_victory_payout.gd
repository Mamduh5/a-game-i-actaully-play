class_name RunVictoryPayout
extends RefCounted
## Authored Legacy of Creation payment for the original initialized roster.

const COMMON := ProfileShop.COMMON
const RARE := ProfileShop.RARE
const RECEIPT_PREFIX := "creator-victory/"
const COMBINED_FRONTIER := 2

var _profile: ProfileStore
var _profile_connection: int
var _run: String
var _rules: String
var _catalog: String
var _amounts: Dictionary[String, Quantity] = {}
var _recipients: Array[OrdinaryCurrency] = []


static func prepare(profile: ProfileStore, identity: Dictionary, host: StringName,
		accounts: Dictionary[StringName, OrdinaryCurrency], common: Quantity, rare: Quantity,
		bonus_account: String, bonus: Quantity) -> RunVictoryPayout:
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
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = _run
	frontier.epoch = epoch
	frontier.tick = tick
	frontier.image = var_to_bytes([RECEIPT_PREFIX, 1, _run, _rules, _catalog, epoch, tick, creator, life])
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
