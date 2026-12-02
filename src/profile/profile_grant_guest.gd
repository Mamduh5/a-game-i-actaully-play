class_name ProfileGrantGuest
extends RefCounted
## Route durable grants on one admitted guest socket. The caller supplies the
## trusted association between the host certificate, profile and signing key.

var _session: NativeSessionGuest
var _store: ProfileStore
var _profile: String
var _connection_id: int
var _host_certificate: PackedByteArray
var _host_signer: CryptoKey
var _signer: CryptoKey
var _exchange: ProfileGrantExchange
var _dispatch: ProfileGrantExchange.Dispatch


static func create(session: NativeSessionGuest, store: ProfileStore, signer: CryptoKey,
		host_profile: String, host_certificate: PackedByteArray, host_signer: CryptoKey) -> ProfileGrantGuest:
	if (session == null or store == null or store.identity().is_empty() or signer == null or signer.is_public_only()
			or host_signer == null or not host_signer.is_public_only()
			or host_certificate.size() != NativeJoinChallenge.DIGEST_SIZE):
		return null
	var guest := ProfileGrantGuest.new()
	guest._signer = CryptoKey.new()
	guest._host_signer = CryptoKey.new()
	if (guest._signer.load_from_string(signer.save_to_string()) != OK
			or guest._host_signer.load_from_string(host_signer.save_to_string(true), true) != OK
			or ProfileGrant.fingerprint(guest._signer) == ProfileGrant.fingerprint(guest._host_signer)):
		return null
	guest._exchange = ProfileGrantExchange.new(store, guest._signer)
	guest._dispatch = guest._exchange.begin_dispatch(host_profile, guest._host_signer)
	if guest._dispatch == null:
		return null
	guest._session = session
	guest._store = store
	guest._profile = store.identity()
	guest._connection_id = store.open_connection_id()
	guest._host_certificate = host_certificate.duplicate()
	return guest


## The original run and versions arrive through the application run setup.
func retain_original(run: String, rules: String, catalog: String) -> ProfileStore.Receipt:
	var binding: ProfileGrant.Binding
	if _current():
		binding = ProfileGrant.Binding.new()
		binding.run = run
		binding.rules = rules
		binding.catalog = catalog
		binding.recipient = _profile
		binding.issuer = _host_signer
		binding.recipient_key = _signer
	return ProfileGrantSettlement.retain_original_binding(_store, binding, _signer)


## Pass only frames delivered by pumping the owned native guest socket.
func receive(frame: NativeSessionFrame) -> ProfileGrantExchange.Result:
	if not _current() or not _session.controls_frame(frame) or not ProfileGrantExchange.recognizes(frame):
		return null
	return _exchange.receive(frame)


## The application shares the reliable sequence with its other messages.
func poll(now_msec: int, send: Callable) -> Error:
	if not _current():
		return ERR_UNAUTHORIZED
	if not send.is_valid():
		return ERR_INVALID_PARAMETER
	return _dispatch.poll(now_msec, _send_if_current.bind(send))


func _send_if_current(payload: PackedByteArray, send: Callable) -> Error:
	if not _current():
		return ERR_UNAUTHORIZED
	var result: Error = send.call(payload)
	return result


func _current() -> bool:
	return (_store != null and _store.open_connection_id() == _connection_id
		and _session.admitted_to(_host_certificate))
