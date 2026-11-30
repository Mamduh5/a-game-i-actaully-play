# WP18 Dense full-step timing and combat scheduling

## Independent disposition (2026-11-30)

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `f441a783d56587246533a4fb37af4659a6c36866`, tested head `fa1513c4512e0723b065f7aea996c70c4839492c`.

The [numeric posting rules](../TDS.md#tds-quantities) require exact branch outcomes at the thresholds. The specialized mitigation ratio cancels only when the recorded operands make that exact. Exact zero-error whole pools compare their whole debit directly. The reviewer checked 196 formula vectors and 81 threshold vectors against a Python rational oracle on both Git trees. Cases straddled the int64 limit, used widened coefficients and 100-digit quantities, tested quarter-unit adjustments on either side of equality, and checked that exact debits preserve an existing signed error and its earlier snapshot. Both trees matched all expectations.

The exact head had 491/491 declared GUT passes, clean Windows Player exclusions and boot. The WP04 amount, ledger, workload and mixed-layer validators passed, including 2,223 headless and 360 rendered mixed-layer histories. The exported WP09 driver produced the same 99 postings at budgets 180, 1 and 11, with the established trace `e7817cb5bc1fbac22d27b8ca9f4b0ef7131e39ef795cc7d123c5d756bb003924`.

Four native base/head pairs and four interleaved same-binary pairs on this host preserved the 54-body, 120-tick trace `c862244bf06de589712aa71df3a93c89a85e0b933206c853c13cb7668cb23cce`. Median run p95 went from 22.643 ms to 17.578 ms. Median paired gain was 5.493 ms and the median absolute same-binary p95 difference was 0.479 ms. All candidate run p95s exceeded 16.667 ms. The largest candidate step was 23.432 ms. Headless, rendered full-view and switched-view traces matched, with both 960 × 540 rendered captures inspected. See `wp18-posting/oracle-summary.json` and `wp18-posting/dense-summary.json`. Run `numeric_review.py` for a fresh paired run.

Approval covers the arithmetic and measured controlled workload on this exact source. Recheck the relevant numeric and timing cases on the resulting integration. NF-04 full-load native qualification and event advancement retain their existing gates.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#wp18-exact-integral-damage-posting)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

## Dense phase capture

Codex profiled exact `dev` `248cdc62c0ceec1bfae014e33215672208d6b6b8` in an uncontested Godot window. Two Windows Dev builds used pinned 4.7 stable `5b4e0cb0f`, isolated profiles, MCP off, seed 18061, 54 bodies in three active realms and 120 full steps. The first used the exact source. The disposable instrumented build measured stages inside each step and added the same fixture's three-pane rendering for the rendered arm. The host was an i5-12400F with an RTX 3060 and Windows build 26200. All 23 runs, including three warmups, reproduced the approved `trace.json` SHA-256 `c862244bf06de589712aa71df3a93c89a85e0b933206c853c13cb7668cb23cce`.

- The two arms of the uninstrumented same-binary comparison had median run p95s of **19.553 ms** and **18.800 ms**. All 12 runs exceeded the 16.667 ms step budget at p95. The worst individual step was **33.005 ms**.
- Post-decision combat resolution was the largest measured phase in all 24 slowest ticks in each profiled mode. Its median share was **56.5% headless / 57.1% rendered**. Committed strike release took **39.4% / 37.6%** respectively. The separate decision phase also reached a 12.7 ms headless p95 across all sampled ticks. Phase percentiles describe different ticks.
- The rendered capture shows the three active realm panes and the fixture actor clusters. This is a controlled solo authority workload. Full peer load, authored loadouts and the NF-04 equivalence gate remain open.

Reproduce by exporting `res://dev/fixtures/wp18_world_probe.tscn` as the Windows Dev entry from the exact archive. Use the retained `instrumentation.py` only in a disposable copy before building the second executable. Run `bench.py <evidence-directory>` with `native/World.console.exe` and `instrumented/World.console.exe`, each with its PCK and SQLite DLL. The harness uses fixed-60 headless steps and a 960×540 Compatibility window for the rendered phase arm.

Evidence is under `.qa-evidence/WP18/dense-phase-248cdc6/`. The 72-file manifest hashes to `a9a46d23f9d1322f25d0e94b5814f8c526d7c19bc3f7ff27116ee1c92f9ba1de`. The stage summary `summary.json` hashes to `0bf84ed2a3075774aced20c17c2e7196d28199ed8f8d209ce47a856011c6d685`.

## Scheduling experiment writer claim

**EXPERIMENT CLOSED.** Codex measured `work/wp18-root-preview` `4d5efc5..ae237089e5c237de0190f088bb2d9ede0b5fbc8a`. The patch omitted origin copies and sorting when the caller only requested the due instant. Actual resolution retained the canonical wave. The focused checks covered incomplete previews, earlier and tied contacts and an unresolved order. Cold import, **489/489 GUT** and the **281-file** Player audit and isolated boot passed. The candidate repeated the approved dense trace and matched the standard headless, full-view and switched-view traces.

The candidate improved p95 in one of six interleaved base/candidate pairs. The median paired p95 change was **1.171 ms slower** and the same-binary median absolute difference was **0.995 ms**. The scheduler experiment was set aside. The approved implementation remains the runtime baseline.

Repeat via `bench.py <evidence-directory>` under `.qa-evidence/WP18/root-preview-ae23708/`. It uses the uninstrumented `248cdc6` export above and the exact candidate's `dev/RootPreview.console.exe`. The 72-file manifest hashes to `1a1207a115178aa8f48bdac7b66fd9f2ae9bbbbd848f83ccc35f4e279b71fe62`. `summary.json` hashes to `12594b4f84a4e19574167d65b0281f28d5ef232b57959dba0d17c5d9698f8728`.

## Combat stage profile

Codex instrumented a disposable archive of `04e1d2bc6c1674d5e991b6541cf31647c64b3be9` with the same Windows Dev fixture and pin. All ten runs, including two warmups, processed 1,454 damage components over 120 ticks and reproduced `c862244b…`. On the 24 ticks with the highest measured combat cost in each run mode, wave resolution supplied about **78% headless / 76% rendered** of the combat phase. Damage formula evaluation and ledger posting took about **60% of the wave**. Median formula and ledger time was **1.84 and 3.76 ms headless**, and **1.60 and 3.18 ms rendered**, with a median 48 components in those ticks. Median group opening stayed below 0.64 ms. These are attribution measurements with timers inside the hot path.

From the exact archive apply `instrument_world.py` and then `instrument_combat.py` to the disposable source. Export the same scene as above and run `measure.py <evidence-directory>` with `bin/CombatProbe.console.exe`. The data includes the nested formula, ledger, wave and outer timings per tick. The 43-file manifest under `.qa-evidence/WP18/dense-combat-04e1d2b/` hashes to `f42335674195917c136fc135adae63a5151a1c3ce075ad8e11cedb375ab9ddbb`. `summary.json` hashes to `edc4f2daf8d2bb7de4aac13b0695dfdcdc2fbefa7e5561dd46dd41d58f9163c6`.

## Exact damage posting experiment

**Writer verification complete.** Codex releases `work/wp18-exact-posting` `f441a783d56587246533a4fb37af4659a6c36866..fa1513c4512e0723b065f7aea996c70c4839492c` to Antigravity/Gemini. The guarded damage formula cancels the mitigation constant for native whole damage with neutral defense, reduction, penetration and vulnerability. A zero-error native whole pool can compare its exact debit directly, including lethal equality. An exact represented change reuses the immutable compact error state when the existing scalar guards prove a zero discrepancy. The fractional and widened paths retain their existing computations. [WP18](../IMPLEMENTATION_PLAN.md#wp18) · [WP04 adoption](WP04.md#numeric-adoption-disposition-budget-and-risks)

- Cold import on Godot 4.7 stable `5b4e0cb0f` passed **491/491 GUT** with exact discovery across 52 test scripts. The 281-file Windows Player exclusion audit and isolated boot passed. Focused cases cover a neutral formula with maximum native operands, fractional vulnerability, immunity, survival and lethal equality, corrected overkill and retained fractional error.
- The approved numeric drivers matched **101 amount pairs**, **432 ledger vectors**, **100,000 compact postings**, **100,035 mixed-layer postings headless** and **16,200 mixed-layer postings rendered**. The WP09 exported combat fixture kept all 99 postings and the approved causal trace at wave budgets 180, 1 and 11. The WP18 standard headless, full-view and switched-view arms retained the approved trace, and all 34 dense measurements including two warmups matched `c862244b…`.
- Uninstrumented baseline and candidate median run p95 was **19.048 ms → 17.308 ms**. Six of eight alternating pairs improved. Median paired gain was **1.978 ms**, with **1.017 ms** median absolute difference across the eight interleaved same-binary pairs. The candidate exceeded 16.667 ms at p95 in seven of eight runs and its worst step reached **39.749 ms**. This is a measured improvement on the controlled workload. Full-load native qualification, the 60 Hz target and NF-04 remain open.

Reproduce with fresh pinned import, full GUT and isolated profiles with `GODOT_MCP_RUNTIME=off`. Repeat the WP04 `verify_wp04_amounts.py`, `verify_wp04_ledgers.py`, `verify_wp04_workload.py` and `verify_wp04_mixed_layers.py` drivers, with 2,223 headless and 360 rendered histories for mixed layers. Export the disposable Windows Dev world fixture and run `bench.py <evidence-directory>` alongside the saved uninstrumented `248cdc6` export. Repeat the [WP09 group fixture](WP09.md#review-handoff) and challenge a fractional error near lethal equality, a non-neutral coefficient and a widened value on each side of a threshold. Repeat the dense comparison on the resulting integration candidate before applying any performance disposition.

Evidence is under `.qa-evidence/WP18/exact-posting-fa1513c/`. The 121-file `evidence.sha256` hashes to `8427ca5ec5ead560a5ec38f9fcca5e9954b08291a69a37fdbb4f9c46a057294d`.

| File | SHA-256 |
|---|---|
| `summary.json` | `f51bb2aff96be4f1886e2b22cac31edcb26d22932dabc7f7d7c13f6cfafafc1f` |
| `gut.xml` | `4ef34f9305db0af112a17d0f57cd8b638253a67f8e5b25b71b4de0ae64bd6d2f` |
| `gut-inventory.json` | `213628f53d6d7a39c29659fc2689070415fb1580eefc567f96da7bbfdbbe3bf2` |
| `mixed-headless/summary.json` | `a38c3be3c75923e4291ba7b86f8f14eb8d307b75e058dcab779d3b9a106aa593` |
| `mixed-rendered/summary.json` | `8208d57b1145d1ee11994fd9a5dab2f2cb1ce297b763336991e47fbca0e42b83` |

## R15 rune composition

Codex joined the exact Glacial Impact, Cinder Transfer and integral posting candidates in the isolated rehearsal `73f27a6098c266542a2e01855da0fb724ad278a6`. Pinned cold import, **491/491 GUT**, the **281-file Windows Player** audit and isolated boot passed. A headless dense run reproduced `c862244b…`. Five native peer checks matched their source receipts byte for byte. These were the rendered Glacial creature and clear Cinder arms, and the headless Glacial tangent, Glacial Force-only and Cinder Force-only controls. Each original source keeps its independent assignment. [Glacial peers](C07-glacial-peers.md#independent-review-handoff) · [Cinder peers](C07-cinder-peers.md#independent-review-handoff)

Repeat cold import and GUT, export the disposable Windows Dev world and two rune fixture entries, and run the native witness commands in their respective records. The 57-file manifest at `.qa-evidence/R15-rune-posting/rehearsal-73f27a6/` hashes to `6eea141cbe032ff70fdc8b8fc33c0a840422eb741d3dc48381a4feb4f939ffd1`. The JUnit digest is `d2df98fe3cddf3a91aadf67541b75a1be3ed21dab8a2dbb48d328eba6b4cb9ec`.
