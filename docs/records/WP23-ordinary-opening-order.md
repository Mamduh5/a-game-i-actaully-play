# WP23 ordinary activity disclosure ordering

## Writer claim

**IN PROGRESS.** Codex owns `src/profile/profile_store.gd` and a focused case in `tests/unit/test_ordinary_currency.gd` for [WP23-O3](R20-independent-review.md#wp23-o3). The isolated baseline is `dev` `6b5f6d065819e18fc4c846dc3c5c65bb90414d5e`. Antigravity/Gemini reviews the persistence correction after writer verification. [Approved disclosure behavior](WP23.md#forced-exit-profile-disclosure-review-handoff)

Choose the activity using the committed generation of its opening receipt, then read that activity's own settlement. The R20 probe showed that a session reserved earlier can open later. The existing disclosure regression covers the reverse problem, where an older activity settles after a later one has opened. Sorting all marker types by generation would clear that later activity's notice. Keep the existing ledger format and the previous-run disclosure boundary.
