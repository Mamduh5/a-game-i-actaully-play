# WP23 recipient terrain for cooperative movement

**R114 REVIEW REQUIRED.** Codex releases `5ef0233b7bdc04fa3f26ec4878ebe36a03273120..293f7f047395d9e63ee37c974cb3e8a9865ece2b` (tree `4181f2a8f69b9daac5630a9f517f14ee41bb2424`) on `work/r114-wp23-recipient-terrain` to Antigravity/Gemini or the assigned non-writer. The movement baseline comes from the closed starter authority and uses the integrated WP12 and WP32 contracts. The normal room's preparation on R112 and its gameplay connection retain their gates. [Movement replication](WP12.md) and [Shared starter authority](WP23-shared-starter-opening.md)

The host clips static collision segments to the union of the party's explored cells in the recipient's active realm. Disjoint explored tiles leave their fog gap. Boundaries shared by adjacent known tiles join into one continuous segment. Changes to hidden geometry leave the transmitted obstacle revision and baseline unchanged. Revealed blocker changes replace the reliable baseline before subsequent movement state. A requested resend advances the baseline while preserving the obstacle revision. The guest draws accepted terrain and keeps actor poses and warnings on their existing filtered stream.

Pinned Godot 4.7 import and **767/767 GUT across 78 scripts with 44,490 assertions** passed. The **347-file Windows Player** audit and boot passed. The new tests include diagonal and negative coordinates, a corner-only contact, an unseen mutation, newly shared knowledge, detached publication, and an exact resend. Both original WP32 native side assignments cleared their established course with the unchanged transport behavior.

| Generated native assignment | Installed baselines | Initial explored cells | Explored cells at last baseline | Guest closed tick |
|---|---|---|---|---|
| Host sword | 3 | 2 | 23 | 597 |
| Host bow | 3 | 2 | 19 | 602 |

The same Windows Dev dispatcher ran each generated arm using authenticated loopback, ordinary router commands and the existing visible pilot. Both players controlled movement and abilities and crossed the route. The verifier checked every disclosed segment against the authority's explored cell union, and every accepted guest baseline matched its emitted data. A control segment in an unvisited generated room was absent from all baselines. The rendered captures show terrain at initial admission and after the played route. These arms use the established Dev encounter and marked course. The normal room start, live circular obstacle projection, full-realm throughput and authored arena presentation remain open.

Reproduce with `.qa-evidence/R114/verify_exact.ps1`, a checkout of the exact candidate, `-Output <fresh-reviewer-evidence>` and `-Role reviewer`. Challenge an edge crossing an unexplored gap, a hidden geometry edit, a duplicate or stale baseline and a realm change before a new disclosure. The source-only composition checks with R112 and R113 had no conflicts. Each merge preview encountered only its corresponding handoff record addition. Keep the reviewed records from `dev` when composing source.

| Evidence under `.qa-evidence/R114/` | SHA-256 |
|---|---|
| `293f7f0/gut.xml` | `1f17d137f38c9f02ee3e903dc7f5008d747d09e5da200d1965eea9c87df13425` |
| `293f7f0/dispatch-source.json` | `b651746992bd8fa9c2dd646164414bec1b7ede141161b4d0e11de65867ef80fe` |
| `293f7f0/player-manifest.txt` | `fcb539d07182e99cdf7baba87aaeaba7bde2eea471baddc7d9d587b7ef7769c2` |
| `293f7f0/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `293f7f0/disclosed/matrix.json` | `e33b636f770d0b1a70063a564cefd2f7e389b254bb38090efceab41be186cd6a` |
| `293f7f0/baseline/matrix.json` | `656d274c3b4c12d243cc257cdce168e70ee62866d6268cdd8dc1b000971681f9` |
| `293f7f0/disclosed/host-sword/guest/first-terrain.png` | `94317d617b11267ae1c5744719eabc40cc45a3ba56b9fd94900e618c425cb79a` |
| `293f7f0/disclosed/host-sword/guest/end.png` | `36b93875bc02ef26c409420fb03a89f922ad81a17c38d01096daaa327825e45d` |
| `293f7f0/disclosed/host-bow/guest/end.png` | `b0176ac584979cef963b71f4323f8b1e9b526de65b2d3e05a060b5a96385f26b` |
| `293f7f0/disclosed/host-sword/host/peer.jsonl` | `1556a3afae1580420548ad4c63e5bb9e9b0ac2e3fa61fecd46c126b96a6922f1` |
| `293f7f0/disclosed/host-sword/guest/peer.jsonl` | `1a7aa1bd8cab30c980aa5bcddd4286ca6bbfc07939c211a95db08cfe420a9092` |
| `4d38660/gut.log` | `a5337995cb6b197cb315bf038192d1b93f080b517f259bce11f43d52b6403c50` |
| `4d38660/disclosed/host-sword/receipt.json` | `1a5307b3b3e1773464f711b1f7bdc73ab16ca09ada20f6cb2a474e6a7a024608` |
| `4d38660/disclosed/host-sword/host.log` | `2c182b2c4b308dd64d1ac72db382af47faba2c6a4d49322a6b8a0c5608d55743` |
| `4d38660/disclosed/host-sword/guest.log` | `c239ddf4102f99f436754983d78130618309ff2fbc69574b890af645a328b03f` |
| `4d38660/disclosed/host-sword/host/peer.jsonl` | `2da90fe68fc38f2929ac6a8a1dceec36d3d4afe4a113b472ed5429c008655a98` |
| `4d38660/disclosed/host-sword/guest/peer.jsonl` | `1b33000dbcf7327263bc4d2577ddb64b059caa8a2e25ee540a18e8f6001d2ac8` |

The earlier candidate had a parse error in its new test and placed the supposed hidden segment inside the played course. The scout uncovered it and the run timed out at the passage. The corrected witness places that segment in a generated room outside the course and both peer assignments finish. The failed native logs, receipts and trace are retained at their original paths above. Its stopped scratch contains only disposable fixture credentials, empty gameplay profiles and rendering caches.

Storage job closed 206c5b9691b74bbca9469a92ba22db9f complete

Storage job closed d4a4ad4653b64d64a0a5ae41d6dc2ee1 complete

## R132 live terrain revision evidence

The [Living Formation lifetime witness](C10-formation-lifetime-peers.md) observed a guest placement on tick 2 changing the host's obstacle revision. Its first run stopped at the stale movement baseline. The corrected Dev fixture sends reliable scope replacements on placement and expiry, suspends prediction while the circular members are active, and verifies an acknowledged movement after expiry. Its movement baselines carry known static edges. Live circular obstacle disclosure and its integration into the normal shared room remain due under WP23.

## R133 circular movement baseline

**IN PROGRESS.** Codex claims `src/replication/movement_baseline.gd`, `src/replication/guest_movement.gd`, `tests/unit/test_guest_replication.gd`, the Dev `wp12_replication_probe.gd` fixture and its peer verifier on `work/r133-wp23-circular-baseline` from `cc2d88d2`. The scope covers the reliable movement baseline and guest collision replay against already disclosed circles. R114 keeps its independent recipient-filtering review, and authority-side disclosure and normal-room publication retain their own gates. Antigravity/Gemini reviews the finished wire and prediction contract.
