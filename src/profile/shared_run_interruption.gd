class_name SharedRunInterruption
extends RefCounted
## The original issuer's decision to end a shared run after loss.

enum ColdOutcome { SKIPPED, WAITING, INTERRUPTED, TERMINAL }

const PREFIX := "host-interruption/"
const VERSION := 1
const COLD_VERSION := 2
const UNPROVED_RESTART := &"unproved_restart"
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
	var request := _draft(profile, original, run, VERSION, generation, epoch, tick)
	if prior.status == Commit.COMMITTED:
		return prior.digest == request.record().sha256_text()
	var victory := RunVictoryPayout.receipt_id(run)
	var terminal := profile.lookup_claim(victory)
	if terminal.status != Commit.MISSING:
		return terminal.status == Commit.COMMITTED and terminal.id == victory
	return profile.commit_confirmed(request).status in [Commit.COMMITTED, Commit.DUPLICATE]


## Capture the original shared activity at exclusive profile open.
static func unfinished_original_run(profile: ProfileStore) -> String:
	if profile == null:
		return ""
	var receipt := profile.latest_ordinary_session()
	if receipt.status != Commit.COMMITTED or not receipt.id.ends_with("/open"):
		return ""
	var scope: Variant = profile.committed_occurrence(receipt).get("frontier")
	if not scope is Array or scope.size() != 4 or not scope[0] is String or not ProfileMutation.valid_id(scope[0]):
		return ""
	var run: String = scope[0]
	return run if _original_host(profile, run).get("opening") == receipt.id else ""


static func permits_parked_admission(profile: ProfileStore, run: String) -> bool:
	return (ProfileMutation.valid_id(run) and unfinished_original_run(profile) == run
		and profile.lookup(_operation(run)).status == Commit.MISSING
		and profile.lookup_claim(RunVictoryPayout.receipt_id(run)).status == Commit.MISSING)


## Called after reopening with the original identity when no qualified restart is available.
## The stored tick identifies the verified opening. The last published cut remains unknown.
static func confirm_unproved_restart(profile: ProfileStore, run: String, signer: CryptoKey) -> ColdOutcome:
	if profile == null or not ProfileMutation.valid_id(run) or signer == null or signer.is_public_only():
		return ColdOutcome.SKIPPED
	var operation := _operation(run)
	var prior := profile.lookup(operation)
	if prior.status not in [Commit.COMMITTED, Commit.MISSING]:
		return ColdOutcome.WAITING
	var original := _original_host(profile, run)
	if original.is_empty() or original["issuer"] != ProfileGrant.fingerprint(signer):
		return ColdOutcome.SKIPPED
	var victory := RunVictoryPayout.receipt_id(run)
	var terminal := profile.lookup_claim(victory)
	if terminal.status == Commit.COMMITTED and terminal.id == victory:
		return ColdOutcome.TERMINAL
	if terminal.status != Commit.MISSING:
		return ColdOutcome.WAITING
	if prior.status == Commit.COMMITTED:
		return ColdOutcome.INTERRUPTED if not confirmed_cut(profile, run).is_empty() else ColdOutcome.WAITING
	var opening: String = original["opening"]
	var settlement := profile.lookup(opening.trim_suffix("/open") + "/settled")
	if settlement.status == Commit.COMMITTED:
		return ColdOutcome.SKIPPED
	if settlement.status != Commit.MISSING:
		return ColdOutcome.WAITING
	var request := _draft(profile, original, run, COLD_VERSION, UNPROVED_RESTART, 1, 0)
	var receipt := profile.commit_confirmed(request)
	return (ColdOutcome.INTERRUPTED if receipt.status in [Commit.COMMITTED, Commit.DUPLICATE]
		else ColdOutcome.WAITING)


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
			or values[0] != PREFIX or values.slice(2, 6) != [run, profile.identity(), original["issuer"], original["opening"]]
			or values[7] != saved["epoch"] or values[8] != saved["tick"]
			or not _valid_cut(saved["epoch"], saved["tick"])):
		return {}
	if (values[1] == COLD_VERSION and values[6] == UNPROVED_RESTART
			and saved["epoch"] == 1 and saved["tick"] == 0):
		return {"reason": UNPROVED_RESTART, "epoch": 1, "tick": 0,
			"issuer": original["issuer"], "opening": original["opening"]}
	if values[1] != VERSION or not values[6] is int or values[6] <= 0:
		return {}
	return {"generation": values[6], "epoch": saved["epoch"], "tick": saved["tick"],
		"issuer": original["issuer"], "opening": original["opening"]}


static func _draft(profile: ProfileStore, original: Dictionary, run: String,
		version: int, generation_or_reason: Variant, epoch: int, tick: int) -> ProfileMutation:
	var operation := _operation(run)
	var frontier := ProfileMutation.Frontier.new()
	frontier.run = operation
	frontier.epoch = epoch
	frontier.tick = tick
	frontier.image = var_to_bytes([PREFIX, version, run, profile.identity(), original["issuer"],
		original["opening"], generation_or_reason, epoch, tick])
	var request := ProfileMutation.new()
	request.id = operation
	request.rules = original["rules"]
	request.catalog = original["catalog"]
	request.claims.append(operation)
	request.frontier = frontier
	return request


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
