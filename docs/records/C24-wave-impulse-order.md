# C24 Certified wave impulses on the live tick

## Writer claim

**REVIEW REQUIRED.** Codex released the fractional Warhammer object-impulse frontier in `WorldActivity`, the existing `WorldObjectField` queue and the starter tick binding on local `dev`. [C24](../IMPLEMENTATION_PLAN.md#c24) · [W05](C06-hammer-objects.md) · [C24 motion preview](C24-motion-preview.md#temporary-codex-r18-disposition)

<a id="independent-review-handoff"></a>

## Independent review handoff

The exact writer range is `2ec79657b609c4fcd2ee4a435d254e000002d1b2..57292203525b641a88bf51fa36365762193b95fb` on `dev`. Assigned to the non-writing reviewer. The host drains the nearest certified momentum-only impulse alongside due combat. Due impulses at a certified tie contribute to momentum before combat. The integer boundary preserves an already queued impulse before the new input phase. The starter delegates both drains to the host. The settled boundary keeps later work and pending currency separate.

Pinned cold import passed with 545/545 GUT tests and 26,260 assertions. The 299-file Windows Player passed pack audit and normal boot. The focused regression admits three out-of-order contacts at one-quarter, one-half and three-quarters using the actual swept geometry, then verifies that an expanding-front contact at one-half registers between the first and second receipts. A tick-end control verifies that none of the three earlier contacts sees the later impulse, and input after the boundary sees it. Poses stay unchanged in both arms. The existing earlier-storage-wait case retained only one paid Hammer impulse through retry and reopened its seven-unit settlement.

Cold-import the exact range, run GUT and verify the Player. Export Windows Dev with `res://dev/fixtures/c06_hammer_probe.tscn` and repeat `pillar`, `pillar-cover`, `pillar-tip-cover`, `pillar-force`, and `plain`. Repeat `impact` and `route` with `res://dev/fixtures/c24_pillar_probe.tscn`. All seven headless/rendered pairs matched. The earlier tip-cover, Pillar, impact and route receipts matched field for field, and the inspected rendered tip-cover frame showed the wall shielding the nearer footprint. The 70-file manifest under `.qa-evidence/R17-R18-integration/live-impulses/` hashes to `dd20c47b8c8678df0c29b6c0935454e55aac7fca8a7b3e487639eef248ce979e`. The Warhammer and Pillar summaries hash to `ce29e048eaf1df0240b03afa4df572736143ee92c4e5d7c8ef08ad6d1bdf604f` and `42bdc6d28549875429d63025761b49ad42c3742300598145c40da439961ad52c`.

Challenge equal and uncertain impulses, earlier causal work and a storage pause at the relevant group. The host's full chronological movement and resampling across several bodies, creature HP/control, finite pickup consumers and C24 package approval remain open. C25 and C26 stay gated.

<a id="temporary-codex-r19-disposition"></a>

## Temporary Codex R19 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `2ec79657b609c4fcd2ee4a435d254e000002d1b2` → `57292203525b641a88bf51fa36365762193b95fb`. Certified impulses interleave with combat and preserve committed pose.

[Independent evidence and scope](R19-independent-review.md#wave)
