# R209 world scaling and Collapse HUD integration

**INTEGRATED** on `dev` at `2240a01ae88b83bd64f9727a630093bfb2941227` (tree `60c3805631f86dd84d851fc588dba4c8562a12b0`). Codex composed the independently approved R203 `8496a3b80e72ea0dd3dc749593caea26c312fbfb` with the landed WP23 room on `59e1e2ab6a353263b0c32365e54e04060ca49e09`. The branch is `work/r209-wp27-live-clock-scaling` in `.qa-evidence/R209/clock-scaling-integration-worktree`. Antigravity/Gemini supplied the R203 and R190 dispositions. [Independent WP27 dispositions](REVIEW-2026-12-07-antigravity.md#wp27-scaling-and-clock-dispositions) · [WP23 realized verification](DEV-INTEGRATION-R205.md)

The ordinary solo and co-op entry points now start recipe 12 with world enemy scaling and the run clock. The Collapse tier, countdown and audio cue activate at the closed world boundary. The tier display clears on final-arena entry. The combined recipe 13 with Transmutation remains in independent review. [WP27 package record](WP27.md#r204-opening-recipe-composition-with-c10)

The isolated merge `4f1adbb980cde36f039e374ff9a4857f94f1a250` preserves 31 reviewed paths byte for byte. On the sole shared path, `src/app/shared_starter_play.gd`, the added and removed source lines exactly match the respective reviewed HUD and landed room changes when checked from both parents. The exact cold import passed 841/841 GUT across 83 scripts (50,952 assertions), the 373-file Player audit and isolated boot in job `b64d926ade2d48a7b17d74fb01516a04`.

The scaling part of native job `b9966cd103294996b6e9c113d0325ad7` passed headless and rendered solo and both hosted assignments. Solo cold wallets matched settled earnings. Each room displayed 60 maximum HP for the same opening enemy to both peers. The rendered scaling capture shows the shared clock, Recipes and Leave controls together. Jobs `b9966cd103294996b6e9c113d0325ad7` and `6c4d2c3a930c483194b48fa53e4b55cd` retain the two clock attempts in which the rendered player died during the first tier notice wait. Both attempts showed the new tier at tick 90,000 and the first failure capture visibly shows zero HP and Defeated.

Final candidate `c0bd3b8880561e5a3b193079a26f783d843dfae0` (tree `9d937097a7284880c5490ae99537193b103d44dc`) changes only the Dev clock witness to respond to visible attacks during the cue and return to the out-of-reach interaction point. The first dispatch-only retry omitted the unchanged Player manifest (job `c8b845cdb46241e2ac4b91311d8a2456`). The corrected invocation verified the identical Player manifest against the sole Dev-file diff. Job `fa3c15bc99cd410490d2b2abf3c33fa6` passed headless, rendered and both native hosted clock cases on the final stamped Dev build. The rendered notice showed tier one at 25:00, settled to the ordinary 1:58 countdown, then cleared at epoch-two entry. The Effects capture peaked at 0.138401 with no stereo difference.

Native regression job `c5616e228d0645b6b4a30dcf130785f4` passed active personal recipe frontiers, both room exit sequences, shared settled victory and both historical solo proof formats. It shares the same production, build and invoked fixture inputs as the final candidate. The realized merge from `bdb6deecfb069d6f741ddcf754b5135a8a04ab46` differs from that candidate only in the plan and WP24 handoff record. Bounded pressure, Hunter and hazard escalation and sustained extended-play qualification remain on WP27.

| Evidence under `.qa-evidence/R209/` | SHA-256 |
|---|---|
| `build-4f1adbb9/gut.xml` | `dcc29eafca16c87c7ed02086f28666bc33167910d38ba27befae0c216631c8db` |
| `build-4f1adbb9/player-manifest.txt` | `365de80d31b1b91947237cf8b70aacdbc656f5cbf62eac7d8164b497dbd54a13` |
| `build-4f1adbb9/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `build-c0bd3b88/dispatch-source.json` | `a2a93eceaf5c3379822353f18ca6a69cbd83a4013368830c345eb7d6f3f006f1` |
| `native-4f1adbb9/scaling/scaled-openings.json` | `3bf8d5feef5dde5730c7055dd4f4b3f222a148b6c10bd71f285bda9c98ee1548` |
| `native-4f1adbb9/scaling/rooms/alice-guest-play.png` | `473948c639f8b429d84aed067e30fa6eb5ed1ded04f62636640ed2cdd0388f96` |
| `final-clock-c0bd3b88/clock-results.json` | `ef24f09b41ab48488bec3c5ba59c12c822f59f09fa7bda33b6ab18ba116521f4` |
| `final-clock-c0bd3b88/rendered/collapse.png` | `f185df36c30db36d7c5fd04ea36e7045c2423124aff6bef01dd93777b26a37d5` |
| `final-clock-c0bd3b88/rendered/collapse-effects.wav` | `7ccec58e8efc8d55a1dc2a61155baa81d929b4d2d3c9b41f12c80c5412211a9d` |
| `regression-4f1adbb9/native-results.json` | `52e5b06d7cbf1c325e9d637d0ad2aeba84f4a3f3e61035181a972f64b0a282a8` |
| `regression-4f1adbb9/active-recipe-frontiers/active-recipe-frontiers.json` | `2ffb87ffdef3cc89e4db49f191380d9ae250928269ab8999fc2c5e005a0c11af` |
| `regression-4f1adbb9/solo-historical-proofs/original-proof-formats.json` | `9a8a4eeee1210578cba5742dc29b05893a1eb19248d66bf44be9af1060411d10` |
