# ART-04D — Awaiting Owner Regional Environment and Atmosphere Review

The owner accepted the ART-03R art direction and found the moving water in ART-04C effective. The owner withheld the production benchmark after reviewing the single-region slice. This review covers three authored sites on `art/v.01`. Codex wrote the fixture from `bf5f0cf542f74fa4390505a4ea28d816143e642b`. Regional art and atmosphere are awaiting owner judgment. [Accepted art references](ART-03R-environments.md) · [Previous High Pools evidence](ART-04C.md)

## Launch the regional review

```powershell
powershell -NoProfile -File .\dev\fixtures\art_04d\run.ps1
```

Use **1** for Primeval Wilds, **2** for Runic Expanse and **3** for Forgotten Lands. Each region opens in clear daylight. Move with **WASD**, the arrow keys or a right-click on the terrain. Use **4**, **5**, **6** for day, dusk and night, **O** to cycle continuously and **P** to blend the site's weather in or out. **Z**, **X**, **C** select the 60, 75 and 90 px adult lenses. **T** plays the ground-warning swatches, **M** holds environmental playback, **H** hides the labels, **R** resets your position and **Esc** exits. [Launcher](../../dev/fixtures/art_04d/run.ps1) · [Native control guide](../../.qa-evidence/ART-04D/writer/final/owner/frame/launcher-controls.png)

| Study | Places to walk | Living atmosphere |
| --- | --- | --- |
| **Primeval Wilds · The Root Vault** | Undisturbed root banks flank a connected clearing and a climb to an eastern fern shelf. | Rain falls through the canopy. Exposed fronds bend and the litter darkens where the soil is damp. |
| **Runic Expanse · The Counterweight Hall** | Walk through the stone intake arch and into the barrel vault, or take the ramp onto the oak gallery. | A draft at the hall opening carries suspended particles. The oak-spoked wheel turns on its hub and the bronze weight moves on its iron ways. |
| **Forgotten Lands · The Ash Causeway** | Cross the broken gate into a burial court, then come down beside old foundations into the dry meander. | Low silt drifts across the bed. Sparse dry plants move in the wind, and memorial slabs thin into graphite marks. |

## Owner review evidence

[Day, dusk and night across all regions](../../.qa-evidence/ART-04D/writer/review/regional-lighting.jpg) · [Reference paintings beside playable studies](../../.qa-evidence/ART-04D/writer/review/reference-comparison.jpg) · [Travel destinations and night warnings](../../.qa-evidence/ART-04D/writer/review/routes-and-warnings.jpg) · [Under the barrel vault](../../.qa-evidence/ART-04D/writer/final/verify/expanse-vault.png) · [High Pools pine contacts at all three lenses](../../.qa-evidence/ART-04D/writer/review/high-pools-root-contact.jpg)

Each recording starts with the camera stationary during lighting and weather changes, then shows ordinary movement. The three H.264 deliveries decoded in full at 1280 × 720 and 30 FPS. [Primeval Wilds](../../.qa-evidence/ART-04D/writer/final/owner/wilds/wilds.mp4) · [Runic Expanse](../../.qa-evidence/ART-04D/writer/final/owner/expanse/expanse.mp4) · [Forgotten Lands](../../.qa-evidence/ART-04D/writer/final/owner/forgotten/forgotten.mp4) · [Playback samples](../../.qa-evidence/ART-04D/writer/review/recording-playback.jpg)

Native verification on Godot `4.7.stable.official.5b4e0cb0f` passed 188 focused checks and 38 device-driven waypoint arrivals. The 45° lens matched all three ART-02 ruler targets. Identical 1.40 m markers foreshortened from about 91 to 66 px from the start and agreed within 0.12 px at matched arrivals. Sweeps stopped at the Wilds trunk, the Expanse arch pier and the Ash Causeway burial wall. The fern shelf and oak gallery rose 0.95 m and 1.13 m. The dry channel descent measured 0.54 m. [Native receipt](../../.qa-evidence/ART-04D/writer/final/verify/verify.json)

The fitted root profiles stayed below the sampled surface by 25 mm at 96 Wilds placements, 39 Forgotten Lands placements and 12 rendered High Pools pines. Hold froze the fixed-camera frames. Playback crossed intermediate lighting and weather states, and stationary captures recorded moving canopy rain, mechanical motion and drifting silt. The traveler and both warning shapes remained readable in the sampled night-weather clearing at all three lenses. [High Pools receipt](../../.qa-evidence/ART-04D/writer/final/legacy/legacy.json)

## Performance

The Compatibility viewport rendered at 1920 × 1080 in a 1280 × 720 Windows window on Intel UHD Graphics 620. Each entry is 75 native frames with VSync disabled. Times are observed wall-frame intervals. Draw calls are the visible viewport pass. Texture memory is the Godot rendering counter. [Godot render counters](https://docs.godotengine.org/en/4.7/classes/class_renderingserver.html#class-renderingserver-method-viewport-get-render-info)

| Region | Clear day p50 / p95 | Night weather p50 / p95 | Peak visible calls | Texture memory |
| --- | ---: | ---: | ---: | ---: |
| Primeval Wilds | 18.09 / 21.53 ms | 18.88 / 20.90 ms | 402 | 80.1 MiB |
| Runic Expanse | 16.51 / 20.46 ms | 18.28 / 20.84 ms | 523 | 67.5 MiB |
| Forgotten Lands | 15.40 / 16.84 ms | 17.34 / 21.00 ms | 285 | 73.5 MiB |

## Composition and sources

- Use the same sampled terrain triangles for the visible floor, foot placement, pick rays and planted-art contacts. Fit the opaque root edge across the asset's width. Extend visible foundations and rock bases below their lowest sampled contact. Give solid walls, large roots and stones matching swept contact footprints.
- Author vegetation in pockets. Use the asset's moisture range, slope limit and local clearance to choose suitable species. Leave a connected lane and a clearing between the root banks. Use deadwood, sparse scrub and a silt bed at the Ash Causeway. Its geography is one former burial site within the Forgotten Lands.
- Keep pigment density consistent in world metres across horizontal and inclined faces. Apply paper, soil and stone grain at distinct scales. Expose scuffed paper on travel surfaces and progressively thin the marks in the burial court. Place bronze, iron, oak and ashlar around their structural purpose in the hall.
- Use one traveller scale and stable height registration. Let foliage and the vault open near the traveller when they obscure the play space. Light each region through a moving directional source and material fill. Keep the hall lamp local. Put localized environmental animation behind readable actor and warning artwork.

The vertical art, timber and stone are authored components with editable sources. Biome traits, surface callbacks, paint projection, dimensional profiles and air presentation are separated from the explicit locations in each composition. ART-04C now fits its existing pine and small-plant root profiles to its original surface. Its moving pools remain the historical water study. [Editable artwork and provenance](../../dev/fixtures/art_04d/source/README.md) · [Ash Causeway reference](../../dev/fixtures/art_04d/source/references/ash-causeway.png) · [Shared root registration](../../dev/fixtures/art_common/terrain_anchor.gd) · [Regional composition](../../dev/fixtures/art_04d/site.gd)

## Production integration

The inspected `dev` revision was `f9744de011f41efa7de85c361f2bccd71be16262`. GDD and GDS establish regional identities and landmarks. The TDS and runtime put run time and realm geometry under the host. Day-night cadence and weather simulation remain unspecified in this revision. The review uses local presentation inputs. [Region design](../GDD.md) · [Technical responsibilities](../TDS.md#tds-decisions)

Future integration should take the region, topology placement and swept contacts from the authoritative realm. A production time or weather decision would supply a host-owned state, transition anchor and timing to the presentation on each peer. Existing recipient-scoped visibility and warning snapshots continue to determine what a player may see. The material and atmosphere components can consume these values once their production contract is approved. The fixture currently owns its local scene, playback and debugging cues.

## Limitations

- The approved paintings are the quality benchmark. Oblique routes can expose the depth limits of painted trunks and understory pieces, including hard joins between painted dry trees and modeled roots. Foreground forms crop some views during travel. The shaft, masonry joints and terrain relief in the playable scene retain less detail than their references. The Ash Causeway reference is a single original raster. The regional asset masters have editable layers.
- Traversal uses swept planar contacts and a rendered height sample. The stone vault has a local cutaway and an authored floor. The scope covers short routes within each site, physical scale and warning legibility. Production enemies, attack timing, material interaction, regional streaming, outdoor weather volumes and synchronized multiplayer playback require their owning production systems.
- Measurements describe pinned Windows Compatibility on the review machine. Larger scene budgets, browser presentation, network timing and long-duration performance remain open.

## Candidate and retained diagnostics

The performance and traversal candidate is `05e1a48b709338cc68e64dba6efae82a5eb3db3c`. The owner launcher is `9cba6a9e3b0b348ab90d3656cb0c7891d5173c3c` on local `art/v.01`. The launcher update changes help labels and adds a verification view. The first native attempt encountered a parser error. The next captured the root control consuming pointer clicks and sampled the zoom before drawing the updated camera. An additional run exposed moves beyond the bottom of a low-foot perspective frame. The passing native run used the regular input entry point, sampled the drawn camera and returned through visible clicks. [Parser log](../../.qa-evidence/ART-04D/writer/second-native/native.log) · [Pointer and lens receipt](../../.qa-evidence/ART-04D/writer/routing-native/verify.json) · [Reverse-route receipt](../../.qa-evidence/ART-04D/writer/native-verified/verify.json)

The cache-free owner revision recovered all 15 LFS masters by their committed hashes and reproduced the 26 fixture textures. It imported, launched normally and rendered all three sites using the review launcher controls. The first clean import encountered a GUT update lookup error. The successful repro staged the bundled GUT version table in the isolated editor profile for offline import. [Cold receipt](../../.qa-evidence/ART-04D/writer/final/owner/cold/cold-receipt.json) · [Clean-source procedure](../../.qa-evidence/ART-04D/writer/cold-check.ps1) · [First import log](../../.qa-evidence/ART-04D/writer/final/cold/import/import.log)

The local evidence index covers 256 source, master, diagnostic and review files. Its SHA-256 is `e35bc32354dc9924aed172af196a60286ee240b2a830fbe6897b595a0ed32da9`. [Evidence index](../../.qa-evidence/ART-04D/writer/evidence.sha256)

Storage job closed d132aaad57e642608eebd7fada92a4ae complete

Storage job closed 252b2135ac084d9d8b002db49906e852 complete

Storage job closed b0499a58515543c18c61a12ed04caaa7 complete

Storage job closed d40a76ec38264b28bf30b6d67392a83e complete

Storage job closed 61ea45a499884d7caee8d02c3cab5973 complete
