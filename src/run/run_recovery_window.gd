class_name RunRecoveryWindow
extends RefCounted
## Same-process elapsed time for original-host loss or a guest link handshake.

const RETURN_MSEC := 180_000
const SYNC_MSEC := 30_000

var _return_due: int
var _sync_due: int
var _last_sample: int
var _expired := false
var _guest_link_only: bool


static func begin(lost_at: int, guest_link_only: bool = false) -> RunRecoveryWindow:
	if lost_at < 0 or lost_at > Quantity.INT_MAX - RETURN_MSEC - SYNC_MSEC:
		return null
	var window := RunRecoveryWindow.new()
	window._last_sample = lost_at
	window._guest_link_only = guest_link_only
	window._return_due = Quantity.INT_MAX if guest_link_only else lost_at + RETURN_MSEC
	return window


static func from_retained_deadline(now: int, return_due: int) -> RunRecoveryWindow:
	if now < 0 or return_due < now or return_due - now > RETURN_MSEC:
		return null
	var window := RunRecoveryWindow.new()
	window._last_sample = now
	window._return_due = return_due
	return window


func is_guest_link() -> bool:
	return _guest_link_only


func check(now: int) -> bool:
	if not _expired:
		_expired = now < _last_sample or now > deadline()
		_last_sample = now
	return not _expired


func authenticated_return(now: int) -> bool:
	if not check(now):
		return false
	if _sync_due == 0:
		if now > Quantity.INT_MAX - SYNC_MSEC:
			_expired = true
			return false
		_sync_due = now + SYNC_MSEC
	return true


func deadline() -> int:
	return _sync_due if _sync_due > 0 else _return_due
