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

**R133 REVIEW REQUIRED.** Codex releases `cc2d88d2707de1a9c7d8686b8974742dc00f606f..d6149b5ddabeb2216c47739b879c68564995841d` (tree `00383e925cf2302ce3ae402b312810929621bd7d`) on `work/r133-wp23-circular-baseline` to Antigravity/Gemini. The source worktree is under `%LOCALAPPDATA%/AGIAP-QA/R133/circular-baseline-worktree`. The scope covers reliable movement baselines and guest collision replay against already disclosed circles. R114 filtering, host publication of live circles and normal-room play retain their own gates.

Segment-only baselines keep their original bytes. Mixed baselines add a versioned shape tag and carry each circle's exact center and radius. Changed obstacle scopes hold prediction until reliable replacement. On installation the guest replays pending input against the new geometry. Within one playback the guest reuses a zero-displacement result while frozen blockers, speed and applied input stay the same. New input or a fresh authoritative state evaluates motion again.

Pinned import, **767/767 GUT across 77 scripts with 44,540 assertions**, the **343-file Windows Player** audit and isolated boot passed. All three native loopback runs used separate authenticated peers. The segment control kept its x=4 stop. Circular and mixed disclosures stopped within `0.000001` units of the authority's certified x=4 stop. The rendered mixed baseline assembled in three parts and presented its warning 139 ms before the host's impact. The circular headless guest received the cue 167 ms before activation. The GUT placement and removal case compares authority and guest poses through an obsolete baseline, pending-input replay and movement after the circle disappears.

The first implementation pass exposed a point-copy call on a missing shape field. The copy now follows the validated shape. On `457e14d`, two headless runs preserved collision parity and received the cue and activation in the same millisecond. Both receipts remain available. The corrected exact run passed the original warning check. Its seven predicted ticks took 233 ms headless versus 390–400 ms in the two initial circular runs and 108 ms in the segment control. Treat these runs as a scoped latency witness. Dense interactive qualification remains due.

Reproduce with `.qa-evidence/R133/verify_exact.ps1` using `-Project`, `-Output` and `-Role reviewer`. Script SHA-256 is `8b49785ee0d535206a7b35e239db83e8f25608fba24d539c79c70a8f32a80926`. Challenge mixed chunk installation, withdrawal while held into a circle, and a new movement command or speed correction at the stopped pose. Source merge previews with R123 and R132 were clean. The R114 preview had a record-only conflict. Keep this record on `dev`. The pending R114 floor renderer reads segment endpoints from every known blocker. Before enabling mixed publication in the normal room, make its edge accessor select segments and prove that new circle revisions contain only the recipient's disclosed shapes.

| File under `%LOCALAPPDATA%/AGIAP-QA/R133/` | SHA-256 |
|---|---|
| `d6149b5/dispatch-source.json` | `c85ec22f15ad0e5fb6199f07f5f44e83dd73a38c67e439236eda69b7f907a070` |
| `d6149b5/gut.xml` | `cb98b6f074f923adc6db427a8ab1b2cd44fef86108d0b1454f99eb73bbcfe03d` |
| `d6149b5/segment-headless/receipt.json` | `7192b1ad2eedb632d49732636abf0d4d111011af9d4919452cb2ba685646b1c8` |
| `d6149b5/circular-headless/receipt.json` | `d6965b9252a193ee02d41ac3f8fd7e04f8b9548f998afa8bf39fa484c6b93566` |
| `d6149b5/mixed-chunked-rendered/receipt.json` | `1cb49150cab3b23f375f57a2f195616eda237bb73572e2153941284c05a77546` |
| `d6149b5/mixed-chunked-rendered/wall.png` | `5b0fd20936cc4035bcdbda1d64fabf589bc5d16e60e2ab89634917503f1181ed` |
| `d6149b5/player-manifest.txt` | `465cda2c6370bd9598ce39d7a86638d6c5c19b2e34e3180609228074b448c43c` |
| `d6149b5/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `implementation/gut.log` | `6e4fcd4980e81f75cf5b773ac89b5fd2fdde96194d67e1a70073f3c69c8b3fd8` |
| `implementation/gut.xml` | `311c9e1de5ab3244e8303c73f74e94ff8bd01544f6b612dce6e5bb72b1715e34` |
| `457e14d/circular-headless/receipt.json` | `65508520f6b29b74eed3fd8356fd51ef2fcca10d3a7d2e0780b578698b857023` |
| `457e14d/circular-headless-retest/receipt.json` | `6cda6d28234aa32d72eeac11ad0ae44fbfe3979d370083a6d666cc0c6e884bc7` |

Storage job closed 85bd354770a6446c854eb0256d7754cd complete

Storage job closed f878a412c3674c7bae707bdcf9db7cbf complete

Storage job closed 31bfdc4d6d4a4bc0a7b7985e9e3bf5ec complete

## R150 Wildborn recipient view continuity

**IN PROGRESS.** Codex claims the live room continuity investigation from exact R147 diagnostic candidate `f2bd091a0e48dff25338d702e5920b3763e03c95` on `work/r150-wp23-wildborn-recipient-view`. The claim covers the Dev witness for the authority tick, the closed movement sample and the guest's presented view during the original failed approach. Any source correction requires a reproduced boundary. R140 and R147 retain their reviews. Independent reviewer Antigravity/Gemini.
