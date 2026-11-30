# C07 Thermal Shock across native seats

## Independent review handoff

**REVIEW REQUIRED.** Codex released `37af781bc05884fa8d59701c22b19bf2a84b05e6..f959270e9a85cb2cb4200084020b1dc0cb1e68c7` on `dev` to the assigned non-writing reviewer. It adds a Dev-only Thermal Shock scene and verifier and reuses the C10 fixture and launcher to exercise the baseline RP10 mechanics over approved WP32 transport. [C07](../IMPLEMENTATION_PLAN.md#c07) · [RP10 review](C07.md#independent-r10-elemental-rune-pair-review-f84d1ef--af3d102--6494964--eb77931--36d77fd--1ef8dd6)

Pinned Godot 4.7 cold import, **525/525 GUT with 25,137 assertions**, the 293-file Windows Player exclusion audit and isolated boot passed. The 12 native runs used separate authenticated Windows Dev processes on private loopback, with both caster seats in each of three arms. Their headless/rendered receipts matched. Hosts completed orderly departure with the previously qualified drain diagnostic.

| Arm | Settled Sword and reaction | Guest target HP |
|---|---|---:|
| Flame and Frost | Sword at 1, 61, 121 and 181. Thermal Shock at 61 and exactly 181. Burn posted at 61, 121 and 181. | 73 at 238 |
| Flame only | Same four Sword hits and three Burn postings. Zero Thermal Shocks. | 97 at 238 |
| Teammate's Chill | Teammate's Sword first landed at 1. Host read the teammate's owned Chill, no Chill for the paired caster, and no Burn. The paired caster moved into range and hit at 2 with zero Thermal Shocks. | 160 at 16 |

The decoded guest view showed the rings at the settled target center with the ten-tick cue lifetime. It showed Burn and Chill at the tick-121 cooldown sample. The tick-61 and tick-121 captures show the burst present and absent respectively. Guest caster movement was acknowledged at the specified boundary. Copied receipt controls refused a missing final sample, an incorrect hit owner, a wrong command acknowledgement and a foreign Chill recorded as owned by the caster.

Both twelve-run C10 matrices for Bleed and Burn/Chill stayed byte identical to the earlier writer evidence after the harness changes. The 165-file manifest at `.qa-evidence/C07/thermal-peers-f959270/evidence.sha256` hashes to `085bd0eea000b7381da7a1cc83cfa225c8b14309d325d52333768585bde5030a`. `thermal/matrix.json` hashes to `bee9e06da4bc237a2b8ab38dd8a84682a21c97c32657ea1b48ac11dcb73b6f4d`.

Cold-import the exact archive, run GUT and audit the Player. Export Windows Dev with `res://dev/fixtures/c07_thermal_peer_probe.tscn` as the disposable entry. Run `python -B tools/qualification/verify_c07_thermal_peers.py <exe> <fresh-dir>` with isolated profiles and `GODOT_MCP_RUNTIME=off`. Challenge `--caster guest --arm paired --rendered` across the cue and cooldown boundaries and `--caster host --arm foreign --rendered` across the pre-state distinction. Repeat the C10 matrices from its own scene with the default and `--status bleed` options. This witness covers prepared rune ownership and the established controlled lane. Ordinary acquisition, the other rune routes and package acceptance remain open.

<a id="temporary-codex-r18-disposition"></a>

## Temporary Codex R18 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `37af781bc05884fa8d59701c22b19bf2a84b05e6` → `f959270e9a85cb2cb4200084020b1dc0cb1e68c7`. The authenticated recipient witnessed the shared cooldown and the foreign-Chill control. [Independent evidence and scope](R17-R18-independent-review.md#thermal)
