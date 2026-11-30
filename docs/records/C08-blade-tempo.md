# C08 Battle Tempo and the Spinning Blade orbit

## Writer claim

**REVIEW REQUIRED.** Codex owns the P05-to-P01 rotation path, fixed-step tests, and native P01 witness on local `dev`. [C08](../IMPLEMENTATION_PLAN.md#c08) · [P01](../GDS.md#catalog-p01) · [P05](../GDS.md#catalog-p05)

<a id="independent-review-handoff"></a>

## Independent review handoff

The exact writer range is `972304dbe8b8533687b4d68bf28478389592d0a7..30382d3bacde36aa46726d2c23623eb6f8adf318`. Assigned to the non-writing reviewer. The encounter sends the seat's current P05 bonus into the physical P01 orbit. Under OWNER-T04, the rate adds progress to the base step, with Razor Momentum earned separately. Ten thousand subunits preserve partial angle even after Tempo expires. Verify unchanged zero-Tempo progression, two physical blades 180 degrees apart, shared target-life recontact time and one paid activation per complete revolution. [Provisional cadence and adjustment points](../GDS.md#gds-rules)

The exact archive passed pinned cold import, 544/544 GUT tests with 26,224 assertions, the 299-file Windows Player audit and normal boot. The initial cadence draft exposed a GDScript type inference error in the GUT balance assertion. The exact handoff uses a typed balance and exercises the test. Its rank-three two-blade case paid at ticks 1 and 59, contacted the same life at 1, 25, 49 and 73, and ended with four of six named resource units.

Export Windows Dev with `res://dev/fixtures/c08_orbit_probe.tscn` and run the `tempo` arm in headless and rendered mode. It equips P01 and P05 through a controlled reward sequence and checks actual recipient blade coordinates against an independent step sum. Tick 1 starts with zero Tempo and a six-degree angle. At tick 2, 5% Tempo gives 12.3 degrees. At tick 154, 20% gives 347.1 degrees. The target leaves at tick 155 and the tick-349 sample has expired Tempo and a retained fractional angle of 185.1 degrees. The two blade samples remain opposite. All nine original orbit cases and all four original Battle Tempo cases reproduced their earlier receipts in both display modes.

The 89-file manifest under `.qa-evidence/R17-R18-integration/orbit-tempo-final/` hashes to `f1b80ebc7bff828f3b45efce612821ab2ceffe188df3a28aeb5b967778f72d3e`. The native summaries are `fixture-native-summary.json` and `tempo-native-summary.json`. The inspected `fixture-tempo-rendered/orbit.png` shows both blade positions beside the original Sword cue. This controlled witness exercises one native authority and recipient serialization. Ordinary acquisition, independent multi-peer evidence for the combined powers and owner tuning remain open. Peak Performance's damage commitment retains a separate C08 scope.

<a id="temporary-codex-r19-disposition"></a>

## Temporary Codex R19 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `972304dbe8b8533687b4d68bf28478389592d0a7` → `30382d3bacde36aa46726d2c23623eb6f8adf318`. P05 adds angular progress while leaving the paid cycle and target-life recontact interval intact.

[Independent evidence and scope](R19-independent-review.md#blade)
