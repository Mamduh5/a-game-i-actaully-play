# C08 Echo Strike on Sword attacks

## Independent disposition (2026-11-30)

**CHANGES REQUIRED** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `feeaf5af9906757ba9820d8a868c8722a8162443`.

The [GDS committed-effect rule](../GDS.md#gds-combat) keeps a scheduled Echo Strike eligible after death under its committed rules. The provisional [Sword copy](../GDS.md#catalog-p10) repeats the release payment and discards a replaced life. The exact archive passed 489/489 declared GUT cases and Windows Player audit and boot. Seven headless/rendered native pairs matched for ordinary and paired Sword, unlearned and late-wall controls, fixed and adaptive aim, and Time Fracture compression.

**C08-ES1 (High, committed attack lost on death).** The reviewer used the exact Sword path, selected rank-one Echo and supplied no release resource cost. A successful attack at tick 1 queued a copy for tick 25. In the living control the target went from 80 to 70 HP. With only a lethal hit to the owner at tick 2 added, the owner remained at zero HP in the original life, and the same reachable target stayed at 80 HP. `StarterCombat._advance_sword_echoes()` discards the scheduled copy when `actor.is_alive()` is false, before any release checks. Preserve same-life committed eligibility and its release-payment contract. Recheck dead-owner delivery, an explicit payment refusal, and replacement-life retirement independently. Keep the original-weapon occurrence checks when composing with Tempo or discovery.

See `combat-echo/independent-gut.log` and the reviewer-owned `echo_review_probe.gd`. Run `combat_review.py echo` for a cold rerun. C08 remains in progress.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#c08-echo-strike-sword-delivery)

## C08-ES1 correction writer claim

**IN PROGRESS.** Codex owns the Sword echo release, the narrow combat payment boundary and focused witnesses on `work/c08-echo-strike`, following reviewed source `feeaf5af9906757ba9820d8a868c8722a8162443` and its writer record. Repeat the original death control and check release payment, replaced life, ordinary action fencing and the existing Tempo and discovery triggers in composition.

**Writer verification complete.** Codex implemented P10 Sword delivery through rank five on `work/c08-echo-strike`. C08 remains in progress. [Echo Strike](../GDS.md#catalog-p10) and [C08](../IMPLEMENTATION_PLAN.md#c08).

## Independent review handoff

The original review handoff to Antigravity/Gemini covered `8c690f79beed63ec735a208b1c2ce61250eb35fc..feeaf5af9906757ba9820d8a868c8722a8162443`. Inspect the candidate GDS entry for OWNER-T04 values. A paid Sword sweep earns one copy from a settled hostile HP or barrier debit. The copy retains the Sword family, captured pre-mitigation damage inputs, owner and source life. It has its own occurrence, activation payment and recipient cue. Challenge a compound target, four distinct bodies, an object-only hit, exhausted resources and a life change. Check that both sweeps use current geometry and only the original can prime another copy. During later composition, distinguish the W01 source family from an original main-weapon occurrence for Shared Essence, Battle Tempo and discovery triggers.

Cold-import an archive of the exact candidate using Godot 4.7. Full GUT **489/489 with 21,693 assertions**. Two qualifying parent contacts produced one paid copy affecting both bodies. A changed caller cost map preserved the captured price. One through four distinct creatures with a compound first body yielded 12, 13, 14 and 14 copy damage at rank three. With insufficient resources the copy produced zero damage and consumed zero additional resources. The normal 283-file Windows Player exclusion audit and boot passed.

Export Windows Dev with `res://dev/fixtures/c08_echo_probe.tscn`. Use fresh profiles, fixed 60 FPS and `-- <arm> <existing-capture-directory>` in both headless and rendered modes. All fourteen pairs produced byte-identical receipts across modes.

| Arms | Observations |
|---|---|
| sword, plain, pair | At tick 1 the parent dealt 20. The rank-one copy dealt 10 at tick 25. Two victims shared one copy cue. The unlearned arm produced only the original hit. |
| covered, late-wall, moved, newcomer | Cover at the original attack prevented both hits. New cover and moving away prevented the delayed hit. A new body that entered the original sector took 10. |
| two, fidelity, four | The rank-two copy dealt 11. Two distinct parent victims at rank three each received 13. At rank four a single parent victim received 13. |
| fixed, adaptive, hidden | The rank-four copy kept its eastward heading and missed. Rank five turned west toward the new visible target and dealt 13. When screened, the replacement received zero damage and the copy kept the original heading. |
| compressed | H04 activated Time Fracture at tick 2. The P10 copy struck on tick 13 and dealt 10. |

The 113-file manifest at `.qa-evidence/C08/echo-feeaf5a-r14/evidence.sha256` has SHA-256 `d65f131fa865bdf94b7836230bd804b926179bcbf35ca912636e542e80486593`. The fixture selects P10 through a prepared reward queue and serializes one native recipient view. Other main-weapon and independent-power deliveries, evolutions, ordinary acquisition, separate peers and owner balance evaluation remain open.

## Echo Strike with Battle Tempo and Shared Essence

The isolated rehearsal at `8c1c289` combined the Sword candidate with the R14 combat and discovery composition. A real rank-one P10 hit at tick 25 incorrectly raised P05 Tempo from 5% to 10% and moved the next Sword attack from tick 59 to tick 57. H06 Shared Essence correctly stayed at 5%. The unlearned-P10 control kept the tick-59 attack. The failing receipt is in `.qa-evidence/R14/echo-8c1c289-r14/duo-headless/runtime.log`.

Corrected writer composition `bef796700ffa2da46ee78e5db110d4ddd80efcd6` on `work/r14-echo-tempo` keeps the adaptive target list and Familiar cadence input at encounter assembly. It requires the original weapon slot for the main-weapon path in both Battle Tempo and W06 Relentless Rhythm. The copied W01 still dealt 10 at tick 25, and both loadouts earned their second 5% increment only after the ordinary tick-59 swing. A separate W06 test confirmed that a spectral fourth event cannot qualify the discovery and that a real fourth attack still can. Preserve these checks when integrating accepted candidates.

The 293-file Player pack passed audit and boot. Full GUT passed 513/513 with 22,899 assertions. Run the original fourteen Sword cases plus `duo` and `tempo-only` on the rehearsal. All sixteen native headless/rendered pairs passed. The original fourteen reproduced every individual receipt field with an empty additional bonus trace. The 127-file manifest at `.qa-evidence/R14/echo-bef7967-r14/evidence.sha256` has SHA-256 `70a295b5781634aa1a274729c5fa8b8460132dcb6a3daf22b4a0fb455c6ced97`. Antigravity/Gemini retains the exact independent source assignments.
