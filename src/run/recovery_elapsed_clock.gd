class_name RecoveryElapsedClock
extends RefCounted
## A bounded translation from Godot's process clock to the Windows performance counter.

const USEC_PER_SECOND := 1_000_000
const USEC_PER_MSEC := 1_000
const MAX_SAMPLE_USEC := 5_000_000
const MAX_COUNTER_SCALE := 9_223_372_036_854
const MAX_REPLY_BYTES := 96
const PROVIDER := """
$ErrorActionPreference = 'Stop'
$mutex = $null
$key = $null
$locked = $false
try {
    if (-not [Diagnostics.Stopwatch]::IsHighResolution) { exit 5 }
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $mutex = [Threading.Mutex]::new($false, 'Local\\AGIP-RecoveryClock-' + $sid)
    try { $locked = $mutex.WaitOne(1000) }
    catch [Threading.AbandonedMutexException] { $locked = $true }
    if (-not $locked) { exit 5 }
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\\AGIP-RecoveryClock',
        [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree,
        [Microsoft.Win32.RegistryOptions]::Volatile)
    $epoch = $key.GetValue('Epoch')
    if ($null -eq $epoch) {
        $epoch = [guid]::NewGuid().ToString('N')
        $key.SetValue('Epoch', $epoch, [Microsoft.Win32.RegistryValueKind]::String)
    }
    if ($epoch -cnotmatch '^[0-9a-f]{32}$') { exit 5 }
    [Console]::Out.WriteLine('{0} {1} {2}', $epoch, [Diagnostics.Stopwatch]::GetTimestamp(),
        [Diagnostics.Stopwatch]::Frequency)
    exit 0
} catch {
    exit 5
} finally {
    if ($null -ne $key) { $key.Dispose() }
    if ($locked) { $mutex.ReleaseMutex() }
    if ($null -ne $mutex) { $mutex.Dispose() }
}
"""

var _epoch: String
var _lower_offset_usec: int
var _upper_offset_usec: int


static func observe(tree: SceneTree) -> RecoveryElapsedClock:
	if tree == null or not OS.has_feature("windows"):
		return null
	var root := OS.get_environment("SystemRoot")
	var executable := root.path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	if not root.is_absolute_path() or not FileAccess.file_exists(executable):
		return null
	var encoded := Marshalls.raw_to_base64(PROVIDER.to_utf16_buffer())
	var before := Time.get_ticks_usec()
	var child := OS.execute_with_pipe(executable,
		["-NoLogo", "-NoProfile", "-NonInteractive", "-EncodedCommand", encoded], false)
	if child.is_empty():
		return null
	var pid: int = child["pid"]
	var pipe: FileAccess = child["stdio"]
	var reply := PackedByteArray()
	while OS.is_process_running(pid) and Time.get_ticks_usec() - before <= MAX_SAMPLE_USEC:
		reply.append_array(pipe.get_buffer(MAX_REPLY_BYTES + 1 - reply.size()))
		if reply.size() > MAX_REPLY_BYTES:
			break
		await tree.process_frame
	if OS.is_process_running(pid):
		OS.kill(pid)
		return null
	if reply.size() > MAX_REPLY_BYTES or OS.get_process_exit_code(pid) != 0:
		return null
	reply.append_array(pipe.get_buffer(MAX_REPLY_BYTES + 1 - reply.size()))
	var after := Time.get_ticks_usec()
	if reply.size() > MAX_REPLY_BYTES:
		return null
	var fields := reply.get_string_from_ascii().strip_edges().split(" ", false)
	if fields.size() != 3 or not fields[1].is_valid_int() or not fields[2].is_valid_int():
		return null
	return from_sample(fields[0], fields[1].to_int(), fields[2].to_int(), before, after)


static func from_sample(epoch: String, ticks: int, frequency: int, before: int, after: int) -> RecoveryElapsedClock:
	if (not _valid_epoch(epoch) or ticks <= 0 or frequency <= 0 or frequency > MAX_COUNTER_SCALE
			or before < 0 or after < before or after - before > MAX_SAMPLE_USEC):
		return null
	@warning_ignore("integer_division")
	var whole := ticks / frequency
	if whole >= MAX_COUNTER_SCALE:
		return null
	@warning_ignore("integer_division")
	var counter_usec := whole * USEC_PER_SECOND + (ticks % frequency) * USEC_PER_SECOND / frequency
	if counter_usec <= after:
		return null
	var clock := RecoveryElapsedClock.new()
	clock._epoch = epoch
	clock._lower_offset_usec = counter_usec - after - 1
	clock._upper_offset_usec = counter_usec - before + 1
	return clock


func retain_deadline(loss_msec: int) -> Array:
	var allowance := RunRecoveryWindow.RETURN_MSEC * USEC_PER_MSEC
	@warning_ignore("integer_division")
	var limit := (Quantity.INT_MAX - _lower_offset_usec - allowance) / USEC_PER_MSEC
	if loss_msec < 0 or loss_msec > limit:
		return []
	return [_epoch, _lower_offset_usec + loss_msec * USEC_PER_MSEC + allowance]


func reopen_window(saved: Array, now_msec: int) -> RunRecoveryWindow:
	if not valid_deadline(saved) or saved[0] != _epoch:
		return null
	# Include the remainder of the sampled millisecond in the latest possible read.
	var available_usec: int = saved[1] - _upper_offset_usec - (USEC_PER_MSEC - 1)
	if available_usec < 0:
		return null
	@warning_ignore("integer_division")
	var deadline := available_usec / USEC_PER_MSEC
	return RunRecoveryWindow.from_retained_deadline(now_msec, deadline)


static func valid_deadline(saved: Variant) -> bool:
	return (saved is Array and saved.size() == 2 and saved[0] is String and _valid_epoch(saved[0])
		and saved[1] is int and saved[1] >= RunRecoveryWindow.RETURN_MSEC * USEC_PER_MSEC)


static func _valid_epoch(epoch: String) -> bool:
	return epoch.length() == 32 and epoch.is_valid_hex_number(false) and epoch == epoch.to_lower()
