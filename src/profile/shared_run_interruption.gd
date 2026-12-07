class_name SharedRunInterruption
extends RefCounted
## The original issuer's decision to end a parked shared run.

const PREFIX := "host-interruption/"
const VERSION := 1
const Commit := ProfileStore.CommitResult


## A verified original victory takes precedence over a later expiry decision.
static func confirm(profile: ProfileStore, run: String, signer: CryptoKey,
		generation: int, epoch: int, tick: int) -> bool:
	if (profile == null or not ProfileMutation.valid_id(run) or signer == null or signer.is_public_only()
			or generation <= 0 or not _valid_cut(epoch, tick)):
		return false
	var operation := _operation(run)
	var prior := profile.lookup(operation)
	if prior.status not in [Commit.COMMITTED, Commit.MISSING]:
		return false
	var original := _original_host(profile, run)
	if original.is_empty() or original["issuer"] != ProfileGrant.fingerprint(signer):
		return false
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = operation
	frontier.epoch = epoch
	frontier.tick = tick
	frontier.image = var_to_bytes([PREFIX, VERSION, run, profile.identity(), original["issuer"],
		original["opening"], generation, epoch, tick])
	var request := ProfileMutation.new()
	request.id = operation
	request.rules = original["rules"]
	request.catalog = original["catalog"]
	request.claims.append(operation)
	request.frontier = frontier
	if prior.status == Commit.COMMITTED:
		return prior.digest == request.record().sha256_text()
	var victory := RunVictoryPayout.receipt_id(run)
	var terminal := profile.lookup_claim(victory)
	if terminal.status != Commit.MISSING:
		return terminal.status == Commit.COMMITTED and terminal.id == victory
	return profile.commit_confirmed(request).status in [Commit.COMMITTED, Commit.DUPLICATE]


static func confirmed_cut(profile: ProfileStore, run: String) -> Dictionary:
	if profile == null or not ProfileMutation.valid_id(run):
		return {}
	var operation := _operation(run)
	var saved := profile.verified_frontier(operation)
	if saved.get("operation") != operation:
		return {}
	var claim := profile.lookup_claim(operation)
	if claim.status != Commit.COMMITTED or claim.id != operation:
		return {}
	var original := _original_host(profile, run)
	if original.is_empty():
		return {}
	var values: Variant = bytes_to_var(saved["image"])
	if (not values is Array or values.size() != 9
			or values.slice(0, 6) != [PREFIX, VERSION, run, profile.identity(), original["issuer"], original["opening"]]
			or not values[6] is int or values[6] <= 0 or values[7] != saved["epoch"] or values[8] != saved["tick"]
			or not _valid_cut(saved["epoch"], saved["tick"])):
		return {}
	return {"generation": values[6], "epoch": saved["epoch"], "tick": saved["tick"],
		"issuer": original["issuer"], "opening": original["opening"]}


static func _original_host(profile: ProfileStore, run: String) -> Dictionary:
	var binding := profile.grant_binding(run, profile.identity())
	if binding == null:
		return {}
	var issuer := ProfileGrant.fingerprint(binding.issuer)
	if issuer != ProfileGrant.fingerprint(binding.recipient_key):
		return {}
	var saved := ProfileOrdinarySession.original_opening(profile, run, binding.rules, binding.catalog, 1)
	if saved.is_empty():
		return {}
	var envelope: Variant = bytes_to_var(saved["image"])
	var original := [SharedStarterOpening.HOST, ProfileMutation.retain_binding(binding).record().sha256_text()]
	if (not envelope is Array or envelope.size() != 5 or envelope[0] != 1
			or not envelope[4] is Array or not envelope[4].has(original)):
		return {}
	return {"issuer": issuer, "rules": binding.rules, "catalog": binding.catalog, "opening": saved["operation"]}


static func _operation(run: String) -> String:
	return PREFIX + run.sha256_text()


static func _valid_cut(epoch: int, tick: int) -> bool:
	return epoch in [1, 2] and tick >= 0 and tick <= RunAuthority.MAX_TICK
