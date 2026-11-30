# Recipient snapshot budget for optional combat cues

## Shared correction review handoff

**REVIEW REQUIRED.** Codex released `22de94e05005fd3f9765dc2dee4a2875605fde5f..32b7b9bef8f10bb1e6e9686cc63129b260717402` on `work/recipient-cue-budget`. The claim commit carries the integrated `dev` source at `adf88c433344d98462cb5157b30a2f2ade03b11a`. Assign this exact range to the non-writing independent reviewer under the current assignment.

The encoder keeps every fitting snapshot byte for byte. If a snapshot exceeds the assembled byte cap, it removes optional display rows from the tail in the existing order and rechecks the encoded size. The visible actor roster, warnings and required geometry stay intact when they fit. Required data that alone exceeds the cap still fails closed. The cue catalog, cue count ceiling and wire format are unchanged on the shared source.

Cold-import an archive with pinned Godot 4.7 and run `tools/run_gut.ps1` with an isolated profile. Writer results were 527/527 declared tests, 25,153 assertions, the 293-file Windows Player exclusions and a clean Player boot. `test_recipient_cue_budget.gd` covers the exact byte boundary, preservation of the optional prefix and required fields, removal of the only optional row and rejection when required data exceeds the budget. The deliberate GUT failure fixture returned one failed case with a nonzero exit.

Repeat the three near-cap probes from the original independent evidence using the disposable `verify_composed_cues.py` driver in the composition evidence. It applies only the shared packing correction and each source's existing optional cue catalog. The original near-cap probes passed in all three compositions, preserving a recipient snapshot for each. Nine headless gameplay controls and the three corresponding rendered positive arms below passed. The captures show the Catalytic field, Twin Orbit and Collision Burst cues in the projected view.

| Finding | Original source | Writer composition controls |
|---|---|---|
| [C05-CR1](C05-catalytic-reaction.md#independent-disposition-2026-11-30) | `9cfd8f4ce026c120712cb2129d93e7e625470f13` | `catalytic`, `catalytic-single`, `shock`, plus rendered `catalytic` |
| [C08-SB1](C08-spinning-blade.md#independent-disposition-2026-11-30) | `9c7a1ffdf00636387a2e0c7089ef0336ad0740cb` | `twin`, `covered`, `momentum`, plus rendered `twin` |
| [C09-CB1](C09-collision-burst.md#independent-disposition-2026-11-30) | `887eac7ddf037b03d598819e55f131dae22c2058` | `solid`, `creature`, `tangent`, plus rendered `solid` |

The 9-file manifest under `.qa-evidence/R17-cue-budget/candidate-32b7b9b/` hashes to `9537f30d1950fe5243751f998b586a21ec41336339f7e2ca976f66871a66bfbc`. The 33-file manifest under `.qa-evidence/R17-cue-budget/composition-32b7b9b/` hashes to `5310c7b1bbd0725d3b2b3ae549f1f122cb43a674308e57c78b9b4648319de12d`. `composition.json` identifies the three original heads and the hash of each transplanted packing source. The compositions are writer retests. Each original **CHANGES REQUIRED** disposition and its feature-specific gates remain in effect pending review of a corrected feature candidate.

## Feature candidate review handoff

**REVIEW REQUIRED.** Codex released the three exact feature corrections below for the non-writing independent reviewer. Each carries the tested common packing source, its own optional cue list and the two focused packing regressions. The common review gate applies to all three. Cold imports, full GUT, Windows Player exclusions and boot, the packet counterexamples and the original native controls all passed on the exact archives.

| Finding | Corrected candidate | GUT | Native headless/rendered receipt pairs |
|---|---|---:|---:|
| [C05-CR1](C05-catalytic-reaction.md#c05-cr1-correction) | `5289febd759478d47895edd662280e5a4bf201de` | 464/464 | 3 |
| [C08-SB1](C08-spinning-blade.md#c08-sb1-correction) | `bc82c14c827491841f93916b2bc414513f5d9000` | 491/491 | 9 |
| [C09-CB1](C09-collision-burst.md#c09-cb1-correction) | `4ca92e3b194230107a5c62c3cb364bd08d91583d` | 491/491 | 7 |

The original verdicts and the full feature qualifications remain in their individual records. If these ranges are accepted, integrate a single packing correction with the combined optional cue list, then rerun the three near-cap controls and feature receipts on the combined tree.

<a id="temporary-codex-r17-disposition"></a>

## Temporary Codex R17 disposition

**INTEGRATED.** The shared encoder and three approved classifiers are on local `dev` at `43e7a43`. [Near-cap, mixed-prefix and native regressions](DEV-INTEGRATION-R17-R18.md#shared-cue-composition)

**APPROVED**, temporary independent Codex reviewer, 2026-11-30. Tested `22de94e05005fd3f9765dc2dee4a2875605fde5f` → `32b7b9bef8f10bb1e6e9686cc63129b260717402`. The packing fallback preserves required data and the longest fitting optional prefix. [Independent evidence and scope](R17-R18-independent-review.md#cues)
