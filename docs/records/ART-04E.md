# ART-04E — Awaiting Owner Runtime Artistic Fidelity Review

The owner found ART-04D useful as a regional demonstration and accepted its general day-night direction. The approved ART-03R Root Vault remains the artistic benchmark. ART-04E reconstructs one roughly 23 × 25.5 m playable clearing and passage on `art/v.01`. [Approved illustration](../../dev/fixtures/art_03r_environments/root-vault.png) · [ART-04D evidence](ART-04D.md)

## Play the Root Vault

```powershell
powershell -NoProfile -File .\dev\fixtures\art_04e\run.ps1
```

Move with **WASD**, the arrow keys, or right-click. **4**, **5** and **6** select day, dusk and night. **O** cycles lighting and **P** blends canopy rain. **Z**, **X** and **C** select the 60, 75 and 90 px lenses. The clearing leads through the two oak buttresses to a raised bend. The launcher uses the existing camera, terrain pick, swept movement, Undying, atmosphere controller and rain presentation. [Launcher](../../dev/fixtures/art_04e/run.ps1)

## Where fidelity was lost

| Observation in ART-04D | Construction change tested in ART-04E |
| --- | --- |
| Painted buttress cards shared the camera view with separate coarse roots and trunks. Their edges could read as competing shapes, especially during travel. | Authored cross-sections form closed meshes with joined trunks, flares, small roots and recessed scars. The sculpt bake registers the lower sections to the terrain. |
| Bark inherited a projection aligned to the world. The first replacement bent the texture at each pixel and swirled at junctions. The next bake followed loft sections but repeated portions of the bark into bands. | The final grain charts use continuous distance along each branch. Texture seams split UVs while preserving the welded shape and its surface normals. Near blended forks carry localized moss pigment. |
| The ground palette repeated across long shoulders. Tall shadows and similar plant clusters made the playable scene read more uniformly than the illustration. | A worn-paper lane passes through separate leaf duff, moss and schist. An offline contact mask shades the soil beside the actual root shapes. Planted fronds, fungus, high leaves and the exposed trail have distinct scale, pigmentation and motion. |

Compatibility can render the authored surfaces and direct canopy shadows. It lacks directional PCSS, renderer decals and volumetric fog, so this study uses depth-dependent pigment for distance, ground-following leaf meshes and the sampled contact mask. Figure scale, tree placement and grain distortion were construction decisions within the existing renderer. [Godot Compatibility feature table](https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html)

## Review evidence

[Illustration, ART-04D and ART-04E at matched display scale](../../.qa-evidence/ART-04E/writer/review/construction-comparison.jpg) · [Day and night from the same two locations](../../.qa-evidence/ART-04E/writer/review/matched-lighting.jpg) · [Continuous Root Vault walkthrough](../../.qa-evidence/ART-04E/writer/final/recording/root-vault.mp4)

The two runtime comparison images share the 45° perspective, 75 px adult ruler and starting viewpoint. Material crops first fit the images to the launcher's 1280 × 720 display. The 16.23 s walkthrough decoded in full at 1280 × 720 and 30 FPS. It follows the same physical ground and lighting controls through the clearing, the root passage and a partial return in night rain. [Playback samples](../../.qa-evidence/ART-04E/writer/review/continuous-playback.jpg)

The pinned Godot `4.7.stable.official.5b4e0cb0f` run passed 53 focused checks and six device-driven waypoint arrivals. The imported meshes retained all four closed sculpts and crossed below the terrain near all 14 measured toes. The 128 planted understory pieces met the sampled slope. The swept traveler stopped against the split oak, climbed 0.71 m to the bend, and remained visible in the matched night view. [Native receipt](../../.qa-evidence/ART-04E/writer/final/verify/verify.json)

| View at 1920 × 1080 | Wall-frame p50 / p95 | Visible draw calls | Texture counter |
| --- | ---: | ---: | ---: |
| Clear daylight | 18.27 / 19.93 ms | 336 | 84.75 MiB |
| Night with canopy rain | 19.54 / 21.45 ms | 339 | 84.75 MiB |

Each observation samples 75 native frames with VSync disabled. The 1920 × 1080 SubViewport is presented in a 1280 × 720 Windows window on Intel UHD Graphics 620. These are local timings and engine counters.

## Editable sources and assessed gap

Retain the silhouette and its ground datum before repainting. Wrap each growth form in its own direction, and treat junctions as local pigment decisions. Place small vegetation on the sampled slope and vary its height between the foreground and deeper shade. Keep collisions explicit and check them beside the rendered root faces. [Artwork masters, editable sculpts, exact prompts and rebuild procedure](../../dev/fixtures/art_04e/source/README.md)

The painted reference has finer root anatomy, denser interlocking vegetation and more specific graphite light and shade. Some runtime roots still read rounder than the reference, and repeated fern silhouettes are visible from the ridge. Closing that gap calls for an organic-environment artist to refine the hero sculpts, retopologize them for per-root UV paintovers, and hand-place the finer undergrowth and canopy shading. The owner determines which part of the current appearance meets the benchmark.

## Revision and retained diagnostics

Codex authored the new fixture on local `art/v.01` from `1049e9e7fdcdd36b3d28dc68e6a430e41e1995ca`. The playable revision is `e27f54d5ca69f9a7c1bf1fb39d5a9327dbb9e7b6`. Existing reference illustrations, fixtures and gameplay source serve as the comparison and runtime inputs.

The exact-source archive matched 18 LFS masters against their committed hashes. It rebuilt 12 textures, all four sculpts and the relief table byte for byte, then imported from an empty Godot cache and launched the native scene. [Clean launch receipt](../../.qa-evidence/ART-04E/writer/final/cold/cold-receipt.json) · [Reproduction procedure](../../.qa-evidence/ART-04E/writer/cold-check.ps1)

An early sculpt export failed while packing the glTF container. A native attempt then rejected the relief table during its numeric dimension check. The corrected loader converts sample dimensions to their expected numeric types and exits the fixture on an invalid table. [Successful sculpt export](../../.qa-evidence/ART-04E/writer/sculpt.log) · [Original rejected load](../../.qa-evidence/ART-04E/writer/first-native/native.log)

The local index covers 131 source, comparison and verification files. Its SHA-256 is `8a11012a814235d4b24fe851bfb5dc996195a990ab9a030328d1e5ec2f7f530b`. [Evidence index](../../.qa-evidence/ART-04E/writer/evidence.sha256)

Storage job closed 36c75b280b2041d1a1ec2e2195d59c50 complete

Storage job closed 75944647f84b4739ad00f9f66ddd58ed complete
