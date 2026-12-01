# C05 Architect Living Formation

## Independent disposition (2026-11-30)

**CHANGES REQUIRED** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `2965728439c22119dacc4ca2d1d0009262d3e6b6`.

The exact archive passed 488/488 declared GUT cases, Windows Player exclusions and boot. Six native pairs agreed on placement, blocked and protected placement controls, cooldown and recast. The rendered view showed only the two unobstructed discs from the original three physical members.

**C05-LF1 (Medium, formation checkpoint validation).** The reviewer placed a legitimate formation at tick 1 and changed only its saved expiry from 181 to 301. The exact realm reader accepted it and the formation persisted at the original expiry. A second copied checkpoint changed one member to `vaultable=true`. The reader accepted that copy and restored the physical member as a vaultable blocker instead of its authored sealed category. The unaltered checkpoint expired correctly at 181. Validate the saved duration and collider category against the supported formation rules when restoring. Retest retained durability, missing destroyed members and both opposing checkpoint cases. See `combat-formation/adversarial.log` and `formation_review.gd`.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#c05-living-formation)

## C05-LF1 correction writer claim

**REVIEW REQUIRED.** Codex released `2965728439c22119dacc4ca2d1d0009262d3e6b6..aa067c84dcaaf720b00734a485caed40858ab66c` on `work/c05-living-formation`. The checkpoint reader verifies the authored 180-tick span and sealed collider category. It keeps legitimate surviving members and their damage, alongside the existing allowance for destroyed members to stay absent. Assign the correction to the non-writing independent reviewer under the current assignment.

Pinned cold import, 488/488 GUT with 21,362 assertions, the 283-file Windows Player exclusions and an isolated boot passed. The focused GUT case kept the original damaged durability and refusal of excessive, shortened and altered-category checkpoints. Reopen of the unaltered checkpoint still expired at tick 181 with its destroyed member absent. The original independent `formation_review.gd` timing and vaultability probe also rejected both altered copies and accepted the unaltered control. All six native headless/rendered arm pairs below matched, including the capture with two visible discs for three physical members.

Review the exact archive with the original probe in the independent evidence root and the GUT and Dev commands below. Challenge a missing member with a surviving damaged member and compare their state before and after tick 181. The 39-file manifest at `.qa-evidence/C05/formation-restore-aa067c8/evidence.sha256` hashes to `9ecf3e6f1398132008144a1803c71378228ba83d07100e3ab8ea7c00d0bbbd94`. It includes `restore-controls.log` and the six native pairs. The remaining original H09 and C05 qualification conditions still apply.

**Writer verification complete.** Codex implemented the H09 manual on `work/c05-living-formation` from approved R12. C05 remains in progress. [The Architect](../GDS.md#catalog-h09) and [C05](../IMPLEMENTATION_PLAN.md#c05)

## Independent review handoff

The original review handoff to Antigravity/Gemini covered `8c690f79beed63ec735a208b1c2ce61250eb35fc..2965728439c22119dacc4ca2d1d0009262d3e6b6`. Inspect the candidate GDS entry for the OWNER-T04 placement dimensions, range, durability, cooldown and lifetime. The H09 seat activates Living Formation through normal manual input. The floor owns three destructible colliders and their expiry. Validate all three on draft geometry, preserve protected routes, and commit once. A rejected cast must preserve geometry, durability and readiness. Check that a second seat cannot replace the first seat's formation, that a rejected replacement preserves the original expiry, and that a broken member remains absent after reopening the floor.

Cold-import an archive of the candidate with Godot 4.7 and run the full GUT suite. Writer result **488/488 tests and 21,359 assertions**. The two formation tests cover passage between members, a blocked sweep into a member, independent damage and destruction, checkpoint restore and expiry, invalid markers, a route-sealing placement, rejected payment and a reserved rescue approach. The route-sealing center (150,128) on seed 3207 has clear sight but fails placement. The legal center (190,133) on the same floor preserves the route.

The 283-file Windows Player passed the pack audit and booted. Export Windows Dev with `res://dev/fixtures/c05_formation_probe.tscn`. Run `--fixed-fps 60 -- <arm> <capture-directory>` with fresh profiles in both headless and rendered modes. All six pairs produced matching receipts.

| Arm | Observed result |
|---|---|
| `formation` | Three physical members at tick 1. The recipient saw two unobstructed discs at tick 8. Readiness returned at tick 120. All members expired at tick 181. |
| `occupied`, `occluded`, `far`, `rescue` | Input closed at tick 1. Placement was rejected and the recipient saw zero structures. |
| `recast` | Tick 2 cooldown and tick 121 occupied placement preserved the three originals. Tick 122 replaced them at (85,76). All three replacement discs reached the recipient. Three members survived tick 301 and expired at tick 302. |

The 57-file manifest in `.qa-evidence/C05/formation-2965728-r14/evidence.sha256` has SHA-256 `23d3de81427c8d42265448d074a9fb6a7a61e7e693680e8fca221c3c97f759b0`. The rendered formation capture has SHA-256 `feeadb40be4f8b06d9924e15de91734ee8e0f0f3a3ae2478c570cb0bf0accf69`. The fixture uses prepared H09 and one native process with a serialized recipient view. Structural Resonance, hostile damage producers, Foundry discovery, multi-owner peer evidence and ordinary acquisition remain open. During later integration preserve the pending H06/H08 roster entries and replay each candidate's native controls.

The [combined hero rehearsal](R14-combat-composition.md#summoner-alchemist-and-architect-in-one-roster) separately exercises two Architect owners and independently damaged members on one active floor. Across-floor replacement and final-arena placement remain part of full C05 qualification.

<a id="temporary-codex-r17-disposition"></a>

## Temporary Codex R17 disposition

**CHANGES REQUIRED**, temporary independent Codex reviewer, 2026-11-30. Tested `2965728439c22119dacc4ca2d1d0009262d3e6b6` → `aa067c84dcaaf720b00734a485caed40858ab66c`. C05-LF2. Restore accepts a surviving member above the authored 40 durability. [Independent evidence and scope](R17-R18-independent-review.md#formation)

<a id="c05-lf2-correction-handoff"></a>

## C05-LF2 correction handoff

**REVIEW REQUIRED.** Codex wrote the exact correction `aa067c84dcaaf720b00734a485caed40858ab66c..75cbb5822fe2393edb51a24429af4adc7ffdb79c` on `work/c05-living-formation`. Assigned to the non-writing reviewer. The formation-specific stock reader now compares each surviving member's durability to 40 using the exact quantity. Review integer and fractional values above the cap, damaged stock at 33, a missing member, original pose and expiry. The independent C05-LF2 finding remains open pending disposition.

The exact archive passed 488/488 GUT tests with 21,364 assertions, cold import and the 283-file Windows Player audit and boot. Four native headless/rendered formation pairs reproduced the original observations. The two saved adversarial probes rejected both over-cap values and reopened a damaged, sparse formation through expiry at tick 181. The 39-file manifest at `.qa-evidence/R17-R18-integration/lf2/evidence.sha256` hashes to `f71f54dbcaa023cbb227d8398bb278bdd107066230c01adf8473f45466f9af05`. The reproduced reviewer probe is `formation_extra.log` with SHA-256 `411c2eeb3cf1bde2df95f0cbbe20d7a43f84267d19a24dfd6d7bc9287f72d205`.

The isolated compatibility range `5558d8643a1f2e094b89128e14b0fd04b5108a69..de958873948531321f6545506295fbaa453edd9b` on `work/c05-lf2-composition` preserves the current C24 world restore and the H06, H08 and P16 roster. It passed 546/546 GUT tests with 26,275 assertions, the 301-file Player audit and boot, both durability probes, all four formation pairs, two Pillar pairs, two Warhammer pairs and one Catalytic Reaction pair. The 82-file manifest under `.qa-evidence/R17-R18-integration/lf2-composition/` hashes to `782fac179f9e6f8cbbe51037d26834fe7165b361a8605af277b5f34debe645f4`. The correction and rehearsal are isolated. Ordinary Architect acquisition and remaining full C05 qualification retain their existing gates.

<a id="temporary-codex-r19-disposition"></a>

## Temporary Codex R19 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `aa067c84dcaaf720b00734a485caed40858ab66c` → `75cbb5822fe2393edb51a24429af4adc7ffdb79c`. The exact H09 correction closes LF2. The integrated rehearsal requires a separate resource-loading correction.

Rehearsal `de958873948531321f6545506295fbaa453edd9b` · **CHANGES REQUIRED**.

[Independent evidence and scope](R19-independent-review.md#lf2)

## C05-LF3 correction claim

**RELEASED FOR REVIEW.** Codex owned the object catalog load boundary at encounter assembly and the combined native regressions. The isolated durability correction retains its previous disposition.

## C05-LF3 correction handoff

**REVIEW REQUIRED.** Antigravity/Gemini or the assigned non-writing reviewer reviews `de958873948531321f6545506295fbaa453edd9b..740cb12e308889b3dc19c8d18340c19818c25e2a` on `work/c05-lf2-composition`. The standalone Pillar fixture requests the object catalog as a resource entry. Encounter assembly now loads that catalog after script compilation, so the catalog's script dependencies can resolve before assembly. The existing validated field factory still refuses an absent or invalid catalog.

Pinned cold import, **546/546 GUT** with 26,275 assertions, the 301-resource Player exclusion audit and isolated boot passed. Four formation, two direct-entry Pillar, two Warhammer and one Catalytic Reaction pairs matched all prior receipts. Native logs for all nine pairs have zero script errors, engine errors and warnings. The inspected Pillar frame shows the compound body stopping before the rescue approach. The route still reports about 14 units of advance, no collision at rest and a reachable exit. The formation capture shows the staged placed members. The 79-file `.qa-evidence/R20/lf3-correction/evidence.sha256` hashes to `79d5a301d76791d16bd3926f58cb2979ee5385ef567897fcea39df59c982330e`.

Export the direct `c24_pillar_probe.tscn` and run both `route` and `impact` in headless and rendered modes. Require clean startup diagnostics as well as passing receipts. Repeat `c05_formation_probe.tscn` for all four existing arms and the ordinary Windows Player boot. C05-LF3 awaits disposition on this exact composition.

<a id="independent-r20-antigravity-disposition"></a>

## Independent R20 disposition (Antigravity/Gemini, 2026-12-01)

**APPROVED WITH NON-BLOCKING LIMITATIONS** (**`C05-LF3` CLOSED**). Tested `de958873948531321f6545506295fbaa453edd9b` → `740cb12e308889b3dc19c8d18340c19818c25e2a` (cold import, 546/546 GUT / 26,270 assertions, 301-file Player audit/boot). Negative reproduction on base `de95887` confirmed direct `c24_pillar_probe.tscn` startup emits script load errors. Corrected `740cb12` passed direct `c24_pillar_probe` (`route`, `impact`) and `c05_formation_probe` (`formation`, `occupied`, `rescue`, `recast`) across headless and rendered modes with zero errors/warnings and matching pairs; visually inspected `stopped.png` and `formation.png`. Isolated composition branch; ordinary Architect acquisition, Structural Resonance, and full `C05` qualification remain open. [R20 review record](R20-independent-review.md#c05-lf3)

## R20 integration on dev

**INTEGRATED.** The approved Living Formation and Pillar catalog-load scope entered `dev` at `888810c6c0ea3d28b5c06a914d4fbb97589d948f` with the [recorded writer regressions](DEV-INTEGRATION-R20.md#writer-regression-evidence). The [integration map](DEV-INTEGRATION-R20.md#integration-on-dev) links the verified composition to the exact independent source disposition. The package retains its remaining acceptance conditions.
