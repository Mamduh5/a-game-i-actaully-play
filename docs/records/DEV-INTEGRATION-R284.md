# R284 Fallen Citadel integration

**INTEGRATED** on `dev` at `a536c48a385fa89cdd907171a8555d876215fcf5`. Codex composed candidate `8fd55462bbc0f04e221552efe6075264902d0fc5` (tree `7f12125b0c929c144ef0e5369cda412cb1c70224`) on `work/r284-citadel-integration` in `%LOCALAPPDATA%/AGIP-QA/R284/citadel-integration-worktree`. It combines the reviewed R282 tip `89aa4e0ddfdb1add29c1b4f8006edd27d02a76ff` with `23115c2b` after the R283 recovery and discovery integration. Antigravity accepted the Citadel scope on `dev` at `50c8cf6a`. [Independent disposition](REVIEW-2026-12-10-antigravity.md#wp27-r282-disposition)

The eight R282 paths and six R283 paths match their verified trees. The landed runtime matches the tested composition. Fresh solo and private-room openings use recipe 16 with both hazards. [R282 scope](WP27.md#r282-fallen-citadel-structural-collapse) · [R283 integration](DEV-INTEGRATION-R283.md)

The exact candidate passed 871/871 GUT with 52,708 assertions, the 383-file Player audit and isolated boot, and Dev export in job `3909d65a14034c52948b5cfb6ad1b558`. The first Citadel job passed both rendered solo cases and the Alice-hosted room. Bob's host already had zero health and barrier before tick 90,840. The guest's acknowledged move cleared the strike, while the prior host defeat prevented a valid host impact sample. Both peer logs are retained.

The same-stamp Citadel repeat passed in `011dbe626957417e8c9c1e61f8604d83`. Both hosts lost 15 combined HP and barrier at tick 90,840 while their guests moved 57.57 units on acknowledgement 3 and kept their full before-impact health. The Foundry rooms in `848d2d0f0ca4422eaed87191ef6b443d` retained the 10-point strike at 90,090, acknowledged evasion and ordinary settlement. Both frozen-choice rooms in `573aa1c2fa25468cb836c6a7d83040bf` reopened on generation 2, accepted guest movement, presented the same earned choice and applied the selected rank once.

| Evidence relative to `.qa-evidence/R284/` | SHA-256 |
|---|---|
| `source-audit.json` | `c945a3df3c82a593a4d8d3e228ccdc8e16632b33e8dbafe85f0234c69dc51d0b` |
| `build-8fd55462/gut.xml` | `a79f075442dcc917e1091770ad2abb8fd2d956d43489e7579a8bd2dab3c2435c` |
| `build-8fd55462/player-audit.log` | `c0925f80a676212636b8e5d79b535a20ed02e66022acde806fdfbb92eeab6cd0` |
| `build-8fd55462/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `build-8fd55462/dispatch-source.json` | `d70d94b22e946d86c1703f740c996f5360d04d13fcc11b8e6ad4e3215fad75ef` |
| `native-8fd55462/citadel/rendered-occupy/live.log` | `2dc38dee8cf4fc2301a039970fcefcd270bc3a601a0e2baa6e78096f2d592059` |
| `native-8fd55462/citadel/rendered-evade/live.log` | `fd0b5544b80230551b71f68dd48e3970ae90d045940199db2d8a87e8fcc6241e` |
| `native-8fd55462/citadel/rooms/bob-host.log` | `15ae99b41217cfe4b45e6fe71fbcba5c22ecf8da0fc15324b9c11cc893526444` |
| `native-8fd55462/citadel/rooms/bob-guest.log` | `57e7b288cb387664840cd01d33e7afd78fbe1abc36a4ab35d8b82256756acb27` |
| `native-8fd55462/citadel-repeat/cooperative-strike.json` | `e06475f6e0670cacfa88f1d6a420b7139effb2fbe6a2ea414dc1b93eb3e9b06f` |
| `native-8fd55462/citadel-repeat/rooms/alice-host-citadel-warning.png` | `25199d68361beea65733e40690821353ef64a95ac5da94a9dcd67d25ef8d6014` |
| `native-8fd55462/citadel-repeat/rooms/bob-guest-citadel-resolved.png` | `8759927cab0fe5aa097ff4c4240bef08bdc4bbbbc987f0bdd93a43f78b1a1533` |
| `native-8fd55462/foundry/cooperative-strike.json` | `417cfb3ea260691ece0535e4f8529e186a8618370b78b836fa0778a5b5b96662` |
| `native-8fd55462/frozen-choice-recovery/frozen-choice.json` | `04db4795bbfcb9a590abcad5a35b5fb999edcef90466e32f6377e3dceece76f5` |
| `native-8fd55462/frozen-choice-recovery/preparation-recovery.json` | `68232065c39f32a034286f8ebddb5520b80f7a8a9eeadfc4377283453cfe7cdf` |

Storage job closed 2c7b32b6ba004f27ab746807721517d4 failed
