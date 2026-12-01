# WP21 Accepted command receipts

## Writer claim

**IN PROGRESS.** Codex owns `src/run/run_intent.gd`, `tests/unit/test_run_authority.gd` and the optional witness in `dev/fixtures/wp21_solo_opening_probe.gd` from `dev` `152b577c1c8ee5e9a1eaf32218d00d10ee9f283f` on `work/r22-wp21-accepted-command`. Antigravity/Gemini independently reviews the scoped replay interface.

Reconstruct a semantic command from the authority's existing closed receipt and the original run, epoch and tick. Preserve the exact integer sequence, represented coordinates, reliable stream and stable IDs. Reject a malformed shape and pass reconstructed commands through ordinary admission on a detached authority. Use the native Start Solo path and an ordinary movement input for the production witness. Reward choices and admission-side conflicts, durable suffix coverage and replay, original signer custody, signed live issuance and WP24 recovery remain open. [Integrated solo opening](WP21-solo-opening-frontier.md#r20-integration-on-dev) · [Recovery and progression requirements](../TDS.md#tds-save)
