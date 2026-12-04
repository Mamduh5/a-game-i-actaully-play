param(
    [ValidateSet('play','verify','movie')][string]$Mode = 'play',
    [string]$Destination = '',
    [string]$Godot = '',
    [switch]$Managed
)

$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../..')).Path
. (Join-Path $project 'tools/agip_common.ps1')
$pinned = 'D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64_console.exe'
if (-not $Godot -and (Test-Path -LiteralPath $pinned)) { $Godot = $pinned }
$Godot = Get-AgipGodot $Godot
$version = Assert-AgipEngineVersion $Godot
if ($version -cne '4.7.stable.official.5b4e0cb0f') { throw "ART-03R uses 4.7.stable.official.5b4e0cb0f. Found $version." }

if (-not $Destination) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $Destination = Join-Path $project ".qa-evidence/ART-03R/local/$Mode-$stamp"
}
$Destination = [IO.Path]::GetFullPath($Destination)
if (-not $Managed) {
    $required = if ($Mode -eq 'movie') { 1342177280 } else { 268435456 }
    $storage = Join-Path $project 'tools/storage.py'
    python -B $storage run capture --task "ART-03R $Mode" --project $project --output $Destination --bytes "$project=$required" --bytes "$env:APPDATA=67108864" -- powershell -NoProfile -File $PSCommandPath -Mode $Mode -Destination $Destination -Godot $Godot -Managed
    exit $LASTEXITCODE
}
if (-not $env:AGIP_JOB_SCRATCH) { throw 'The art fixture requires its managed scratch lease.' }
if ((Test-Path -LiteralPath $Destination) -and (Get-ChildItem -LiteralPath $Destination -Force | Select-Object -First 1)) {
    throw "Use a fresh evidence directory. Found output at $Destination."
}

New-Item -ItemType Directory -Path $Destination -Force | Out-Null
$env:APPDATA = [IO.Directory]::CreateDirectory((Join-Path $env:AGIP_JOB_SCRATCH 'roaming')).FullName
$env:LOCALAPPDATA = [IO.Directory]::CreateDirectory((Join-Path $env:AGIP_JOB_SCRATCH 'local')).FullName
$env:GODOT_MCP_RUNTIME = 'off'
$log = Join-Path $Destination 'native.log'
$argsForGodot = @('--path', $project, '--rendering-method', 'gl_compatibility', '--resolution', '1280x720',
    '--log-file', $log)
if ($Mode -eq 'play') {
    & $Godot @argsForGodot 'res://dev/fixtures/art_03r/blind_impression.tscn'
    exit $LASTEXITCODE
}

if ($Mode -eq 'verify') {
    $argsForGodot += @('--disable-vsync', '--max-fps', '120')
} else {
    $movie = Join-Path $env:AGIP_JOB_SCRATCH 'blind-impression.avi'
    $argsForGodot += @('--disable-vsync', '--fixed-fps', '30', '--write-movie', $movie)
}
& $Godot @argsForGodot --quit-after 9000 --script 'res://dev/fixtures/art_03r/capture.gd' -- $Mode $Destination
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$receipt = Join-Path $Destination "$Mode.json"
$nativeError = Select-String -LiteralPath $log -Pattern '^\s*(SCRIPT ERROR|ERROR:)' -Quiet
if ($nativeError -or -not (Test-Path -LiteralPath $receipt) -or -not (Get-Content -Raw -LiteralPath $receipt | ConvertFrom-Json).passed) {
    throw "The native capture did not pass. See $log."
}
if ($Mode -eq 'movie') {
    $clip = Join-Path $Destination 'blind-impression.mp4'
    ffmpeg -hide_banner -loglevel error -nostdin -n -i $movie -map '0:v:0' -an -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p -movflags '+faststart' $clip
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $probe = ffprobe -v error -select_streams 'v:0' -show_entries 'stream=codec_name,width,height,avg_frame_rate,nb_frames,duration:format=size' -of json $clip
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $probe | Set-Content -Encoding UTF8 -LiteralPath (Join-Path $Destination 'media.json')
    ffmpeg -hide_banner -loglevel error -nostdin -i $clip -f null -
    exit $LASTEXITCODE
}
