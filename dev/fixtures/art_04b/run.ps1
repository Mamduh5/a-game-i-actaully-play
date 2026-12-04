param(
    [ValidateSet('play','verify','orthographic','perspective')][string]$Mode = 'play',
    [string]$Destination = '',
    [string]$Godot = '',
    [switch]$Managed
)

$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../..')).Path
$pinned = 'D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64_console.exe'
if (-not $Godot) {
    if (Test-Path -LiteralPath $pinned) { $Godot = $pinned }
    elseif ($env:AGIP_GODOT) { $Godot = $env:AGIP_GODOT }
    else { throw 'Set AGIP_GODOT to the existing production Godot 4.7 console executable.' }
}
$Godot = (Resolve-Path -LiteralPath $Godot).Path
$version = (& $Godot --version | Select-Object -Last 1).Trim()
if ($version -cne '4.7.stable.official.5b4e0cb0f') {
    throw "ART-04B uses production Godot 4.7.stable.official.5b4e0cb0f. Found $version at $Godot."
}

if (-not $Destination) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $Destination = Join-Path $project ".qa-evidence/ART-04B/local/$Mode-$stamp"
}
$Destination = [IO.Path]::GetFullPath($Destination)
if (-not $Managed) {
    $required = if ($Mode -in 'orthographic','perspective') { 1610612736 } else { 268435456 }
    $storage = Join-Path $project 'tools/storage.py'
    python -B $storage run capture --task "ART-04B $Mode" --project $project --output $Destination --bytes "$project=$required" --bytes "$env:APPDATA=67108864" -- powershell -NoProfile -File $PSCommandPath -Mode $Mode -Destination $Destination -Godot $Godot -Managed
    exit $LASTEXITCODE
}
if (-not $env:AGIP_JOB_SCRATCH) { throw 'The spatial fixture requires its managed scratch lease.' }
if ((Test-Path -LiteralPath $Destination) -and (Get-ChildItem -LiteralPath $Destination -Force | Select-Object -First 1)) {
    throw "Use a fresh evidence directory. Existing output is at $Destination."
}

New-Item -ItemType Directory -Path $Destination -Force | Out-Null
$env:APPDATA = [IO.Directory]::CreateDirectory((Join-Path $env:AGIP_JOB_SCRATCH 'preview-roaming')).FullName
$env:LOCALAPPDATA = [IO.Directory]::CreateDirectory((Join-Path $env:AGIP_JOB_SCRATCH 'preview-local')).FullName
$env:GODOT_MCP_RUNTIME = 'off'
$log = Join-Path $Destination 'native.log'
$argsForGodot = @('--path', $project, '--rendering-method', 'gl_compatibility', '--resolution', '1280x720',
    '--log-file', $log)
if ($Mode -eq 'play') {
    & $Godot @argsForGodot 'res://dev/fixtures/art_04b/spatial_preview.tscn'
    exit $LASTEXITCODE
}

if ($Mode -eq 'verify') {
    $argsForGodot += @('--disable-vsync', '--max-fps', '120')
} else {
    $movie = Join-Path $env:AGIP_JOB_SCRATCH "$Mode.avi"
    $argsForGodot += @('--disable-vsync', '--fixed-fps', '30', '--write-movie', $movie)
}
& $Godot @argsForGodot --quit-after 12000 --script 'res://dev/fixtures/art_04b/capture.gd' -- $Mode $Destination
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$receiptPath = Join-Path $Destination "$Mode.json"
$nativeError = Select-String -LiteralPath $log -Pattern '^\s*(SCRIPT ERROR|ERROR:)' -Quiet
if ($nativeError -or -not (Test-Path -LiteralPath $receiptPath) -or -not (Get-Content -Raw -LiteralPath $receiptPath | ConvertFrom-Json).passed) {
    throw "Spatial fixture did not pass. See $log."
}
if ($Mode -ne 'verify') {
    $clip = Join-Path $Destination "$Mode.mp4"
    ffmpeg -hide_banner -loglevel error -nostdin -n -i $movie -map '0:v:0' -an -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p -movflags '+faststart' $clip
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    ffprobe -v error -select_streams 'v:0' -show_entries 'stream=codec_name,width,height,avg_frame_rate,nb_frames,duration:format=duration,size' -of json $clip |
        Set-Content -Encoding UTF8 -LiteralPath (Join-Path $Destination 'media.json')
    exit $LASTEXITCODE
}
