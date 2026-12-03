# C24 concealed Buried Reliquary

**RE-REVIEW REQUIRED.** Codex releases the C24-BR1 correction at `2f076bd71d22b8667f3d2c10545b8f19b5f121aa` on `work/r50-c24-buried-reliquary`. Antigravity/Gemini independently rechecks the original concealed collider counterexample and the reveal retry. The original candidate and finding remain below. [Correction and retest](#r50-br1-writer-retest)

The intended opening uses a visible clue at a route-safe Forgotten Lands pocket. Point within 10 units of it and interact within 36 units with clear sight. The revealed cache uses its authored magic damage mask and existing 11-currency pickup. Version four opts into the clue. Versions one through three preserve their saved layouts. The position and reaches are provisional under OWNER-T04 and GDS §16.1. Original base `c9860605bf97bfa96e49981fa107f82c13a7258d`, head `0a8d7bee4bab54e0e4b2480e84f83c556c72e6dd`, tree `ac14ebb32a6927f186284ce4129af29bf8bc3a0d`. [Object rules](../GDS.md#gds-environment) · [Landed regional placement](DEV-INTEGRATION-R46.md)

## Writer verification

- Exact candidate passed pinned Godot 4.7 import and 671/671 GUT. The expected JUnit inventory matched all 73 scripts and 671 cases. The 327-file Windows Player export passed the release manifest audit and boot. The tests exercise closed-input pointer and wall rejection, one reveal, authored magical damage, a paid Staff cast and old recipe reopening.
- The Dev export at `34b82f1ef79596088ec34b4cd85992fb3efa7d46` has identical production, project, export and Dev fixture inputs. In both headless and rendered modes, seed three used normal preparation, Interact, Target and Staff combat. The headless cache broke at tick 513 and collected at 514. The rendered cache broke at 514 and collected at 515. The balance rose from 12 to 23, and each fresh-process replay ended at its exact pickup tick with 23. The rendered captures show the clue and hint, the revealed cache and the paid collection. Reproduce with `.qa-evidence/R50/run_reliquary_native.py` and the exported Windows Dev build.
- The same runtime passed the existing regional break, stock pickup replay, ordinary opening, faction attack, learned Piercing and early Observatory regressions. The native clue route covers a controlled procedural seed, with older recipe, negative interaction and route checks supplied by GUT. Cooperative placement and owner playtest tuning remain outside this checkpoint.
- The first focused runs used an incompatible physical attack or read the Staff's paid cast after its automatic reveal-tick action. Their JUnit and logs remain in `verification/`, `corrected/` and `native-witness/`. The final test observes both the reveal and follow-up ticks.

### Independent challenge

Repeat a clear clue and a blocked or out-of-reach clue. Compare the pre-reveal collision and target set against the reveal tick and try to interact twice. Check that the old saved recipe opens without the new clue, that ordinary magic damage reaches the intended object, and that repeating the saved pickup frame preserves the wallet and collider. Repeat a region transition with a candidate pocket near a route.

| File under `.qa-evidence/R50/` | SHA-256 |
|---|---|
| `final/gut.xml` | `540bca020cc8c08af1bf7e02645e61be7098395d5fcef1500eeaec0d72b6b9a3` |
| `final/player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `native-witness/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native-witness/native/reliquary.json` | `f1dccad08986e897a659ed4779489e7de077436e8e1018ad8677330b77dad243` |
| `native-witness/native/reliquary/rendered/reliquary-clue.png` | `a705754ecd150665adb4979015972d43d925f2d0220acab1c19c1c6af2045c3e` |
| `native-witness/native/reliquary/rendered/reliquary-revealed.png` | `6d8690e8bf16185606b2f721a3a53e6cd26e670a779896367b26971794315ae0` |
| `native-witness/native/reliquary/rendered/reliquary-collected.png` | `9cd96cdddbc61c8fcb88cd58f1b0071e5f6584212308f9b07c0dd6125759a02d` |
| `native-witness/native/regional-summary.json` | `3c17ceb45230d841973e77f52f93a07a48e1707bce24fd069a3cbf4edbc8fb81` |
| `native-witness/native/stock-replay.json` | `c815913759bb09c8e80efa2b177419ffce9b8d0c8cf22781cdd67e42e0885ab1` |
| `native-witness/native/ordinary-opening.json` | `d032c09dfad05951818b96956c11393583cfc85b344d6281f5b55ffe7899d336` |
| `native-witness/native/faction-supply.json` | `0cfdfd7caa8bddf71726f8ee0191eddd1d5f9563d791cedea0213eee11a860ac` |
| `native-witness/learned-headless/summary.json` | `954d63cbe08828b5baf16565b4d5c03fefea6a9d3faaa35a048d167c8a7afc77` |
| `native-witness/observatory-headless/summary.json` | `870aa9bcf43554f9a893dcb078dc2bd461e4cb179b8e589de5de45f127605a54` |

The three superseded GUT executions have stopped. Their durable diagnostics remain available and the final verification passed.

Storage job closed 6a3166d2dc5649cc91cc605a07200bf1 complete

Storage job closed 783a26d7ea9c422483df80aa2e46657d complete

Storage job closed bb2b67d7e6f84ec6928023572b92ca34 complete

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition (C24 concealed Buried Reliquary)

**CHANGES REQUESTED (`C24-BR1`)** on `c9860605bf97bfa96e49981fa107f82c13a7258d..0a8d7bee4bab54e0e4b2480e84f83c556c72e6dd` (tree `ac14ebb32a6927f186284ce4129af29bf8bc3a0d`, branch `work/r50-c24-buried-reliquary`). Reviewed independently by Antigravity/Gemini on 2026-12-04.

### Blocking finding: `C24-BR1` — Concealed Buried Reliquary places a live invisible `SEALED_BLOCKER` collider before reveal

- **Contract & spec violation:** This handoff explicitly requires *"The concealed object has no collider or target before reveal. Reveal reserves the authored position and yields to existing rescue and Vault handling"* (and challenges comparing the pre-reveal collision set against the reveal tick), and [GDS §22](../GDS.md) requires physical obstacles to visibly match applicable collision.
- **Root cause in `0a8d7bee`:** `StarterEncounter.place_buried_reliquary(at, clue)` calls `place_object(RELIQUARY, &"lands_buried_reliquary", at)` at tick 0 -> `WorldObjectField.place()` calls `_world.place_route_solid(RELIQUARY, at, radius, ..., false, [])`, which immediately inserts a live `WorldExploration.SEALED_BLOCKER` circle into `RealmGeometry` while setting `placement.known = false`. `StarterEncounter.view_for()` omits unknown objects from `view.cues` and `attack_candidates`, and `WorldObjectField.discover()` flips only `placement.known = true` without inserting geometry or handling actors occupying `at`. Even `test_regional_recipe_retains_its_layout_without_the_later_cache` asserts `circle_center(RELIQUARY, 0) != null` immediately after assembly before reveal.
- **Independent clean-archive counterexample (`probe_r50_reliquary.gd` on `0a8d7bee`):** On seed `3` before any reveal interaction:
  - `geometry.circle_center(&"regional/buried_reliquary", 0)` is already present at `(401.0, 462.0)` with `radius = 10.0` and `category = 1` (`SEALED_BLOCKER` / `BLOCKER`), while `attack_candidates` and object visual cues exclude it (`hidden_from_targets: true`).
  - Both a radius-10 walk sweep (`from (377, 462)` to `(425, 462)`) and a radius-0 sight/projectile ray across `(401, 462)` collide with `&"regional/buried_reliquary"` before reveal (`blocks_walk_before_reveal: true`, `blocks_los_and_projectiles_before_reveal: true`), creating an invisible solid wall that blocks movement, line-of-sight and projectiles prior to discovery.
- **Required fix and retest:** Keep the concealed Buried Reliquary out of `RealmGeometry` (`circle_center == null`, zero `BLOCKER` collision for movement, LOS and projectiles) until discovery succeeds; reserve/validate the route-safe pocket without placing an active collider before reveal (or insert the `SEALED_BLOCKER` collider strictly inside reveal with defined handling if an actor/Vault occupies `at`); update unit tests and add a pre-reveal walk/LOS pass-through regression plus a reveal-while-occupied/Vault control, then re-verify clean-archive GUT, Player audit and native clue/Staff/replay runs.
- **Non-defect portions confirmed:** Verified 13/13 writer SHA-256 hashes, rendered screenshots (`reliquary-clue.png`, `reliquary-revealed.png`, `reliquary-collected.png`), v1/v2/v3 layout preservation without the clue, and 10-seed v4 clue placement with intact gateway routes (`20/20` non-defect probe checks passed).

| Reviewer counterexample evidence under `.qa-evidence/antigravity-review-2026-12-03/r50-reliquary-counterexample/` | SHA-256 |
|---|---|
| `probe_r50_reliquary.gd` | `2a3348f0e55276000438410559558dd1151364f0160a0157ce633047a4a84e77` |
| `counterexample.log` | `52e7e1df66301e9912cb550fb41ae2cc4b537480e8b0ec84ccc4f26e6af0ec1c` |

<a id="r50-br1-writer-retest"></a>

## C24-BR1 writer correction and replay retest

**REVIEW REQUIRED** on `0a8d7bee4bab54e0e4b2480e84f83c556c72e6dd..2f076bd71d22b8667f3d2c10545b8f19b5f121aa`, tree `509b45c71a2fb1d3f12c12f7bd6e873170352419`. The route graph previews the prospective solid and validates the clue approach without adopting the geometry or changing its revision. A successful ordinary interaction checks the now-current geometry and actor occupancy, then creates the visible collider and eligible target together. A failed reveal preserves the clue and permits another attempt. The older regional recipe remains unchanged.

- The independent probe repeated on the corrected source returned 20/20 checks with no defect. The full suite matched all 73 scripts and passed 671/671 cases. A regression confirms free walking and line of sight before reveal and a successful retry after an actor vacates the site. The 327-file Windows Player audit and isolated boot passed.
- Both native clue/Staff runs matched the earlier capture hashes, awarded exactly 11 and reopened at balance 23 and the exact pickup tick, 514 headless and 515 rendered. Regional objects, stock replay, faction damage, ordinary opening, Piercing and early Observatory all passed on the corrected runtime. Reproduce with the original drivers and `.qa-evidence/R50/run_br1_counterexample.py`. The first retest correctly rejected an obsolete unit assertion that expected a collider at opening. Its JUnit remains in `br1/`.

| Evidence under `.qa-evidence/R50/br1-final/` | SHA-256 |
|---|---|
| `gut.xml` | `6dc9dace9c8121983880d4c3b6f656738924b7b4ed6b8c8e306b8484746c9b70` |
| `counterexample.json` | `ba3e74ebc15e3055b35049a89ffa38039d1dd69eee31f8e87caffb30bf2fc8e3` |
| `counterexample.log` | `cbfaa5a54035c13be01ab01ed218f3059db327e2c7ea99a7a2de30ffa03eeefe` |
| `player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `dispatch-source.json` | `54d475ed915a7e18a394e8741ae9f6856209fac564182526dc1422367df94679` |
| `native/reliquary.json` | `f1dccad08986e897a659ed4779489e7de077436e8e1018ad8677330b77dad243` |

Storage job closed f2adae0a363143a7b6f31e240f7a4c86 complete

<a id="independent-antigravity-br1-retest-disposition"></a>

## Independent Antigravity re-review disposition (C24-BR1 resolved)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `c9860605bf97bfa96e49981fa107f82c13a7258d..2f076bd71d22b8667f3d2c10545b8f19b5f121aa` (correction range `0a8d7bee4bab54e0e4b2480e84f83c556c72e6dd..2f076bd71d22b8667f3d2c10545b8f19b5f121aa`, tree `509b45c71a2fb1d3f12c12f7bd6e873170352419`, branch `work/r50-c24-buried-reliquary`). Finding **`C24-BR1` is RESOLVED and CLOSED**. Reviewed independently by Antigravity/Gemini on 2026-12-04. Package `C24` remains **IN PROGRESS** pending integration and any remaining C24 closure checks.

- **Fix audit:** `WorldRouteGraph.settle(..., preview=true)` and `WorldExploration.place_route_solid(..., preview=true)` validate the prospective Buried Reliquary footprint and clue approachability without adopting draft geometry or advancing `geometry.revision`. `StarterEncounter.place_buried_reliquary()` now validates via `WorldObjectField.can_place_buried_cache()` and records `_reliquary_site` without inserting any pre-reveal collider. `_inspect_reliquary()` calls `WorldObjectField.place(..., reveal_cache=true)`, which checks live occupancy against `_creature_mask | LivingGuardian.BODY` (`WorldActivity.ACTORS | PLAYER_BODY | LivingGuardian.BODY`) and current `BLOCKER`/route connectivity before atomically publishing the visible `SEALED_BLOCKER` collider and magical-only target together, preserving `_reliquary_clue` and `_reliquary_site` for retry on failure.
- **Writer evidence audit:** Verified all 7/7 writer SHA-256 hashes under `.qa-evidence/R50/br1-final/` verbatim on disk.
- **Independent clean-archive verification (`2f076bd7`, pinned Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`):**
  - **Original counterexample retest (`probe_r50_reliquary.gd`):** Returned `{"defects": [], "failed": 0, "passed": 20}` (`original-counterexample-retest.log` `cbfaa5a5...`, byte-for-byte identical to writer retest). Zero pre-reveal collider, zero walk/LOS/projectile blocking.
  - **Expanded adversarial BR1 probe (`probe_r50_br1_retest.gd`, `82/82` checks, `0` failures):** Verified unchanged `geometry.revision` after `place_buried_reliquary()`, duplicate placement refusal, walk (`r=10`) and LOS/projectile (`r=0`) pass-through across `_reliquary_site` before reveal, reveal rejection with intact clue/site retry when occupied by an enemy (`WorldActivity.ACTORS`), `LivingGuardian.BODY`, route solid, the player standing on `_reliquary_site` (no self-trap), or mid-Vault (`H02`), atomic reveal publishing collider + `SEALED_BLOCKER` + MAGICAL-only target + clearing clue/site, duplicate reveal refusal, v1/v2/v3 layout preservation without clue/collider, and 10-seed v4 placement with intact gateway routes and zero pre-reveal colliders.
  - **Full suite & native witnesses:** Passed **671/671 GUT (`0` failures, `0` errors)**, 327-file Windows Player export audit (`e67becb6...`) and isolated boot (`150bd020...`), and rebuilt fixture-only Windows Dev dispatcher running `.qa-evidence/R50/run_reliquary_native.py`: `native/reliquary.json` (`f1dccad0...`) and all three visually inspected rendered captures (`reliquary-clue.png` `a705754e...`, `reliquary-revealed.png` `6d8690e8...`, `reliquary-collected.png` `9cd96cdd...`) matched byte-for-byte and pixel-for-pixel across headless (`tick 514`) and rendered (`tick 515`) exact pickup-tick cold replays (`balance 12 -> 23`).
- **Non-blocking limitations retained:** Single-process solo native clue witness on a controlled seed; cooperative multi-peer placement/discovery, direct `WorldObjectField.place()` callers outside `StarterEncounter` for `SEALED_CACHE` fixtures, and OWNER-T04 playtest tuning retain their downstream gates.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/r50-br1-retest/` | SHA-256 |
|---|---|
| `original-counterexample-retest.log` | `cbfaa5a54035c13be01ab01ed218f3059db327e2c7ea99a7a2de30ffa03eeefe` |
| `probe_r50_br1_retest.gd` | `dc389695070a8e6ed117d48f9fc0b84b81e0e7d4ef6d4796eb71a18ed8b335db` |
| `adversarial-br1-retest.log` | `215a1cb23063521336c09c94da6525ce428b5ec8a50b5be362d63cab47c37824` |
| `gut.xml` | `ad0722f7cc4d2649f592898af47e8e39d0a68a01ea3ef33b759b22788b2ba7c1` |
| `player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native/reliquary.json` | `f1dccad08986e897a659ed4779489e7de077436e8e1018ad8677330b77dad243` |
| `native/reliquary/rendered/reliquary-clue.png` | `a705754ecd150665adb4979015972d43d925f2d0220acab1c19c1c6af2045c3e` |
| `native/reliquary/rendered/reliquary-revealed.png` | `6d8690e8bf16185606b2f721a3a53e6cd26e670a779896367b26971794315ae0` |
| `native/reliquary/rendered/reliquary-collected.png` | `9cd96cdddbc61c8fcb88cd58f1b0071e5f6584212308f9b07c0dd6125759a02d` |

Two superseded reviewer probe-iteration runs (`3acf3a0c...`, `d233a398...`) stopped cleanly and were superseded by the clean auto-deleted passing run `8d7c2a34b928492eb6d09246e3dd2fe0`.

Storage job closed 3acf3a0c4e014f41b39e3066e0c80a71 complete

Storage job closed d233a39862fe4831a561ac17cb0b8134 complete

<a id="r59-reliquary-landed"></a>

## R59 verified integration

**INTEGRATED.** The reviewed `2f076bd71d22b8667f3d2c10545b8f19b5f121aa` landed at `b4e8d2becef38a118e133569e2060f2acafc7421`. Verification used `cbd75b03..f9fe87813b1e6e085cc98a695c29bd8daa4b3d6f` (tree `7c863a8cc2426f236b89a6a405aeb3651af8b922`). All files outside `docs/` are identical at the verified and landed heads. The shared setup helper preserves both the earlier formation position parameter and the Reliquary test's regional anchor.

Cold import and 685/685 GUT passed across 76 scripts with 34,122 assertions. The 335-file Windows Player exclusion audit and isolated boot passed. Both native arms revealed the clue through normal input, broke the cache with Staff and retained the same 11-currency pickup exactly once after reopening. The receipt, the original 20-check counterexample retest and all three rendered captures match the independent evidence above byte for byte. The eleven Architect, Gravity Weaver and Warhammer overlap arms retained their earlier native results.

| Evidence under `.qa-evidence/R59/verified/` | SHA-256 |
|---|---|
| `gut.xml` | `830f918681346094f8ec3bfc9862369ec129c94539392eb21489b698c4440eea` |
| `player-manifest.txt` | `5f003394ed7bd3e88b6d25ab536ff4ad6cbe8877ff540f92ceda76dbae512e92` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native/reliquary.json` | `f1dccad08986e897a659ed4779489e7de077436e8e1018ad8677330b77dad243` |
| `counterexample.log` | `cbfaa5a54035c13be01ab01ed218f3059db327e2c7ea99a7a2de30ffa03eeeefe` |
| `summary.json` | `df9526741172ec835b51972febaeacb7ddb807aff6d8090639eff5ed9c2c15f4` |
| `verified-native/summary.json` | `1bedf1102ab28e299c88d5869e4b774a9cd03ac965ee9e59966ff7c70ab82b95` |

Independent C24 package closure verified the landed composition. The reviewed and composed branches retain their exact commits and their cited evidence remains outside the two clean linked checkouts. Inspection found only regenerable caches and no held jobs at either path. [C24 package closure](C24.md#c24-closure-disposition)

Storage worktree closed 2f076bd71d22b8667f3d2c10545b8f19b5f121aa D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R50\reliquary-worktree

Storage worktree closed f9fe87813b1e6e085cc98a695c29bd8daa4b3d6f D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R59\reliquary-composition-worktree
