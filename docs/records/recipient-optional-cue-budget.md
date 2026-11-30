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

## Feature candidate writer claim

**IN PROGRESS.** Codex owns the recipient serializer, the existing feature cue catalog and the packing regression tests in the three isolated feature branches `work/c05-catalytic-reaction`, `work/c08-spinning-blade` and `work/c09-collision-burst`. Carry the tested common packer and each scope's own optional cues into exact commits. Repeat pinned cold import, full GUT, Player audit and boot, the original packet probe and the original native controls on each candidate. The common review gate applies to all three.
