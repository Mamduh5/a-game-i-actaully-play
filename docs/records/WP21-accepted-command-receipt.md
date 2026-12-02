# WP21 Accepted command receipts

## Writer claim

**RELEASED FOR REVIEW.** Codex owned `src/run/run_intent.gd`, `tests/unit/test_run_authority.gd` and the optional witness in `dev/fixtures/wp21_solo_opening_probe.gd` from `dev` `152b577c1c8ee5e9a1eaf32218d00d10ee9f283f` on `work/r22-wp21-accepted-command`. Antigravity/Gemini independently reviews the scoped replay interface.

Reconstruct a semantic command from the authority's existing closed receipt and the original run, epoch and tick. Preserve the exact integer sequence, represented coordinates, reliable stream and stable IDs. Reject a malformed shape and pass reconstructed commands through ordinary admission on a detached authority. Use the native Start Solo path and an ordinary movement input for the production witness. Reward choices and admission-side conflicts, durable suffix coverage and replay, original signer custody, signed live issuance and WP24 recovery remain open. [Integrated solo opening](WP21-solo-opening-frontier.md#r20-integration-on-dev) · [Recovery and progression requirements](../TDS.md#tds-save)

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `152b577c1c8ee5e9a1eaf32218d00d10ee9f283f..a82ba770a6fc6e82bd2774e70051e74a28e2481b`. `RunIntent.from_receipt()` restores the ordinary semantic payload and reliable flag against the caller's original run, epoch and tick. The detached replay submits each reconstructed command through the normal seat and sequence checks. The two focused cases span an idle tick, a skipped sequence, unchanged outcomes and RNG state, and a reliable command whose sequence exceeds the exact integer range of a double. Malformed types, nonfinite coordinates, inconsistent reliability and a forged bound seat are refused.

Pinned cold import, **611/611 GUT with 31,605 assertions**, the 319-resource Windows Player exclusion audit and isolated boot passed. In a native headless run and a rendered 960×540 run, Start Solo accepted a viewport right-click as `move_to` at epoch 1, tick 1, sequence 1. The detached receipt round-tripped to identical bytes within each run. The rendered capture shows the movement direction and active starter encounter. A separate cold process matched that run's own original tick-zero image and authority/position digest at profile generation two. Both rebuilt authorities retained the opening fence. The two generated runs use their own seeds and payload digests.

Reproduce pinned cold import, GUT and Player checks, then export Windows Dev with `res://dev/fixtures/wp21_solo_opening_probe.tscn` as the entry. Run `--headless --fixed-fps 60 -- accepted-command --capture=<fresh-directory>` and repeat rendered at `960x540`. Keep each run's isolated profile for a separate `--headless -- read-solo --capture=<same-directory>` process. The first validation runner treated the standalone command fact like the enclosing opening verdict and required a `passed` field. The retained headless log contained the successful execution and cold read. The resumed runner checked the typed command fact, both opening verdicts and the rendered case on the same verified packs.

The next suffix step needs the accepted reward request, the effects of conflicts on stream watermarks, idle-tick coverage and gateway epoch changes. Verify complete coverage and durable admission at the replay frontier before signed issuance. The codec adds a scoped reconstruction step. WP21, original signer custody, WP24 and the downstream gates remain open.

| Evidence under `.qa-evidence/R22-integration/wp21-accepted-command/` | SHA-256 |
|---|---|
| `writer-evidence.sha256` (26 files) | `0716087558e353f2c022da5601fb768692ac042de8ee2f51ab76ed123562ab33` |
| `gut.xml` | `581744f91763ce0ca5a93d38f2fd92eeeb83c837b69dffe1662802535e5bb9cc` |
| `native-summary.json` | `0d48a7f2f5008fef0d06bc020dc4122dad641a35f08a0ac0f380841dfc6ad009` |
| `rendered/accepted-command.png` | `1c6f0497d3e678f03baec8c1f68e273a343ebaba3bbc2538eca86410a784ceb2` |

<a id="substitute-codex-disposition"></a>

## Independent disposition (Codex, 2026-12-03)

**APPROVED FOR INTEGRATION.** The owner-authorized substitute Codex reviewer examined `152b577c1c8ee5e9a1eaf32218d00d10ee9f283f..a82ba770a6fc6e82bd2774e70051e74a28e2481b`. The decoder reconstructs the canonical typed payload at the supplied original boundary. The authority still validates the seat, realm, stream and sequence.

Pinned cold import and all ten focused authority tests passed with the expected inventory. The typed controls preserved sequence `9007199254740993`, exact coordinates and the separate reliable stream, rejected malformed payloads and stale sequence, and reproduced the original results and RNG frontier through ordinary admission. The hash-verified Windows Dev pack repeated native Start Solo and the ordinary viewport right-click in both display modes. Each run recorded `move_to` at epoch one, tick one and sequence one. A new process matched each run's own generation-two opening and authority digest. The rendered frame showed the movement indicator over the starter encounter. The archived Player exclusion audit was reproduced.

Integrate with the reward and admission-frame checkpoints and verify the results on the composed tree. Complete durable interval coverage, replay, signer custody and signed discovery issuance before claiming the WP21 progression or WP24 recovery contract.

Reviewer evidence is under `.qa-evidence/substitute-codex-2026-12-03/`. `wp21-command-native/summary.json` hashes to `b793a36ed080bccba228f2f1621dcda677353471ea85b8fbaad912e6c2833d96`. The same directory contains the binary identity, original and cold logs, and inspected rendered frame.
