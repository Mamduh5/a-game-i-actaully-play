# Art scale reference

Use the Undying as the adult-human scale reference for the next art studies. ART-02 carries the proposed conversion and camera as a local preview. The Godot project retains its existing geometry and solo camera. [Measurements and preview](records/ART-02.md)

## Status of the standard

| Status | Convention |
| --- | --- |
| Owner direction | Realistic relative proportions and stylized realism in an oblique top-down view. Use an adult of about 1.8 m and aim for about 60–90 px of visible height at 1920 × 1080 with limited player zoom. |
| Verified in the current project | Gameplay positions, footprints and motion use a flat realm-local logical plane. `VisualAsset` binds frames, texel density, a foot anchor and sockets. Its layer and occlusion fields describe presentation intent. The Undying asset uses 8 texels per projected unit in a 272 × 336 texel cell. |
| Proposed in ART-02 | Use 26.5 logical ground units per metre and an implied 45° orthographic elevation. Use 75 px at the default 1080p view, with 60 px and 90 px as the comparison endpoints. Measure the registered front idle sprite at half alpha. |

[VisualAsset contract](../src/presentation/visual_asset.gd) · [Asset and depth rules](TDS.md#tds-assets) · [WP15 reference](records/WP15.md)

## Physical reference objects

These are provisional art dimensions. The last column is the upright projection at the 75 px view, rounded. Depth, poses and roof or canopy extent can add to the full image bounds. Author ground footprints and gameplay contact shapes as separate data.

| Reference | Dimensions | Upright projection at 1080p |
| --- | --- | ---: |
| Adult human and human-sized enemy | 1.8 m crown to standing sole | 75 px |
| Human doorway | 2.2 m clear height. ART-02 tests 1.35 m clear width. | 92 px |
| Wooden crate | 0.8 m cube | 33 px |
| Small house | 6 × 8 m footprint, 5 m to roof ridge | 208 px |
| Two-storey building | 8 m high. The preview uses a 3.8 × 3.5 m base. | 333 px |
| Ordinary tree | 10–15 m high. The preview shows 12 m. | 416–625 px |
| Ancient tree | 25 m high | 1,041 px |
| Small enemy | 1 m high | 42 px |
| Large monster | 4 m high | 167 px |
| Large boss | 8 m high | 333 px |

The 28 u starter collision disk remains authoritative. On the proposed ruler its diameter is 1.057 m. Use a separate clearance overlay before committing doorway or passage art. The 1.35 m reference opening gives a centered starter disk about 3.89 u clearance on each side. An occupied route, unusual body or doorway at an angle needs its own traversal test. [Starter shape](../src/run/starter_encounter.gd#L210) · [Fixture traversal and width checks](records/ART-02.md#preview-and-controls)

## Projection and source resolution

The preview maps ground `(x, y)` to `(x, 0.7071 × y)` and adds elevation to screen-up at `0.7071 × height`, using logical units on both axes. Positive ground Y comes toward the viewer. Face a cardinal edge along X for width comparisons. At the default 1080p scale, a metre reads as about 58.9 px along X and about 41.6 px in ground depth or upright height. Paint these cues into the sprite and place it at its projected ground anchor. Apply the depth factor once to the ground coordinates. Apply uniform camera zoom to the resulting artwork and view together.

Work from a layered master with alpha and recorded source provenance. Export at the resolution needed for painted detail and filtering. Set `pixels_per_unit` to describe the exported density, and record the frame canvas, visible alpha bounds and `foot_pixel` for each atlas. Recheck the footprint overlay and visible height at target zoom after a crop, resample or atlas change. The Undying uses 8 texels per projected unit. WP15's waystone uses 1. [Undying registration](../dev/fixtures/art_01/source/pose-register.json) · [WP15 authoring](records/WP15.md#authoring-and-provenance)

## Anchors, sockets, shadows and depth

- Put a standing actor's origin at the registered ground contact under the body. Keep that origin aligned throughout the clip. Record planted toes, mirrored facings and body motion within the frame. Keep the frame duration and intentional bob in the animation metadata. An airborne drawing can lift above its ground point while retaining a separate shadow and ground ordering.
- Place scenery at a documented ground contact. Use the base center for posts and trunks and a documented front contact or sort line for larger footprints. Draw shadows on the ground layer below the sorted actors. Treat shadow spread, canopy light and contact geometry as separate measurements.
- Register weapon grips and effect sockets relative to the foot in projected logical units. Mirror the X offset with the facing when appropriate. For hands that move across frames, carry per-frame sockets and check the near and far hand on the planted frames. Derive authoritative origins and timing from the game rules. [Undying frame sockets](../dev/fixtures/art_01/runtime/poses.json) · [WP15 binding](../src/presentation/visual_asset.gd)
- Plan tall scenery with independent ground contact, obstructing footprint and overhead cover. Check the player and mandatory tells on the near side, far side and at the edge of cover. A tree can fill or exceed the screen at normal zoom. Supply separable canopy, roof or foreground layers so the renderer can apply a local cutaway or fade where needed. Preserve realm, line-of-sight and fog eligibility. [Presentation rules](TDS.md#tds-art)
