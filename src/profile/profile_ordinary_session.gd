class_name ProfileOrdinarySession
extends RefCounted
## An issuer activity can leave an unknown amount of volatile ordinary earnings.
## One pair of ledger markers covers the activity without recording each accrual.

enum ReopenStatus { UNAVAILABLE, CLEAR, POSSIBLE_EXPOSURE }

const Commit := ProfileStore.CommitResult
const OPENING_CLAIM_PREFIX := "ordinary-opening/"

var _profile: ProfileStore
var _identity: String
var _opening_claim: String
var _start: ProfileMutation
var _finish: ProfileMutation
var _open := false


static func reopen_status(profile: ProfileStore) -> ReopenStatus:
	if profile == null:
		return ReopenStatus.UNAVAILABLE
	var latest := profile.latest_ordinary_session()
	if latest.status == Commit.MISSING:
		return ReopenStatus.CLEAR
	if latest.status == Commit.COMMITTED:
		if latest.id.ends_with("/open"):
			return ReopenStatus.POSSIBLE_EXPOSURE
		if latest.id.ends_with("/settled"):
			return ReopenStatus.CLEAR
	return ReopenStatus.UNAVAILABLE


static func prepare(profile: ProfileStore, run: String, rules: String, catalog: String,
		opening: ProfileMutation.Frontier = null, retain_opening: bool = false) -> ProfileOrdinarySession:
	if (profile == null or not ProfileMutation.valid_id(run)
			or not ProfileMutation.valid_id(rules) or not ProfileMutation.valid_id(catalog)):
		return null
	if (opening != null and (opening.run != run or opening.epoch <= 0 or opening.tick != 0
			or opening.image.is_empty() or opening.image.size() > ProfileMutation.MAX_BYTES)):
		return null
	if retain_opening and (opening == null or opening.image.size() > ProfileMutation.MAX_OCCURRENCE_BYTES):
		return null
	# Later authority commits can replace the frontier projection. The original
	# opening claim still owns the run and fences both entry signatures.
	var opening_claim := OPENING_CLAIM_PREFIX + run.sha256_text()
	if profile.lookup_claim(opening_claim).status != Commit.MISSING:
		return null
	var previous := profile.frontier(run)
	var operation: String = previous.get("operation", "")
	if (not previous.is_empty() and (opening != null
			or is_opening_operation(operation, profile.identity(), run, rules, catalog))):
		return null
	var head := profile.checkpoint()
	if head.is_empty() or head.generation == Quantity.INT_MAX:
		return null
	var session_number: int = head.generation + 1
	var scope := _scope_digest(profile.identity(), run, rules, catalog)
	var attempt := ""
	if opening != null:
		var nonce := Crypto.new().generate_random_bytes(16)
		if nonce.size() != 16:
			return null
		attempt = nonce.hex_encode() + "/"
	var id := ProfileStore.ORDINARY_SESSION_PREFIX + "%019d/%s%s" % [session_number, attempt, scope]
	var session := ProfileOrdinarySession.new()
	session._profile = profile
	session._identity = profile.identity()
	session._opening_claim = opening_claim
	session._start = _marker(id + "/open", rules, catalog)
	if opening != null:
		var retained := ProfileMutation.Frontier.new()
		retained.run = opening.run
		retained.epoch = opening.epoch
		retained.image = opening.image.duplicate()
		session._start.frontier = retained
		# The receipt belongs to this attempt. The claim arbitrates all attempts for the run.
		session._start.claims.append(opening_claim)
		if retain_opening:
			session._start.durable_occurrence = retained.image
	session._finish = _marker(id + "/settled", rules, catalog)
	return session


## Restore the owner of an exact confirmed opening without writing a second activity marker.
static func reopen_confirmed(profile: ProfileStore, opening: ProfileMutation.Frontier,
		rules: String, catalog: String) -> ProfileOrdinarySession:
	if opening == null or opening.tick != 0:
		return null
	var saved := original_opening(profile, opening.run, rules, catalog, opening.epoch)
	if saved.is_empty() or saved.get("image") != opening.image:
		return null
	var active := profile.latest_ordinary_session()
	if active.status != Commit.COMMITTED or active.id != saved.get("operation"):
		return null
	var start := _marker(active.id, rules, catalog)
	var finish := _marker(active.id.trim_suffix("/open") + "/settled", rules, catalog)
	var claim := OPENING_CLAIM_PREFIX + opening.run.sha256_text()
	start.claims.append(claim)
	start.frontier = opening
	if not profile.committed_occurrence(active).is_empty():
		start.durable_occurrence = opening.image
	if start.record().sha256_text() != active.digest or profile.lookup(finish.id).status != Commit.MISSING:
		return null
	var session := ProfileOrdinarySession.new()
	session._profile = profile
	session._identity = profile.identity()
	session._opening_claim = claim
	session._start = start
	session._finish = finish
	session._open = true
	return session


## Read the original receipt independently of the latest run projection.
static func original_opening(profile: ProfileStore, run: String, rules: String,
		catalog: String, epoch: int) -> Dictionary:
	if profile == null or not ProfileMutation.valid_id(run) or epoch <= 0:
		return {}
	var claim := OPENING_CLAIM_PREFIX + run.sha256_text()
	var receipt := profile.lookup_claim(claim)
	if (receipt.status != Commit.COMMITTED or not is_opening_operation(receipt.id, profile.identity(), run, rules, catalog)
			or profile.sole_committed_claim(receipt) != claim):
		return {}
	var retained := profile.committed_occurrence(receipt)
	if retained.is_empty():
		# Historical receipts have only the digest. The original projection is
		# usable for as long as it is still the exact opening operation.
		var saved := profile.verified_frontier(run)
		return saved if saved.get("operation") == receipt.id and saved.get("tick") == 0 and saved.get("epoch") == epoch else {}
	var image: PackedByteArray = retained["bytes"]
	if retained["frontier"] != [run, str(epoch), "0", ProfileMutation.sha256(image)]:
		return {}
	return {"image": image, "operation": receipt.id, "epoch": epoch, "tick": 0}


static func is_opening_operation(operation: String, profile: String, run: String, rules: String, catalog: String) -> bool:
	return (operation.begins_with(ProfileStore.ORDINARY_SESSION_PREFIX)
		and operation.ends_with("/" + _scope_digest(profile, run, rules, catalog) + "/open"))


static func _scope_digest(profile: String, run: String, rules: String, catalog: String) -> String:
	return JSON.stringify([profile, run, rules, catalog]).sha256_text()


func uses(profile: ProfileStore) -> bool:
	return profile != null and profile == _profile and profile.identity() == _identity


func matches_opening(opening: ProfileMutation.Frontier) -> bool:
	var retained := _start.frontier
	if opening == null or retained == null:
		return opening == retained
	return (opening.run == retained.run and opening.epoch == retained.epoch and opening.tick == retained.tick
		and opening.image == retained.image)


func tracks(earnings: OrdinaryCurrency) -> bool:
	return earnings.issued_by(_profile)


func is_open() -> bool:
	return _open and uses(_profile)


func open() -> bool:
	if not uses(_profile):
		return false
	if _open:
		return true
	if _start.frontier == null:
		# Legacy starts carry no claim in their mutation. The exclusive store
		# can hide claim reads while this exact operation is unresolved.
		var claim := _profile.lookup_claim(_opening_claim)
		if claim.status == Commit.UNAVAILABLE:
			var receipt := _profile.lookup(_start.id)
			if receipt.status in [Commit.MISSING, Commit.COMMITTED]:
				claim = _profile.lookup_claim(_opening_claim)
		if claim.status != Commit.MISSING:
			return false
	_open = _commit(_start)
	return _open


## Call after admission is sealed and every ordinary batch is confirmed.
func settle() -> bool:
	if not uses(_profile):
		return false
	if not _open:
		# A failed start can leave an absent or uncertain opening receipt.
		# Only confirmed absence lets this exit finish without a marker.
		var opening := _profile.lookup(_start.id)
		if opening.status == Commit.MISSING:
			return true
		_open = opening.status == Commit.COMMITTED and opening.digest == _start.record().sha256_text()
		if not _open:
			return false
	# Query the closing operation first to resolve any uncertain prior close.
	var settled := _profile.lookup(_finish.id)
	if settled.status == Commit.COMMITTED:
		return settled.digest == _finish.record().sha256_text()
	if settled.status != Commit.MISSING:
		return false
	var active := _profile.lookup(_start.id)
	return (active.status == Commit.COMMITTED and active.digest == _start.record().sha256_text()
		and _commit(_finish))


func _commit(marker: ProfileMutation) -> bool:
	return _profile.commit_confirmed(marker).status in [Commit.COMMITTED, Commit.DUPLICATE]


static func _marker(id: String, rules: String, catalog: String) -> ProfileMutation:
	var marker := ProfileMutation.new()
	marker.id = id
	marker.rules = rules
	marker.catalog = catalog
	return marker
