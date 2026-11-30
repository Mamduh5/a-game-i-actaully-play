# C05 Alchemist Catalytic Reaction

## Independent disposition (2026-11-30)

**CHANGES REQUIRED** · temporary Codex reviewer · base `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`, tested head `9cfd8f4ce026c120712cb2129d93e7e625470f13`.

Exact cold import, 462/462 declared GUT cases and Windows Player audit and boot passed. Three native pairs verified the personal Burn/Chill reaction, Flame-only and Thermal Shock controls. Catalytic hits closed at 61, 121 and 181. Thermal Shock remained separate at 61 and 181. The tick-121 capture showed the catalytic cue on the affected target. An independent test refused a zero-potency Burn action and observed one catalytic child after the legitimate application. See `combat-catalyst/independent-gut.log`.

**C05-CR1 (High, recipient snapshot availability).** The candidate adds the optional Catalytic Reaction cue. A valid view with 18 enemies and 30 mandatory cues decoded at 4,033 bytes. The exact packer returned zero bytes after one optional catalytic cue was included, although the total cue count remained below its count limit. This is the same serialized-byte issue found in C08-SB1 and C09-CB1. Preserve the valid essential snapshot in this case and repeat the ownership and separate cooldown witnesses. See `combat-catalyst/byte-budget/adversarial.log`, `catalyst_packet_review.gd` and `combat-catalyst/native-summary.json`.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#c05-catalytic-reaction)

Codex claimed H08 passive delivery, the locked hero catalog entry, recipient cue and witnesses on `work/c05-catalytic-reaction` from `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`. Antigravity/Gemini independently reviews after verification. WP19 and WP32 are approved. GDS H08, O21 and OWNER-T04 govern the provisional Burn/Chill pair. TDS combat order and QAS QA17, QA19 and QA29 govern pre-existing status, ownership and snapshots. Cover both orders, concurrent siblings, an unrelated owner, the rune-pair cooldown, cue filtering and prepared base damage. The Transmutation manual and discovery predicate remain open. C05 stays in progress.

## Independent review handoff

The [shared packing correction](recipient-optional-cue-budget.md#shared-correction-review-handoff) reproduced C05-CR1 and preserved the snapshot in a writer composition. Keep this effect candidate pending until the corrected source and ownership controls receive independent review.

**Writer verification complete.** Writer claim released. The original review handoff to Antigravity/Gemini covered `1d7476fddd4d6352c07f0766d80f39e6584b8b8b..9cfd8f4ce026c120712cb2129d93e7e625470f13`. The isolated branch carries the matching GDS H08 provisional rule. Both directions of the Burn/Chill pair require a previously active personal status and a successfully applied complementary status. The magical child can coexist with the separately earned Thermal Shock. A paired application produces at most one catalytic child per hit. The locked H08 entry is available to the labeled fixture through a prepared entitlement. Manual field, personal discovery and ordinary acquisition remain open.

Cold Godot 4.7 stable import, 462/462 GUT (20,228 assertions), 277-file Windows Player exclusion audit and isolated boot passed. Three Windows Dev arms produced matching headless/rendered receipts. Paired Sword produced catalytic hits at ticks 61, 121 and 181 and separate Thermal Shock hits at 61 and 181. The Alchemist with Flame alone produced zero catalytic hits. The H01 rune-pair control retained both Thermal Shocks and zero catalytic hits. At tick 121 the paired Alchemist left 183 HP against the control's 213. The inspected frame showed the green reaction cue reaching the affected target. GUT also checked each ordering, concurrent sibling applications, foreign ownership, nonhostile contact, reward isolation and the 16.5 damage posting with a 10% prepared bonus.

Use a clean archive, pinned import, GUT, Player export/audit/boot and isolated local profile paths with `GODOT_MCP_RUNTIME=off`. In the disposable archive export Windows Dev with `res://dev/fixtures/c07_flame_probe.tscn` as its entry. Run seed 3207 at fixed 60 FPS headless and rendered at 960 by 540 with `-- <catalytic|catalytic-single|shock> <existing-capture-directory>`. Compare the closed damage receipts, status cadence and scoped cues. Challenge same-instant status application, a zero-potency Burn, attribution after an owner change and an immune recipient.

Evidence under `.qa-evidence/C05/catalytic-9cfd8f4` includes `evidence.sha256` (49 files, SHA-256 `43460ece602ec385816c6775af2b96fdb1c58c0bf72d343cc6711f3805162802`). Rehash each listed file before replay.

For eventual integration, Git's three-way merge of this source with the archived R12 composition at `5fa6837` found overlapping edits in `starter_roster.tres`, `combat_kernel.gd` and `encounter_view_codec.gd`. Reconcile the catalog revision, both combat paths and cue encoding after the respective dispositions, then rerun their witnesses on the merged revision.

## C05-CR1 correction

**REVIEW REQUIRED.** Codex released `9cfd8f4ce026c120712cb2129d93e7e625470f13..5289febd759478d47895edd662280e5a4bf201de` on `work/c05-catalytic-reaction`. The common encoder now preserves the essential view when the optional H08 cue would exceed the byte cap. The source keeps the original Catalytic Reaction cue classification and gameplay. Review the shared packing correction and this exact feature range together.

Pinned import, 464/464 GUT with 20,244 assertions, the 277-file Player exclusions and boot passed. `catalyst_packet_review.gd` preserved the original 4,033-byte valid view with the optional cue present in the input. The original independent zero-potency probe passed its refusal and legitimate-reaction control. All three native headless/rendered receipt pairs matched their earlier evidence, including Catalytic hits at 61, 121 and 181 and separate Thermal Shock at 61 and 181.

Repeat the independent packet and targeted GUT probes from the original evidence root and the three native arms above. Recheck the near-cap snapshot with the optional cue crossing the limit and confirm that ordinary cue and ownership behavior survives when the packet fits. The 38-file manifest at `.qa-evidence/C05/cue-budget-5289feb/evidence.sha256` hashes to `55f5f81aa5f2647a13a2b0b8e6fdbb91f81e4b469497c50ad38d283ff55621a1`. The integration overlaps and the rest of H08 remain open. [Shared correction](recipient-optional-cue-budget.md#shared-correction-review-handoff)

<a id="temporary-codex-r17-disposition"></a>

## Temporary Codex R17 disposition

**INTEGRATED.** The approved H08 and cue correction is on local `dev` at `43e7a43`. [Combined packet, catalog and native regressions](DEV-INTEGRATION-R17-R18.md#shared-cue-composition)

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `9cfd8f4ce026c120712cb2129d93e7e625470f13` → `5289febd759478d47895edd662280e5a4bf201de`. C05-CR1 closed on the exact H08 correction with the shared encoder. [Independent evidence and scope](R17-R18-independent-review.md#catalyst)
