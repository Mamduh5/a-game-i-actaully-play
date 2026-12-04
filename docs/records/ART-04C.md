# ART-04C — Awaiting Owner Living World Review

The owner accepted The Blind Impression, The Root Vault, The Counterweight Hall and The High Pools as the environment art direction. ART-04C adapts The High Pools into a connected perspective site on `art/v.01`. The owner-selected reference guides the material language and composition. Codex authored the isolated fixture from `9baacfafe8221a4f648f07d7fdc938757ef2aa70`. [Accepted environment concepts](ART-03R-environments.md) · [Art direction](../ENVIRONMENT_ART.md) · [Spatial benchmark](ART-04B.md)

## Play

Run from the repository root with the pinned Godot 4.7 installation.

```powershell
powershell -NoProfile -File dev/fixtures/art_04c/run.ps1
```

Walk with **WASD**, the **arrow keys**, or **right-click** on dry ground. **Z**, **X**, and **C** select the 60, 75, and 90 px lenses. **T** shows temporary combat warnings, **M** holds water and wind, **H** hides controls, **R** resets the camera and traveler, and **Esc** closes the fixture.

From the paper bench, follow the right bank of the pool toward the waterfall. Enter the dry grotto immediately to the right of the falls and let the overhead rock reveal the traveler. The ridge to the east is reachable by the gentler approaches at both ends. The narrow face between them is solid.

[Exploration recording](../../.qa-evidence/ART-04C/writer/final/exploration/high-pools-exploration.mp4) · [Stationary water and wind](../../.qa-evidence/ART-04C/writer/final/stationary/high-pools-stationary.mp4) · [Combat-readability recording](../../.qa-evidence/ART-04C/writer/final/combat/high-pools-combat.mp4)

[Concept compared with native play](../../.qa-evidence/ART-04C/writer/review/concept-and-playable.png) · [Bank, grotto and overlook](../../.qa-evidence/ART-04C/writer/review/traversal.png) · [Ground warnings at all three lenses](../../.qa-evidence/ART-04C/writer/review/combat-lenses.png) · [Wide gameplay view](../../.qa-evidence/ART-04C/writer/final/verify/13-wide-view.png)

## Construction

| Part | What the fixture uses |
| --- | --- |
| Continuous terrain | One authored mesh with a river bed, dry paper bench, two grades and a stepped escarpment. The preview samples the exact same triangles for the feet, click picking and ground marks. Stone footprints, pool edges, the steep scarp and grotto walls supply a single local set of swept contacts. |
| Local composition | The placed rock beds, channel lip, overhang, pine stop, two exits from the shelf and quieter bench form one site. Near and far scale stones share the same 1.55 m model dimensions. The grotto has a 3.85 m opening and 2.86 m clearance at the crown. Thirteen pine placements use roughly 6–11 m tall trees. The traveler uses the 0.53 m radius starter footprint. |
| Reusable artwork | Separate plates cover dry and wet slate, soil, cotton paper, pigments, six plant families, two windswept pines, water elements and six weathered deposits. The ImageGen originals, five independently editable OpenRaster masters and 24 derived textures are retained. The existing Undying frames and foot registration supply the temporary player art. |
| Animation and depth | Warm side light casts onto the same 3D ground that the traveler uses. Curved falling-water meshes, depth-tinted pool surfaces, irregular ripple crests, painted froth, drifting translucent spray and root-anchored foliage motion share one presentation clock. The grotto withdraws only around the traveler's projected position and retains its cast shadow. |
| Potential composition inputs | Terrain widths, slope and contact data, matched surface seams, plant roots and clearances, cave entrance metadata, water endpoints, shading classes and stable texture references. The site placements are authored in the fixture. |

[Terrain and authored elevations](../../dev/fixtures/art_04c/terrain.gd) · [Stone profiles and grotto](../../dev/fixtures/art_04c/geology.gd) · [Animation components](../../dev/fixtures/art_04c/water.gd) · [Source plates, editable masters and prompts](../../dev/fixtures/art_04c/source/image-prompts.md)

Edit the named OpenRaster layers in a compatible editor. Keep each layer in its assigned source cell. Run `python -B dev/fixtures/art_04c/source/derive.py` to update the runtime textures or pass `--check` for a byte comparison. The derivation uses the raw plates to initialize a missing master and reads the saved masters for normal exports.

## Native verification

Fixture candidate `2f8c7cb599c4cc5c77872d3e02a6e1aa995706fb` imported from a cache-free archive and launched normally under `4.7.stable.official.5b4e0cb0f` with Compatibility. Ten local LFS masters matched their committed hashes, including all five new masters. Rebuilding reproduced all 24 texture files. Native verification passed 121 checks and 32 input arrivals. [Native measurements](../../.qa-evidence/ART-04C/writer/final/verify/verify.json) · [Clean-source procedure](../../.qa-evidence/ART-04C/writer/cold-check.ps1) · [Cold receipt](../../.qa-evidence/ART-04C/writer/final/cold-receipt.json) · [Normal launch log](../../.qa-evidence/ART-04C/writer/final/launch.log)

The three local H.264 recordings were fully decoded and sampled at 1280 × 720 and 30 FPS. The exploration loop lasts 38.50 seconds, the fixed 60 px view lasts 15.13 seconds, and the combat swatches last 12.67 seconds. The exploration recording passed its 73 checks and 30 input arrivals. [Exploration playback sampling](../../.qa-evidence/ART-04C/writer/review/playback-exploration.png) · [Fixed-camera sampling](../../.qa-evidence/ART-04C/writer/review/playback-stationary.png) · [Combat playback sampling](../../.qa-evidence/ART-04C/writer/review/playback-combat.png)

| Witness | Observed result |
| --- | --- |
| Approach proportions | The two identical 1.55 m stone spans projected to 104.57 and 68.30 px from the start. They reached 97.96 and 97.93 px at matched arrivals. |
| Elevation and contact | The route gained 4.05 m to the overlook, reached 4.64 m on the high shelf and returned on the south grade. The steep face, pool edge, grotto back and slate footprint each stopped an attempted sweep. |
| Perspective and character scale | The camera held 45° pitch. The three adult rulers measured 60, 75 and 90 px. The rendered Undying changed 60, 75 and 89 contrast rows against the bench. All four stride cels appeared. |
| Grotto reveal and lighting | The threshold restored the roof on exit. At the same inside pose, the intact roof hid all 73 actor contrast rows. Its local reveal made all 73 rows visible. The roof shadow remained in the scene. |
| Stationary environmental motion | Camera and foot were held. The paused pair matched byte for byte. Between animated samples, the waterfall, pool, foam and mist, and reeds changed 66.8%, 45.6%, 61.9%, and 19.0% of sampled pixels in their respective crops. The quiet paper crop had zero changed samples under the same threshold. |
| Combat readability | The disk and directional warning sit on the terrain and differ in shape and value from the environment. Paired renders with the swatches on and off show the disk at all three zooms. |

The timing captures used a 1920 × 1080 render in a 1280 × 720 native window on Intel UHD Graphics 620 with OpenGL 3.3, driver 31.0.101.2135, VSync off and a 120 FPS cap. Each static position sampled 120 completed frames. Wall intervals include frame processing and presentation overhead. Texture and allocator bytes are Godot's reported values.

| View | Median wall frame | p95 wall frame | Visible draws | Visible primitives | Texture bytes | Allocator bytes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Bench and waterfall | 21.18 ms | 22.84 ms | 255 | 125,036 | 64,230,271 | 98,754,766 |
| Overlook | 17.44 ms | 18.54 ms | 89 | 99,194 | 64,230,271 | 99,187,178 |
| Bench with warning swatches | 21.10 ms | 22.52 ms | 257 | 125,820 | 64,492,415 | 99,358,154 |

The fixture exceeded the 16.67 ms frame interval at p95 in all three views on this workstation. The bench has the highest visible draw count. Batching clustered plant and surface layers and measuring camera-dependent foliage and alpha overdraw are the next qualification points if the renderer advances. [Godot viewport render counters](https://docs.godotengine.org/en/4.7/classes/class_renderingserver.html#class-renderingserver-method-viewport-get-render-info)

## Integration and remaining review

The existing starter controls and swept geometry own the fixture's horizontal pose. A one-surface height sample places that pose in the local 3D view. Production integration would need elevation and traversal metadata in the existing world and navigation contracts, explicit presentation occlusion tied to committed poses, and focused native plus Web performance checks on populated scenes. The two combat markings are temporary readability swatches drawn on the terrain. They establish local contrast and depth behavior during the art review.

The native scene simplifies rock silhouettes, material transitions and the depth of fixed-yaw foliage compared with the painted High Pools reference. The opening view favors the bench and crops high crowns. The wide lens shows more of the source pool and shelf. Water movement and wind are presentation effects. Technical independent review of production integration and artistic owner acceptance are pending.

## Retained evidence

The [151-file evidence index](../../.qa-evidence/ART-04C/writer/evidence.sha256) covers the source art, editable masters and native observations. Its SHA-256 is `3873f43b6084fe7a0c697a83e6a0a54d950780c59c20f7f7fd23058212d8a1fb`. The first frame attempt hit a parser error. Subsequent route attempts exposed out-of-frame clicks and real contacts at the slate stones and south turn. The archive retest used shorter input waypoints and cleared the same contacts. The earlier logs and captures are indexed as original diagnostics. The failed jobs' locally inspected scratch held regenerable shader caches and temporary directories. The pre-existing ART-04B play claim remains held for its owning session.

Storage job closed 4544f5b91ead4dfda4c1cb38176a469b complete

Storage job closed 77d160aeaa964dd9a5a33ae4c7aecd73 complete

Storage job closed 3214ed5b6820447b9daf06c51fed529a complete

Storage job closed ff48c772037a49c9b56b2f310dac64b5 complete

Storage job closed 00564d4735e8417b8afcdaae3b551d11 complete
