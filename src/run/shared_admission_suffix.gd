class_name SharedAdmissionSuffix
extends RefCounted
## A bounded segment of closed host admission frames. The enclosing recovery
## record must prove the publication interval and the complete simulation cut.

const FORMAT := &"shared-admission-suffix"
const VERSION := 1
const COMPRESSED_VERSION := 2
const LEGACY_MAX_FRAMES := 600
const MAX_FRAMES := RunParty.COLLAPSE_TICK * 2
const FRAME_BLOCK_BYTES := 64 * 1024
const MAX_BLOCKS := 1024
const ARRAY_HEADER_BYTES := 8
const PARKED_PREFIX := "parked-host-admission/"
const PUBLICATION_SEAL_PREFIX := "parked-host-publication-seal/"
const REPUBLICATION_PREFIX := "parked-host-republication/"
const PARKED_FORMAT := &"parked-host-world"
const PARKED_PUBLICATION_VERSION := 2
const PARKED_REWARD_VERSION := 3
const PARKED_COMBAT_VERSION := 4
const PARKED_RECLAIM_VERSION := 5
const PARKED_ENDPOINT_VERSION := 6
const PARKED_TIMED_VERSION := 7

var _source: RunAuthority
var _start_tick: int
var _start_digest: String
var _end_digest: String
var _frames: Array[Dictionary] = []
var _frame_bytes := var_to_bytes(_frames).size()
var _blocks: Array[Array] = []
var _block_bytes: int
var _frame_count: int


static func begin(source: RunAuthority) -> SharedAdmissionSuffix:
	var start := _shared_checkpoint(source)
	if start.is_empty():
		return null
	var suffix := SharedAdmissionSuffix.new()
	suffix._source = source
	suffix._start_tick = start["tick"]
	suffix._start_digest = _checkpoint_digest(start)
	return suffix


## The owner calls once after the entire causal cut closes. Keep idle frames
## because they still advance simulation and can carry retired input cursors.
func append_closed_frame() -> bool:
	if _source == null or _frame_count >= MAX_FRAMES:
		return false
	var cut := _source.checkpoint()
	if cut.is_empty() or cut["tick"] - _start_tick != _frame_count + 1:
		return false
	var frame := _source.closed_input_frame()
	if frame.get("tick") != cut["tick"]:
		return false
	var size := var_to_bytes(frame).size()
	if size + ARRAY_HEADER_BYTES > FRAME_BLOCK_BYTES:
		return false
	if _frame_bytes + size > FRAME_BLOCK_BYTES and not _seal_block():
		return false
	_frames.append(frame)
	_frame_bytes += size
	_frame_count += 1
	_end_digest = _checkpoint_digest(cut)
	return true


func image() -> PackedByteArray:
	if _frame_count == 0:
		return PackedByteArray()
	if _blocks.is_empty() and _frame_count <= LEGACY_MAX_FRAMES:
		return var_to_bytes([FORMAT, VERSION, _start_tick, _start_digest, _end_digest, _frames])
	var blocks := _blocks.duplicate()
	if not _frames.is_empty():
		var tail := _pack_block()
		if tail.is_empty() or blocks.size() >= MAX_BLOCKS:
			return PackedByteArray()
		blocks.append(tail)
	var serialized := var_to_bytes([FORMAT, COMPRESSED_VERSION, _start_tick, _start_digest, _end_digest, blocks])
	return serialized if serialized.size() <= ProfileMutation.MAX_BYTES else PackedByteArray()


func _pack_block() -> Array:
	var raw := var_to_bytes(_frames)
	if raw.size() > FRAME_BLOCK_BYTES:
		return []
	var compressed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	return [raw.size(), compressed] if not compressed.is_empty() else []


func _seal_block() -> bool:
	var block := _pack_block()
	if block.is_empty() or _blocks.size() >= MAX_BLOCKS - 1:
		return false
	var bytes := var_to_bytes(block).size()
	if bytes > ProfileMutation.MAX_BYTES - _block_bytes:
		return false
	_blocks.append(block)
	_block_bytes += bytes
	_frames.clear()
	_frame_bytes = var_to_bytes(_frames).size()
	return true


## Retain only a segment that ends at the actual parked authority cut.
func parked_frontier(run: StringName, generation: int, world_digest: String = "",
		publications: PackedByteArray = PackedByteArray(),
		rewards: PackedByteArray = PackedByteArray(), combatants: String = "",
		reclaim: PackedByteArray = PackedByteArray(), endpoint: Array = [],
		return_deadline: Array = []) -> ProfileMutation.Frontier:
	var cut := _shared_checkpoint(_source)
	if (cut.is_empty() or generation <= 0 or cut["identity"]["run"] != run
			or _frame_count == 0 or cut["tick"] != _start_tick + _frame_count
			or _checkpoint_digest(cut) != _end_digest
			or (not combatants.is_empty() and not ProfileMutation.valid_digest(combatants))
			or (not endpoint.is_empty() and (reclaim.is_empty() or not _valid_endpoint(endpoint)))
			or (not return_deadline.is_empty()
				and (endpoint.is_empty() or not RecoveryElapsedClock.valid_deadline(return_deadline)))
			or (not reclaim.is_empty() and NativeAdmission.read_parked_guest_verifier(reclaim).is_empty())):
		return null
	var frontier := ProfileMutation.Frontier.new()
	frontier.epoch = cut.get("world_epoch", cut["identity"]["epoch"])
	frontier.tick = cut["tick"]
	frontier.run = parked_operation(run, generation, frontier.epoch, frontier.tick)
	var inputs := image()
	if inputs.is_empty():
		return null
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
				if not reclaim.is_empty():
					extended[1] = PARKED_RECLAIM_VERSION
					extended.append(reclaim)
					var reclaim_proof := var_to_bytes(extended)
					if reclaim_proof.size() <= ProfileMutation.MAX_BYTES:
						frontier.image = reclaim_proof
					if not endpoint.is_empty():
						extended[1] = PARKED_ENDPOINT_VERSION
						extended.append(endpoint)
						if not return_deadline.is_empty():
							extended[1] = PARKED_TIMED_VERSION
							extended.append(return_deadline)
						var endpoint_proof := var_to_bytes(extended)
						if endpoint_proof.size() <= ProfileMutation.MAX_BYTES:
							frontier.image = endpoint_proof
	return frontier


static func parked_operation(run: StringName, generation: int, epoch: int, tick: int) -> String:
	return _parked_namespace(run) + "%d/%d/%d" % [generation, epoch, tick]


static func _parked_namespace(run: StringName) -> String:
	return PARKED_PREFIX + String(run).sha256_text() + "/"


## Discover the original listener from the newest parked receipt. A newer
## incomplete or consumed interval blocks the older archived endpoints.
static func latest_parked_listener(profile: ProfileStore, run: StringName) -> Dictionary:
	if profile == null or not ProfileMutation.valid_id(String(run)):
		return {}
	var prefix := _parked_namespace(run)
	var latest := profile.latest_verified_frontier(prefix)
	var operation: String = latest.get("operation", "")
	var scope := operation.trim_prefix(prefix).split("/")
	if not operation.begins_with(prefix) or scope.size() != 3 or not scope[0].is_valid_int():
		return {}
	var generation := scope[0].to_int()
	var epoch: int = latest["epoch"]
	var tick: int = latest["tick"]
	if (operation != parked_operation(run, generation, epoch, tick)
			or not parked_publication_interval_closed(profile, run, generation, epoch, tick)):
		return {}
	var endpoint: Array = parked_payload(latest).get("endpoint", [])
	if endpoint.is_empty():
		return {}
	return {"run": run, "generation": generation, "epoch": epoch, "tick": tick, "address": endpoint[0], "port": endpoint[1]}


static func republication_operation(parked: String) -> String:
	return REPUBLICATION_PREFIX + parked.sha256_text()


static func publication_seal_claim(parked: String) -> String:
	return PUBLICATION_SEAL_PREFIX + parked.sha256_text()


## An unretained cut leaves the original live authority free to continue.
static func confirm_republication(profile: ProfileStore, parked: String, rules: String, catalog: String) -> bool:
	var previous := profile.lookup_claim(parked)
	if previous.status == ProfileStore.CommitResult.MISSING:
		return true
	if previous.status != ProfileStore.CommitResult.COMMITTED or previous.id != parked:
		return false
	var mutation := ProfileMutation.new()
	mutation.id = republication_operation(parked)
	mutation.rules = rules
	mutation.catalog = catalog
	mutation.claims.append(mutation.id)
	var receipt := profile.commit_confirmed(mutation)
	return receipt.status in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]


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
	if (fields is Array and fields.size() in [5, 6, 7, 8, 9, 10] and fields[0] == PARKED_FORMAT
			and fields[2] is PackedByteArray and fields[3] is String and ProfileMutation.valid_digest(fields[3])
			and fields[4] is PackedByteArray and saved.get("epoch") is int and saved.get("tick") is int):
		var publications := SharedRecoveryFrame.read_opening_image(fields[4], saved["epoch"], saved["tick"])
		if publications.is_empty():
			return {}
		var result := {"inputs": fields[2], "world": fields[3], "publications": publications}
		if fields.size() == 5 and fields[1] == PARKED_PUBLICATION_VERSION:
			return result
		var timed: bool = fields.size() == 10 and fields[1] == PARKED_TIMED_VERSION
		var has_endpoint: bool = timed or (fields.size() == 9 and fields[1] == PARKED_ENDPOINT_VERSION)
		var has_reclaim: bool = (fields.size() == 8 and fields[1] == PARKED_RECLAIM_VERSION) or has_endpoint
		if (fields.size() == 7 and fields[1] == PARKED_COMBAT_VERSION) or has_reclaim:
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
		if has_reclaim:
			if not fields[7] is PackedByteArray or NativeAdmission.read_parked_guest_verifier(fields[7]).is_empty():
				return {}
			result["reclaim"] = fields[7]
		if has_endpoint:
			if not _valid_endpoint(fields[8]):
				return {}
			result["endpoint"] = fields[8]
		if timed:
			if not RecoveryElapsedClock.valid_deadline(fields[9]):
				return {}
			result["return_deadline"] = fields[9]
		return result
	if fields is Array and fields.size() == 6 and fields[0] == FORMAT and fields[1] in [VERSION, COMPRESSED_VERSION]:
		return {"inputs": bytes}
	return {}


static func _valid_endpoint(fields: Variant) -> bool:
	return (fields is Array and fields.size() == 2 and fields[0] is String and fields[1] is int
		and NativeDtlsLink.private_ip(fields[0]) and fields[1] >= 1 and fields[1] <= 65535)


## Use an independently proved image digest and coverage boundary. Discard
## the detached authority on failure, even if some frames already ran.
static func replay(authority: RunAuthority, bytes: PackedByteArray, digest: String, through: int,
		verify_cut: Callable = Callable(), continuation: SharedAdmissionSuffix = null) -> bool:
	var start := _shared_checkpoint(authority)
	if (start.is_empty() or through <= start["tick"] or through > RunAuthority.MAX_TICK
			or through - start["tick"] > MAX_FRAMES or bytes.is_empty()
			or bytes.size() > ProfileMutation.MAX_BYTES or not ProfileMutation.valid_digest(digest)
			or ProfileMutation.sha256(bytes) != digest):
		return false
	var fields := read_image(bytes, through - start["tick"])
	if fields.is_empty() or fields[2] != start["tick"] or fields[3] != _checkpoint_digest(start):
		return false
	if (continuation != null and (continuation._source != authority or continuation._frame_count != 0
			or continuation._start_tick != start["tick"] or continuation._start_digest != fields[3])):
		return false
	if verify_cut.is_valid() and not verify_cut.call(start["tick"]):
		return false
	var tick: int = start["tick"]
	var run: StringName = start["identity"]["run"]
	var compressed: bool = fields[1] == COMPRESSED_VERSION
	var blocks: Array = fields[5] if compressed else [fields[5]]
	var frames: Array
	for block: Array in blocks:
		frames = read_block(block) if compressed else block
		if not _valid_frames(frames, run, tick, through):
			return false
		for frame: Dictionary in frames:
			if (not authority.stage_recovered_inputs(frame) or not authority.close_tick()
					or (verify_cut.is_valid() and not verify_cut.call(frame["tick"]))):
				return false
		tick += frames.size()
	if tick != through or _checkpoint_digest(authority.checkpoint()) != fields[4]:
		return false
	if continuation != null:
		continuation._frame_count = through - continuation._start_tick
		continuation._end_digest = fields[4]
		# Keep the verified tail open so another recovery does not consume a block.
		continuation._frames.assign(frames)
		continuation._frame_bytes = var_to_bytes(continuation._frames).size()
		if compressed:
			continuation._blocks.assign(blocks.slice(0, blocks.size() - 1))
			for block: Array in continuation._blocks:
				continuation._block_bytes += var_to_bytes(block).size()
	return true


static func read_image(bytes: PackedByteArray, frame_count: int) -> Array:
	if bytes.is_empty() or bytes.size() > ProfileMutation.MAX_BYTES or frame_count <= 0 or frame_count > MAX_FRAMES:
		return []
	var fields: Variant = bytes_to_var(bytes)
	if (not fields is Array or fields.size() != 6 or fields[0] != FORMAT or not fields[1] is int
			or not fields[2] is int or fields[2] < 0 or not fields[3] is String or not ProfileMutation.valid_digest(fields[3])
			or not fields[4] is String or not ProfileMutation.valid_digest(fields[4]) or not fields[5] is Array):
		return []
	if fields[1] == VERSION and frame_count <= LEGACY_MAX_FRAMES and fields[5].size() == frame_count:
		return fields
	if fields[1] == COMPRESSED_VERSION and _valid_blocks(fields[5], frame_count):
		return fields
	return []


static func _valid_blocks(blocks: Array, frame_count: int) -> bool:
	if blocks.is_empty() or blocks.size() > mini(MAX_BLOCKS, frame_count):
		return false
	for block: Variant in blocks:
		if not block is Array or not _valid_block(block):
			return false
	return true


static func _valid_block(block: Array) -> bool:
	return (block.size() == 2 and block[0] is int and block[0] > ARRAY_HEADER_BYTES and block[0] <= FRAME_BLOCK_BYTES
		and block[1] is PackedByteArray and not block[1].is_empty())


static func read_block(block: Array) -> Array:
	if not _valid_block(block):
		return []
	var raw: PackedByteArray = block[1].decompress(block[0], FileAccess.COMPRESSION_ZSTD)
	if raw.size() != block[0]:
		return []
	var frames: Variant = bytes_to_var(raw)
	return frames if frames is Array and var_to_bytes(frames) == raw else []


static func _valid_frames(frames: Array, run: StringName, before: int, through: int) -> bool:
	if frames.is_empty() or frames.size() > through - before:
		return false
	for index: int in frames.size():
		var frame: Variant = frames[index]
		if (not frame is Dictionary or not frame.get("tick") is int
				or frame["tick"] != before + index + 1 or frame.get("run") != run):
			return false
	return true


static func _shared_checkpoint(authority: RunAuthority) -> Dictionary:
	if authority == null:
		return {}
	var cut := authority.checkpoint()
	return cut if not cut.is_empty() and cut["identity"]["role"] == RunSetup.Role.HOST else {}


static func _checkpoint_digest(cut: Dictionary) -> String:
	return ProfileMutation.sha256(var_to_bytes(cut)) if not cut.is_empty() else ""
