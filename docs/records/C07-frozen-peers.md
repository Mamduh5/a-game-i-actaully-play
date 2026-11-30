# C07 Frozen Wounds across native seats

## Independent review handoff

**REVIEW REQUIRED.** Codex released `6245c991b9349b4191e6eb83e5aba0f1ed6b810e..0b424b65218b0776e82cdbb740069e528ea6a214` on `dev` to the assigned non-writing reviewer. It adds a Dev-only RP05 scene, verifier and resistance option in the shared fixture. The mechanics use the approved RP05 and WP32 paths. [C07](../IMPLEMENTATION_PLAN.md#c07) · [Frozen Wounds](C07.md#frozen-wounds-review-handoff)

Pinned Godot 4.7 cold import, **525/525 GUT with 25,137 assertions**, the 293-file Player audit and isolated boot passed. The sixteen native Windows Dev runs used separate authenticated host and guest processes on private loopback. Both caster roles landed one Sword hit at tick 1 and retreated at tick 2. Guest casters received the retreat acknowledgement. Every headless receipt matched its rendered counterpart.

| Arm | Bleed damage at ticks 61 and 121 | Bleed damage at 181 | Target HP at 181 |
|---|---:|---:|---:|
| Bleed and Frost | 3.90 each | 3.00 | 169.20 |
| Bleed and Frost with 50% slow resistance | 3.45 each | 3.00 | 170.10 |
| Bleed and Frost with full slow resistance | 3.00 each | 3.00 | 171.00 |
| Bleed only | 3.00 each | 3.00 | 171.00 |

The authoritative stack remained owned by the caster, posted at the exact inclusive Chill boundary and retired after its final Bleed pulse. The guest matched the host's exact HP hundredths. Chill was visible at 121 and cleared at 122 in the rune-pair arms. The two inspected captures at 121 and 181 show that transition. Four altered receipts rejected premature loss of the boost, rounded fractional HP, late Chill presentation or a pulse after retirement. The rendered C07 Thermal Shock and both rank-two C10 guest controls matched their earlier receipts byte for byte.

Cold-import the exact archive, run GUT and audit the Player. Export Windows Dev with `res://dev/fixtures/c07_frozen_peer_probe.tscn` as the disposable entry and run `python -B tools/qualification/verify_c07_frozen_peers.py <exe> <fresh-dir>`. For a focused repeat, use `--caster guest --arm half --rendered`. Compare the paired, immune and Bleed-only controls, the two adjacent Chill samples and the later unboosted posting. The controlled rune ownership and target resistance leave ordinary career acquisition and the other rune routes open.

The 96-file manifest at `.qa-evidence/C07/frozen-peers-0b424b6/evidence.sha256` hashes to `e44807182123b458f37136a9a2492d93790a9170f517f53dda24b9f4f5af7d5b`. `native/matrix.json` hashes to `49de584f87ce36dfe28b0c693ddcf8451ef12ee3091f8fb41ab88744970ce16a`. `receipt-controls.log` hashes to `ca6383166c6ae64efc8d4b018f85bba4551065f085de789a485ea3e403580a03`.

<a id="temporary-codex-r18-disposition"></a>

## Temporary Codex R18 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `6245c991b9349b4191e6eb83e5aba0f1ed6b810e` → `0b424b65218b0776e82cdbb740069e528ea6a214`. Exact fractional Bleed and the inclusive Chill boundary matched across the native harness. [Independent evidence and scope](R17-R18-independent-review.md#frozen)
