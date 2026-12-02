# WP21 Accepted solo reward requests

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the solo reward request and its closed receipt in `src/run/starter_encounter.gd`, `tests/unit/test_starter_encounter.gd` and the ordinary `dev/fixtures/wp21_starter_rewards_probe.gd` from `dev` `7c2ebfefaf23dc6e6aef0579397a1dd0b865648c` on `work/r23-wp21-reward-input`. Antigravity/Gemini independently reviews. The R22 command receipt candidate retains its own scope and review.

Capture the original run, epoch, tick, seat, offer ordinal and selected option at ordinary acceptance. Retain it across a held tick and publish it at the closed boundary. Reproduce a rejected choice and a valid choice through ordinary admission on the detached run. Verify that a held gateway retains the input epoch. Exercise an ordinary earned offer and card selection in both native display modes. Full suffix persistence, replay coverage, signer custody and live signed issuance retain their gates. [Accepted command checkpoint](WP21-accepted-command-receipt.md) · [Persistence requirements](../TDS.md#tds-save)

## Independent review handoff

**REVIEW REQUIRED.** Review `7c2ebfefaf23dc6e6aef0579397a1dd0b865648c..24c150d9ad0d0cbae4c730b7247434ec94dbdd76`. The authority retains the original request separately from the card's selection result. The receipt remains private during a held simulation tick, and the replay path validates its six typed fields, original boundary and bound seat before using ordinary local admission. A request accepted during the departure tick keeps epoch one after the gateway settles to epoch two. Existing invalid-choice feedback and empty compensation requests retain their behavior.

Pinned cold import and **610/610 GUT with 31,640 assertions** passed. The detached tests repeated an invalid choice, a refused compensation request and one valid rank acquisition. They matched the original closed outcomes and reward queue, and rejected changed scope, shape and duplicate input. Two forced storage holds, one before player decisions and one after them, preserved the previous public result and the exact closed result on retry. A temporary control that cleared the pending request on an unsuccessful close failed the two expected assertions. Restoring the exact head passed the focused retry.

The 319-resource Windows Player audit and isolated boot passed. The Windows Dev `wp21_starter_rewards_probe` used fresh native profiles and ordinary viewport input. Both runs earned offer one at tick one, published the accepted choice at its closed boundary and then earned the existing six common and 110 carried XP. Headless chose P04 at tick 8 and saw a Lance hit. Rendered chose P07 at tick 10. The inspected 960×540 capture shows the frozen cards over live combat. Movement while the panel was open and both cold profile readbacks passed. Each native run used its generated seed.

Reproduce with the pinned import/GUT runners and `test_closed_reward_request_replays_the_original_choice_and_scope`, `test_active_currency_deadline_holds_input_and_resumes_world_at_the_same_tick` and `test_playable_gateway_waits_for_storage_and_continues_the_closed_arena_clock`. Export the Windows Dev fixture above. Run `--headless --fixed-fps 60 -- --capture=<fresh-directory>` and rendered at `960x540` with `--max-fps 60`. Cold read the same profile in a separate `--headless -- read-solo` process. Use `WP21_REWARD_INPUT` and `WP21_STARTER_READ` to verify the input and wallet boundaries. Challenge a gateway entered while the offer remains frozen and a held tick after selection but before publication. No durable input suffix or signed progression claim is included.

| Evidence under `.qa-evidence/R23/` | SHA-256 |
|---|---|
| `reward/writer-evidence.sha256` (22 files) | `47e8f923c15a47f49d6d8023e8bdb6f5551dc7c5145c00619ba55d1029b5e948` |
| `reward/gut.xml` | `bba6bf28f90ca9af5e5d34866c721d366318e50ea585e35c1c0591719c57d1bc` |
| `reward/native-summary.json` | `e4df66e547df13b5b2ee6249a72c777400b156831a5fe23650fd70c3df60fd2d` |
| `reward/rendered/reward.png` | `3a7bc957a9e195f7978f72530390cbd476dcf201bb456d3784b66dc230f97dbb` |
| `reward-hold-control/writer-evidence.sha256` (5 files) | `df8b195a37d2a91cf4da55d81d49f7125f9c750575234cc5c81fe2130b101488` |

<a id="substitute-codex-disposition"></a>

## Independent disposition (Codex, 2026-12-03)

**APPROVED FOR INTEGRATION.** The owner-authorized substitute Codex reviewer examined `7c2ebfefaf23dc6e6aef0579397a1dd0b865648c..24c150d9ad0d0cbae4c730b7247434ec94dbdd76`. The retained request names the original selection boundary and remains available through a refused tick close. The outcome reports which selection or compensation the authority actually accepted.

The cold archive discovered and passed all 23 focused encounter tests. They include a malformed or wrong-seat replay, a refused compensation request, one rank acquisition, a hold on either side of player decisions, and an old-epoch choice on gateway entry. Two fresh native profiles on the hash-verified Windows Dev build earned offer one and clicked a displayed card. Headless selected P07 at tick eight and rendered selected P02 at tick ten. The recorded option matched the earned card, movement remained available with the panel open, and the rendered arm produced a P02 hit. Cold readback confirmed six common with a clear activity marker in each profile. Both live runs carried 110 XP. The rendered frame showed the frozen cards during combat. The archived Player exclusion audit was reproduced.

Verify the combined closed receipt behavior after integration. Complete durable suffix capture and replay, signer custody and signed issuance under the package acceptance criteria.

Reviewer evidence is under `.qa-evidence/substitute-codex-2026-12-03/`. `wp21-reward-native/summary.json` hashes to `d10bbade1911fa848ae9f5c3b6f884dcf466b3f3f9a8442b7088846b77dec744`. The original and cold logs, binary identity and inspected reward capture are in `wp21-reward-native/`.
