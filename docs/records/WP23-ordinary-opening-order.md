# WP23 ordinary activity disclosure ordering

## Writer claim

**IN PROGRESS.** Codex owns `src/profile/profile_store.gd` and a focused case in `tests/unit/test_ordinary_currency.gd` for [WP23-O3](R20-independent-review.md#wp23-o3). The isolated baseline is `dev` `6b5f6d065819e18fc4c846dc3c5c65bb90414d5e`. Antigravity/Gemini reviews the persistence correction after writer verification. [Approved disclosure behavior](WP23.md#forced-exit-profile-disclosure-review-handoff)

Choose the activity using the committed generation of its opening receipt, then read that activity's own settlement. The R20 probe showed that a session reserved earlier can open later. The existing disclosure regression covers the reverse problem, where an older activity settles after a later one has opened. Sorting all marker types by generation would clear that later activity's notice. Keep the existing ledger format and the previous-run disclosure boundary.

## Writer verification

**IMPLEMENTED — VERIFICATION PENDING.** `work/r22-wp23-o3` holds the test-only negative control `7b4807e8b1208bd6c30bcfe686f051ce85ca46b8` and candidate `0c86d117032bd3b99d58245e8d0c555064a7d3a7`. The candidate uses the existing indexed operation lookup for the selected opening and its closing receipt and preserves the profile availability checks. An offline SQLite comparison passed all 24 prefixes of the six lawful opening and closing orders for two activities. Three prefixes distinguish the old operation sort and two distinguish a generation sort of all marker types. `.qa-evidence/R22-integration/wp23-o3-order/sqlite-order.json` hashes to `5fbc5d5af1011d661133e10a805688f376cc720955a82ccd55cb4260e9730d37`.

Run the new cold-reopen test on the negative archive and expect it to show the older reservation's committed opening hidden by the already settled session. The fixed case must disclose possible exposure at generation four and clear after confirming that activity's settlement at generation five. Repeat the full GUT inventory, Player audit and boot, the existing private-profile disclosure test, and the native forced-exit and orderly controls. WP23-O3 remains open pending writer evidence and independent disposition.
