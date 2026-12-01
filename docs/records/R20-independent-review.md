# R20 Independent Review (Antigravity/Gemini)

- **Reviewer:** Antigravity / Gemini (regular non-writing independent reviewer, resumed 2026-12-01)
- **Date:** 2026-12-01
- **Pinned engine:** Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`, isolated per-run `APPDATA`/`LOCALAPPDATA`/`USERPROFILE`
- **Reviewer evidence root:** `.qa-evidence/r20-antigravity-review/`
- **Reviewer evidence manifest:** `.qa-evidence/r20-antigravity-review/evidence.sha256` (**1,683 files**, SHA-256 `f223afd926de51ae26e431add77d7cc703f20360a587c7ee6d609e8e48d22921`)
- **Comparison `dev` audit head:** `5a63d98ce212ee74d8beb7f364bc56f90087753c` (subsequent concurrent R21 offline documentation/oracle commits through `de4638be03caf1da5a14ffcfa275ef2ddd8ab9ac` left `src/`, `tests/`, `dev/`, and the 15 queued R20 heads untouched; see [R21 offline handoff](DEV-PARALLEL-R21.md))

<a id="reconciliation"></a>

## 1. Temporary Codex review reconciliation (R13–R19)

Before reviewing new candidates, Antigravity reconciled all three temporary Codex review batches (`R13–R16`, `R17–R18`, `R19`; **82 total dispositions**) against `dev`, permanent package records under `docs/records/`, and the raw reviewer and writer SHA-256 manifests on disk:

- **Temporary reviewer evidence manifests (3,501/3,501 files verified, 0 missing, 0 mismatches):**
  - `.qa-evidence/temporary-codex-review-2026-11-30/evidence.sha256` — 589/589 files verified (manifest SHA-256 `d835c9a425980ae818b64eb04453cccc57c7e0d9f479fb4dd14242164aeb01fc`).
  - `.qa-evidence/r17-r18-codex-review/evidence.sha256` — 1,474/1,474 files verified (manifest SHA-256 `603d8be2ab3ee5ac95d2f3d6c4e3e10c5cd332f4bd85970c157655b938d672cb`).
  - `.qa-evidence/r19-codex-review/evidence.sha256` — 1,438/1,438 files verified (manifest SHA-256 `a28d0cb1dae0f3d5136feffcdb5180b985df167de462ad02272be2bb897fa85e`).
- **Pending R20 writer evidence manifests (2,228/2,228 files verified across all 17 manifests, 0 missing, 0 mismatches).**
- **Branch ancestry audit (`git merge-base --is-ancestor`):** Confirmed zero blocked R19 `CHANGES REQUIRED` commits (`4cc214e`, `273cbf3`, `de95887`, `89f552c`) entered `dev`, and none of the 17 pending R20 commits were prematurely merged into `dev`.
- **Disposition preservation & doc reconciliation:** All valid temporary Codex approvals across R13–R19 are preserved. One minor stale text entry in `docs/IMPLEMENTATION_PLAN.md` (lines 345 & 382 still showing `C08` Sword Echo `0674748` as `REVIEW REQUIRED` despite R19 approval and integration at `38361bf`) is reconciled alongside this review.

<a id="dev-cross-model-audit"></a>

## 2. Selective cross-model audit on `dev` (`5a63d98`)

Antigravity independently checked out a clean archive of `dev` `5a63d98ce212ee74d8beb7f364bc56f90087753c` (`dev_audit/`) and ran:

- Pinned Godot 4.7 cold import, **578/578 GUT** (**28,810 assertions**, exact declared inventory match, 0 script load errors; `dev_audit/gut.xml` `b362b69cead4...`), and **309-file `Windows Player`** exclusion audit & clean isolated headless boot.
- Independent Python oracle verification: `tools/qualification/test_wp18_return_trace.py`, `tools/qualification/verify_wp04_amounts.py`, and `tools/qualification/verify_wp04_ledgers.py` — all exited 0 (`dev_audit/{wp18-return-trace-unit,wp04-amounts,wp04-ledgers}.log`).
- Independent cross-model adversarial GDScript suite (`dev_audit/probe-dev_cross_model_audit.log`, **4/4 tests, 2,455 assertions, 0 failures**):
  1. **Numerical correctness (`WP04`/`WP18` `fa1513c`):** Verified exact integral posting fast paths and error-bound guardrails across mixed integral/fractional inputs.
  2. **Shared optional recipient-cue byte cap (`32b7b9b` + integrated `C05`/`C08`/`C09`/`C10` codecs):** Verified all 15 `OPTIONAL_CUES` across 400 consecutive byte budgets retain byte-identical mandatory snapshots and fail closed when mandatory payloads exceed the cap.
  3. **Multiplayer security & admission boundaries (`WP23` `d68a235`, `8cee837`):** Verified sealed local identity publication and guest deadline fencing when link polling crosses the deadline with simultaneous `READY` + frame arrival.
  4. **Spatial/combat determinism (`f51dad8`):** Verified tied creature contact resolution is invariant across arrival/enumeration permutations.
- **No previously approved temporary disposition is reopened.**

<a id="wp23-o3"></a>

### Non-blocking cross-model observation: `WP23-O3` (Low/Medium — `ProfileStore.latest_ordinary_session()` ordering)

- **Location:** `src/profile/profile_store.gd` (`latest_ordinary_session()`).
- **Observation:** The query selects the latest ordinary session receipt using `ORDER BY operation DESC LIMIT 1` instead of `ORDER BY generation DESC LIMIT 1`.
- **Empirical reproduction (`dev_audit/probe-dev_cross_model_audit.log` on `dev` `5a63d98`):** When `run-1` is prepared at generation 0 (`session_number=1`), an unrelated commit advances to generation 1, `run-2` (`session_number=2`) opens and settles at generations 2–3, and then `run-1` opens at generation 4, `ProfileOrdinarySession.reopen_status(store)` returns `CLEAR (1)` instead of `POSSIBLE_EXPOSURE (2)` because lexicographic `operation` ordering ranks `0000000000000000002/.../settled > 0000000000000000001/.../open` despite `run-1` having the strictly newer ledger generation (`4 > 3`).
- **Severity & blocking scope:** Non-blocking for all approved single-run solo flows (`Main` only opens one `SoloStarterRun` at a time with monotonic `session_number`), so it does not reopen earlier approvals or block `WP21-SO1`. Because `receipts.generation` is `INTEGER NOT NULL UNIQUE`, update `latest_ordinary_session()` to `ORDER BY generation DESC LIMIT 1` (with a focused out-of-order regression test) before multi-run or WP24 recovery composition.

<a id="exact-dispositions"></a>

## 3. Exact R20 independent dispositions (15 assignments / 17 candidate commits)

All **15** pending R20 review assignments (including both follow-up rehearsals, **17** candidate commits in total) were independently verified from clean `git archive` checkouts under pinned Godot `4.7.stable.official.5b4e0cb0f`, with exact GUT inventories, `Windows Player` pack exclusion audits and isolated boots, negative counterexamples or adversarial GDScript probes, native `Windows Dev` fixtures / private-loopback authenticated peer matrices, and visual inspection of `960×540` rendered captures.

| # | Package & scope | Exact base → head | Independent verdict | Core independent checks |
|---|---|---|---|---|
| 1 | [WP21-SO1 solo opening attempt & input fence](#wp21-so1) | `4cc214e..920f365340010478012aa6ad16f1c9a31aa5187b` (rehearsal `273cbf3..625804adfbff0196a85ea3eb089df4beb4879b5f`) | **APPROVED WITH NON-BLOCKING LIMITATIONS** (closes `WP21-SO1`) | `546/546` & `553/553` GUT, `299`/`303` Player, `so1_adversarial` (45 asserts) + R19 `opening_owners` (118 asserts), native headless/rendered openings & cold reads |
| 2 | [WP23 host admission clock after polling](#wp23-host-clock) | `f4f3feb..aa6e909ce62a58536f2e3fa77e3d0559d09cfe0e` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `579/579` GUT, `309` Player, `wp23_host_clock_adv` (27 asserts), negative base `f4f3feb` (`rc=1`), byte-identical scheduled & earned-owned native exchanges |
| 3 | [C24 partial motion contact times](#c24-interval) | `86bb5a4..b10e3d8dc4e5d2040b5aa6a88656dbaff0f8118c` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `571/571` GUT, `303` Player, algebraic audit of `ExactContact.in_interval`, `c24_interval_adv` (34 asserts), matched Pillar `impact`/`route` pairs |
| 4 | [WP18 expanded party load across three active realms](#wp18-load) | `9f1ad79..b68abfe256bd8c9b945a8d6500a611cf79d5269e` | **APPROVED WITH NON-BLOCKING LIMITATIONS** (`NF-04`/capacity OPEN) | `578/578` GUT, `309` Player, 16-run `verify_wp18_expanded_load.py`, byte-identical quiet (`63555b7f...`) & dense (`f8858263...`) traces, inspected `party.png` |
| 5 | [C05-LF3 Living Formation & Pillar catalog load](#c05-lf3) | `de95887..740cb12e308889b3dc19c8d18340c19818c25e2a` | **APPROVED WITH NON-BLOCKING LIMITATIONS** (closes `C05-LF3`) | `546/546` GUT, `301` Player, negative base `de95887` reproduced errors, direct Pillar (`route`/`impact`) & Formation (4 arms) matched with 0 errors/warnings |
| 6 | [WP25 playable solo Observatory](#wp25-obs) | `06d8333..b88d74a23feef96b6175f0ab12e4c6c5138a0c61` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `551/551` GUT, `299` Player, `wp25_obs_adv` (41 asserts), 4 native Observatory routes + cold reads (`entry_tick=834/836`, `bal=6`, `clear=true`), 4 PNGs |
| 7 | [C10-BF1 bounded Bloodfire witness phases](#c10-bf1) | `89f552c..ff418de84a5ce7b1702444bd12a19f1a6cc65545` (rehearsal `e140453..e168557bfbeceead2f9aeb23870ba5a5d3e83e9c`) | **APPROVED WITH NON-BLOCKING LIMITATIONS** (closes `C10-BF1`) | `544/544` & `547/547` GUT, `299`/`301` Player, byte-identical 20-case `--lingering` matrices (`dde99d35...`), 4 delayed-launch controls each, 3 Transmutation pairs |
| 8 | [C10 four base powers & arena transfer](#c10-landing) | `cdd51c4..ee05d922b72010a633173e9612a622ebea587a64` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `565/565` GUT, `305` Player, `c10_landing_adv` (38 asserts: partial charge, in-flight shard retirement, repeated storage refusal), gateway + 4 C10 native pairs |
| 9 | [C04 Manifest Guardian & arena transfer](#c04-guardian-gw) | `67ce63e..ee7fc73f1d2ce3faee005d657fd2ee4c9d97c02d` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `573/573` GUT, `305` Player, `c04_guardian_gw_adv` (634 asserts: 2 Summoners, dormant Guardian, stale/foreign rejection, arena recast), negative base `67ce63e` (`rc=1`), 3 Guardian pairs |
| 10 | [C09 Recovery Surge authenticated roles](#c09-recovery-peers) | `94630ce..1763492485ce8d177bc2345fddbfebc84ebfeed1` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `551/551` GUT, `299` Player, byte-identical 6-pair `matrix.json` (`c6dcb4ea...`), 12 valid PNGs, inspected `rendered-guest-surge/recovery-surge-61.png` |
| 11 | [C05 H08 authenticated Transmutation](#c05-trans-peers) | `738eae0..7c87ca3c68bb70784e41e5eb3864fc26ac8abb4a` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `568/568` GUT, `303` Player, byte-identical 6-pair `matrix.json` (`1dc44803...`), 12 valid PNGs, inspected `rendered-guest-spread/transmutation-peer-32.png` |
| 12 | [C08 Convergent Aim authenticated roles](#c08-aim-peers) | `e69f695..78d4cbb06a50f136739f42f896861e2a408dd669` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `571/571` GUT, `305` Player, byte-identical 8-pair `matrix.json` (`cf664451...`), 16 valid PNGs, inspected `rendered-guest-split/quills-12.png` |
| 13 | [C09 Bloom Convergence authenticated roles](#c09-bloom-peers) | `e69f695..a72f1ee8694df3af25df87205d1ab39116a3004a` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `571/571` GUT, `305` Player, byte-identical 10-pair `matrix.json` (`06f12d68...`), 20 valid PNGs, inspected `rendered-guest-convergent-kill/bloom-peer-5.png` |
| 14 | [WP21 Enduring Influence authenticated roles](#wp21-enduring-peers) | `d2faa40..ad7fe483680a7e83c2e9df06ac4998152453775f` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `578/578` GUT, `309` Player, byte-identical 8-pair `matrix.json` (`e1790b70...`), 8 valid PNGs, inspected `rendered-guest-steady/enduring-211.png` |
| 15 | [WP21 Geometry of Impact authenticated roles](#wp21-impact-peers) | `ad1e4ec..76eb52dc4cb9efc626a3f3b6cf5375339a8fbcdb` | **APPROVED WITH NON-BLOCKING LIMITATIONS** | `578/578` GUT, `309` Player, byte-identical 10-pair `matrix.json` (`284ccc73...`), 10 valid PNGs, inspected `rendered-guest-force/impact-61.png` |

---

## 4. Per-candidate verification notes & retained limits

<a id="wp21-so1"></a>

### 1. WP21-SO1 solo opening attempt & input fence (`920f365` + rehearsal `625804a`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS** (closes **`WP21-SO1`** on both `920f365340010478012aa6ad16f1c9a31aa5187b` and combined discovery rehearsal `625804adfbff0196a85ea3eb089df4beb4879b5f`).
- **Independent checks (`wp21_so1/`, `wp21_so1_reh/`):**
  - `920f365`: Cold import, **546/546 GUT** (26,210 assertions, `gut.xml` `a33f83c22cab...`), 299-file Player audit & clean boot. Independent `so1_adversarial` probe (**2/2 tests, 45 assertions**, log `aec8a2d73758...`) verified reciprocal lost ACK with hidden lookup, intervening unrelated SQLite commit between competing authorities, losing authority quit during the winner's live session without settling the winner's marker, and legacy null-opening refusal. Unchanged R19 `opening_owners.gd` passed (**4/4 tests, 118 assertions**, log `feb2bd646da8...`). Headless & `960×540` rendered `wp21_solo_opening_probe` + separate-process `read-solo` matched exact image/state hashes (`generation=2`, `tick=0`); visually inspected `wp21_so1/native/opening-rendered/ordinary-opening.png`.
  - `625804a`: Cold import, **553/553 GUT** (26,643 assertions, `gut.xml` `2eea67c1453b...`), 303-file Player audit & clean boot; both `so1_adversarial` (45 asserts) and R19 `opening_owners.gd` (118 asserts) plus headless `wp21_solo_opening_probe` + cold `read-solo` passed.
- **Retained limits:** Accepted-input suffix replay, signed discovery issuance, production signer custody, WP24 recovery, and `WP23-O3` hardening remain open.

<a id="wp23-host-clock"></a>

### 2. WP23 host admission clock after polling (`aa6e909`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`wp23_host_clock/`):** Cold import, **579/579 GUT** (28,817 assertions, `gut.xml` `04362f01178a...`), 309-file Player audit & clean boot. Negative base check on `f4f3feb` with overlaid `test_native_peer_admission.gd` failed as expected (`rc=1`). Independent `wp23_host_clock_adv` probe (**2/2 tests, 27 assertions**, log `71bd781ba21f...`) verified post-poll `CONNECT` clock sampling, rejection of a `PROOF` arriving on a poll that crosses the deadline, and survival + reliable command flow after timely `ACK` and subsequent clock advancement. Both authenticated private-loopback native exchanges passed with byte-identical receipts matching the writer record (`scheduled`: `2281222cbf67532cf834260d9274b20257705f677ac595cbd14d484e7e358cf4`; `earned-owned`: `be55060919d04cad950fb241cb5bd9adb431dd6f5d1f73a30e59dc23861afecf`).
- **Retained limits:** Private loopback scope; application-owned cooperative entry, WP24 original-host recovery, `WP23-O3` hardening, and WP23 completion retain their gates.

<a id="c24-interval"></a>

### 3. C24 partial motion contact times (`b10e3d8`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`c24_interval/`):** Audited `ExactContact.in_interval` exact integer polynomial re-parametrization for both decreasing and increasing roots. Cold import, **571/571 GUT** (28,377 assertions, `gut.xml` `009a35ea34d8...`), 303-file Player audit & clean boot. Independent `c24_interval_adv` probe (**2/2 tests, 34 assertions**, log `d9b6231c737e...`) confirmed unequal intervals `[0, 0.5]` and `[0.25, 0.75]` map the same irrational contact equal to the full-tick root, expanding-front increasing roots match, `s = 0.0` maps to `first`, `s = 1.0` normalizes to `tick + 1`, invalid/uncertifiable bounds fail closed, and geometry-revision mutation triggers clean resampling. Native `c24_pillar_probe` `impact` and `route` matched across headless and rendered modes.
- **Retained limits:** Live concurrent chronological stepping, causal resampling owner, creature HP/control effects, durable pickups, and `C25`/`C26` prerequisites remain open.

<a id="wp18-load"></a>

### 4. WP18 expanded party load across three active realms (`b68abfe`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS** (measurement harness & offscreen-equivalence baseline accepted; **60 Hz dense capacity and `NF-04` remain OPEN**).
- **Independent checks (`wp18_load/`):** Cold import, **578/578 GUT** (28,810 assertions, `gut.xml` `be8ab49414c2...`), 309-file Player audit & clean boot. Audited `tools/qualification/verify_wp18_expanded_load.py` and executed the full sequential 16-run matrix (`--repeats 3`, 4 warmups + 12 measured alternating headless/rendered runs; `wp18_load/native/expanded/timing.csv` `15e5deee918c...`, `conditions.json` `a1a10b258935...`). All 16 runs produced byte-identical authority traces matching writer digests (`quiet`: `63555b7f926526116c1c8a2dc7bf60c8060567e0954136ec19d1012c60b0ab35`; `dense`: `f8858263b6b3b24668dd7a2799e7b7efa8b8e9e10c0e38ffdbd5f0da530e61a3`), with all 3 active realms (`overworld` 609, `silent_garden` 480, `inverted_archive` 480) and all 4 player producers (`W05`, `W09`, `P02`, `P04`) exercised; visually inspected `3-dense-rendered/party.png`.
- **Independent measured p95 medians (ms, 3 run pairs):** Quiet 14 bodies — headless tick `9.775`, rendered tick `9.360`, projection `2.249`, frame interval `12.889`. Dense 50 bodies — headless tick `31.953`, rendered tick `30.457`, projection `3.853`, frame interval `247.717` (14 sampled intervals/120 ticks, worst `282.527 ms`).
- **Non-blocking verifier nits:** `verify_wp18_expanded_load.py` resolves `executable.with_suffix(".pck")` (requires `game.exe`, not `game.console.exe`) and checks `party.png` size `> 24` bytes rather than PNG magic bytes.
- **Retained limits:** Dense 60 Hz capacity, authenticated split peers, authored-world replay, `NF-04`, and `WP27`/`C27` gates remain open; event advancement stays disabled.

<a id="c05-lf3"></a>

### 5. C05-LF3 Living Formation & Pillar catalog load (`740cb12`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS** (closes **`C05-LF3`**).
- **Independent checks (`c05_lf3/`):** Cold import, **546/546 GUT** (26,270 assertions, `gut.xml` `ff67f8c3df23...`), 301-file Player audit & clean boot. Negative reproduction on base `de95887` confirmed direct `c24_pillar_probe.tscn` startup emits script load errors (`c05_lf3/neg-base-pillar.log`). On `740cb12`, direct `c24_pillar_probe` (`route`, `impact`) and `c05_formation_probe` (`formation`, `occupied`, `rescue`, `recast`) passed in both headless and `960×540` rendered modes with **zero `ERROR:`, `SCRIPT ERROR:`, or `WARNING:` diagnostics** and matching headless/rendered receipts; visually inspected `pillar-route-rendered/stopped.png` and `form-formation-rendered/formation.png`.
- **Retained limits:** Isolated composition branch; ordinary Architect acquisition, Structural Resonance, and full `C05` qualification remain open.

<a id="wp25-obs"></a>

### 6. WP25 playable solo Observatory (`b88d74a`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`wp25_obs/`):** Cold import, **551/551 GUT** (27,256 assertions, `gut.xml` `a4c6b9ee1084...`), 299-file Player audit & clean boot. Independent `wp25_obs_adv` probe (**1/1 test, 41 assertions**, log `9641f03e3770...`) confirmed distant conduit turn refusal, premature gate click refusal before alignment, alignment + held SQLite write retry, empty `view.observatory` immediately after arena entry even before Collapse tick, and full 600-tick arena preparation clock. All four native `wp25_live_observatory_probe` runs (`early-headless` `entry_tick=834`, `early-rendered` `entry_tick=836`, `closed-headless` seed 0, `closed-rendered` seed 0) plus separate-process cold `read-solo` (`balance=6`, `clear=true`) passed; visually inspected `inscription.png`, `aligned.png`, `early-arena.png`, and `no-gateway.png`.
- **Retained limits:** Solo shell scope; cooperative Observatory entry, authored arena outcomes, recovery, and `WP28`/`C26` gates remain open.

<a id="c10-bf1"></a>

### 7. C10-BF1 bounded Bloodfire witness phases (`ff418de` + rehearsal `e168557`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS** (closes **`C10-BF1`** on both `ff418de84a5ce7b1702444bd12a19f1a6cc65545` and H08 rehearsal `e168557bfbeceead2f9aeb23870ba5a5d3e83e9c`).
- **Independent checks (`c10_bf1/`, `c10_bf1_reh/`):**
  - `ff418de`: Cold import, **544/544 GUT** (26,184 assertions, `gut.xml` `3f413ec52dc3...`), 299-file Player audit & clean boot. Full 20-case `verify_c07_bloodfire_peers.py --lingering` matrix reproduced writer `matrix.json` byte-for-byte (`dde99d35c89fd01207998fec86a483fb319f9a9bcc7ed329c4abac499e4b295b`). Independent delayed guest-launch controls passed at `1.5s` (`offset=3.177s`), `2.15s` (`3.791s`), and `3.7s` (`5.265s`) with exact tick-197 matching traces and 1 orderly departure, and refused admission at `8.0s` (`9.809s`, `admitted=0`, `frames=0`, exits `[1, 1]`).
  - `e168557`: Cold import, **547/547 GUT** (26,270 assertions, `gut.xml` `8facc61f2484...`), 301-file Player audit & clean boot. Full 20-case `--lingering` matrix matched `dde99d35...` byte-for-byte, all four delayed-launch controls passed/refused cleanly (`3.192s`, `3.842s`, `5.292s` pass; `9.566s` refused), and all three `c05_transmutation_probe` pairs (`spread`, `paired`, `lone`) matched headless and rendered. Visually inspected tick-152 rendered captures (`rendered-guest-pair-two/bloodfire-152.png` showing active rank-2 Bloodfire ring and `delay-3.7/bloodfire-152.png` Flame-only control) from both archives.
- **Retained limits:** Controlled local entitlements and private loopback; ordinary P16 acquisition and full `C10` integration remain open.

<a id="c10-landing"></a>

### 8. C10 four base powers & arena transfer (`ee05d92`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`c10_landing/`):** Audited `cdd51c4..ee05d92` (`MomentumCharge.enter_arena`, `RicochetShard.enter_arena`, `StarterCombat.enter_arena`, `StarterEncounter._finish_gateway`). Cold import, **565/565 GUT** (28,586 assertions, `gut.xml` `149963a582bb...`), 305-file Player audit & clean boot. Independent `c10_landing_adv` probe (**1/1 test, 38 assertions**, log `f4037e0ee75f...`) verified strictly partial Momentum Charge (`25 < 60` units) plus active in-flight Ricochet Shard across repeated storage refusals: epoch held at `1`, flights/charge held intact while waiting, then settled once with exact partial charge preserved, both powers rebound to arena geometry, in-flight shard retired, and arena clock advancing `600 -> 599`. Rendered `wp25_live_normal_gateway_probe` + cold `read-solo` passed, and headless/rendered pairs matched across all four base power fixtures (`c10_ricochet_probe` `wall`, `c10_momentum_charge_probe` `rank-two`, `c10_spatial_reach_probe` `sword-two`, `c10_converging_strikes_probe` `rank-two`); visually inspected `preparation.png`, `ricochet-10.png`, and `wave.png`.
- **Retained limits:** Shares `starter_encounter.gd` with `c04_guardian_gw`, `c05_lf3`, and `wp21_so1` — preserve all reviewed arena-transition bindings and rerun integrated regressions on `dev`. Ordinary acquisition and authenticated peers remain open.

<a id="c04-guardian-gw"></a>

### 9. C04 Manifest Guardian & arena transfer (`ee7fc73`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`c04_guardian_gw/`):** Audited `67ce63e..ee7fc73` (`CombatKernel.stage_arena`, `enter_arena`, `deploy_companion`, `LivingGuardian.enter_arena`, `StarterEncounter._finish_gateway`, and `GDS.md` provisional O35 rule). Cold import, **573/573 GUT** (29,391 assertions, `gut.xml` `f28c406578f9...`), 305-file Player audit & clean boot. Negative base check on `67ce63e` with overlaid `test_starter_encounter.gd` reproduced the failure (`rc=1`). Independent `c04_guardian_gw_adv` probe (**1/1 test, 634 assertions**, log `2a46173791e1...`) exercised two simultaneous Summoners (`s1` alive, `s2` genuinely downed by hostile combat leaving `guardian/s2` dormant): confirmed both active and dormant Guardians retired cleanly from kernel and overworld geometry on Collapse entry with zero fault, stale life-1 deployment rejected before paying cooldown, foreign controller deployment rejected, and legitimate `s1` life-2 manual summon succeeded in the arena after cooldown. All three `c04_guardian_probe` pairs (`front`, `flank`, `area`) matched across headless and rendered modes; visually inspected `guardian-front-rendered/guardian-3.png` and `guardian-flank-rendered/guardian-3.png`.
- **Retained limits:** Controlled gateway staging; ordinary H06 acquisition, authenticated Guardian peers, authored final opponents, and integration merge reconciliation on `dev` remain open.

<a id="c09-recovery-peers"></a>

### 10. C09 Recovery Surge authenticated roles (`1763492`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`c09_recovery_peers/`):** Diff audit confirmed zero `src/` changes (Dev-only fixture + verifier + `_reward_power` hook in `c10_lingering_peer_probe.gd`). Cold import, **551/551 GUT** (27,256 assertions, `gut.xml` `97d9673ccdcc...`), 299-file Player audit & clean boot. Full `verify_c09_recovery_surge_peers.py` matrix passed with `matrix.json` SHA-256 `c6dcb4eadb2ee7c17a3ead5a63df6c4b4cb97ede0079734f4af7ad5055b78127` (byte-identical to writer record), 12 valid PNGs, and visually inspected `rendered-guest-surge/recovery-surge-61.png` (caster HP `36.50`, teammate `100.00`).
- **Retained limits:** Private loopback and controlled entitlements; preserve `_reward_power` alongside `_power_for`/`_hero_for`/`_fill_caster_slots` when integrating `c10_lingering_peer_probe.gd`.

<a id="c05-trans-peers"></a>

### 11. C05 H08 authenticated Transmutation (`7c87ca3`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`c05_trans_peers/`):** Diff audit confirmed zero `src/` changes (Dev-only fixture + verifier + `_hero_for` hook). Cold import, **568/568 GUT** (28,347 assertions, `gut.xml` `272112de57b1...`), 303-file Player audit & clean boot. Full `verify_c05_transmutation_peers.py` matrix passed with `matrix.json` SHA-256 `1dc448033a2cde9d5ba71e3cf31beee8fc0943a306a9ae1cc8befb9af7d236cd` (byte-identical to writer record), 12 valid PNGs, and visually inspected `rendered-guest-spread/transmutation-peer-32.png` (active field, both Catalyst Marks, both Chill cues).
- **Retained limits:** Private loopback and controlled entitlements; ordinary H08 discovery, expanded recipes, and cross-host readiness remain open.

<a id="c08-aim-peers"></a>

### 12. C08 Convergent Aim authenticated roles (`78d4cbb`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`c08_aim_peers/`):** Diff audit confirmed zero `src/` changes (Dev-only fixture + verifier + `_fill_caster_slots` hook) and audited `verify_c08_convergent_aim_peers.py` dart order, heading-lock, visibility, and damage assertions. Cold import, **571/571 GUT** (28,377 assertions, `gut.xml` `a228a72802ac...`), 305-file Player audit & clean boot. Full `verify_c08_convergent_aim_peers.py` matrix passed with `matrix.json` SHA-256 `cf6644510e3f2e2b0ca675e29aa120ed3b44fa1e874b62f7d5833789d323bb59` (byte-identical to writer record), 16 valid PNGs, and visually inspected `rendered-guest-split/quills-12.png` (both Twin Quills in diverging flight).
- **Retained limits:** Private loopback and controlled preparation; ordinary acquisition, Guided Flight, and evolved/copied volleys retain their gates.

<a id="c09-bloom-peers"></a>

### 13. C09 Bloom Convergence authenticated roles (`a72f1ee`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`c09_bloom_peers/`):** Diff audit confirmed zero `src/` changes (Dev-only fixture + verifier). Cold import, **571/571 GUT** (28,377 assertions, `gut.xml` `bb25dd05123e...`), 305-file Player audit & clean boot. Full `verify_c09_bloom_convergence_peers.py` matrix passed with `matrix.json` SHA-256 `06f12d68384785bf7ed9dc97901c6c61909d9a5d4699879a5ad816e46a6910b4` (byte-identical to writer record), 20 valid PNGs, and visually inspected `rendered-guest-convergent-kill/bloom-peer-5.png` (both original rings, overlap contact cue, and radius-46 descendant ring).
- **Retained limits:** Private loopback and controlled layouts; ordinary acquisition and evolved forms retain their gates.

<a id="wp21-enduring-peers"></a>

### 14. WP21 Enduring Influence authenticated roles (`ad7fe48`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`wp21_enduring_peers/`):** Diff audit confirmed zero `src/` changes (Dev-only fixture + verifier). Cold import, **578/578 GUT** (28,810 assertions, `gut.xml` `2a8a5f52a043...`), 309-file Player audit & clean boot. Full `verify_wp21_enduring_influence_peers.py` matrix passed with `matrix.json` SHA-256 `e1790b707e0297b6887fa9339cfd1564ac2e5d1ab0a2f1248763111c93e2497f` (byte-identical to writer record), 8 valid PNGs, and visually inspected `rendered-guest-steady/enduring-211.png`.
- **Retained limits:** Private loopback and controlled preparation; authored access, accepted-input suffix, signer custody, and signed issuance retain their gates.

<a id="wp21-impact-peers"></a>

### 15. WP21 Geometry of Impact authenticated roles (`76eb52d`)
- **Verdict:** **APPROVED WITH NON-BLOCKING LIMITATIONS**.
- **Independent checks (`wp21_impact_peers/`):** Diff audit confirmed zero `src/` changes (Dev-only fixture + verifier). Cold import, **578/578 GUT** (28,810 assertions, `gut.xml` `f8df96d535c1...`), 309-file Player audit & clean boot. Full `verify_wp21_impact_discovery_peers.py` matrix passed with `matrix.json` SHA-256 `284ccc736b7368944885494a93a4851e9e1708a4d430da203d827bfb0a5f57cb` (byte-identical to writer record), 10 valid PNGs, and visually inspected `rendered-guest-force/impact-61.png` (both creatures driven to the wall at the second Sword+Force contact).
- **Retained limits:** Private loopback and controlled builds; authored encounters, moving-object witnesses, signed issuance, and C47 acquisition retain their gates.

---

<a id="newly-eligible"></a>

## 5. Newly eligible work & merge-coordination notes

1. **Ready for ordered integration onto `dev`** (following [R21 restart order](DEV-PARALLEL-R21.md#integration-and-restart)):
   - Core prerequisites first: `WP21-SO1` (`920f365`, with `625804a` compatibility confirmed), `WP23` host admission clock (`aa6e909`), `C24` partial motion intervals (`b10e3d8`), `C05-LF3` (`740cb12`), and `C10-BF1` (`ff418de`, with `e168557` compatibility confirmed).
   - Gateway compositions next: `WP25` live Observatory (`b88d74a`), `C10` expanded base powers (`ee05d92`), and `C04` Manifest Guardian arena transfer (`ee7fc73`). Reconcile shared edits in `starter_encounter.gd` and `solo_starter_run.gd` while preserving every reviewed retirement/rebind/opening-fence invariant and rerunning integrated regressions.
   - Harness & Dev peer witnesses: `WP18` expanded-load harness (`b68abfe`) and the six authenticated peer witness branches (`1763492`, `7c87ca3`, `78d4cbb`, `a72f1ee`, `ad7fe48`, `76eb52d`). Preserve all four virtual hooks (`_power_for`, `_reward_power`, `_hero_for`, `_fill_caster_slots`) in `dev/fixtures/c10_lingering_peer_probe.gd`.
2. **Newly unblocked downstream work:**
   - **WP23:** Application-owned cooperative entry on the reviewed host/guest admission clocks and grant interfaces; also schedule `WP23-O3` (`ProfileStore.latest_ordinary_session()` ordering by `generation DESC LIMIT 1`).
   - **WP21:** Accepted-input suffix and live issued-discovery frontier work unblocked by `WP21-SO1` closure (signer custody and signed issuance gates remain mandatory).
   - **C24:** Live chronological multi-body motion stepping and causal resampling unblocked by `b10e3d8` (using the offline chronology oracle in `tools/qualification/c24_motion_oracle.py`).
   - **WP18 / R21 isolated worktrees:** The shared Godot runtime is now free for writer verification of the four isolated R21 branches listed in `DEV-PARALLEL-R21.md` (`work/r21-wp18-defense-copy`, `work/r21-wp18-exact-rate-debit`, `work/r21-companion-mastery-peers`, `work/r21-unbroken-motion-peers`).
3. **Retained package & qualification gates:** All package exit gates (`WP18`, `WP21`, `WP23`, `WP25`, `C04`, `C05`, `C06`, `C07`, `C08`, `C09`, `C10`, `C24`), `NF-04` dense 60 Hz capacity and authored-world offscreen equivalence, `WP24`/`WP26`/`WP27`/`WP28`/`WP29`/`WP33`/`C25`/`C26`/`C27`/`C43` downstream gates, and `main` promotion boundaries remain unchanged.
