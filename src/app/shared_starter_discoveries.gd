class_name SharedStarterDiscoveries
extends RefCounted
## The original host turns authoritative eligibility facts into one important
## profile transaction. It never reads a peer message as an entitlement.

const FRONTIER_VERSION := 1

var _profile: ProfileStore
var _profile_connection: int
var _issuer: CryptoKey
var _catalog: DefinitionCatalog
var _host: ProfileGrant.Binding
var _guest: ProfileGrant.Binding


static func create(profile: ProfileStore, issuer: CryptoKey, catalog: DefinitionCatalog,
		host: ProfileGrant.Binding, guest: ProfileGrant.Binding) -> SharedStarterDiscoveries:
	if (profile == null or profile.open_connection_id() == 0 or issuer == null or issuer.is_public_only()
			or catalog == null or host == null or guest == null or host.run != guest.run
			or host.rules != guest.rules or host.catalog != guest.catalog or String(catalog.revision) != host.catalog
			or profile.identity() != host.recipient or host.recipient == guest.recipient):
		return null
	var retained_host := profile.grant_binding(host.run, host.recipient)
	var retained_guest := profile.grant_binding(guest.run, guest.recipient)
	var fingerprint := ProfileGrant.fingerprint(issuer)
	if (retained_host == null or retained_guest == null or fingerprint.is_empty()
			or retained_host.fields() != host.fields() or retained_guest.fields() != guest.fields()
			or ProfileGrant.fingerprint(retained_host.issuer) != fingerprint
			or ProfileGrant.fingerprint(retained_host.recipient_key) != fingerprint
			or ProfileGrant.fingerprint(retained_guest.issuer) != fingerprint):
		return null
	var result := SharedStarterDiscoveries.new()
	result._profile = profile
	result._profile_connection = profile.open_connection_id()
	result._issuer = issuer
	result._catalog = catalog
	result._host = retained_host
	result._guest = retained_guest
	return result


func matches_opening(run: String, accounts: Dictionary[StringName, OrdinaryCurrency]) -> bool:
	if not belongs_to(run):
		return false
	for seat: StringName in [SharedStarterOpening.HOST, SharedStarterOpening.GUEST]:
		var account: OrdinaryCurrency = accounts.get(seat)
		var binding := _host if seat == SharedStarterOpening.HOST else _guest
		if (account == null or not account.issued_by(_profile)
				or account.original_binding_digest() != ProfileMutation.retain_binding(binding).record().sha256_text()):
			return false
	return true


func belongs_to(run: String) -> bool:
	return _host != null and _host.run == run and _profile.open_connection_id() == _profile_connection


func confirm(epoch: int, tick: int, opening: PackedByteArray, authority: Dictionary, progression: PackedByteArray,
		closed_inputs: Array, facts: Array[Dictionary], victory: ProfileMutation = null, verify_existing := false) -> bool:
	if (_host == null or not belongs_to(_host.run) or epoch < 1 or tick < 1 or opening.is_empty() or authority.is_empty()
			or progression.is_empty() or facts.is_empty()):
		return false
	var awards: Array[ProfileGrantSettlement.Entitlement] = []
	for fact: Dictionary in facts:
		var award := _award(fact, tick)
		if award == null:
			return false
		awards.append(award)
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = _host.run
	frontier.epoch = epoch
	frontier.tick = tick
	frontier.image = var_to_bytes([FRONTIER_VERSION, ProfileMutation.sha256(opening), authority,
		progression, closed_inputs, facts])
	var receipt := ProfileGrantSettlement.issue_discovery_group(_profile, _issuer, awards, frontier, victory, verify_existing)
	return receipt.status in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]


func _award(fact: Dictionary, tick: int) -> ProfileGrantSettlement.Entitlement:
	var owner: Variant = fact.get("owner")
	if not owner is StringName or owner not in [SharedStarterOpening.HOST, SharedStarterOpening.GUEST]:
		return null
	var recipe := fact.has("recipe")
	var id: Variant = fact.get("recipe" if recipe else "discovery")
	if not id is StringName:
		return null
	var definition := _catalog.lookup(id)
	if definition == null:
		return null
	if recipe:
		var ordinal: Variant = fact.get("ordinal")
		if (fact.size() != 4 or not fact.get("tick") is int or fact["tick"] != tick
				or not ordinal is int or ordinal < 1 or ordinal > RunAuthority.MAX_TICK
				or definition.kind not in [CatalogEntry.Kind.EVOLUTION, CatalogEntry.Kind.FUSION]):
			return null
	elif (definition.kind not in ProfileProgression.PREPARATION_KINDS
			or definition.eligibility not in [CatalogEntry.Eligibility.DISCOVERY, CatalogEntry.Eligibility.OWNERSHIP]):
		return null
	var entitlement := ProfileGrantSettlement.Entitlement.new()
	entitlement.binding = _host if owner == SharedStarterOpening.HOST else _guest
	entitlement.occurrence = ("recipe/" if recipe else "mastery/") + ProfileMutation.sha256(var_to_bytes(fact))
	entitlement.kind = ProfileGrant.Kind.RECIPE if recipe else ProfileGrant.Kind.DISCOVERY
	entitlement.award = String(id)
	entitlement.amount = Quantity.from_count(1)
	return entitlement
