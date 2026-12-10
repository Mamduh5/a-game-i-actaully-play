# Independent Review — 2026-12-10 (Antigravity / Gemini, Batch 8 — WP27 R301 and C11 R300)

- **Reviewer:** Antigravity / Gemini (independent non-writing reviewer)
- **Writer:** Codex
- **Date:** 2026-12-10
- **Reviewed candidates:**
  - **`WP27` `R301`:** `1d7e3c63063a1b14d6d31651672b6ef84678dd96..b4319c6d98e58293d04f8ab51c159ee66aeeda58` (tree `88bd8ce542710d4066f58c17af491f42e9a24980`, `work/r301-wp27-hunter-earnings`, test-only)
  - **`C11` `R300`:** `f3ca59bd6284b2bf08845f8d9d06121e1161cf86..1935e28a770337042d7488fadba47711fa75c944` (tree `1829b804b157b49f1ab639a3a3d71bb64178a723`, `work/r300-c11-blade-tempest`)
- **Authoritative evidence root:** `.qa-evidence/REVIEW-2026-12-10-antigravity-8/`
- **Governing contracts:** [WP27 acceptance card](../IMPLEMENTATION_PLAN.md#wp27) · [Hunter rewards](../GDS.md#gds-hunters) · [QA53](../QAS.md#qas-scenarios) · [C11 acceptance card](../IMPLEMENTATION_PLAN.md#c11) · [Blade Tempest](../GDS.md#evolution-e01a) · [Transformation contract](../TDS.md#tds-transform)

## Summary of Dispositions

| Review scope | Candidate | Verdict | Notes |
|---|---|---|---|
| **WP27 `R301`** (Repeated Hunter-source earnings) | `1d7e3c63..b4319c6d` (tree `88bd8ce5`) | **APPROVED FOR INTEGRATION** | Test-only (`tests/unit/test_starter_encounter.gd`, `0` production/Player diff vs `R298`). `7/7` writer SHA-256 digests verified; independently passed clean-archive **`875/875` GUT** (`0` failures, `r301-gut-2/gut.xml`) + **`1/1` independent adversarial test** (`9d353f3f`: undefeated post-Collapse Erasure Hunter arrival & final-arena retirement award zero fake currency/XP and reopen `CLEAR` at `0`). |
| **C11 `R300`** (Blade Tempest Evolution, recipe 18) | `f3ca59bd..1935e28a` (tree `1829b804`) | **APPROVED FOR INTEGRATION** | `32/32` `writer-evidence.json` + `7/7` table SHA-256 digests and `3/3` stamped Dev binaries exact (`fa8f2514..1935e28a` changes only `c11_blade_tempest_probe.gd`). Independently passed clean-archive **`876/876` GUT** (`0` failures), **`3/3` independent adversarial tests** (`1bdaa143`, `370` assertions: catalog `first_opening_recipe` validation + legacy `PartyProgression.reopen` isolation, unpaid revolution + radial wall obstruction + shared 24-tick dual-ring contact interval, Spatial Reach 5 outer-edge + clockwise Force + outer Echo Strike + Razor Momentum acceleration), clean stock Windows Player cold boot (`d69f33d3`), and **both rendered native Windows two-peer caster rooms** (`host` `9ce0f78b` & `guest` `77feb9cb`) with all 6 PNGs visually verified and strict personal cold recipe isolation. |

<a id="wp27-r301-disposition"></a>

## WP27 `R301` — Repeated Hunter-Source Earnings

**Disposition: APPROVED FOR INTEGRATION (`1d7e3c63..b4319c6d`).**

- **Diff & provenance audit:** Verified commit `b4319c6d98e58293d04f8ab51c159ee66aeeda58` matches tree `88bd8ce542710d4066f58c17af491f42e9a24980`. Exclusive diff touches only `tests/unit/test_starter_encounter.gd` (`+91` lines, `0` production/Dev/Player diff vs integrated `R298`). Verified **`7/7`** writer SHA-256 digests under `.qa-evidence/R301/` (`0` mismatches).
- **Test audit:** `test_each_fresh_typed_hunter_defeat_credits_full_fixture_earnings_once` covers both `UNRAVELLING` and `ERASURE` schedules, stages the quiet lead-in once, closes every tick between defeat 1 and defeat 2 while servicing ordinary currency, confirms distinct `earning.occurrence`, full `7` Common Currency and `112` XP per defeat, unchanged post-defeat award count, orderly quit settlement, cold reopen (`CLEAR`, balance `14`), confirmed/altered amount checks (`7` vs `8`), and cold retry preserving balance `14` and ledger generation.
- **Independent verification:**
  - Clean-archive full GUT on exact `b4319c6d`: **`875/875` tests passed (`0` failures, `0` errors)** (`r301-gut-2/gut.xml`).
  - Independent adversarial test (`test_adv_r301_hunter_earnings.gd`, Storage job `9d353f3fdfe84a7bb8b5e9e57a4a5647`, `complete`, **`1/1` passed**): spawns a post-Collapse `HunterKind.ERASURE` arrival alive without defeating it, asserts `0` currency and `0` XP awarded, transitions the player through the open normal final gateway into `RunSetup.FINAL_REALM` (retiring the Overworld Hunter), and confirms retirement grants `0` fake kill currency / `0` XP and cold reopen stays `CLEAR` at `0`.

<a id="c11-r300-disposition"></a>

## C11 `R300` — Blade Tempest Evolution (Recipe 18)

**Disposition: APPROVED FOR INTEGRATION (`f3ca59bd..1935e28a`).**

### 1. Code, Spec, Provenance, and Binary Audit

- Verified commit `1935e28a770337042d7488fadba47711fa75c944` matches tree `1829b804b157b49f1ab639a3a3d71bb64178a723`, and `fa8f2514..1935e28a` changes only `dev/fixtures/c11_blade_tempest_probe.gd` (all production, test, and Player inputs match verified `fa8f2514` byte-for-byte).
- Verified **`7/7`** table hashes in `docs/records/C11.md`, **`32/32`** hashes inside `.qa-evidence/R300/writer-evidence.json` (`0` mismatches), and all **`3/3`** stamped Windows Dev binaries under `%LOCALAPPDATA%\AGIP-QA\R300\build-1935e28a\dispatch\` against `dispatch-source.json`.
- Audited all 14 changed files against [GDS E01A](../GDS.md#evolution-e01a) and [TDS §3 Transformation contract](../TDS.md#tds-transform):
  - `CatalogEntry`/`CatalogDefinition`/`DefinitionCatalog` add `first_opening_recipe: int` (rejecting `< 0` and positive values on non-Evolution/non-Fusion entries); `starter_roster.tres` adds `E01A` (`P01` + `P05` `battle_tempo`, `first_opening_recipe = 18`) while keeping `revision` unchanged so historical recipes `1..17` remain completely compatible.
  - `PartyProgression.begin`/`reopen` and `RunRewardQueue.begin`/`_can_transform`/`_valid_bonus_rotation` gate `first_opening_recipe > _opening_recipe`, keeping legacy recipes `0..17` isolated from `E01A` offers and refusing `E01A` snapshots on legacy reopen.
  - `SoloStarterRun` (`OPENING_VERSION = 18`) replaces fixed version allowlists with `version >= WORLD_SCALING_VERSION` and `version == TRANSMUTATION_RESONANCE_VERSION or version >= SCALED_TRANSMUTATION_VERSION` so recipe 18 preserves world scaling, Transmutation Resonance, and all prior opening behaviors.
  - `SpinningBlade` enables the radius-50 counter-rotating outer pair (`_blade_phase` quarter-turn offset, opposite direction) only at the next paid revolution (`_start_cycle`), shares a single paid activation, Sword counter, target-life 24-tick contact interval, per-ring Spatial Reach reference geometry, counter-rotating ring-relative Force heading, and outer-ring Echo Strike chords.

### 2. Independent Verification Executed

1. **Clean-archive full GUT (`1935e28a`, `r300-gut/gut.xml`):** **`876/876` tests passed (`0` failures, `0` errors)**.
2. **Independent adversarial suite (`test_adv_r300_blade_tempest.gd`, Storage job `1bdaa143323a4120ac5f82af010f2105`, `complete`, `3/3` tests, `370` assertions, `0` failures):**
   - *Catalog validation & legacy isolation:* negative `first_opening_recipe` and positive value on `POWER` (`P01`) fail `DefinitionCatalog.is_valid()`; negative `opening_recipe` rejected by `PartyProgression.begin`; recipe 18 offers and applies `E01A` and reopens via `PartyProgression.reopen(..., 18)` while `reopen(..., 17)` and default `reopen(...)` refuse the `E01A` snapshot; recipe 17 never offers `E01A`; `opening_has_transmutation_resonance` preserves recipes `10..18`.
   - *Unpaid revolution, radial outer obstruction, and simultaneous dual-ring contact:* wall at `x = 46` separating inner `42` from outer `50` hides blocked outer blades and deals `0` hits behind the wall; exhausting mana before tick `61` produces `0` visible blades, `0` hits, and `0` Sword counter increments during ticks `61..120`; large dual-ring target strictly enforces the shared `24`-tick contact interval across both rings.
   - *Spatial Reach 5 + Force (`R03`) + Echo Strike (`P10`) + Razor Momentum:* verified expanded radii (`58.8` inner / `70.0` outer), outer-only target at `(8, 72)` hit with Spatial Reach 5 Outer Edge damage bonus (`> 12.00`), clockwise (`+x`) Force displacement confirming counter-rotation, outer-ring Weapon Echo Strike releasing at exact `outer_hit_tick + 24` onto a replacement target at the vacated outer chord, single Sword counter through Echo release, and Razor Momentum stack triggered by the outer hit accelerating revolution 2 before tick `50`.
3. **Clean stock Windows Player cold boot (Storage job `d69f33d32b85490d9c4df56c3a43fe33`, `complete`):**
   - Executed `%LOCALAPPDATA%\AGIP-QA\R300\build-fa8f2514\player\game.exe --headless -- --agip-exit-after-boot` (identical Player inputs to `1935e28a`): confirmed `debug_build=false flavor=player has_dev_fixtures=false has_gut=false has_mcp_runtime=false has_tests=false renderer=gl_compatibility`.
4. **Independent rendered native Windows two-peer verification (`R300/verify_blade_tempest.py` on stamped `build-1935e28a`):**
   - **`host` caster (Storage job `9ce0f78b688a40c99e509c7f7c905555`, `complete`):** `alice` selected `Blade Tempest · Evolution` in offer `18` (`recipe: 18, form: E01A, blade: 5, tempo: 2, fixture_grants: 17`); host viewed `inner: 2, outer: 2` (`verified: true`), guest viewed `inner: 2, outer: 1` (`verified: false`); ordinary `host-first` return cleared both profiles; cold read confirmed `alice` `verified: true, unknown: false, clear: true, pending: 0` and `bob` `verified: false, unknown: true, clear: true, pending: 0`.
   - **`guest` caster (Storage job `77feb9cb7bb74ff0b4e43beb203777f8`, `complete`):** `bob` selected `Blade Tempest · Evolution` in offer `21` (`recipe: 18, form: E01A, blade: 5, tempo: 1, fixture_grants: 20`); host viewed `inner: 1, outer: 2` (`verified: false`), guest viewed `inner: 1, outer: 1` (`verified: true`); ordinary `host-first` return cleared both profiles; cold read confirmed `alice` `verified: false, unknown: true, clear: true, pending: 0` and `bob` `verified: true, unknown: false, clear: true, pending: 0`.
   - Visually inspected all 6 rendered `1280×720` captures (`host-tempest-reward.png`, `guest-tempest-reward.png`, and both `host`/`guest` `tempest-orbits.png` frames): confirmed normal `Power reward` panel displaying `Blade Tempest · Evolution`, four interlocking staggered blades around the caster, scoped remote visibility, and clean HUD.

### 3. Storage Reconciliation Note

- Interrupted reviewer job `51fd26495e4745abb114e05f3604c35f` (an earlier Player cold-boot attempt that passed `--smoke-boot` instead of `--agip-exit-after-boot` and was cancelled) is reconciled as `failed` under this record and superseded by completed job `d69f33d32b85490d9c4df56c3a43fe33`.

Storage job closed 51fd26495e4745abb114e05f3604c35f failed

### 4. Independent Evidence Digests (`.qa-evidence/REVIEW-2026-12-10-antigravity-8/`)

| Artifact | SHA-256 |
|---|---|
| `batch8-integrity.json` | `f7836e7e98c78741e91f91a7f4a65e704e9e3a0552c757cde6733f5e39961fc2` |
| `r301-gut-2/gut.xml` | `532f6feed84a9db08e6d873116b1388f8824a8c9bcd4ad11b6129cfdcdf85a66` |
| `r301-adv-3/test_adv_r301_hunter_earnings.xml` | `2a7bc9163d6f3e8b8bd2fe03e7a6affadc6b157f6b51fd2eb57df901afd7d179` |
| `r301-adv-3/test_adv_r301_hunter_earnings.log` | `5ca2b097aef10b2a173823d22be1ac3669deef3f796467926423e54f01818a2e` |
| `r300-gut/gut.xml` | `8c0a0c29176fbb99feb3b67449fb9ef5ef03566df974925aa16a346e4f6e7ab4` |
| `r300-adv-4/test_adv_r300_blade_tempest.xml` | `4fe95abe60b3251e24d951523b1c134a616c53f8b84d6519131155879853ce48` |
| `r300-adv-4/test_adv_r300_blade_tempest.log` | `baefed0587812903e4e1d32da1aa866ae7c3caea8834549cadae8efd77c57159` |
| `r300-player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `r300-native-host/tempest-review.json` | `6336bbfd9d14f643e4f0d1c3e51d2b95e53e0f1c2488efff2952b60d6e2c8196` |
| `r300-native-host/alice-host-tempest-reward.png` | `bd84a12d1c0765c5a5ea03078edf391864c48f356ea9337db400aa16772cdba7` |
| `r300-native-host/alice-host-tempest-orbits.png` | `dcd130370dfd8f0a9ae0ae52b417bae4ae3e0c0607256c5c14019148f9f8d88c` |
| `r300-native-host/alice-guest-tempest-orbits.png` | `4e86fe2f296c1a1e6ef12fc16f11306424b3e30009d508241bb10d84c0e31de3` |
| `r300-native-guest/tempest-review.json` | `796e25165e1bfd1c2bac2158b6b3582b197357e3a7a7f36d2cabec474dda437b` |
| `r300-native-guest/alice-guest-tempest-reward.png` | `4961b3f6cb2aa823f5214ddc744ea3f5e868124929ebed0315dfc945c890191e` |
| `r300-native-guest/alice-host-tempest-orbits.png` | `5d3fdffe9abde280e0bfac87146566a973f5dc12f904197f57efe3b99ab93a56` |
| `r300-native-guest/alice-guest-tempest-orbits.png` | `b577f56d46a0a88ffb4c682940b24ad3ee62d989818d19f9dc6202210b193b8e` |
