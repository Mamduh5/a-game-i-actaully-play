# WP21 live solo discovery settlement

**R113 REVIEW REQUIRED.** Codex releases `2c0a03a67acd4108a09ccae4a11d37784bbeacf6..3e4dbeb9c68ae8c6532fd441768a84bb4c8b186f` (tree `d2c50040635f66b837b3b4f7cb8943d4f102eedc`) on `work/r113-wp21-solo-discovery` to Antigravity/Gemini or the assigned non-writer. The scope covers the normal solo application, profile claim, prepublication transaction and cold readback. [Solo replay](WP21-solo-discovery-replay.md) · [Durable progression](../TDS.md#tds-save)

## Writer verification

A resolved solo batch holds its simulation result while it confirms the profile transaction. The transaction contains the personal discovery claim and the replay image from the same batch. It flushes the solo recipient's ordinary earnings first. Retrying uses the original operation and image, including after an unobserved SQLite commit. The original open profile connection owns confirmation. If the closing group is terminal, the ordinary session marker waits for the discovery transaction. In progress views and input admissions stay fenced while the pending group holds.

The saved version 2 image ends at the prepublication boundary, before any subsequent gateway transition. Cold verification reconstructs the committed opening, replays the original admitted commands, and checks the facts and resolved witness without posting profile mutations. The original version 1 proof still reads through its historical postpublication boundary. A bounded proof without sufficient coverage holds publication. The existing forced-exit marker reports possible exposure when an interrupted run has no durable settlement. Full-length proof capacity, recovery of a volatile suffix, signed cooperative issuance and original-host recovery retain their separate acceptance work.

Pinned Godot 4.7 import, **766/766 GUT across 77 scripts with 44,520 assertions**, and the **343-file Windows Player** audit and boot passed. The targeted SQLite tests withheld one real Piercing Mastery discovery on the first write, hid the receipt of a committed retry, then confirmed the same operation once. They exercise a blocked orderly return, unchanged outcome and admission frontiers, read-only cold replay and a same-name profile replacement.

Separate native profiles earned Spectral Lance headless and rendered. The second aligned contact led to the same W04 claim and durable closed-group frontier in both modes. The unlearned control retained its other earned progression and had no Spear discovery. A cold rendered process reopened the discovered equipment, earned any missing common currency in normal starts, bought Spear for 24 common, and equipped it in a normal run. Another process reopened the exact wallet and ownership. The version 1 controls made in the original dispatcher replayed on the candidate at epochs one and two. Private-room binding, role reversal, stable grant reconciliation, both shared-opening assignments and solo Reliquary cold settlement also passed.

Reproduce with `.qa-evidence/R113/verify_exact.ps1` and the exact source worktree. Pass the reviewer checkout and a new evidence directory with `-Project`, `-Output` and `-Role reviewer`. The managed job builds the Windows Dev dispatcher, runs the native discovery and purchase, then runs GUT, the Windows Player audit, the version 1 compatibility checks and the shared-room and Reliquary regressions. The package record is current on `dev` and is the only path the candidate also changes from its base. Preserve that record when composing the reviewed source. Challenge a wrong-seat or unsupported fact, a discovery in a tick that also requests a gateway, and a held or unobserved write just before terminal settlement.

| Exact writer evidence under `.qa-evidence/R113/3e4dbeb/` | SHA-256 |
|---|---|
| `dispatch-source.json` | `a7229d307cd364585bb49e08cc6485dc3fed937c79c2056bf2ac048cf1ab7bc5` |
| `gut.xml` | `025f98114a0a06704b1d1a19bfd2d71f7b1363f8e3393a37698b77d351f2aa6a` |
| `player-manifest.txt` | `465cda2c6370bd9598ce39d7a86638d6c5c19b2e34e3180609228074b448c43c` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `live-discovery.json` | `0f67659a2b185049c22283f0f70b9ff9cb86c25e60711292173f6d0eb14237eb` |
| `rendered/spear-equipment.png` | `4d4bcebce53cd3b3624702d9c0f1053dd6fc0d9eb755d253dcb52fe1b87baaab` |
| `rendered/ownership-cold.log` | `5ffba40f82c004b71603d4917e17394d624a995d10e54efebf242229c176894b` |
| `legacy-replay/summary.json` | `a75c1310ca40a64e4725ccbd65cb874e4a2f9ff3076fe7857c90c8c2e56c4ce3` |
| `room-reconciliation.json` | `c4fb324beb9ecc2c019255d27494d8f3f3dc100b17b3010d711ead5e2a1b68a6` |
| `no-award-control/shared-start.json` | `b83069a14d0e4ca184e90355fb2a2fe4ac3c016002d227720e6f4f67eca39e4e` |
| `solo/native/reliquary.json` | `f1dccad08986e897a659ed4779489e7de077436e8e1018ad8677330b77dad243` |

## Native reproduction

The exact Windows Dev witness `fb7b921c1268633da33768ed84e7f372498a7406` contains only Dev witness changes and this claim. The normal solo app earned and chose Spectral Lance through the first ordinary reward. The activation committed at tick 147 and hit the two aligned follow-up enemies at ticks 159 and 163. The closed group recorded one W04 eligibility fact for the solo seat. The player returned to preparation with twelve common currency and the profile still lacked Spear discovery. The verified frontier was still tick zero. An unlearned run finished with no fact or claim and the same wallet amount. The live-discovery mode issues no fixture grant and commits no synthetic replay frontier.

Use the managed Windows Dev dispatcher and `.qa-evidence/R113/verify_missing_live_discovery.py` for both arms. The negative expected exit of the learned arm must carry the real eligibility fact. The `--cold` retest opened both profiles in separate processes. Both stores reported a clear ordinary session and the exact wallet balance. The learned profile still had no Spear discovery.

| Evidence under `.qa-evidence/R113/` | SHA-256 |
|---|---|
| `fb7b921/dispatch-source.json` | `da68ce76703ed26d37772bf1fe3de5685204ddd2f15d8bbb93f99ddce7feaac3` |
| `fb7b921/live-discovery-control.json` | `65045ae0910a3e6031ea8db0ed76124f8e2cc6bef6dc8b258049d6d86bd242aa` |
| `fb7b921/learned/live.log` | `91470b6653d42e1b20a8ca5c88acfe5bb551642c28c72119fb41a952c21c5d59` |
| `fb7b921/unlearned/live.log` | `842a11deba42a0e0915ceb7aa5de59ee541ec437ed0574c81323a7add5a804d5` |
| `602d873/dispatch-export.log` | `87576bffbbc7515b9faf5406766b78fd5848ca5b2017ecb7bce54cb66d51125e` |
| `fb7b921/cold-control/live-discovery-control.json` | `2e8a53930534301d5b3291829ffa34eb913fb3e9fa243caa14922147eae22bb6` |
| `fb7b921/cold-control/learned/cold.log` | `dbbe53e2c4c6a3dac15a16ea4614370895049147427c62120602f4684b7ca422` |
| `fb7b921/cold-control/unlearned/cold.log` | `80497fa362415d60127f21d4430c2b2b300b95eb688ff661f92d6dff0e5edf74` |

The first Dev export stopped on fixture type inference. Its original diagnostic is retained above. The corrected export completed both native controls. The failed job ended and its managed scratch contains only an empty temporary directory.

Storage job closed 434c430a12624885ac993fef23bd6138 complete

## Earlier writer attempts

The original compile diagnostic referenced the HP pool instead of its quantity. The focused test then exposed other legitimate discoveries in the retained prefix, and the native witness distinguished a contact substep from its next closed publication. The first rendered purchase witness clicked before cold preparation had laid out. The next completed the purchase and lacked its equipment capture because the cold reader had skipped capture setup. Original logs and retrieved SQLite artifacts are preserved below.

| Evidence under `.qa-evidence/R113/` | SHA-256 |
|---|---|
| `d19144e/gut.log` | `d92dc2ce91b34104fc42170cef254c00dbe313ebeb936553cf304a7782aed87c` |
| `2e6487d/gut.log` | `baf8e906e49185df7b23eb69e504e9a81440bea54f23e7864a2c3c1df9bda9d9` |
| `2e6487d/unlearned/live.log` | `7a796f1105cca845fa32a68a4a46feab35df74f81e2c98d8eb028c21307af5f5` |
| `5e25f74/gut.log` | `66092124b4ac48497257a8769810cc30467ffe3bb350ebbe9c31363e40fc4245` |
| `5e25f74/learned/live.log` | `fcf0f7a00a447d3519bcba0e75b3b8b812e91d08ea4eba816bc094a969e160a0` |
| `e49978b/rendered/purchase.log` | `cdab5f34c3b87652e0853a34c6eab07b5f292dbbde29068623549f18224346cb` |
| `4b0503c/rendered/purchase.log` | `c854eef650398a8fb3180cc4accc48b5b1a05fb744b8542a48c6939966275946` |
| `retained-diagnostics/0558baca8bf24bbfa1551d5670a26738.zip` | `aa8f25b2f31f6763eb2f422b7e6327d38a16673b72d25379e385d905a9720ae5` |
| `retained-diagnostics/0558baca8bf24bbfa1551d5670a26738.json` | `55325036ff4bc6d2e736a7b439bc5204df0cf8bfd9fdc037334a9b1f168e46fb` |
| `retained-diagnostics/0e115ecfc2cb4e46af2880d440205479.zip` | `94f348339e8faf6e1f758942267ada321a4e83c90b5249c20ed7c2f4f73e318a` |
| `retained-diagnostics/0e115ecfc2cb4e46af2880d440205479.json` | `7140ebdc50d8fdacbd137352a7d4dc4173c4d87c1fcd11c02639a028ed08602e` |
| `retained-diagnostics/6b506c6629b44dda9858373726eb1bbc.zip` | `6d46e308a4974dbeaf45a59df894d0dc302f300769d2f851a90ae061811d9606` |
| `retained-diagnostics/6b506c6629b44dda9858373726eb1bbc.json` | `87139d4e2a679412ff0c423c9ca07f7638054eec5f4e315c36bdd1bfdd37a0ec` |
| `retained-diagnostics/73856b30083e456da3fb504e83ea0d2c.zip` | `f25cfd1df517cc321c97cdebd44d730a0e6839040ff81ac6e4b53d2a8987a1c4` |
| `retained-diagnostics/73856b30083e456da3fb504e83ea0d2c.json` | `1925c2f0e5ab6f33bb723893b02161b866c761b66ffccc561ca2f3a724cda02d` |
| `retained-diagnostics/f470a930118a4e95ac37f86f4dfda86c.zip` | `009c63ccb714abc1b7a05214d06cad8bf5d891ea9f48c46984788a1436eb9dbf` |
| `retained-diagnostics/f470a930118a4e95ac37f86f4dfda86c.json` | `2bc41bd784a18973f1eca296617232c4d0f0e3fa9eb06d9486a938741b82eece` |

Each ZIP was retrieved into fresh managed scratch and matched against its original manifest. Retrieve again with `tools/storage_archive.py verify <ZIP> <manifest> --restore <fresh-directory>`.

Storage job closed 0558baca8bf24bbfa1551d5670a26738 complete

Storage job closed 084b9a0df5784beebd0da2d1094e343c complete

Storage job closed 0e115ecfc2cb4e46af2880d440205479 complete

Storage job closed 68e101daebff4e57970c063de17bb137 complete

Storage job closed 6b506c6629b44dda9858373726eb1bbc complete

Storage job closed 73856b30083e456da3fb504e83ea0d2c complete

Storage job closed 98c2377d75ef44cc8fe6e42c64477879 complete

Storage job closed f470a930118a4e95ac37f86f4dfda86c complete
