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

## R167 integration of mixed movement baselines

**INTEGRATED** on `dev` at `3f36d7d1741edf2ae83dbcf75ae1be56c6962ad9`. Codex verified `14bf8fb57885d918e3a39f4496b93f1734c1259a..38011b50b864f7af827676d1c8919d12955b96f2` (tree `6b9aa9666fd6324b925733e098b1f039d963813d`) in `%LOCALAPPDATA%/AGIAP-QA/R167/mixed-movement-worktree`. The R133 source patch applies cleanly. The starter floor renderer receives only the segment geometry from a mixed baseline, and guest prediction retains both shapes. That behavior has a regression in the existing mixed-baseline movement case. The landed source, fixture, export and test inputs match the verified tree. Live authority disclosure of circular obstacles retains its own scope. [Independent R133 disposition](REVIEW-2026-12-06.md#shared-room-entry-terrain-and-choices)

Pinned Windows import passed. GUT passed **812/812 tests across 81 scripts with 49,367 assertions**, and the **363-file Windows Player** passed exclusion audit and isolated boot. The segment and circular guests both stopped at x=4. The mixed rendered case installed the three-part circular baseline and displayed its warning 140 ms before authority impact. Both generated terrain assignments repeated their scoped edge checks and omitted the hidden edge. The normal room retest passed both assignments, including manual actions from both seats and both original exit orders.

The first generated terrain pilot matched all 248 admitted samples and stopped before the fixture's full movement exit. The first normal room probe recorded guest clicks with an acknowledged movement and a spent reward, and the host observed only its own manual. Fresh runs passed both affected probes. The exact pre-change R166 build also passed both normal room assignments. This evidence leaves the intermittent manual-input observation open. Failed reservations `8f7678150e43440fadd47af95d67908f` and `3fac9d4610734e968f894354d14704f8` retain their diagnostics.

Reproduce with `.qa-evidence/R167/verify_exact.ps1 -Project <exact-checkout> -Output <fresh-directory> -Role reviewer`. The script SHA-256 is `0d8ba11284d7347fda5429fd452c94bd076a3dee56464cd3448e81022f633cd3`. The terrain replay helper used for the fresh run has SHA-256 `cc24072f1167efeeaa812407930da9f746749680c97c14c518444139976a812f`.

| File under `%LOCALAPPDATA%/AGIAP-QA/R167/38011b5/` | SHA-256 |
|---|---|
| `dispatch-source.json` | `83ac03c5705fc85c11a710f7e9fc9ec33b68bedb7f771d06e4987bca71b9be71` |
| `gut.xml` | `289be74d277ee53abbb639bfb5d6418e3afce0950e8c5a4eeeffe451020ce0ef` |
| `player-manifest.txt` | `4048bf0753be340ffaca037673a60bb2e74ec14182f5ffa676090eb3cbf21e16` |
| `segment-headless/receipt.json` | `727de0f15db67708fb6e5b0f23e00960294acec529b39e0714c0bb72b1a83dd0` |
| `circular-headless/receipt.json` | `9910b4336d88586044d02c348876c587c6d777e160ee3078c18fd1b969677fdc` |
| `mixed-chunked-rendered/receipt.json` | `e5405c9c0ce6c5597d3a146bee5875fe37f382b6b57a92edbaa2b11cf922f672` |
| `terrain-retest/disclosed/matrix.json` | `56cebe8d0ea548d298e8844abc5b4632a8a60fa8447f18b8254ea6742879b561` |
| `play-r166-control/play-review.json` | `f0ea227a423b6e2654de61d2e98f590a2b6ad8f7a83f4e86dd901dbb3b401f6b` |
| `play-retest/play-review.json` | `81b48aa146d85e59539f887047041f9aa0a44cc78b981dd7fdb77dff2f4ab` |
| `play/alice-host.log` | `d747ee0e12419e83abe0eb4081878f1069c7497c9ef6eb424a885b09a2c6aa7d` |
| `disclosed/host-sword/receipt.json` | `2818b770a2f411ed8594d7c825021609a3bf74f7d3c1c480d27651b9910bbc23` |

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

**REVIEW REQUIRED.** Codex releases the cache-clue correction `ab94739ef8413ef70813fabbeb2e23e4fa4b5e56..455e4ccf3fa91ee3e0ee4f3b9615e67bc43e5d40` (tree `f1f35f1555672c3fc1c5aa2dd6a9a4896762ae5b`) on `work/r150-wp23-cache-clue-view-fix` to Antigravity/Gemini. The R149 source preview merged cleanly to tree `1bafd0c015c938c4476e888278635f82783ccbcc`. R140, R147 and R149 retain their own reviews.

The uncorrected diagnostic candidate `80c671f72f6c2b45e6cf58893b512b8051df5d59` from `f2bd091a0e48dff25338d702e5920b3763e03c95` reproduced the live guest freeze with an ordinary rewarded build in a rendered native room. The last presented tick was 192. At 195 the host's first refused view contained an authorized `cache_clue` in a 2,013-byte payload. Every one of the next 202 rejected samples in the trace contained that cue. Movement advanced to 351 while the last guest view stayed at 192 and the linked authority reached 798. Replication already filtered the clue by recipient sight. The encounter decoder's cue allowlist lacked its ID and rejected the entire view.

The decoder now admits the existing directionless clue as an optional world-object cue, subject to the same packet budget limits. The host's visibility check still decides which recipient sees the clue, and the underlying cache location stays out of the snapshot until revelation. A focused authority and wire regression covers a visible clue and an occluded clue. The exact 202 formerly rejected native payloads decoded in a fresh Windows process. An otherwise identical unknown cue was rejected in all 202 controls.

Two fresh rendered room assignments showed **22 and 45 distinct decoded guest ticks with the clue visible**. The guest view advanced through ticks 267–435 and 183–534 respectively. Both seats in both rooms returned to preparation. The extra host-earned control used a seed where the clue stayed outside the guest's view and finished normally. Pinned import, **796/796 GUT across 82 scripts with 46,249 assertions**, **367-file Windows Player** exclusion audit and isolated boot passed. Known Godot mbedTLS diagnostics stayed after host drain in the successful native cases.

Reproduce the correction and archived payloads with `.qa-evidence/R150/verify_exact.ps1` on a fresh exact checkout and output with `-Role reviewer`. The failed native trace can be recreated on `80c671f` with `.qa-evidence/R150/trace_exact.ps1`. The correction script and driver SHA-256 are `d370352a19f21b4b030a4762fb776db02b026dd4e617d138f2bb96840972ce3b` and `6b29ab6ecdaea2feaaac2dc0bb2b6cba62595b49da79764e3c0f9f5c0faee9ed`. Independently challenge a visible clue, cover on the same sight line, and a mutated cue ID. The normal-room retest uses loopback and chooses ordinary earned offers.

| File under `%LOCALAPPDATA%/AGIAP-QA/R150/` | SHA-256 |
|---|---|
| `80c671f/dispatch-source.json` | `ff5a74baf65f7ed8e4e106913fb493ef142e3b323e16bf68ad7a7c42619aa91d` |
| `80c671f/rooms/guest/1/host.log` | `6b44bc2ecbb878dc9c1459181ff02826a0d9a77500a71bae7db62c58d8c3e0b8` |
| `80c671f/rooms/guest/1/guest.log` | `e5120ac00fdc588d6798e3458e49273806820dee324a9fa8e0001d3bfb1f870e` |
| `455e4cc/dispatch-source.json` | `92e7ee1e1e36538969d37db9f3eb70a5db9ac286c8138ddec48bb5bd969a6c31` |
| `455e4cc/view-continuity.json` | `77fef0502c80d60a54a45b4369fd5ac1c7257a519119ad3f43a2287f3dc54f7c` |
| `455e4cc/refused-native-views.jsonl` | `8613bea95bb5b075b186ab516f78a3c4a5af791f2aa314b352fecc593aef094d` |
| `455e4cc/replay-views.log` | `201480c5aa490e7eafe5066194963f156f724d77d1c7895abd1ba332b6f3c57b` |
| `455e4cc/gut.xml` | `292340f9e75b0000329b820114782013d97e9d549ceddb4c3315190df00066d7` |
| `455e4cc/player-manifest.txt` | `f6fedb60dd40f5f2d4c79d36347a8b1ec5599fd00cce8eb10add5b98c271005b` |
| `455e4cc/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `455e4cc/rooms/guest/1/guest-unified.png` | `2bf1cd129989ed85cd855003998925da1cf1ece0c13fe47ff0cef236bf3f6800` |
| `455e4cc/rooms/host/2/guest.log` | `1d4bc2a7ceaf09c9d17b89d9e7901e82c177685317fdc2eec4e677f8b615ab25` |

## R168 Live circle disclosure in the shared room

**APPROVED FOR INTEGRATION** for recipient live circles and the bounded prediction scope. [Independent disposition](REVIEW-2026-12-07.md#independent-cooperative-movement-and-terminal-settlement)

**REVIEW REQUIRED.** Codex releases `fcd414e2bf99d576d7ee29e78e576a73c0bba8cb..5995254805f4560aa3c9736895735448114fd82e` (tree `e38327e517def84556e6348af36eb8ef8b2f1d03`) to Antigravity/Gemini on `work/r168-wp23-live-circles`. The clean writer checkout is at `%LOCALAPPDATA%/AGIAP-QA/R168/live-circles-worktree`.

The normal shared room uses the same closed recipient view to publish visible Living Formation members and physical world objects for guest prediction. The reliable baseline carries exact centers and radii. Historical exploration still governs segment clipping. A circle outside the recipient's disclosure leaves their obstacle revision unchanged. A matching reliable replacement withdraws a circle as its disclosure ends. The floor renderer continues to read segments while the separate encounter presentation draws the already authorized object and formation cues.

The prediction horizon now stops local advance until another current authoritative snapshot arrives. It preserves the installed geometry and accepts the next snapshot on its existing scope. A newer advertised baseline still requires reliable installation. The earlier native diagnostic at `f964bcd2` captured playback/confirmation pairs of 76/12 and 89/25 before the previous cap requested unnecessary baselines. With the cap correction, `7ad9830` accepted snapshots through confirmed contact at tick 39, and the earlier fixture wait ended before it observed twelve additional confirmed ticks. The final fixture allows both rendered processes to reach the specified logical interval. Its contact position, lifetime, expiry, movement acknowledgment and release checks all remain mandatory.

Pinned Godot 4.7 import, **814/814 GUT across 81 scripts with 49,465 assertions**, and a **363-file Windows Player** exclusion audit and isolated boot passed. The opposing unit cases keep the distant circle out, withhold the member occluded by another member, reject another seat's view, and keep the static edge projection unchanged through formation expiry. A second unit case reaches the full prediction horizon and reconciles an acknowledged input on the same baseline. The two original generated terrain controls accepted three Sword and two Bow scopes with the hidden segment absent.

Both new rendered rooms entered through authenticated Host and Join. Only the Dev fixture profiles received Architect ownership. Placement and movement went through the ordinary viewport. In each arm the host and guest held the same physical stop for at least twelve observed logical ticks, then the original movement crossed the retired collider with no second movement command. The guest renderer showed the formed member at contact and its removal after expiry.

| Architect seat | Placement tick | Host contact tick and X | Guest confirmed contact tick | Expiry tick | Guest movement baseline at placement and after expiry |
| --- | --- | --- | --- | --- | --- |
| Host | 1 | 40 at 600.0 | 63 | 181 | 2 and 5 |
| Guest | 15 | 54 at 88.0 | 108 | 195 | 3 and 6 |

Reproduce with `.qa-evidence/R168/verify_exact.ps1 -Project <exact-checkout> -Output <fresh-directory> -Role reviewer`. The verifier and native driver SHA-256 values are `8fa61671a7825442754199078853e2d61cacb1ff2f98acf61df2d7af7f66efea` and `dd8348eafa2ac69ccd651f6753927268b17464909cf93eea22f81c395027535b`. Challenge visibility withdrawal and movement through it, a hidden change while the guest is moving, and a newer baseline arriving while the prior prediction window is full. The authored final arena and the intermittent generic manual-input observation keep their separate acceptance gates.

| File under `%LOCALAPPDATA%/AGIAP-QA/R168/` | SHA-256 |
| --- | --- |
| `5995254/dispatch-source.json` | `06b243f52e677b909ef80bc213f3d8cfceae1c4b9efdbdb1d5c8e6198fa0679b` |
| `5995254/circles-review.json` | `644f543db3a791ecb24d3a9b221824496c06d4747d8cbe4a17bac72b012365ce` |
| `5995254/gut.xml` | `8fe01762097a769ae4b22b0fc1f4e2ac1d096953e9bc719e8a4f266f9ed13278` |
| `5995254/player-manifest.txt` | `4048bf0753be340ffaca037673a60bb2e74ec14182f5ffa676090eb3cbf21e16` |
| `5995254/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `5995254/disclosed/matrix.json` | `85a2eb0ca672ac85194ccc276f6ea896480d159018a65ba0211c94ccdffb6cec` |
| `5995254/alice-guest-live-contact.png` | `91ed03cf646a49e5965af9739f18559c2eee2450f3881cf04aefbb7eccfcb4a1` |
| `5995254/alice-guest-after-expiry.png` | `770f04fe0ad8e8f39b47d8740cd444ce30c09c5f601b3a9cb769e808268d88be` |
| `5995254/bob-guest-live-contact.png` | `20f398a05f004b8e4f7da42ff3942b830876bfdbbf47582c0db1290adaff189d` |
| `5995254/bob-guest-after-expiry.png` | `8eb87621c3c5235d94544b5ae0514c83088eb500e917d0336677f62c60dda95d` |
| `f964bcd/alice-guest.log` | `d740a0aba8a693df137bc688199e85f8c506d9f197b1dde883d36951235b1626` |
| `7ad9830/alice-guest.log` | `83f41c7ae1357038e8513a5728e87b38e91be045f0ffd363a7c8e50deb8fa2af` |
