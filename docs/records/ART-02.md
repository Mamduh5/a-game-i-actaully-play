# ART-02 — World scale and camera calibration

**Status — OWNER-ACCEPTED visual calibration.** Codex authored the isolated preview on `art/v.01`. Base `afe83136e0e310c3954db0edd128ed30d78562d7`. Verified preview `4c56d9f1c7946eb7ca5c119d9a06f3d8fca365e2`. Original evidence record `9a8adf6abc560caa89b4f66ccdacfaa54d2a3816`. [ART-01 art review](ART-01.md)

<a id="art-02-owner-acceptance"></a>

## Owner acceptance · 2026-12-03

The owner accepts ART-02's visual calibration as the working art standard.

- Use realistic relative physical scale. Fantasy anatomy, creatures, architecture and supernatural phenomena can take the forms and sizes their designs call for.
- Use a **1.8 m** adult human reference, **26.5 logical units per metre** and an implied **45° oblique top-down** perspective.
- At **1920 × 1080**, target approximately **75 px** of visible adult character height by default and approximately **60–90 px** across limited player-adjustable zoom.
- Preserve the authored scale of gigantic entities and structures when they extend beyond the viewport. Maintain player visibility, readable attack geometry, consistent ground anchors and appropriate occlusion handling.
- Use **60,000 logical units** or **ten minutes** at the measured **100 u/s** baseline as the initial world travel target. Navigable route distances and full-world capacity remain unverified.

Production camera integration and the technical limitations below remain open. [Authoritative art direction](../GDD.md#gdd-art-scale) · [Shared art scale](../ART_SCALE.md)

## Measured baseline

The runtime represents ground positions as realm-local X/Y scalar doubles and displays them through a 2D stage. The inspected code and contracts define logical units and art texel density without a metres conversion. Fresh, unmodified player movement starts at **100 u/s** or **1.6667 u per 60 Hz tick** on open ground. `StarterEncounter` applies preparation bonuses and current combat and voluntary modifiers. `RunParty` submits the step to `PlayerControlState`, which normalizes cardinal and diagonal axes and calls the realm sweep. The starter actor occupies a radius-14 u circle, centered on its ground point against terrain segments and other eligible blockers. [Realm coordinates](../TDS.md#tds-performance) · [Speed and normalized inputs](../../src/controls/player_control_state.gd#L5) · [Seat geometry and base speed](../../src/run/starter_encounter.gd#L179) · [Authority step](../../src/run/starter_encounter.gd#L671) · [Circle against blockers](../../src/spatial/realm_geometry.gd#L441)

The current solo encounter follows the player with a uniformly scaled `Node2D` at **1.9×** on a 1280 × 720 canvas. On a matching 1920 × 1080 window, the project's canvas-items stretch adds 1.5×, yielding **2.85 screen px/u**. The live encounter draws a geometric marker from the fighter's radius, about **79.8 px in diameter** at 1080p before outlines and shadow. `StarterEncounterView` receives filtered fighters and combat cues and maps pointer positions back through the inverse display transform. WP15's `VisualAsset` is the replaceable sprite interface used by the art fixtures. ART-01's preview draws its own optional 12 u reference circle. [Solo scale and camera follow](../../src/app/solo_starter_run.gd#L238) · [Per-tick stage framing](../../src/app/solo_starter_run.gd#L399) · [View and pointer projection](../../src/presentation/starter_encounter_view.gd#L62) · [Project viewport](../../project.godot#L23) · [VisualAsset](../../src/presentation/visual_asset.gd) · [ART-01 reference circle](../../dev/fixtures/art_01/preview_actor.gd)

| Undying quantity | Measured value |
| --- | --- |
| Transparent key art | 522 × 1,533 texels, with 499 × 1,512 texels of nonzero-alpha content |
| Body atlas and frame canvas | 1,360 × 1,008 texels, arranged in 15 cells of 272 × 336. One canvas occupies 34 × 42 projected u. |
| Front idle visible bounds | Nonzero alpha `x=[91,182)`, `y=[31,303)`, 91 × 272 texels. At alpha ≥ 128/255, `x=[92,181)` and `y=[32,302)`, 89 × 270 texels or **11.125 × 33.75 projected u**. |
| Pose-to-pose height | The 15 imported body cells span **268–296 texels** at alpha ≥ 128/255. The plant-to-plant stride is 490 ms across four frames per facing. |
| Ground registration | The shared foot pixel is `(136,294)`. The front idle silhouette runs from 32.75 u above that anchor to 1 u below it. `bind_view` uses an uncentered sprite with offset `−foot_pixel` and scale `1 / pixels_per_unit`. |
| Body, contact and attachments | At 26.5 u/m the front idle art is about 0.42 m wide in screen X. The 28 u gameplay disk spans about 1.06 m on the ground. The front idle near weapon socket is `(−3.375, −15.125)` projected u from the foot. The ART-01 preview updates the socket with each posed frame and reflection. |

[Atlas resource](../../dev/fixtures/art_01/runtime/perfect_vessel.tres) · [Pose registration](../../dev/fixtures/art_01/source/pose-register.json) · [Runtime sockets and animation](../../dev/fixtures/art_01/preview_actor.gd)

## Preview and controls

Run [calibration.tscn](../../dev/fixtures/art_02/calibration.tscn) as the current scene with **F6** in Godot 4.7. The pinned standalone command runs from the repository root.

```powershell
$Engine = 'D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64_console.exe'
& $Engine --path $PWD.Path 'res://dev/fixtures/art_02/calibration.tscn'
```

| Control | Action |
| --- | --- |
| WASD or arrows | Walk at baseline speed using the starter circle and sweep. |
| Tab, R | Cycle the scale yard, doorway course and ancient tree. Reset at the current station with R. |
| 1, 2, 3, 0 | Compare 60, 75 and 90 px, then the current solo scale applied to the same preview. |
| I, G | Toggle 150 px inspection. Show ground anchors, blockers, the starter disk, the front-idle sizing box and the posed near weapon socket. |
| O, T | Toggle the foreground fade and the yard's static Siphon and ground-strike samples. |

Each station fits a 36 × 28 m practice plot and uses the actual ART-01 actor. The yard arranges the house, two-storey building, doorway, crate, ordinary tree and four enemy heights. The tree station opens at 48 px so the full 25 m tree and the 1.8 m figure fit in a single image. The reference silhouettes and their obstacles belong to the fixture. `Windows Player` excludes `dev/*`. [Scene](../../dev/fixtures/art_02/calibration.tscn) · [Player filters](../../export_presets.cfg#L9)

## Camera and clearance results

The accepted art ruler is **26.5 u/m**. Dividing the recorded 33.75 projected u by `1.8 × cos(45°)` gives 26.52 u/m before rounding. The preview compresses ground depth by `sin(45°)` and uses `cos(45°)` for upright art height. The Undying already carries its perspective in the painted frames. Placement projects its ground point and leaves the sprite's aspect ratio intact. A uniform stage transform changes the viewing scale. Ground-foot sorting determines the foreground, and a conservative overlap test can fade wall and tree artwork. The fixture draws to an actual 1920 × 1080 Compatibility SubViewport, with 1280 × 720 design coordinates, and fits that texture to the editor or game window. [Projection code](../../dev/fixtures/art_02/scale_reference.gd) · [Godot SubViewport](https://docs.godotengine.org/en/4.7/classes/class_subviewport.html) · [Godot ground-foot sorting](https://docs.godotengine.org/en/4.7/classes/class_canvasitem.html#class-canvasitem-property-y-sort-enabled)

| View | Stage scale on 1280 × 720 | Native px/projected u | Front idle sizing datum | Contrasting body rows |
| --- | ---: | ---: | ---: | ---: |
| Wide | 1.1852× | 1.7778 | 60 px | 61 px |
| Default | 1.4815× | 2.2222 | 75 px | 76 px |
| Close | 1.7778× | 2.6667 | 90 px | 92 px |
| Current solo scale | 1.9000× | 2.8500 | 96.19 px | 98 px |
| Inspection | 2.9630× | 4.4444 | 150 px | — |

The pixel comparison hides the actor for a paired frame and counts rows with a luminance difference above 0.13 in its sizing region. Filtered edges account for the small variation from the half-alpha projection. The 60 px view retains the coat and hair silhouette. At 75 px the face direction and split coat read more clearly beside the crate and the doorway. At 90 px the footwear and shoulders are clearer and the field narrows. Across 268–296 texel poses the nominal close height varies from 89.3 to 98.7 px. The owner accepted the approximate visual targets. Production zoom still needs verification across pose and enemy-crowd extremes.

The three yard views frame the same projected scene. Across 60, 75 and 90 px, the full-frame X coverage is 1,080, 864 and 720 u respectively. Before fixed preview chrome, the projected ground-depth coverage is about 859, 687 and 573 u. The 90 u Siphon circle and 24 u strike sample read as distinct ground ellipses. Their horizontal diameters at the default view are 400 and 107 px. The planted actor and the pitched roof and doorway are visually consistent at the same ruler. Ground depth makes the house's silhouette extent taller than its upright ridge contribution. The yard keeps the warning samples above scenery for inspection. Actual threat rendering, cover and eligibility still need parallel play evidence when a production camera is wired. [Siphon tuning](../../src/catalog/starter_combat_rules.gd#L44) · [Starter strike dimensions](../../src/app/solo_starter_run.gd#L221)

Each traversal trial applies ordinary fixture key input for 72 ticks from 42.4 u south of the plane. The 1.35 m door (35.775 u) and 1.80 m passage (47.7 u) both reach −77.60 u. The 1.00 m gap (26.5 u) stops the disk at +4.52 u. An off-center approach directly at the door jamb stops at +14.00 u. A second doorway traversal supplies the pictured far-side pose. In the enlarged view, the threshold stays anchored and the lintel can briefly obscure the body as it passes. The tree pair shows an actor hidden by the opaque trunk and legible behind the faded one. The fade resets when the actor is in front of or beside the trunk. Both tree frames use the same trunk collider and actor position.

## World-size feasibility

At 100 u/s, the accepted art ruler translates the baseline to about 3.77 m/s. This table assumes continuous travel at full baseline speed. Stops, combat and detours consume run time independently.

| Moving time | Path length | Approximate physical length |
| --- | ---: | ---: |
| 30 seconds | 3,000 u | 113 m |
| 1 minute | 6,000 u | 226 m |
| 3 minutes | 18,000 u | 679 m |
| 5 minutes | 30,000 u | 1.13 km |
| 10 minutes | 60,000 u | 2.26 km |
| 20 minutes | 120,000 u | 4.53 km |

The owner accepted **60,000 u** as the initial start-to-boundary travel target. Using that length as a straight-line radius gives a planning envelope **120,000 u across** (about 4.53 km). A centered square of that span yields 10 minutes to the middle of a side and about 14:09 to a corner. The central reference point is a measurement origin. Currently the solo composition starts 78 u west of the first regional anchor's center. [Solo start placement](../../src/app/solo_starter_run.gd#L160) · [Interconnected geography and route choices](../GDS.md#gds-world)

Measure walkable route length between the spawn and each intended boundary approach separately from straight-line separation. If the shortest traversable route is the 10-minute criterion, keep the 60,000 u route budget and set the straight-line radius from the measured route-to-line ratio. For example, an unvalidated 1.25× ratio gives 48,000 u of geometric separation. An exploration route can add another 60,000 u of traveled length through branches, loops and returns. That would make the longer route about 20 minutes before fights or pauses. Check those durations against landmark pacing and the 25:00 Collapse clock on varied seeds. [Run pacing and Collapse](../GDS.md#gds-scaling)

| Area | Verified architecture and implication for this estimate |
| --- | --- |
| Coordinates and generation | 60,000 u lies inside the topology lookup's ±1,000,000 u coordinate check. WP16's current 256 u modules occupy a six-cell ring with a guaranteed gateway appendage and up to nine optional attachments. Its base ring spans 768 × 512 u. The 10-minute target is about 234.4 current module widths one way. A naive dense 469 × 469 fill at that resolution would need about 220,000 modules. Generation currently realizes every manifest seam as geometry and checks starter clearance. Carry the travel envelope as a planning target and allocate meaningful traversable modules within it. [Generation, realization and bounds](../../src/world/world_topology.gd) |
| Navigation and culling | The route graph creates 49 interior waypoints for each module, connects the seams and certifies link clearance against geometry revisions. A dense square at the estimate would have about 10.8 million interior waypoints. The realm broad phase uses 128 u cells and switches to a full proxy scan for large query windows. The solo view draws its current module and scopes actors and warnings by sight and blocker geometry, with a 420 u maximum sight range. These are spatial filters. Whole-overworld navigation, region loading and broad-phase/query cost at the proposed footprint remain unmeasured. [Route graph](../../src/world/world_route_graph.gd#L41) · [Spatial index](../../src/spatial/realm_spatial_index.gd#L5) · [Solo floor preparation](../../src/app/solo_starter_run.gd#L399) · [Visibility checks](../../src/run/starter_encounter.gd#L960) |
| Offscreen simulation | Host time and inhabited regions advance independently of presentation. WP18 passed functional full-step parity. Event advancement remains disabled. The accepted lazy-entry case is a provably dormant optional realm with reserved identity and entry/exit, while ongoing occurrences and effects still require stepping. Published dense p95 costs of 26.03–31.95 ms exceeded a 16.67 ms tick budget on the recorded load. WP37 owns host capacity verification with split parties and dense regions. [Offscreen requirements](../TDS.md#tds-nav) · [WP18 disposition](WP18.md#wp18-functional-closure-disposition) · [WP37](../IMPLEMENTATION_PLAN.md#wp37) |
| Persistence and peers | The run checkpoint retains the generation revision and realized manifest, shared 32 u discovery cells, shortcut and other consequential state across view changes. Restore checks the generated topology against the checkpoint. Native views keep realm/observer eligibility and the authority's epoch and tick. Current `RecipientView.pack` can include the explored list verbatim, and reliable assembled view/baseline transfers are capped at 128 KiB. A dense 469 × 469 grid has roughly 14 million possible exploration cells. Test the actual exploration history, retained states, entrance/revisit paths and filtered payload sizes on multiple native seats before setting production module budgets. [World checkpoint](../../src/world/world_exploration.gd#L537) · [Topology restore](../../src/world/world_topology.gd#L141) · [Scoped exploration payload](../../src/replication/recipient_view.gd#L100) · [Transfer cap](../../src/replication/replication_chunks.gd#L8) |

The distance fits the coordinate envelope. The dense module count, route graph, discovery payload and simultaneous inhabitants make production feasibility conditional on representative route and split-host measurements. Navigable route distances and full-world capacity remain unverified. GDS D2 leaves final geography, world dimensions and traversal placements open. The number and shape of regions, mandatory connections, final route targets, tall-scenery cutaways and device-specific readability remain open. [Open geography details](../GDS.md#gds-open) · [Native and Web evidence](../QAS.md#qas-media)

## Focused verification and retained evidence

- The clean archive of `4c56d9f1c7946eb7ca5c119d9a06f3d8fca365e2` passed the two-step SQLite bootstrap and cold import with Godot `4.7.stable.official.5b4e0cb0f`. The bootstrap reported one suspended `_enter_tree` reload warning. The second import completed without an error and registered the SQLite extension.
- The focused GUT run passed **48/48 tests, 5,168 assertions** across player controls, generated topology and the starter encounter. Native injected keyboard events exercised both binding styles and the public zoom, station, overlay and fade controls. Cardinal and diagonal movement each traveled **100.00 u in 60 ticks**. The native paired-frame measurement found **0** contrasting body pixels behind opaque cover and **3,680** under the fixture fade for the same pose.
- The exact two OpenRaster masters matched their Git LFS identities and all six ART-01 derivatives reproduced byte for byte. The candidate adds only the excluded ART-02 fixture and art-scale documentation. Production source, project/export configuration, ART-01 and the `dev` and `main` refs match their starting revisions. Existing Player exclusion evidence applies to the excluded fixture scope. [Proportionate regression](../QAS.md#qas-risk) · [WP15 Player evidence](WP15.md#evidence-index)
- The direct scene launch exited successfully without script errors. Visually inspected all nine 1920 × 1080 captures from the native Compatibility run on Intel UHD Graphics 620. This is a Windows art-fixture verdict. Browser, dense live combat, navigation of a full-size map and split-peer capacity remain open.

The recorder uses buffered Godot key events on the same fixture input path as interactive play. Import with [the managed wrapper](../../tools/import_project.ps1), then record from the repository root with the pinned `$Engine` above and a fresh evidence path.

```powershell
$Evidence = '.qa-evidence/ART-02/review'
python -B tools/storage.py run capture --task 'ART-02 review' --role reviewer --output $Evidence --bytes '.=67108864' --bytes "$env:APPDATA=134217728" -- powershell -NoProfile -File dev/fixtures/art_02/record.ps1 -Godot $Engine -Destination $Evidence
```

| File under `.qa-evidence/ART-02/writer/` | SHA-256 |
| --- | --- |
| [Wide 60 px](../../.qa-evidence/ART-02/writer/native/01-wide-60.png) | `071ced2f9daf0c20429052c8139a047f27a2993d3e3ad3c0de273af1bbf07d64` |
| [Default 75 px](../../.qa-evidence/ART-02/writer/native/02-default-75.png) | `9438a3a075704d18e899f1920d5f141fdd7b9595e59ef9ad0451008c5471f965` |
| [Close 90 px](../../.qa-evidence/ART-02/writer/native/03-close-90.png) | `85b969fd11c59d669cb59f5f1fc40abeed378947d36edce0c6711bafbdfb32e4` |
| [Current solo scale comparison](../../.qa-evidence/ART-02/writer/native/04-current-solo-scale.png) | `7848e98c7bc12d9c06ef6fb3850dcb0ca061f8df327c081f568cae905f99cfc9` |
| [Doorway inspection](../../.qa-evidence/ART-02/writer/native/05-doorway-detail.png) | `b69ddf46654c66b5899d77c874087bedfed1be3023f67a22dc4d8e747dcc1769` |
| [Passage crossing and clearance](../../.qa-evidence/ART-02/writer/native/06-passage-crossing.png) | `6d378d6020730c0aa43ad60a41dd2d7cb7e88c7b92b3f87efcfa5ac0a47602cc` |
| [Ancient tree scale study](../../.qa-evidence/ART-02/writer/native/07-ancient-tree-study.png) | `712ac4346c9a42a74dc6e9278ec08a7e6ebd583df72d017533535a90c3ed99f7` |
| [Opaque trunk inspection](../../.qa-evidence/ART-02/writer/native/08-ancient-opaque.png) | `abbee759a251687e5304ad5da243f63c22df77725850f88610fee38145f2fcc3` |
| [Faded trunk inspection](../../.qa-evidence/ART-02/writer/native/09-ancient-faded.png) | `3c12f4b707bad54947ffc39e475d3b0e1b6dfed819bd41111d2527a58597dcb9` |
| [Native calibration receipt](../../.qa-evidence/ART-02/writer/native/calibration.json) | `93df4d9d77a390d89ad23fe76db4931de2269b267ceebbb6839cd9f8c9b53303` |
| [Native log](../../.qa-evidence/ART-02/writer/native/native.log) | `4a6aa696c58ee4d38e7d9d5654e8e2b261096cc57e2a74191704b9340383c3ce` |
| [Direct scene launch](../../.qa-evidence/ART-02/writer/scene-launch.log) | `539268ed7fb56d8d3d1e63b920fa7b7c8399f331c853abf1ee4749662d0332c8` |
| [Bootstrap log](../../.qa-evidence/ART-02/writer/bootstrap.log) | `c01bdc3e1b1cf64230e1790625a4494c4c805f7c401aa8e74c49b78642523ca6` |
| [Import log](../../.qa-evidence/ART-02/writer/import.log) | `9ae827d831ce03e558c2abf7c908681a17034f1dd8d1df29b2014b437cf1816c` |
| [Focused GUT log](../../.qa-evidence/ART-02/writer/focused-gut.log) | `2b7596bae3101435f8eaf3f6f079aaee3df4096072259447fe179f6df1178d75` |
| [Focused JUnit](../../.qa-evidence/ART-02/writer/focused-gut.xml) | `926074a260982b006868ab607064962161aeb4e3103ce77ce45069c316a96ab9` |
| [Candidate and asset checks](../../.qa-evidence/ART-02/writer/asset-checks.log) | `848eb162049078be71d27e899a2687a37657d12d84ef108f2cd04618f76f9a34` |
| [Derivation check](../../.qa-evidence/ART-02/writer/derived-art.log) | `134545ebe9ed3e807a1eece139d2f1bda03b9fc90e218b94dc90b796a6a58c0c` |

## Storage reconciliation

Startup preflight passed with zero open jobs. The clean managed verification retired 111,705,052 logical bytes of scratch and kept the logs, hashes, receipts and rendered frames above. The first native attempt detected two fixture script parse errors before scene load. The final candidate corrected both and passed the same path. The initial phase's diagnostic text survives in [native-a/native.log](../../.qa-evidence/ART-02/work/native-a/native.log), SHA-256 `71cd0aaa458ff58eee9aa391d8c93df9faef1df1924b5c59f6a667a938c99925`. The held scratch contains duplicate diagnostic text and disposable shader caches. The later iteration showed label overlaps and excess foreground fade at the tree edge, which the final captures resolve.

Storage job closed 7162f06b60ce43a6938af2a9ecde5656 complete
