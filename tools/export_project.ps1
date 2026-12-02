<#
.SYNOPSIS
  Exports an imported project with the pinned editor and a storage reservation.
#>
param(
    [Parameter(Mandatory)][string]$Destination,
    [string]$Preset = 'Windows Player',
    [string]$Project = '',
    [string]$Godot = '',
    [string]$Log = '',
    [switch]$DebugBuild
)
. (Join-Path $PSScriptRoot 'agip_common.ps1')

if (-not $Project) { $Project = Get-AgipRoot }
$Project = (Resolve-Path -LiteralPath $Project).Path
$engine = Get-AgipGodot $Godot
Assert-AgipEngineVersion $engine | Out-Null
$Destination = [IO.Path]::GetFullPath($Destination)
$workload = if ($Destination -like '*.html') { 'web-export' } else { 'native-export' }
$requestedLog = [bool]$Log
$extra = @()
if ($requestedLog) { $extra += "$Log=16777216" }
$job = New-AgipStorageJob -Workload $workload -Project $Project -Task "$Preset export" -OutputPath $Destination -AdditionalBytes $extra
$outcome = 'failed'
try {
    [IO.Directory]::CreateDirectory((Split-Path -LiteralPath $Destination)) | Out-Null
    if (-not $requestedLog) { $Log = Join-Path $job.path 'export.log' }
    $mode = if ($DebugBuild) { '--export-debug' } else { '--export-release' }
    $arguments = @('--headless', '--path', $Project, $mode, $Preset, $Destination)
    $scriptLoadFailed = $false
    $outcome = 'interrupted'
    $code = Invoke-AgipGodot -Godot $engine -Arguments $arguments -LogPath $Log -ShowOutput:(-not $requestedLog) -ScriptLoadFailed ([ref]$scriptLoadFailed)
    $outcome = 'failed'
    if ($code -ne 0 -or $scriptLoadFailed -or -not (Test-Path -LiteralPath $Destination -PathType Leaf) -or
            (Select-String -LiteralPath $Log -Pattern '^\s*(ERROR|SCRIPT ERROR):' -Quiet)) {
        throw "Godot export failed. See '$Log'."
    }
    $outcome = 'complete'
    Write-Host "Exported '$Preset' to '$Destination'."
} finally {
    Complete-AgipStorageJob -Job $job -Outcome $outcome
}
