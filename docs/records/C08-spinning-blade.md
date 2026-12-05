# C08 Spinning Blade orbit

<a id="c08-shared-sword-counter"></a>

## Shared Sword and Spinning Blade counter

**R93 IN PROGRESS.** Codex owns the O08/O09 shared counter, bonus slash, recipient cue and focused C08 witnesses from `b1a72cd` on `work/r93-c08-sword-blade-counter`. Antigravity/Gemini reviews the qualified activation boundary, authorizing P01 capability, source attribution, life reset and ordinary encounter behavior. Approved orbit and Sword delivery are the prerequisites. M4 remains behind independent review on the separate WP21 and WP23 scopes.

## Independent disposition (2026-11-30)

**CHANGES REQUIRED** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `9c7a1ffdf00636387a2e0c7089ef0336ad0740cb`.

The exact archive passed 489/489 declared GUT cases and Windows Player audit and boot. Nine headless/rendered native pairs matched. Controlled physical motion, cover, paid cycles, shared per-target contact interval and rank-five speed matched the P01 scope. The Twin render shows both blades and the independent Sword sector.

**C08-SB1 (High, recipient snapshot availability).** A synthetic but valid closed view with 18 visible enemies and 31 mandatory cues serialized and decoded at 4,093 bytes under the 4,094-byte encounter payload cap. Adding one optional Blade cue made `RecipientView.pack_encounter()` return an empty payload. The candidate limits optional cues by record count in `EncounterViewCodec.fields()` but does not shed them when the serialized byte cap is reached. Keep the valid scoped snapshot and its essential geometry available when a Blade cue crosses the byte limit. Repeat the optional-cue tolerance and byte-boundary controls as well as the native physical witnesses.

See `combat-orbit/adversarial.log` and `orbit_review.gd`. Run `combat_review.py orbit`. The packet finding holds this checkpoint. The Sword counter, other inheritance and full P01 qualification remain open.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#c08-spinning-blade-physical-orbit)

**Writer verification complete.** Codex completed writer qualification of P01 physical delivery through rank five. C08 remains in progress. The implementation and provisional O08 values are on the isolated branch. [P01](../GDS.md#catalog-p01) and [C08](../IMPLEMENTATION_PLAN.md#c08)

## Independent review handoff

The [shared packing correction](recipient-optional-cue-budget.md#shared-correction-review-handoff) reproduced C08-SB1 and preserved the snapshot in a writer composition. Keep this effect candidate pending until the corrected source and physical delivery controls receive independent review.

The original review handoff to Antigravity/Gemini covered `8c690f79beed63ec735a208b1c2ce61250eb35fc..9c7a1ffdf00636387a2e0c7089ef0336ad0740cb` on `work/c08-spinning-blade`. Challenge a compound target overlapping both blades, a denied payment at the next revolution, owner death and revival while a surviving target is still cooling down, and guest disconnection during a paid revolution. The same target life has one exact contact interval across both blades and successive revolutions. Test cover, personal movement, two distinct recipients and the capped speed gain and decay. Independently confirm the Blade cue yields at the recipient packet budget.

Fresh archive, pinned Godot 4.7, cold import, **489/489 GUT and 21,792 assertions**. Two overlapping compound enemies each took one hit on ticks 1, 25, 49, 73 and 97 when 10 mana funded two four-mana revolutions. Increasing the price to six funded one revolution and left four mana. Revival at tick 8 preserved the first eligible repeat at 25. With control lost on tick 2 and restored on 85, the first paid cycle completed and the next attack occurred at 121. The 283-file Windows Player passed pack audit and boot.

Export Windows Dev with `res://dev/fixtures/c08_orbit_probe.tscn`. Run each arm with isolated profiles, `--fixed-fps 60 -- <arm> <existing-capture-directory>`, headless and rendered at 960x540. All nine receipt pairs matched byte for byte.

| Arms | Observations |
|---|---|
| empty, moving, plain | The target-free blade continued rotating at radius 42. The moving owner's Y advanced from 128 to 144.67 with the same relative orbit. The unlearned control produced zero blades and two ordinary Sword hits. |
| one, two, twin, four | Single blades contacted at 1 and 58. Twin Blades hit at 1, 28, 58 and 88. Rank damage was 10, 12, 12 and 14. The tick-8 Twin capture shows the two blades on opposite sides of the owner. |
| covered | Solid cover prevented blade and Sword damage. Recipient cues hid the screened blade positions. |
| momentum | Rank five hit at 1, 25, 64, 98 and 128. Orbital speed reached twice its base. Removing the enemy at 155 allowed the speed to return to base. |

The 78-file manifest at `.qa-evidence/C08/orbit-9c7a1ff-r14/evidence.sha256` has SHA-256 `c158390714cf866ab9e3ee2e2b254840351da8629b26587235c0d69bde0c6e83`. The fixture uses a prepared reward queue and one process encoding and reading a guest view. Complete weapon/rune inheritance, the conditional Sword third-attack counter, the Battle Tempo bridge, evolutions, ordinary acquisition, independent peers and balance evaluation remain open. Retain the existing P05 and P10 review assignments when preparing eventual integration.

## C08-SB1 correction

**REVIEW REQUIRED.** Codex released `9c7a1ffdf00636387a2e0c7089ef0336ad0740cb..bc82c14c827491841f93916b2bc414513f5d9000` on `work/c08-spinning-blade`. The feature uses the common byte correction with its established optional Blade cue and physical delivery. Review the shared packing correction and this exact feature range together.

Pinned import, 491/491 GUT with 21,808 assertions, the 283-file Player exclusions and boot passed. `orbit_review.gd` kept the near-cap 4,093-byte snapshot available. All nine headless/rendered native receipt pairs matched the earlier evidence. The viewed Twin capture still contained both blades and the ordinary Sword sector. Repeat the packet probe and all geometry and payment controls above, including a paid revolution with lost control and a same-target contact interval across blades.

The 54-file manifest at `.qa-evidence/C08/cue-budget-bc82c14/evidence.sha256` hashes to `8917560fab2a27a89e583e8b98a72693545b87710bf8433d60f4ba3c7f9fc464`. The remaining P01 and C08 conditions still apply. [Shared correction](recipient-optional-cue-budget.md#shared-correction-review-handoff)

<a id="temporary-codex-r17-disposition"></a>

## Temporary Codex R17 disposition

**INTEGRATED.** The approved orbit and cue correction is on local `dev` at `43e7a43`. [Combined packet and native regressions](DEV-INTEGRATION-R17-R18.md#shared-cue-composition)

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `9c7a1ffdf00636387a2e0c7089ef0336ad0740cb` → `bc82c14c827491841f93916b2bc414513f5d9000`. C08-SB1 closed on the exact P01 correction with the shared encoder. [Independent evidence and scope](R17-R18-independent-review.md#orbit)
