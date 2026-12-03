class_name NativeSessionInvitation
extends RefCounted
## An initial native invitation exchanged privately between already paired profiles.
## NativeAdmission owns expiry, proof and single-use consumption.

const VERSION := "AGIP private invitation v1"
const MAX_TEXT_CHARS := 512
const DIGEST_BYTES := NativeJoinChallenge.DIGEST_SIZE

var address: String:
	get: return _address
var port: int:
	get: return _port
var generation: int:
	get: return _generation
var seat: int:
	get: return _seat
var run: PackedByteArray:
	get: return _run.duplicate()

var _address: String
var _port: int
var _generation: int
var _seat: int
var _run: PackedByteArray
var _host: PackedByteArray
var _guest: PackedByteArray
var _credential: PackedByteArray


static func create(address_value: String, port_value: int, generation_value: int, seat_value: int,
		run_value: PackedByteArray, host: PackedByteArray, guest: PackedByteArray,
		credential: PackedByteArray) -> NativeSessionInvitation:
	if (not NativeDtlsLink.private_ip(address_value) or not NativeDtlsLink._valid_port(port_value)
			or generation_value <= 0 or seat_value < 1 or seat_value > NativeAdmission.MAX_GUESTS
			or run_value.size() != DIGEST_BYTES or host.size() != DIGEST_BYTES or guest.size() != DIGEST_BYTES
			or credential.size() != DIGEST_BYTES):
		return null
	var invitation := NativeSessionInvitation.new()
	invitation._address = address_value
	invitation._port = port_value
	invitation._generation = generation_value
	invitation._seat = seat_value
	invitation._run = run_value.duplicate()
	invitation._host = host.duplicate()
	invitation._guest = guest.duplicate()
	invitation._credential = credential.duplicate()
	return invitation


## Match the original host certificate and the invited local signing key before a dial.
static func read_text(text: String, host: PackedByteArray, guest: PackedByteArray) -> NativeSessionInvitation:
	if text.length() > MAX_TEXT_CHARS or host.size() != DIGEST_BYTES or guest.size() != DIGEST_BYTES:
		return null
	var body := text.strip_edges()
	var parsed := JSON.new()
	if parsed.parse(body) != OK:
		return null
	var value: Variant = parsed.data
	if not value is Array or value.size() != 9 or value[0] != VERSION or JSON.stringify(value) != body:
		return null
	var fields: Array[String] = []
	for field: Variant in value:
		if not field is String:
			return null
		fields.append(field)
	if (fields[6] != host.hex_encode() or fields[7] != guest.hex_encode()
			or not _is_digest(fields[5]) or not _is_digest(fields[8])
			or not _canonical_integer(fields[2]) or not _canonical_integer(fields[3])
			or not _canonical_integer(fields[4])):
		return null
	return create(fields[1], fields[2].to_int(), fields[3].to_int(), fields[4].to_int(),
		fields[5].hex_decode(), host, guest, fields[8].hex_decode())


func to_text() -> String:
	if _credential.is_empty():
		return ""
	return JSON.stringify([VERSION, _address, str(_port), str(_generation), str(_seat), _run.hex_encode(),
		_host.hex_encode(), _guest.hex_encode(), _credential.hex_encode()])


func credential_bytes() -> PackedByteArray:
	return _credential.duplicate()


func clear_credential() -> void:
	_credential.fill(0)
	_credential.clear()


static func _canonical_integer(value: String) -> bool:
	return value.is_valid_int() and str(value.to_int()) == value


static func _is_digest(value: String) -> bool:
	if value.length() != DIGEST_BYTES * 2:
		return false
	for byte: int in value.to_utf8_buffer():
		if not ((byte >= 48 and byte <= 57) or (byte >= 97 and byte <= 102)):
			return false
	return true
