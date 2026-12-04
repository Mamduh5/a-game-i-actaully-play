# ART-04G — Awaiting Owner Technical Art Review

The owner accepted ART-04F as the prototype foundation. This study uses its Root Vault scene as the control and treats the approved ART-03R illustration as the visual target. Candidate D is the suggested next art pass. Its clearer paper and graphite hierarchy still falls short of the illustration's trunk-to-root junctions and painted understory. [Approved illustration](../../dev/fixtures/art_03r_environments/root-vault.png) · [ART-04F](ART-04F.md)

## Play and compare

Run the launcher from the repository root.

```powershell
powershell -NoProfile -File dev/fixtures/art_04g/run.ps1
```

**F1–F4** switch candidates in place. **Z / X / C** select distant, default and close. **4 / 5 / 6** select day, dusk and night. **O** runs the cycle, **P** toggles the rain, **T** starts the temporary warning rehearsal, **G** switches graphics presets and **M** holds playback. **I** cycles pigment, lighting, masks and normals. Move with **WASD**, the arrows or right-click. After a fresh checkout, import with `tools/import_project.ps1` and the pinned 4.7 executable before opening the study. [Launcher](../../dev/fixtures/art_04g/run.ps1)

| Candidate | Treatment and observed tradeoff |
| --- | --- |
| A · ART-04F | Original directional engraving, component paintovers, canopy and contact fields, material shading and local stipple. The fine detail and hard shadow bands compete with the walkable route. |
| B · Artwork | Authored value and pigment washes, filtered oak paintovers and quieter paper tooth. The route and root masses read sooner. Some wood loses its graphic grain. |
| C · Graphite shading | Original pigment and textures, with a shaped light response and two nested layers of surface-aligned pencil. The marks register on the bark, but the original fine texture competes with them at default zoom. |
| D · Hybrid | B's value structure with restrained illumination-dependent marks, strongest in wood and stone and weakest on exposed paper. The form and pencil strokes read together in the clearing. Small marks recede at distant zoom and in rain-darkened wood. |

## Visual evidence

[Daylight gameplay comparison](../../.qa-evidence/ART-04G/writer/review/clearing-day-default.jpg) · [Night rain and crossing warnings](../../.qa-evidence/ART-04G/writer/review/rehearsal-night-rain.jpg) · [Distant shelf](../../.qa-evidence/ART-04G/writer/review/shelf-day-distant.jpg) · [Reduced night rain](../../.qa-evidence/ART-04G/writer/review/rehearsal-night-rain-reduced.jpg) · [1:1 material crops](../../.qa-evidence/ART-04G/writer/review/materials-1to1.png)

| Native view | A | B | C | D |
| --- | --- | --- | --- | --- |
| Daylight, default | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/clearing-day-default-A.png) | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/clearing-day-default-B.png) | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/clearing-day-default-C.png) | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/clearing-day-default-D.png) |
| Split oak, close | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/split-oak-day-close-A.png) | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/split-oak-day-close-B.png) | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/split-oak-day-close-C.png) | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/split-oak-day-close-D.png) |
| Night rain, rehearsal | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/rehearsal-night-rain-A.png) | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/rehearsal-night-rain-B.png) | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/rehearsal-night-rain-C.png) | [PNG](../../.qa-evidence/ART-04G/writer/stills-01/rehearsal-night-rain-D.png) |

The native stills passed 152 checks and ten input-driven arrivals across 13 matched views. The 45° camera retained the 60, 75 and 90 px adult ruler at 1080p. At the night-rain rehearsal viewpoint, each candidate resolved 73 visible actor rows. The two warning lanes produced a visible difference in 24.4% of the sampled crossing area for each treatment. Returning to A restored the original material objects. A and the standalone ART-04F frame differed by one leaf-edge pixel out of 2,073,600. [All native stills and settings](../../.qa-evidence/ART-04G/writer/stills-01/) · [Native receipt](../../.qa-evidence/ART-04G/writer/stills-01/stills.json) · [Pixel comparison](../../.qa-evidence/ART-04G/writer/review/texture-samples.json)

The moving view starts in daylight, sidesteps the crossing warnings and follows the oak passage into night rain. Each native clip has 308 decoded frames at 1280 × 720 and 30 FPS, with identical recorded arrival paths. In the inspected frames, D's visible bark strokes follow the trunk through the camera move. The finest strokes lose definition with distance and low light. The existing cutout can still stipple the foreground bough, and isolated leaf tips remain an aliasing risk in Reduced. [Synchronized playback](../../.qa-evidence/ART-04G/writer/review/movement-comparison.mp4) · [D playback frames](../../.qa-evidence/ART-04G/writer/review/movement-frames.jpg) · [Playback receipt](../../.qa-evidence/ART-04G/writer/review/movement.json)

[A recording](../../.qa-evidence/ART-04G/writer/movie-A/root-vault-A.mp4) · [B recording](../../.qa-evidence/ART-04G/writer/movie-B/root-vault-B.mp4) · [C recording](../../.qa-evidence/ART-04G/writer/movie-C/root-vault-C.mp4) · [D recording](../../.qa-evidence/ART-04G/writer/movie-D/root-vault-D.mp4)

## What the diagnostics isolated

- **Value and light.** The approved study places open paper between cool root masses, with broad value separation toward the distance. The runtime pigment-only frame still carries mottled detail across paper and banks. The neutral light pass shows perpendicular bands from the large trunk shadows crossing the main route. B and D put the broad value decisions into registered washes and reduce the direct light contribution on paper. The moving sun, weather and cast shadows still affect the result. [Pigment and lighting diagnostics](../../.qa-evidence/ART-04G/writer/review/diagnostics.jpg)
- **Scale, UVs and filtering.** ART-04F already uses mipmaps and anisotropic shader samplers. Its 464 px floor tiles repeat at 0.36–0.57 cycles per metre before projection. The component atlas spans whole limbs in UV2 while UV0 repeats across their length and circumference. Fine marks merge at distance and chart joins can change their apparent direction. The study uses the existing broad paintovers with explicit pre-wrap gradients, keeps repeated marks on metre or limb coordinates and uses filtered nested pressure masks. Default filtering still averages away the smallest marks. [Original materials](../../dev/fixtures/art_04f/source/README.md) · [Native crops](../../.qa-evidence/ART-04G/writer/review/materials-1to1.png)
- **Normals and silhouette.** The diagnostic shows the actual mesh normals and closed sculpt relief. No normal-map change drives the comparison. Some stepped root junctions and sparse plants become easier to see once the small texture contrast is reduced. A material can shade that shape and keep the player's cutaway legible. An organic sculpt or retopology pass and a texture artist painting across the branch junction would be needed to match the approved root anatomy and flow. [Root sculpt source](../../dev/fixtures/art_04f/source/sculpt.py)
- **Temperature, depth and timing.** Local warm paper, olive deposits and cool graphite are independently editable. B and D mix distant materials into the existing atmosphere palette and damp wet pigment with the weather control. The new pencil never samples screen position or animated noise. The original cutaway still uses screen-space stipple, and thin alpha-cut foliage, rain and shadow-map edges can change as the camera moves. [Material shaders](../../dev/fixtures/art_04g/ground_and_sculpt.gdshader) · [Vegetation shader](../../dev/fixtures/art_04g/vegetation.gdshader)

In three fixed daylight crops, A's mean high-pass variation was 5.02 levels on paper, 7.95 on the bank and 7.03 on oak. B measured 0.94, 0.89 and 2.13. D measured 0.94, 0.90 and 2.63. The 8-bit measurements describe the sampled separation of paper and bark detail at this pose. C remained close to A across all three crops. [Crop coordinates and measurements](../../.qa-evidence/ART-04G/writer/review/texture-samples.json)

## Research and reuse

- Praun et al. organize tones and mip levels so existing strokes persist as density changes. This study uses two nested stroke layers with ordinary mipmaps, branch UVs on wood and directional projections on stone. The light-facing and canopy terms control their weight. Lapped direction fields and artist-authored scale levels are avenues for higher fidelity if the chart and distant stroke issues warrant them. [Real-Time Hatching](https://hhoppe.com/proj/hatching/)
- Gooch et al. use hue as well as value to describe form. The Root Vault tests cool shadow washes against warm revealed paper and limits the direct shadow weight on the walking field. Sable's public session overview treats a handmade 3D appearance and gameplay readability as joint design goals. It supports keeping selective detail at gameplay scale. [Technical illustration lighting](https://www.cs.princeton.edu/courses/archive/fall00/cs597b/papers/gooch98.pdf) · [The Art of Sable](https://www.gdcvault.com/play/1027721/The-Art-of-Sable-Imperfection)
- Rosy Fu's public session overview maps grisaille and glazing to shader authoring. Curtis et al. show the distinct contributions of pigment granulation, paper and accumulated glazes. The trial tests those roles with an editable value field and separate paper and pigment controls. It requires only Compatibility spatial shader features and standard texture filtering. [Shader Like a Painter](https://gdcvault.com/play/1035689/) · [Computer-Generated Watercolor](https://grail.cs.washington.edu/wp-content/uploads/2015/08/curtis-1997-cgw.pdf) · [Godot spatial shaders](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/spatial_shader.html) · [Godot image imports](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_images.html)

Keep the broad value and placement decisions in editable artwork, with palette, stroke response and direct light weight in shared profiles. D applies this to [graphite wood](../../dev/fixtures/art_04g/art/graphite_wood.tres), [illustrated stone](../../dev/fixtures/art_04g/art/illustrated_stone.tres), [soil and paper](../../dev/fixtures/art_04g/art/soil_and_paper.tres) and [vegetation](../../dev/fixtures/art_04g/art/vegetation.tres). The vegetation profile uses the painted leaf silhouette and a pigment glaze. The clay-like first probe showed why fine tooth should return selectively after the value pass. The editable [underpainting](../../dev/fixtures/art_04g/source/underpainting.json) registers broad gestures in world metres. [Artwork build script](../../dev/fixtures/art_04g/source/derive.py) generates the wash and pencil masks. The art assets and all shader code in this study come from this repository and original work for the study.

| Profile to investigate later | Material-specific treatment |
| --- | --- |
| Metal | Painted oxide and patina, a controlled temperature shift and narrow highlights reserved for worked edges. |
| Water | World-registered bed values and shore pigment. Animate a translucent glaze and a sparse reflection separately from the ground drawing. |
| Elemental watercolor | Authored pigment deposits and edge darkening with a separate readable duration and silhouette for gameplay warnings. |

## Native frame timing

| Candidate | Full daylight | Full night rain | Reduced daylight | Reduced night rain |
| --- | ---: | ---: | ---: | ---: |
| A | 22.24 / 24.66 | 21.73 / 23.63 | 12.84 / 14.59 | 12.32 / 13.72 |
| B | 23.66 / 25.79 | 24.19 / 28.32 | 14.69 / 16.72 | 13.98 / 16.44 |
| C | 25.85 / 27.92 | 26.05 / 29.38 | 15.41 / 17.74 | 14.69 / 16.02 |
| D | 25.40 / 28.29 | 25.42 / 30.11 | 15.35 / 16.89 | 14.63 / 16.36 |

Values are wall-clock frame interval p50 / p95 in ms on Windows Intel UHD 620, driver 31.0.101.2135, pinned Godot `4.7.stable.official.5b4e0cb0f`, OpenGL Compatibility, VSync disabled. Each cell samples 360 rendered frames after 40 warm-up frames, over the same moving camera path within its scenario. The night-rain path includes the warning rehearsal. Each sequence lasted 4.44–9.42 wall-clock seconds. Timings include the scene and its presentation path. The fixed-rate movie export has its own overhead. [Raw frame intervals, routes and GPU counters](../../.qa-evidence/ART-04G/writer/timing-01/timing.json)

D added roughly 3.2–3.7 ms to Full medians and 2.3–2.5 ms to Reduced medians against A. Peak draw calls were common across candidates within each scenario, at 228 Full and 143–147 Reduced. The shared comparison process reported about 92.5 MiB of textures in Full and 62.1 MiB in Reduced. Full gameplay, streamed regions and the intended RTX 3060 minimum target still require measurements. These results apply to the Root Vault fixture on the UHD 620.

## Revision and retained evidence

Codex wrote the isolated study on `art/art-04g` from the ART-04F review revision `cce28bc649b7c83ea54ba7929ac6c6f9733062e4`. The playable source is `d042716e90b7a425af379dfd21322bc16ab53aa9`. An exact archive verified 21 existing LFS masters, reproduced both new raster masks, imported with an empty Godot cache and launched the normal study scene. It reproduced all four default-day PNGs byte for byte. The work is submitted for the owner's technical art judgment. [Cold receipt](../../.qa-evidence/ART-04G/writer/cold/cold-receipt.json) · [Evidence SHA-256 index](../../.qa-evidence/ART-04G/writer/evidence.sha256)

The 135-entry evidence index has SHA-256 `a28e275e3a9296f3159059e73ae356579beaccb7e8b98eafac039dfec683b20b`. The first probe found an unbound capture reference. The second exposed the single-pixel raster difference at a leaf edge and the overly smooth first paint pass. Both original logs and written outputs are retained. The corrected native and exact-archive probes passed. The two earlier job scratch paths contained regenerable profile caches. [First native log](../../.qa-evidence/ART-04G/writer/probe-01/native.log) · [Second native log](../../.qa-evidence/ART-04G/writer/probe-02/native.log) · [Corrected probe](../../.qa-evidence/ART-04G/writer/probe-03/probe.json)

Storage job closed f40185344fac4b85b6f8594a40c9e00f complete

Storage job closed 4bb70620ae9c4db0a47122559a943561 complete
