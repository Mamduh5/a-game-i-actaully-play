param(
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string]$Destination
)

$ErrorActionPreference = 'Stop'
$Project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../..')).Path
$Output = (Resolve-Path -LiteralPath $Destination).Path
$Scratch = (Resolve-Path -LiteralPath $env:AGIP_JOB_SCRATCH).Path
$Recording = Join-Path $Scratch 'continuous-tour.avi'
$MovieLog = Join-Path $Output 'movie-native.log'

& $Godot --path $Project --rendering-method gl_compatibility --resolution 1280x720 --disable-vsync `
    --write-movie $Recording --fixed-fps 30 --log-file $MovieLog `
    --script res://dev/fixtures/art_04/capture.gd -- movie $Output
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$Clip = Join-Path $Output 'continuous-tour.mp4'
ffmpeg -hide_banner -loglevel error -nostdin -n -i $Recording -map '0:v:0' -an `
    -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p -movflags '+faststart' $Clip
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$Media = ffprobe -v error -select_streams 'v:0' `
    -show_entries 'stream=codec_name,width,height,avg_frame_rate,nb_frames,duration:format=duration,size' `
    -of json $Clip
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$Media | Set-Content -Encoding UTF8 -LiteralPath (Join-Path $Output 'movie-media.json')
