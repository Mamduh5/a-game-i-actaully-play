# ART-04B — Awaiting Owner Spatial Presentation Review

Codex built this presentation experiment on `art/v.01` from `5a81d2a97f2742c5b693df45aba8f5c8a9010980`. The verified fixture revision is `7300430dcb014c0ba8b970a4ba9ec32e93f918bf`. The owner found ART-04's illustration and The Undying visually compatible and reported that distant roads retain their smaller painted width on arrival. This benchmark uses one original site with independently placed, measured objects and two projection modes. Owner acceptance of the spatial and artistic result is pending. Production integration remains gated on the owner's rendering decision and independent technical review. [ART-04](ART-04.md)

## Play and review

Run the launcher from the repository root. It selects the pinned 4.7 console executable and gives the preview its own local profile. Existing scene and source assets remain available for inspection in the matching Godot editor. [Spatial scene](../../dev/fixtures/art_04b/spatial_preview.tscn) · [Launcher](../../dev/fixtures/art_04b/run.ps1)

```powershell
powershell -NoProfile -File dev/fixtures/art_04b/run.ps1
```

| Control | Action |
| --- | --- |
| WASD, arrows or right-click on a surface | Walk. Start on the near road. Go through the workshop arch, around the back, through the far workshop and up the terrace ramp. |
| 1 and 2 | Select orthographic or perspective. Switch freely from the same position. |
| Z, X and C | Set 60, 75 or 90 px nominal adult height. |
| F, G and H | Force a cutaway, show or hide dimensions, or show or hide controls. The cutaway opens automatically indoors. |
| R and Esc | Return to the starting position and lens or quit. |

| Review material | Evidence |
| --- | --- |
| Before and after | [Painted mill bend and independently assembled site](../../.qa-evidence/ART-04B/writer/final/comparisons/terrain-before-after.png) · [ART-04 continuous movement](../../.qa-evidence/ART-04/writer/candidate/movie/continuous-tour.mp4) |
| Projection | [Both lenses at the start](../../.qa-evidence/ART-04B/writer/final/comparisons/projection-overview.png) · [Near and far arrival in both lenses](../../.qa-evidence/ART-04B/writer/final/comparisons/equal-road-arrivals.png) |
| Continuous movement | [Orthographic](../../.qa-evidence/ART-04B/writer/final/orthographic/orthographic.mp4) · [Perspective](../../.qa-evidence/ART-04B/writer/final/perspective/perspective.mp4) |
| Grounding and occlusion | [In front](../../.qa-evidence/ART-04B/writer/final/native/orthographic-front.png) · [Behind](../../.qa-evidence/ART-04B/writer/final/native/orthographic-behind.png) · [Cutaway](../../.qa-evidence/ART-04B/writer/final/native/orthographic-interior.png) · [Ramp](../../.qa-evidence/ART-04B/writer/final/native/orthographic-ramp.png) · [Upper terrace](../../.qa-evidence/ART-04B/writer/final/native/orthographic-terrace.png) |

## Toolchain and focused compatibility

| Item | Verified |
| --- | --- |
| Production source | `dev` and `origin/dev` at `d585ad2ab0b2bd5ca01d9537ce14430dfb463bc7`, inspected with Git object reads. |
| Canonical command executable | `D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64_console.exe` |
| Actual native process | `D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64.exe`, from `OS.get_executable_path()` inside the 4.7 preview. |
| Exact build and renderer | `4.7.stable.official.5b4e0cb0f`, Compatibility (`gl_compatibility`), OpenGL 3.3 on Intel UHD Graphics 620 with driver 31.0.101.2135. |
| Bare command on PATH | `C:\Users\mamdu\AppData\Local\Microsoft\WinGet\Links\godot.exe` reports `4.6.3.stable.official.7d41c59c4`. The prior ART-04 native receipt and the current launcher use the 4.7 pin. |
| Relevant pins | Godot MCP Toolkit and server 1.1.2, GUT 9.7.1, Godot SQLite 4.9, Krita 5.3.4.1, Aseprite 1.3.18.6, ImageMagick 7.1.2-36, FFmpeg and FFprobe 8.1. The fixtures reuse the existing `VisualAsset` and `SpriteFrames`. |

The art and production engine features, renderer, plug-in sources, export settings and presentation asset class matched. The art preview already used the production build, so alignment required an explicit launcher and isolated verification. The cold baseline import used a scratch checkout and separate local and roaming profile roots with MCP runtime disabled. Scene, resource, shader and project configuration review found zero migration edits. Existing editable art, rendered frames, runtime exports and the original reference were preserved. The launcher reuses the installed engine and the verification used zero export templates. No owner action is required for toolchain alignment. [Alignment receipt](../../.qa-evidence/ART-04B/writer/alignment/alignment.json) · [Alignment procedure](../../.qa-evidence/ART-04B/writer/alignment/verify-toolchain.ps1) · [Production dependency register](../TDS.md#tds-dependencies)

| Focus | Result on a cold art baseline |
| --- | --- |
| ART-01 Undying | 13/13 rendered PNGs matched the retained run byte for byte. Original atlas, anchor, transparent compositing and walk poses passed. [Clip probe](../../.qa-evidence/ART-04B/writer/alignment/ART-01/clip-probe.json) |
| ART-02 camera calibration | 9/9 PNGs matched byte for byte. 60, 75 and 90 px views, passage clearance and foreground fade passed at the established scale. [Calibration](../../.qa-evidence/ART-04B/writer/alignment/ART-02/calibration.json) |
| ART-04 environment | 81 checks, 37 input waypoints and 14 rendered views passed. The preview measured 61, 77 and 91 contrast rows at its three lenses. It exercised both workshop thresholds, ramp, bridge, blockers and the alder response. Frame timing and moving pose differed from the prior variable-frame capture. [Native receipt](../../.qa-evidence/ART-04B/writer/alignment/ART-04/verify.json) |
| ART-04B site | 109 native checks passed across 48 waypoints. The registered 60, 75 and 90 px rulers produced 60, 75 and 89 px idle raster extents at the corresponding orthographic lens. In front of the workshop, the actor changed 74 orthographic and 75 perspective image rows. Behind the workshop it changed zero rows in either mode. All four existing walk frames displayed. [Native receipt](../../.qa-evidence/ART-04B/writer/final/native/verify.json) |
| Existing motion and spatial contacts | GUT 9.7.1 passed 16/16 tests and 191 assertions for player controls and realm geometry. [JUnit receipt](../../.qa-evidence/ART-04B/writer/final/gut/focused.xml) |

The console executable SHA-256 is `d8055fb8c7e7f5010d7439ec69be051554055dae55a265f8647bd7301c34161c`. The adjacent GUI/runtime executable SHA-256 is `b2ca888d5115a6cedee564764a2ee494a625f2ec2edbabd010fe33c9a88a6bf8`. The owner reference SHA-256 is `9dc61f29a0188eaac9f51ed8e5fc5809f32d2a5ed884654181fbd8333bf0280b`.

## Diagnosis and experiment

ART-04 draws its continuous painted terrain on one scaled Sprite2D plus a registered crossing detail. `_world_from_art` maps illustration coordinates to flat movement coordinates using a uniform scale and a fixed vertical factor. The camera follows by translating the stage at the selected zoom. A taper painted into the terrain keeps the same screen width at that zoom as the player reaches it. The same terrain plate fixes the far vegetation, local shading and parts of the apparent elevation. The separated roof, canopy, contact layers and movement geometry already support entry and local reveal. The visible change in scale comes from the painted scenery, even while the logical sweep and actor anchor behave consistently. [Terrain composition and sprite placement](../../dev/fixtures/art_04/mill_bend.gd#L112) · [Camera follow](../../dev/fixtures/art_04/mill_bend.gd#L279) · [Coordinate mapping](../../dev/fixtures/art_04/mill_bend.gd#L367)

ART-04B lays out a 40 × 35.4 m plot on paper with two 3.20 m roads that share one planar paving image. It places two 6.40 × 5.00 m workshops with the same wall geometry, 1.70 × 2.20 m doors, independently revealed interiors and the same building rotation. Three separately anchored alders use the original transparent artwork with registered ground roots and shadow. The masonry platform spans 7.80 × 5.50 m at 1.65 m above the ordinary ground. A textured 3.80 m ramp meets it at the same elevation as the camera and the character's foot.

The original Undying walks through the normal 60 Hz movement state and swept starter body on a flat logical map at 26.5 units/m and 100 units/s. The fixture samples the appropriate floor or ramp height for the foot, contact shadow and camera. The native renderer resolves visible depth between the walls, roofs and sprite. Both cameras maintain the ART-02 45° pitch and the 1.80 m figure. The roof and front wall render independently of their contacts when the fixture opens the interior. The scene contains no production renderer or gameplay changes. [Authored site](../../dev/fixtures/art_04b/site.gd) · [Projection, art and movement](../../dev/fixtures/art_04b/preview.gd)

### Measurements at the default lens

All widths are pixels in the 1920 × 1080 render. The two road arrivals and the two door approaches are measured at matching relative positions. The 1.80 m upright ruler projects to 75.00 px at the followed foot in each default view.

| Sample | Orthographic near / far | Perspective near / far |
| --- | ---: | ---: |
| 3.20 m road at the start | 188.56 / 188.56 | 209.47 / 163.73 |
| 3.20 m road at matched arrivals | 188.56 / 188.56 | 204.06 / 204.06 |
| 6.40 m workshop face at the start | 371.56 / 371.56 | 441.03 / 312.97 |
| 6.40 m workshop face at matched door approaches | 371.56 / 371.56 | 393.91 / 393.91 |

The 24-waypoint route visits the roads, the front and back of the first workshop, both interiors, the ramp and the upper surface. Each projection follows the same route through native mouse input. The native verification separately exercises keyboard movement. Both start at the same world position and camera pitch. The foot measured 0.834 m partway up the ramp and 1.650 m on the terrace in both views. The far site reaches the same projected proportions as the near site when visited under the perspective camera. [Capture and measurement code](../../dev/fixtures/art_04b/capture.gd)

### Performance and playback

The native test used a 1920 × 1080 render in a 1280 × 720 window, disabled VSync and a 120 FPS cap. Each timing row samples 100 completed frames at the same starting position on this workstation. Godot reported 61,812,902 texture bytes and approximately 95.7 million process allocator bytes in both cases. Draw counts include viewport and window composition.

| Camera | Draw calls | Median wall frame | p95 wall frame |
| --- | ---: | ---: | ---: |
| Orthographic | 211 | 8.96 ms | 12.06 ms |
| Perspective | 207 | 8.42 ms | 11.14 ms |

Separate Movie Maker runs each passed 37 checks and rendered 929 frames at 1280 × 720 and 30 FPS. Both H.264 clips ran for 30.97 seconds and decoded in full with FFmpeg. Sampled playback showed the roof cutaway, its restoration, far-road arrival and the upper terrace in both views. [Orthographic route and media](../../.qa-evidence/ART-04B/writer/final/orthographic/orthographic.json) · [Perspective route and media](../../.qa-evidence/ART-04B/writer/final/perspective/perspective.json) · [Recording inspection](../../.qa-evidence/ART-04B/writer/final/recording-inspection.jpg)

## Rendering recommendation and open decisions

Use a fixed orthographic follow presentation as the next production candidate. It keeps navigable widths stable across the visible area, preserves the existing ART-02 scale and gives combat a predictable size envelope. Perspective can deliver coherent arrival scale with real spatial placement. It also shrinks far silhouettes and increases near-to-far contrast. The perspective comparison supports future owner review of that trade-off. Both lenses share the same experimental world geometry.

For future environment production, define footprints, door thresholds, surface elevations and object anchors in metres. Paint road runs, plazas and accessible floors as planar materials with consistent paving size. Separate their local lighting and organic edges from the navigable dimensions. Package walls, roof, floor, roots, canopy, contact shadow and depth information as separately registered reusable assets. Keep layered masters and atlas metadata, and qualify texture filtering, batching and culling on a populated scene. Reserve richly composed illustrations for surfaces or contexts where fixed scale cues are appropriate. Treat reusable furnishings and masonry variation as part of the craftsmanship target.

This small composition intentionally repeats two workshops and two road stems so the eye can compare them. The façades and furniture use simpler joinery than the ART-04 mill. The alders and The Undying use fixed-yaw illustrated cards. Shadows use painted layers and fixed projected silhouettes. The automatic roof cutaway switches at the threshold. Overlapping walkable floors, general elevation-aware line of sight, dynamic lighting, rotational views, Web and dense-combat performance remain unqualified. The experimental meshes establish one workable depth representation. Selecting production 2.5D sorting and masks or genuine depth geometry, authority for stacked floors, interior and foliage reveal, and crowded cue readability remains owner-gated before broad adoption. No mass environment asset production was started.

## Reproduce and retain

Run the preparation script through managed storage when the source art changes. Import with the repository wrapper and the pinned executable. Use the fixture launcher with a fresh destination for each native test or movie. It reserves scratch, isolates the profile, supplies the verified engine path and records native route and media receipts.

```powershell
$Root = Join-Path $PWD '.qa-evidence/ART-04B/retest'
powershell -NoProfile -File dev/fixtures/art_04b/run.ps1 -Mode verify -Destination (Join-Path $Root 'native')
powershell -NoProfile -File dev/fixtures/art_04b/run.ps1 -Mode orthographic -Destination (Join-Path $Root 'orthographic')
powershell -NoProfile -File dev/fixtures/art_04b/run.ps1 -Mode perspective -Destination (Join-Path $Root 'perspective')
python -B dev/fixtures/art_04b/source/review_plates.py .qa-evidence/ART-04/writer/candidate/native (Join-Path $Root 'native') (Join-Path $Root 'comparisons')
```

[Source art and prompts](../../dev/fixtures/art_04b/source/image-prompts.md) · [Registration and source checksums](../../dev/fixtures/art_04b/art/registration.json) · [Managed import procedure](../../.qa-evidence/ART-04B/writer/final/prepare-and-import.ps1)

A clean Git archive of the verified fixture revision began with an empty Godot cache. Five local LFS masters matched their committed hashes and all 12 rebuilt ART-04B runtime PNGs matched the committed bytes. The snapshot imported under the matching 4.7 build and launched the scene normally under Compatibility with a separate profile. [Cold-source procedure](../../.qa-evidence/ART-04B/writer/final/cold/cold-check.ps1) · [Cold-source receipt](../../.qa-evidence/ART-04B/writer/final/cold/cold-receipt.json) · [Launch log](../../.qa-evidence/ART-04B/writer/final/cold/launch.log)

The first route sent points below the viewport. Closer waypoints exercised the same physical path. Two early raster checks counted high-contrast rows as the full extent and underestimated the filtered boots at 60 px. The final test checks full raster extent and visible contrast independently. One preparation attempt reserved the cache twice before editor launch. The successful procedure assigns the cache lease solely to the import wrapper. Original failures and results are retained outside scratch. The held directories contain only empty profile or temporary folders and regenerable shader caches. [First route log](../../.qa-evidence/ART-04B/writer/test-a/native.log) · [Contrast check](../../.qa-evidence/ART-04B/writer/test-b/native.log) · [Outline check](../../.qa-evidence/ART-04B/writer/candidate/native/native.log) · [Cache reservation witness](../../.qa-evidence/ART-04B/writer/final/initial-import.txt) · [Scratch inspection](../../.qa-evidence/ART-04B/writer/final/held-scratch-inspection.json)

Storage job closed b49f04c18e3c4d2d8565bbf1eb7b8224 complete

Storage job closed 2599cd7e0f8641c2ad685b785a857226 complete

Storage job closed 1dd733529dbe47d191c1a8ec2df6959a complete

Storage job closed 268a2f87a38349b3aa4a92a12a25b38a complete

The evidence hash index lists 110 files relative to the repository root. Index SHA-256 `e68ee9d01abf6f07c4ed8170d58e6ed34fa645aae59a23d7d6c1f6339d2ac895`. [Hash index](../../.qa-evidence/ART-04B/writer/final/evidence.sha256)
