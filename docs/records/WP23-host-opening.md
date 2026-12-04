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

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition (WP23 durable cooperative host opening)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `b603000c472036afdeca1f2ca72f95f96b3f9fa5..3bbfaafac72419374b5ed281f2e7be6b42f107ca` (tree `5ca4e4414a22a5806396cb8f1d8ec3cf961bac21`, branch `work/r61-wp23-host-opening`). Reviewed independently by Antigravity/Gemini on 2026-12-04. Package `WP23` remains **IN PROGRESS** while normal gameplay assembly, important/terminal grants and M4 recovery gates remain open.

- **Scope & writer evidence audit:** Audited all 7 changed files (`run_authority.gd`, `starter_encounter.gd`, `ordinary_currency.gd`, `wp23_earned_exchange_probe.gd`, `test_wp23_host_opening.gd/.uid`, `verify_wp23_exchange.py`) and verified all 6/6 writer SHA-256 hashes under `.qa-evidence/R61/verified/` verbatim on disk.
- **Independent clean-archive verification (`3bbfaafa`, pinned Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`, auto-deleted storage job `0e32d100726e429cbc0ae897a0bc6e28`):**
  - Cold import, **686/686 GUT (`0` failures)**, **341-file Windows Player** exclusion audit (`PACK PASS`) and isolated boot passed cleanly.
  - **Independent adversarial probe (`probe_r61_host_opening.gd`, `65/65` checks, `0` failures):** Verified `SOLO` rejection, missing host self-binding rejection, empty/oversized/wrapped-oversized recipe rejection, pre-pending input rejection, double-seal rejection, complete post-seal setup mutation lockout (`place_object`, `place_enemy`, `place_buried_reliquary`, `configure_normal_gateway`, `attach_ordinary_currency`), complete pre-open publication/input fencing (`submit` `INACTIVE`, `close_tick` false, `view_for`/`movement_state` null, `party_statuses` empty), crossed `ProfileStore` and caller-forged frontier rejection, held write refusal, ambiguous open-receipt recovery on the original encounter while fencing both a competing different-recipe host and a pre-staged legacy encounter, deterministic verified frontier tuple (`tick=0, epoch=1`, exact recipe, `PartyProgression.reopen` validity, ordered recipient binding digests), normal post-open tick execution and orderly quit, and cold-reopen durability and duplicate-host fencing.
  - **Independent two-process native Windows Dev exchange (`verify_wp23_exchange.py`):** Independently exported the Windows Dev dispatcher over the clean archive and ran both `--host-opening` (`sealed/receipt.json` `4721eb42...`, byte-for-byte identical to writer, `generation` 8/10, balance 40 each across cold role reversal) and legacy-baseline (`legacy-baseline/receipt.json` `be550609...`, byte-for-byte identical to writer, `generation` 7/9).
- **Non-blocking limitations retained:** Controlled authenticated native exchange fixture; normal private-room binding integration (`R64`), live cooperative encounter assembly, important/terminal grant flows, `WP24` original-host resumption and `WP33` M4 exit retain their downstream gates.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/r61-host-opening/` | SHA-256 |
|---|---|
| `probe_r61_host_opening.gd` | `5720ecccfd43b6b1acea231adc11cfa8b0cf2c6448fe883d932862b84d70e47a` |
| `adversarial.log` | `d2cb539b11cd5717ca1a083c69c9aba03fd3e6b8a033ad0d60d8573d46c1fe45` |
| `gut.xml` | `78557d3fbc42145d55e50eb6e508812c1e14378b290a0ca43e40a9ee937d2123` |
| `player-manifest.txt` | `ed5b90e4fe2dc54e4184718d906f5a6a5322d70c3a8e0471d5966b018bb3d39a` |
| `player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `sealed/receipt.json` | `4721eb42a2a87fba87e33d3947b0889060dd231aaa8d5fe825792ebe4c9e974d` |
| `legacy-baseline/receipt.json` | `be55060919d04cad950fb241cb5bd9adb431dd6f5d1f73a30e59dc23861afecf` |

Three superseded reviewer probe/env runs (`4f20b934...`, `b9b78e5d...`, `f0987706...`) stopped cleanly before the auto-deleted passing run `0e32d100726e429cbc0ae897a0bc6e28`.

Storage job closed 4f20b9349ac547bfba4e356c825afe85 complete

Storage job closed b9b78e5d6a3b46d6a8e15857226bc6c9 complete

Storage job closed f098770611854115a669e4084ec5ed6f complete

The approved opening landed at `da4d155`. The branch still identifies the exact reviewed tip and its evidence is retained outside the clean linked checkout. Inspection found only regenerable caches and no open jobs at that path. [R66 integration](DEV-INTEGRATION-R66.md)

Storage worktree closed 3bbfaafac72419374b5ed281f2e7be6b42f107ca D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R61\host-opening-worktree
