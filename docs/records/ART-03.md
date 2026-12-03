# ART-03 — Owner-accepted illustration quality and map concept

Codex authored this concept on `art/v.01` from `6437fd6edf4c411c7374d61cb805eddcdf89724c`, the owner-accepted ART-02 calibration. The attached map brief supplies the geography and deliverables. The owner's ART-03 supplement supplies the artistic benchmark and approval gate. The earlier Undying work supplies the registered adult silhouette and ground anchor.

The owner reviewed `5122aa3a8b3d2ddcd223cc6be9886aaae842581b` and accepted the general illustration quality and map-design direction. The individual scenes still feel inconsistent together and may create visual noise in play. [ART-04](ART-04.md) carries the separate visual cohesion gate. Environment asset production depends on owner approval of the continuous playable benchmark.

## Review the candidate

| Deliverable | Files |
| --- | --- |
| Primary seed | [Clean world illustration](../../dev/fixtures/art_03/illustration/world-map.png) · [Annotated geography](../../dev/fixtures/art_03/maps/estuary.png) |
| Alternative seeds | [Northern inlet](../../dev/fixtures/art_03/maps/northern-inlet.png) · [Inland lake and long saddle](../../dev/fixtures/art_03/maps/inland-lake.png) |
| Six gameplay-scale studies | [All six together](../../.qa-evidence/ART-03/writer/gameplay-previews.png) · [60, 75 and 90 px mill views](../../.qa-evidence/ART-03/writer/zoom-comparison.png) |
| Reference comparisons | [Whole composition](../../.qa-evidence/ART-03/writer/comparison/whole-scene.png) · [Architecture](../../.qa-evidence/ART-03/writer/comparison/architecture.png) · [Vegetation](../../.qa-evidence/ART-03/writer/comparison/vegetation.png) · [Terrain and water](../../.qa-evidence/ART-03/writer/comparison/terrain-and-water.png) · [Unfinished geography](../../.qa-evidence/ART-03/writer/comparison/unfinished-geography.png) |
| Editable source | [World map and route layers](../../dev/fixtures/art_03/source/world-map.ora) · [Grouped gameplay studies](../../dev/fixtures/art_03/source/gameplay-studies.ora) · [Seed topology and annotation source](../../dev/fixtures/art_03/source/geography.json) · [ImageGen prompts and provenance](../../dev/fixtures/art_03/source/image-prompts.md) |

Run [preview.tscn](../../dev/fixtures/art_03/preview.tscn) with F6 in Godot 4.7 or launch the scene from the repository root with the pinned engine.

```powershell
$Engine = 'D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64_console.exe'
& $Engine --path $PWD.Path 'res://dev/fixtures/art_03/preview.tscn'
```

Left/Right or Tab switches studies. Keys 1, 2 and 3 select 60, 75 and 90 px. Escape closes the preview. These are static compositions. The wide view shows paper outside the illustrated extent, and the close view crops it. The OpenRaster masters let the editor change annotations, toggle studies, and position the Undying and contact shadow independently. The generated scenery is a flattened layer per view. True roof, wall, water and canopy layers would require separately authored source.

<a id="artistic-review"></a>

## Artistic review

The original *Graphite-Watercolor Fantasy Countryside Reference Sheet.png* is still in the owner's supplied location. Its 1536 × 1024 source bytes retained SHA-256 `9dc61f29a0188eaac9f51ed8e5fc5809f32d2a5ed884654181fbd8333bf0280b`. The local review plates use crops from it and show equivalent subjects beside the native 75 px views. The full composition sheet preserves both aspect ratios. The atlas uses aerial pictorial relief and small landmark silhouettes. The benchmark applies to the local rendering studies.

| Subject | Author inspection |
| --- | --- |
| Buildings and scale | The first mill crowded the frame and its alternate entry opened toward water. The revised mill uses a dry stone terrace, open arched entry and breached wattle bay with standing timber supports. The mill door is wider and taller than the ordinary ART-02 doorway study. The trusses and wheel read as distinct materials. Fine timber and graphite edges look slightly soft at inspection scale. |
| Vegetation and ground | Root growth follows the slate and reaches into the stream edge. Hatch direction and leaf placement define both tree and rock volumes. The open pasture leaves room around the Undying while the ravine tiers carry more detail. Foliage clusters in the woodland are more uniform than the owner's reference in places. |
| Water and layered terrain | Reflections and white water stop at rocks, and intact ledges cast recognizable shadows. The high road, stair and shaded low route under its arch read as separate levels. The final approach of the right-hand route is outside the plate. A navigable connection depends on authored endpoints and clearance. |
| Unfinished boundary | The initial arch-and-tree composition echoed the reference scene. The revised plate puts the white void against a concave chalk scarp, with detached geology and short pencil guides. Stronger violet remains at the erased strata. The physical cliff edge appears before the erasure. |
| Monument and readability | The Worldtree base uses offset roots and a recess, with the crown beyond the frame. The existing Undying is visible in each nominal 75 px study. The atlas, lighter pasture, denser ravine and edge plate probe distinct detail densities. Crowds, warning contrast during live play and obscured actor depth still need runtime evidence. |

The owner's acceptance covers local illustration quality and the map concept. The combined environment and gameplay presentation await the owner's ART-04 visual cohesion decision.

## World geography

The three sketches propose original examples of the same world rules. Their labels, seed arrangements, site positions, terrain, colors and route choices are concept decisions. The diagram coordinates describe pixels on the layouts. The fixed world-coordinate convention applies when an actual start is realized.

| Study | Start and anchors | Routes and boundaries |
| --- | --- | --- |
| Estuary and shattered rim | Primeval open pasture above the inlet. Ancient Worldtree on the west rooted ridge, Ancient Foundry below the northeast range, Fallen Citadel on southeast terraces. | The head crossing and outer bridge connect Wilds with Forgotten land. An upland saddle and a natural canal-head path connect Wilds with the Expanse. The east road and hillside detour connect the Expanse with Forgotten territory. The coast, high ridges, ravine and broken southeastern shelf bound the world. A lower vault route supplies a discoverable alternative near the Citadel. |
| Northern inlet | Runic gravel fan south of the inlet. Fallen Citadel in the northwest, Ancient Foundry in the northeast, Ancient Worldtree in the southeast. | The narrows crossing and lower saddle link the north cores. The southern woodland belt adds paths through the canal terrace and stone sluice. An old inlet connection has collapsed. Coast, ridges and a partly erased chalk ledge constrain routes. |
| Inland lake and long saddle | Forgotten barrow field west of an inland lake. Fallen Citadel southwest, Ancient Worldtree northeast, Ancient Foundry south. | The long northern saddle and high ridge reach the forest. West and east lake shelves meet around the working southern terrace. A drowned crossing leaves two physical ways around the lake. An eroded scarp, coastal coves and ridgelines close the edges. |

The primary plate represents **open wilderness** at the spawn pasture, **dense wilderness** in the alder ravine, **elevated terrain** at the slate saddle, **water** in the inlet and tributary, **underground spaces** at natural and vault entrances, **inhabited locations** at the mill, **abandoned locations** in the hillside ruins, and **unnatural geography** at the eroding rim. The damaged wall bay and lower vault are separate optional opportunities. The primary plate's route overlay represents a possible geographic reading of the illustration. Follow realized collision geometry when measuring travel.

At 100 u/s, 60,000 u is 10 minutes of direct travel, approximately 2.26 km at 26.5 u/m. Use it as a design envelope from the fixed initial coordinate, sampled in more than one direction. Measure the walkable routes to each boundary approach and landmark separately. Plot sinuosity, vertical travel and detours before calibrating regional size. [ART-02 travel evidence](ART-02.md#world-size-feasibility)

<a id="generation-design"></a>

## Generation design

1. Record the seed and generation revision together. Sample the regional shapes, watershed and boundaries independently of encounter population and optional discovery. Reserve a feasible start and deliberate exits in a chosen region. Place the terrain around the fixed initial coordinates so that the surrounding region, sightlines and first junctions can vary substantially between seeds.
2. Build mixed transition strips around the terrain and put multiple traversable seams between regions. Assign independent costs and level IDs to slopes, stairways, ramps, bridges, cliff-foot paths and bedrock passages. Routes can cross in the drawing at different levels. Join their movement surfaces only at a designed transition. Keep an ordinary starter route when a decorative bridge is collapsed, a room is closed or a hidden route remains unknown.
3. Guarantee the three authored anchors and the eight geographical categories across the world. Select variable landmark types using the existing catalog. Use a separate placement stream for optional entrances, secret passages, puzzles and realm access. Preserve the anchor's recognizable silhouette while varying its grade, surroundings, entries and internal route. The generator validates category presence and traversability before populating encounters. [Landmark catalog](../GDS.md#gds-world)
4. Assemble shared terrain as authored banks, ledges, meadow margins, cliffs, stairs and ramps with matched seam elevation and shadow direction. Build ordinary accessible rooms from floor, threshold, supported roof, separate wall bays and protected supports. Opened bays get independent route data and a damaged art state. A cutaway removes roof/near-wall art from view and preserves functional structural geometry. Use visible edge silhouettes for solid cliffs and fragmented strokes for decorative unreachable scenery.
5. Preserve source graphite and wash at or above the density needed for camera-scale readability. Batch reusable art in atlases and layer detailed foreground, floor and elevated silhouettes. Cull by spatial chunk and use cached static layers. Keep analytical collision and route data distinct from scenery. Optimize memory and draw calls through measured reuse and culling before proposing any visible compromise to the owner.

| Proposed validation boundary | Feasibility question |
| --- | --- |
| Multi-seed manifest and starter movement | Reproduce each seed and validate independent route clearance, protected exits and start viability through actual starter traversal. Test a destroyed connection, a closed hidden link and the same overlap on each level. Each sketch graph has all three anchors, all eight categories, connected named sites with hidden routes omitted, and a route on every region pair after removal of any single inter-region link. These checks cover diagram topology. |
| Elevation and concealment | Qualify height/level-aware movement and contact before authored bridges and tunnels rely on it. Confirm a roof or canopy can reveal the player while honoring discovery and visibility. Falling, swimming, currents and environmental damage await governing rules. |
| Full-world size and rendering | Check representative loops before expanding the 60,000 u envelope. ART-02 estimated about 220,000 current 256 u modules and 10.8 million waypoints for a naive dense square. Validate sparse realized geometry, route construction, texture residency, occlusion and frame time against actual content before adoption. [Scale feasibility](ART-02.md#world-size-feasibility) |
| Entrances and destruction | Give the essential route verified clearance at authored thresholds and recheck after changes. Prove a breached non-load-bearing bay opens only its own path. Respect the protected support and travel geometry in §16. [Environmental rules](../GDS.md#gds-environment) |

<a id="gateway-placement"></a>

### Gateway placement

At 25:00, the normal gateway activates with Collapse. Select one reference player at random in multiplayer. Search ordinary traversable paths from that reference and place one available gateway near **18,000 u of route length**, approximately **679 m** or **three minutes** at baseline move speed. In a future implementation, test candidate clearance and surviving routes, and preserve the selected result in the run state. Reference eligibility when dead or outside the overworld, acceptable distance tolerance and a verified fallback for an empty candidate set remain open. Any one living entrant transfers the entire party and bodies across realms under GDS §11.5. PR04 independently allows an optional early entry for one in eight eligible Silent Observatory layouts. Neither the diagrams nor the named anchors reserve normal gateway sites. [Transition rules](../GDS.md#gds-world) · [PR04](../GDS.md#pr04)

The current WP16/WP25 implementation attaches a seeded gateway module during topology generation and activates it at 25:00. The fixed-coordinate start convention also differs from the current solo preview's start relative to the selected module center. These are design-to-runtime discrepancies for later production work. Use the recorded ART-03 placement direction when planning that integration. [Seeded module placement](../../src/world/world_topology.gd#L45) · [Current solo start](../../src/app/solo_starter_run.gd#L171) · [TDS travel](../TDS.md#4-world-and-encounters)

## Verification and retention

The native runner used Godot 4.7 stable (`5b4e0cb0f`), Compatibility on Intel UHD Graphics 620, and the ART-01 front idle cell. Eight captured 1920 × 1080 frames passed the same body-row check used for the preview receipt. The six default frames measured 75–76 contrasting actor rows. Wide and close mill views measured 60 and 91. The 45° environmental projection is represented in the paintings themselves. The native fixture confirms registration and framing. It draws the concept artwork and has no simulated contacts.

| Study | Full-resolution native frame |
| --- | --- |
| Open pasture | [Open wilderness](../../.qa-evidence/ART-03/writer/native/open-wilderness-75.png) |
| Alder ravine | [Dense natural terrain](../../.qa-evidence/ART-03/writer/native/dense-woodland-75.png) |
| Tidal mill | [Cutaway at default zoom](../../.qa-evidence/ART-03/writer/native/mill-cutaway-75.png) |
| Slate saddle | [High road and low route](../../.qa-evidence/ART-03/writer/native/layered-passes-75.png) |
| Ancient Worldtree | [Monumental landmark](../../.qa-evidence/ART-03/writer/native/ancient-worldtree-75.png) |
| Unfinished rim | [Erased boundary](../../.qa-evidence/ART-03/writer/native/unfinished-rim-75.png) |

[Native calibration and filenames](../../.qa-evidence/ART-03/writer/native/calibration.json) · [Native log](../../.qa-evidence/ART-03/writer/native/native.log) · [Direct scene launch](../../.qa-evidence/ART-03/writer/launch.log) · [Graph checks and art hashes](../../.qa-evidence/ART-03/writer/review-checks.json) · [Local evidence hashes](../../.qa-evidence/ART-03/writer/evidence.sha256)

The evidence index contains 27 original files and has SHA-256 `5319303f8e19acd8a05119441ec00e8dd1a92a2f0bb5cecb61427f39c034b517`. Archive validation checked the two OpenRaster stacks, all 20 layer entries and the world map composite against the annotated PNG.

The initial capture failed a fixture-script type check before loading. The diagnostic is retained in [the initial native log](../../.qa-evidence/ART-03/native/native.log), SHA-256 `d3007e5cfea54bb819c7e9f3a79f071958c2b609c380c326c188f5e41c40e768`. The typed comparison and final art passed the managed rerun. The original failed job's scratch contained an empty temporary directory after process exit. The native comparison frames, revised-mill evidence and review materials remain available as the accepted baseline for ART-04.

Storage job closed 00b197843b2a4ca8bd950aa5f8430de5 complete
