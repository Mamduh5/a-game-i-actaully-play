# ART-04C — Awaiting Owner Living World Review

The owner accepted The Blind Impression, The Root Vault, The Counterweight Hall and The High Pools as the environment art direction. ART-04C adapts The High Pools into a connected perspective site on `art/v.01`. The owner-selected reference guides the material language and composition. Codex authored the isolated fixture from `9baacfafe8221a4f648f07d7fdc938757ef2aa70`. [Accepted environment concepts](ART-03R-environments.md) · [Art direction](../ENVIRONMENT_ART.md) · [Spatial benchmark](ART-04B.md)

## Play

Run from the repository root with the pinned Godot 4.7 installation.

```powershell
powershell -NoProfile -File dev/fixtures/art_04c/run.ps1
```

Walk with **WASD**, the **arrow keys**, or **right-click** on dry ground. **Z**, **X**, and **C** select the 60, 75, and 90 px lenses. **T** shows temporary combat warnings, **M** holds water and wind, **H** hides controls, **R** resets the camera and traveler, and **Esc** closes the fixture.

From the paper bench, follow the right bank of the pool toward the waterfall. Enter the dry grotto immediately to the right of the falls and let the overhead rock reveal the traveler. The ridge to the east is reachable by the gentler approaches at both ends. The narrow face between them is solid.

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

## Integration and remaining review

The existing starter controls and swept geometry own the fixture's horizontal pose. A one-surface height sample places that pose in the local 3D view. Production integration would need elevation and traversal metadata in the existing world and navigation contracts, explicit presentation occlusion tied to committed poses, and focused native plus Web performance checks on populated scenes. The two combat markings are temporary readability swatches drawn on the terrain. They establish local contrast and depth behavior during the art review.

The native scene simplifies rock silhouettes, material transitions and the depth of fixed-yaw foliage compared with the painted High Pools reference. The opening view favors the bench and crops high crowns. The wide lens shows more of the source pool and shelf. Water movement and wind are presentation effects. Technical independent review of production integration and artistic owner acceptance are pending.
