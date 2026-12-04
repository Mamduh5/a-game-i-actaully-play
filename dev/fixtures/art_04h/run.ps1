param(
    [ValidateSet('play','probe','stills','movie','timing')][string]$Mode = 'play',
    [string]$Destination = '',
    [string]$Godot = '',
    [switch]$Managed
)

$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../..')).Path
. (Join-Path $project 'tools/agip_common.ps1')

if (-not $Godot) {
    $Godot = if ($env:AGIP_GODOT) { $env:AGIP_GODOT } else {
        'D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64_console.exe'
    }
}
$Godot = Get-AgipGodot $Godot
$version = Assert-AgipEngineVersion $Godot
if ($version -cne '4.7.stable.official.5b4e0cb0f') { throw "ART-04H requires Godot 4.7 stable. Found $version." }

if (-not $Destination) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $Destination = Join-Path $project ".qa-evidence/ART-04H/local/$Mode-$stamp"
}
$Destination = [IO.Path]::GetFullPath($Destination)

if (-not $Managed) {
    $peak = if ($Mode -eq 'movie') { 2147483648 } else { 536870912 }
    $storage = Join-Path $project 'tools/storage.py'
    python -B $storage run capture --task "ART-04H $Mode" --project $project --output $Destination --bytes "$Destination=$peak" --bytes "$env:APPDATA=67108864" -- powershell -NoProfile -File $PSCommandPath -Mode $Mode -Destination $Destination -Godot $Godot -Managed
    exit $LASTEXITCODE
}
if (-not $env:AGIP_JOB_SCRATCH) { throw 'Start the Kite Weir using the managed launcher.' }
if ((Test-Path -LiteralPath $Destination) -and (Get-ChildItem -LiteralPath $Destination -Force | Select-Object -First 1)) {
    throw "Select a fresh evidence directory. Existing evidence is at $Destination."
}

[IO.Directory]::CreateDirectory($Destination) | Out-Null
$env:APPDATA = [IO.Directory]::CreateDirectory((Join-Path $env:AGIP_JOB_SCRATCH 'roaming')).FullName
$env:LOCALAPPDATA = [IO.Directory]::CreateDirectory((Join-Path $env:AGIP_JOB_SCRATCH 'local')).FullName
$env:GODOT_MCP_RUNTIME = 'off'
$log = Join-Path $Destination 'native.log'
$resolution = if ($Mode -eq 'movie') { '1920x1080' } else { '1280x720' }
$launch = @('--path', $project, '--rendering-method', 'gl_compatibility', '--resolution', $resolution, '--log-file', $log)
if ($Mode -eq 'play') {
    & $Godot @launch 'res://dev/fixtures/art_04h/kite_weir.tscn'
    exit $LASTEXITCODE
}

$launch += @('--disable-vsync', '--quit-after', '16000')
if ($Mode -ne 'timing') { $launch += @('--fixed-fps', '30') }
if ($Mode -eq 'movie') {
    $movie = Join-Path $env:AGIP_JOB_SCRATCH 'kite-weir.avi'
    $launch += @('--write-movie', $movie)
}

& $Godot @launch --script 'res://dev/fixtures/art_04h/capture.gd' -- $Mode $Destination
$godotExit = $LASTEXITCODE
$receipt = Join-Path $Destination "$Mode.json"
$errorLogged = Select-String -LiteralPath $log -Pattern '^\s*(SCRIPT ERROR|SHADER ERROR|ERROR:)' -Quiet
if ($godotExit -ne 0 -or $errorLogged -or -not (Test-Path -LiteralPath $receipt) -or -not (Get-Content -Raw -LiteralPath $receipt | ConvertFrom-Json).passed) {
    throw "Kite Weir verification failed. See $log and $receipt."
}

if ($Mode -eq 'movie') {
    $clip = Join-Path $Destination 'kite-weir-gameplay.mp4'
    ffmpeg -hide_banner -loglevel error -nostdin -n -i $movie -map '0:v:0' -an -c:v libx264 -preset fast -crf 16 -pix_fmt yuv420p -movflags '+faststart' $clip
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    ffprobe -v error -select_streams v:0 -show_entries 'stream=codec_name,width,height,avg_frame_rate,nb_frames,duration:format=size' -of json $clip |
        Set-Content -Encoding UTF8 -LiteralPath (Join-Path $Destination 'media.json')
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    ffmpeg -hide_banner -loglevel error -nostdin -i $clip -f null -
    exit $LASTEXITCODE
}
