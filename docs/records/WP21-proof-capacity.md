# WP21 bounded solo discovery proof capacity

**Independent disposition.** R142 requires correction for `WP21-R142-F1`. R143 and R152 carry the same solo publication gate and require the corrected composition witness. [Finding and evidence](REVIEW-2026-12-06.md#late-solo-discoveries)

R182 is **REVIEW REQUIRED** for the R162 correction on the current WP23 terminal composition. Both original proof formats, the long Spear and unlearned routes, and the cooperative terminal and payout cases passed on the resulting source. [R182 handoff](WP21-solo-terminal-composition.md)

## R162 Late solo settlement correction

**REVIEW REQUIRED.** Codex releases `71d4155398f436b7823066a3275716c511e7a715..bd77134a772e30364ac66a39939a30feaf9b84d7` (tree `4faf99edf711401877e850d628939b659b0ce4ff`) to Antigravity/Gemini for `WP21-R142-F1`. The candidate is on `work/r162-wp21-late-solo-settlement` in `%LOCALAPPDATA%/AGIAP-QA/R162/solo-settlement-worktree`. Review covers the recorder, local discovery and recipe transaction, the immutable occurrence extension to the SQLite receipt request, and their targeted tests. R157 supplies the recipe and terminal consumers. The older candidates and independent findings remain in the queue.

Within the replay budgets, existing proof formats and deterministic replays still apply. At capacity, the trusted solo authority records the adjudicated facts, original opening, exact cut and resolved witness in the same transaction as the one-time claims. A tagged immutable request retains up to 64 KiB of occurrence bytes and counts them against the existing mutation budget. Cold readback checks the original opening, operation and personal claims. It can read the occurrence after a later transaction advances the projected run frontier. Backup validation reads the new request and the existing request formats under the same receipt chain and schema.

Pinned Windows import passed. GUT passed **803/803 tests across 82 scripts with 46,899 assertions** and the **369-file Windows Player** passed exclusion audit and isolated boot. The capacity regression supplies consecutive idle observations to the recorder through tick 180,000, then supplies one resolved discovery, an eligible recipe and the production victory mutation at tick 180,001. The first write refusal preserves the earlier cut. The hidden COMMIT response keeps settlement private until exact lookup confirms the original request. Cold readback retains both claims and the victory payout, orderly exit clears the interruption marker, and backup validation still finds the historical occurrence after the frontier advances. A separate case uses the actual legal recipe selection and close path after forcing the replay byte budget to fill. The before-capacity recipe and discovery cases retain exact replay. The late-tick case is a controlled settlement witness.

The ordinary native Spear route recorded 1,179,776 uncompressed input bytes by tick 5,777 and committed the tick-5,840 discovery with a 34,264-byte replay. Cold replay matched the original fact. The 21-common wallet earned the remaining three in another normal run, paid 24 through Equipment, and reopened with Spear owned. Both original proof formats matched their previous cold results. All seven native terminal settlement cases matched the retained R143 receipt byte for byte. Both signed room recipe assignments preserved recipient-only verification on the same Windows Dev export. The guest award retained its issuer acknowledgement on cold readback.

Reproduce using `.qa-evidence/R162/verify_exact.ps1 -Project <exact-checkout> -Output <fresh-directory> -Role reviewer`. The script SHA-256 is `0dfeb5f2c0a57f4edbe1649393182b3f0d87b86412d03050449ad83d72088d39`. Challenge another eligible award after capacity, a mismatched receipt or opening, lost COMMIT acknowledgement and a combined terminal award. The planned composed native terminal publication, full recovery and package exits keep their own gates.

| File under `%LOCALAPPDATA%/AGIAP-QA/R162/bd77134/` | SHA-256 |
|---|---|
| `dispatch-source.json` | `0fe1e97262b97265666c3f34e82f984aae03e0319bad58992f38deae65b94aaf` |
| `gut.xml` | `5c0505707143f3e1ad0677f3bf267cefd31e06e3a8391e2068f53852e3a518d7` |
| `long-discovery.json` | `6f18754070f4c4f2ad2028c94aab1dfd8019e620380b83a02d063562c5e9aee0` |
| `original-proof-formats.json` | `04f1386b81fcda5fcc22ebac0a570bd4cdd2120ebc0f452f72f56e08504bcc8b` |
| `terminal-victory.json` | `1a69a21645c12b082e364731298bc8c26e66036f57f449a86fad9687ed7ad5b` |
| `signed-room-recipes.json` | `bc23b0c65b8486e7cc90ddc2cf85df2c141650076d1067e98df3ac8c89a780f4` |
| `player-manifest.txt` | `5af1f02f013b48b9504e7c261aa2a5ec3f6166842dbf0a4cf77846eb0d537aba` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |

## R142 Compressed replay candidate

**R142 REVIEW REQUIRED.** Codex releases `3e4dbeb9c68ae8c6532fd441768a84bb4c8b186f..d265845ae61d97a3ce425608dc23237c463e0c6b` (tree `cbefb76f7d2e5acd0dc628e8077348e18de8fe6b`) on `work/r142-wp21-proof-capacity` to Antigravity/Gemini. R113 is the exact base and retains its independent gate.

The uncorrected native control `7f05b2e4412eac58b9f24085ec912ad2382bdfd5` sent ordinary viewport movement inputs in the Ancient Worldtree room. It retained 1,179,776 uncompressed bytes by tick 5,777, then held the Spear discovery at tick 5,868 because the old proof had exceeded the profile mutation budget. The encounter had no simulation fault. The profile and original refusal are retained.

The recorder now seals lossless Zstandard blocks of at most 256 KiB uncompressed each. The proof still fits the existing 1 MiB profile mutation, and the reader validates the declared block sizes and the 64 MiB total expansion budget. It unfolds one input block at a time, admitting each accepted command and reward through the original replay path and comparing the original witness. Compact format three captures the published boundary and format four captures the resolved boundary. Short proofs retain formats one and two. The recorder still fails closed when the retained proof falls outside its byte, tick or command limits.

The corrected Windows Dev run retained the same raw input byte count and posted one personal Spear discovery at tick 5,868 in **34,264 bytes**. A separate process replayed the exact witness and discovery. The rendered normal shop bought and equipped Spear for 24 common currency, and a third process reopened with 15 common and Spear owned. An unlearned long run stored its closed proof in **33,116 bytes**, replayed through tick 6,122 and kept Spear undiscovered. Separately exported original builds issued format-one and format-two proofs. Both original cold receipts matched their reads on this candidate.

Pinned Windows import, **768/768 GUT with 44,827 assertions**, the **343-file Windows Player** exclusion audit and isolated boot passed. The capacity stress case serializes one representative accepted command per tick through the 90,000-tick Collapse boundary and checks the restored block boundaries and exact sequence IDs above 2^53. The native route verifies the first six thousand real simulation ticks. Cooperative restart and authored full-run qualification retain their gates.

Reproduce with `.qa-evidence/R142/verify_exact.ps1`, the exact candidate and fresh output using `-Role reviewer`. The script and driver SHA-256 are `d967b2862517905d1d1456934cc3aceca512013ea633e6f659ed34e11774c267` and `04661490ebf87a76f6316f9a6293ecc4d2a2069f483a040fa5429f2aab38c0fe`. For the clean negative use the exact control and `baseline` mode. Challenge a corrupted block, a duplicate or omitted tick across blocks, and a held SQLite write after storing a compact proof. The first negative fixture tried to read a hidden view, and the first legacy compatibility invocation had a transposed commit in its expected stamp. Both diagnostics were corrected and the exact cases reran.

| File under `%LOCALAPPDATA%/AGIAP-QA/R142/` | SHA-256 |
|---|---|
| `7f05b2e/long-discovery.json` | `a1d71913da2e09724a6d7f74c6526df02c9474cacb9966a424466a81f66069b2` |
| `7f05b2e/long-prefix/held-profile.db` | `c218cdafab336e0ed201ac25ad7495be112c4aed3612c114931a91d947156f0e` |
| `8a33319/long-prefix/live.log` | `574c3aecec6d0e8896dd31e95668ead4bb7dd985f464c797adba8f8d6830ce89` |
| `8a33319/long-prefix/held-profile.db` | `e338834a7023d7cf619a2b4183597faee624ab781362171ebd9280bc156eb802` |
| `d265845/dispatch-source.json` | `16dd3c05e1137ed86e1fbcaec009af323b531dde2dc0a5e4689d22205e2caccf` |
| `d265845/long-discovery.json` | `80db8b435a211fbb35a5f197a43f8f931ef8855c685d7ac33c15eae1259d3d95` |
| `d265845/long-closed-proof.json` | `9b53f0221535778d45caa0fd5e403cfc3f2fe0254aa463182b73eee0f2ac7a1b` |
| `d265845/original-proof-formats.json` | `90be25344b3bf1c2d92035de2c40c429fe0e2851827d8cd85fde75a458296dc1` |
| `d265845/long-prefix/spear-equipment.png` | `6ffb96af707fa3b24f9b684301681664b37063a1739f4d837871086843b9e5d3` |
| `d265845/gut.xml` | `3f509162098b7be217e170f752f9976527686e4f97a2fe25e4f290fdadc43606` |
| `d265845/player-manifest.txt` | `465cda2c6370bd9598ce39d7a86638d6c5c19b2e34e3180609228074b448c43c` |
| `d265845/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |

Storage job closed 5514e9510f8d4b67bbd210e935071743 complete

Storage job closed 45bee7f94b0c4457adf585431baf6fff complete

The sealed cleanup removed only the two stopped R142 jobs after preserving their diagnostics. Free space on C: rose by 57,344 bytes. The receipt is `%LOCALAPPDATA%/AGIP-Storage/cleanup-21fb06a8066648bb9f9d5437c37c8c3e.json`.

## R143 Compatibility with terminal settlement

**R143 REVIEW REQUIRED.** Codex releases `b8e28553d8fc65c6efc7f36defe9950b92881271..24ae8a3ce8dfde7d168e28fcd13f4eb35edaa5cd` (tree `6bce5cb3ec16acb05b9fdf00a59ce37a8f10dff4`) on `work/r143-m4-terminal-proof` to Antigravity/Gemini. The R142 source change and Dev probe are applied over exact R123. The only source conflict was in the replay callback. The composition keeps R123's terminal mutation parameter and R142's recognition of both resolved proof formats. Both inputs retain their independent review gates.

The normal solo rehearsal repeated the long-prefix discovery at tick 5,868 in a **34,264-byte** proof from its own play, then cold-replayed, bought, equipped and cold-reopened Spear. On the same Windows Dev build, all seven R120/R121 controlled terminal cases passed. Killing the host before the combined commit kept the original seven common and neither entitlement. Killing it after the commit or reaching the clean close recorded the victory and personal discovery together at tick 90,602, retained the guest's 170-common and five-rare delivery and reported the correct cold interruption marker. The ordinary defeat control kept its original seven common and no victory payout.

Pinned import, **783/783 GUT across 81 scripts with 45,140 assertions**, the **359-file Windows Player** exclusion audit and isolated boot passed. Reproduce with `.qa-evidence/R143/verify_exact.ps1` on the exact candidate and a fresh output directory with `-Role reviewer`. The script and adapted terminal driver SHA-256 are `44a90a8eae2b0e8c9f9611e430e106efcd7fcc59599639777a211505980e6060` and `40705a3a010c4d37172bfeb6d29462393a3f5ddf1ba962b511f187bd68bba509`. The terminal driver uses the R120 controls with a direct executable and explicit Godot log path. Challenge exact replay against the terminal-aware callback, where a discovery is held after the terminal mutation is drafted. Authored Creator play and M4 recovery retain their gates.

| File under `%LOCALAPPDATA%/AGIAP-QA/R143/24ae8a3/` | SHA-256 |
|---|---|
| `dispatch-source.json` | `2e7dfb5c0e6577312111ae58e5c6184fbf85f1e4a5fd8182cd1f1292895c6e5c` |
| `long-discovery.json` | `a272f3627bac835ba28854e8ca603b1e1cf816007b1f98478f918d78e4536f44` |
| `terminal-victory.json` | `1a69a21645c12b082e364731298bc8c26e66036f57f449a86fad9687fed7ad5b` |
| `combined-after-reader.log` | `e6291d8e5f98a00a7d08427b7669a3f4fde6f455a9b40e2e785d30cec24daea8` |
| `gut.xml` | `095f72cf5e0f11b8af2736b25390bf7170fcd1092861104c0accbbd2c25a501c` |
| `player-manifest.txt` | `18994c7b21fd576b52be0a039b5a3bb699376a37379485aceb9fd3af99711318` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |

## R152 M4 room and proof compatibility

**REVIEW REQUIRED.** Codex releases `44f5da936f554fb8e3b3075587c33b83d95a1620..b34b165946378a121a842b8c62349cc40a3619e4` (tree `96302def1d19f17b00abd51a6c806fbf432ed71c`) on `work/r152-m4-room-proof-composition` to Antigravity/Gemini. Merge `1c4d4998d2424e66c8300d1b74562c370e25b552` combined exact R151 `44f5da9`, R143 `24ae8a3` and R149 `28740fd` without conflicts. The two follow-up commits update the long-replay pilot for the new starter population and count only the eliminations that earned currency. The underlying package candidates retain their independent gates.

The same Windows Dev build passed these consumers.

- An ordinary solo run recorded 1,179,776 bytes of accepted inputs by tick 5,777 and settled Spear discovery at tick 5,840 in 34,264 bytes. Cold replay returned the original Lance fact and the unchanged 51-common wallet. An Equipment purchase debited 24, equipped the Spear in a new run and reopened with 27.
- All seven controlled terminal cases repeated the exact R143 receipt digest. The same-tick discovery and victory controls exercised failure immediately before and after the combined commit and orderly close. The defeat retained its ordinary award and no victory entitlement.
- All 202 original cache-clue snapshots decoded, and all 202 unknown-cue controls still failed decode. An ordinary guest-controlled room advanced through 77 distinct visible-clue samples from ticks 330 through 1,098. That trace qualifies continuity through the encounter. Its discovery pilot missed the accomplishment. Separate live room runs earned signed Unified Offensive on the Razorfang at ticks 265 and 271 in the host and guest assignments. The guest's application and issuer acknowledgement reopened exactly. The first continuity pass reached the clue as guest and used six different host-led approaches that never showed the clue to that recipient. The scoped rerun paired the guest continuity witness with a full separate signed-award matrix.
- The original two pending currency acknowledgements reconciled with 21 common in each wallet and their exact previous application digests. The receipt is byte-identical to R149. Ordinary headless Unbroken Motion, cold ownership, earned Rank 1 Momentum Charge and the paid wave also repeated on this composition.

Pinned import, **798/798 GUT across 82 scripts with 46,556 assertions**, **367-file Windows Player** exclusion audit and isolated boot passed. Full instructions are in `.qa-evidence/R152/verify_exact.ps1`. Pass the exact checkout and fresh output under `-Role reviewer`. The script, guest continuity driver and award driver SHA-256 values are `c5e20b2a49e1d477f912c94c37f92255f854e74cca59943a92d13e013ca93ad0`, `0806a7dc0ee6734db6681806fcf053fd7ef860b7b320ab02bde518f2d8761ec6` and `34974c9c3d1490bd5d6ac7e90e263cbc6d4f0fa81db59de92660a1c4f7f3a878`. Independently challenge a long followed-up solo proof, guest clue disclosure while movement continues, and a lost acknowledgement after the recipient already applied. Authored Creator play, WP24 resumption and WP33 award recovery retain their gates.

| File under `%LOCALAPPDATA%/AGIAP-QA/R152/` | SHA-256 |
|---|---|
| `b34b165/dispatch-source.json` | `1a1a24befd84350a5a2bf5053db01788f237f62df14210eab8f954be5ab9964b` |
| `b34b165/long-discovery.json` | `277f6415b028d937f7c6c5c3e7b69177270296eddad335996b9c6ca4e0c749be` |
| `b34b165/terminal-victory.json` | `1a69a21645c12b082e364731298bc8c26e66036f57f449a86fad9687fed7ad5b` |
| `b34b165/composition-view-continuity.json` | `09082157900571082ca156d91c651512d3310e93a6f8823f2a7ace5740ee6c62` |
| `b34b165/composition-replay-views.log` | `201480c5aa490e7eafe5066194963f156f724d77d1c7895abd1ba332b6f3c57b` |
| `b34b165/unified-offensive-room.json` | `3bfa575663213d4eb8576c4109cc03f624bce7d442c10f5b90f01512e3ffa8d7` |
| `b34b165/earned-reconnect.json` | `a834d3073141e3b4192117b59eb2b8cfcd86fdec31cc05ebcaf04abbd442b781` |
| `b34b165/momentum-acquisition.json` | `e2d8962c00fada947a2205e41de42219a9aabf019f6ab74c503f5dadb99bc0a0` |
| `b34b165/gut.xml` | `c7a6cd2c0ae2cfdfda10bc6ab070c68b5c24c0415b641130a684e1ad4f24ff93` |
| `b34b165/player-manifest.txt` | `f6fedb60dd40f5f2d4c79d36347a8b1ec5599fd00cce8eb10add5b98c271005b` |
| `b34b165/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `1c4d499/long-prefix/live.log` | `64535ae9850317145d223633e3b7353f8026d342ee94a0db3f5861b60521c1fa` |
| `f8ec9ea/long-prefix/live.log` | `12c5a438f00031ef41099c665b9a6cf01196bc5d71dac60b5d0e2e44438fd387` |

The earlier attempts retain their profiles and diagnostics in jobs `608f2cf9486a465592873530d89491d1`, `9176145075b549d2bf8a214afdd4756c` and `71e27a3987784a65aaa760fe222f7ea8`.
