# WP23 Host admission clock after link polling

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the host adapter clock correction. [Native transport](../TDS.md#tds-security) · [Guest clock disposition](WP23-guest-socket.md#temporary-codex-r17-disposition)

<a id="host-admission-clock-review-handoff"></a>

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini or the assigned non-writing reviewer reviews `f4f3feb9b446fb26ff1019ee4be562f0f0990f8d..aa6e909ce62a58536f2e3fa77e3d0559d09cfe0e` on `work/r20-wp23-host-admission-clock`. Poll the protected link, expire waiting admissions against the current monotonic clock and sample it when processing each new connection or frame. The focused test uses a clock and an idle link to verify that expiry is counted once at the deadline, with no admissions, application commands or seat losses in that batch.

Pinned Godot 4.7 cold import, **579/579 GUT** with 28,822 assertions, the 309-resource Windows Player audit and isolated boot passed. The scheduled and earned-owned authenticated exchanges reproduced their prior full receipts. They include role reversal, retained unacknowledged grants and application after cold reopen. The earlier authenticated guest Collision Burst opposing control also reproduced its native receipt and scoped observations.

Use `test_host_expires_idle_admission_at_the_clock_after_polling` in `test_native_peer_admission.gd`. Export Windows Dev with the approved `wp23_exchange_probe` and `wp23_earned_exchange_probe` entries and repeat the respective `--profile-pins --host-bound --guest-owned --dispatch` and `--profile-pins --earned --guest-owned --dispatch` runs. Check exact deadline handling for the idle state and orderly departure for a timely admitted seat. [Existing native exchange reproduction](DEV-INTEGRATION-R17-R18.md#approved-branch-integration)

The 63-file manifest under `.qa-evidence/R20/wp23-host-admission-clock/evidence.sha256` hashes to `517800074734e79825902690f9fbd053533d4c71249b37fc0285966c9e7c5052`. `scheduled/receipt.json` hashes to `2281222cbf67532cf834260d9274b20257705f677ac595cbd14d484e7e358cf4` and `earned-owned/receipt.json` to `be55060919d04cad950fb241cb5bd9adb431dd6f5d1f73a30e59dc23861afecf`. The native evidence is private loopback. Player-facing cooperative assembly, original-host recovery and WP23 completion retain their gates.

<a id="independent-r20-antigravity-disposition"></a>

## Independent R20 disposition (Antigravity/Gemini, 2026-12-01)

**APPROVED WITH NON-BLOCKING LIMITATIONS**. Tested `f4f3feb9b446fb26ff1019ee4be562f0f0990f8d` → `aa6e909ce62a58536f2e3fa77e3d0559d09cfe0e` (cold import, 579/579 GUT / 28,817 assertions, 309-file Player audit/boot). Negative base counterexample on `f4f3feb` failed as expected (`rc=1`); independent `wp23_host_clock_adv` probe (27 asserts) verified post-poll `CONNECT` sampling, rejection of same-poll `PROOF` crossing the deadline, and post-`ACK` survival across clock advance. Both authenticated native exchange matrices reproduced byte-identical receipts (`scheduled` `2281222c...`, `earned-owned` `be550609...`). Private loopback scope; application-owned cooperative entry, WP24 recovery, non-blocking observation [`WP23-O3`](R20-independent-review.md#wp23-o3), and WP23 completion remain open. [R20 review record](R20-independent-review.md#wp23-host-clock)

## R20 integration on dev

**INTEGRATED.** The approved host admission clock entered `dev` at `888810c6c0ea3d28b5c06a914d4fbb97589d948f` with the [recorded writer regressions](DEV-INTEGRATION-R20.md#writer-regression-evidence). The [integration map](DEV-INTEGRATION-R20.md#integration-on-dev) links the verified composition to the exact independent source disposition. The package retains its remaining acceptance conditions.
