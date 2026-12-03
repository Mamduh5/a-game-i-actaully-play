# ART-04 — Awaiting Owner Visual Cohesion Review

Codex developed one continuous mill-bend preview on `art/v.01` from `5122aa3a8b3d2ddcd223cc6be9886aaae842581b`. The owner accepted ART-03’s general illustration quality and map direction and identified inconsistent presentation between its images. This benchmark addresses cohesion through a single playable composition. Environment asset production awaits the owner’s decision on this scene. [ART-03 owner disposition](ART-03.md) · [Shared environment art direction](../ENVIRONMENT_ART.md)

## Play and review

Open [mill_bend.tscn](../../dev/fixtures/art_04/mill_bend.tscn) in Godot 4.7 and run the current scene with **F6**. Alternatively, launch the fixture from the repository root with the pinned engine.

```powershell
$Engine = 'D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64_console.exe'
& $Engine --path $PWD.Path 'res://dev/fixtures/art_04/mill_bend.tscn'
```

| Control | Action |
| --- | --- |
| WASD, arrows or right-click on ground | Walk. Start on the paper meadow, follow the worn paving to the workshop, then take the bridge to the woodland. |
| 1, 2, 3 | Set 60, 75 or 90 px nominal adult height. |
| C | Cycle exploration, normal readability and crowded readability. The samples live near the starting clearing. |
| F | Force or restore automatic workshop cutaway. The roof also opens when you enter. |
| H, G | Toggle controls or the collision overlay for inspection. |
| R, Esc | Reset to the start or quit. |

| Deliverable | Files |
| --- | --- |
| Continuous movement recording | [Walk from meadow to upper terrace, through the workshop, across the bridge and into the woodland](../../.qa-evidence/ART-04/writer/candidate/movie/continuous-tour.mp4) |
| Camera scale | [Three zoom levels side by side](../../.qa-evidence/ART-04/writer/candidate/comparisons/camera-range.png) · [60 px](../../.qa-evidence/ART-04/writer/candidate/native/explore-60.png) · [75 px](../../.qa-evidence/ART-04/writer/candidate/native/explore-75.png) · [90 px](../../.qa-evidence/ART-04/writer/candidate/native/explore-90.png) |
| Continuous site | [Upper terrace](../../.qa-evidence/ART-04/writer/candidate/native/upper-terrace.png) · [Workshop cutaway](../../.qa-evidence/ART-04/writer/candidate/native/mill-interior.png) · [Bridge span](../../.qa-evidence/ART-04/writer/candidate/native/bridge-deck.png) · [Alder cover](../../.qa-evidence/ART-04/writer/candidate/native/alder-cover.png) · [Unfinished ledge](../../.qa-evidence/ART-04/writer/candidate/native/unfinished-rim.png) |
| Combat readability | [Six and 28 temporary silhouettes](../../.qa-evidence/ART-04/writer/candidate/comparisons/combat-readability.png) · [Normal](../../.qa-evidence/ART-04/writer/candidate/native/combat-normal.png) · [Crowded](../../.qa-evidence/ART-04/writer/candidate/native/combat-crowded.png) |
| Owner reference, ART-03 and ART-04 | [Scene composition](../../.qa-evidence/ART-04/writer/candidate/comparisons/compare-compositions.png) · [Architecture](../../.qa-evidence/ART-04/writer/candidate/comparisons/compare-architecture.png) · [Water and stone](../../.qa-evidence/ART-04/writer/candidate/comparisons/compare-terrain.png) · [Ground density](../../.qa-evidence/ART-04/writer/candidate/comparisons/compare-ground.png) · [Unfinished terrain](../../.qa-evidence/ART-04/writer/candidate/comparisons/compare-edges.png) |
| Editable art and reusable components | [Nine-layer OpenRaster master](../../dev/fixtures/art_04/source/mill-bend.ora) · [Original PNG sources and hashes](../../dev/fixtures/art_04/source/originals.sha256) · [ImageGen prompts](../../dev/fixtures/art_04/source/image-prompts.md) · [Layout and contacts](../../dev/fixtures/art_04/layout.json) · [Runtime placement data](../../dev/fixtures/art_04/runtime/placements.json) |

## Composition and artistic decisions

The authored site is approximately 48 × 45.25 m at the ART-02 ruler. Its road connects a quiet meadow to a dry workshop terrace and curves to the bridge. The northwestern ramp leads onto a painted slate plateau. A clear path on the eastern bank passes the planted alder and looks towards the small graphite erasure. The two workshop thresholds open to the same interior. The cutaway reveals the hearth, millstone, furniture and floor while the building’s solid structure remains part of the collision layout.

The revision removed the continuous ochre wash and concentrated the fine work on the roots, crossing and structure. Slate, warm timber and cool blue water share light from the upper left. The workshop’s footprint uses its own contact shadow. The alder sits against the bank vegetation, with a soft cast shadow and a local reveal that keeps foliage outside the overlap visible. The art keeps the original actor’s foot and source artwork. The bridge’s second detail pass restores sharply defined graphite joints, arch stones and water marks in the same place, so the route follows the illustrated deck.

The three-up crops compare the same approximate adult scale. ART-03 and ART-04 use their 75 px target frames. The owner reference is normalized visually from its standing figure. The workshop retains individual masonry blocks, broken wattle and distinct timber grain, while adjacent ground uses fewer marks. The edge comparison shows where the denser tree masses give way to open paper and a restricted violet accent. The owner reference checksum is `9dc61f29a0188eaac9f51ed8e5fc5809f32d2a5ed884654181fbd8333bf0280b`. [Reference comparisons](../../.qa-evidence/ART-04/writer/candidate/comparisons/compare-compositions.png) · [Raw art and prompt provenance](../../dev/fixtures/art_04/source/image-prompts.md)

## Runtime observations

The scene uses the existing 60 Hz `PlayerControlState`, 100 u/s baseline and radius-14 u starter sweep through independent fixture contacts. It presents the cutaway and foreground opacity on top of the same walkable geometry. The combat preview places colored warning rings with inward chevrons above the ordinary ground. Dashed hazard marks remain distinct from the quieter player cue. The test silhouettes reuse the Undying atlas in darker values. They provide density and visual motion for review.

Native Compatibility capture used Godot 4.7 stable `5b4e0cb0f`, Intel UHD Graphics 620 and a 1920 × 1080 scene viewport in a 1280 × 720 window. The live sample used disabled VSync and a 120 FPS cap. Counts include the fixture viewport and window composition. Texture and process bytes are Godot’s allocation counters during the sample. Low wall-frame times under a capped sample describe this device and scene.

| Live sample | Temporary silhouettes | Native frames sampled | Draw calls | Median wall frame | p95 wall frame |
| --- | ---: | ---: | ---: | ---: | ---: |
| Exploration | 0 | 120 | 19 | 8.04 ms | 9.40 ms |
| Normal cue sample | 6 | 120 | 77 | 7.94 ms | 10.19 ms |
| Crowded cue sample | 28 | 120 | 150 | 6.61 ms | 10.91 ms |

Godot reported 64,593,212 texture bytes and approximately 95.7 million process allocator bytes across the three samples.

The default screen is 1920 × 1080. The 60, 75 and 90 px settings measured **61, 77 and 91** contrasting body rows on the registered idle frame. All 81 native checks passed, covering 37 input waypoints and 14 screenshots, keyboard movement, the solid wall and river blockers, the ramp path, both workshop entrances, roof restore, bridge crossing, local foreground reveal and renewed full opacity past the alder. The focused movement and geometry suite passed 16/16 tests and 191 assertions. [Native receipt](../../.qa-evidence/ART-04/writer/candidate/native/verify.json) · [Native log](../../.qa-evidence/ART-04/writer/candidate/native/native.log) · [Focused GUT](../../.qa-evidence/ART-04/writer/review/gut/focused.xml)

Godot Movie Maker captured the same preview through 35 continuous movement waypoints. FFmpeg 8.1 encoded the 39.7-second clip as 1190 H.264 frames at 1280 × 720 and 30 FPS. The separate movie run passed 42 checks. [Movie route](../../.qa-evidence/ART-04/writer/candidate/movie/movie.json) · [Media receipt](../../.qa-evidence/ART-04/writer/candidate/movie/movie-media.json)

## Remaining review limits

The broader terrain is a painted plate. Outside the detailed crossing, some bank hatchwork is softer at the close camera than the owner reference. The bridge layer introduces a subtle change in mark density at its feathered edges. Distant painted crowns and ferns stay with the terrain plate. The reusable foreground tree has the adjustable local cover response. The player and the temporary silhouette samples still share a recognizable pose family, and the existing player art has the rendering limitations identified by the owner. Real encounter readability with distinct enemies and final effects remains to be evaluated.

The ramp and steps give a continuous, traversable-looking route on the existing flat logical plane. The water edge and shelf boundary are fixed contacts in this preview. The workshop’s damaged bay is an authored open state. Encounter simulation, full-world and Web performance, true elevation contacts, environment destruction and the later gateway integration remain outside this benchmark. [Existing gateway discrepancy](ART-03.md#gateway-placement)

## Reproduce and retain

Generate the runtime layers with [assemble_art.py](../../dev/fixtures/art_04/source/assemble_art.py) in the managed storage runner, then import with [the repository import wrapper](../../tools/import_project.ps1). The runner uses the same scene as F6 and sends keyboard and mouse input through its ordinary input path. The [review plate script](../../dev/fixtures/art_04/source/review_plates.py) takes the original owner reference and the native capture directories for both art packages.

```powershell
$Native = Join-Path $PWD '.qa-evidence/ART-04/retest/native'
$Movie = Join-Path $PWD '.qa-evidence/ART-04/retest/movie'
New-Item -ItemType Directory -Path $Native,$Movie -Force | Out-Null
python -B tools/storage.py run capture --task 'ART-04 route and readability retest' --output $Native --bytes '.=201326592' --bytes "$env:APPDATA=67108864" -- $Engine --path $PWD.Path --rendering-method gl_compatibility --resolution 1280x720 --disable-vsync --max-fps 120 --script res://dev/fixtures/art_04/capture.gd -- verify $Native
python -B tools/storage.py run capture --task 'ART-04 movie retest' --output $Movie --bytes '.=1610612736' --bytes "$env:APPDATA=67108864" -- powershell -NoProfile -File dev/fixtures/art_04/record_movie.ps1 -Godot $Engine -Destination $Movie
```

The first route attempt exposed the preview root’s mouse filter consuming right-click. Its diagnostic survives in [the initial route log](../../.qa-evidence/ART-04/writer/walk-a/native.log). The preview root now passes pointer events through, and the same input replay completed the routes. The failed job’s process exited, the log remains outside scratch and its registered scratch contains only the temporary directory.

Storage job closed 990e40db3b2c4ec1bb377500a97040e2 complete

[Evidence hash index](../../.qa-evidence/ART-04/writer/candidate/evidence.sha256) has 32 entries and SHA-256 `b22e508767bb92aac00f3428947750a05c1d8a002e0e766d20b8dfa2d7637221`. The MP4 decoded through all frames and has SHA-256 `2d476beeb0e4d790980282385cf063157d1b02aa92bdb0ab0ea8bf0832a6d3eb`. The nine-layer OpenRaster archive and source PNG hashes passed the assembly integrity checks.

A clean archive of `146766e28873e622506a0d186ac000232bc29eca` imported in Godot 4.7 and launched the preview under Compatibility. The snapshot started without a Godot cache. The local LFS masters matched their committed object hashes. The receipt has SHA-256 `0e17c934bc97f40f8d91ae0e672804cce4879a17d2f4ba97bee20b82b0fef374`. The bridge detail pass used [the retained original terrain crop](../../.qa-evidence/ART-04/writer/image-inputs/bridge-detail-guide.png), SHA-256 `f1cbdc20007dd06d0aa74d5e067b8ff4560611c274d9f330d22848b42cf547dc`. [Clean-source receipt](../../.qa-evidence/ART-04/writer/cold/cold-receipt.json) · [Import log](../../.qa-evidence/ART-04/writer/cold/import/import.log) · [Clean launch](../../.qa-evidence/ART-04/writer/cold/launch.log)

The initial archive preparation exited before import because its LFS helper command was unavailable. The corrected preparation authenticated the checked-out masters directly. The original diagnostic is retained, and the failed scratch archive matched a fresh archive of the same commit. [Archive preparation diagnostic](../../.qa-evidence/ART-04/writer/cold/first-attempt.txt)

Storage job closed 6d308c8f08c2444dbfbc12088eac2875 complete
