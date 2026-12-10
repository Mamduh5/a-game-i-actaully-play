# R307 Blade Tempest and Hunter earnings integration

**INTEGRATED** on `dev` at `b599150f9a15236a30449738be1e0408d01787a8` (tree `a40ba21230b6c33a25d30020d0530d34370c4c72`). Codex composed independently approved Blade Tempest R300 `1935e28a770337042d7488fadba47711fa75c944` and the repeated Hunter earnings test R301 `b4319c6d98e58293d04f8ab51c159ee66aeeda58` on `work/r307-blade-hunters-integration`. The 15 changed paths in `f76a257952029be01f6e3910c12c4679e901ed50` matched the reviewed blobs. The last Hunter commit depended on an intermediate fixture change, so the integration applied the full reviewed test file and verified its blob. Final changes to the composition are confined to the Blade Tempest Dev witness. [Independent Blade Tempest disposition](REVIEW-2026-12-10-antigravity-8.md#c11-r300-disposition) [Independent Hunter earnings disposition](REVIEW-2026-12-10-antigravity-8.md#wp27-r301-disposition)

The full composed source passed **877/877 GUT tests with 55,280 assertions**, the **383-file Windows Player** exclusion audit and isolated boot. The final candidate imported and exported the exact Windows Dev pack. The production, GUT, dependency and Player inputs match the fully tested composition.

Fresh solo and private-room openings use recipe 18. Blade Tempest adds its counter-rotating outer pair on a paid revolution. Both final rendered rooms selected it through the ordinary reward controls with paced fixture XP. The host caster chose offer 24 and the guest caster chose offer 23, each with rank-one Battle Tempo. In the host-caster room, the host saw one outer blade and the guest saw two. In the guest-caster room, each recipient saw one. All cases returned through the normal host-first flow. On separate cold reads, only the caster owned the verified recipe and both players in each room had clear profiles with zero pending grants.

In the first two composed room attempts, the form published 19.042 and 15.483 seconds after the observer was ready. The original 14-second fixture wait elapsed. The Dev witness now allows 35 seconds for publication. A subsequent capture recorded both recipients correctly and reopened the issuer with one unacknowledged grant. The final Dev witness waits for ordinary currency batching and the existing remote acknowledgement before ending the room. The failed attempts remain available alongside the passing evidence. The engine's previously qualified host-drain diagnostic remained in the retained logs. [WP06 disposition](WP06.md#independent-diagnostic-dispositions)

Build job `efa95d6a2bcb452d83476701651b70f0`, final stamped Dev job `9e5f0287f8ed46d288e228bf2bd916d1` and both-role native job `11978cc7e1144631943e8b7eff2df6c9` completed. The managed checkout is `%LOCALAPPDATA%/AGIP-QA/R307/blade-hunters-composition`. The integrated Hunter regression retains its distinct paid defeats and cold retry controls. WP27 package closure awaits its own independent disposition. [WP27 closure handoff](WP27.md#wp27-package-closure-handoff)

| Evidence under `.qa-evidence/R307/` | SHA-256 |
|---|---|
| `integration-evidence.json` | `f2b619df4797331e2eb1fbd829b408d5b9ca43ea733fc7c055a1ed57e60c8e21` |
| `source-audit.json` | `3fba538fdcb080294ce17484718ab939c868105480bff5de2ee5e1023d218564` |
| `fixture-source-audit.json` | `a45d2fd6cf3c37478823da5404a34ee35f24d73409493dc4f6a0bac979c7e9e2` |
| `wp27-evidence-audit.json` | `3963339cf5335830b07982b2618cb6c560150e64be0e5c40976ccc56e1a66ce7` |
| `native-coordination-timing.json` | `63a185fa17c1f51b2e6d4c142627c5818aecc585eede1380883fcacaba6a465a` |
| `build-f76a2579/gut.xml` | `9f9c896de666d393a690aaa21e0f2bf60a3af6bc8440906f51d90098f464137f` |
| `build-f76a2579/player-audit.log` | `c0925f80a676212636b8e5d79b535a20ed02e66022acde806fdfbb92eeab6cd0` |
| `build-b599150f/dispatch-source.json` | `4dfa54cd4d63af96b8f8c2ddde6709a842f46ca84f937e8907b673eab7547056` |
| `native-dbe9eadb/host/alice-cold.log` | `ca49bcae67bb1ba09cd87681922728b35f4b22bec7a2714b5fded8dd978ea4ca` |
| `native-b599150f/host/tempest-review.json` | `99e8becb6879b958011e202b6e96291da15c295897f630aa20017d2d0397550e` |
| `native-b599150f/guest/tempest-review.json` | `5ecf5e0a7c966175681de73922a8825b44d56fe4b989ff6863c5eead21713d6f` |
| `native-b599150f/host/alice-host-tempest-orbits.png` | `046a6514e8327809e4c3dcef456839e83b0b9e427087434eed641c2e58fcb353` |
| `native-b599150f/guest/alice-guest-tempest-orbits.png` | `5bf4cf9282f76fa6779d6f205ebbaa47b33c1791bbbd9341f77cff7fec1297e8` |
