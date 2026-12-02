# WP21 Closed input admission frames

## Writer claim

**IN PROGRESS.** Codex owns the closed admission frame in `src/run/run_authority.gd`, its authority tests and the native normal gateway witness from `dev` `2d85037d33add01731843703bcf063ceab75b1c9` on `work/r23-wp21-closed-admission`. Antigravity/Gemini independently reviews. The R22 accepted command decoder and the R23 solo reward receipt retain their own review scopes.

Record each closed input tick's original epoch, accepted commands, conflict and overflow facts, and both seat sequence watermarks before realm or connection retirement can change them. Preserve an explicit idle tick and keep the previous frame visible while a later tick waits. A restored boundary without the original accepted commands supplies no frame. Verify the old epoch's interact on native normal gateway entry. Full durable interval proof, replay, and signed issuance retain their gates. [Recovery image](../TDS.md#tds-host) · [Accepted command](WP21-accepted-command-receipt.md) · [Reward input](WP21-reward-input-receipt.md)
