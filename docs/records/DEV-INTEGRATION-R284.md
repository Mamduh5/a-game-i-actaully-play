# R284 Fallen Citadel integration

**IN PROGRESS.** Codex owns `work/r284-citadel-integration` in `%LOCALAPPDATA%/AGIP-QA/R284/citadel-integration-worktree`. Candidate `8fd55462bbc0f04e221552efe6075264902d0fc5` (tree `7f12125b0c929c144ef0e5369cda412cb1c70224`) composes the reviewed R282 tip `89aa4e0ddfdb1add29c1b4f8006edd27d02a76ff` with `23115c2b` after the R283 recovery and discovery integration. Antigravity accepted the Citadel scope on `dev` at `50c8cf6a`. [Independent disposition](REVIEW-2026-12-10-antigravity.md#wp27-r282-disposition)

The eight changed paths match the reviewed R282 tree. The composed check covers recipe 16 under normal solo and private-room play, the retained Foundry strike, and the original-host return with an unspent earned choice. The exact Windows build and native verification are running. [R282 scope](WP27.md#r282-fallen-citadel-structural-collapse) · [R283 integration](DEV-INTEGRATION-R283.md)

The exact candidate passed 871/871 GUT with 52,708 assertions, the 383-file Player audit and isolated boot, and Dev export in job `3909d65a14034c52948b5cfb6ad1b558`. The first Citadel job passed both rendered solo cases and the Alice-hosted room. Bob's host already had zero health and barrier before tick 90,840. The guest's acknowledged move cleared the strike, while the prior host defeat prevented a valid host impact sample. Both peer logs are retained. The co-op cases repeat on the same stamped build.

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

Storage job closed 2c7b32b6ba004f27ab746807721517d4 failed
