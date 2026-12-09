param(
    [ValidateSet('play','verify','still','movie','combat','combat-verify','combat-stills','combat-movie','direction-review','silhouette-review','performance')][string]$Mode='play',
    [string]$Godot='', [string]$Destination='', [string]$Configuration='', [ValidateSet('H01','H02','H03')][string]$Hero='H01', [switch]$Managed
)
$ErrorActionPreference='Stop'
$project=$PSScriptRoot
. (Join-Path $project 'tools/agip_common.ps1')
if (-not $Godot -and -not $env:AGIP_GODOT) {
    $localPin='D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64_console.exe'
    if (Test-Path -LiteralPath $localPin) { $Godot=$localPin }
}
$engine=Get-AgipGodot $Godot
if ((Assert-AgipEngineVersion $engine) -cne '4.7.stable.official.5b4e0cb0f') { throw 'Select the pinned Godot 4.7 console executable.' }
if (-not $Destination) {
    $Destination=Join-Path $project ('.qa-evidence/AWP-00/local/'+$Mode+'-'+(Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
}
$Destination=[IO.Path]::GetFullPath($Destination)
if ($Configuration) {
    if ($Mode -notin @('movie','still')) { throw 'A comparison configuration is used by still and movie.' }
    $Configuration=(Resolve-Path -LiteralPath $Configuration).Path
}
if (-not $Managed) {
    $env:AGIP_STORAGE_TASK='AWP-00 Art Studio import'
    $env:GODOT_MCP_RUNTIME='off'
    if (-not (Test-Path -LiteralPath (Join-Path $project '.godot/global_script_class_cache.cfg')) -or
        -not (Test-Path -LiteralPath (Join-Path $project '.godot/imported')) -or
        -not (Test-Path -LiteralPath (Join-Path $project '.godot/extension_list.cfg'))) {
        & (Join-Path $project 'tools/import_project.ps1') -Project $project -Godot $engine
    }
    $peak=if ($Mode -like '*movie' -or $Mode -eq 'direction-review') { 6442450944 } else { 536870912 }
    $extra=@()
    if ($Configuration) { $extra=@('-Configuration',$Configuration) }
    python -B (Join-Path $project 'tools/storage.py') run capture --task "AWP-00 $Mode" --role writer --project $project --output $Destination --bytes "$Destination=$peak" --bytes "$env:APPDATA=67108864" -- powershell -NoProfile -File $PSCommandPath -Mode $Mode -Destination $Destination -Godot $engine -Hero $Hero -Managed @extra
    exit $LASTEXITCODE
}
if (-not $env:AGIP_JOB_SCRATCH) { throw 'Launch through Art-Studio.ps1 without -Managed.' }
if ((Test-Path -LiteralPath $Destination) -and (Get-ChildItem -Force -LiteralPath $Destination | Select-Object -First 1)) { throw 'Choose a fresh evidence directory.' }
[IO.Directory]::CreateDirectory($Destination) | Out-Null
$env:AGIP_ART_EVIDENCE=$Destination
$env:AGIP_ART_JOURNAL=Join-Path $env:LOCALAPPDATA 'AGIP-ArtStudio/decisions'
if ($Mode -in @('verify','silhouette-review')) { $env:AGIP_ART_JOURNAL=Join-Path $Destination 'fixture-journal' }
$env:AGIP_ART_SOURCE=(git -C $project rev-parse HEAD)
if (git -C $project status --porcelain --untracked-files=normal) { $env:AGIP_ART_SOURCE+='-dirty' }
$env:APPDATA=[IO.Directory]::CreateDirectory((Join-Path $env:AGIP_JOB_SCRATCH 'roaming')).FullName
$env:LOCALAPPDATA=[IO.Directory]::CreateDirectory((Join-Path $env:AGIP_JOB_SCRATCH 'local')).FullName
$env:GODOT_MCP_RUNTIME='off'
$log=Join-Path $Destination 'native.log'
$launch=@('--path',$project,'--rendering-method','gl_compatibility','--resolution','1280x720','--log-file',$log)
$receipt=''
if ($Mode -eq 'play') { $launch+='res://dev/art_studio/studio.tscn' }
elseif ($Mode -eq 'combat') { $launch+='res://dev/fixtures/kite_weir/kite_weir.tscn' }
elseif ($Mode -eq 'performance') {
    $receipt='performance'
    $launch+=@('--disable-vsync','--script','res://dev/art_studio/candidate_performance.gd','--',$Hero,$Destination)
}
else {
    $launch+=@('--disable-vsync','--fixed-fps','30','--quit-after','4500')
    if ($Mode -eq 'combat-verify') { $launch+='--headless' }
    if ($Mode -like '*movie') {
        $avi=Join-Path $env:AGIP_JOB_SCRATCH 'capture.avi'
        $launch+=@('--write-movie',$avi)
    }
    if ($Mode -eq 'direction-review') {
        $receipt='direction-review'
        $launch+=@('--script','res://dev/art_studio/direction_capture.gd','--',$Hero,$Destination)
    } elseif ($Mode -like 'combat-*') {
        $receipt=$Mode.Replace('combat-','benchmark-')
        $launch+=@('--script','res://dev/fixtures/kite_weir/int02_capture.gd','--',$receipt,$Destination)
    } else {
        $receipt=$Mode
        $launch+=@('--script','res://dev/art_studio/capture.gd','--',$Mode,$Destination)
        if ($Configuration) { $launch+=$Configuration }
    }
}
& $engine @launch
if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern '^\s*(SCRIPT ERROR|SHADER ERROR|ERROR):' -Quiet)) { throw "Art Studio failed. See $log." }
if ($receipt -and -not (Get-Content -LiteralPath (Join-Path $Destination ($receipt+'.json')) -Raw | ConvertFrom-Json).passed) { throw "Capture did not pass. See $Destination." }
if ($Mode -like '*movie') {
    $clip=Join-Path $Destination ($Mode+'.mp4')
    ffmpeg -hide_banner -loglevel error -nostdin -n -i $avi -map '0:v:0' -an -c:v libx264 -preset fast -crf 17 -pix_fmt yuv420p -movflags '+faststart' $clip
    if ($LASTEXITCODE -ne 0) { throw 'Video encoding failed.' }
    ffmpeg -v error -xerror -nostdin -i $clip -f null -
    if ($LASTEXITCODE -ne 0) { throw 'Video decode check failed.' }
    ffprobe -v error -select_streams v:0 -show_entries 'stream=codec_name,width,height,avg_frame_rate,nb_frames,duration' -of json $clip | Set-Content -Encoding UTF8 -LiteralPath (Join-Path $Destination 'media.json')
    if ($LASTEXITCODE -ne 0) { throw 'Video probe failed.' }
}
if ($Mode -eq 'direction-review') {
    $frames=Join-Path $env:AGIP_JOB_SCRATCH 'motion-frames/%05d.png'
    $clip=Join-Path $Destination 'native-motion.mp4'
    ffmpeg -v error -nostdin -n -framerate 30 -i $frames -an -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags '+faststart' $clip
    if ($LASTEXITCODE -ne 0) { throw 'Motion encoding failed.' }
    ffmpeg -v error -xerror -nostdin -i $clip -f null -
    if ($LASTEXITCODE -ne 0) { throw 'Motion decode failed.' }
}
Write-Host "Evidence: $Destination"
