# C10 Ricochet Shard against fixed solids

<a id="c10-ricochet-rank-claim"></a>

## Rebound Momentum and Splinter Reflection

**IN PROGRESS.** Codex owns P13 ranks three through five from `2359e3a0fcde83daaa139a72bbf1a85640945da2` on `work/r73-c10-ricochet-ranks`. Antigravity/Gemini or the assigned non-writer reviews. The scope covers bounded damage from certified rebounds and a single weaker offset shard from the first rebound. Verify offense and rank snapshots, the contact and lifetime bounds, corner and grazing controls, and the original two ranks. [P13](../GDS.md#catalog-p13) · [C10](../IMPLEMENTATION_PLAN.md#c10)

## Writer claim

**RELEASED FOR REVIEW.** Codex owned original P13 ranks one and two, the locked catalog entry, certified flight against fixed terrain and native witnesses. [C10](../IMPLEMENTATION_PLAN.md#c10) · [P13](../GDS.md#catalog-p13) · [Approved delivery and geometry](WP10.md#independent-re-review-91dcaf0)

<a id="independent-review-handoff"></a>

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini or the designated non-writing reviewer reviews `43e7a431546bdca4182a3d0477961bda6b88bec0..5123e57b9d7e31e870ba665652b545a4f898e1ec` on `work/c10-ricochet-shard`. The provisional OWNER-T04 values set one live paid flight, radius 2, 12 units per step in free travel, 260 units of path, 28 steps of life, 84 base recovery, 10/12 base physical damage, up to five admitted contacts and up to two rebounds. The initial heading and offense stay with the paid source. The first reached fixed face or cap needs a certified inward approach and agreeing tied normals. A rebound retains the certified clear prefix and begins its outward flight on the next step. A later segment may hit the same life once its three-tick interval passes.

Pinned Godot 4.7 cold import, **549/549 GUT** with 26,661 assertions, the 301-file Windows Player audit and isolated boot passed. Focused controls covered extra shapes belonging to one life, rank-dependent damage, equal-time terrain precedence, held ownership after owner death, distance exhaustion, a rapid return inside the target interval, a third blocking surface, and the packet budget for the optional cue. Oblique reflection reversed the horizontal component while preserving the vertical one. Initial overlap, grazing, a mutable edge and opposing corner normals ended their scoped flights without generating a rebound.

Export Windows Dev with `res://dev/fixtures/c10_ricochet_probe.tscn` and run `--headless --fixed-fps 60 -- wall <capture-dir>`. Repeat rendered at 960×540 and for `open`, `mutable` and `unlearned`. All four headless/rendered pairs matched. The fixed wall reflected at step 9 from (154, 174), changing heading from (0.894427, 0.447214) to (−0.894427, 0.447214). The outbound contacts published at steps 5 and 8. The reflected target's contact in tick 12 published at step 13. The open and mutable-wall arms each hit only the two outbound targets. The unlearned control emitted no shard. The inspected step-10 frames show the two different travel directions. Both earlier returning Chakram pairs repeated their exact receipts.

The 58-file `evidence.sha256` at `.qa-evidence/R17-R18-integration/ricochet/` hashes to `2fc25fd0ca52153b61151ea504da3ba7c572139be2c0f41c2134ee889a3aeaa0`. Challenge oblique cap and seam cases, close repeated contacts and a simultaneous terrain/target tie. The native fixture uses controlled P13 ownership and the recipient codec in one process. Separate authenticated P13 peers, actual career acquisition, dynamic/destructible reflection, rank milestones and evolutions remain open.

## Spatial Reach compatibility

The isolated rehearsal `e1eb70174c6811d65c90101e35202a5e9ccd6045..19a8e217b509df82b737e16ac5757b3add03d1c0` on `work/r19-c10-geometry-rehearsal` combines the exact [Spatial Reach](C10-spatial-reach.md#independent-review-handoff) and P13 sources. It retains both locked roster entries under `V42.6-R1-starter-18-geometry`. It passed **551/551 GUT** with 27,076 assertions, the 301-file Player audit and boot, and all nine native pairs with exact isolated receipts. The 67-file `evidence.sha256` under `.qa-evidence/R17-R18-integration/c10-geometry-rehearsal/` hashes to `c9358b639916551a6f6762b72adaf35fc335ff4c91f340b76915e2a114883067`. Both parents retain their independent review gates.

<a id="temporary-codex-r19-disposition"></a>

## Temporary Codex R19 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `43e7a431546bdca4182a3d0477961bda6b88bec0` → `5123e57b9d7e31e870ba665652b545a4f898e1ec`. The authored fixed wall reflected the paid shard. Open and mutable surfaces produced no return hit.

Rehearsal `19a8e217b509df82b737e16ac5757b3add03d1c0` · **APPROVED WITH NON-BLOCKING LIMITATIONS**.

[Independent evidence and scope](R19-independent-review.md#ricochet)
