# Environment art direction

Use the owner’s graphite-watercolor countryside illustration and accepted ART-03 art as the craftsmanship standard. ART-04 applies those qualities to one continuous scene. Its owner visual cohesion decision governs adoption for further environment production. [Artistic origin](records/ART-03.md#artistic-review) · [Playable cohesion benchmark](records/ART-04.md)

The owner found the ART-04 art and The Undying visually compatible and identified fixed apparent road widths on approach. ART-04B compares two camera projections on one site with independent metre-scale artwork and ground anchors. It is awaiting owner review of how the world feels in motion. [Spatial presentation benchmark](records/ART-04B.md)

## Drawing and composition

| Convention | Application |
| --- | --- |
| Graphite and edge definition | Keep the clearest strokes at contact edges, openings, broken structure, cliff lips and changes of plane. Use lighter strokes for receding foliage, far slopes and ordinary soil. Weaken the emphasis of surrounding ground before weakening the drawing of an object. |
| Materials and lighting | Hatch ash timber along the grain and stone across fractures and block joints. Retain surface-specific texture in shadow. Light from the upper left and carry shadows lower right. Start contact shadows close to the root, threshold or actor’s grounded foot and soften the cast shadow with distance. |
| Paper, temperature and color | Share warm off-white paper across a continuous site. Keep graphite cool and leave quiet paper between illustrated clusters. Let slate blue, gray olive and muted timber provide local color. Confine the stronger violet to the unfinished scarp and keep it off ordinary ground. |
| Density and overlap | Put detailed vegetation in natural pockets near moisture, rock and woodland margins. Maintain open sightlines across the meadow and room to walk through the road and bridge approaches. Use competing dark shapes sparingly near a place that must read as a warning or playable route. |
| Perspective and scale | Use the ART-02 45° projection, 26.5 units per metre and a 1.8 m adult. Use about 75 px default at 1920 × 1080 and author useful views at 60–90 px. Assets share one logical ruler. Use the Undying’s registered foot and rendered pose for checks. [Art scale reference](ART_SCALE.md) |
| Foreground and interior | Anchor roots, actors and structure at their ground contacts. Give opaque roofs and crowns separate layers where they can hide the player. Fade the roof inside the room and ease a local transparency window through foreground foliage only over the occluded character. Preserve ground texture, planted roots and readable obstacles. |
| Visual hierarchy | Keep dangerous warnings, player cues and environmental hazards prominent. Use outline geometry, rhythm and shape as well as color. Keep ordinary ground quiet where the warnings compete for attention. Follow the GDD’s complete priority order for teammates, enemy silhouettes and secondary effects. [Visual information priority](GDD.md#152-visual-information-priority) |

## Component handoff

Keep continuous ground and its fixed context together where they share paper and baked contact cues. Preserve separate fitted roof, front wall, canopy, roots and shadow layers where they need to move or reveal the actor. For each modular component, record its stable source file, original crop, position and size on the parent plate, projected ground anchor and the independent footprint data. Use transparent pixels outside the asset and check the actual foreground composite over light ground and dark material.

Use one upright ruler and align matching ground planes. ART-04 uses a static 1536 × 1024 terrain plate, a registered high-detail crossing and trimmed RGBA props. The native preview draws each terrain layer as one quad, clips scenery to the viewport and skips offscreen crowd samples. Qualify further atlases or streamed terrain when their actual scene counts and costs justify them. Measure warning legibility, scale and foreground behavior on connected terrain before extending this convention to new sites. [Placement data](../dev/fixtures/art_04/runtime/placements.json) · [Footprints and anchors](../dev/fixtures/art_04/layout.json) · [Layered source](../dev/fixtures/art_04/source/mill-bend.ora)
