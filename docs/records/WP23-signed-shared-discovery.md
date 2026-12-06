# WP23 signed cooperative discoveries

**R118 APPROVED FOR INTEGRATION** in its signed shared discovery scope. Fresh Windows role reversal and cold reads reproduced the original recipient and issuer acknowledgement. [Independent disposition](REVIEW-2026-12-06.md#shared-discovery-and-career-evidence)

**R149, R157, R159 and R161 APPROVED FOR INTEGRATION** in their stated currency scopes. The R153 and R156 currency and recipe checks carry forward through R157. [Currency wait and repair](REVIEW-2026-12-06.md#room-currency-deadline-and-partial-repair) · [Cold reconciliation and crash boundaries](REVIEW-2026-12-06.md#original-earned-currency-commit-boundaries)

**Writer handoff.** Codex releases `94aa3b0d8808b946f95d0ab1b75f8c376537e065..0b9f99ba32e07dd236b9538daa42ff8549ec775e` (tree `5382b500feea954ac3b7c7ef7b98b03b67c09de6`) on `work/r118-wp23-shared-discovery` to Antigravity/Gemini or the assigned non-writer. The branch uses the verified R108 opening, the original retained grant bindings, existing discovery predicates and the admitted host's profile. The solo and normal room-to-play consumers retain their independent checkpoints. [WP23](WP23.md) · [M4](../IMPLEMENTATION_PLAN.md#m4) · [Profile transaction](../TDS.md#tds-save)

## Closed tick and original receivers

The host waits after resolving the tick and before publishing it. It atomically records each personal occurrence, signed local application or remote outbox grant, and the authoritative frontier in one SQLite issuer receipt for that run, epoch and tick. The frontier carries the opening digest, authority and progression checkpoints, the adjudicating closed input group and source facts. The same confirmed grant is delivered by the original paired room's existing dispatch path. Each remote receipt applies once and compacts the matching outbox envelope on acknowledgement.

The receipt keeps the exact issuer and mutually distinct retained recipients. Inventory lookup and ordinary earnings stay within the original open profile connection. A refused or unobserved write leaves admission, view and publication fenced. A terminal tick keeps the ordinary activity marker until discovery has settled. The frontier supports evidence of the earned event and recovery of stored awards. WP24 still owns the complete admission suffix, process restart and continuation of the world.

## Writer verification

- Godot 4.7 passed **767/767 GUT with 44,598 assertions** and the **345-file Windows Player** exclusion audit and isolated boot. The atomic ledger test bundles two distinct local discoveries with one guest discovery and confirms one receipt, no partial refusal, exact replay after cold reopen, a conflicting changed group, wrong retained key refusal, and an acknowledgement retried from the same original application.
- In the genuine Spectral Lance eligibility lane, both caster seats hit aligned targets and produced their own Spear discovery. A refused write and committed but unobserved retry held the old visible tick, then published the same adjudication. The control with the settlement boundary absent published the eligibility fact while both profile accounts stayed locked.
- The rendered Windows private-room witness used both Host/Join role assignments. In the first, Bob earned the discovery as guest at tick 10. Alice's outbox showed the original signed award and then a committed acknowledgement. Bob cold-opened with exactly one discovery. In the reversed assignment Bob earned the same discovery as host at tick 10 and kept one credit. Alice remained locked in both cases. The exact cold reader verified the two durable issuer frontiers and clear run markers. The combat setup is a labeled deterministic lane. Native transport used the normal room's established paired grant dispatch. Host teardown retained the known WP06 mbedTLS diagnostic.

## Independent reproduction

Run `.qa-evidence/R118/verify_exact.ps1` with an exact reviewer checkout, a fresh `-Output` and `-Role reviewer`. Challenge duplicate issuance after acknowledgement, competing facts on one tick, a finish with an unobserved write, and an eligible guest absent while the host saves. The individual merge previews overlap the authenticated binding in R117 and the prepublication methods in R113. R119 rehearses the combined source without replacing these gates.

| Evidence under `.qa-evidence/R118/` | SHA-256 |
| --- | --- |
| `verify_exact.ps1` | `e5451e8d94917099f87dbc294ff23c5661910dda257b439d02eea072f883c71f` |
| `verify_shared_discovery.py` | `6ece41f189cf80a0a4a403deb5635a0156a9e4a8fdae0ab8d7d52b1b0c0aec6d` |
| `f1cbca7/dispatch-export.log` | `0b4e57cc674006e5fd9976d79a924fd62708cc50359e59cfc537d21fac802ffd` |
| `0b9f99b/shared-discovery.json` | `9deffa3134654aabce4c40992bb67957bca2697c837464bf0116dfe1895b8fd4` |
| `0b9f99b/peer-pairing.json` | `f38d43fcc00fbb0b6b99dfdb23e5c029b58ba61c2d1ce8341955364875a9fe3c` |
| `0b9f99b/dispatch-source.json` | `d583fd38490d2ea17b4fe698bafe6fb9a1cd185fc8d3ed0ad4110932eef2b397` |
| `0b9f99b/gut.xml` | `0e05f75ac867c9ca1483a5c7c372f4216aa840f6ce3bca15e293fd5a426d4a39` |
| `0b9f99b/gut.log` | `fdd2a2ba2098703d34c3942b53a95132b98d61d0738520b625b89bb8b8870fa1` |
| `0b9f99b/player-audit.log` | `7ae3726917c2eecfba30caf96b309285ba09652945ba439ef4f05fdf0a9cad5d` |
| `0b9f99b/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `0b9f99b/player-identity.json` | `749370ae83bc7ba087d76de9d950ff31fcd889724b0c7d6a7190fc2cff86e062` |
| `0b9f99b/alice-room-host.log` | `66802a10e83c1e7beec6bc94bbc23b88bfd3cb8c7c2c7250b9948683408c3b33` |
| `0b9f99b/alice-cold-host.log` | `76fa93bf355df000a74776324ec1b1491726c8c3840d50c92d52bf7c1c327809` |
| `0b9f99b/alice-host-connected.png` | `32aef47ebdb21be0a710205b29750d18272c53e5ac11df824e2fb3daf619e060` |
| `0b9f99b/alice-room-guest.log` | `5888c526a2b175453d7f14cdc82e1dcfff6e3beccb96827bb14ab02be13fdf44` |
| `0b9f99b/alice-cold-guest.log` | `a07821fd0c7b29938a7c7852b15b31b1c0bcdc553cfa746d99f086b51df539d1` |
| `0b9f99b/alice-guest-connected.png` | `368d97ed13af795e249217089f170cb5b75d9c4cd006f4afe55ae79feab71455` |
| `0b9f99b/bob-room-host.log` | `3318f7547d685cb1a590fe60ca5ac3086eb201bb1069bbe11c0f1a915bf3ffc8` |
| `0b9f99b/bob-cold-host.log` | `34356658c628d14275a2c36a2a5ae6135bbfe0f29a8ece9904ddded3c03bb196` |
| `0b9f99b/bob-host-connected.png` | `4a0cdf310d7408c4370e5b594282fc3b7c96b3b87308716609d40bb224cede07` |
| `0b9f99b/bob-room-guest.log` | `c415b4ede6d077a1245fd27d0d5b19d5fb5768d4b2ab4eb0ef1018e460ae2b86` |
| `0b9f99b/bob-cold-guest.log` | `d6fc387de48ed70a699736f2c41d3b353a6ba72f07f24563ee2b215f481a826b` |
| `0b9f99b/bob-guest-connected.png` | `09f6ed19bc356409d0b4ef0d0260e4cd9059f221a644c748608cb1b256d68b7c` |

## Verification scratch

The first export flagged two untyped numbers in the Dev probe. The typed witness passed the complete exact batch. The stopped attempt's diagnostic is retained above and its storage job contains only disposable temporary data.

Storage job closed 65e3317505ad4ffa872c545291873941 complete

## R149 Reconnect actual earned common currency

**REVIEW REQUIRED.** Codex releases `ab94739ef8413ef70813fabbeb2e23e4fa4b5e56..28740fda8562520d7581bee42e0e625689d650f6` (tree `bbc986d79cd5d466844ae45b33e940a5d7cde7b1`) on `work/r149-wp23-earned-currency-reconnect` to Antigravity/Gemini. The candidate adds a development witness. R147 keeps its separate review. [Original normal room runs](WP21-unified-offensive.md#r147-signed-cooperative-unified-offensive)

The retained host-first room produced two signed common-currency envelopes for the original guest, worth 12 and 3. Before retry, Alice's original issuer store held both envelopes unacknowledged. Bob's store already held both application receipts at generations 6 and 7. The first verifier incorrectly assumed the pending issuer entries meant the recipient had never applied them. Cold reads and the original SQLite records established the actual boundary.

Two fresh native processes opened isolated copies of the original profiles and reconnected through the regular private-room controls, with Bob as host and Alice as guest. Alice confirmed both acknowledgements at generations 19 and 20 and retained the original issue and envelope digests. Bob kept the exact application digests and generations. Both common wallets stayed at 21. The second rendered connection restored the original transport roles and preserved all four exact receipts. Separate cold processes confirmed the same state and both outboxes were empty. The driver verified the originals' hashes again at the end. This evidence covers original award reconciliation through a new room on native loopback. Original-run gameplay resumption retains the WP24 gate.

Pinned import, **795/795 GUT across 82 scripts with 46,233 assertions**, **367-file Windows Player** exclusion audit and isolated boot passed. The known Godot mbedTLS teardown reports appeared after the host drain marker. Reproduce with `.qa-evidence/R149/verify_exact.ps1` from the exact checkout with a fresh output and `-Role reviewer`. It reads the held R147 profiles from job `ccfff560b07c4371be88d8e5ec948f1c` and creates isolated scratch copies. The source remains workstation-local because the test profiles use platform-bound identity custody. The script and driver SHA-256 are `6a8eeb0e490198bbed5ce6e92588bd2916538b7349d80e20f2e50a7d071b180a` and `bcc11ea56673e7911938bfbd026ac8a26b44604f0ea6aa664667c8a16066565b`. Challenge the split between application and acknowledgement under role reversal and repeat the connection.

| File under `%LOCALAPPDATA%/AGIAP-QA/R149/` | SHA-256 |
|---|---|
| `28740fd/dispatch-source.json` | `962217ef7ad00ecd272f49f9551741f34c97e82af87fb668a905d94298d72930` |
| `28740fd/earned-input.json` | `7cadcae2d86b134cadce0c3fc515f47b03839ab76959b5caf097a9da47de92f0` |
| `28740fd/earned-reconnect.json` | `a834d3073141e3b4192117b59eb2b8cfcd86fdec31cc05ebcaf04abbd442b781` |
| `28740fd/gut.xml` | `42e961836117bb672427ba26fa179f159dc37101c41b565f4628024ced0752b9` |
| `28740fd/player-manifest.txt` | `f6fedb60dd40f5f2d4c79d36347a8b1ec5599fd00cce8eb10add5b98c271005b` |
| `28740fd/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `28740fd/reversed/host-connected.png` | `06f3c9c8bec8080cc4bf221365e6e2eb8087ee9c908223f173b025044f54a73e` |
| `28740fd/after-alice.log` | `a9da87de8d01e4a6ac91ba633d9102be3bc371e80b08392fd5b6d0a5ce60662a` |
| `28740fd/after-bob.log` | `c8ccdd3419b787197cd0059552998b09860f2de60f1c2d343045a57f667eb020` |
| `b93df56/before-bob.log` | `f6c63cb52cabb4816fbdf4ccbc38959d799d4767c34dfd6994d570cc9484acf9` |

Initial verification job `4f19c3e6f8544b6d84b697b0d9c4d927` remains held with its cold profile copies.

## R153 Ordinary room currency deadline

**REVIEW REQUIRED.** Codex releases `b34b165946378a121a842b8c62349cc40a3619e4..4cc4f7be582eddffe751fe70677c26ad6ba377b5` (tree `3b09c9bfa2c2a15d2dfa14bfa8069f545e1c9667`) on `work/r153-wp23-room-currency-deadline` to Antigravity/Gemini. R152 retains its separate review. The clean linked checkout is under `%LOCALAPPDATA%/AGIAP-QA/R153/room-currency-deadline-worktree`. Preserve the branch and evidence through disposition.

Both native processes opened and played an ordinary authenticated room. A temporary SQLite trigger refused the issuer receipt while keeping the real monotonic clock and ordinary combat earnings. With Alice hosting, the local award was still pending when the host held tick 111 at 5,008,620 µs. The guest's six common had already settled. Alice saw her own pending six, and play resumed through tick 120 after repair. With Bob hosting, guest-grant issuance held tick 220 at 5,008,952 µs. The guest saw its own pending nine with zero applied and caught up from view 219 to 234 when the host resumed through tick 235. Each peer saw only its own pending amount. The signed guest application and issuer acknowledgement matched the original award after cold reopen. The local award also survived cold reopen.

The development baseline `960a3c26f1fd5a22da87f96e91b7b89f9895b5fc` held gameplay without explaining the pause on the guest. The candidate sends an authenticated reliable wait notice bound to the run, epoch and tick. It does not change the guest's balance or accepted frontier. A newer public view releases it. The wire test covers a wrong run, the wrong transport lane, out-of-range ticks and malformed or non-whole quantities. Challenge stale delivery and replay independently, repeat a receipt refusal across the real deadline and verify privacy on both profiles.

The pinned Windows checks passed **799/799 GUT across 82 scripts and 46,570 assertions**, the **369-file Player** exclusion audit and isolated boot. The guest continuity regression decoded 202 valid views, rejected 202 malformed controls and observed 17 live accepted clue views in its successful approach. The same executable passed the seven terminal settlement controls. The baseline verifier initially treated its own intentional SQLite error as unexpected. The injected failure log and job `f26d10481e454f15a3c553449d20ae9e` remain held. Exact successful native inputs and logs are separate.

Reproduce from the handoff revision on `dev` using `.qa-evidence/R153/verify_exact.ps1 -Project <exact-checkout> -Output <fresh-evidence-path> -Role reviewer`. The local script and driver hashes are `d0326a049f863c8b5cde0b8c83e4b2989ddea08647da14c27804e7a5f04fb96f` and `ba9b26b28155f4ece499da886ca01f865553e778f1e30be459e9e89c8783ffb4`.

| File under `%LOCALAPPDATA%/AGIAP-QA/R153/` | SHA-256 |
|---|---|
| `4cc4f7b/dispatch-source.json` | `030d8d35ab4604e7e11aa9c8c28fc70810f54d33de7a0d6b8583f7e17c5204f7` |
| `4cc4f7b/ordinary-room-currency-deadline.json` | `0d75a56dc0d182ff15ac77c6182ba61a3c4787adf1852e9e3c20e6fb4ae81ab5` |
| `4cc4f7b/gut.xml` | `ad0c68e70746f6b6e124c7b2f2563a710c5875496cbbf8496998f695cc1826e9` |
| `4cc4f7b/player-manifest.txt` | `5af1f02f013b48b9504e7c261aa2a5ec3f6166842dbf0a4cf77846eb0d537aba` |
| `4cc4f7b/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `4cc4f7b/deadline/alice/host-held.png` | `c578848464d762693d731671f9030f318a52f6a37dc3be237978dba524715ce0` |
| `4cc4f7b/deadline/bob/guest-held.png` | `a6f2247b9ee4ec682583c4f0395769a0c724cfe1219a81eb5bf75f939eadec21` |
| `4cc4f7b/deadline/bob/guest-cold.log` | `21d8dd0f36aba2b7a43084e0a3bd73c7a928383f404e8587920db8681d6d43be` |
| `4cc4f7b/composition-view-continuity.json` | `5e834367068b545f91b1d443007b08795a2ee3c4443a44e3dd692d82992ec134` |
| `4cc4f7b/terminal-victory.json` | `1a69a21645c12b082e364731298bc8c26e66036f57f449a86fad9687fed7ad5b` |
| `960a3c2/deadline/alice/host.log` | `0a09951aad39295bbcad82a0b82340452db177d27b4ba4e75693a915863a841b` |

## R156 Currency and personal recipe compatibility

**REVIEW REQUIRED.** Codex releases `b7973b0093407ec93d6db9b9e18b4561bcab5994` (tree `0f8b793d1a831d86ccaf71f95d1098ec6d457596`) on `work/r156-m4-currency-and-recipes` to Antigravity/Gemini. The exact parents are R155 `6da63fa7451d6de342a70bb857be46bda6ddf96b` and R153 `4cc4f7be582eddffe751fe70677c26ad6ba377b5`. The merge matches the conflict-free tree preview. The linked checkout is `%LOCALAPPDATA%/AGIAP-QA/R156/currency-and-recipes-worktree`. Both parents retain their separate review gates.

The same Windows Dev export passed four independently opened native rooms. The local receipt hold was observed at 5,014,645 µs, with public tick 175 held and play recorded at 186 after repair. The guest issuer hold was observed at 5,012,828 µs, with public tick 279 held and play recorded at 289 after repair. Both receipts retained six common, and the guest envelope retained its original application and issuer acknowledgement. The other two rooms repeated personal recipe application in both selector roles and cold-verified the exact receipt, observer privacy and guest acknowledgement. These are separate fault and choice scenarios on the same binary. The overlapping-repair display case has its own [R157 scope](#r157-pending-currency-after-partial-issuer-repair).

Pinned import, **801/801 GUT across 82 scripts with 46,738 assertions**, the **369-file Windows Player** audit and isolated boot passed. The first Player invocation stopped at its inventory guard because the verifier expected 800 tests. The composed suite also includes the R153 wire case. The corrected inventory was checked against the retained JUnit before exporting and booting the Player. Reproduce with workstation-local `.qa-evidence/R156/verify_exact.ps1 -Project <exact-checkout> -Output <fresh-evidence-path> -Role reviewer`, SHA-256 `a750d655f8ee1aefbb155ba88bc22c4800f6b210e302cb05654df06c468d3e97`.

| File under `%LOCALAPPDATA%/AGIAP-QA/R156/b7973b0/` | SHA-256 |
|---|---|
| `dispatch-source.json` | `f778a62ef53d3bb0778b5b15bff056cd8b6c432e19a106581280a7e434ff882e` |
| `ordinary-room-currency-deadline.json` | `541b8d80cbbee5b144fd79c1550e39905eace8e3a39fbf0135fcb69252646dab` |
| `signed-room-recipes.json` | `85b00b73ddbd809a925a2782f72812fc1ec983688b0a96dc9bea66ad161fef31` |
| `gut.xml` | `677fd472ab2f59e17db7f344238d47f66c15e2a9cbd7bfb6dcaff6dbb5f573dd` |
| `player-manifest.txt` | `5af1f02f013b48b9504e7c261aa2a5ec3f6166842dbf0a4cf77846eb0d537aba` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `deadline/alice/host-held.png` | `4bd5408d30be5d6250ffa3efef83d995b5c0f51ffdec1bf717f3777d3f832a42` |
| `deadline/bob/guest-held.png` | `162446b3d1231cf82132b3c67b743e8c68d54aef3a2dd603b84d21bc55a350c1` |

The superseded Player inventory invocation finished before export and left only an empty temporary directory. The complete suite XML and corrected export remain above.

Storage job closed 6e71ff3c576f4c38816fb83a86898a1c complete

## R157 Pending currency after partial issuer repair

**REVIEW REQUIRED.** Codex releases `b7973b0093407ec93d6db9b9e18b4561bcab5994..71d4155398f436b7823066a3275716c511e7a715` (tree `d1c95aa27f3c0b19bb565ccd2caf746fa795c083`) on `work/r157-wp23-partial-currency-repair` to Antigravity/Gemini. The linked checkout is `%LOCALAPPDATA%/AGIAP-QA/R157/partial-currency-repair-worktree`. The R156 parents retain their independent dispositions.

Baseline `4e58b2bae096aa4b8f19d5a44a16d32222dbbda1` reproduced the stale notice in an ordinary authenticated room with both receipt writes refused. The room held tick 177 at 5,024,296 µs. Repairing guest issuance committed and acknowledged the guest's original six common while the host's local receipt remained unconfirmed. The guest's balance became six, and its held frame still displayed six pending. The correction reliably sends an updated notice when the recipient's amount changes and retains the same held public frontier. An unchanged notice requires no repeat transmission. The baseline witness remains in `4e58b2b/partial-currency-repair.json` under `%LOCALAPPDATA%/AGIAP-QA/R157/`, SHA-256 `9e69c5f0bac36de1455696e714e56a463ac86cb92e2a42c0cc0fb1853d7538bb`.

In the corrected native room, the host held tick 86 at 5,014,221 µs. The guest received its original three common and acknowledged the grant while its public view stayed on tick 84. Its pending line cleared, and the storage message remained visible. The host then repaired its own receipt and both views resumed from the original authority. Both receipts survived cold reopen. The same export passed individual host and guest refusal at 5,023,053 and 5,025,789 µs, and signed personal recipe verification in both selector roles.

The individual-refusal witness now waits for a healthy guest tracker to settle during a host-only refusal. Its verifier checks each cold application separately. The guest-refusal run preserved the original six-common application and a separate later application for three common, which accounted for its nine-common cold balance. The earlier verifier treated the entire cold balance as the first award. Original paired profiles and the earlier controls stay held, including job `d90e6bb1d60e4716964e1d8f54daca2b` used for the exact cold ledger read. The currency witness exercises movement and the held frontier. The broader room fixture retains its separate manual-input control.

Pinned import, **801/801 GUT across 82 scripts with 46,738 assertions**, the **369-file Windows Player** audit and isolated boot passed. Reproduce with workstation-local `.qa-evidence/R157/verify_exact.ps1 -Project <exact-checkout> -Output <fresh-evidence-path> -Role reviewer`. Use `-Mode baseline` with the exact baseline above to reproduce the stale amount. The exact script, split-repair driver and individual-deadline driver SHA-256 are `04eb1f23942d58f21d0294ae53c80ea5501eb9cf8544e5ec391240d1da93bcf4`, `00ea1c41c7b5776149f014a8ba711bb17cbb10414fbf273cf8e8372dc79a29de` and `93692c61812796cced37bd130f651eaa59841b9afaf738e1dc784ec3a4262d3f`. Challenge same-tick notice replacement while the room is held and replay the original cold application after later ordinary earnings.

| File under `%LOCALAPPDATA%/AGIAP-QA/R157/71d4155/` | SHA-256 |
|---|---|
| `dispatch-source.json` | `f573e8dd4cb49e59c846348a0f55f176703d241ae8f000fb67786a61051da285` |
| `partial-currency-repair.json` | `04e111abb68fc9f1885e6d4c6d5cd4b56d521bc917a78c3247199f9b540ab96b` |
| `ordinary-room-currency-deadline.json` | `5e7c589623d5e6c515f0bb9b2d19c4903bec9d4d625746339617d93605b77564` |
| `signed-room-recipes.json` | `d209bc3725c946123be62efe4e95535841ebb0675d5c3bc60cae19e6cc595bb8` |
| `guest-before-partial.png` | `6d29c29a5f627c10a91fb8db055fa2166ad9f3f0ea96f3b7c63eafa49838541b` |
| `guest-after-partial.png` | `6c0d0e10c2dc10a47e8ce40522f9c4324616ac7566121c520229d56c4dcd5194` |
| `guest-cold.log` | `0e5576ffaf96969830af1ca2292e7588bbfe018e08a292e8423f67ea598b57e1` |
| `gut.xml` | `1fcddfa7b9bb6ee9adf96e9ca1ce772a1bc51d97436f9b02ad2a458be7100859` |
| `player-manifest.txt` | `5af1f02f013b48b9504e7c261aa2a5ec3f6166842dbf0a4cf77846eb0d537aba` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |

## R159 Original earned guest application interrupted at COMMIT

**REVIEW REQUIRED.** Codex releases `71d4155398f436b7823066a3275716c511e7a715..21992eed85f15ce035fef2a451f72371ce8b395e` (tree `0527e91e6899e6f6de8da4c2e5cb610d94de1997`) on `work/r159-wp23-guest-commit-crash` to Antigravity/Gemini. The linked checkout is `%LOCALAPPDATA%/AGIAP-QA/R159/guest-commit-crash-worktree`. This adds Dev-only witnesses. Production and GUT inputs are byte-identical to R157, whose 801/801 GUT, Windows Player audit and boot apply to those inputs. R157 retains independent review. WP24 retains live-run recovery.

Two fresh authenticated rooms earned six common for Bob from ordinary combat while Alice hosted. The fixture froze Bob's disposable process either immediately before the actual recipient SQLite COMMIT or immediately after it returned successfully. The driver terminated only that process. In both arms Alice cold-reopened with the original signed envelope still queued and its acknowledgement absent. The host had ended the original room through its normal controls.

Before COMMIT, Bob reopened at zero with no application receipt. Hosting the next private room let Alice deliver the original envelope as a guest. Bob then had six common at application generation 7. After COMMIT, Bob already had six and the application at generation 5 before reconnect. The reversed connection retained that exact receipt and generation. Alice recorded the original acknowledgements at generation 11 in both arms. A third room restored the original transport roles and separate cold processes confirmed unchanged balances and exact receipt digests for both profiles. The two post-COMMIT Bob readbacks matched byte for byte.

Reproduce both process terminations, role reversals and cold readbacks with workstation-local `.qa-evidence/R159/verify_exact.ps1 -Project <exact-checkout> -Output <fresh-evidence-path> -Role reviewer`. The script and driver hashes are `41c6e71aac5cde63941bcac6f931b02572f906baba47346706f0b9e6759c9e80` and `acf72f3c74d4ceabffaed289d77faeba03077a5e8bd23c3575599e63861bf749`. Challenge the wallet and application receipt before reconnect, then verify that termination at either boundary preserves the original issuer's entitlement and acknowledgement identity.

| File under `%LOCALAPPDATA%/AGIAP-QA/R159/21992ee/` | SHA-256 |
|---|---|
| `dispatch-source.json` | `ede4ce5f2fd100b5f7acee7036d814e5e471f797541b43b757255e1b6e4f095f` |
| `guest-commit-crash.json` | `6081d830d03d6a280c5ee8e2f172562683e685712fcab02737631ee8e74b4f12` |
| `before/crash/issuer-before-reconnect.png` | `d3d7f9424ef00c60c743a3953174bbb28b69325491b9fd1a7bc992a4966cf739` |
| `before/reversed/host-connected.png` | `66d1c3508fe911fd1134a182c45e363ca99d5210189fd9100de59b32bf2fb765` |
| `after/reversed/host-connected.png` | `133ca786aea92d7333da29e8c3d9c1a70865149ae3bcec482639d18b92c83e40` |
| `before/before-bob.log` | `b2e4479d3ff52699d18fcbef443c195efa4819426dfb5f92a0d17f188b8b8d49` |
| `after/before-bob.log`, `after/after-bob.log` | `16f7ee49542de1cb72d591a1d781850e97f36d29e03a7921012214722e4393d0` |

## R161 Original earned guest issuance interrupted at COMMIT

**REVIEW REQUIRED.** Codex hands `71d4155398f436b7823066a3275716c511e7a715..de10c9e47ff258126e80a6500e850c67206c7fbb` (tree `acbb4b83a326b60aa4c93bfd30f850afb52d10e3`) to Antigravity/Gemini. The clean `work/r161-wp23-issuer-commit-crash` checkout is under `%LOCALAPPDATA%/AGIAP-QA/R161/issuer-commit-crash-worktree`. The six added development fixture files leave production, Player and GUT inputs byte-identical to R157. The pinned Windows Dev export passed source and output checks. [WP23](../IMPLEMENTATION_PLAN.md#wp23) · [Storage acceptance](../QAS.md#qas-recovery)

Ordinary starter combat earned a six-common guest batch in two fresh authenticated rooms. The disposable host paused inside the production SQLite write immediately before COMMIT or after COMMIT returned successfully, before its caller could publish the signed grant. The verifier terminated that process only. Both rendered guests saw the connection loss and returned to preparation through the normal control. Both issuer profiles retained the interrupted ordinary-session marker on cold reopen and through subsequent private-room connections.

Before COMMIT, cold reopen verified no issuer receipt, source/value claims or queued envelope. The recipient stayed at zero through both later rooms. After COMMIT, cold reopen verified the exact issuer receipt at generation 6, matching claims and the original queued envelope. The recipient still had zero before reconnect. With Bob hosting the next room, Alice delivered the original envelope from her outbox. Bob applied six common at generation 7 and Alice acknowledged at generation 9. A third connection restored the original roles and both independent cold readbacks matched the prior receipts, wallet balances and generations. This isolates durable issuance and redelivery. WP24 retains the separate live-run recovery cases.

Reproduce with workstation-local `.qa-evidence/R161/verify_exact.ps1 -Project <exact-checkout> -Output <fresh-evidence-path> -Role reviewer`. Wrapper and driver SHA-256 are `ae6119ffce5d6a0c14830ee60aa42729fb5e3fdbffb4a606beb413d8d7fb2506` and `90eac31e3708039088e1829e9caff4f0ea197daa9a983da69c669d580bbc584c`. Challenge the issuer's original outbox body and evidence of source-claim presence or absence before any reconnection. Cold reopen again after the repeated delivery to check the durable generations. The runner permits the previously scoped Godot mutex diagnostic only after the reconnect host starts its normal transport drain.

| Evidence under `%LOCALAPPDATA%/AGIAP-QA/R161/de10c9e/` | SHA-256 |
|---|---|
| `dispatch-source.json` | `de79c155f7fad36dcc5bb6870bb430e9aa89c9628abd6f49957a63d6df49cf1c` |
| `issuer-commit-crash.json` | `0122afb831f575791550c9176c3eeda322ffb19c989924330385fb8ae5268cd4` |
| `before/crash/issuer-disconnected.png` | `639baaf873cb3cb1fbe3b77837289ca29b1146d0631cb218ae3e79dd9f1b8471` |
| `after/crash/issuer-disconnected.png` | `adb0cb3af6c97364d000ec74053c485358eaa9fd55653ddc659935bf3e25f2ef` |
| `after/before-reconnect-alice.log` | `41976a0fb32c0bb759ab9a570936ae0fdfdb5ddfbb6eb8e3ce89369a4132f7de` |
| `after/after-repeat-alice.log` | `011ba32270830548ea0a3e643211ae3cfabded26343c462b4dd14378fc6cb822` |
| `after/after-repeat-bob.log` | `00ffcfed0377994fa376b66078aeef230cb014c80e91d3ae8daee5ebd383891b` |

The `be172f0` draft export caught an inferred balance type before launching a profile. The original diagnostic is retained in `%LOCALAPPDATA%/AGIAP-QA/R161/be172f0/dispatch-export.log`, SHA-256 `470ec2a06b28d5204018653a2ac4b52ae58dc2df12c821af66617e68c0ea022f`. The failed export job contains only empty temporary directories after its owner exited.

Storage job closed f553ec0dc8d14b24977a4a01ce9b0177 complete

## R170 Integration of the original two-award reconnect witness

**INTEGRATED** on `dev` at `caebc82f2624d10fee1831c35cb4445c0bcea8e6`. Codex verified `77219e5fc8c76f1ea08415f52fc6d1e00594818d..19c44948dcecdd02428f8c54f308e28cbe4244c5` (tree `e39fd0ae7bfb78bac1af756e47b8d36698cd8374`). The three Dev fixture files match the approved R149 source. Native import and the exact Windows Dev replay passed against the room with R169 integrated. The [R169 GUT and Player audit](DEV-INTEGRATION-R169.md) apply to these identical GUT, production and Player export inputs. [Independent R149 disposition](REVIEW-2026-12-06.md#original-earned-currency-commit-boundaries)

The two original guest applications worth twelve and three were already recorded before reconnect. Both later room role assignments preserved the original application generations and confirmed the original issuer acknowledgements at generations 19 and 20. Both cold wallets stayed at 21. The new result is byte-identical to the independent R149 result. Separate copies protected the retained source profiles and the verifier rechecked their hashes after exercise.

Reproduce with `.qa-evidence/R170/verify_exact.ps1 -Project <exact-checkout> -Output <fresh-directory> -Role reviewer`. Its SHA-256 is `cc3e09671374deb2d14258646507beca3815c7880c24773d215c6939c9917a22`. The replay uses the protected job `ccfff560b07c4371be88d8e5ec948f1c` and the original R147 host-seeded receipt inputs documented above.

| File under `%LOCALAPPDATA%/AGIAP-QA/R170/19c4494/` | SHA-256 |
| --- | --- |
| `dispatch-source.json` | `1ad718ff426488440b36d8901a950a7feb67d18f72294b623c549fe6c86c1500` |
| `earned-input.json` | `094cabe6b7223e9da27b6b21d62d847e830cc4cd7c383d5541765c9a854b5a1b` |
| `earned-reconnect.json` | `a834d3073141e3b4192117b59eb2b8cfcd86fdec31cc05ebcaf04abbd442b781` |
| `after-alice.log` | `a9da87de8d01e4a6ac91ba633d9102be3bc371e80b08392fd5b6d0a5ce60662a` |
| `after-bob.log` | `c8ccdd3419b787197cd0059552998b09860f2de60f1c2d343045a57f667eb020` |

The branch and integrated merge retain the source. The regeneration cache is the only ignored checkout artifact. The separate output directory retains the replay evidence.

Storage worktree closed 19c44948dcecdd02428f8c54f308e28cbe4244c5 C:\Users\Thirth try\AppData\Local\AGIAP-QA\R170\earned-reconnect-worktree

The managed checkout retired after its cache inventory moved into disposable job `8cde64abce4a4190beb194ea1f1f52f3` and the normal Git removal check passed. The separate inventory `retirement-cache-manifest.json` has SHA-256 `d760f088435309dcdea89d31a27d39a6d419b6af74a85e9788895bec9bb44859`. The measured free-space increase on C was 24,580,096 bytes.
