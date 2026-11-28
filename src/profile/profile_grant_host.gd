class_name ProfileGrantHost
extends RefCounted
## Application-side grant routing for one native host and its open local profile.
## Pairings come from trusted local setup, before any peer supplies commands.

class Peer:
	var profile: String
	var key: CryptoKey
	var dispatch: ProfileGrantExchange.Dispatch

var _session: NativeSessionHost
var _store: ProfileStore
var _issuer: CryptoKey
var _profile: String
var _issuer_fingerprint: String
var _exchange: ProfileGrantExchange
var _profiles_by_key: Dictionary[String, String] = {}
var _peers: Dictionary[int, Peer] = {}


static func create(session: NativeSessionHost, store: ProfileStore, issuer: CryptoKey) -> ProfileGrantHost:
	if session == null or store == null or store.identity().is_empty() or issuer == null or issuer.is_public_only():
		return null
	var fingerprint := ProfileGrant.fingerprint(issuer)
	if fingerprint.is_empty():
		return null
	var host := ProfileGrantHost.new()
	host._session = session
	host._store = store
	host._issuer = issuer
	host._profile = store.identity()
	host._issuer_fingerprint = fingerprint
	host._exchange = ProfileGrantExchange.new(store, issuer)
	return host


func pair_profile(profile: String, public_key: CryptoKey) -> bool:
	if (not _profile_open() or not ProfileStore.valid_identity(profile) or profile == _profile
			or public_key == null or not public_key.is_public_only()):
		return false
	var fingerprint := ProfileGrant.fingerprint(public_key)
	if fingerprint.is_empty() or fingerprint == _issuer_fingerprint:
		return false
	if _profiles_by_key.has(fingerprint):
		return _profiles_by_key[fingerprint] == profile
	if profile in _profiles_by_key.values():
		return false
	_profiles_by_key[fingerprint] = profile
	return true


func attach(connection: int) -> bool:
	if not _profile_open():
		return false
	var key := _session.authenticated_public_key(connection)
	var profile: String = _profiles_by_key.get(ProfileGrant.fingerprint(key), "")
	if profile.is_empty():
		return false
	_prune()
	if _peers.has(connection):
		return true
	for peer: Peer in _peers.values():
		if peer.profile == profile:
			return false
	var dispatch := _exchange.begin_dispatch(profile, key)
	if dispatch == null:
		return false
	var peer := Peer.new()
	peer.profile = profile
	peer.key = key
	peer.dispatch = dispatch
	_peers[connection] = peer
	return true


func paired_profile(connection: int) -> String:
	var peer := _current_peer(connection)
	return peer.profile if peer != null else ""


## Original run and versions come from the host's local run setup.
func retain_original(connection: int, run: String, rules: String, catalog: String) -> ProfileStore.Receipt:
	var peer := _current_peer(connection)
	var binding: ProfileGrant.Binding
	if peer != null:
		binding = ProfileGrant.Binding.new()
		binding.run = run
		binding.rules = rules
		binding.catalog = catalog
		binding.recipient = peer.profile
		binding.issuer = _issuer
		binding.recipient_key = peer.key
	return ProfileGrantSettlement.retain_original_binding(_store, binding, _issuer)


## The application shares its normal reliable sequence with these payloads.
func poll(now_msec: int, send: Callable) -> Error:
	if not _profile_open():
		return ERR_UNAUTHORIZED
	if now_msec < 0 or not send.is_valid():
		return ERR_INVALID_PARAMETER
	_prune()
	var outcome := OK
	for connection: int in _peers.keys():
		var peer := _current_peer(connection)
		if peer == null:
			continue
		var code := peer.dispatch.poll(now_msec, _send_if_current.bind(connection, send))
		if outcome == OK and code != OK:
			outcome = code
	return outcome


## A current peer can carry a different run's original signed envelope.
## The durable original binding, including its signer, still governs settlement.
func receive(command: NativeSessionHost.Command) -> ProfileGrantExchange.Result:
	if (not _profile_open() or not _session.controls_command(command) or not _peers.has(command.connection)
			or not ProfileGrantExchange.recognizes(command.frame)):
		return null
	return _exchange.receive(command.frame)


func _send_if_current(payload: PackedByteArray, connection: int, send: Callable) -> Error:
	if _current_peer(connection) == null:
		return ERR_UNAUTHORIZED
	var code: Error = send.call(connection, payload)
	return code


func _current_peer(connection: int) -> Peer:
	return _peers.get(connection) if _profile_open() and _session.controls(connection) else null


func _prune() -> void:
	for connection: int in _peers.keys():
		if not _session.controls(connection):
			_peers.erase(connection)


func _profile_open() -> bool:
	return _store != null and _store.identity() == _profile
