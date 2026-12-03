param(
    [Parameter(Mandatory)][string]$Destination,
    [string]$Godot = ''
)

. (Join-Path $PSScriptRoot '../../../tools/agip_common.ps1')
$project = Get-AgipRoot
$engine = Get-AgipGodot $Godot
Assert-AgipEngineVersion $engine | Out-Null
if (-not $env:AGIP_JOB_SCRATCH) {
    throw 'Use the repository storage runner with the capture workload.'
}
$output = [IO.Path]::GetFullPath($Destination)
if ((Test-Path -LiteralPath $output) -and (Get-ChildItem -LiteralPath $output -Force | Select-Object -First 1)) {
    throw "Select a fresh evidence directory. Existing evidence is at '$output'."
}
[IO.Directory]::CreateDirectory($output) | Out-Null
$env:APPDATA = [IO.Directory]::CreateDirectory((Join-Path $env:AGIP_JOB_SCRATCH 'roaming')).FullName
$env:LOCALAPPDATA = [IO.Directory]::CreateDirectory((Join-Path $env:AGIP_JOB_SCRATCH 'local')).FullName
$env:GODOT_MCP_RUNTIME = 'off'
$log = Join-Path $output 'native.log'
$arguments = @('--path', $project, '--resolution', '1280x720', '--rendering-method', 'gl_compatibility',
    '--disable-vsync', '--fixed-fps', '60', '--quit-after', '1400',
    '--script', 'res://dev/fixtures/art_02/capture.gd', '--', "--art02-evidence=$output")
$code = Invoke-AgipGodot -Godot $engine -Arguments $arguments -LogPath $log
$receipt = Join-Path $output 'calibration.json'
if ($code -ne 0 -or (Select-String -LiteralPath $log -Pattern '^\s*(SCRIPT ERROR|ERROR:)' -Quiet) -or
        -not (Test-Path -LiteralPath $receipt) -or -not (Get-Content -LiteralPath $receipt -Raw | ConvertFrom-Json).passed) {
    throw "The native calibration did not pass. See '$log'."
}
Write-Host "Native scale, movement and occlusion evidence is in '$output'."
