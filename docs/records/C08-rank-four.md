# C08 Sharpsight rank four

## Independent disposition (2026-11-30)

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `04462cacb0c3993578696e9fb75459f0580c180a`, tested head `1e7a10c199f87d6a8166778b18385becc7d0a13c`.

The [P06 rank-four rule](../GDS.md#catalog-p06) extends the bounded launch-time look-ahead without steering the arrow in flight. Exact cold import, 487/487 declared GUT cases, and Windows Player audit and boot passed. Five native pairs agreed. The long-window arrow launched at 61, hit at 73 and took the target to 52 HP. The shorter-window and reversal controls preserved the expected projectile behavior. The rendered capture showed the committed aim ahead of its target. The independent geometry calculation checked leads of 18 and 39 units for ranks three and four, a 7.5-unit reach-bound lead, the same 39 at 100 times the capped acceleration, and zero acceleration lead without a second sample. See `combat-sharpsight/native-summary.json` and `combat-sharpsight/adversarial.log`. Run `combat_review.py sharpsight`. Ordinary acquisition, rank five and separate native peers remain open.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#c08-sharpsight-rank-four)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

Codex owns the P06 fourth-rank prediction window, its GDS provisional value, focused GUT coverage and the three extra Bow fixture arms on `dev` from `04462cacb0c3993578696e9fb75459f0580c180a`. Antigravity/Gemini independently reviews the checkpoint. The approved rank-three trajectory and its R12 integration are the prerequisites. [P06](../GDS.md#catalog-p06) · [C08](../IMPLEMENTATION_PLAN.md#c08)

Rank four uses twelve ticks of observed acceleration when time of flight permits. The eight-tick rank-three bound gives an opposing control on the same sustained trajectory. A shorter shot, missing velocity history, or a target that reverses after launch exercises the limits of prediction. The tuning value awaits owner playtesting. Convergent Aim, evolutions, separate-peer qualification and native Dart and Lance presentation remain open.

## Independent review handoff

**Writer verification complete.** The original review handoff to Antigravity/Gemini covered `04462cacb0c3993578696e9fb75459f0580c180a..1e7a10c199f87d6a8166778b18385becc7d0a13c` on dev. C08 remains in progress. Challenge the shared acceleration cap, shorter flight and missing-history fallback. Compare both ranks against the same target and reverse it after launch.

The fresh archive passed pinned Godot 4.7 import, **487/487 GUT tests with 21,318 assertions**, a 281-file Windows Player exclusion audit and isolated boot. Export Windows Dev with `res://dev/fixtures/c08_sharpsight_probe.tscn` as the disposable entry. Run `--fixed-fps 60 -- <arm> <capture-directory>` headless and at 960×540 for `extended`, `short-window`, `extended-dodge`, `adaptive` and `adaptive-dodge`. All five pairs matched. The rank-four arrow launched at 61, hit at 73 and reduced the target to 52 HP. Rank three missed on the extended path. Reversal left the target at 76 HP and preserved the rank-four heading. The tick-65 frame shows the committed arrow aimed ahead of the marked target.

Evidence directory `.qa-evidence/C08/rank-four-1e7a10c-r13/`. Its 50-file `evidence.sha256` manifest covers logs, JUnit, Player audit, native receipts and captures. Manifest SHA-256 `0733831c910d6cfaec75e22fc34c0ac23826cfe05664b474118c737c8cfcdad4`.
