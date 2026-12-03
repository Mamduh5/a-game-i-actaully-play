extends Node
## Disposable Windows profile proof. The child receives key bytes only over its pipe.

const PROFILE := "wp23-windows-custody"
const PROTECTED_FILE := "wrapping-key.dpapi"
const MAX_PROTECTED_BYTES := 1024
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
}
"""


func _ready() -> void:
	_exercise.call_deferred()


func _exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or args[0] not in ["create", "reopen"] or not DirAccess.dir_exists_absolute(args[1]):
		get_tree().quit(2)
		return
	var folder: String = args[1]
	var profile := ProfileStore.new()
	if profile.open(PROFILE, folder) != ProfileStore.OpenResult.OPENED:
		get_tree().quit(2)
		return
	var results: Dictionary
	if args[0] == "create":
		results = await _create(profile, folder)
	else:
		results = await _reopen(profile, folder)
	var closed := profile.close()
	var passed := not results.is_empty() and closed
	print("WP23_WINDOWS_CUSTODY ", JSON.stringify({"passed": passed, "arm": args[0], "facts": results}))
	get_tree().quit(0 if passed else 1)


func _create(profile: ProfileStore, folder: String) -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var identity := ProfileLocalIdentity.generate(PROFILE, now - 60, now + 86400)
	if identity == null:
		return {}
	var key := Crypto.new().generate_random_bytes(ProfileLocalIdentity.WRAPPING_KEY_BYTES)
	var protected := await _provider("protect", PROFILE, key)
	var cipher: PackedByteArray = protected.get("bytes", PackedByteArray())
	if cipher.is_empty() or cipher == key:
		return {}
	var file := FileAccess.open(folder.path_join(PROTECTED_FILE), FileAccess.WRITE)
	if file == null or not file.store_buffer(cipher):
		return {}
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		return {}
	var receipt := ProfileIdentityFile.select_for_profile(profile, folder, identity.seal(key), key,
		identity.signing_fingerprint(), identity.certificate_fingerprint())
	key.fill(0)
	if receipt.status != ProfileStore.CommitResult.COMMITTED:
		return {}
	return _facts(identity, receipt.generation, cipher.size())


func _reopen(profile: ProfileStore, folder: String) -> Dictionary:
	var cipher := FileAccess.get_file_as_bytes(folder.path_join(PROTECTED_FILE))
	if cipher.is_empty() or cipher.size() > MAX_PROTECTED_BYTES:
		return {}
	var revealed := await _provider("unprotect", PROFILE, cipher)
	var key: PackedByteArray = revealed.get("bytes", PackedByteArray())
	if key.size() != ProfileLocalIdentity.WRAPPING_KEY_BYTES:
		return {}
	var identity := ProfileIdentityFile.reopen_selected(profile, folder, key)
	key.fill(0)
	if identity == null:
		return {}
	var wrong := await _provider("unprotect", "different-profile", cipher)
	if wrong != {"code": 5}:
		return {}
	var corrupt := cipher.duplicate()
	corrupt[corrupt.size() - 1] ^= 1
	var altered := await _provider("unprotect", PROFILE, corrupt)
	if altered != {"code": 5}:
		return {}
	var facts := _facts(identity, profile.checkpoint()["generation"], cipher.size())
	facts["wrong_profile_refused"] = true
	facts["altered_ciphertext_refused"] = true
	return facts


static func _facts(identity: ProfileLocalIdentity, generation: int, protected_bytes: int) -> Dictionary:
	return {"signer": identity.signing_fingerprint(), "certificate": identity.certificate_fingerprint().hex_encode(),
		"generation": generation, "protected_bytes": protected_bytes}


func _provider(mode: String, label: String, bytes: PackedByteArray) -> Dictionary:
	var context := ("AGIP/WP23 custody witness/v1/" + label).sha256_buffer()
	return await _provider_with_context(mode, context, bytes)


func _provider_with_context(mode: String, context: PackedByteArray, bytes: PackedByteArray) -> Dictionary:
	if not OS.has_feature("windows") or context.size() != 32 or bytes.is_empty() or bytes.size() > MAX_PROTECTED_BYTES:
		return {}
	var root := OS.get_environment("SystemRoot")
	var exe := root.path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	if not root.is_absolute_path() or not FileAccess.file_exists(exe):
		return {}
	var packed := Marshalls.raw_to_base64(PROVIDER.to_utf16_buffer())
	var child := OS.execute_with_pipe(exe, ["-NoLogo", "-NoProfile", "-NonInteractive", "-EncodedCommand", packed], false)
	if child.is_empty():
		return {}
	var pipe: FileAccess = child["stdio"]
	var pid: int = child["pid"]
	var request := "%s %s %s\n" % [mode, Marshalls.raw_to_base64(context), Marshalls.raw_to_base64(bytes)]
	if not pipe.store_buffer(request.to_ascii_buffer()):
		OS.kill(pid)
		return {}
	var answer := PackedByteArray()
	var deadline := Time.get_ticks_msec() + 5000
	while OS.is_process_running(pid) and Time.get_ticks_msec() < deadline and answer.size() <= 1400:
		answer.append_array(pipe.get_buffer(1401))
		await get_tree().process_frame
	if OS.is_process_running(pid):
		OS.kill(pid)
		return {}
	answer.append_array(pipe.get_buffer(1401))
	var code := OS.get_process_exit_code(pid)
	if code == 5 and answer.is_empty():
		return {"code": code}
	if code != 0 or answer.is_empty() or answer.size() > 1400:
		return {}
	var encoded := answer.get_string_from_ascii().strip_edges()
	var value := Marshalls.base64_to_raw(encoded)
	return {"code": code, "bytes": value} if Marshalls.raw_to_base64(value) == encoded else {}
