class_name SharedAdmissionSuffix
extends RefCounted
## A bounded segment of closed host admission frames. The enclosing recovery
## record must prove the publication interval and the complete simulation cut.

const FORMAT := &"shared-admission-suffix"
const VERSION := 1
const MAX_FRAMES := 600
const PARKED_PREFIX := "parked-host-admission/"
const PUBLICATION_SEAL_PREFIX := "parked-host-publication-seal/"
const REPUBLICATION_PREFIX := "parked-host-republication/"
const PARKED_FORMAT := &"parked-host-world"
const PARKED_PUBLICATION_VERSION := 2
const PARKED_REWARD_VERSION := 3
const PARKED_COMBAT_VERSION := 4

var _source: RunAuthority
var _start_tick: int
var _start_digest: String
var _end_digest: String
var _frames: Array[Dictionary] = []
var _frame_bytes: int
var _frame_budget: int


static func begin(source: RunAuthority) -> SharedAdmissionSuffix:
	var start := _shared_checkpoint(source)
	if start.is_empty():
		return null
	var suffix := SharedAdmissionSuffix.new()
	suffix._source = source
	suffix._start_tick = start["tick"]
	suffix._start_digest = _checkpoint_digest(start)
	var header := var_to_bytes([FORMAT, VERSION, suffix._start_tick,
		suffix._start_digest, suffix._start_digest, suffix._frames])
	suffix._frame_budget = ProfileMutation.MAX_BYTES - header.size()
	return suffix


## The owner calls once after the entire causal cut closes. Keep idle frames
## because they still advance simulation and can carry retired input cursors.
func append_closed_frame() -> bool:
	if _source == null or _frames.size() >= MAX_FRAMES:
		return false
	var cut := _source.checkpoint()
	if cut.is_empty() or cut["tick"] - _start_tick != _frames.size() + 1:
		return false
	var frame := _source.closed_input_frame()
	if frame.get("tick") != cut["tick"]:
		return false
	var size := var_to_bytes(frame).size()
	if size > _frame_budget - _frame_bytes:
		return false
	_frames.append(frame)
	_frame_bytes += size
	_end_digest = _checkpoint_digest(cut)
	return true


func image() -> PackedByteArray:
	if _frames.is_empty():
		return PackedByteArray()
	return var_to_bytes([FORMAT, VERSION, _start_tick, _start_digest, _end_digest, _frames])


## Retain only a segment that ends at the actual parked authority cut.
func parked_frontier(run: StringName, generation: int, world_digest: String = "",
		publications: PackedByteArray = PackedByteArray(),
		rewards: PackedByteArray = PackedByteArray(), combatants: String = "") -> ProfileMutation.Frontier:
	var cut := _shared_checkpoint(_source)
	if (cut.is_empty() or generation <= 0 or cut["identity"]["run"] != run
			or _frames.is_empty() or cut["tick"] != _start_tick + _frames.size()
			or _checkpoint_digest(cut) != _end_digest
			or (not combatants.is_empty() and not ProfileMutation.valid_digest(combatants))):
		return null
	var frontier := ProfileMutation.Frontier.new()
	frontier.epoch = cut.get("world_epoch", cut["identity"]["epoch"])
	frontier.tick = cut["tick"]
	frontier.run = parked_operation(run, generation, frontier.epoch, frontier.tick)
	var inputs := image()
	frontier.image = inputs
	if not world_digest.is_empty():
		if not ProfileMutation.valid_digest(world_digest):
			return null
		frontier.image = var_to_bytes([PARKED_FORMAT, VERSION, inputs, world_digest])
		if frontier.image.size() > ProfileMutation.MAX_BYTES:
			return null
		if (_start_tick == 0 and not publications.is_empty()
				and not SharedRecoveryFrame.read_opening_image(publications, frontier.epoch, frontier.tick).is_empty()):
			var extended := [PARKED_FORMAT, PARKED_PUBLICATION_VERSION, inputs, world_digest, publications]
			if SharedRewardWire.published_through(rewards, frontier.epoch, frontier.tick) != null:
				extended[1] = PARKED_REWARD_VERSION
				extended.append(rewards)
			var proof := var_to_bytes(extended)
			if proof.size() > ProfileMutation.MAX_BYTES and extended.size() == 6:
				proof = var_to_bytes([PARKED_FORMAT, PARKED_PUBLICATION_VERSION, inputs, world_digest, publications])
			if proof.size() <= ProfileMutation.MAX_BYTES:
				frontier.image = proof
			if extended.size() == 6 and not combatants.is_empty():
				extended[1] = PARKED_COMBAT_VERSION
				extended.append(combatants)
				var combat_proof := var_to_bytes(extended)
				if combat_proof.size() <= ProfileMutation.MAX_BYTES:
					frontier.image = combat_proof
	return frontier


static func parked_operation(run: StringName, generation: int, epoch: int, tick: int) -> String:
	return PARKED_PREFIX + "%s/%d/%d/%d" % [String(run).sha256_text(), generation, epoch, tick]


static func republication_operation(parked: String) -> String:
	return REPUBLICATION_PREFIX + parked.sha256_text()


static func publication_seal_claim(parked: String) -> String:
	return PUBLICATION_SEAL_PREFIX + parked.sha256_text()


## The exact parked proof remains available for audit after live publication resumes.
static func parked_publication_interval_closed(profile: ProfileStore, run: StringName,
		generation: int, epoch: int, tick: int) -> bool:
	var saved := read_parked(profile, run, generation, epoch, tick)
	if saved.is_empty():
		return false
	var seal := profile.lookup_claim(publication_seal_claim(saved["operation"]))
	if seal.status != ProfileStore.CommitResult.COMMITTED or seal.id != saved["operation"]:
		return false
	var fence := profile.lookup_claim(republication_operation(saved["operation"]))
	return fence.status == ProfileStore.CommitResult.MISSING


static func read_parked(profile: ProfileStore, run: StringName, generation: int, epoch: int, tick: int) -> Dictionary:
	if (profile == null or not ProfileMutation.valid_id(String(run)) or generation <= 0
			or epoch <= 0 or tick <= 0 or tick > RunAuthority.MAX_TICK):
		return {}
	var operation := parked_operation(run, generation, epoch, tick)
	var saved := profile.verified_frontier(operation)
	if saved.get("operation") != operation or saved.get("epoch") != epoch or saved.get("tick") != tick:
		return {}
	var claim := profile.lookup_claim(operation)
	return saved if claim.status == ProfileStore.CommitResult.COMMITTED and claim.id == operation else {}


static func parked_payload(saved: Dictionary) -> Dictionary:
	var bytes: Variant = saved.get("image")
	if not bytes is PackedByteArray or bytes.is_empty() or bytes.size() > ProfileMutation.MAX_BYTES:
		return {}
	var fields: Variant = bytes_to_var(bytes)
	if (fields is Array and fields.size() == 4 and fields[0] == PARKED_FORMAT and fields[1] == VERSION
			and fields[2] is PackedByteArray and fields[3] is String and ProfileMutation.valid_digest(fields[3])):
		return {"inputs": fields[2], "world": fields[3]}
	if (fields is Array and fields.size() in [5, 6, 7] and fields[0] == PARKED_FORMAT
			and fields[2] is PackedByteArray and fields[3] is String and ProfileMutation.valid_digest(fields[3])
			and fields[4] is PackedByteArray and saved.get("epoch") is int and saved.get("tick") is int):
		var publications := SharedRecoveryFrame.read_opening_image(fields[4], saved["epoch"], saved["tick"])
		if publications.is_empty():
			return {}
		var result := {"inputs": fields[2], "world": fields[3], "publications": publications}
		if fields.size() == 5 and fields[1] == PARKED_PUBLICATION_VERSION:
			return result
		if fields.size() == 7 and fields[1] == PARKED_COMBAT_VERSION:
			if not fields[6] is String or not ProfileMutation.valid_digest(fields[6]):
				return {}
			result["combatants"] = fields[6]
		elif fields.size() != 6 or fields[1] != PARKED_REWARD_VERSION:
			return {}
		if not fields[5] is PackedByteArray:
			return {}
		var rewards: Variant = SharedRewardWire.published_through(fields[5], saved["epoch"], saved["tick"])
		if rewards == null:
			return {}
		result["rewards"] = rewards
		return result
	if fields is Array and fields.size() == 6 and fields[0] == FORMAT and fields[1] == VERSION:
		return {"inputs": bytes}
	return {}


## Use an independently proved image digest and coverage boundary. Discard
## the detached authority on failure, even if some frames already ran.
static func replay(authority: RunAuthority, bytes: PackedByteArray, digest: String, through: int,
		verify_cut: Callable = Callable()) -> bool:
	var start := _shared_checkpoint(authority)
	if (start.is_empty() or through <= start["tick"] or through > RunAuthority.MAX_TICK
			or through - start["tick"] > MAX_FRAMES or bytes.is_empty()
			or bytes.size() > ProfileMutation.MAX_BYTES or not ProfileMutation.valid_digest(digest)
			or ProfileMutation.sha256(bytes) != digest):
		return false
	var fields: Variant = bytes_to_var(bytes)
	if (not fields is Array or fields.size() != 6 or fields[0] != FORMAT or fields[1] != VERSION
			or not fields[2] is int or fields[2] != start["tick"] or fields[3] != _checkpoint_digest(start)
			or not fields[4] is String or not ProfileMutation.valid_digest(fields[4])
			or not fields[5] is Array or fields[5].size() != through - start["tick"]):
		return false
	var frames: Array = fields[5]
	for index: int in frames.size():
		var frame: Variant = frames[index]
		if (not frame is Dictionary or not frame.get("tick") is int
				or frame["tick"] != start["tick"] + index + 1 or frame.get("run") != start["identity"]["run"]):
			return false
	if verify_cut.is_valid() and not verify_cut.call(start["tick"]):
		return false
	for frame: Dictionary in frames:
		if not authority.stage_recovered_inputs(frame) or not authority.close_tick():
			return false
		if verify_cut.is_valid() and not verify_cut.call(frame["tick"]):
			return false
	return _checkpoint_digest(authority.checkpoint()) == fields[4]


static func _shared_checkpoint(authority: RunAuthority) -> Dictionary:
	if authority == null:
		return {}
	var cut := authority.checkpoint()
	return cut if not cut.is_empty() and cut["identity"]["role"] == RunSetup.Role.HOST else {}


static func _checkpoint_digest(cut: Dictionary) -> String:
	return ProfileMutation.sha256(var_to_bytes(cut)) if not cut.is_empty() else ""
