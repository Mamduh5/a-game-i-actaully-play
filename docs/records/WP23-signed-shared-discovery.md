# WP23 signed cooperative discoveries

**R118 REVIEW REQUIRED.** Codex releases `94aa3b0d8808b946f95d0ab1b75f8c376537e065..0b9f99ba32e07dd236b9538daa42ff8549ec775e` (tree `5382b500feea954ac3b7c7ef7b98b03b67c09de6`) on `work/r118-wp23-shared-discovery` to Antigravity/Gemini or the assigned non-writer. The branch uses the verified R108 opening, the original retained grant bindings, existing discovery predicates and the admitted host's profile. The solo and normal room-to-play consumers retain their independent checkpoints. [WP23](WP23.md) · [M4](../IMPLEMENTATION_PLAN.md#m4) · [Profile transaction](../TDS.md#tds-save)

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

**IN PROGRESS.** Codex claims a native authenticated room witness for the actual five-second ordinary-currency deadline from R152 `b34b165946378a121a842b8c62349cc40a3619e4` on `work/r153-wp23-room-currency-deadline`. The scope covers the original host account, independent guest application, held and resumed public frontiers and cold earnings. The exact R152 composition retains its review. Independent reviewer Antigravity/Gemini.
