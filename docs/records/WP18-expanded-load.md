# WP18 Expanded combat load across three active realms

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the Development fixture and verifier on `work/r20-wp18-expanded-load`. [Offscreen qualification](../QAS.md#qas-offscreen)

<a id="expanded-load-review-handoff"></a>

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini or the assigned non-writing reviewer reviews `9f1ad79531906ebeddaf0997c007b98b43275e9c..b68abfe256bd8c9b945a8d6500a611cf79d5269e`. The fixture compares 120 settled logical ticks and eight accepted movement inputs for two prepared players across identical local runs. Both are in the overworld with Warhammer, Arcane Focus, Familiar and Lance active while generated Silent Garden and Inverted Archive factions exchange strikes offscreen. The headless arm suppresses the foreground projection. The rendered arm measures the scoped view and frame intervals separately from closing each tick.

Pinned Godot 4.7 cold import, **578/578 GUT** with 28,815 assertions, the 309-resource Windows Player exclusion audit and isolated boot passed. In Windows Dev, four warmups and three measured headless/rendered pairs per load produced byte-identical authority traces within each load. The dense trace recorded 609 damaging contacts in the overworld and 480 in each remote realm, including Warhammer, Arcane Focus, Familiar and Lance hits credited to the player seats. The original 54-body WP18 density control reproduced its established trace. The inspected dense rendered frame shows both players, the beam and the scoped combat effects.

Measured on Windows 11 build 26200, i5-12400F, RTX 3060 and 960×540 Compatibility rendering, with one process at a time and isolated profiles. Each table value is the median of three run p95s in milliseconds.

| Bodies | Headless tick | Rendered tick | Rendered projection | Rendered frame interval |
|---:|---:|---:|---:|---:|
| 14 | 8.447 | 8.605 | 2.034 | 11.473 |
| 50 | 25.708 | 27.006 | 3.195 | 207.719 |

The dense rendered trials presented 15 sampled intervals per 120 ticks and the worst interval was 237.216 ms. Tick and projection figures time their respective calls. Frame intervals include engine scheduling and presentation. Capacity at 60 Hz remains open. The fixture uses prepared local seats and generated opposition. Authenticated split peers, ordinary elapsed Collapse, authored-world coverage and NF-04 retain their gates. Event advancement stays disabled.

Export Windows Dev with `res://dev/fixtures/wp18_expanded_load_probe.tscn` and run `python -B tools/qualification/verify_wp18_expanded_load.py <game.exe> <fresh-evidence-directory>`. Headless uses fixed 60 and the rendered arm uses native frame pacing. Challenge suppression of the remote realm ticks, loss of one weapon source and a changed input, outcome or world snapshot. Confirm that timing changes leave the authority trace intact.

The 78-file `.qa-evidence/R20/wp18-expanded-load/evidence.sha256` hashes to `0dab4f8f173e0e9bf102dcc0e3dbe57321a6eeadfa3c93b65757fb88be972182`. The `native/timing.csv` hash is `37be6becc3c26921659a6fefac9a8cbf215e3eccd282a139bbf68b68022863e2`. See `native/conditions.json`, each run's `trace.json`, `timing.json` and rendered `party.png`.

## Simulation phase profile

Codex added local timers to a disposable copy of the exact witness and ran three quiet and three dense headless editor runs at fixed 60. All six traces matched their corresponding uninstrumented exports. In the dense runs, median run p95 was 12.519 ms for enemy decisions, 12.220 ms for current combat settlement, 8.203 ms for strike release and 7.007 ms for the player turn. The phase percentiles describe separate distributions. The comparison points to both sensing and combat work for follow-up.

`.qa-evidence/R20/wp18-expanded-load-profile/stages.csv` hashes to `848b400290740fc62bbf38d04ceae5d44ab1c0c345abe4186d76918e60e19442`. The local instrumentation and replay are in `.qa-evidence/R20/profile_expanded_load.py`, SHA-256 `f1650883e62ecec2db40a49ce0510319ea6b8de482d1ab34e231ea7619410367`. The instrumented editor timings support attribution. The independent handoff above uses the uninstrumented native export.

A second disposable profile split the player turn and timed the kernel calls. All three quiet and three dense runs reproduced the uninstrumented traces. Over 120 dense ticks, the medians of run totals were 273.320 ms for 240 target queries, 296.794 ms for 240 delivery steps and 11.996 ms for 240 movement steps. The 71 kernel resolve calls totaled 474.643 ms with a median run per-call p95 of 17.099 ms. The matching quiet target-query total was 50.036 ms. Scope further work to query cost and preserve the moving and reclassified geometry witnesses.

`.qa-evidence/R20/wp18-party-settlement-profile/detail.csv` hashes to `0a23d497e8c36027c00c8e0e1c96d294eff9d22d9fac037e07d0f9f6646c7bd2`. The added instrumentation script `.qa-evidence/R20/profile_wp18_party_settlement.py` hashes to `b3691f0c8d9fe857c671f4b2d4bc05d4f2a4c04c15348baf43566456197c93a6`.

Two finer profiles each reproduced the same three quiet and three dense authority traces. In the first, the medians of dense run totals were 58.420 ms for opening groups, 107.425 ms for publishing and 350.243 ms for resolving 75 waves. Drafting the postings accounted for 307.882 ms of wave work. In the second, the medians were 177.726 ms for 1,569 hit drafts, 74.549 ms for 1,199 target copies and 3.704 ms for claim ordering. A targeted follow-up can isolate numeric drafting and copy cost while preserving the approved WP04 quantity and WP09 posting behavior.

The kernel table `.qa-evidence/R20/wp18-kernel-phase-profile/detail.csv` hashes to `738c2211f2223db7694536e85d03012bdc29855a973e97934ca2923f081f9847` and the hit table `.qa-evidence/R20/wp18-draft-hit-profile/detail.csv` to `439c4c16d0aa842b50890cae6a419d2c3bdefe417630d721d388abdbe627dad4`. The corresponding local instrumentation scripts are `profile_wp18_kernel.py` and `profile_wp18_draft_hit.py` under `.qa-evidence/R20/`. These are instrumented editor measurements. The native capacity result is recorded in the review handoff above.

<a id="independent-r20-antigravity-disposition"></a>

## Independent R20 disposition (Antigravity/Gemini, 2026-12-01)

**APPROVED WITH NON-BLOCKING LIMITATIONS** (measurement harness & offscreen-equivalence baseline accepted; **60 Hz dense capacity and `NF-04` remain OPEN**). Tested `9f1ad79531906ebeddaf0997c007b98b43275e9c` → `b68abfe256bd8c9b945a8d6500a611cf79d5269e` (cold import, 578/578 GUT / 28,810 assertions, 309-file Player audit/boot). Sequential 16-run `verify_wp18_expanded_load.py --repeats 3` produced byte-identical authority traces matching writer digests (`quiet` `63555b7f...`, `dense` `f8858263...`) across all 3 active realms and 4 player producers; rendered `3-dense-rendered/party.png` visually inspected. Independent dense medians (30.457–31.953 ms tick p95, 247.717 ms frame-interval p95) confirm 60 Hz dense capacity and `NF-04` remain open. Non-blocking verifier nits: `verify_wp18_expanded_load.py` expects `game.exe` (via `with_suffix(".pck")`) and checks `party.png` byte size `> 24` rather than PNG header. [R20 review record](R20-independent-review.md#wp18-load)

## R20 integration on dev

**INTEGRATED.** The approved expanded-load authority witness entered `dev` at `888810c6c0ea3d28b5c06a914d4fbb97589d948f` with the [recorded writer regressions](DEV-INTEGRATION-R20.md#writer-regression-evidence). The [integration map](DEV-INTEGRATION-R20.md#integration-on-dev) links the verified composition to the exact independent source disposition. The package retains its remaining acceptance conditions.
