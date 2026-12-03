# WP23 durable cooperative opening

**REVIEW REQUIRED.** Codex releases `b603000c472036afdeca1f2ca72f95f96b3f9fa5..3bbfaafac72419374b5ed281f2e7be6b42f107ca` on `work/r61-wp23-host-opening`, tree `5ca4e4414a22a5806396cb8f1d8ec3cf961bac21`. Antigravity/Gemini independently reviews the host's tick-zero opening fence. Scope covers `RunAuthority`, the starter encounter's closed opening inputs and focused profile-backed tests. [Room integration](WP23-private-room.md#r60-private-room-landed) · [Original binding integration](WP23-private-run-binding.md#r62-run-binding-landed)

Before the live host can publish or earn, retain the deterministic two-seat opening and each original recipient binding against the existing one-activity opening claim. A refused write holds the opening. Retry the identical staged attempt and fence any competing or cold attempt. Pass the immutable inputs through the existing profile transaction and reuse the approved solo opening safeguards. WP24 owns original-host resumption after that claim exists. [Durable authority](../TDS.md#tds-host) · [M4](../IMPLEMENTATION_PLAN.md#m4)

The starter authority records the caller's deterministic recipe, the actual frozen progression image and one retained binding digest per initialized seat. Once sealed it withholds inputs, scoped views and economic activity until the host opens the exclusive durable activity. The test refuses a missing self-binding and a changed recipe or account, holds a failed write and an ambiguous receipt, admits only the original confirmed attempt, and fences both a competing host and a pre-staged legacy retry. Lookup after cold reopen returns the original image.

The exact candidate passed 686/686 GUT across 77 scripts with 34,166 assertions, the 341-file Windows Player audit and isolated boot. The two-process earned exchange committed the two-recipient tick-zero opening, then earned 17 and 23 units in ordinary combat. After a cold role switch, both profiles reached 40 exactly once. The existing earned path with the new opening mode disabled retained its earlier balances and ledger generations. These are controlled authenticated fixtures. The normal room, encounter assembly and original-host recovery retain their respective scopes.

Reproduce from the exact imported source using the pinned Windows Dev dispatcher with `AGIP_INTEGRATION_FIXTURE=wp23_earned_exchange_probe`. Run `tools/qualification/verify_wp23_exchange.py <exe> <fresh-evidence-dir> --earned --profile-pins --dispatch --host-opening` in a managed native job, then repeat without `--host-opening`. Challenge an ambiguous write and a previously staged competing or legacy opening with the same run in `test_wp23_host_opening.gd`.

| Evidence under `.qa-evidence/R61/verified/` | SHA-256 |
|---|---|
| `gut.xml` | `c3f7e70d020b090049bcd750bae38e8b485e522c52b37c15f17264e02a806caf` |
| `player-manifest.txt` | `d465f050264a4c698f1810f86254ac4cc5d402d25dcf79321871c8807ca44156` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `dispatch-source.json` | `adab883f2869bd1d75dbd8d4fcfd0c7f321aab62643a1bd21093ccd313c33a07` |
| `sealed/receipt.json` | `4721eb42a2a87fba87e33d3947b0889060dd231aaa8d5fe825792ebe4c9e974d` |
| `legacy-baseline/receipt.json` | `be55060919d04cad950fb241cb5bd9adb431dd6f5d1f73a30e59dc23861afecf` |

The sealed verification finished successfully while the storage registry was occupied by a separate cleanup. Its receipt is retained above and the temporary directory is empty. A subsequent baseline invocation was superseded by the separately managed passing run at `legacy-baseline/receipt.json`. Both held directories were empty and their processes had exited.

Storage job closed bdf8e9d45b6a4628b325a9841925356e complete

Storage job closed d03f35cf667f46ce87f67e9614db0c02 complete
