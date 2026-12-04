# ART-04F — Awaiting Owner Environment Production Benchmark Review

The owner accepted ART-04E as a foundation for prototype development. The approved ART-03R Root Vault governs the artwork. This candidate keeps the existing perspective, metre scale, Undying, day-night and weather playback. [ART-03R study](../../dev/fixtures/art_03r_environments/root-vault.png) · [ART-04E evidence](ART-04E.md)

## Play the Root Vault

```powershell
powershell -NoProfile -File .\dev\fixtures\art_04f\run.ps1
```

Use **WASD**, the arrow keys, or right-click. **4–6** select day, dusk and night, **O** cycles light, and **P** toggles canopy rain. **G** switches between Full and Reduced. **T** starts the temporary warning rehearsal in the clearing. **Z / X / C** select the three calibrated zoom levels.

The opening woodland frames a widened combat clearing. From there, the split and hollow oaks narrow the track into a winding passage. The fork continues into the north woodland or climbs to a schist shelf above the low ground. The shelf and the near clearing use the same continuous relief. [Launcher](../../dev/fixtures/art_04f/run.ps1)

## Review evidence

[Matched ART-04E and ART-04F views](../../.qa-evidence/ART-04F/writer/review/matched-comparison.jpg) · [Materials beside the approved illustration](../../.qa-evidence/ART-04F/writer/review/material-and-reference.jpg) · [Clearing and shelf in day and night](../../.qa-evidence/ART-04F/writer/review/lighting-and-terrain.jpg) · [Crossing warnings across presets](../../.qa-evidence/ART-04F/writer/review/combat-readability.jpg)

The 17.40 s walkthrough follows the clearing, root passage and shelf into night rain. The separate 13.93 s rehearsal shows movement during crossing warning lanes. Both H.264 files passed full decode at 1280 × 720 and 30 FPS. [Walkthrough](../../.qa-evidence/ART-04F/writer/final/recording/root-vault-recording.mp4) · [Warning rehearsal](../../.qa-evidence/ART-04F/writer/final/combat/root-vault-combat.mp4) · [Playback samples](../../.qa-evidence/ART-04F/writer/review/recording-playback.jpg)

Native verification passed 101 checks and 21 device-driven arrivals. The 45° perspective measured 60, 75 and 90 px at the approved lenses. The traveler climbed 4.20 m from the start to the shelf. A sweep stopped at the split oak and all 17 sampled root or ledge contacts reached below the surface. The Undying resolved to 75 visible rows near the foreground bough and 72 during the night rehearsal. [Native verification](../../.qa-evidence/ART-04F/writer/final/verify/verify.json)

## Artistic construction and reuse

| Tier | Example | Transferable convention |
| --- | --- | --- |
| Hero | Split oak and hollow oak | Author asymmetry, flares and recessed scars in a closed form before painting. Wrap graphite along the actual limb, then assign component-scale splits and moss. Fit the lower roots into the bank and author planar blocker envelopes beside the visible face. |
| Supporting | Sheared snag, schist shelf, reusable ridge oaks and ferns | Vary growth, height, burial depth and relative placement. Reserve tall leaves and silhouettes for clusters and route transitions. Check a reused form from each gameplay approach. |
| Ambient | Small maidenhair, leaf drifts, suspended moss and rain | Root on the sampled slope. Let rain and the loose tips move while roots remain still. Local stipple appears at worn-paper edges and at the narrow line-of-sight cutaway. Keep the clearing's center visually quiet. |

Canopy coverage is authored in metres alongside the terrain. Direct shadows still come from the real branches and forms. A contact field shades the ground next to the baked volume. Bark receives directional engraving and per-component paint, stone receives mineral bedding, and the floor uses separate paper fibre, leaf duff and moss. The lighting and atmosphere share the established playback. [Construction sources, editable artwork and exact prompts](../../dev/fixtures/art_04f/source/README.md)

For future placement, a form needs a stable identity, a vertical datum, footprint, tilt and moisture suitability, clearance for adjoining routes, and any gameplay occlusion role. Hero layouts need authored positions. Reusable supporting and ambient pieces can use rule-driven placement keyed to terrain, damp banks and canopy margins. Production placement, collision and recipient warning eligibility should come from the realm and host. The rehearsal consumes `RecipientView.Warning` shapes and times from a fixture playback. It exercises ground readability and player movement.

The external references inform spatial readability, cohesion and craft. [Riot’s Swarm documentation](https://www.riotgames.com/en/news/the-tech-behind-swarm) · [Klei’s Don’t Starve Together](https://www.klei.com/games/dont-starve-together) · [Might of Merchants creator’s press kit](https://mightofmerchants.com/press/)

## Performance and limits

Full uses an internal 1920 × 1080 viewport and master-derived textures, four directional shadow splits and the full decorative accent and rain populations. Reduced uses 1280 × 720, half-size art textures, two closer shadow splits, fewer decorative plants and rain strokes, and less atmospheric pigment. Collision and warning dimensions are common to both.

| Intel UHD Graphics 620, Godot 4.7 Compatibility | p50 / p95 frame interval | Peak visible draw calls | Texture memory |
| --- | ---: | ---: | ---: |
| Full, clear daylight | 16.65 / 17.41 ms | 212 | 90.5 MiB |
| Full, night rain at the rehearsal viewpoint | 22.67 / 26.23 ms | 220 | 90.5 MiB |
| Reduced, night rain at the same viewpoint | 12.24 / 13.71 ms | 132 | 60.1 MiB |

Each timing samples 75 native frames with VSync disabled. The matched night-rain runs use the same player position with the warnings off. Both presets retained 35.6 MiB in the render buffer counter. RTX 3060 is the intended minimum GPU for Full, pending representative validation. [Godot rendering counters](https://docs.godotengine.org/en/4.7/classes/class_renderingserver.html#class-renderingserver-method-viewport-get-render-info)

The fixture's camera, art assets and material recipes are experimental integration inputs. Production still needs authored placement across streamed terrain, route and occlusion qualification, and actual encounter and device budgets.

Support trunks still show some repetition from the north bend. The strongest bark junctions and thinner undergrowth would benefit from a specialist organic sculpt and paint pass. That pass would retopologize the roots, hand-paint the large bark islands and integrate finer undergrowth at focal contacts. Owner artistic review remains pending.

## Revision and retained diagnostics

Codex authored the candidate on local `art/v.01` from `c049538e529008cb86d82f30c1503ea972943c2e`. The playable revision is `3809ef4453c358c92dab88e357c05bbe6c97283d`.

The exact-source archive checked 21 LFS masters, rebuilt nine textures, four sculpts and the relief table byte for byte, and launched on pinned Godot `4.7.stable.official.5b4e0cb0f` from an empty project cache. [Cold launch and rebuild receipt](../../.qa-evidence/ART-04F/writer/final/cold/cold-receipt.json)

The first native render exposed an unavailable camera shader builtin in the Compatibility fragment pass. The corrected site supplies the camera position to the material, and the launcher rejects shader compilation errors. A later visual inspection showed an exposed terrain edge from the shelf. The final candidate closes that view with distant relief and woodland outside the route. [First native log](../../.qa-evidence/ART-04F/writer/first-native/native.log) · [Final wide view](../../.qa-evidence/ART-04F/writer/final/verify/07a-shelf-wide.png)

The 152-file review index has SHA-256 `327bf686615d80f378a35cd02d1c69e3ebbbd30f823c57c5588e0211eb6399cb`. [Evidence index](../../.qa-evidence/ART-04F/writer/evidence.sha256)

Storage job closed 3216df094a2f49ccaf092349e562c9de complete
