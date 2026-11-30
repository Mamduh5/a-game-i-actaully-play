# C08 Battle Tempo Peak Performance

## Writer claim

**REVIEW REQUIRED.** Codex released the rank-five P05 damage stock and five current delivery commitments. [C08](../IMPLEMENTATION_PLAN.md#c08) · [P05](../GDS.md#catalog-p05) · [Rank-four disposition](C08-tempo-rank-milestones.md#temporary-codex-r18-disposition) · [Physical orbit disposition](C08-spinning-blade.md#temporary-codex-r17-disposition)

<a id="independent-review-handoff"></a>

## Independent review handoff

The exact range is `43e7a431546bdca4182a3d0477961bda6b88bec0..c688d9e887ed9f5643db812cc761b91478581d00` on `work/c08-peak-performance`. Assigned to the non-writing reviewer. Under OWNER-T04, rank five at the four-beat cap snapshots a separate provisional 20% offense category at main weapon activation, a paid orbit revolution, Familiar volley, Mine placement or Lance launch. The category freezes with the committed delivery. Attack-derived rune applications receive the parent offense wherever the rune already inherits it. Existing status snapshots retain their source rules. The coefficient lives in `BattleTempo` and awaits owner tuning.

Pinned cold import, 547/547 GUT tests with 26,325 assertions, the 299-file Windows Player audit and normal boot passed. The rank/life control loses peak damage on the first step after its inclusive window and restores it after a qualifying refill. A paid Bow hit held 28.8 damage after the bonus ended, the next paid shot dealt 24, and the manual pulse dealt its usual 24. Two Blades shared the paid revolution and contact interval, retaining 14.4 damage for all three first-cycle hits and using 12 for the next cycle. Familiar, Lance and a delayed charged Mine held their original offense through travel, arming and decay. The first draft exposed an unsupported GUT assertion in a test. The exact head uses the supported form and discovers all declared cases.

Export Windows Dev with `res://dev/fixtures/c08_tempo_probe.tscn` and run the `five` and `lance-five` arms at fixed 60 headless and rendered. Recipient HP showed Sword damage of 20, 20, 24 and then 20 after the reach gap. Familiar recorded 8, 8, 9.6 and 8, with its dart retaining 12 units per step. Lance recorded 12, 12, 14.4 and 12, with its spear retaining 15 units per step. The four earlier arms repeated their exact prior receipts and the rendered rank-five capture showed the active Lance. The 46-file manifest under `.qa-evidence/R17-R18-integration/peak-performance-final/` hashes to `be845b1dc52116fcfc9d260db25fd50e4acf84cdab5888ade8c64e6e5b52cc65`.

The isolated rehearsal `441f91656403271049062c7e27429299f0d6d12a..317ab541f5ff11667ea56d8ec6d0cacbde4f9fdc` on `work/c08-peak-composition` combines this candidate with the separate physical cadence checkpoint. It passed 548/548 GUT tests with 26,442 assertions, Player audit and boot, six matching Tempo pairs and three Orbit pairs. The 63-file manifest under `.qa-evidence/R17-R18-integration/peak-composition/` hashes to `d944c8d20639e0840b817184dae4e5b73a691632dd4a4d30555cbf7106326294`. Review the same-life, rank four, partial-beat and decay cases, the paid orbit with both damage and rate, and delayed delivery after an owner loses Tempo. Both candidates are isolated pending dispositions. Ordinary acquisition, separate peer qualification and P05 evolutions remain open.

<a id="temporary-codex-r19-disposition"></a>

## Temporary Codex R19 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `43e7a431546bdca4182a3d0477961bda6b88bec0` → `c688d9e887ed9f5643db812cc761b91478581d00`. Peak damage applies at paid commitment and survives subsequent Tempo loss in the held delivery.

Rehearsal `317ab541f5ff11667ea56d8ec6d0cacbde4f9fdc` · **APPROVED WITH NON-BLOCKING LIMITATIONS**.

[Independent evidence and scope](R19-independent-review.md#peak)

**INTEGRATED** on `dev` at `ce6a09605d9e7f42f8433c73aa7961c972cd23de`. [Merged verification of Peak, Lingering duration, split darts and arena transfer](DEV-INTEGRATION-R19.md#c08-peak-performance-and-c10-tempo-retention)
