# WP23 ordinary activity disclosure ordering

## Writer claim

**RELEASED FOR REVIEW.** Codex owned `src/profile/profile_store.gd` and a focused case in `tests/unit/test_ordinary_currency.gd` for [WP23-O3](R20-independent-review.md#wp23-o3). The isolated baseline is `dev` `6b5f6d065819e18fc4c846dc3c5c65bb90414d5e`. Antigravity/Gemini reviews the persistence correction. [Approved disclosure behavior](WP23.md#forced-exit-profile-disclosure-review-handoff)

Choose the activity using the committed generation of its opening receipt, then read that activity's own settlement. The R20 probe showed that a session reserved earlier can open later. The existing disclosure regression covers the reverse problem, where an older activity settles after a later one has opened. Sorting all marker types by generation would clear that later activity's notice. Keep the existing ledger format and the previous-run disclosure boundary.

## Writer verification

`work/r22-wp23-o3` holds the test-only negative control `7b4807e8b1208bd6c30bcfe686f051ce85ca46b8` and candidate `0c86d117032bd3b99d58245e8d0c555064a7d3a7`. The candidate uses the existing indexed operation lookup for the selected opening and its closing receipt and preserves the profile availability checks. An offline SQLite comparison passed all 24 prefixes of the six lawful opening and closing orders for two activities. Three prefixes distinguish the old operation sort and two distinguish a generation sort of all marker types. `.qa-evidence/R22-integration/wp23-o3-order/sqlite-order.json` hashes to `5fbc5d5af1011d661133e10a805688f376cc720955a82ccd55cb4260e9730d37`.

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `6b5f6d065819e18fc4c846dc3c5c65bb90414d5e..0c86d117032bd3b99d58245e8d0c555064a7d3a7` on `work/r22-wp23-o3`. The negative archive failed the new cold-reopen case in a 579-test inventory. The fixed archive passed 579/579 tests with 28,833 assertions, including the earlier out-of-order settlement and private-profile test. It reported possible exposure at generation four and cleared after that session settled at generation five. Both export logs were clear of script loading diagnostics. The 309-file Player exclusion audit and isolated boot passed.

The Windows Dev forced-exit and orderly native controls matched the previously approved receipt `633dbbd785f9a3916914a3b76a081c312accf05dcb70869859c9889f20cbb4e5`. The rendered reopen showed the unknown-amount disclosure. Run `python -X utf8 -B .qa-evidence/R22-integration/check_profile_order.py` against fresh evidence directories with the pinned engine. The negative and fixed manifests under `wp23-o3-negative/` and `wp23-o3-fixed/` hash to `6ec1ff98b9e2f4ff70956435c692c95249e353696b94499d744a70eaa172f73a` and `6a1deb3408dbead5a8547e0620f8a0634d166b0fb5113c6aa952be5b61bf6331`. Challenge a late settlement from an earlier-opened session, an unrelated commit and prior payloads without ordinary activity markers. Cooperative application entry, grant scheduling and recovery retain their respective gates.

<a id="substitute-codex-disposition"></a>

## Independent disposition (Codex, 2026-12-03)

**APPROVED FOR INTEGRATION.** The owner-authorized substitute Codex reviewer examined `6b5f6d065819e18fc4c846dc3c5c65bb90414d5e..0c86d117032bd3b99d58245e8d0c555064a7d3a7`. The read chooses the highest unique committed opening generation and looks up that exact activity's settlement. Missing or unavailable data retains the established disclosure behavior.

The exact cold archive passed 579/579 tests on Godot 4.7 stable. An independent test reopened the SQLite store after each of 24 steps across the six lawful opening and settlement orders for two activities. The activities were reserved at different generations, with a separate unrelated commit between reservations. It checked the selected operation, generation and notice, plus an empty activity history and a closed connection. It passed in the 580-test candidate archive and was the only failure in the 13-test base control. A fresh Windows Dev export ran the forced- and orderly-exit fixture with separate writer and reader processes. The cold profile showed possible exposure at balances 7 and 18, and a clear notice at balance 18 after orderly settlement. The receipt matched the prior accepted fixture byte for byte. The archived Windows Player exclusion audit was reproduced.

Integrate before relying on this disclosure for multiple activities or WP24. The integrated tree still owes the composed opening and retry regression. WP23-O3's code correction is accepted at this exact head.

| Reviewer evidence under `.qa-evidence/substitute-codex-2026-12-03/` | SHA-256 |
|---|---|
| `wp23-order-review.gdpart` | `7cfe72ee3e545f8f4a3a764c24f988f1c81d044eefe1072f4cf2f427ab68639f` |
| `wp23-order-controls/gut.xml` | `fd83ee6713e9bad397130bf2a406a3ac58de04d63c1f0c9f99da2d0d817947ed` |
| `wp23-order-base-controls/gut.xml` | `34e47e115c984be1ad61b621c45011637b86d816ccfdb5250248aa2dd857608e` |
| `wp23-order-native/reopen/receipt.json` | `633dbbd785f9a3916914a3b76a081c312accf05dcb70869859c9889f20cbb4e5` |

The first candidate control's focused invocation also discovered the rest of the unit suite. The independent inventory comparison verified every exact test and the added control. All 580 passed. The Git archive and generated import and profile state can be regenerated. The report and control are retained above.

```text
Storage job closed a3bf1debc64f4bbe8bbd591163083c9f complete
```
