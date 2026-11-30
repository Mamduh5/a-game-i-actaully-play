# C10 Lingering Essence Burn and Chill across native seats

## Independent disposition (2026-11-30)

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `c6f0830cc4c91f823aebb0c6c5b4f1e195177c1c`, tested head `395698631dbbe24ad2441e4598e3c324fb02b150`.

Exact cold import, 489/489 declared GUT cases and Windows Player audit and boot passed. All twelve fresh authenticated runs paired exactly across render modes. One owned Sword hit at tick 1 preceded the retreat. The guest-caster path acknowledged the retreat. Ranks zero, one and two kept Chill through ticks 121, 151 and 181, respectively. Burn kept its first three pulses at 61, 121 and 181. Rank two received the last legal pulse at 241 and left the target at 149 HP versus 157 HP in the lower-rank controls. The inspected frames show the rank contrast at tick 161 and the rank-two Burn cue at 241. Copied-log checks rejected a missing final sample and incorrect caster. See `peer-lingering/native-summary.json` and `peer-lingering/matrix/`. Run `peers_review.py lingering`. Native Bleed, the remaining duration scopes and ordinary career acquisition remain open.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#c10-lingering-essence-burn-and-chill-across-native-seats)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the P16 rank-zero through rank-two native peer witness on `work/c10-lingering-peers`. The Dev fixture and driver use the approved weapon-status and WP32 interfaces. The manual, deployment and Fracture candidates keep their exact review assignments. [C10](../IMPLEMENTATION_PLAN.md#c10) · [Approved P16 weapon-status checkpoint](C10.md#independent-r12-lingering-essence-review-446e74f)

Exercise one real Sword hit using Flame and Frost and a retreat from either authenticated caster. Compare the last inclusive Chilled tick and the real Burn damage sequence at zero, one and two earned ranks. Check host attribution, guest cues and headless/rendered parity.

## Independent review handoff

**Writer verification complete.** The original review handoff to Antigravity/Gemini covered `c6f0830cc4c91f823aebb0c6c5b4f1e195177c1c..395698631dbbe24ad2441e4598e3c324fb02b150`. Each controlled caster uses the ordinary offer queue to reach the requested rank. The host closes one attributed Sword hit at tick 1 and the caster starts a retreat at tick 2. In the guest role, the guest issues the retreat and receives the authoritative acknowledgement.

The exact archive passed pinned Godot 4.7 stable `5b4e0cb0f` cold import, **489/489 GUT** and the **281-file Windows Player** exclusion audit and isolated boot. All **12 native peer runs** passed and the six headless/rendered receipt pairs matched byte for byte. Chill held through ticks 121, 151 and 181 for ranks zero, one and two. Each rank kept the Burn pulses at 61, 121 and 181. Rank two added the scheduled pulse at 241, leaving 149 HP against the 157 HP controls. Both modes matched the approved solo timelines.

The first witness treated the visual Burn cue as a single-tick event. The corrected witness checks the actual ten-tick cue window separately from HP loss and Chill. The rendered rerun also needed a longer fixture observation deadline for all 272 steps. The final captures show Chill at tick 161 and Burn at 241 in the rank-two guest arm. The rank-zero control has cleared Chill at 161. Host teardown reported the previously qualified WP06 diagnostic.

Repeat from the exact archive with pinned import and GUT, isolated profiles and `GODOT_MCP_RUNTIME=off`. Export `res://dev/fixtures/c10_lingering_peer_probe.tscn` as a disposable Windows Dev entry. Run `python -B tools/qualification/verify_c10_lingering_peers.py <exe> <fresh-dir>` for the matrix. To challenge one arm, add `--caster guest --rank 2 --rendered`. Compare the closing ticks on the host and recipient. Challenge rank-zero Chill at 121 and 122, the cue still active at 122 without another damage posting, and the rank-two pulse at 241.

C10 remains **IN PROGRESS**. This uses controlled rune ownership and power offers on private loopback. Peer Bleed coverage, legal acquisition, later ranks and the other P16 effect families retain their own qualification.

The [separate Bleed witness](C10-lingering-bleed-peers.md#independent-review-handoff) now has an exact source and writer evidence pending independent review. It reproduced the Burn and Chill matrix on the current `dev` source.

Evidence is under `.qa-evidence/C10/lingering-peers-3956986/`. The 105-file `evidence.sha256` manifest hashes to `5ac7b1a196fb98384ccd994b70ad05980c9e529f28c862b4b2c4b4168abc2f71`.

| File | SHA-256 |
|---|---|
| `native/matrix.json` | `eba1bb36a1d945337061ab7df371b495bcb664d5de62e3724229deda8b3aadbc` |
| `gut.xml` | `121aff33af853180920834b6e9b923984752b4c4a59a1e9e41f377f2e6b5bb6a` |
| `player-manifest.txt` | `3167e9a28d5e4094b0ca234fe8ed503419ceff209ec26a30ffa7268162c5a2e5` |
| `native/rendered-guest-rank-0/lingering-161.png` | `ad8e2591c8f30eab9c2a6aa49c60220467467487fb94f5cfd0dae5d85d81fcd4` |
| `native/rendered-guest-rank-2/lingering-161.png` | `04066d7b7d1e55247bbcc6ed4057c8f2a0d656b14900635dd20a072c5fc9d27a` |
| `native/rendered-guest-rank-2/lingering-241.png` | `b99f5e8d4269128faf55327fd972d7228b201e869bdfcefc5d96c22bd94e1157` |
