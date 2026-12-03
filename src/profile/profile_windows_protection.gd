class_name ProfileWindowsProtection
extends RefCounted
## Local current-user protection through the inbox Windows provider.

const MAX_PROTECTED_BYTES := 1024
const MAX_REPLY_BYTES := 1400
const TIMEOUT_MSEC := 5000
const REFUSED := 5
const PROVIDER := """
$ErrorActionPreference = 'Stop'
try {
    Add-Type -AssemblyName System.Security
    $parts = [Console]::ReadLine().Split(' ')
    if ($parts.Length -ne 3 -or $parts[2].Length -gt 1400) { exit 5 }
    $entropy = [Convert]::FromBase64String($parts[1])
    $inputBytes = [Convert]::FromBase64String($parts[2])
    if ($entropy.Length -ne 32) { exit 5 }
    $scope = [System.Security.Cryptography.DataProtectionScope]::CurrentUser
    if ($parts[0] -eq 'protect' -and $inputBytes.Length -eq 32) {
        $result = [System.Security.Cryptography.ProtectedData]::Protect($inputBytes, $entropy, $scope)
    } elseif ($parts[0] -eq 'unprotect' -and $inputBytes.Length -le 1024) {
        $result = [System.Security.Cryptography.ProtectedData]::Unprotect($inputBytes, $entropy, $scope)
    } else {
        exit 5
    }
    [Console]::Out.WriteLine([Convert]::ToBase64String($result))
    exit 0
} catch {
    exit 5
} finally {
    if ($null -ne $inputBytes) { [Array]::Clear($inputBytes, 0, $inputBytes.Length) }
    if ($null -ne $result) { [Array]::Clear($result, 0, $result.Length) }
}
"""

var _tree: SceneTree
var _child_pid := 0


func _init(tree: SceneTree) -> void:
	_tree = tree


static func available() -> bool:
	return not _executable().is_empty()


func protect(bytes: PackedByteArray, context: PackedByteArray) -> PackedByteArray:
	var response := await _request("protect", context, bytes)
	return response.get("bytes", PackedByteArray())


func unprotect(bytes: PackedByteArray, context: PackedByteArray) -> PackedByteArray:
	var response := await _request("unprotect", context, bytes)
	return response.get("bytes", PackedByteArray())


func cancel() -> void:
	if _child_pid != 0 and OS.is_process_running(_child_pid):
		OS.kill(_child_pid)
	_child_pid = 0


func _request(mode: String, context: PackedByteArray, bytes: PackedByteArray) -> Dictionary:
	if (mode not in ["protect", "unprotect"] or context.size() != 32 or bytes.is_empty()
			or bytes.size() > MAX_PROTECTED_BYTES
			or (mode == "protect" and bytes.size() != ProfileLocalIdentity.WRAPPING_KEY_BYTES)):
		return {}
	var executable := _executable()
	if executable.is_empty():
		return {}
	var packed := Marshalls.raw_to_base64(PROVIDER.to_utf16_buffer())
	var request := ("%s %s %s\n" % [mode, Marshalls.raw_to_base64(context),
		Marshalls.raw_to_base64(bytes)]).to_ascii_buffer()
	var reply := await _exchange(executable, packed, request, TIMEOUT_MSEC)
	request.fill(0)
	var value: PackedByteArray = reply.get("bytes", PackedByteArray())
	if not value.is_empty() and mode == "unprotect" and value.size() != ProfileLocalIdentity.WRAPPING_KEY_BYTES:
		value.fill(0)
		return {}
	return reply


func _exchange(executable: String, encoded_command: String, request: PackedByteArray, timeout_msec: int) -> Dictionary:
	if _tree == null or _child_pid != 0 or not FileAccess.file_exists(executable):
		return {}
	var child := OS.execute_with_pipe(executable,
		["-NoLogo", "-NoProfile", "-NonInteractive", "-EncodedCommand", encoded_command], false)
	if child.is_empty():
		return {}
	var pipe: FileAccess = child["stdio"]
	var pid: int = child["pid"]
	_child_pid = pid
	if not pipe.store_buffer(request):
		cancel()
		return {}
	var answer := PackedByteArray()
	var deadline := Time.get_ticks_msec() + timeout_msec
	while _child_pid == pid and OS.is_process_running(pid) and Time.get_ticks_msec() < deadline:
		answer.append_array(pipe.get_buffer(MAX_REPLY_BYTES + 1 - answer.size()))
		if answer.size() > MAX_REPLY_BYTES:
			break
		await _tree.process_frame
	if _child_pid != pid:
		answer.fill(0)
		return {}
	if OS.is_process_running(pid) or answer.size() > MAX_REPLY_BYTES:
		cancel()
		answer.fill(0)
		return {}
	_child_pid = 0
	answer.append_array(pipe.get_buffer(MAX_REPLY_BYTES + 1 - answer.size()))
	var code := OS.get_process_exit_code(pid)
	if code == REFUSED and answer.is_empty():
		return {"code": code}
	if code != 0 or answer.is_empty() or answer.size() > MAX_REPLY_BYTES:
		answer.fill(0)
		return {}
	var encoded := answer.get_string_from_ascii().strip_edges()
	answer.fill(0)
	var value := Marshalls.base64_to_raw(encoded)
	if value.is_empty() or value.size() > MAX_PROTECTED_BYTES or Marshalls.raw_to_base64(value) != encoded:
		value.fill(0)
		return {}
	return {"code": code, "bytes": value}


static func _executable() -> String:
	if not OS.has_feature("windows"):
		return ""
	var root := OS.get_environment("SystemRoot")
	var executable := root.path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	return executable if root.is_absolute_path() and FileAccess.file_exists(executable) else ""
