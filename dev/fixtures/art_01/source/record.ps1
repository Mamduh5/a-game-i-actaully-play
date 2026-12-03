param(
    [Parameter(Mandatory)][string]$Destination,
    [string]$Godot = ''
)

. (Join-Path $PSScriptRoot '../../../../tools/agip_common.ps1')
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
$movie = Join-Path $env:AGIP_JOB_SCRATCH 'perfect-vessel.avi'
$log = Join-Path $output 'native.log'
$previewArgs = @(
    '--path', $project, '--resolution', '1280x720', '--rendering-method', 'gl_compatibility', '--disable-vsync'
    '--write-movie', $movie, '--fixed-fps', '30', '--quit-after', '570', '--log-file', $log
    'res://dev/fixtures/art_01/art_preview.tscn', '--', "--art01-evidence=$output"
)
& $engine @previewArgs
if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern '^(SCRIPT ERROR|ERROR:)' -Quiet) -or
    -not (Select-String -LiteralPath $log -Pattern '^ART01 .*"passed":true' -Quiet)) {
    throw "The native art preview did not pass. See '$log'."
}
$clip = Join-Path $output 'perfect-vessel-preview.mp4'
& ffmpeg -hide_banner -loglevel error -nostdin -i $movie -an -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags '+faststart' $clip
if ($LASTEXITCODE -ne 0) {
    throw 'FFmpeg failed to encode the art preview.'
}
& ffprobe -v error -of json -show_entries stream=codec_name,width,height,avg_frame_rate:format=duration $clip |
    Set-Content -LiteralPath (Join-Path $output 'clip-probe.json') -Encoding utf8
if ($LASTEXITCODE -ne 0) {
    throw 'FFprobe failed to verify the art preview.'
}
