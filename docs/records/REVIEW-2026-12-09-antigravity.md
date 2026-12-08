# Independent Review Record — 2026-12-09 (Antigravity / Gemini)

**Reviewer:** Antigravity (Gemini), independent non-writing reviewer under [AGENTS.md](../../AGENTS.md) and [Implementation Plan](../IMPLEMENTATION_PLAN.md#plan-workflow).
**Base `dev` snapshot audited:** `067e1723` through `ede392ac` (all **25** submitted `REVIEW REQUIRED` scopes cleared across WP27, C10, WP21, and WP24; in-progress writer claims `R253` and `R254` remain unsubmitted and retain their future review gates).
**Reviewer evidence root:** `.qa-evidence/REVIEW-2026-12-09-antigravity/` (all Godot/GUT and native peer runs executed serially through `tools/storage.py run ... --role reviewer`).

## Provenance and integrity audit

Two independent automated audits (`audit_queue.py` and `audit_r247_r252.py`, retained in `queue-integrity.json` and `queue-integrity-r247-r252.json`) checked every submitted candidate before behavioral verification:

- **25/25** Git candidate heads resolved to the exact reported tree SHA with valid base ancestry (`git merge-base --is-ancestor`).
- **196/196** cited writer artifact SHA-256 digests matched on disk (`0` missing, `0` mismatches): `151/151` across the initial 19 scopes (`R222`, `R223`, `R224`, `R225`, `R226`, `R227`, `R228`, `R232`, `R234`, `R236`, `R237`, `R238`, `R239`, `R240`, `R241`, `R242`, `R244`, `R245`, `R246`) plus `45/45` across the 6 concurrently released WP24 scopes (`R247`–`R252`).
- **25/25** stamped `dispatch-source.json` files matched their candidate full commit SHA and every referenced output binary (`game.exe`, `game.pck`, `libgdsqlite.windows.template_debug.x86_64.dll`) matched on disk.
- Full `src/`, `tests/`, and `dev/` diffs were audited across all four subsystem boundaries, and rendered PNG captures were visually inspected across both writer and reviewer runs (`R228` `bob-guest-primeval-warning.png` / `bob-guest-primeval-arrival.png`, `R226` `tier-steady.png`, `R246` `guest-cold-codex.png`, `R237` `host-enduring.png` / `guest-enduring.png`, `R234` `alice-host-parked-storage-wait.png`, `R238` / `R248` `alice-host-republication-wait.png`, `R239` `alice-guest-suspended-after-return.png` / `alice-guest-interrupted.png`, `R245` `alice-guest-prior-return.png`, `R249` `alice-guest-suspended.png` / `bob-guest-interrupted.png`).
- For Dev-only candidate `R237` (`1c580878..063ee1bf`), `git diff 1c580878..063ee1bf -- src/ tests/ assets/ tools/ project.godot export_presets.cfg` is empty.

## Disposition summary

| Scope | Package | Candidate range (short) | Independent disposition | Decisive reviewer verification |
|---|---|---|---|---|
| `R228` | WP27 | `eeb58748..00400953` | **APPROVED FOR INTEGRATION** | Resolves `WP27-R218-F1` and `WP27-R219-N1` on `R218`/`R219`. Clean-archive `848/848` GUT + `4/4` adversarial (`adv_r228_reinforcement_order.gd`: tick-25 Staff kill, same-tick manual cleave, due-tick `MOVE_TO` clearance block, +5s storage wait fencing); native `verify_primeval_opening.py` passed `4/4` (`headless`, `rendered`, `alice hosting` 7201/7200, `bob hosting` 7200/7200). |
| `R226` | WP27 + C10 | `45278a06..7eac8d57` | **APPROVED FOR INTEGRATION** | `16/16` changed blobs byte-identical to approved `R204` (`92c53dea`). Clean-archive `843/843` GUT + `1/1` adv; native `verify_opening_composition.py` passed `scaling` 4/4, `clock` 4/4, `resonance-and-settlement` 5/5 (3/3 JSON matrices byte-identical to reviewed `R197`). |
| `R224` | WP21 | `f6d1db41..7ca2a71e` | **APPROVED FOR INTEGRATION** | Included and verified cumulatively via `R242`/`R246` (`ca60c2c1`, `843/843` GUT + `2/2` adv + native `verify_records.py`). Integrate via `R246`. |
| `R240` | WP21 | `28eed0f5..6d8f9f11` | **APPROVED FOR INTEGRATION** | Verified cumulatively via `R246` (`ca60c2c1`, `843/843` GUT + `2/2` adv checking 4-player max build `2,073/3,600` bytes and signature/conflict isolation + native `verify_records.py`). Integrate via `R246`. |
| `R242` | WP21 | `6d8f9f11..dd7d8854` | **APPROVED FOR INTEGRATION** | Verified cumulatively via `R246` (`ca60c2c1`, `843/843` GUT + `2/2` adv + native `verify_records.py` across 4 co-op cold profiles, 2 solo victories, and defeat). Integrate via `R246`. |
| `R246` | WP21 | `dd7d8854..ca60c2c1` | **APPROVED FOR INTEGRATION** | Cumulative WP21 tip (`R224`+`R240`+`R242`+`R246`). Clean-archive `843/843` GUT + `2/2` adv (`124` assertions: max-build size, authorization/conflict refusal, `foundational_challenges_available()` boundaries, `>64` pagination, Records tab hiding, unchanged ledger); native `verify_records.py` passed all 7 cold profiles (`first_victory: true` on 6 winners, `false` on defeat). |
| `R237` | WP21 | `1c580878..063ee1bf` | **CHANGES REQUESTED** (`WP21-R237-F1`) | Dev-only witness (zero non-`dev/` diff). `guest` learner passed `1/1` (`wildborn/dreadstalker/0`, `elapsed: 210`, cold `alice` `discovered: true`, cold `bob` `ack_generation: 15`), but `host` learner failed `0/6` consecutive independent attempts across two runs (held jobs `f3ecea5d3d2d4fc180e7161bcaf35fb6`, `4fa30bffcf3b49e0a0c17575b58fd7a7`; max `154`–`205` or `0` Bleed ticks before 25s deadline). |
| `R222` | WP24 | `21b5023c..c581c2de` | **APPROVED FOR INTEGRATION** | `22/26` paths byte-identical to approved `R216`/`R208`/`R215`; all 4 manual merges audited. Clean-archive `850/850` GUT + `1/1` adv; native `verify_composition.py` passed `4/4` suites on first try (`live-link` 6/6, `original-victory` 2/2, `scaled-clock` 2/2, `settlement` 3/3). |
| `R223`–`R245` (`R223`, `R225`, `R227`, `R232`, `R234`, `R236`, `R238`, `R239`, `R241`, `R244`, `R245`) | WP24 | `6573c280..cbb98026` | **APPROVED WITH R250–R252** | Verified on tip `cbb98026` (`849/849` GUT, `3/3` adv, native `verify_prior_guest_loss`, `verify_stale_park`, `verify_parked_settlement` passed), where `R244/verify_long_park.py` exposed production defect **`WP24-R223-F1`** (`bob hosting` tick-86 `discovery/W06` aborted cold replay; confirmed via standalone `P17` counterexample). Defect resolved in `R250` (`aae329d7`); `R225-F1` resolved in `R227`. Do not integrate without `R250`; integrate via `R252` (`98639ffe`). |
| `R247`–`R249` (`R247`, `R248`, `R249`) | WP24 | `cbb98026..57510b28` | **APPROVED WITH R250–R252** | Pre-R250 commits inheriting `WP24-R223-F1`, independently verified cumulatively on `R252` (`98639ffe`): `852/852` GUT, `adv_r252_wp24_cold_restart_chain.gd` (`3/3`, `192` assertions), native `R248/verify_reclaim_fence.py`, and native `R252/verify_retained_listener.py`. Integrate via `R252` (`98639ffe`). |
| `R250`, `R251`, `R252` | WP24 | `57510b28..98639ffe` | **APPROVED FOR INTEGRATION** | Cumulative WP24 tip `98639ffe` resolves **`WP24-R223-F1`** cleanly. Clean-archive `852/852` GUT + `3/3` adversarial (`192` assertions: `WP24-R223-F1` retest `matched: true` on `P17`, outbox-compacted `P18` + local recipe read-only verification, earnings/stock/reclaim/fence/listener tamper checks) + `4/4` native suites passed on first attempt (`verify_retained_listener`, `verify_reclaim_fence`, `verify_discovery_park`, `verify_long_park` 720/726 frames). |

---

<a id="wp27-and-c10-dispositions"></a>

## WP27 and C10 · Reinforcement arrival order and recipe 13 baseline

### R228 (`00400953`) — Paid contacts on the reinforcement arrival tick (resolves `WP27-R218-F1` and `WP27-R219-N1`)

- **Disposition:** **APPROVED FOR INTEGRATION** (`R218` and `R219` updated to **APPROVED WITH R228**; integrate via `R228`).
- **Source audit:** Confirmed `WorldActivity.advance()` now executes player movement (`_prepare_player_turn`) → `_spawn_due(tick, admit_spawn)` → `after_arrivals` (`StarterEncounter._play`: targeting, manual/auto weapons, and all paid deliveries) → enemy `decide()`/`release()`. Confirmed `dev/fixtures/wp27_scaled_room_probe.gd` pauses host physics while capturing warning until guest signals `primeval-guest-warning-captured`.
- **Independent checks:**
  - Clean-archive GUT on `00400953` (`r228-gut-adv/gut.xml`): **`848/848` passed** (`0` failures, `0` errors).
  - Independent adversarial `adv_r228_reinforcement_order.gd` (`r228-adv-final/adv.xml`, job `9f267802e16a43bfa47df7675a1a1a68`): **`4/4` passed** — exact `WP27-R218-F1` tick-24/25 `W03` Staff sigil counterexample now kills `spawn/5:front/25` (`anchor_after: 726@1e-0`, `rewards: [1]`, `settled: 7`, zero tick-26 double-award); same-tick `MANUAL` cleave kills arriving reinforcement; due-tick `MOVE_TO` into announced clearance blocks spawn without teleporting to a second clear point; +5s `OrdinaryCurrency` storage wait fences arrival tick 25 and resolves spawn + Staff kill once after recovery (`1 + 7 = 8` common).
  - Independent native `R219/verify_primeval_opening.py` (`r228-native/primeval-arrivals.json`, job `88c3552434644bdead42ac05b20b2fd4`): **PASSED (`exit 0`)** across `headless`, `rendered`, `alice hosting` (host tick `7,201`, guest tick `7,200`), and `bob hosting` (host tick `7,200`, guest tick `7,200`), confirming `WP27-R219-N1` resolved. Visually inspected both writer and reviewer `bob-guest-primeval-warning.png` and `bob-guest-primeval-arrival.png`.

### R226 (`7eac8d57`) — WP27 + C10 recipe 13 on current `dev` baseline

- **Disposition:** **APPROVED FOR INTEGRATION.**
- **Source audit:** Verified all `16/16` changed file blobs are byte-for-byte identical to already-approved `R204` (`92c53dea`).
- **Independent checks:**
  - Clean-archive GUT + adversarial `adv_r226_opening_recipes.gd` (`r226-gut-adv/gut.xml`, `adv.xml`, job `27f6d609351748a5b8df36afd828a4b0c`): **`843/843` GUT + `1/1` adv passed** (`0` failures, `0` errors).
  - Independent native `R204/verify_opening_composition.py` (`r226-native/`, job `26aa763203ef4d1b93cb04ceec19b1ca`): **PASSED (`exit 0`)** — `scaling` 4/4, `clock` 4/4 (rendered R209 tier notice & gateway), `resonance-and-settlement` 5/5 (`transmutation-resonance`, `transmutation-original`, `solo-historical-proofs`, `signed-unified-offensive`, `terminal-commit`). All three JSON matrices (`transmutation-resonance.json`, `transmutation-original/original/matrix.json`, `terminal-victory.json`) matched reviewed `R197` **byte-for-byte** (`eed03cdb...`, `1dc44803...`, `1a69a216...`). Visually inspected `R226/native-7eac8d57/clock/rendered/tier-steady.png`.
- **Package closure check:** WP27 and C10 remain **IN PROGRESS** (WP27 Hunter/hazard escalation and sustained native qualification; C10 Enduring Potency, further eligible expiry effects, and remaining acquisition).

---

<a id="wp21-records-and-enduring-dispositions"></a>

## WP21 · Personal victory records, first-victory access, and signed Enduring Influence

### R224 (`7ca2a71e`), R240 (`6d8f9f11`), R242 (`dd7d8854`), and R246 (`ca60c2c1`) — Solo/shared victory records, preparation Codex, and first-victory entitlement

- **Disposition:** `R224`, `R240`, `R242`, and `R246` **APPROVED FOR INTEGRATION** (integrate via cumulative tip `R246` `ca60c2c1`, which cleanly includes `R224`, `R240`, and `R242`).
- **Source audit:** Audited full `src/` and `tests/` diffs across `28eed0f5..ca60c2c1` (`ProfileGrant` victory context payload bounds, `RunVictoryPayout` shared guest grant issuance, `PreparationCodex` read-only paginated Records browser, and `foundational_challenges_available()` historical compatibility).
- **Independent checks:**
  - Clean-archive GUT on tip `ca60c2c1` (`r246-gut-adv/gut.xml`): **`843/843` passed** (`0` failures, `0` errors).
  - Independent adversarial `adv_r246_wp21_records_and_entitlement.gd` (`r246-adv-only/adv.xml`, job `68b8ca3db01b4f2bb1554d5ec4b05e74`): **`2/2` passed (`124` assertions)** — maximally populated 4-player guest build (5 evolved/fused powers, 2 runes, 7 upgrades, 7 overflow stats, long challenge ID) encodes to `2,073 / 3,600` bytes (`ProfileGrant.MAX_BYTES`), signs, opens, commits, and reopens cold; rejects `sign_authorization(..., VICTORY_CONTEXT)`, wrong source/signer/foreign recipient, and conflicting second context; verifies `foundational_challenges_available()` returns `false` on fresh, unrelated COMMON+RARE, single historical currency, or host-held guest binding, `true` on both historical COMMON+RARE victory apps, paginates past `>64` (`VICTORY_SEARCH_BATCH`) malformed frontiers to find an older v1 victory, hides Records tab when `record_profile == null`, and leaves the profile ledger head unchanged.
  - Independent native `R242/verify_records.py` on `R246/build-ca60c2c1` (`r246-native/shared-codex.json`, `solo/solo-terminal-view.json`, job `782cbca91878433b828c91ef73306bbb`): **PASSED (`exit 0`)** — all 4 co-op cold profiles (`alice`/`bob` host & guest) and both solo victories reported `first_victory: true`, `count: 1`, `unchanged: true`, distinct personal builds (`Spinning Blade`, `Battle Tempo`, `Death Bloom`, `Sketch Familiar`, `Collision Burst`), `25:00` world + `0:10` arena; `rendered-defeat` reported `first_victory: false`, `count: 0`, `"No victory records yet."`, `unchanged: true`. Visually inspected writer and reviewer `guest-cold-codex.png`.

### R237 (`063ee1bf`) — Dev-only authored signed Enduring Influence — **CHANGES REQUESTED (`WP21-R237-F1`)**

- **Disposition:** **CHANGES REQUESTED (`WP21-R237-F1`).**
- **Scope check:** Confirmed zero diff outside `dev/` vs base `1c580878`. Visually inspected writer `host-enduring.png` and `guest-enduring.png`.
- **Finding `WP21-R237-F1` (non-repeatable Dev host-learner witness):**
  - Under submitted `.qa-evidence/R237/verify_enduring_scout.py` on exact build `R237/build-063ee1bf`:
    - **`guest` learner PASSED on attempt 1** (`r237-native`, held job `f3ecea5d3d2d4fc180e7161bcaf35fb6`): target `wildborn/dreadstalker/0`, `began: 424`, `verified_at: 635`, `elapsed: 210`; cold `alice` `discovered: true`, `count: 1`, `candidate_eligible: false`; cold `bob` issuer `ack_generation: 15`, `pending: 0`, `discovered: false`.
    - **`host` learner FAILED `0/6` consecutive independent attempts** across two clean runs (`r237-native`, held job `f3ecea5d3d2d4fc180e7161bcaf35fb6`, attempts 1–3; plus dedicated `r237-host-retry`, held job `4fa30bffcf3b49e0a0c17575b58fd7a7`, attempts 1–3). Observed peak verified Bleed spans before the 25-second wall-clock deadline were `175`, `154`, `205`, `0`, `0`, and `172` ticks (observer stayed at `(384, 384)`).
  - **Root cause:** The production `P16` predicate and signed guest flow work cleanly (confirmed by the passing guest arm and prior R19/R20 controls), but the Dev witness's host-learner engagement (`H01` + `W02` + `R01` + Rank-1 `Sharpsight` against the `~162`-HP Dreadstalker) repeatedly kills the Dreadstalker or drops continuous Bleed at `154`–`205` ticks, or stalls patrolling without re-engaging before the 25s limit.
  - **Required correction:** Adjust the Dev fixture's host-learner engagement/patrol or target durability (preserving legal normal-room inputs and authored target HP `>= 150`) so both `host` and `guest` learner roles pass reliably under `verify_enduring_scout.py`, and present a repeatable retest.
- **Package closure check:** WP21 remains **IN PROGRESS** (`WP21-R237-F1`, repeatable authored P13, and challenge acceptance remain open).

---

<a id="wp24-cold-recovery-chain-dispositions"></a>

## WP24 · Scaled recovery composition and cold original-host recovery chain (`R222`, `R223`–`R252`)

### R222 (`c581c2de`) — Recovery composition on the scaled opening

- **Disposition:** **APPROVED FOR INTEGRATION.**
- **Source audit:** Verified `22/26` changed paths match already-approved `R216` (17), `R208` (3), and `R215` (2) byte-for-byte; audited all 4 manually merged files (`shared_starter_play.gd`, `run_authority.gd`, `starter_encounter.gd`, `wp23_shared_victory_probe.gd`).
- **Independent checks:**
  - Clean-archive GUT + adversarial `adv_r222_scaled_recovery.gd` (`r222-gut-adv/gut.xml`, `adv.xml`, job `42ab7e5656bb4ff8a0f956e6607faa26`): **`850/850` GUT + `1/1` adv passed**.
  - Independent native `R222/verify_composition.py` (`r222-native/composition-results.json`, job `6b8f548dd4374bc7a66d89731adaf877`): **PASSED (`exit 0`, `4/4` suites on first try)** — `live-link` (`late-guest`, `listener`, `guest-link`), `original-victory` (victory room + cold opening readbacks), `scaled-clock` (`rooms`), and `settlement` (`active-recipe-frontiers`, `room-exit-crossed`, `solo-historical-proofs`).

### R223–R252 (`6573c280..98639ffe`) — Parked world replay, cold interruption, publication/reward/combat/link/reclaim proofs, settled award replay, and retained listener discovery

- **Disposition:**
  - **`R250` (`aae329d7`), `R251` (`3d2954ce`), `R252` (`98639ffe`):** **APPROVED FOR INTEGRATION** (integrate via cumulative tip `R252` `98639ffe`).
  - **`R223`, `R225`, `R227`, `R232`, `R234`, `R236`, `R238`, `R239`, `R241`, `R244`, `R245`, `R247`, `R248`, `R249` (`6573c280..57510b28`):** **APPROVED WITH R250–R252** — integrate via cumulative tip `R252` (`98639ffe`), NOT as standalone pre-R250 heads, because `R223..R249` carry `WP24-R223-F1` (resolved in `R250`) and `R225` carries `R225-F1` (resolved in `R227`).
- **Finding `WP24-R223-F1` (discovered on `R223..R245`, verified RESOLVED in `R250` / `R252`):**
  - **Defect observed on `R245` (`cbb98026`):** In `R223` (`cb512f4f`) through `R249` (`57510b28`), `StarterEncounter._confirm_resolved_tick()` unconditionally returned `false` on `outcome.has("discovery") or _acquired_recipe(outcome)` during detached replay. Independent native `R244/verify_long_park.py` on `R245/build-cbb98026` (`r245-native-long-park`, held job `c93a405f32e940448653ff4e8140c9ae`) exposed this defect in live play: on `bob hosting` (`coop-4ceb8bb6fe59571b3cb09bda3ef23f28890730f5970e9a8397970774535e335b`), guest `alice` legitimately earned `discovery/W06` at tick `86` (`discovery-group/dea2b46e...`, gen 15; guest ack gen 16), the live host parked cleanly at tick `727`, resumed, and settled (`balance: 27`), yet `bob-cold-admission` aborted at tick `86` (`matches: false`, `exit 2`).
  - **Deterministic standalone counterexample** (`adv_r223_discovery_replay_counterexample.gd`, `r245-discovery-ce-final/adv.log`, job `02b97017ccef4686bdd37a10dce7f85b`): `WP24_R223_F1_WITNESS {"discovery":"P17","discovery_tick":183,"post_matches":false,"post_result":"","post_tick":185,"pre_matches":true,"pre_tick":182}` — control parked 1 tick before discovery matched; parking 2 ticks after discovery failed `verify_parked_replay()`.
  - **Verified resolution in `R250` (`aae329d7`) + `R251` (`3d2954ce`) + `R252` (`98639ffe`):**
    - `StarterEncounter._confirm_resolved_tick()` now delegates to `_confirm_shared_discovery(tick, closing, true)` → `ProfileGrantSettlement.issue_discovery_group(..., verify_existing = true)`, validating committed `receipts` digests read-only (remaining valid even after guest acknowledgement compacts the `outbox`, and handling both first-time and already-known local discoveries/recipes). `R251` extends read-only verification to `OrdinaryCurrency.has_confirmed_earning()` and `settle_container_pickup(..., true)` while preserving `_ordinary_currency.clear()` so detached replay never writes to SQLite.
    - Direct retest in `adv_r252_wp24_cold_restart_chain.gd` (`r252-adv-v3/adv.log`): `WP24_R223_F1_RETEST {"discovery":"P17","discovery_tick":61,"matched":true,"post_tick":63,"unchanged":true}`.
- **Independent checks on `R245` (`cbb98026`) and cumulative tip `R252` (`98639ffe`):**
  - Clean-archive GUT on `R245` (`cbb98026`, `r245-gut-adv/gut.xml`): **`849/849` passed** (`0` failures, `0` errors).
  - Clean-archive GUT on `R252` (`98639ffe`, `r252-gut-adv/gut.xml`): **`852/852` passed** (`0` failures, `0` errors).
  - Independent adversarial `adv_r245_wp24_parked_chain.gd` (`r245-adv-final/adv.xml`, job `8839c5593e20433e84567a27a9b5a761`): **`3/3` passed** (cold `unproved_restart` precedence/key/refusal/idempotency/live-confirm conflict; `SharedRecoveryFrame.read_opening_image`, `SharedRewardWire.published_through`, multi-block ZSTD tamper/reorder/overclaim; `guest_links` tamper and unclosed-change fence).
  - Independent adversarial `adv_r252_wp24_cold_restart_chain.gd` (`r252-adv-v3/adv.xml`, job `0e82e978213a48faa85093727ce559cb`): **`3/3` passed (`192` assertions)**:
    - `R250`/`R251`: `WP24-R223-F1` positive retest (`P17` tick `61` → parked tick `63`, `matched: true`, `unchanged: true`), wrong host certificate fingerprint refused, outbox-compacted signed guest discovery (`P18`) + local recipe (`R_ADV_TEST`) verified read-only (`COMMITTED`), altered frontier rejected (`CONFLICT`), missing receipt rejected (`MISSING`), unflushed/altered-amount/wrong-recipient enemy earnings rejected (`false`), ledger head unchanged.
    - `R247`/`R248`/`R249`: active-controller/pending-offer/pending-attempt snapshot refusals, lost-acceptance `retry_hash` retention and ack retirement, all 5 scope mismatches + trailing byte rejected, sealed reopen rejects new offers, invalid/replayed proof never invokes `before_reclaim`, refused fence leaves credential/retry verifiers intact until retry succeeds.
    - `R252`: public IPs / invalid ports / missing-verifier endpoints rejected, legacy v5 stays audit-replayable and hidden from `latest_parked_listener()`, consumed latest cut blocks older unconsumed endpoints, and `reopen_parked_admission()` is gated by `SharedRunInterruption.permits_parked_admission()`.
  - Independent native suites on `R245/build-cbb98026`:
    - `R245/verify_prior_guest_loss.py` (`r245-native-links`, job `7d88d84411814ef3926b7b8402dd3ef8`): **PASSED (`exit 0`)** (`alice` 80→254, `bob` 62→254, SQLite fence refusal/retry + cold replay matched).
    - `R239/verify_stale_park.py` (`r245-native-stale-park`, job `2e5ec17cd5d74dda8ebe411b1db6b4fe`): **PASSED (`exit 0`)** (both hosts terminated after newer guest observation; cold `unproved_restart` idempotent; currency conserved; earlier park audit replay matched).
    - `R234/verify_parked_settlement.py` (`r245-native-settlement`, job `153a01327d974e0c90635765a479a185`): **PASSED (`exit 0`)** (both hosts withheld parked receipt during SQLite earnings refusal and matched cold operations after retry).
  - Independent native suites on `R252/build-98639ffe` (**`4/4` passed on first attempt**):
    - `R252/verify_retained_listener.py` (`r252-native-retained-listener/cold-admission.json`, job `2acb39ff266649c08188bf995b1b51de`): **PASSED (`exit 0`)** — `alice` (old PID `4448` → new PID `9772`, sealed tick `63`, observed `24`, elapsed `5,150 ms`) and `bob` (old PID `17776` → new PID `24432`, sealed tick `63`, observed `21`, elapsed `5,147 ms`), `retained_endpoint: true`, `duplicate_refused: true`, `retained_cut_refused_after_return: true`.
    - `R248/verify_reclaim_fence.py` (covering `R245` + `R247` + `R248`, `r252-native-reclaim-fence/reclaim-fence.json`, job `9f4ef6dd99424693a361f4604cd4c1f1`): **PASSED (`exit 0`)** — both hosts archived prior guest link history (`80→257`, `63→207`), matched parked verifier scope, kept old verifier unchanged during SQLite fence refusal (`unchanged_verifier: true`, `accepted: false`, `baseline_sent: false`), and committed the fence before acceptance/baseline.
    - `R250/verify_discovery_park.py` (covering `R250` + `R251`, `r252-native-discovery-park/unified-offensive-room.json`, job `3c634113b6fb4d28b76ee66902c28a6c`): **PASSED (`exit 0`)** — `host` learner (`P18` tick `568` → sealed tick `583`, attempt 1) and `guest` learner (`P18` tick `324` → sealed tick `355`), both `matches: true`, `unchanged: true`.
    - `R244/verify_long_park.py` (`r252-native-long-park/parked-admission-readbacks.json`, job `0fa8775a91be4e9a869237eab24ddb71`): **PASSED (`exit 0`)** — `alice hosting` (`720` frames, `241` publications, `7.194s`) and `bob hosting` (`726` frames, `243` publications, `10.985s`), both `matches: true`, `unchanged: true`.
- **Non-blocking hygiene note (`R245`):** `StarterEncounter.stage_recovered_inputs(frame)` applies `set_shared_guest_connected(change)` to `_party` and the reliable cursor before `super.stage_recovered_inputs(admitted)` validates `admitted`. This is safe under `SharedAdmissionSuffix.replay()` (which discards the detached authority on failure), and worth tightening if a future caller reuses an authority after failed staging.
- **Package closure check:** WP24 remains **IN PROGRESS** (`R253` current-`dev` composition, `R254` fresh-process snapshot synchronization, active resumed encounter gameplay, cross-process elapsed-time 180s/30s QAS matrix, and partition/reward-only reconciliation remain open; M4 stays **OPEN**).

---

## Independent reviewer evidence ledger

| Evidence under `.qa-evidence/REVIEW-2026-12-09-antigravity/` | SHA-256 |
|---|---|
| `queue-integrity.json` | `edf436f65082b9c1e8960f231375ec443a0532707d1675a24a2217addb64963f` |
| `queue-integrity-r247-r252.json` | `41bdca64802b3b913daae6bae89f92ea345369d7acb1b9f7bba38e061a94f1fd` |
| `adv_r228_reinforcement_order.gd` | `83b9d35097afbb445e2117603a6874107d0a81164d264e9fe59a4e61549a248b` |
| `r228-gut-adv/gut.xml` | `2508347b83466034244b97f817eb3e56981786c0b3325d43862c762b9e9f1042` |
| `r228-adv-final/adv.xml` | `c0cf6532deaef9a657dad3fcc84409d874ab858e557b0ac96c24a4b777a0469e` |
| `r228-native/primeval-arrivals.json` | `03e4d1cb1710af0c99c46402d668d72285aa38704efe9951bc8b55479875f10d` |
| `r228-native/rooms/bob-guest-primeval-warning.png` | `04afcd6659d3ef2c82746efc71b593610cbd530bbad419c32b42517e297a2e20` |
| `r228-native/rooms/bob-guest-primeval-arrival.png` | `6963d93b6963ed00426e0ce703e9ebd091260c67395d0c3a7babf2e657107f4c` |
| `adv_r226_opening_recipes.gd` | `9eddd2fda7542e409096abb2fd52ceae4a384309204abb5e9c1a378de26db589` |
| `r226-gut-adv/gut.xml` | `7389fbec529d05a2a998393ce5e1cd1c16e6b84dceaf3615a5736689282dc465` |
| `r226-gut-adv/adv.xml` | `0a2501de16bc51184d019b41d9e2800435c300fd35eca0a9bb85952b52eb3a31` |
| `r226-native/opening-composition-results.json` | `7390c153e80e05b0b0ae58976ac6f5f8232f5819e5122718be50e71ea836bd90` |
| `r226-native/scaling/scaled-openings.json` | `7a0bbcaa165c8c042a6aef66dd3c2fb7d5e644f268f70efc40ab2b709ad00bde` |
| `r226-native/clock/clock-results.json` | `5d1678891e5d6279069f6e113394126a6c979102e746a553dfdc76dc08ec22f8` |
| `r226-native/resonance-and-settlement/native-results.json` | `ebf2d9bb0f7065786c8960f155b93f78f6306e0e26fda71184f9c2a4083bfde1` |
| `r226-native/resonance-and-settlement/transmutation-resonance/transmutation-resonance.json` | `eed03cdb56f6da239650efb8c7856cf53779483ee0a58bf4cd1fa2ce5002b855` |
| `r226-native/resonance-and-settlement/transmutation-original/original/matrix.json` | `1dc448033a2cde9d5ba71e3cf31beee8fc0943a306a9ae1cc8befb9af7d236cd` |
| `r226-native/resonance-and-settlement/terminal-commit/terminal-victory.json` | `1a69a21645c12b082e364731298bc8c26e66036f57f449a86fad9687fed7ad5b` |
| `adv_r246_wp21_records_and_entitlement.gd` | `88cf5e1eba3fbfe65999d3207c06a6ca86da2a694a1dd0c8efc316b1cffba847` |
| `r246-gut-adv/gut.xml` | `4918d9dd7378b1a17ab5365b1ceab87235cc6348d922eed390566533e611c47d` |
| `r246-adv-only/adv.xml` | `9a40a41fe03e05c9bef4483bb893dd9d41dc32b3ff8177a2c5786d187ac0dd5c` |
| `r246-native/shared-codex.json` | `c51e5a2e140c54808cba31cae151d79d42867bc619897fb7eb450a0cd82696bf` |
| `r246-native/solo/solo-terminal-view.json` | `a5ad65a9835ccffffa1210bedf83f414d0ad643977f2b2b374ae1620d51e01fe` |
| `r246-native/shared/alice-hosts/guest-cold-codex.png` | `496415e5b27d67e219e38f1a78f4e6f243f154b6feec71d3be88ea3dc46339b3` |
| `r237-native/enduring-influence-room.json` | `49a0382ea69c113c2e8b26fdd2f825da146d3ef9b792b46953fd5f1300e2b789` |
| `r237-native/rooms/guest/1/host-cold.log` | `8a5f535d759410717e7569dae4c706c9b66ea8743c11335c22693839a8a9c6f7` |
| `r237-native/rooms/host/1/host.log` | `c890fdb01a8a317c370673886bcf9f49bad8380800bc594487bc28db2a9ee8a8` |
| `r237-host-retry/enduring-influence-room.json` | `e3566b3a06430868d71e9287dfd6c6c520a3da027aabea01951d407ee131dc2f` |
| `r237-host-retry/rooms/host/3/host.log` | `6070bee0590b2ec8462784f1ec26723920f8e6487f863d610c509898c1b5cf7e` |
| `adv_r222_scaled_recovery.gd` | `1cd63a45efe0d3f37466fbbb3262967101d69399c7faed1b2ad2227a610e13c1` |
| `r222-gut-adv/gut.xml` | `31b17b75cc70b65b72f04f17265622df073c75197fcb73b56dd55190ad00e727` |
| `r222-gut-adv/adv.xml` | `0a60b46cdf47981af46f381a6d554fca372ab631a82fd468fcec7269c3982440` |
| `r222-native/composition-results.json` | `f5cd75c582e674531fac861d4355043da330199558fdd95d4f69159ba77a6dd7` |
| `adv_r245_wp24_parked_chain.gd` | `3056f3794f88f995a31d04f6dfc8cc97b9dae5d821c95528cc8ae046cbc7d0c8` |
| `r245-gut-adv/gut.xml` | `f3470232caeee8a0564d65fec762a8c96097d4c17b2f5730f09dbda7d8526e01` |
| `r245-adv-final/adv.xml` | `adf4eb397c71e5b2f03355e6a4abb9b04c8aee2e823c38985ccc289a74fb8eca` |
| `r245-native-links/parked-admission-readbacks.json` | `1f75f9c8e4ecff2455b92e2095c501a5fb0814104486b094008821666eacf98c` |
| `r245-native-links/guest-link-history.json` | `a0da7baeabce387eaf60cbb5fdd18ef2ef4ae6de53f7b4402978427fe57faee6` |
| `r245-native-stale-park/host-process-loss.json` | `0a228fbbd5b9ffdbd346267d35b35060ade2a7c15f6380099b6d4833081356db` |
| `r245-native-settlement/parked-admission-readbacks.json` | `160c8a50e18ca6ca57463599cf9b67b8ceda7c7641469ea930c3de81d5b378fa` |
| `r245-native-long-park/bob-cold-admission.log` | `2b31af4e8b8d9c63f2994b36758a35748ca65932c40b23f53faf03829c1d492c` |
| `adv_r223_discovery_replay_counterexample.gd` | `3878a3a1723c06753dd766e8f96bffc258481278adde18cb0afbd0f11d652597` |
| `r245-discovery-ce-final/adv.xml` | `74cd7f44b0d70692f62009474b7fc9269e23abccc558e30a078e8e7587ce9b70` |
| `r245-discovery-ce-final/adv.log` | `c7ceaf82a56dad69d4630b8cd2e2753c496c5679e97b3894b941cbeff313205d` |
| `adv_r252_wp24_cold_restart_chain.gd` | `189fb29fb9b687afd28d213133b828bc922dbb8a6e5fdb65c230954aa7dcce8f` |
| `r252-gut-adv/gut.xml` | `237ff14dc9ea7890a64f90f2ad7e686eac0e2d7258fda8ab868620b276c40001` |
| `r252-adv-v3/adv.xml` | `00de34a4cf74c38b4444cac852b6393cc0e89a94ba9c59e2bb9c222509b40728` |
| `r252-adv-v3/adv.log` | `ec7cb45d09f8d66c5f0017676d23a4ff3271d9778bc63f7bf6e9e8adaf950928` |
| `r252-native-retained-listener/cold-admission.json` | `28069b96df0362fee9aafd025a46344be7297d8c44f4cfc676a4ffe3d147d3c1` |
| `r252-native-reclaim-fence/reclaim-fence.json` | `3f636f37583849d1d6d6bd6c6eb7bc73532cf5d9b89a2437279e17aec5494268` |
| `r252-native-reclaim-fence/parked-admission-readbacks.json` | `d0dc083980ca5158f4d9b09bc5b7d87be3bb00478bd87a0dc5d7ba38afa9c1dc` |
| `r252-native-discovery-park/unified-offensive-room.json` | `b73268542205b6c2550f78b3d11c91814e1e04f566082aa15e305941a7e7f29a` |
| `r252-native-long-park/parked-admission-readbacks.json` | `5b243815144dd29b77b7ba4c9a90e0c6f1f1d078de7ae03a09ce241de8396964` |
| `r252-native-long-park/cold-admission-timing.json` | `ae5501b44bb101308eb2bb1a3ed156d77d44a12007a3720a532792b49e2d9f66` |

### Storage-01 job reconciliation

The following 14 reviewer GUT drafting/superseded scratch jobs succeeded on subsequent clean runs (with all passing `gut.xml` files retained above) and are reconciled as `complete`:

Storage job closed 9ced86eee66d4fcab4038dd57bda5ff5 complete

Storage job closed af5aadf0690c46ce90f2eece92a1ba16 complete

Storage job closed 534799c0452443459048bffa77990cd1 complete

Storage job closed e3f38e1166c548b2b8ce5b88d51d11fe complete

Storage job closed fce098e7b39944569f8becb60e602ced complete

Storage job closed 598014e2d3224441939cc243128ceea1 complete

Storage job closed b36884adb2e2486da4e935fe3bcfc175 complete

Storage job closed ffa0a43df981499185d5479e71c6ff4f complete

Storage job closed 8b0d84c3321e40cc823a838bab30752d complete

Storage job closed 895be6d6c6944f80b4b4148c10dc993c complete

Storage job closed 0792947a2c3f40eca88c6a8d5194f806 complete

Storage job closed b76c32622c874992b5ab68588de41591 complete

Storage job closed ea37441ffcf24c0d9f02c216f70a2715 complete

Storage job closed 4406ab9b69af49418dfdb30962fd73c7 complete

The following 3 native reviewer diagnostic jobs remain **held (`failed`)** to preserve original fault/counterexample evidence:

- `f3ecea5d3d2d4fc180e7161bcaf35fb6` — `R237` native authored signed P16 (`host` learner 0/3 timeout, `WP21-R237-F1`; `guest` learner passed 1/1).
- `4fa30bffcf3b49e0a0c17575b58fd7a7` — `R237` independent `host`-learner retry (`host` learner 0/3 timeout, `WP21-R237-F1`, `0/6` consecutive attempts).
- `c93a405f32e940448653ff4e8140c9ae` — `R244`/`R245` native 720-tick long park (`bob-cold-admission` exit 2 on tick-86 `discovery/W06`, original native witness of `WP24-R223-F1`).
