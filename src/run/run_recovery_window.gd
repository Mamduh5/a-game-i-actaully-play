class_name RunRecoveryWindow
extends RefCounted
## Same-process elapsed time. Later link attempts share the first deadline.

const RETURN_MSEC := 180_000
const SYNC_MSEC := 30_000

var _return_due: int
var _sync_due: int
var _last_sample: int
var _expired := false


static func begin(lost_at: int) -> RunRecoveryWindow:
	if lost_at < 0 or lost_at > Quantity.INT_MAX - RETURN_MSEC - SYNC_MSEC:
		return null
	var window := RunRecoveryWindow.new()
	window._last_sample = lost_at
	window._return_due = lost_at + RETURN_MSEC
	return window


func check(now: int) -> bool:
	if not _expired:
		_expired = now < _last_sample or now > deadline()
		_last_sample = now
	return not _expired


func authenticated_return(now: int) -> bool:
	if not check(now):
		return false
	if _sync_due == 0:
		_sync_due = now + SYNC_MSEC
	return true


func deadline() -> int:
	return _sync_due if _sync_due > 0 else _return_due
