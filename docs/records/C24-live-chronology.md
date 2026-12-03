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

### Live Warhammer motion writer claim

**IN PROGRESS.** Codex owns the live motion boundary for the W05 consumer on `work/r28-c24-live-motion`, beginning from `dev` `b95dbe9e50f0bae088b11b9061e56d89e546a035`. The scope starts at `WorldActivity` and `WorldObjectField` and includes their Warhammer witnesses. First reproduce paid momentum that leaves the Fallen Pillar stationary on ordinary encounter ticks. Then settle actual host-driven motion with coherent poses, contact ordering and exact retry. The earlier fixture's explicit post-step call remains a control. Antigravity/Gemini or the owner-assigned non-writing reviewer checks the substantial shared boundary.

The baseline control `3272f4a583244d7fdea2994937cbed9f62cbc27b` adds one test to the otherwise unchanged encounter. All 33 ordinary encounter ticks closed and the Warhammer's wave deposited one impulse, but the canonical pillar pose stayed at (150, 185). Both movement assertions failed as intended. The other 616 tests passed and there were no script-load errors. The test does not call `advance_movable` outside the tick owner.

The disposable suite left no files in managed scratch. Preserve `.qa-evidence/R28/base-control/gut.xml` SHA-256 `626da4c31b25da8310799e3d0b292c450ba9afba8463fae6c5030a2f241a3446` and `gut.log` SHA-256 `b8ff4c80502f61bba045f5c48012b736ad3f32a2e06f990b94a0a2c356efb417`.

Storage job closed 4f00ea7792864a069f9c5cd9a97442f5 complete

<a id="c24-joint-motion-prefix"></a>

### Joint motion and route-safe pose publication

**IN PROGRESS.** The isolated writer head `62a4906321eb2d26577769170364e38f2da10dd3` (tree `a853c04f3bd994ed768914e1bc0a5bcc33709ad4`) adds the joint interval and common-prefix publication to the baseline regression `3272f4a583244d7fdea2994937cbed9f62cbc27b`. Every moving member is staged before any sweep. The earliest certified contact group retains directed member IDs in stable order. Initial overlap uses resolved relative motion before excluding a departing pair. A common prefix rechecks actual rounded endpoints, geometry and momentum versions, and the combined swept footprint against required routes and reserved approaches. Only then do all affected solids commit their poses to the canonical index.

The focused cases match the offline 1/2, 3/5, 3/4 and 5/6 ordering and preserve staged pose state when planning. A changed receiver can delay a predicted contact past the independent lane or remove it. Two individually safe footprints can close both exits jointly and are refused. A stale plan, exact contact endpoint and blocked rescue approach refuse publication. A shorter legal prefix preserves the compound tip offset. The first trial exposed StringName sort order in the tied report. Lexical entity ordering now agrees in both registration orders.

Pinned cold import passed. On the exact head, the suite passed 621 of 622 tests with one failure, the retained ordinary Warhammer movement regression. All five new checks passed and there were no script-load errors. A fresh Windows Dev export reproduced both Fallen Pillar and all five Warhammer fixture receipts in headless and rendered runs. The inspected captures show the pillar stopped at its tip receiver and the Warhammer front reaching the exposed tip. The 321-resource Windows Player pack audit and isolated boot passed. The native fixture path still exercises the existing explicit motion call.

This checkpoint preceded the [live host connection](#c24-live-motion-review). It retains the opposing ordinary-encounter result and prefix evidence.

| File under `.qa-evidence/R28/` | SHA-256 |
|---|---|
| `joint-motion-first/gut.xml` | `96be3168b4269e567856be9599b3fb02340156cac6b5d54d1e765bb756a88ac8` |
| `joint-motion-prefix/gut.xml` | `aeb7642cb127078606b9bff52d400798a10fde0323ac276b8b1791d8d237bf5c` |
| `joint-motion-candidate/gut.xml` | `438255dc2eebf39bc6dba1d9ef5ccf66e6b65ad76f159a70a8a69a6f37f9b4a3` |
| `joint-motion-candidate/dispatch-source.json` | `bb0161d9c7b1658e4a1d3be7d4aa588165130a150612e60ed1674f44a0571cdd` |
| `joint-motion-candidate/native/pillar/summary.json` | `42bdc6d28549875429d63025761b49ad42c3742300598145c40da439961ad52c` |
| `joint-motion-candidate/native/hammer/summary.json` | `7a9963d7671eac553e0f58f59d59aa1205fa25fec8e377a49c4ee419615645a1` |
| `joint-motion-candidate/native/pillar/impact/rendered-fixed/stopped.png` | `ee692fbc97cb2a5803d0d594c1bf758e68cdb565f6131977c0753e6fe5aab536` |
| `joint-motion-candidate/native/hammer/pillar-tip-cover/rendered-fixed/hammer-30.png` | `1c2c32fa5b1e8fbffad79a4c41a91fb93235317eb1227958722d7ef65feee26a` |
| `joint-motion-candidate/oracle.json` | `e8ca870cd37aa92856bf4053452ec49f0428995a19b6d70378395a086bdbab35` |
| `joint-motion-candidate/player-manifest.txt` | `6338356ddd3ceba4329c51b5c051abd2b8e9ca407b883f0f21f4681d2180d759` |
| `joint-motion-candidate/player-boot-isolated.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |

All three GUT sessions finished and have separate retained JUnit and runtime logs. Their disposable scratch directories held no files.

Storage job closed 923df7a7dba44575aad292313b001c28 complete

Storage job closed b17be3b252ff4263a89d122626c7fb24 complete

Storage job closed 81edfcebbb154c9196672e3b64cd2373 complete

<a id="c24-live-motion-review"></a>

### Independent review of live host motion

**REVIEW REQUIRED.** Codex releases the W05 and live object-motion boundary on `work/r28-c24-live-motion`. Antigravity/Gemini or the owner-assigned non-writing reviewer checks `4d33bddd1d28ae1103f4e21d44ddb0e13a4b622b..8f3340be8bbd41020be3ab7cc09f547d91579ea4`, tree `34f542bca916e4570fb586a2e0fe8601f4298838`. Scope covers the preceding joint prefix, the ordinary host drain, shared motion and field reaction order, and the W05 fixture using closed encounter ticks.

- The world chooses the earliest pending physical, field, or combat event using exact time comparison. It publishes certified poses for the represented interval leading to that event. Each fixed frame keeps its motion cursor and the affected bodies through an earnings wait. Route constraints can halt a path without an impact and leave the still-legal paths moving. The root maintains stable realm and member ordering.
- Solid contact uses the existing relative-mass and strongest-normal rules. A mirrored moving pair makes one causal contact group, and the existing isolated-pair transfer can change the remaining paths. The live test records two one-unit durability debits from one accepted transfer, movement on the resampled suffix, and an independent crate advancing through the interval. The route control protects the reserved rescue approach while the separate crate completes its motion. The ordinary W05 test now passes. The SQLite refusal and retry preserve the held pose and apply the next displacement once.
- Exact pinned cold import and **624/624 GUT with 32,088 assertions** passed. All 14 native cases passed. The two direct Pillar controls and the unchanged Warhammer hit receipts match the prior results. Full cover leaves the pillar still. An exposed tip moves only over the remainder of the certified arrival interval and then attenuates once per subsequent tick. The native driver checked all 33 poses analytically in headless and rendered modes. The inspected ordinary and covered-tip renders show the host-published compound pose. Windows Player passed the 321-resource exclusion audit and isolated boot.
- The expanded three-realm runs reproduce the accepted quiet and dense authority receipts in both display modes. One measured pair followed warmup. Dense p95 was 26.698 ms rendered and 29.302 ms headless. WP37 retains capacity qualification.
- Reproduce with the pinned import/GUT and Windows exports. Use `.qa-evidence/R24/export_dispatch.py <checkout> <reviewer-output>` and run `.qa-evidence/R28/run_live_motion.py <reviewer-output>` and `.qa-evidence/R28/run_live_expanded.py <checkout> <reviewer-output>` in managed native workloads. Challenge a physical contact tied with combat, a same-tick stored-cursor retry, and a route-clamped mover with another legal path. Attach separate reviewer evidence. Authoritative creature HP/control posting, durable pickup settlement, C24 closure and C25/C26 prerequisites remain open.

| File under `.qa-evidence/R28/` | SHA-256 |
|---|---|
| `live-candidate/gut.xml` | `5ff60463db01d9760e5db6863e09d9487e71a57ec69e618320ed328eb235bbed` |
| `live-candidate/dispatch-source.json` | `c0074ed5489166b4ff82cb3ff3b60e4f254ccff6de33cae8b8413e117bf6a54b` |
| `live-candidate/native/live-motion.json` | `e6e5a5f47dd23edc26444948427cc735c3e81d907cb24396795e1a52c90bc133` |
| `live-candidate/native/hammer/pillar/rendered/hammer-30.png` | `f971b6e6406bdac2242b53b1e2a15a3017c15a831abe622cff5675ba23d2323a` |
| `live-candidate/native/hammer/pillar-tip-cover/rendered/hammer-30.png` | `3b6b06566e3dec641ae41a90ec5a81247f2ea8ec9483c2126f9d9971236c2a80` |
| `live-candidate/expanded/conditions.json` | `189e114def57b0122dee1b6699a8de607d55cf16e9b7bf049243b985106f635e` |
| `live-candidate/expanded/timing.csv` | `0c4a7ed70870f8825476dabbe979ba4ed32cc4f3e27f6197306fd2feda47f8b9` |
| `live-candidate/player-manifest.txt` | `6338356ddd3ceba4329c51b5c051abd2b8e9ca407b883f0f21f4681d2180d759` |
| `live-candidate/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `run_live_motion.py` | `09a863534009fa84a498b15c3fe1156075e6508b2028b1da0d262857bc55e6d7` |
| `run_live_expanded.py` | `4e2d56d1ea909a0762becdfda57acbe031a47ecd8e958ec0d223955bb887f88e` |

The preceding writer trials are retained under `live-first/`, `live-contacts/`, `live-corrected/` and `live-full-tests/`. They exposed obsolete detached-motion assertions, test script parse errors and one exact floating-point position assertion. The corrected suite includes all 70 test scripts. The four failed jobs left no files in managed scratch.

Storage job closed a8c5a88eb13a4fb5a84c45b7ed4a8555 complete

Storage job closed 7ae62a6f86ac40e7a29394e0246b1f63 complete

Storage job closed b1e9c040a1b94941b3efec643800593a complete

Storage job closed 288a1981168e419e82495c2664d3472c complete

<a id="independent-antigravity-disposition"></a>

### Independent disposition — live host motion (Antigravity/Gemini, 2026-12-03)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS.** Antigravity/Gemini independently audited `4d33bddd1d28ae1103f4e21d44ddb0e13a4b622b..8f3340be8bbd41020be3ab7cc09f547d91579ea4` (tree `34f542bca916e4570fb586a2e0fe8601f4298838`) and verified it cleanly within the composed C24 R28–R37 stack (`a546482e084bc666cd9e1b566aecdac6345f1d0c`). All writer SHA-256 digests under `.qa-evidence/R28/` verified verbatim (including expanded-load controls `189e114d...` / `0c4a7ed7...`, retained under WP37 capacity qualification). Independent clean-archive execution passed 651/651 GUT, the 431-check C24 adversarial probe, the 321-file `Windows Player` audit/boot, and all 14 headless and rendered Pillar and Warhammer arms of `.qa-evidence/R28/run_live_motion.py` matching `live-motion.json` (`e6e5a5f4...`) byte-for-byte. See the [composed C24 R28–R37 stack disposition](C24.md#independent-antigravity-c24-stack-disposition) for full evidence hashes and retained C24/C25/C26/WP37 boundaries.

<a id="substitute-codex-disposition"></a>

## Independent disposition (Codex, 2026-12-03)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS.** The owner-authorized substitute Codex reviewer examined `d555b3c3c9aed69e86ef757c106316de051817c5..12f0abe0b890b1fa6b38b24aabb81fd00dfbd81a`. Cold import and all 13 focused world-activity tests passed. The scheduler replaces a later proposal with the earliest certified group, sorts tied realm fields before same-instant combat and preserves the tick-end input ordering.

The separately archived reviewer probe passed 125 checks against `12f0abe`. It used three fields with reversed registration, a later proposal replaced by an earlier tie, a tick-end tie and an unresolved next impulse. The same probe failed three ordering checks on the old scheduler from `d555b3c`. The candidate settled momentum without advancing object poses. An unresolved group returned `world_object_order` before settlement.

The reviewer verified the pinned native files and the exact source delta from `e0e3afa35a6a4628dc994d5570cc91d98d0ec5ed` to the reviewed head. That delta changes only the unit test. Two Fallen Pillar and five Warhammer headless/rendered pairs matched their retained receipts. The tip collision settled 48 damage with no resting impact. The route stayed reachable. The inspected captures show the compound pillar before impact and stopped at the receiver, and the covered-tip Warhammer arm. Quiet and dense traces matched the retained authority results after a warmup and one pair per load. Dense step p95 was 30.420 ms rendered and 29.926 ms headless. Dense capacity remains a WP37 qualification. The archived Player exclusion audit was reproduced.

An initial rendered Pillar case reported a successful simulation receipt after two physics ticks arrived before one draw. The second signal connection failed and the stopped capture was absent. That attempt is retained. The exact same build passed the rendered consumer matrix with fixed 60 Hz frame pacing and all required images. Use complete capture checks for this fixture. The expanded workload used its normal rendered pacing.

Integrate the exact scheduler scope and verify its consumers on `dev`. Coherent live poses, causal resampling, authoritative creature HP/control, finite pickup settlement and the C25/C26 package prerequisites remain open.

| Reviewer evidence under `.qa-evidence/substitute-codex-2026-12-03/` | SHA-256 |
|---|---|
| `c24-exact/gut.xml` | `637a53da9ba22754c89604d95f3387048f1d6a55eceae7e2786ea62153a4a708` |
| `c24-tied-adversarial/probe-result.json` | `71535b3155a6063113cadcd07743d9337b7e6919f3315928faa479028bfb15db` |
| `c24-tied-base-adversarial/probe-result.json` | `ab561faada720ccd9d32d60dd87698ba543acd725e985db9180be6990f129f69` |
| `c24-native-fixed-frame/binary-native-dev.json` | `1282d7d032675ce0e75feca927230f882e2e36f1feaca8f988715cc229e860bb` |
| `c24-native-fixed-frame/c24_pillar_probe-impact/rendered/stopped.png` | `ee692fbc97cb2a5803d0d594c1bf758e68cdb565f6131977c0753e6fe5aab536` |
| `c24-native-fixed-frame/expanded/conditions.json` | `b1b6d9f63b19ee1177b6a7c0af3d2c3288b632e8c4238b1168cf09a00a408daa` |
| `c24-native-fixed-frame/expanded/timing.csv` | `f24c2a7ff2ecb8ad2c2819cb1afb6578b23a1b17917b3a7c1b906eeeca85e9c3` |
| `decoded-c24-captures.json` (28 rendered captures) | `bee28a56dc38d896a885edaca7ab9908c93b6a1103d61b316cfcc8a8061ba60e` |
| `c24-native-retest/c24_pillar_probe-impact/rendered/runtime.log` | `bb5bc8d9e63a61b8912204ea320605f2f8cf764bf1f4ce3cfe9dcc92c22f027c` |

The interrupted C24 reviewer jobs contained empty temporary directories. The separate original probe, logs and test report remain under `.qa-evidence/closure-batch-r24/`. The two subsequent launch and capture attempts are retained in `c24-native/` and `c24-native-retest/`. Their source staging is rebuildable from the exact archived candidates.

```text
Storage job closed 067b06e15fd14d79a10fa30750a48211 complete
Storage job closed 62933e4d8e9c4e379f103e1629da7500 complete
Storage job closed c2a28f28862f4282a379575fe5d46d3f complete
Storage job closed fb9739376a6a4d31b9e3632ab4323962 complete
```
