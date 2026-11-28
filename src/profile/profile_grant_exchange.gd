class_name ProfileGrantExchange
extends RefCounted
## Reliable messages exchanged after native peer admission. The route selects
## original-run trust from the local profile. It does not authorize an award.

enum Kind { DELIVERY = 1, ACKNOWLEDGEMENT = 2 }

const TAG := 0x47
const VERSION := 1
const HEADER := 5
const OUTBOX_PAGE := 8
const RETRY_MSEC := 250

class Result:
	var receipt := ProfileStore.Receipt.new()
	var reply: PackedByteArray

## One current authenticated connection, independent of its transport role.
class Dispatch:
	var _exchange: ProfileGrantExchange
	var _profile: String
	var _recipient: String
	var _issuer_fingerprint: String
	var _recipient_fingerprint: String
	var _after_key: String
	var _last_poll := -1

	## The supplied callback sends one reliable payload on this connection.
	func poll(now_msec: int, send: Callable) -> Error:
		if now_msec < 0 or now_msec < _last_poll or not send.is_valid():
			return ERR_INVALID_PARAMETER
		if _exchange == null or _exchange._store.identity() != _profile:
			return ERR_UNAUTHORIZED
		if _last_poll >= 0 and now_msec - _last_poll < RETRY_MSEC:
			return OK
		_last_poll = now_msec
		var rows := _exchange._store.pending_grants(_after_key, OUTBOX_PAGE)
		for row: Dictionary in rows:
			if row.recipient != _recipient:
				continue
			var run := ProfileGrant.signed_route(row.body, _exchange._key, _issuer_fingerprint,
				_recipient, _recipient_fingerprint)
			if run.is_empty():
				continue
			var bound := _exchange._store.grant_binding(run, _recipient)
			var packet := _exchange._outgoing(bound, _recipient, row.grant_key, row)
			if packet.is_empty():
				continue
			var error: Error = send.call(packet)
			if error != OK:
				return error
		_after_key = rows.back().grant_key if rows.size() == OUTBOX_PAGE else ""
		return OK

var _store: ProfileStore
var _key: CryptoKey


func _init(store: ProfileStore, local_key: CryptoKey) -> void:
	_store = store
	_key = local_key


func begin_dispatch(recipient: String, authenticated_peer: CryptoKey) -> Dispatch:
	if (_store == null or _store.identity().is_empty() or _key == null or _key.is_public_only()
			or not ProfileStore.valid_identity(recipient) or recipient == _store.identity()):
		return null
	var peer := ProfileGrant.fingerprint(authenticated_peer)
	var issuer := ProfileGrant.fingerprint(_key)
	if peer.is_empty() or issuer.is_empty():
		return null
	var dispatch := Dispatch.new()
	dispatch._exchange = self
	dispatch._profile = _store.identity()
	dispatch._recipient = recipient
	dispatch._issuer_fingerprint = issuer
	dispatch._recipient_fingerprint = peer
	return dispatch


## Only a durable outstanding envelope can originate a delivery. The
## caller supplies the originally paired run and the intended peer profile.
func delivery(run: String, recipient: String, grant_key: String) -> PackedByteArray:
	if _store == null:
		return PackedByteArray()
	var bound := _store.grant_binding(run, recipient)
	return _outgoing(bound, recipient, grant_key, _store.grant(grant_key))


func _outgoing(bound: ProfileGrant.Binding, recipient: String, grant_key: String, queued: Dictionary) -> PackedByteArray:
	if (bound == null or not _holds(bound.issuer) or queued.get("recipient") != recipient
			or not queued.get("body") is PackedByteArray):
		return PackedByteArray()
	var grant := ProfileGrant.open_authorization(queued.body, bound)
	if grant == null or grant.key != grant_key or grant.digest != queued.digest:
		return PackedByteArray()
	return _pack(Kind.DELIVERY, bound, queued.body)


static func recognizes(frame: NativeSessionFrame) -> bool:
	return frame != null and not frame.payload.is_empty() and frame.payload[0] == TAG


func receive(frame: NativeSessionFrame) -> Result:
	var result := Result.new()
	result.receipt.status = ProfileStore.CommitResult.INVALID
	if _store == null or not recognizes(frame) or frame.kind != NativeSessionFrame.Kind.RELIABLE:
		return result
	var packet := frame.payload
	if packet.size() <= HEADER or packet.size() > NativeSessionFrame.MAX_PAYLOAD or packet[1] != VERSION:
		return result
	var route_end: int = HEADER + packet[3] + packet[4]
	if (packet.size() <= route_end or packet.size() - route_end > ProfileGrant.MAX_BYTES
			or packet[2] not in [Kind.DELIVERY, Kind.ACKNOWLEDGEMENT]):
		return result
	var run_bytes := packet.slice(HEADER, HEADER + packet[3])
	var recipient_bytes := packet.slice(HEADER + packet[3], route_end)
	var run := run_bytes.get_string_from_ascii()
	var recipient := recipient_bytes.get_string_from_ascii()
	if run.to_ascii_buffer() != run_bytes or recipient.to_ascii_buffer() != recipient_bytes:
		return result
	if packet[2] == Kind.DELIVERY and recipient != _store.identity():
		return result
	var binding := _store.grant_binding(run, recipient)
	if binding == null:
		return result
	var body := packet.slice(route_end)
	if packet[2] == Kind.DELIVERY:
		var applied := ProfileGrantSettlement.apply(_store, binding, _key, body)
		result.receipt = applied.receipt
		result.reply = _pack(Kind.ACKNOWLEDGEMENT, binding, applied.acknowledgement)
	elif _holds(binding.issuer):
		result.receipt = ProfileGrantSettlement.acknowledge(_store, binding, body)
	return result


func _holds(public_key: CryptoKey) -> bool:
	return (_key != null and not _key.is_public_only()
		and ProfileGrant.fingerprint(_key) == ProfileGrant.fingerprint(public_key))


static func _pack(kind: Kind, binding: ProfileGrant.Binding, body: PackedByteArray) -> PackedByteArray:
	if body.is_empty() or body.size() > ProfileGrant.MAX_BYTES:
		return PackedByteArray()
	var run := binding.run.to_ascii_buffer()
	var recipient := binding.recipient.to_ascii_buffer()
	return PackedByteArray([TAG, VERSION, kind, run.size(), recipient.size()]) + run + recipient + body
