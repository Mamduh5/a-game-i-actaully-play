# ART-04H — Awaiting Owner Independent Art Direction Review

**Kite Weir, Runic Expanse.** The wind instrument straddles the old spill court. A raised stone bridge and a lower ford make a loop along both banks, with a climb onto the west scree shelf. The open court leaves room to move around attacks from three directions.

[Play Kite Weir](<../../../Play Kite Weir.cmd>) · [Continuous walkthrough](../../../writer/movie/kite-weir-gameplay.mp4) · [Day and night](../../../writer/stills/day-and-night.png) · [Combat in both lights](../../../writer/stills/combat-day-and-night.png)

WASD, arrows or left-click move. N changes the light, E starts the encounter rehearsal, Space draws a practice strike, K switches Full and Reduced, 1–3 zoom, H toggles the controls and Esc exits. Run [run.ps1](../../dev/fixtures/art_04h/run.ps1) from the isolated checkout with the pinned Godot 4.7 installation.

## Art direction

The torn Prussian-blue sails and thin graphite cables hold the eye above the crossing. Slate fins and wind-pruned branches frame the margins. Silt and survey scratches thin out into exposed ivory paper in the court. Moving watercolor follows the recessed channel and blue pigment spreads into the night palette. Copper, rust pencil and four lamps indicate human construction. Opaque silhouettes set the depth order, and a stippled reveal opens only when a card crosses the player’s sightline.

The Met’s graphite and watercolor studies informed the separate values for dry strokes, transparent washes and exposed paper. The Might of Merchants developer’s paper-to-game work informed the use of independent illustrated pieces. Klei’s living scenery and Riot’s space to move under pressure supplied review criteria. [The Met on graphite](https://www.metmuseum.org/perspectives/materials-and-techniques-drawing-graphite) · [The Met on watercolor](https://www.metmuseum.org/perspectives/materials-and-techniques-drawing-watercolor) · [Might of Merchants production post](https://www.reddit.com/r/indiegames/comments/svi2ju/) · [Klei](https://www.klei.com/games/dont-starve-together) · [Riot’s Swarm overview](https://www.leagueoflegends.com/en-gb/news/game-updates/anima-squad-2024-everything-you-need-to-know/)

## Editable sources

The five OpenRaster masters keep separately registered props, swatches and sail layers. The built-in image generator produced five original plates from text-only briefs. A repeatable packaging pass isolates mattes and crops, and prepares wraparound pigment swatches. The underlying drawings remain raster layers. The terrain, paving, channel, art pivots and test footprints are authored in metres. The glTF is a direct export of the running scene’s three structural meshes. [Masters and recipe](../../dev/fixtures/art_04h/source/README.md) · [Exact prompts](../../dev/fixtures/art_04h/source/provenance.json) · [Layout source](../../dev/fixtures/art_04h/site.gd) · [Editable geometry](../../../writer/stills/kite-weir-geometry.glb)

Use this hybrid construction for the next hand-authored location if the owner approves the direction. Keep terrain and crossings in measurable geometry. Commission a graphite and watercolor environment illustrator to paint variant silhouettes, stronger contact transitions and pose sheets. Krita can edit the current layered masters and a glTF-capable DCC can edit the meshes. Fixed-facing cutouts and the single articulated-looking sentinel pose suit the fixed oblique view. A wider camera range would need additional art angles, and full animated enemies would need animated source layers.

## Native evidence

The 45° perspective uses the 1.8 m human ruler and 26.5 logical units per metre. At 1920 × 1080 the registered idle silhouette measured **59, 74 and 88 px** across the three zoom settings. The 34-check run exercised keyboard and click movement, the four reused walk frames, one line-of-sight occluder, the sealed bank, the **1.39 m** shelf and both crossings. In the court, two round warnings and a narrow lane share the ground with three approaching silhouettes. The rehearsal uses fixture contacts and timing. The 18-check movie is one continuous **38.5-second** route of **108.68 m**, captured at 1280 × 720, 30 FPS and fully decoded after encoding. [West shelf](../../../writer/stills/03-west-overlook.png) · [Bridge](../../../writer/stills/06-crossing-the-bridge.png) · [Ford](../../../writer/stills/07-the-ford.png) · [Native receipt](../../../writer/stills/stills.json) · [Playback review](../../../writer/movie/playback-review.png)

The timing run sampled 240 presented frame intervals per setting after 45 warm-up frames, using the open court with the rehearsal active. Godot 4.7 Compatibility, Intel UHD 620 driver 31.0.101.2135, 1920 × 1080 render, VSync off. Reduced uses the same layout with fewer small plants and motes and disables MSAA. Texture residency was 107.7 MiB in Full and 76.1 MiB in Reduced. RTX 3060 remains the intended Full minimum subject to separate validation. [Raw timing](../../../writer/timing/timing.json)

| Setting | Median frame | 95th-percentile frame | Peak view draw calls |
|---|---:|---:|---:|
| Full day | 15.60 ms | 18.74 ms | 120 |
| Full night | 15.50 ms | 17.34 ms | 119 |
| Reduced day | 10.55 ms | 12.15 ms | 74 |
| Reduced night | 10.75 ms | 12.70 ms | 74 |

## Revision and retention

Codex authored candidate `a6bfc7f26566f36b24cefb05053e860b81ae5aee` from `85890d6c2550ed0a54e61d1d59f6a450d452c1eb` on `art/art-04h`. The source changes live under `dev/fixtures/art_04h/`. A cold import and headless launch from an exact source archive passed. The isolated checkout and evidence stay available for the owner’s review. [Cold launch log](../../../writer/cold/scene-smoke.log) · [Asset checks](../../../writer/stills/asset-verification.json) · [Evidence SHA-256 manifest](../../../writer/evidence.sha256)

Two development runs exposed a stall and then a path through the east flood gauge’s footprint. The scene now uses fixture-local native contacts with the approved body size and movement speed. The repeated route passed around the gauge and through both crossings. The original diagnostics remain in the writer evidence. Only disposable shader caches were left in the two jobs’ scratch. [First run log](../../../writer/rehearsal-01/native.log) · [Blocked approach receipt](../../../writer/rehearsal-02/stills.json)

Storage job closed dc531ef29a75427abecdc4d264519538 complete

Storage job closed 97a19ba570404eaab904238c9ef0826f complete
