# C10 Lingering Essence on hero abilities

## Independent disposition (2026-11-30)

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `5cc5e2e821948832fe2cefcb86928eae71357a7f`.

Exact cold import, 487/487 declared GUT cases and Windows Player exclusions and boot passed. All twelve headless/rendered pairs matched for the three ranks and both arrival times on Time Fracture and Crimson Empowerment. The late rank-two Staff sigil landed at 129 with the same 24 damage as the unextended 141-tick control. The late rank-two Empowerment strike dealt 27 instead of 22 with 75 owner HP and the original cooldown. The inspected late field capture showed the active field and pending sigil. An independent duration check verified floor rounding for a seven-tick lifetime and saturation near the supported maximum. See `combat-manual/native-summary.json` and `combat-manual/adversarial.log`. Run `combat_review.py manual`. Preserve the duration snapshot and ordinary cooldown while composing deployments. Separate seats, ordinary acquisition and later P16 ranks remain open.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#c10-lingering-essence-on-hero-abilities)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

**Writer verification complete.** Codex completed writer qualification for P16 ranks one and two on H04 Time Fracture and H07 Crimson Empowerment. C10 remains in progress. [P16](../GDS.md#catalog-p16) and [C10](../IMPLEMENTATION_PLAN.md#c10).

## Independent review handoff

The original review handoff to Antigravity/Gemini covered `8c690f79beed63ec735a208b1c2ce61250eb35fc..5cc5e2e821948832fe2cefcb86928eae71357a7f` on `work/c10-lingering-manual`. Challenge a P16 upgrade between H07 commitment and settlement, a lethal payment, a cast while the cooldown is active and a delayed sigil placed after the base field expires. The duration uses the rank at activation. The following eligible cast uses the new rank. Check HP paid, empowerment potency, compression rate, and each ordinary cooldown. For the existing H04 and H07 authority tests, use the original GDS rules together with the candidate's P16 provisional rule.

Godot 4.7 cold archive import and **487/487 GUT with 21,933 assertions** passed. An upgrade immediately after commitment preserved the first 90- or 180-tick duration. Recasting at the ordinary 240- or 360-tick deadline obtained the full rank-two duration. Two successful Crimson payments left 75 and then 50 HP from 100. Windows Player passed its 281-file exclusion audit and booted the normal application.

Export Windows Dev with `res://dev/fixtures/c10_manual_duration_probe.tscn`. Run `--fixed-fps 60 -- <ability>-<rank>-<arrival> <existing-directory>` with ability `field` or `blood`, ranks 0/1/2 and arrival `early` or `late`. All twelve headless and rendered pairs gave byte-identical receipts. The guest view preserved the actual field and empowerment end and the cooldown frontier at every step.

| Ability | Earlier target | Later target |
|---|---|---|
| Time Fracture | Entered sight on tick 97. Rank zero landed the Staff sigil at 121. Both P16 ranks landed it at 109. | Entered sight on tick 117. Rank zero and one landed at 141, rank two at 129. Every sigil dealt 24. |
| Crimson Empowerment | At tick 207, rank zero dealt 22 Sword damage and both P16 ranks dealt 27. | At tick 237, rank zero and one dealt 22, rank two dealt 27. The hero retained 75 HP in all arms. |

Rerun `res://dev/fixtures/c10_lingering_essence_probe.tscn` at ranks 0, 1 and 2 in both modes. All three pairs matched, including every field of the approved R12 Burn/Chill receipts. Raw evidence under `.qa-evidence/C10/` includes the 99-file `manual-5cc5e2e-r14/evidence.sha256` manifest (SHA-256 `dcac6dfcb7c738412c825c3e30760f4d901772e8579be89255d39f6d2b774a84`) and the 25-file `status-5cc5e2e-r14/evidence.sha256` manifest (`0e30f83153d68c6c25c44f284db4f589c02af44b255a70e57ba93d89111421ac`). The time-118 rendered frame shows the late rank-two field and pending sigil. The recurrence uses a prepared reward queue and one process reading the recipient codec. Ordinary acquisition, separate peers, later P16 milestones, other eligible effects and owner balance evaluation remain open.

The [combined Time Fracture and Runic Mine rehearsal](C10-lingering-deployments.md#time-fracture-with-a-freshly-acquired-mine) covers acquiring a mine after casting the field at each P16 rank.
