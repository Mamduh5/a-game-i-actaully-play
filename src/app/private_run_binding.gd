class_name PrivateRunBinding
extends RefCounted
## Retains the original award bindings before either side enters a shared run.

enum Stage { OFFER = 1, ACK = 2 }

var run_id: StringName:
	get: return _run_id

var _entry: PrivateCooperativeEntry
var _profile: ProfileStore
var _run_id: StringName
var _signer: CryptoKey
var _local: ProfileGrant.Binding
var _remote: ProfileGrant.Binding
var _connection: int
var _host: ProfileGrantHost
var _guest: ProfileGrantGuest
var _retained := false
var _acknowledged := false
var _opening: SharedStarterOpening
var _frozen_host: RunPreparation
var _frozen_guest: RunPreparation
var _guest_offer: PackedByteArray
var _guest_ready := false


static func host(entry: PrivateCooperativeEntry, profile: ProfileStore, local: ProfileLocalIdentity,
		fingerprint: String, rules: StringName, catalog: StringName) -> PrivateRunBinding:
	var pair := _peer(entry, profile, local, fingerprint)
	var socket := entry.host_socket() if pair != null else null
	if socket == null:
		return null
	var result := _prepare(entry, profile, local.signing_key(), rules, catalog)
	if result == null:
		return null
	result._connection = entry.guest_connection
	result._host = ProfileGrantHost.create(socket, profile, result._signer)
	if (result._host == null or not result._host.pair_profile(pair.peer_profile, pair.public_key)
			or not result._host.attach(result._connection)):
		return null
	result._local = result._binding(rules, catalog, profile.identity(), result._signer, result._signer)
	result._remote = result._binding(rules, catalog, pair.peer_profile, result._signer, pair.public_key)
	return result


static func reopen_host(entry: PrivateCooperativeEntry, profile: ProfileStore, local: ProfileLocalIdentity,
		fingerprint: String, rules: StringName, catalog: StringName) -> PrivateRunBinding:
	var binding := host(entry, profile, local, fingerprint, rules, catalog)
	if binding == null:
		return null
	var run := String(binding.run_id)
	var own := profile.grant_binding(run, binding._local.recipient)
	var guest_binding := profile.grant_binding(run, binding._remote.recipient)
	if (own == null or guest_binding == null or own.fields() != binding._local.fields()
			or guest_binding.fields() != binding._remote.fields()):
		return null
	binding._retained = true
	binding._acknowledged = true
	return binding


static func guest(entry: PrivateCooperativeEntry, profile: ProfileStore, local: ProfileLocalIdentity,
		fingerprint: String, rules: StringName, catalog: StringName) -> PrivateRunBinding:
	var pair := _peer(entry, profile, local, fingerprint)
	var socket := entry.guest_socket() if pair != null else null
	if socket == null or not socket.admitted_to(pair.host_pin.issuer):
		return null
	var result := _prepare(entry, profile, local.signing_key(), rules, catalog)
	if result == null:
		return null
	result._guest = ProfileGrantGuest.create(socket, profile, result._signer,
		pair.peer_profile, pair.host_pin.issuer, pair.public_key)
	if result._guest == null:
		return null
	result._remote = result._binding(rules, catalog, profile.identity(), pair.public_key, result._signer)
	return result


## The caller can retry a refusal or resend the exact retained offer.
func host_offer() -> PackedByteArray:
	if _host == null or not _current() or _acknowledged:
		return PackedByteArray()
	if not _retained:
		var local := ProfileGrantSettlement.retain_original_binding(_profile, _local, _signer)
		if not _matches(local, _local):
			return PackedByteArray()
		var remote := _host.retain_original(_connection, _remote.run, _remote.rules, _remote.catalog)
		if not _matches(remote, _remote):
			return PackedByteArray()
		_retained = true
	return _packet(Stage.OFFER)


## A confirmed original binding supplies the authenticated guest's acknowledgement.
func receive_offer(frame: NativeSessionFrame) -> PackedByteArray:
	if not matches_offer(frame):
		return PackedByteArray()
	if not _retained:
		var receipt := _guest.retain_original(_remote.run, _remote.rules, _remote.catalog)
		if not _matches(receipt, _remote):
			return PackedByteArray()
		_retained = true
	return _packet(Stage.ACK)


func matches_offer(frame: NativeSessionFrame) -> bool:
	return (_guest != null and _current() and _entry.guest_socket().controls_frame(frame)
		and _is_packet(frame, Stage.OFFER))


func receive_acknowledgement(command: NativeSessionHost.Command) -> bool:
	if (_host == null or not _current() or not _retained or command == null or command.connection != _connection
			or not _entry.host_socket().controls_command(command) or not _is_packet(command.frame, Stage.ACK)):
		return false
	_acknowledged = true
	return true


func host_grants() -> ProfileGrantHost:
	return _host if _acknowledged and _current() else null


func guest_grants() -> ProfileGrantGuest:
	return _guest if _retained and _current() else null


func confirm_interruption(epoch: int, tick: int) -> bool:
	return (_host != null and _acknowledged and _entry.owns_profile(_profile)
		and SharedRunInterruption.confirm(_profile, String(_run_id), _signer, _entry.generation, epoch, tick))


func retain_parked_admission(suffix: SharedAdmissionSuffix, world_digest: String,
		publications: PackedByteArray, rewards: PackedByteArray, combatants: String, return_deadline: Array) -> bool:
	if _host == null or not _acknowledged or not _entry.owns_profile(_profile) or suffix == null:
		return false
	var frontier := suffix.parked_frontier(_run_id, _entry.generation, world_digest, publications, rewards, combatants,
		_entry.parked_guest_verifier(), _entry.parked_host_endpoint(), return_deadline)
	if frontier == null:
		return false
	var mutation := ProfileMutation.new()
	mutation.id = frontier.run
	mutation.rules = _local.rules
	mutation.catalog = _local.catalog
	mutation.claims.append(mutation.id)
	mutation.claims.append(SharedAdmissionSuffix.publication_seal_claim(mutation.id))
	mutation.frontier = frontier
	var receipt := _profile.commit_confirmed(mutation)
	return receipt.status in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]


## Retire a retained cut before the host changes credential custody or publishes a new baseline.
func confirm_recovery_publication(epoch: int, tick: int) -> bool:
	if _host == null or not _acknowledged or not _entry.owns_profile(_profile):
		return false
	var parked := SharedAdmissionSuffix.parked_operation(_run_id, _entry.generation, epoch, tick)
	return SharedAdmissionSuffix.confirm_republication(_profile, parked, _local.rules, _local.catalog)


func ready_host_preparation(preparation: RunPreparation) -> bool:
	if (host_grants() == null or _frozen_host != null or preparation == null
			or String(preparation.catalog_revision) != _local.catalog):
		return false
	_frozen_host = preparation
	return true


func guest_preparation_packet(preparation: RunPreparation) -> PackedByteArray:
	if (guest_grants() == null or preparation == null
			or String(preparation.catalog_revision) != _remote.catalog):
		return PackedByteArray()
	var offer := SharedPreparationFrame.offer(preparation, _binding_digest())
	if offer.is_empty() or (not _guest_offer.is_empty() and offer != _guest_offer):
		return PackedByteArray()
	_guest_offer = offer
	return ReplicationMessage.pack(ReplicationMessage.Kind.RUN_PREPARATION, _guest_offer)


func accept_guest_preparation(command: NativeSessionHost.Command, catalog: DefinitionCatalog) -> PackedByteArray:
	if (host_grants() == null or catalog == null or String(catalog.revision) != _remote.catalog
			or command == null or command.connection != _connection or command.seat != PrivateCooperativeEntry.GUEST_SEAT
			or not _entry.host_socket().controls_command(command)):
		return PackedByteArray()
	var wire := ReplicationMessage.read(command.frame)
	if (wire == null or wire.kind != ReplicationMessage.Kind.RUN_PREPARATION
			or (not _guest_offer.is_empty() and wire.body != _guest_offer)):
		return PackedByteArray()
	var digest := _binding_digest()
	if _frozen_guest == null:
		var preparation := SharedPreparationFrame.read_offer(wire.body, digest, catalog)
		if preparation == null:
			return PackedByteArray()
		_frozen_guest = preparation
		_guest_offer = wire.body
	var receipt := SharedPreparationFrame.acknowledgement(_guest_offer, digest)
	return ReplicationMessage.pack(ReplicationMessage.Kind.RUN_PREPARATION, receipt)


func confirm_guest_preparation(frame: NativeSessionFrame) -> bool:
	if guest_grants() == null or _guest_offer.is_empty() or not _entry.guest_socket().controls_frame(frame):
		return false
	var wire := ReplicationMessage.read(frame)
	if (wire == null or wire.kind != ReplicationMessage.Kind.RUN_PREPARATION
			or wire.body != SharedPreparationFrame.acknowledgement(_guest_offer, _binding_digest())):
		return false
	_guest_ready = true
	return true


func peer_preparation_ready() -> bool:
	return _frozen_guest != null and host_grants() != null


func local_preparation_ready() -> bool:
	return _current() and (_frozen_host != null if _host != null else _guest_ready)


func prepare_ready_starter() -> SharedStarterOpening:
	return prepare_shared_starter(_frozen_host, _frozen_guest)


## Both preparations have already been validated for their respective profiles.
func prepare_shared_starter(host: RunPreparation, guest: RunPreparation) -> SharedStarterOpening:
	if (_opening != null or host_grants() == null or host == null or guest == null
			or String(host.catalog_revision) != _local.catalog or String(guest.catalog_revision) != _remote.catalog):
		return null
	var setup := RunSetup.new()
	setup.role = RunSetup.Role.HOST
	setup.run_id = _run_id
	setup.authority_id = SharedStarterOpening.HOST
	setup.epoch = 1
	setup.seed = _entry.run.decode_s64(0)
	setup.rules_revision = StringName(_local.rules)
	setup.catalog_revision = StringName(_local.catalog)
	setup.challenge_id = &"normal"
	setup.initial_realms = {SharedStarterOpening.HOST: SharedStarterOpening.REGION,
		SharedStarterOpening.GUEST: SharedStarterOpening.REGION}
	var account := StarterEncounter.COMMON_CURRENCY
	var accounts: Dictionary[StringName, OrdinaryCurrency] = {
		SharedStarterOpening.HOST: OrdinaryCurrency.begin(_profile, _local, _signer, account),
		SharedStarterOpening.GUEST: OrdinaryCurrency.begin(_profile, _remote, _signer, account),
	}
	var discoveries := SharedStarterDiscoveries.create(_profile, _signer, host.catalog, _local, _remote)
	if discoveries == null:
		return null
	_opening = SharedStarterOpening.assemble(_profile, setup, host, guest, accounts, _current, discoveries)
	return _opening


func owns_reward_authority(encounter: StarterEncounter) -> bool:
	return _opening != null and host_grants() != null and _opening.owns_encounter(encounter)


func attach_restored_opening(room: SharedStarterOpening.ParkedRoom) -> bool:
	if (_opening != null or room == null or room._restored == null or host_grants() == null
			or room._run != _run_id or room._profile != _profile or room._binding.fields() != _remote.fields()):
		return false
	_opening = room._restored
	_opening._connection_current = _current
	return true


func owns_reward_command(command: NativeSessionHost.Command) -> bool:
	return (host_grants() != null and command != null and command.connection == _connection
		and command.seat == PrivateCooperativeEntry.GUEST_SEAT and _entry.host_socket().controls_command(command))


func owns_reward_frame(frame: NativeSessionFrame) -> bool:
	return guest_grants() != null and _entry.guest_socket().controls_frame(frame)


## Only a fresh admission for the original paired signer can rebind the live run.
func restore_live_link(local: ProfileLocalIdentity, fingerprint: String) -> bool:
	var pair := _peer(_entry, _profile, local, fingerprint)
	if pair == null or not _retained:
		return false
	if _host != null:
		var connection := _entry.guest_connection
		var key := _entry.host_socket().authenticated_public_key(connection)
		if (not _acknowledged or connection <= _connection or key == null
				or ProfileGrant.fingerprint(key) != ProfileGrant.fingerprint(_remote.recipient_key)
				or not _host.attach(connection) or _host.paired_profile(connection) != _remote.recipient):
			return false
		_connection = connection
		return true
	var socket := _entry.guest_socket()
	if (not socket.admitted_to(pair.host_pin.issuer)
			or ProfileGrant.fingerprint(pair.public_key) != ProfileGrant.fingerprint(_remote.issuer)):
		return false
	var replacement := ProfileGrantGuest.create(socket, _profile, _signer, pair.peer_profile,
		pair.host_pin.issuer, pair.public_key)
	if replacement == null:
		return false
	_guest = replacement
	return true


func _current() -> bool:
	return (_entry.ready() and _entry.owns_profile(_profile)
		and (_host == null or _entry.guest_connection == _connection))


func _packet(stage: Stage) -> PackedByteArray:
	return ReplicationMessage.pack(ReplicationMessage.Kind.RUN_BINDING, PackedByteArray([stage]) + _binding_digest())


func _binding_digest() -> PackedByteArray:
	return ProfileMutation.retain_binding(_remote).record().sha256_buffer()


func _is_packet(frame: NativeSessionFrame, stage: Stage) -> bool:
	return frame.kind == NativeSessionFrame.Kind.RELIABLE and frame.payload == _packet(stage)


static func _peer(entry: PrivateCooperativeEntry, profile: ProfileStore, local: ProfileLocalIdentity,
		fingerprint: String) -> ProfilePeerPairing:
	if entry == null or not entry.ready() or not entry.owns_pairing(profile, local, fingerprint):
		return null
	return ProfilePeerPairing.reopen(profile, local, fingerprint)


static func _prepare(entry: PrivateCooperativeEntry, profile: ProfileStore, signer: CryptoKey,
		rules: StringName, catalog: StringName) -> PrivateRunBinding:
	if not ProfileGrant.valid_field(String(rules)) or not ProfileGrant.valid_field(String(catalog)):
		return null
	var result := PrivateRunBinding.new()
	result._run_id = StringName(SharedStarterOpening.RUN_PREFIX + entry.run.hex_encode())
	result._entry = entry
	result._profile = profile
	result._signer = signer
	return result


func _binding(rules: StringName, catalog: StringName, recipient: String,
		issuer: CryptoKey, recipient_key: CryptoKey) -> ProfileGrant.Binding:
	var result := ProfileGrant.Binding.new()
	result.run = String(_run_id)
	result.rules = String(rules)
	result.catalog = String(catalog)
	result.recipient = recipient
	result.issuer = issuer
	result.recipient_key = recipient_key
	return result


static func _matches(receipt: ProfileStore.Receipt, binding: ProfileGrant.Binding) -> bool:
	var expected := ProfileMutation.retain_binding(binding)
	return (receipt != null and receipt.status in [ProfileStore.CommitResult.COMMITTED, ProfileStore.CommitResult.DUPLICATE]
		and receipt.id == expected.id and receipt.digest == expected.record().sha256_text())
