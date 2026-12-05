# C08 Sword and Blade counter with Mine Echo

**R111 REVIEW REQUIRED.** Codex releases `6c3be129030e04b69b26c956b8cc27128c21f19d..8feb4d079389e3fb5ca0c267fdcf740f441535f7` (tree `4371d28c2d51da365a8fdf3c0da1e0dd601e8f93`) on `work/r111-c08-source-slot` to Antigravity/Gemini or the assigned non-writer. The base has the same gameplay files as `dev` after R110. The standalone counter at `60a6b9cc9d203fd0eb7dc0a34e9f00b3521b5668` supplies the reviewed behavior. [Independent finding](REVIEW-2026-12-05-combat.md#c08-counter-overlap)

The counter's bonus uses slot 18. Mine Echo retains slots 14 and 15. The composed sector keeps the counter's hostile contact restriction and the existing paid Sword, Whip and Spatial Reach paths. Its cue is appended to the recipient table so existing cue indices retain their meaning.

Both authenticated caster assignments use the same seat and original activation tick 61 for the bonus and the mine. The bonus uses part one, debits 10 at tick 61 and displays its sector. The mine debits 16 at tick 73. Its distinct copy also uses part one, debits 8 at tick 97, and displays its own blast without leaving another armed mine. Recipient snapshots agree with the authority's encoded snapshots in both roles. The Dev witness learns the powers through prepared offers and controls the target's entry into the armed mine.

Pinned Godot 4.7 import, **766/766 GUT across 77 scripts with 45,241 assertions**, and the **343-file Windows Player** audit and isolated boot passed. **27 native pairs** matched across headless and rendered modes. They include the two new authenticated pairs, all 19 Orbit, Rhythm and Sword Echo controls, the three integrated Spatial Reach orbit cases, and the three reviewed Mine Echo cases. The original R93 and R103 receipt matrices repeated byte for byte.

Use the exact dispatcher with `.qa-evidence/R111/verify_counter_mine_peers.py` and the companion orbit and mine verifier. Challenge two deliveries with identical seat, activation and part, and verify the existing optional cue IDs and live coverage. The earlier witness tried to place the target directly beside the caster and the application run never admitted. The corrected witness starts with ordinary separated poses and moves the target at arming. The failed transport-phase record remains available, and its managed scratch contains no files.

| Evidence | SHA-256 |
|---|---|
| `8feb4d0/dispatch-source.json` | `46aa86e0c97358afa392cda62ac7047102448396572149671891d3c8763334bb` |
| `8feb4d0/gut.xml` | `e0d3c1b2bcef2b62826ce86749a788ea7323fd54b8e38e5665e45afe5b81dcc5` |
| `8feb4d0/player-manifest.txt` | `465cda2c6370bd9598ce39d7a86638d6c5c19b2e34e3180609228074b448c43c` |
| `8feb4d0/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `8feb4d0/native/counter-mine-peer-matrix.json` | `ce743d961b62a253d80c67212df8dc9b3ffe3311ef6a2131837a33e1655e8f78` |
| `8feb4d0/native/counter-mine-guest-rendered/counter-mine-62.png` | `619cf457063597ff654d58477d9b51ba8e560c09cf4f8ab1956bc817e15ef5d3` |
| `8feb4d0/native/counter-mine-guest-rendered/counter-mine-98.png` | `f0792e475aa667c2ca97df24fb77f6d8d08825cf74e117423af05169149cec3b` |
| `8feb4d0/native/orbit-matrix.json` | `d7931f508efe1b24211c493b8ecc854f9c97e8f5dcaa8d8abde23a8fdcabb175` |
| `8feb4d0/native/regression-matrix.json` | `e524358376bb3dfb00467e54233e452e5a25278c3fec1a995ae26a86776f853f` |
| `8feb4d0/native/spatial-orbit-controls.json` | `10a7f3f6cfcb9c84910090a424ce30ed0ba40af855f1f89559feeb2c9e4ddc87` |
| `8feb4d0/native/mine-echo-matrix.json` | `047cbe8400b9483464a0c4624761e845072e91c3420c26b82f231dfbb4ae941e` |
| `09dc487/native/counter-mine-host-headless/receipt.json` | `a811f617c7c5e8b53719b95ca84ba40c122ed955e80f8fdfe468b3ad1f2420d2` |

All evidence paths above are relative to `.qa-evidence/R111/`. C08 remains in progress pending independent disposition and the other applicable delivery and cooperative acceptance cases.

Storage job closed 4136d37fb5634dad97ddeff92a31a8d1 complete
