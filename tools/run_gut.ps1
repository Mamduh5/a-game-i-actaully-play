<#
.SYNOPSIS
  Runs the GUT suite headlessly and propagates the result as the process exit code.

.DESCRIPTION
  Default: runs .gutconfig.json (tests/unit). Exit 0 only when every test passes
  and at least one test executed; an empty discovery exits 3 (QAS §2).
  -Probe: runs only tests/probes (an intentional failure). Exit 0 only when GUT
  reports the failure with a nonzero exit, proving failure propagation.

.EXAMPLE
  powershell -File tools/run_gut.ps1 -JUnit .qa-evidence/WP01/gut-unit.xml
#>
param(
    [string]$Project = '',
    [string]$JUnit = '',
    [string]$Log = '',
    [switch]$Probe,
    [string]$Godot = ''
)
. (Join-Path $PSScriptRoot 'agip_common.ps1')

if (-not $Project) { $Project = Get-AgipRoot }
$Project = (Resolve-Path -LiteralPath $Project).Path
$engine = Get-AgipGodot $Godot
Assert-AgipEngineVersion $engine | Out-Null

$requestedJUnit = [bool]$JUnit
$requestedLog = [bool]$Log
$extra = @()
if ($requestedLog) { $extra += "$Log=16777216" }
$job = New-AgipStorageJob -Workload gut -Project $Project -Task 'GUT tests' -OutputPath $JUnit -AdditionalBytes $extra
$outcome = 'failed'
try {
    if (-not $requestedJUnit) { $JUnit = Join-Path $job.path 'gut.xml' }
    if (-not $requestedLog) { $Log = Join-Path $job.path 'gut.log' }
    $JUnit = [IO.Path]::GetFullPath($JUnit)
    [IO.Directory]::CreateDirectory((Split-Path -LiteralPath $JUnit)) | Out-Null
    if (Test-Path -LiteralPath $JUnit) { Remove-Item -LiteralPath $JUnit }

    $arguments = @('--headless', '--path', $Project, '-s', 'res://addons/gut/gut_cmdln.gd', '-gexit', "-gjunit_xml_file=$JUnit")
    if ($Probe) {
        $arguments += @('-gconfig=', '-gdir=res://tests/probes', '-ginclude_subdirs', '-gprefix=test_')
    }
    $scriptLoadFailed = $false
    $outcome = 'interrupted'
    $code = Invoke-AgipGodot -Godot $engine -Arguments $arguments -LogPath $Log -ShowOutput:(-not $requestedLog) -ScriptLoadFailed ([ref]$scriptLoadFailed)
    $outcome = 'failed'

    $tests = 0
    $failures = 0
    $errors = 0
    if (Test-Path -LiteralPath $JUnit) {
        [xml]$report = Get-Content -LiteralPath $JUnit -Raw
        foreach ($suite in $report.testsuites) {
            $tests += [int]$suite.tests
            $failures += [int]$suite.failures
            $errors += [int]$suite.errors
        }
    }
    Write-Host ("GUT exit={0} tests={1} failures={2} errors={3}" -f $code, $tests, $failures, $errors)
    if ($requestedJUnit) { Write-Host "JUnit report is in '$JUnit'." }

    if ($scriptLoadFailed) {
        Write-Host 'FAIL: Godot could not load a script during the test run.'
        $result = 5
    } elseif ($Probe) {
        if ($code -ne 0 -and $failures -ge 1 -and $errors -eq 0) {
            Write-Host 'PROBE PASS: failing test propagated to a nonzero exit.'
            $result = 0
        } else {
            Write-Host 'PROBE FAIL: an intentionally failing test did not produce a failing exit.'
            $result = 4
        }
    } elseif ($code -ne 0) {
        $result = $code
    } elseif ($failures -gt 0 -or $errors -gt 0) {
        Write-Host 'FAIL: JUnit reported failing tests or errors.'
        $result = 1
    } elseif ($tests -lt 1) {
        Write-Host 'FAIL: zero tests discovered.'
        $result = 3
    } else {
        $result = 0
    }
    if ($result -eq 0) { $outcome = 'complete' }
} finally {
    Complete-AgipStorageJob -Job $job -Outcome $outcome
}
exit $result
