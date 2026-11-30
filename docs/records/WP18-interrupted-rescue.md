# WP18 interrupted native rescue

## Independent disposition (2026-11-30)

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`, tested head `d6793725d1837c7c7c02c1b779127d0ad47fc0c5`.

The fixture extends the approved ordinary guest-rescues-host path. [GDS §5.4](../GDS.md#gds-coop) and QA43 require a nearby living helper, retained channel progress after moving away and revival at the original body. The exact archive cold-imported, ran 460/460 declared GUT cases, and passed the Windows Player pack audit and normal entry boot. New headless and rendered Windows Dev runs used two authenticated local processes and separate profiles. The ordinary receipts matched each other at `6f154f0e80ffa1c4677efe904acabcebbdaee4ac009ba92ca4b71081dbe74da8`. The interrupted receipts matched each other at `144f46f879535137196564444f828e264ececdb6e250b3190bfcbc267fc51a20`. Both rendered guest captures were inspected at 960 × 540.

The authority started at tick 422, spent twelve paused steps with 120 units retained after the movement at tick 452, resumed at 464 and revived at 553. The ordinary control revived at 541. Body pose (197, 384), life two, six HP and host drain diagnostics matched the scoped expectations. Replaying copied native logs through the exact verifier rejected four independent controls covering lost pause progress, late resumption, disagreeing peers and premature revival. Run `native_review.py interrupt` and `rescue_review.py interrupt` from a fresh reviewer evidence directory for a new run.

The guest records the two transition ticks as the next tick after its decoded command-driving views. The authority records the actual interruption and resumed progress. The guest independently observes the 24-unit position after the pause and the final revival. This approves that evidence scope. Integrated verifier reconciliation, authored-world replay, additional rescuers and NF-04 remain open.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#wp18-interrupted-native-rescue)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

Codex claims the optional interrupted arm of the approved two-process Silent Garden rescue witness and its driver on `work/wp18-interrupted-rescue` from `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`. Keep the original arm available. Exercise a normal guest movement away from the body, retained shared channel progress through a pause, an authenticated new interact and revival at the original body. The original handoff assigned review to Antigravity/Gemini. [Survival](../GDS.md#gds-survival) and [QA43](../QAS.md#qas-scenarios).

## Independent review handoff

**Writer verification complete.** Codex completed writer verification. The original review handoff to Antigravity/Gemini covered `1d7476fddd4d6352c07f0766d80f39e6584b8b8b..d6793725d1837c7c7c02c1b779127d0ad47fc0c5` on the branch named above. The package remains in progress.

A fresh archive of the exact candidate passed pinned Godot 4.7 import and 460/460 GUT tests. The 277-file Windows Player pack passed the exclusion audit and booted the normal entry. The Windows Dev fixture passed the headless and rendered controls described below with matching paired receipts.

Original and interrupted guest-rescues-host runs passed in both modes. The new arm retains 120 progress over 12 paused steps, resumes across a 24-unit gap and revives the host after 90 more steps at its original body with six HP.

Both peers observed channel start at tick 422. The original control revived at 541. In the interrupted arm both observed movement away at 452, resumption at 464 and revival at 553 at (197, 384). The rendered guest frames show the downed teammate across the room and the revived teammate beside the helper. The native driver accepted the previously recorded host-drain diagnostic.

Repeat the candidate-specific commands below using new profiles and capture directories. Challenge lost progress, incorrect resume time and disagreeing peer receipts. Role reversal, multiple rescuers, authored-world replay and NF-04 qualification remain open.

Evidence directory `.qa-evidence/WP18/interrupted-d679372-r13/`. The 53-file `evidence.sha256` manifest includes the import and test logs, JUnit, Player audit, native logs, receipts and captures. Manifest SHA-256 `8a107a4310298b3ed97465f29b04522da9d358236d4bc54098c403124aef844f`.

## Historical writer verification queue

**Before the writer retest.** Codex retains the exact source `1d7476fddd4d6352c07f0766d80f39e6584b8b8b..d6793725d1837c7c7c02c1b779127d0ad47fc0c5`. The guest issues a movement command after earning 30 channel steps. The host checks the real MOVED_AWAY interruption and the 120 retained progress units on every one of 12 paused steps. At a 24-unit gap the guest interacts again; exactly 90 additional steps should revive the host at its original body with six HP. Both roles witness interruption, resumption and the completion tick. This arm runs in the generated Silent Garden using the established guest-rescues-host fixture.

The Python driver loaded successfully. Its post-run predicates accepted the two original archived receipts and the two explicitly synthetic interrupted timelines. Ten synthetic negatives across the two modes rejected lost progress, a wrong gap, an early resume, a late revival and peer disagreement. Offline result `.qa-evidence/WP18/interrupted-d679372-offline/receipt-controls.json`, SHA-256 `bd2d5e3a44fa1c41d6e594fb498ad28c0f21583685447fae2a2990bd09e4ccc0`. Actual admission, movement, interruption, rendering and revival on this source await writer execution.

Run the pinned fresh archive import, GUT and Player exclusion audit/boot. Export Windows Dev on `res://dev/fixtures/wp18_native_rescue_probe.tscn`. Invoke `python tools/qualification/verify_wp25_native_passage.py <dev-exe> <new-directory> --rescue --interrupt-rescue` once headless and once with `--rendered`. Repeat the original `--rescue` control without the interrupt flag, compare both roles' clocks and inspect downed/revived frames. Retain logs, receipts, hashes and limitations before independent assignment. When combining with the walk-return checker at `84f681a`, keep both argument modes in the shared driver and rerun both sets of checks. Reversed roles, extra rescuers and dense qualification remain open.
