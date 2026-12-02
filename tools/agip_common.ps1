# Shared helpers for repository tooling. Dot-source from other scripts.
# The engine path comes from the AGIP_GODOT environment variable or a `godot`
# command on PATH, so no machine-specific path is stored in the repository.

$ErrorActionPreference = 'Stop'

function Get-AgipRoot {
    return (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

function Get-AgipGodot {
    param([string]$Explicit = '')
    $candidate = $Explicit
    if (-not $candidate) { $candidate = $env:AGIP_GODOT }
    if (-not $candidate) {
        $cmd = Get-Command godot -ErrorAction SilentlyContinue
        if ($cmd) { $candidate = $cmd.Source }
    }
    if (-not $candidate -or -not (Test-Path -LiteralPath $candidate -PathType Leaf)) {
        throw 'Godot 4.7-stable not found. Set AGIP_GODOT to the console editor executable (Godot_v4.7-stable_win64_console.exe).'
    }
    if ($candidate -like '*.cmd') {
        $shim = (Get-Content -LiteralPath $candidate -Raw).Trim()
        if ($shim -match '^@"([^"\r\n]+_console\.exe)" %\*$' -and
                (Test-Path -LiteralPath $Matches[1] -PathType Leaf)) {
            $candidate = $Matches[1]
        }
    }
    return (Resolve-Path -LiteralPath $candidate).Path
}

function Assert-AgipEngineVersion {
    param([Parameter(Mandatory)][string]$Godot)
    $version = (& $Godot --version 2>$null | Select-Object -Last 1).Trim()
    if ($version -notlike '4.7.stable.*') {
        throw "Pinned engine is 4.7-stable; found '$version' at $Godot"
    }
    return $version
}

# Runs Godot with arguments, tees combined output to a log file and returns the exit code.
function Invoke-AgipGodot {
    param(
        [Parameter(Mandatory)][string]$Godot,
        [Parameter(Mandatory)][string[]]$Arguments,
        [string]$LogPath = '',
        [switch]$ShowOutput,
        [ref]$ScriptLoadFailed
    )
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $readLine = {
            $line = "$_"
            if ($null -ne $ScriptLoadFailed -and $line -match '^\s*(SCRIPT ERROR: (Parse|Compile) Error:|ERROR: Failed to load script )') {
                $ScriptLoadFailed.Value = $true
            }
            $line
        }
        if ($LogPath) {
            $LogPath = [IO.Path]::GetFullPath($LogPath)
            [IO.Directory]::CreateDirectory((Split-Path -LiteralPath $LogPath)) | Out-Null
            if ($ShowOutput) {
                & $Godot @Arguments 2>&1 | ForEach-Object $readLine | Tee-Object -FilePath $LogPath | Out-Host
            } else {
                & $Godot @Arguments 2>&1 | ForEach-Object $readLine | Tee-Object -FilePath $LogPath | Out-Null
            }
        } else {
            & $Godot @Arguments 2>&1 | ForEach-Object $readLine | Out-Host
        }
        return $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previous
    }
}

function New-AgipStorageJob {
    param(
        [string]$Workload,
        [string]$Project,
        [string]$Task,
        [string]$OutputPath,
        [string[]]$AdditionalBytes = @()
    )
    $storageTool = Join-Path $PSScriptRoot 'storage.py'
    $python = (Get-Command python -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    if ($env:AGIP_STORAGE_TASK) { $Task = $env:AGIP_STORAGE_TASK }
    $role = if ($env:AGIP_STORAGE_ROLE) { $env:AGIP_STORAGE_ROLE } else { 'writer' }
    $arguments = @('begin', $Workload, '--project', $Project, '--task', $Task, '--role', $role, '--owner-pid', $PID)
    if ($OutputPath) { $arguments += @('--output', $OutputPath) }
    foreach ($reservation in $AdditionalBytes) { $arguments += @('--bytes', $reservation) }
    $reply = & $python -B $storageTool @arguments
    if ($LASTEXITCODE -ne 0) { throw "Storage preflight failed for $Task." }
    $job = $reply | ConvertFrom-Json
    $job | Add-Member -NotePropertyName 'Python' -NotePropertyValue $python
    foreach ($volume in $job.space_before.PSObject.Properties) {
        if ($volume.Value.near_reserve) {
            Write-Warning "Volume $($volume.Name) has $($volume.Value.margin_bytes) bytes available above the reserve and job estimates."
        }
    }
    $job | Add-Member -NotePropertyName 'PreviousTemp' -NotePropertyValue $env:TEMP
    $job | Add-Member -NotePropertyName 'PreviousTmp' -NotePropertyValue $env:TMP
    $env:TEMP = [IO.Directory]::CreateDirectory((Join-Path $job.path 'temp')).FullName
    $env:TMP = $env:TEMP
    return $job
}

function Complete-AgipStorageJob {
    param($Job, [ValidateSet('complete', 'failed', 'interrupted')][string]$Outcome)
    $env:TEMP = $Job.PreviousTemp
    $env:TMP = $Job.PreviousTmp
    $storageTool = Join-Path $PSScriptRoot 'storage.py'
    try {
        $reply = & $Job.Python -B $storageTool finish $Job.id $Outcome --lease $Job.token --auto
        if ($LASTEXITCODE -ne 0) { throw 'Storage registry retained the job for reconciliation.' }
        $result = $reply | ConvertFrom-Json
        if ($result.state -ne 'deleted') {
            Write-Warning "Storage job $($Job.id) $($result.state). Diagnostics are held at '$($Job.path)'."
        }
    } catch {
        Write-Warning "Storage job $($Job.id) is held at '$($Job.path)'. $_"
    }
}
