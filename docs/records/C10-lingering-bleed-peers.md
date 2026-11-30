# C10 Lingering Essence Bleed across native seats

## Independent review handoff

**REVIEW REQUIRED.** Codex released the Dev-only Bleed witness and driver on `dev`, `90fc04aa9ea23abe6b5f2239b53dd536fde70f69..e4f29b926b95f241e0449064352fa993b2005c9f`. Assign this exact range to the non-writing independent reviewer under the current assignment. The only source changes are `dev/fixtures/c10_lingering_peer_probe.gd` and `tools/qualification/verify_c10_lingering_peers.py`.

Pinned Godot 4.7 cold import, 525/525 GUT with 25,137 assertions, the 293-file Player exclusion audit and isolated boot passed. Twelve Windows Dev Bleed runs used separate authenticated host and guest processes on loopback. Both caster roles hit with Sword once at tick 1 and retreated at tick 2. Guest casters received authoritative retreat acknowledgement. Ranks were selected through controlled offers and the rank-zero arm kept the power unlearned. Every headless receipt matched its rendered counterpart.

| P16 rank | Host stack on final preceding tick | First closed sample with zero stacks | Guest damage pulses | Guest target HP at 272 |
|---|---|---|---|---|
| 0 | 1 at 180 | 181 | 61, 121, 181 | 171 |
| 1 | 1 at 225 | 226 | 61, 121, 181 | 171 |
| 2 | 1 at 270 | 271 | 61, 121, 181, 241 | 168 |

The single owned stack expired after the same-instant pulse at rank zero. Rank one extended ownership without adding a pulse. Rank two added a fourth three-HP pulse. The host verified the exact caster and the guest matched the published HP samples. The two inspected tick-241 captures confirm the same observable lane and retreat. The separate 12-run regression matrix for Burn and Chill reproduced the approved writer matrix byte for byte. Host teardown had only the previously qualified drain diagnostic.

Cold-import the exact archive, run GUT and audit the Player. Export Windows Dev with `res://dev/fixtures/c10_lingering_peer_probe.tscn` as the disposable entry. Run `python -B tools/qualification/verify_c10_lingering_peers.py <exe> <fresh-dir> --status bleed` and repeat with the default status in another directory. Use `--caster guest --rank 2 --rendered` for the focused extra pulse, and rank one to check the distinct expiry without an extra pulse. Recheck the full tick lists, scope, caster attribution and inclusive rank-zero posting at expiry.

The 106-file manifest in `.qa-evidence/C10/lingering-bleed-e4f29b9/evidence.sha256` hashes to `2db36f3f9ba9f458b32a4a90211df544ce1a8647c423bcff4fa029e308389d22`. `bleed/matrix.json` hashes to `fa6fa682a285796b52ca50d39d622dd85e771fd9c623dab52faa7c0066ac6214`. `burn-chill/matrix.json` hashes to `eba1bb36a1d945337061ab7df371b495bcb664d5de62e3724229deda8b3aadbc`.

C10 remains **IN PROGRESS**. This evidence covers one prepared pure Bleed stack per arm and its owner, HP and expiry boundaries. Ordinary acquisition, mixed statuses across multiple owners, later ranks and the remaining effect families retain their own qualification. [C10](../IMPLEMENTATION_PLAN.md#c10) · [Burn and Chill checkpoint](C10-lingering-peers.md#independent-disposition-2026-11-30)

<a id="temporary-codex-r17-disposition"></a>

## Temporary Codex R17 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `90fc04aa9ea23abe6b5f2239b53dd536fde70f69` → `e4f29b926b95f241e0449064352fa993b2005c9f`. Both seats reproduced the rank-zero, one and two lifetime and posting boundaries. [Independent evidence and scope](R17-R18-independent-review.md#bleed)
