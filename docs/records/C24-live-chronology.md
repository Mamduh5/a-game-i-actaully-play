# C24 live motion chronology

## Writer claim

**RELEASED FOR REVIEW.** Codex started the scheduler regression on `work/r22-c24-live-chronology` from `dev` `b42f99c14864d37d03970f4a18b5eca39f4c44ae`. The test in `tests/unit/test_realm_geometry.gd` exercises the [exact chronology vectors](C24-chronology-oracle.md#reference-cases) against the integrated partial-interval source. [Interval review](C24-motion-interval.md#independent-r20-antigravity-disposition) · [Integration](DEV-INTEGRATION-R20.md#integration-on-dev)

## Native chronology witness

**VERIFIED AND INTEGRATED.** The exact test source `d555b3c3c9aed69e86ef757c106316de051817c5` passed pinned cold import, **609/609 GUT** with 31,560 assertions and the independent Python vector oracle. The added test starts with a frozen receiver at 3/5 and moves the receiver to certify contact at 1/2. It replaces a different moving pair's provisional 3/5 contact after the preceding quarter-tick impulse. The detached 7/9 suffix remaps to 5/6 and sorts after the independent 3/4 lane. A separating destination empties the suffix without mutating the original geometry. The first test at `c9a2fa31ce63529607084117ff98e7d38d5e85cb` assumed that the outward bounds coincide with dyadic roots. The corrected test uses exact certificate comparison for those roots.

`0679f16d0d7eadd4fb4b9442dd45b121bb1e672a` carries the verified test on `dev`. Source and test paths match the verified archive. The test-only change keeps the original Player evidence applicable. The eight-file manifest under `.qa-evidence/R22-integration/c24-chronology-corrected/` hashes to `f341df7d2acc2963df2d2315ea0d3e4d8f6fe244c067616636658e3560bdf79c`. Its `gut.xml` hashes to `ca846dc3f1a800f281b87bc1820b6cd13ed428319f61b2f9e1b5208cd4cdbca6`. The original failed bracket assertions are retained under `c24-chronology-witness/` with manifest `7030b23aa74006c90a6c7358e2bebb2973cdd86427fb68c21b417a69b2d60bc1`.

## Tied realm impulse review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `d555b3c3c9aed69e86ef757c106316de051817c5..12f0abe0b890b1fa6b38b24aabb81fd00dfbd81a` on `work/r22-c24-live-chronology`. `WorldActivity._drain()` groups realm fields at the earliest certified instant and settles tied impulses in stable realm order ahead of same-instant combat. The test uses real expanding fronts and movable crates in two realms and registers the fields in opposite orders for the fractional and tick-end cases. Both previews reflect the impulses before tied combat and the crate poses still reflect the settled start. On the old scheduler with the new test overlaid, the fractional case dispatched Silent Garden ahead of Inverted Archive and failed the order assertion. The corrected source settles Inverted Archive first in both cases.

Cold import and GUT on the exact candidate passed **609/609 with 31,576 assertions**. The earlier `05ab82139ca6132b183c3d5a5708d459c932f7ea` test missed the excluded-participant argument and the runner rejected the script load. The corrected production source at `e0e3afa35a6a4628dc994d5570cc91d98d0ec5ed` passed 609/609 with 31,574 assertions. The two verified revisions differ only in the unit test. The native checks used freshly exported packs and pinned Windows executable and SQLite bytes verified against the previous exports. The 319-resource Player audit and isolated boot passed. Two direct Pillar cases and five Warhammer cases reproduced prior receipts in both display modes. The rendered tip-impact capture shows the three-member pillar stopped at the receiver. The four expanded-load runs matched the approved quiet and dense authority receipts. This single pair per load leaves dense capacity and NF-04 open. Dense p95 was 27.736 ms rendered and 28.421 ms headless.

Reproduce with the pinned import/GUT runners and `test_world_orders_certified_object_impulses_with_combat_and_tick_boundaries`. Repeat the [Pillar and Warhammer arms](C24-wave-impulse-order.md#independent-review-handoff) and the [expanded load parity controls](WP18-expanded-load.md) on Windows Dev. Challenge the replacement of a later proposed impulse by an earlier realm field and the tie at a tick boundary where combat waits until the following drain. The draft field order faults closed on an unresolved comparison. Independent disposition and integration are pending.

| Evidence under `.qa-evidence/` | SHA-256 |
|---|---|
| `R22-c24-wave-order/writer-evidence.sha256` (12 files) | `2e342469be7c2a286dfc8f89b9ef89e95fa44a447ff05ec07a7ba1fff61046b2` |
| `R22-c24-wave-order/gut.xml` | `731b30332918beffc6df32453afc61cabb1bb7688aed01c7628245bbb2f44158` |
| `R22-c24-wave-order/base-control.xml` | `4c3b400b74be2d7aa02ec10b0680996d5333fabdf734d825432a28729120e200` |
| `R22-c24-wave-fixed/writer-evidence.sha256` (103 files) | `3e4abf122beeb9ac495fa10ecdb9a9181061809c078c8db7929a4c57eedf6ea0` |
| `R22-c24-wave-fixed/expanded/conditions.json` | `b1b6d9f63b19ee1177b6a7c0af3d2c3288b632e8c4238b1168cf09a00a408daa` |
| `R22-c24-wave-verification/writer-evidence.sha256` (six files) | `56b3270001a19af42a7c1920561b61d899a465e0a367bfe387588420198d91b1` |

## Remaining live work

The live step owner must present coherent realm poses at the selected contact instant and resample affected suffixes after causal changes. Use the chronology vectors within a host-step fixture and replay with changed registration order, tied contact, route obstruction and separation controls. Creature damage and control, pickup settlement, C25 and C26 retain their gates. The package remains **IN PROGRESS**.
