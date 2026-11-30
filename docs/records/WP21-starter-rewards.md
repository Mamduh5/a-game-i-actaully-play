# WP21 Native starter encounter rewards

## Independent disposition (2026-11-30)

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `fb8d4842c489066b2ca176ed0fdebd5221216b33`, tested head `37a92a6ee6acf07cdc6c0911254eb48b3d2e4bc6`.

QA01–QA04 and [GDS progression](../GDS.md#gds-xp) require a closed earning occurrence and one frozen personal choice. The source awards the shared experience from the original enemy placement at the closed frontier, draws into each initialized seat's existing queue, and feeds that same queue to combat. The exact archive cold-imported, passed 490/490 declared GUT cases and passed Windows Player exclusions and boot.

Seven fresh solo shell runs included headless, fixed-rate rendering and an additional real-time render at a 60 FPS cap. The initial unseeded offer froze at tick 1. Normal viewport input moved with the panel open, dismissed and reopened the same offer and selected at the next tick. The native evidence includes a delivered Sketch Familiar and Spectral Lance from actual offers. All seven cold processes read six common currency and a clear activity marker. The original WP23 solo control still entered a second run and reopened correctly. The rendered reward panel showed the frozen choices over the running encounter.

The independent compensation request while a legal option remained resolved to `STALE_OPTION`. Both frozen offers survived, no shard was granted, and a subsequent legitimate selection spent only offer two. See `wp21-rewards/native-summary.json`, `wp21-rewards/real-time-rendered/receipt.json` and `wp21-rewards/adversarial.log`. Run `progression_review.py starter` followed by the real-time reward arm in `progression_followup_review.py`.

The scope is XP earning, freeze and the solo choice adapter. Several starter-catalog powers still await their delivery checkpoints. Full eligible power delivery, cooperative selection, recovery of a running offer queue and ordinary career balance remain open.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#wp21-native-starter-rewards)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the solo starter XP source, its use of the approved WP19 personal reward queue and the native reward panel on `work/wp21-starter-rewards`. Scope covers `StarterEncounter`, the solo composition, the existing progression/offer interfaces and focused tests and native evidence.

Exercise an ordinary starter defeat awarding shared run XP and one frozen personal offer. Dismiss and reopen the same offer while play continues, select it through the native panel and verify the learned power becomes usable in the existing encounter. Check partial XP, duplicate and invalid selection, and the currency and terminal regressions. Exact starter XP yields are delegated tuning under OWNER-T04, D1 and GDS §21.2. [WP21](../IMPLEMENTATION_PLAN.md#wp21) · [WP19](WP19.md) · [Progression](../GDS.md#gds-xp)

## Independent review handoff

**Writer verification complete.** The original review handoff to Antigravity/Gemini covered `fb8d4842c489066b2ca176ed0fdebd5221216b33..37a92a6ee6acf07cdc6c0911254eb48b3d2e4bc6`. Defeats of authored XP placements are adjudicated at the closed encounter tick. A party-attributed defeat advances the shared XP curve once for that placement and freezes a personal offer in every initialized seat's queue. The solo UI stages one selection for the next tick using the same queue that feeds combat. It allows dismissal, selection of another pending offer and movement outside the panel. The local encounter's clear state keeps outstanding choices accessible.

Pinned Godot 4.7 stable `5b4e0cb0f` passed cold import, **490/490 GUT** and the **281-file Windows Player** exclusion audit and isolated boot. The Git inventory and JUnit names agreed for all 52 test scripts and 490 cases. The expanded starter regressions covered a faction-only defeat, a repeat defeat of the same resurrected placement, a remote seat that shared XP without a local currency payment, an out-of-order selection and an XP boundary held by an earlier ordinary write. Challenge a later selection while an earlier offer is pending, invalid cards and clicks on the reward panel.

Four headless and three rendered Windows Dev runs through the actual solo shell passed. All started without ranks, first earned three unseeded options at tick 1 and preserved them when the player moved, dismissed the panel and reopened it. The headless and rendered Lance cases selected P04 legitimately from different ordinary offers and hit the surviving enemy. A separate headless case verified a Sketch Familiar hit. The inspected 960×540 capture shows the pending cards and the still-visible enemy. All seven cold processes reopened with a clear activity marker and six common currency. The existing WP23 solo shell control also retained generation 5 and six common currency after a second run and cold reopen.

Repeat on a clean exact archive with the pinned import and GUT scripts, isolated profile directories and `GODOT_MCP_RUNTIME=off`. Export `res://dev/fixtures/wp21_starter_rewards_probe.tscn` as a disposable Windows Dev entry. Launch with `--headless --fixed-fps 60 -- --profile-root=<fresh-dir> --capture=<capture-dir>`, and repeat rendered at `--resolution 960x540 --max-fps 60` with a separate root. The fixture selects an offered P04 or P02 when present. The regular application's other unseeded offers remain valid. Repeat with `--headless -- read-solo --profile-root=<same-dir>` to check saved currency. Reproduce the unchanged `wp23_solo_entry_probe.tscn` in its own export and profile.

WP21 stays in progress. The short encounter has one enemy left after the first reward. An earned Piercing Mastery profile receipt, a legal multi-target career route, cooperative reward selection and the full authored XP economy remain open. The candidate uses the existing starter catalog. Some offered powers still have delivery work in C08–C10. The native behavior witnesses cover P02 and P04. Provisional starter XP tuning awaits owner playtesting.

Evidence is under `.qa-evidence/WP21/starter-rewards-37a92a6/`. The 45-file `evidence.sha256` manifest hashes to `7c447bbd7d68e710c48962dfac2161da5dc5dad736d46c2024c90e18364214d5`.

| File | SHA-256 |
|---|---|
| `gut.xml` | `3bca5787dca805d8c19437aec7b3ccf0d9e3bfe71ef91640fa5bc22fe92135a9` |
| `gut-inventory.json` | `c8178bdd4c6227c6c21e679048b5c44c74c5cdcffe2bd78eb0e439ecde720bbe` |
| `player-manifest.txt` | `96ec6a5d150cea8f07bb618ef06622079d31732516bc2d77218167356885fba6` |
| `headless-04/receipt.json` | `97557a36defea64dcceb03dd057d2072a59fd02ad8e4d8e90a900290cadda0ab` |
| `rendered-03/receipt.json` | `86643b5113cf760f4f16884895e46ebbf3ea73c5a834982ecae7ba9eb4568d5c` |
| `rendered-03/reward.png` | `357b79c3917fdacef39974375b218e36eccb753cdb5b0345b1ebdd4378dc39c9` |
| All seven `cold.json` receipts | `63733e0994c425563a321cb781053e398d9baf2da9fd0396eb5a710fc4006628` |
