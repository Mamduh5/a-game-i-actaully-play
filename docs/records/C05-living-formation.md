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
