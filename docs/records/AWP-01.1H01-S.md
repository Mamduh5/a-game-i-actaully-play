# AWP-01.1H01-S — Fresh Undying Design and Silhouette Exploration — Awaiting Owner Selection

Codex is the primary writer on `art/production` from `d04e2bed71ab35bd67ba654b80bef4c49e0a7930`. The scope is The Undying's three new painted concepts, the five proportion families, and their static comparison in the existing Studio.

The owner rated every prior pass at E for ability and passive presentation, rated the faces A/B/B and costumes C/A/A, and noted unsmooth movement, grip and model mismatch. The new concept work prioritizes distinct adult faces, legible body and costume shapes and separate protection cues. The animation concerns carry forward to the motion-proof phase after owner selection. [Runtime notes](../../CurrentRuntimequality.md) · [Design potential](../../FuturePotential.md)

The locked artwork is `60d0fd1440938cc47e84e63a985f4478114f2d30`. Art Studio integration is `30d581555506c22d3962e8dd2a9da89bc595ff81`. The fifteen stable IDs and original PNG hashes are in the exploration manifest. Each of the fifteen OpenRaster masters separates the six original paintings into editable panels. The built-in ImageGen prompts and input image hashes are beside the PNGs. The three initial design anchors were retained as S1 after inspection of the generated anatomy. S2–S4 were redrawn from their own new S1 concept reference. The first S5 drafts converged with S1, so each S5 was repainted with a stronger shape and retained its concept cues. All generation inputs came from the brief and this new series. [Registry](../../dev/art_studio/registry/H01_silhouettes.json) · [Sources](../../dev/art_studio/candidates/undying_silhouettes/README.md) · [First-pass witnesses](../../../../AWP-01.1H01-S/writer/initial/)

## What to compare

| Concept | Resting identity | Life Harvest | Siphon Pulse with Life Harvest |
|---|---|---|---|
| The Seamless | Dark tailored taper, split collar, pale chest inset, asymmetric forearm seam and silver hair streak | Narrow warm tissue seams on chest and forearm | Cool translucent slivers and a second contour around the shoulder and arm, with warm seams inside |
| The Chrysalis | Closed jade overlapping surfaces, exposed face, seed-shaped outer form | Paired warm openings in the jade surface | Radiant white vessel and shedding jade contours around the same warm marks |
| The Living Weave | Burgundy diagonal textile, oversized right cuff and short offset curls | Warm interlacing fibers on the cuff and ribs | A cool woven surface across the shoulders and arms with the warm weave retained |

Life Harvest is kill-earned persistent protection. Siphon Pulse grants separate temporary protection when the pulse deals eligible damage. Both can coexist. The plates are static surface studies of those states. [Authoritative Undying rules](../GDS.md#catalog-h01)

## Owner review

```powershell
powershell.exe -NoProfile -File "D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\AWP-00\checkout\Art-Studio.ps1"
```

Open **Explorations → The Undying · Silhouette exploration**. Use **Same proportion** to compare the three interpretations at one body proportion, and **Same concept** to compare all five proportion families inside one design. Start with **Gameplay oblique** and compare **60 px**, **75 px**, and **90 px** on **Plain** and **Kite Weir**. Use **Close-up** and the view menu to inspect front, rear, combat, passive, and combined protection studies. Use the **Select** button for the matching column or choose a slot and enter revision feedback with **Refine**. **Reject shown** records the visible set and **Revision history** opens the journal.

Find Graft Regent, The Second Guest, Nacre Anchorite, and their journal under **Heroes → The Undying**. [Original H01 handoff](AWP-01.1.md) · [Studio guide](../ART_STUDIO.md)

## Independent artistic disposition

The non-writing Codex substitute inspected all fifteen final sheets and 32 native captures. The designated Antigravity draft review opened the boards and timed out before a verdict. The substitute recommends all fifteen for owner selection after visually retesting the stronger S5 silhouettes, the closed resting apertures on Chrysalis S5, and the quiet resting fibers on Living Weave S5. The final Weave S5 also restored clean alpha in the native court. [Signed review and findings](../../../../AWP-01.1H01-S/reviewer/final/artistic-review.md) · [Reviewed image hashes](../../../../AWP-01.1H01-S/reviewer/final/witnesses.sha256) · [Antigravity draft attempt](../../../../AWP-01.1H01-S/reviewer/initial/events.jsonl)

Start with **Living Weave S3** and **Chrysalis S3** at 60 px on Kite Weir. Living Weave's cuff silhouette and distinct thread groupings are easy to follow at that scale. Chrysalis is a useful alternative for the closed-to-radiant transformation. **Seamless S2** provides a leaner, quieter shape. **Living Weave S5** tests a stronger graphic gesture with a much larger cuff. [S3 close-up](../../../../AWP-01.1H01-S/writer/native-20261209-173002/family-3-oblique.png) · [S5 close-up](../../../../AWP-01.1H01-S/writer/native-20261209-173002/family-5-oblique.png)

- Seamless has the subtlest Harvest cue at 60 px. The S4 guard shows a small extra pale forearm accent. Chrysalis separates the warm aperture less clearly against its white transformed body at 60 px.
- The Seamless and Chrysalis S5 obliques have tight foot gaps at 60 px. The enlarged collar, paneled cuff, flared trousers and sash placement also affect the S5 comparisons. S1 and S2 stay closest, especially for Chrysalis.
- The static paintings establish the illustrated shapes and state cues. A later shortlist has to establish animation, foot contact, facing, grip and effect readability in motion.

## Verification

The pinned Windows Godot 4.7 Compatibility Studio passed 101 checks and wrote 53 native PNGs. The run covered every view, both comparison arrangements, all three heights on plain and Kite Weir backgrounds, both protections at 60 px, exact-revision journal selection in slot E, capture replay, separation from the playable court, and the earlier H01 bindings. The visible resting figure bounds were exactly 60, 75 or 90 px in all 45 plain samples. [Native receipt](../../../../AWP-01.1H01-S/writer/native-20261209-173002/silhouette-review.json) · [Native comparisons](../../../../AWP-01.1H01-S/writer/native-20261209-173002/) · [Fixture journal](../../../../AWP-01.1H01-S/writer/native-20261209-173002/fixture-journal/)

A fresh archive of the Studio revision completed the pinned import and reproduced the five-column 75 px Chrysalis court PNG byte for byte. The final checkout passed the 39 legacy Studio checks. All fifteen editable layer stacks reproduced their original sheet pixels, and the 52 independently reviewed image hashes verified. [Clean replay](../../../../AWP-01.1H01-S/writer/clean-retest-20261209-173438/receipt.json) · [Legacy Studio receipt](../../../../AWP-01.1H01-S/writer/legacy-final-20261209-173701/verify.json) · [Source and scale receipt](../../../../AWP-01.1H01-S/writer/source-and-scale-verification.json) · [Evidence SHA-256 index](../../../../AWP-01.1H01-S/evidence.sha256)

### Storage reconciliation

The first Studio verifier attempts encountered a type inference error and a freed clock instance. The wrapper's first two clean-source replay attempts left an incomplete import and a script parse error respectively. These runs have retained logs and passing replacements. The draft Antigravity timeout has a retained transcript and the separate substitute disposition. The OpenRaster attempt that failed to find a transparent gutter retained its input PNG, and the selected revision rebuilt successfully. These closure lines retire the disposable scratch for those attempts. [Writer logs](../../../../AWP-01.1H01-S/writer/) · [Matte counterexample](../../../../AWP-01.1H01-S/writer/refinement/weave-s5-matte-fault.png)

```text
Storage job closed 65a8c705815a4f3d9a596b74a1746d64 complete
Storage job closed b2bf7698b4e146889bbded8dc541b19a complete
Storage job closed b13d1c341860460c9d2cbf6cf99d56fb complete
Storage job closed 84e2b507f68c4fb3a1132dce1a13948e complete
Storage job closed d6803efb1ce440a6be8a856c1a090e47 complete
Storage job closed 9b8446975f2a48f4a193ded72ce7cf17 complete
```
