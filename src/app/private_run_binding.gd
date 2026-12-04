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
var _assembled := false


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


## Both preparations have already been validated for their respective profiles.
func prepare_shared_starter(host: RunPreparation, guest: RunPreparation) -> SharedStarterOpening:
	if (_assembled or host_grants() == null or host == null or guest == null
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
	var opening := SharedStarterOpening.assemble(_profile, setup, host, guest, accounts, _current)
	_assembled = opening != null
	return opening


func _current() -> bool:
	return (_entry.ready() and _entry.owns_profile(_profile)
		and (_host == null or _entry.guest_connection == _connection))


func _packet(stage: Stage) -> PackedByteArray:
	var digest := ProfileMutation.retain_binding(_remote).record().sha256_buffer()
	return ReplicationMessage.pack(ReplicationMessage.Kind.RUN_BINDING, PackedByteArray([stage]) + digest)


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
	result._run_id = StringName("coop-" + entry.run.hex_encode())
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
