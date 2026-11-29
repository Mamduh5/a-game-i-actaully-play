# C10 Lingering Essence on mines and tethers

**REVIEW REQUIRED.** Codex completed P16 rank-one and rank-two lifetime qualification for P03 Runic Mine and P14 Arcane Tether. C10 remains in progress. [P16](../GDS.md#catalog-p16) and [C10](../IMPLEMENTATION_PLAN.md#c10).

## Independent review handoff

Antigravity/Gemini reviews `8c690f79beed63ec735a208b1c2ce61250eb35fc..e9f6f4ed1dce50e5f988497bab90bef45d79cbdd` on `work/c10-lingering-deployments`. Check the original effect when P16 is learned after placement, a mine entry at and after its exact deadline, and an endpoint that dies before the link's last pulse. Challenge the cap and original placement interval with other mines still active. Confirm one link and one replacement, the original pulse spacing, and a normal cooldown after expiry. Keep the R14 Battle Tempo placement-clock changes when both sources receive approval.

Pinned Godot 4.7 cold import and **488/488 GUT with 23,254 assertions** passed. After a P16 upgrade, an existing mine and link retained their committed expiry. An extended link replaced its eliminated endpoint on tick 85 and continued the original activation schedule. With the owner disconnected after commitment, each original mine still delivered 16 on the exact deadline. The next-step controls dealt zero. The 281-file Windows Player passed pack audit and boot.

Export Windows Dev with `res://dev/fixtures/c10_deployed_duration_probe.tscn`. For ranks 0, 1 and 2, run `mine-<rank>-at`, `mine-<rank>-after` and `link-<rank>-at` with `--fixed-fps 60 -- <arm> <existing-directory>` in headless and rendered modes. All nine pairs produced byte-identical receipts.

| Source | Expected and observed |
|---|---|
| Runic Mine | The mine placed at tick 1 dealt 16 on ticks 151, 185 and 220 respectively. Moving the same target into range one tick later dealt zero. Rank two had three mines visible at 219, including the original behind its moving owner. |
| Arcane Tether | Each pulse dealt 8. At rank one the first link gained a pulse at 106 and expired at 113. At rank two it also pulsed at 121 and 136, expired at 136, and started a fresh link at 137. The first pulse of the fresh link arrived at 152. |

The 78-file manifest under `.qa-evidence/C10/deployed-e9f6f4e-r14/evidence.sha256` has SHA-256 `3e96d496a746fa56438c0d9f19f66c5b8e884f52f7eefc90c6cd83145133f016`. The rendered frames show the original mine and the tether next to its target one step before their respective expiries. The fixtures use controlled reward queues, staged enemy arrivals and one recipient codec loop. Separate peers, ordinary power discovery, later P16 milestones, and the remaining status, structure and summon coverage remain open.

## Time Fracture with a freshly acquired mine

Antigravity/Gemini can challenge both R15 assignments together on `work/r15-lingering-composition`. Merge `c363835d61cb831c8b734818992f42c7eeb32153` combines the exact candidates above and in the [hero handoff](C10-lingering-manual.md). The merge preserves both duration rules in GDS and both unit-test groups in the shared Lingering Essence suite. Test source `1804de592aa53180e5d120602414055a1157ae77` adds the cross-effect fixture. Both parent reviews remain pending.

From a cold archive of the test source, 489/489 GUT tests passed with 23,874 assertions. The 281-file Windows Player passed audit and boot. Run the deployment fixture in headless and rendered Windows Dev at fixed 60 FPS with `chrono-<rank>-at` and `chrono-<rank>-after` for ranks 0, 1 and 2. Cast the field at tick 1, acquire Runic Mine at 117, and inspect the original placement. At ranks zero and one, the field had expired and the mine hit at 129. At rank two the field remained visible at 118 and the mine hit at 123. With the owner moved away and enemy entry delayed, the original mines hit at 267, 301 and 336 respectively, after the field ended. All six new pairs matched. All 24 parent receipts also reproduced byte for byte across both modes.

| Evidence manifest under `.qa-evidence/C10/` | Files | SHA-256 |
|---|---:|---|
| `deployed-1804de5-r15/evidence.sha256` | 120 | `2f121182e267408e81f030e2bafd06692b6ad30ebba1ccf390bfbe5fb6dd7d39` |
| `manual-1804de5-r15/evidence.sha256` | 85 | `61620bedf79131033f9f3227dac157bb5fb6d6d8b98dc06b999c2b9fe3c6f71e` |
| `status-1804de5-r15/evidence.sha256` | 25 | `5d851ea5395bf5ef3e336b21f0e4f836cb7f6cf005a0e4adf505a4827bbb7b99` |

These controlled runs cover acquisition timing, arming and expiry. Ordinary discovery, real peer replication and the remaining P16 effects still need qualification.
