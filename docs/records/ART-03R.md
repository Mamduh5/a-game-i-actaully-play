# ART-03R — Awaiting Owner Art Identity Review

**The Blind Impression** is a basin of load-bearing cotton paper. Graphite carries the weight of the ridges. Where one impression loses its form, graphite breaks into incomplete contours and a thin vein of iron-oxide pigment enters the exposed fibres. The location and its anonymous traveler were created for this exploration.

[Side-by-side gameplay views](../../.qa-evidence/ART-03R/writer/comparison/gameplay-views.png) · [Matched material crops](../../.qa-evidence/ART-03R/writer/comparison/material-details.png)

| Full-resolution concept | Artistic treatment |
| --- | --- |
| [A — Graphite-dominant reality](../../dev/fixtures/art_03r/source/concepts/a-graphite.png) | Continuous graphite values, burnished shoulders and softly modeled shadows give the ridge weight. The paper reserve is quiet and only a trace of rust remains inside the impression. |
| [B — Expressive living reality](../../dev/fixtures/art_03r/source/concepts/b-gesture.png) | Long pressure strokes and broken contour lines draw attention to how the forms are made. Dry red particles spread into a small wash where the graphite contour fails to close. |
| [C — Synthesis](../../dev/fixtures/art_03r/source/concepts/c-synthesis.png) | Soft aerial depth and convincing graphite mass carry the broad forms. Directional strokes tighten at the ridge contacts, and the pale ground exposes fibres where the small impression dissolves. |

**Recommend C.** Its quiet paper keeps the central route readable while the contact between paper, graphite and pigment gives the world a recognizable identity. A establishes the tonal range for ordinary terrain. B shows how far a localized erasure can carry visible marks and pigment before they compete with the traveler.

The built-in ImageGen tool supplied three original 1672 × 941 PNGs at native resolution. The high oblique views share a composition, with the painted traveler near the close end of the ART-02 size range. The playable scene below uses the default lens. [Prompts and source provenance](../../dev/fixtures/art_03r/source/image-prompts.md) · [Scale reference](../ART_SCALE.md)

## Play the synthesis

Run this from the repository root with the pinned Godot 4.7 installation.

```powershell
powershell -NoProfile -File dev/fixtures/art_03r/run.ps1
```

Walk with **WASD**, the **arrow keys**, or **right-click**. Use **Z, X, C** for the three calibrated zooms, **R** to return to the start, **H** for controls and **Esc** to close. Walk toward the impression on the right, then follow the basin between the ridges. The tall ridge can cover the figure as you pass behind it.

[Recorded walk-through](../../.qa-evidence/ART-03R/writer/final/movie/blind-impression.mp4) · [Opening view](../../.qa-evidence/ART-03R/writer/final/native/01-overview.png) · [Impression approach](../../.qa-evidence/ART-03R/writer/final/native/02-impression-approach.png) · [Far arrival](../../.qa-evidence/ART-03R/writer/final/native/04-far-arrival.png)

The 45° perspective follow camera uses the ART-04B calibration for a 1.80 m traveler at 26.5 logical units/m. The traversable paper is a continuous plane sampled in world metres. The separate ridge meshes share their authored toes with swept contacts. The pigment is registered to the ground surface. The fixture uses simplified relief and lighting. The concept plates carry the finer atmosphere and drawing detail for artistic evaluation. [Spatial baseline](ART-04B.md) · [Fixture scene](../../dev/fixtures/art_03r/blind_impression.tscn) · [Godot 4.7 spatial shader reference](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/spatial_shader.html)

## Verification and retention

Codex authored the scope on `art/v.01` from `97973e37fa1fe29f49e0a771c2334727e479d35a`. The verified fixture revision is `95c2ec161d84c11f279982813466f90df4c66501`. The [cold receipt](../../.qa-evidence/ART-03R/writer/final/cold-receipt.json) and [normal launch log](../../.qa-evidence/ART-03R/writer/final/launch.log) identify the exact Godot build `4.7.stable.official.5b4e0cb0f` and Compatibility renderer.

The clean archive matched five existing LFS master hashes and reproduced all four derived fixture textures. It imported with an empty cache, launched the scene and reproduced all six native screenshots byte for byte. The 1280 × 720 walk-through ran for 19.30 seconds at 30 FPS. FFmpeg decoded all 579 frames. [Playback receipt](../../.qa-evidence/ART-03R/writer/final/movie/media.json)

| Native witness at 1920 × 1080 | Result |
| --- | --- |
| Equal 3.20 m spans | At the start the near span projected to 181.69 px and the far span to 130.47 px. Both measured 203.92 px when followed to their matching arrivals. |
| Human scale and depth | The 60, 75 and 90 px rulers produced 61, 76 and 91 contrast rows. The tall ridge covered all 76 rows at the occluded waypoint. |
| Input, grounding and contact | 42 checks passed across nine arrivals. The native route crossed the impression with feet at floor height, stopped at the right ridge and returned from behind the left ridge. |

[Native measurements](../../.qa-evidence/ART-03R/writer/final/native/verify.json) · [Cold verification procedure](../../.qa-evidence/ART-03R/writer/cold-check.ps1)

The [evidence hash index](../../.qa-evidence/ART-03R/writer/evidence.sha256) covers 62 source and witness files. Index SHA-256 `7c2df9bb76b42ae960063b782b482d945027844e5a494c73f3c689fa76ba8312`.

The first native attempt exposed blown paper highlights and selected an unobstructed point for the occlusion check. Later runs retained the paper tooth and exercised a reachable position behind the ridge. The first storage command exited at the PowerShell parser, before generation. Its scratch was empty. The failed native scratch held generated shader caches and empty temporary paths. The [initial native receipt](../../.qa-evidence/ART-03R/writer/native-a/verify.json) and [log](../../.qa-evidence/ART-03R/writer/native-a/native.log) retain that attempt.

Storage job closed 3987981cf0224971aa4990f197a4b01b complete

Storage job closed e5d3b380f1314a49a00d39d9a79fb031 complete

The pre-existing ART-04B play claim remains held pending its owning session's reconciliation.
