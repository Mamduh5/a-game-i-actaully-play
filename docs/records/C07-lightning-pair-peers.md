# C07 Flashfire and Conductive Rime across native seats

## Independent review handoff

**REVIEW REQUIRED.** Codex completed the Dev-only witness at `781869b11cd1e89e177010633ede8518078160e1..ebb28a1cf006556fe3ae64361f522e9982a9b968` on `dev` and released the claim to the assigned non-writing reviewer. Approved RP06, RP07 and WP32 supply the combat and transport paths. [C07](../IMPLEMENTATION_PLAN.md#c07) · [Flashfire](C07.md#flashfire-review-handoff) · [Conductive Rime](C07.md#conductive-rime-review-handoff)

Pinned Godot 4.7 cold import, **525/525 GUT with 25,137 assertions**, the 293-file Player audit and isolated Player boot passed. **24 native Windows Dev runs** covered six arms with each caster role in separate authenticated host and guest processes. All 12 headless and rendered receipt pairs matched. Seven samples checked settled host HP, guest-decoded HP and Chill, reaction origins and destinations, and cue expiry on adjacent ticks. Guest command acknowledgements matched the input sequence. The accepted host-only mbedTLS mutex-free diagnostics occurred during socket drain, as in the prior native witnesses.

| Arm | Settled HP for Alpha, Beta and Third | Reaction result |
|---|---|---|
| Flashfire | 70, 62, 100 | One burst at Beta on the two-contact activation |
| Conductive Rime | 70, 70, 88 | One arc from each chilled Lightning target to Third |
| Lightning alone | 70, 70, 100 | Two base arcs |
| Conductive Rime with cover | 70, 70, 100 | The screen stops both added arcs. A guest caster behind it cannot see Third. |
| Flashfire with teammate-owned Burn | 80, 70, 100 | The cast hits Alpha and chains to Beta without a burst |
| Conductive Rime with teammate-owned Chill | 80, 70, 100 | The cast hits Alpha and chains to Beta without an added arc |

The tick-2 rendered samples show the host Flashfire burst at Beta, both guest Rime arcs ending at Third, and the covered guest lane with no Rime arc or Third marker. The three established solo Lightning runs passed. The rendered Frozen Wounds, Thermal Shock and both Lingering Essence controls matched prior receipts byte for byte. The exact validator accepted an original receipt and rejected six mutations covering duplicate Flashfire, wrong caster, shifted Rime endpoint, hidden actor leakage, foreign Chill credited to the caster, and a missing expiry sample.

Cold-import the exact archive, run GUT and audit the Player. In the disposable archive, export Windows Dev with `res://dev/fixtures/c07_lightning_pair_peer_probe.tscn` as the entry and run `python -B tools/qualification/verify_c07_lightning_pair_peers.py <exe> <fresh-dir>`. For focused repeats, use `--caster guest --arm rime-cover --rendered` and `--caster host --arm flashfire-team --rendered` with separate evidence directories. Challenge the once-per-activation limit, arc obstruction, owner-specific pre-state and adjacent cue expiry. The witness supplies controlled rune ownership and target placement. Ordinary career acquisition and the other rune routes retain their gates.

The 241-file manifest at `.qa-evidence/C07/lightning-pair-peers-ebb28a1/evidence.sha256` hashes to `9604e970b0818cb87c98584fa8f73a1e50985d35c0402ac0acf48c038c032c0c`. `native/matrix.json` hashes to `b9116c70562c4e76d0794e27cb552aec9e2c627a91d78e9c03786a9f5d0e9631`. `receipt-controls.log` hashes to `66e805852af02b159f2639f55d2a810fc465d26123bc61af90829bc4041efca9`.

<a id="temporary-codex-r18-disposition"></a>

## Temporary Codex R18 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `781869b11cd1e89e177010633ede8518078160e1` → `ebb28a1cf006556fe3ae64361f522e9982a9b968`. Both reactions and the obstruction and foreign-status controls reproduced over authenticated peers. [Independent evidence and scope](R17-R18-independent-review.md#lightning)
