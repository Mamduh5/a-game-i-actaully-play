# Independent Review Record — 2026-12-08 (Antigravity / Gemini)

**Reviewer:** Antigravity (Gemini), independent non-writing reviewer under [AGENTS.md](../../AGENTS.md) and [Implementation Plan](../IMPLEMENTATION_PLAN.md#plan-workflow).
**Base `dev` snapshot audited:** `8dbf1b8d` through `85882e38` (review queue cleared across 16 submitted scopes; `R222`, `R223`, `R224`, `R225`, and `R226` were released concurrently while verification ran and remain `REVIEW REQUIRED` for the next review pass).
**Reviewer evidence root:** `.qa-evidence/REVIEW-2026-12-08-antigravity/` (all Godot/GUT and native runs executed through `tools/storage.py run ... --role reviewer`).

## Provenance and integrity audit

An independent automated audit (`audit_queue.py` + `audit_new3.py`, retained in `queue-integrity.json` and `queue-integrity-new3.json`) checked every submitted candidate before behavioral verification:

- **16/16** Git candidate heads resolved to the exact reported tree SHA with valid base ancestry (`git merge-base --is-ancestor`).
- **125/125** cited writer artifact SHA-256 digests matched on disk (`0` missing, `0` mismatches): `94/94` across `R199`, `R204`, `R207`, `R208`, `R210`–`R218`, plus `31/31` across `R219`, `R220`, `R221`.
- **16/16** stamped `dispatch-source.json` files matched their candidate full commit SHA and every output binary digest matched on disk.
- Full source diffs (`src/`, `tests/`, `docs/`, `dev/`) and rendered PNG captures (`R204/tier-steady.png`, `R207/alice-guest-suspended.png`, `R216/bob-guest-recovered.png`, `R214/solo-terminal.png`, `R199/guest-impact.png`, `R219/bob-guest-primeval-warning.png`, `R219/bob-guest-primeval-arrival.png`, `R220/alice-host-interrupted.png`, `R221/alice-host-recovered.png`) were directly inspected.
- For Dev-only candidate `R199` (`2d28f157..9af065d0`), `git diff 2d28f157..9af065d0 -- src/ tests/ assets/ tools/ project.godot export_presets.cfg` and `git diff 2d28f157..8dbf1b8d -- src/ tests/ assets/ tools/ project.godot export_presets.cfg` are both empty.

## Disposition summary

| Scope | Package | Candidate range (short) | Independent disposition | Decisive reviewer verification |
|---|---|---|---|---|
| `R204` | WP27 + C10 | `8496a3b8..92c53dea` | **APPROVED FOR INTEGRATION** | Clean-archive `840/840` GUT + adversarial recipes 10–13 (`1/1`); native scaling (4/4), clock retry (4/4; initial tick-90,041 defeat capture retained), and all 5 Transmutation/settlement regressions (3/3 JSON matrices byte-identical to R197). |
| `R207` | WP24 | `2543468a..91a8b884` | **APPROVED WITH R216** | Base live-link return scope; `R216-F1` guest-only delay fix verified in `R216` (`157e8eea`). Integrate via `R216`. |
| `R216` | WP24 | `91a8b884..157e8eea` | **APPROVED FOR INTEGRATION** | Clean-archive `841/841` GUT + adversarial (`2/2`: timestamp-0, >180s healthy-host guest survival, clock-rollback & `INT_MAX` guard, `SharedRecoveryFrame` malformed checks & `HISTORY_SIZE=8192` ring eviction); native `late-guest`, `listener`, `guest-link` passed 6/6 arms. |
| `R208` | WP24 | `b504dcf9..afa6ef0d` | **APPROVED FOR INTEGRATION** | Clean-archive `838/838` GUT + adversarial (`1/1`: cold rebuild after epoch-2 tick-90,601 advance, self/unknown/wrong-key/wrong-run refusals, unopened admission fence); native `AGIP_WP24_OPENING_WITNESS=1` victory + `compare_opening_readbacks.py` passed both host roles. |
| `R212` | WP24 | `2bb0cd05..ac6d1be8` | **APPROVED FOR INTEGRATION** | Covered cumulatively by `R215` (`845/845` GUT + `2/2` adversarial); exact `ac6d1be8` native `shared-victory` passed both host assignments, verifying the `wp23_shared_victory_probe.gd` paid-projectile wait fix. |
| `R213` | WP24 | `346e4cce..34eb7d34` | **APPROVED FOR INTEGRATION** | Covered cumulatively by `R215` (`845/845` GUT + `2/2` adversarial challenging dropped conflicts, extra conflict keys, overflow+accepted mixes, stale watermarks, and cursor preservation). |
| `R215` | WP24 | `34eb7d34..2aefe756` | **APPROVED FOR INTEGRATION** | Clean-archive `845/845` GUT + adversarial (`2/2`: overclaimed `through`, tampered end digest, skipped idle frame, `MAX_BYTES` bound, cold SQLite replay match); native `active-recipe-frontiers`, `room-exit-crossed`, `solo-historical-proofs` passed 3/3. |
| `R220` | WP24 | `27f5a969..f4ef1eeb` | **APPROVED FOR INTEGRATION** | Covered cumulatively by `R221` (`847/847` GUT) + independent adversarial (`1/1`: guest standing refusal with guest & host keys, invalid cut/epoch/tick/public-only signer refusal, write refusal & clean retry, cold readback); native `verify_interruption.py` passed both host roles (parked tick 62). |
| `R221` | WP24 | `13dccdfb..6573c280` | **APPROVED FOR INTEGRATION** | Clean-archive `847/847` GUT + adversarial (`1/1`: empty suffix, missing-frame gap, scope isolation on generation/epoch/tick/run, write refusal retry, cold SQLite replay & tampered-digest refusal); native `verify_admission_capture.py` passed both host roles (60 frames, 8 active, live==cold). |
| `R210` | WP27 | `a965efef..765e9a3d` | **APPROVED FOR INTEGRATION** | Base `WorldActivity` warning/clearance scope verified cumulatively via `R217`/`R218` (`845/845` GUT + `3/3` adversarial: blocked announced point skips without teleporting even with a 2nd valid point). Non-blocking label note recorded below. |
| `R211` | WP27 | `765e9a3d..2bee0394` | **APPROVED FOR INTEGRATION** | GDS §§23.4–23.5 party/tier capacity floor and `Quantity.outward_ratio` period ceiling independently audited and verified across `N=1..4` matrix and extreme-tier clamping (`3/3` adversarial). |
| `R217` | WP27 | `2bee0394..bac8fd16` | **APPROVED FOR INTEGRATION** | Regional/world capacity & corpse-release verified (`3/3` adversarial including real `CombatKernel` lethal kill freeing regional slot immediately); exact `bac8fd16` native `active-recipe-frontiers`, `solo-historical-proofs`, `room-exit-crossed` passed 3/3. |
| `R218` | WP27 | `bac8fd16..5da165b2` | **CHANGES REQUESTED** (`WP27-R218-F1`) | Confirmed production tick-ordering defect in `WorldActivity.advance()` (`src/world/world_activity.gd:293-297`): `play.call()` (`StarterEncounter._play()`) settles player paid contacts *before* `_spawn_due()` spawns reinforcements. Proven by standalone tick-25 `W03` Staff counterexample. |
| `R219` | WP27 | `bcafef5d..eeb58748` | **CHANGES REQUESTED** (`WP27-R218-F1` inherited) | Inherits `WP27-R218-F1` unchanged from `R218` (verified directly on `eeb58748`). Recipe 14 topology sweep (`16/16` seeds, 3 directions, `0` blocked), legacy recipe 13 reopen, and obstructed-point skip passed (`847/847` GUT + `2/2` adv). Native `bob hosting` also exposed a Dev guest-probe capture race (`WP27-R219-N1`, held job `a9abd383512a4043a84216a6b44d6cb9`). |
| `R199` | WP21 | `2d28f157..9af065d0` | **APPROVED FOR INTEGRATION** | Dev-only witness (zero runtime/test/Player diff). Solo `R198/verify_impact.py` passed headless & rendered; uncontested native `signed-geometry-impact` passed both `host` (attempt 4, tick 907) and `guest` (attempt 10, tick 493) with cold readback, issuer `ack_generation=12`, and locked observers. Initial CPU-contended guest timeout retained in held job `557d6ea2029a42b1b47a44b9a67348b8`. |
| `R214` | WP21 | `d5fb4e40..f6d1db41` | **APPROVED FOR INTEGRATION** | Clean-archive `842/842` GUT + adversarial (`1/1`: pre-gateway null, early gateway 1200+345=1545, post-`prepare()` choice captured while unchosen excluded, cold reopen & legacy/missing `{}`); native `solo-terminal` + `check_solo_context.py`, `terminal-commit`, `solo-historical-proofs` passed. Integration note: retain `R212`'s `wp23_shared_victory_probe.gd` paid-projectile wait fix (pre-R212 race hit on `bob hosting`, held job `2f54ee5949d648aab87689581e5b7ca4`). |

---

<a id="wp24-recovery-and-admission-dispositions"></a>

## WP24 · Live-link return, opening custody, admission replay, interruption and parked capture

### R207 (`91a8b884`) and R216 (`157e8eea`) — Live-link resumption and healthy-host guest return window

- **Disposition:** `R216` **APPROVED FOR INTEGRATION**; `R207` **APPROVED WITH R216** (integrate via `R216`, which resolves `R216-F1` on `R207`).
- **Independent checks:**
  - Clean-archive GUT on `157e8eea` (`r216-gut-adv/gut.xml`): **`841/841` passed** (`0` failures, `0` errors).
  - Independent adversarial `adv_r216_live_recovery.gd` (`r216-gut-adv/adv.xml`): **`2/2` passed** — verified timestamp-0 start and immediate return, healthy-host guest survival past 180,001 ms, monotonic clock-rollback refusal, `INT_MAX` overflow guard, `SharedRecoveryFrame` malformed stage/run/size rejection, and `HISTORY_SIZE = 8192` ring eviction.
  - Independent native `R207/verify_live_link.py late-guest listener guest-link` (`r216-native/live-link-results.json`): **6/6 arms passed (`exit 0`)** across Alice and Bob hosting.
- **Scope boundary:** Covers surviving-process live link recovery; full durable process-restart proof, publication coverage, and partition fencing remain on downstream WP24 scopes.

### R208 (`afa6ef0d`) — Durable original shared opening

- **Disposition:** **APPROVED FOR INTEGRATION.**
- **Independent checks:**
  - Clean-archive GUT on `afa6ef0d` (`r208-gut-adv/gut.xml`): **`838/838` passed** (`0` failures, `0` errors).
  - Independent adversarial `adv_r208_durable_opening.gd` (`r208-gut-adv/adv.xml`): **`1/1` passed** — confirmed cold rebuild after epoch-2 tick-90,601 projection advance, rejected self-guest, unknown guest, wrong signing key, and wrong run ID, and verified the reconstructed encounter stays unopened (`submit() == INACTIVE`, `close_tick() == false`, `begin_ordinary_session() == false`, profile generation unchanged).
  - Independent native `AGIP_WP24_OPENING_WITNESS=1` `R180/verify_victory_room.py` + `R208/compare_opening_readbacks.py` (`r208-native/opening-readbacks.json`): **PASSED (`exit 0`)** in both host roles (`alice hosting` and `bob hosting`, `R208_OPENING_READBACKS_VERIFIED`).

### R212 (`ac6d1be8`), R213 (`34eb7d34`), and R215 (`2aefe756`) — Reliable admission checkpoint, canonical replay and bounded SQLite suffix

- **Disposition:** `R212`, `R213`, and `R215` **APPROVED FOR INTEGRATION.**
- **Independent checks:**
  - `R215` (`2aefe756`) carries the cumulative production and unit-test code of `R212` (`346e4cce`) + `R213` (`34eb7d34`) + `R215` (`2aefe756`); `R212` (`ac6d1be8`) additionally fixes the Dev `wp23_shared_victory_probe.gd` paid-projectile wait before staged gateway clock advance.
  - Clean-archive GUT on `2aefe756` (`r215-gut-adv/gut.xml`): **`845/845` passed** (`0` failures, `0` errors).
  - Independent adversarial `adv_r215_admission_suffix.gd` (`r215-gut-adv/adv.xml`): **`2/2` passed** — confirmed legacy checkpoint accepted non-detached and refused detached; detached refuses `submit()` and unstaged `close_tick()`; rejected dropped conflicts, extra conflict keys, overflow+accepted mixes, and stale reliable watermarks while preserving the replay cursor; confirmed `SharedAdmissionSuffix` refuses overclaimed `through`, tampered end digest, and skipped idle frame, enforces `<= ProfileMutation.MAX_BYTES`, and reproduces exact checkpoints across cold SQLite replay.
  - Independent native `R215` (`r215-native/native-results.json`): **3/3 passed (`exit 0`)** (`active-recipe-frontiers`, `room-exit-crossed`, `solo-historical-proofs`).
  - Independent native `R212` (`r212-native/native-results.json`): **`shared-victory` passed (`exit 0`)** in both host roles, confirming the paid-projectile wait fix.

### R220 (`f4ef1eeb`) and R221 (`6573c280`) — Original host interruption receipt and parked host admission capture

- **Disposition:** `R220` and `R221` **APPROVED FOR INTEGRATION.**
- **Independent checks:**
  - Clean-archive GUT on cumulative `R221` (`6573c280`, `r221-gut-adv/gut.xml`): **`847/847` passed** (`0` failures, `0` errors).
  - Independent adversarial `adv_r221_interruption_and_parked_admission.gd` (`r221-adv-only/adv.xml`): **`2/2` passed**:
    - `R220`: confirmed a guest profile holding an authentic remote binding (`issuer=alice, recipient=bob`) is refused by `SharedRunInterruption.confirm()` under *both* `guest_key` and `issuer`; confirmed refusal of public-only signer, `generation <= 0`, invalid `epoch` (`0`, `3`), invalid `tick` (`-1`, `MAX_TICK + 1`); confirmed held SQLite write fails closed and retries cleanly once; confirmed mutated `(generation, epoch, tick)` is refused while identical replay is idempotent without advancing profile generation; confirmed cold reopen matches exact cut.
    - `R221`: confirmed empty tick-0 suffix cannot attest; confirmed refused scope arguments (`wrong-run`, `generation <= 0`); confirmed refused SQLite write fails closed and retries cleanly; confirmed `SharedAdmissionSuffix.read_parked` rejects mismatched generation, epoch, tick, and run ID on cold reopen; confirmed detached replay matches authoritative checkpoint (`reliable_sequences` including `9007199254740993`) and fails closed on tampered digest; confirmed missing-frame gap causes both `parked_frontier()` and subsequent `append_closed_frame()` to fail closed.
  - Independent native `R220` (`R220/verify_interruption.py`, `r220-native/interruption-readbacks.json`): **PASSED (`exit 0`)** in both host roles — parked at epoch 1 tick 62 (`common: 3` on Alice host, `6` on Bob host), live and cold host interruption receipts matched identically, both guest cuts empty (`{}`), and `victory: false` across all four profiles.
  - Independent native `R221` (`R221/verify_admission_capture.py`, `r221-native/parked-admission-readbacks.json`): **PASSED (`exit 0`)** in both host roles — both captured `60` frames (`first: 0`, `through: 60`, `active: 8`), live and cold digests matched identically, authority resumed live (`60 -> 71` Alice, `60 -> 70` Bob), and guests reached `acknowledged: 4`.
- **Scope note:** `R220` covers surviving-process expiry; abrupt host process death without an interruption tombstone is separately tracked under `R225-F1` / `R227`.

---

<a id="wp27-and-c10-recipe-and-reinforcement-dispositions"></a>

## WP27 and C10 · Opening recipe composition and reinforcement pipeline

### R204 (`92c53dea`) — Opening recipe 13 composition (WP27 scaling + clock + C10 Transmutation)

- **Disposition:** **APPROVED FOR INTEGRATION.**
- **Independent checks:**
  - Clean-archive GUT on `92c53dea` (`r204-gut-adv/gut.xml`): **`840/840` passed** (`0` failures, `0` errors).
  - Independent adversarial `adv_r204_opening_recipes.gd` (`r204-gut-adv/adv.xml`): **`1/1` passed** — verified cold recipe matrix 10–13, invalid recipe versions `0`, `14`, and `-1` refused, and shared recipe 13 enables `transmutation_resonance` on *both* host and guest prepared seats.
  - Independent native scaling (`r204-native/scaling/scaled-openings.json`): **4/4 passed** — headless (`tick 121`, `max 40.000145`, cold balance `6`), rendered (`tick 127`, `max 40.000159`, cold balance `6`), and both signed rooms (`60.0` HP/max on host and guest at tick `0`, recipe `13`).
  - Independent native clock (`r204-clock-retry/clock-results.json`): **4/4 passed** (`headless`, `rendered`, `alice hosting`, `bob hosting`). The initial `r204-native` attempt legitimately hit a combat defeat at tick `90,041` during the rendered 2-second Collapse notice wait (reproducing the exact behavior documented in `WP27.md`, retained under held job `410ca4a6e54844b7ba89ca18cb2a9548`); the fresh `verify_clock.py` retry passed all four arms cleanly.
  - Independent native resonance & settlement (`r204-resonance-settlement/native-results.json`): **5/5 passed (`exit 0`)** (`transmutation-resonance`, `transmutation-original`, `solo-historical-proofs`, `signed-unified-offensive`, `terminal-commit`), with all three JSON matrices (`transmutation-resonance.json`, `transmutation-original/original/matrix.json`, `terminal-victory.json`) matching `R197` / writer **byte-for-byte**.

### R210 (`765e9a3d`), R211 (`2bee0394`), and R217 (`bac8fd16`) — Warned reinforcement, bounded cadence/capacity, and regional/world limits

- **Disposition:** `R210`, `R211`, and `R217` **APPROVED FOR INTEGRATION.**
- **Independent checks:**
  - Verified GDS §§23.4–23.5 formulas (`Population_party(N) = 1 + 0.25*(N-1)`, `ReinforcementFrequency_party(N) = 1 + 0.25*(N-1)`, floored capacity, ceiling period via `Quantity.outward_ratio`, extreme-tier ceiling clamping) directly against `src/world/world_activity.gd`.
  - Clean-archive GUT verified cumulatively (`r218-gut-adv/gut.xml`, **`845/845` passed**, `0` failures, `0` errors) and exact `bac8fd16` native regressions (`r217-native/native-results.json`, **3/3 passed (`exit 0`)**: `active-recipe-frontiers`, `solo-historical-proofs`, `room-exit-crossed`).
  - Independent adversarial `adv_r218_reinforcements.gd` (`r218-adv-pass/adv.xml`): **`3/3` passed** — verified blocked announced point skips without teleporting even when a 2nd clear point exists; verified regional overflow while global capacity remains available; verified a real `CombatKernel` lethal kill turns a living resident into a corpse releasing regional capacity immediately; verified exact floor/ceil capacity and period matrix across `N=1, 2, 3, 4` and extreme tier clamping; verified storage deadline refusal on a spawn tick fences cleanly and spawns once on recovery.
- **Non-blocking diagnostic label note:** In `src/world/world_activity.gd:344-388`, when a warned site was full at its warning tick (so no warning was announced and `plan.population_full` was cleared) and a living resident dies before `plan.next`, `_frame.spawns` records `[id, &"no_clearance"]` rather than `[id, &"full"]`. No unwarned enemy spawns (gameplay safety is unaffected).

### R218 (`5da165b2`) — Encounter reinforcement settlement and visibility — **CHANGES REQUESTED (`WP27-R218-F1`)**

- **Disposition:** **CHANGES REQUESTED (`WP27-R218-F1`).**
- **Finding `WP27-R218-F1` (production tick-ordering defect):**
  - **Contract:** [WP27.md](WP27.md#r218-encounter-reinforcement-settlement-and-visibility) commits that *"Each valid spawned actor enters the encounter's target registry, recipient view and ordinary earning rules **before enemy decisions and paid contacts settle on the spawn tick**"* and explicitly directs independent challenge of *"an eligible same-tick paid contact"*.
  - **Observed defect:** In `src/world/world_activity.gd:293-297`, `WorldActivity.advance()` invokes `play.call()` (`StarterEncounter._play()`) **before** `_spawn_due(tick, admit_spawn)`. Inside `StarterEncounter._play()`, player targeting (`targets[id]`), manual attacks (`_try_manual`), weapons (`try_weapon`), and all ongoing/delayed player deliveries (`seat.combat.advance` [including `_resolve_sigil` for `W03` Staff, projectiles, Echoes, Transmutation], `seat.orbit.advance`, `seat.familiar.advance`, `seat.mines.advance`, `seat.lance.advance`, `seat.shard.advance`, `seat.tether.advance`, `seat.guardian.advance`) resolve contacts against `_geometry` **before** `_spawn_due()` registers the reinforcement into `_geometry`, `_enemies`, `_enemy_earnings`, or `targets`.
  - **Reproducible independent counterexample** (`adv_r218_same_tick_counterexample.gd`, `r218-counterexample/adv.log`, `1/1` passing defect witness):
    - Setup: `H01` + `W03` (Staff, sigil placed tick 1, `delay_ticks = 24`, resolves tick `25`, radius `65`), stationary `anchor` at `(110, 128)` (`750` scaled HP), reinforcement `front` at `(140, 128)` (distance `30 <= 65`, `10` base HP, `7` common currency, `100` XP).
    - **Control (`spawn_tick = 24`):** `WP27_R218_F1_CONTROL {"anchor_after":"726@1e-0","anchor_before":"750@1e-0","anchor_damaged":true,"pending":7,"rewards":[1],"spawn_alive":false,"spawn_hp":"0@1e-0"}` — the tick-25 Staff sigil damages `anchor` (`750 -> 726`) and kills `spawn/5:front/24`, earning reward `[1]` and `7` pending common currency.
    - **Defect (`spawn_tick = 25`):** `WP27_R218_F1_DEFECT {"anchor_after":"726@1e-0","anchor_before":"750@1e-0","anchor_damaged":true,"pending":0,"rewards":[],"spawn_alive":true,"spawn_hp":"15000002@1e-6"}` — the identical tick-25 Staff sigil damages `anchor` identically (`750 -> 726`), yet **completely misses** `spawn/5:front/25` (`15.000002` full scaled HP, `rewards: []`, `pending: 0`).
  - **Required correction:** Preserve player movement (`_move_seat`) before `_spawn_due()` so moving onto an announced arrival point still blocks clearance under GDS §23.4, then execute `_spawn_due(tick, admit_spawn)` (admitting valid reinforcements into `_geometry`, `_enemies`, `_enemy_earnings`, and `targets`) **before** player combat inputs/deliveries (`_try_manual`, `try_weapon`, `combat.advance`, `orbit.advance`, `mines.advance`, `familiar.advance`, `lance.advance`, `shard.advance`, `tether.advance`, `guardian.advance`) and enemy `decide()`/`release()` settle on the spawn tick. Add a unit regression covering an eligible same-tick paid contact (e.g., pre-committed Staff sigil or projectile resolving on the spawn tick) and re-run native regressions.
  - **Scope separation:** `R210`, `R211`, and `R217` (pure `WorldActivity` scheduling/capacity) do not depend on encounter combat ordering and are independently approved above.

### R219 (`eeb58748`) — Authored Primeval reinforcement opening — **CHANGES REQUESTED (`WP27-R218-F1` inherited)**

- **Disposition:** **CHANGES REQUESTED** (inherits `WP27-R218-F1` unchanged from `R218`).
- **Independent checks:**
  - Clean-archive GUT on `eeb58748` (`r219-gut-adv/gut.xml`): **`847/847` passed** (`0` failures, `0` errors).
  - Independent adversarial `adv_r219_primeval_opening.gd` (`r219-adv-only/adv.xml`, `r219-adv-only/adv.log`): **`2/2` passed**:
    - **Recipe 14 & topology sweep:** Swept 16 distinct world seeds (`1..16`, covering 3 initial topology directions `{"-1,0": 3, "0,1": 6, "1,0": 7}`); **0/32** authored arrival points were obstructed (`blocked=[]`). Verified legacy recipe 13 cold rebuild retains world scaling + `transmutation_resonance` with no `primeval_fanglings` schedule. Verified blocking point 0 redirects warning to point 1 and subsequently obstructing point 1 before the due tick skips without teleporting.
    - **Inherited defect confirmation:** Reproduced `WP27-R218-F1` directly on `eeb58748` (tick-25 Staff sigil hit `anchor` and bypassed `spawn/5:front/25`).
  - **Independent native witness (`r219-native`, held diagnostic job `a9abd383512a4043a84216a6b44d6cb9`) — Dev probe race note (`WP27-R219-N1`):**
    - `headless` solo, `rendered` solo, and `alice hosting` all passed (`alice-host`: `tick 7205`, `alice-guest`: `tick 7203`).
    - On `bob hosting`, the host spawned and observed `spawn/18:primeval_fanglings/7200` at tick `7,205` (`distance 5.1`), then timed out at tick `7,469` (`stage: "confirm the guest arrival capture before departure"`), while `bob-guest` reached tick `7,467` with `stage: "receive the authored arrival"`.
    - Inspection of `r219-native/rooms/bob-host-primeval-arrival.png` shows a live Bow auto-attack projectile already in mid-flight toward the newly spawned Fangling at tick `7,205`, while `bob-guest` was blocked saving `bob-guest-primeval-warning.png` (captured near ~75% warning arc). Because the Bow killed the Fangling before the guest resumed polling `_play._view`, the guest probe missed the live arrival snapshot permanently.
    - **Recommendation when retesting R219 after fixing `WP27-R218-F1`:** Capture `guest-primeval-warning.png` well before tick `7,200` (or latch the first observed arrival snapshot on view receipt before awaiting disk PNG writes) so the guest probe cannot miss a legitimately spawned-and-eliminated Fangling.

---

<a id="wp21-career-and-solo-context-dispositions"></a>

## WP21 · Authored co-op Geometry of Impact and settled solo victory context

### R199 (`9af065d0`) — Authored private-room Geometry of Impact (Dev-only)

- **Disposition:** **APPROVED FOR INTEGRATION.**
- **Independent checks:**
  - Confirmed zero diff vs `2d28f157` and `dev` across `src/`, `tests/`, `assets/`, `tools/`, `project.godot`, and `export_presets.cfg`.
  - Independent solo regression `R198/verify_impact.py` (`r199-solo/impact-career.json`): **PASSED (`exit 0`)** in both headless and rendered modes (`wildborn/quillstorm/0` at tick `421`, `wildborn/dreadstalker/0` at tick `541`, cold reopen, 30-common purchase, live rank-1 Ricochet Shard hit).
  - Independent uncontested native `signed-geometry-impact` (`r199-native-uncontested/signed-geometry-impact/geometry-of-impact-room.json`): **PASSED (`exit 0`)** in both learner roles:
    - **`host` (attempt 4):** Alice earned P13 (`W01`) at tick `907` (`wildborn/thornback/0` into `ancient_worldtree` at tick `787`, approach `8.561`; `wildborn/prowler/0` into `ancient_foundry` at tick `907`, approach `10.996`); cold Alice `discovered: true`, `count: 1`, `candidate_eligible: false`; cold Bob `discovered: false`, `count: 0`.
    - **`guest` (attempt 10):** Alice (guest) earned P13 (`W01`) at tick `493` (`wildborn/thornback/0` into `ancient_foundry` at tick `433`, approach `0.0521`; `wildborn/dreadstalker/0` into `ancient_worldtree` at tick `493`, approach `5.448`); guest applied `apply/64808218...`; cold Bob issuer confirmed `ack_generation: 12`, `pending: 0`, `discovered: false`; cold Alice confirmed `discovered: true`, `count: 1`, `candidate_eligible: false`.
  - **Operational note:** An earlier reviewer run executed concurrently with an 845-test GUT process passed `host` (attempt 4) but timed out across 10/10 `guest` attempts under CPU contention (retained under held job `557d6ea2029a42b1b47a44b9a67348b8`). Run `signed-geometry-impact` uncontested during future regressions.

### R214 (`f6d1db41`) — Settled solo victory context

- **Disposition:** **APPROVED FOR INTEGRATION.**
- **Independent checks:**
  - Clean-archive GUT on `f6d1db41` (`r214-gut-adv/gut.xml`): **`842/842` passed** (`0` failures, `0` errors).
  - Independent adversarial `adv_r214_solo_victory_context.gd` (`r214-adv-only/adv.xml`): **`1/1` passed** — verified pre-gateway `draft()` returns `null`; verified early gateway tick `1,200` + `345` arena ticks = `1,545`; verified reward chosen *after* `prepare()` is captured while an unchosen second offer is excluded; verified cold reopen matches exact build/clocks; verified missing and legacy v1 solo victories return `{}`.
  - Independent native `R214` (`r214-native`, held job `2f54ee5949d648aab87689581e5b7ca4`): `solo-terminal` + `R214/check_solo_context.py` **PASSED** (*"Both solo victory contexts matched cold readback. The defeat contained no victory context."*), `terminal-commit` **PASSED**, `solo-historical-proofs` **PASSED**, and `shared-victory` passed `alice hosting`. On `bob hosting`, `R214` (branched before `R212`) hit the known pre-R212 `wp23_shared_victory_probe.gd` paid-projectile wait race (`Run interrupted`, HP `91.2/100`), which is already fixed in `R212` (`ac6d1be8`) and independently verified passing in `r212-native`.
- **Integration note:** When integrating `R214`, retain `R212`'s `wp23_shared_victory_probe.gd` paid-projectile wait fix.

---

<a id="reviewer-evidence-and-storage-reconciliation"></a>

## Reviewer evidence artifacts and Storage-01 reconciliation

All independent reviewer evidence lives under `.qa-evidence/REVIEW-2026-12-08-antigravity/`:

| Artifact under `.qa-evidence/REVIEW-2026-12-08-antigravity/` | SHA-256 |
|---|---|
| `queue-integrity.json` | `9f26de5f42ceb2e78ea1b1eacaf0fe9e7597092f41a689e6626f75a2371bc0ef` |
| `queue-integrity-new3.json` | `31ba4002932c967d77ec31fa53c1eef46a7fbd34f88c17d15b3649f359359faf` |
| `run_source_gut_adv.py` | `21e67b3c788e1f98220824a91e33f880fd92ce4a90c66eb98ff81633f1431388` |
| `adv_r216_live_recovery.gd` | `0f74a455d2234a279b2de011981bf363c25303b0a4d25a72bbc0e24f8ed9002b` |
| `adv_r208_durable_opening.gd` | `6a0e1121a51d92a34f1e491bef62862b2205c2d1c2c237c4f7cf191e0a9dd2b7` |
| `adv_r215_admission_suffix.gd` | `ed0b023f21c2e0409e339d1276e5ce21cef72b6894ce53c7e8a4a64a724f2bec` |
| `adv_r214_solo_victory_context.gd` | `ba15e3d54fd7dcd308a13bf233b33d3916ddd913fcd0696dd95e3c12a263434a` |
| `adv_r218_reinforcements.gd` | `883b4cc428f1e79a6f5cd31330eb1387bdccbba85d840ea1f8edfc994daed011` |
| `adv_r218_same_tick_counterexample.gd` | `3ea7a2f2841863c04f86c6cfe15430750dd7f4955cd2dfae0009bc44f14ebd34` |
| `adv_r204_opening_recipes.gd` | `c4a613963d1e7a25d5ae21c6ea50033d22c92d22eadca074dc3b69bbc369b216` |
| `adv_r221_interruption_and_parked_admission.gd` | `77df76a2f89714407f0cb6166326a94b961bed9026c5483df18c77b32d118dd1` |
| `adv_r219_primeval_opening.gd` | `4ceb446f100ac349cb3f7cdea30ef7494941f24df86ec0d3a3774687813850d6` |
| `r216-gut-adv/gut.xml` | `64207184b11372b48e00ffec45eda839c8502ae8c7e7de2c446d43ce64c0fdb4` |
| `r216-gut-adv/adv.xml` | `97eb3e3b235b2eebeebb8205c5b4cfb3822c30d0fdd78d82c000fbd54f2cf41b` |
| `r216-native/live-link-results.json` | `afc1b20d1f444239602a7318f9427a213bf24beee4df8c7cf247d70be5083e0c` |
| `r208-gut-adv/gut.xml` | `244e7569b0deaf7f0454017188a858aede6308852b887872166f617b538b8054` |
| `r208-gut-adv/adv.xml` | `3b56c4a44c755fac8d60972d3478326cca0cff5ad9d7496de1130fc10d4d8f53` |
| `r208-native/opening-readbacks.json` | `8c925079e5e9ab32bfd05b73d5ec3180ea07a0644e53ffe5cad1d8e5af586538` |
| `r208-native/victory-room.json` | `25d78188f08fe544f3d7439750d095f9e27e141e254d86063a8353fed361e453` |
| `r215-gut-adv/gut.xml` | `358b56d2edebfa612e1a2fa4b7cf5f08573294e4b4b62637b2c0f7aea336b794` |
| `r215-gut-adv/adv.xml` | `cb03eef080afd69897c6bc9db7a55a435bc12286ae51844008808931df5afa74` |
| `r215-native/native-results.json` | `7a060bee5f30dbbde0076d234c2512b6fb6bf9a1fdd0fa4e44aaeed7fbe63fb6` |
| `r212-native/native-results.json` | `28930b674d726027bc40865108067cc47a823730c1b807d9b147d098ff1d3f4a` |
| `r212-native/shared-victory/victory-room.json` | `14d532e1b35d56a9eafe6036006b753f17bc37b16a0c1b407cbb8565fe79658c` |
| `r214-gut-adv/gut.xml` | `df6777b232978505d808f24d9b98e79f75787b64717216f52956a48c9decb1c0` |
| `r214-adv-only/adv.xml` | `73aee7c73bf4be30db7820c0bc17ffd4d19d7242be7200045f7723c88f47e3cc` |
| `r214-native/solo-terminal/solo-terminal-view.json` | `6aa79e3d480741b9a514416c71b15552687487d9141e735d30c65bf509a66be7` |
| `r214-native/native-results.json` | `e7a75f9ea81b9ff0cb41a380eb6984b707ab7cc495234aba5bd58ce2b0c3781f` |
| `r217-native/native-results.json` | `dd2508979b1b27aad3e31132c97f1af1526e27ee6eb1ca1703542ccb0812349e` |
| `r218-gut-adv/gut.xml` | `eb8780eaecc227b9ebfcd9853a0da4711766f349762676f575b5b4e9fa185665` |
| `r218-adv-pass/adv.xml` | `68c51e57c24d632268afa4746d9cc9edbdc91e621c7d36943331b33a25524b1f` |
| `r218-counterexample/adv.xml` | `2b840e83dd43ce15936d6d4fdb6a13edc14ba6e322a7913edbe2f28d2caadec2` |
| `r218-counterexample/adv.log` | `66813093685c10f7489a0237907669afa7162089ade08da4f67fb9aa7665d541` |
| `r204-gut-adv/gut.xml` | `3a664a504267caf3e8ea2ea84ed326b656bf78a73705c9cc2383fbaa5c3fe4ed` |
| `r204-gut-adv/adv.xml` | `b7a9f8bdeb76d6050e25c789141dbbfb2085ec84e7bd01a708e71e29caf23b6e` |
| `r204-native/scaling/scaled-openings.json` | `c846d8c0f771e7b3c52b3391ea27dcbad6547f700e66ad0ae5d778326162518c` |
| `r204-native/clock/rendered/solo.log` | `4967db40aff22bf6d06602185acaddbefe07fc10c0bbcff8cd8a750075931c7b` |
| `r204-clock-retry/clock-results.json` | `63daff60edf2c12ae4a386cef8546a6f2668e707a55dabd117f2ec9ddd153919` |
| `r204-resonance-settlement/native-results.json` | `ebf2d9bb0f7065786c8960f155b93f78f6306e0e26fda71184f9c2a4083bfde1` |
| `r204-resonance-settlement/transmutation-resonance/transmutation-resonance.json` | `eed03cdb56f6da239650efb8c7856cf53779483ee0a58bf4cd1fa2ce5002b855` |
| `r204-resonance-settlement/transmutation-original/original/matrix.json` | `1dc448033a2cde9d5ba71e3cf31beee8fc0943a306a9ae1cc8befb9af7d236cd` |
| `r204-resonance-settlement/terminal-commit/terminal-victory.json` | `1a69a21645c12b082e364731298bc8c26e66036f57f449a86fad9687fed7ad5b` |
| `r199-solo/impact-career.json` | `b9c03f25adbaacd7a770285ed81f6dc2b0476ea6966037000d040bd33710abc4` |
| `r199-native/signed-geometry-impact/driver.log` | `2fca0ab9285a6b96f4c1b2bcecee7a292692c793cd08bc98836e52448bee13c1` |
| `r199-native-uncontested/signed-geometry-impact/geometry-of-impact-room.json` | `7c86a4ed6a20f01325756f0398d743c2459c17f5d024cfd64ee503209134a244` |
| `r199-native-uncontested/native-results.json` | `0aed05e57405f58ceb4c6a17f2c8d5a1683fd55a1fed064c1a8d8a5c03ce1e26` |
| `r220-native/interruption-readbacks.json` | `af939bf060ed4878507235d66fed4b1c4f7985bfc8b0165cd91c0ccb762891ff` |
| `r221-gut-adv/gut.xml` | `cba8bddd11102867b91ab8628edc33c4edde9b8f2e8cbe8e5b027cfc8307ff9c` |
| `r221-adv-only/adv.xml` | `ede07fd1f6dded37005b8d3b86bec06212cdb270ffeba785d619e7c7227d49a6` |
| `r221-native/parked-admission-readbacks.json` | `af9d8197e67a06b047f85db07fd3c451f1ca6a72c8da758659266bf279f43f14` |
| `r219-gut-adv/gut.xml` | `0b0a97c1753acb9d849a7327c8b20f652e3c34d3849dd89f93168b66d725af26` |
| `r219-adv-only/adv.xml` | `96d1b736ca4387a6af64720d99685f5f7a98d8b7ae9f9213d54913c850adb163` |
| `r219-adv-only/adv.log` | `e2885d9d4bd36e332e875480bdaf15865834d946911f48b369583068515e709f` |
| `r219-native/rooms/bob-host.log` | `1b9fd52a7cad460a3b25aa23f77fa0b1f6ee47a78342fc0a8c7a4eee6a7f8683` |
| `r219-native/rooms/bob-guest.log` | `4b14cedb894a72e1ec9d0b8ede09a0f5933c6bdeea80f35da4bf8b63c451c602` |
| `r219-native/rooms/bob-host-primeval-arrival.png` | `a8490cf3da8aa6395dfe58a1d6da9b467d421018f91457df31ca8eae9bebfde1` |

### Storage-01 job reconciliation

The following 13 disposable reviewer GUT scratch jobs from test-script drafting/reruns succeeded on subsequent clean runs (and retained passing `gut.xml` files in the evidence directory above) and are reconciled as `complete` for scratch cleanup:

Storage job closed fc6b42c33d6544b487b075439ac0fc4f complete

Storage job closed dd50915002724da9931d8296eb4d9cc6 complete

Storage job closed 28d0ba0a2fa24af4867d1eb5d4e1b4b4 complete

Storage job closed 4c5c0ee1457245678388aea9e782cec3 complete

Storage job closed b4b37b1212a3491ba91e30cfe349fe94 complete

Storage job closed 7e150bfca7a7470481da268f779b0f25 complete

Storage job closed 54727ee7c6cb48b9b84183b221c14f22 complete

Storage job closed e649fa5326094e10963cfeb753ddfb69 complete

Storage job closed c6b23d4f7e0f4d85ad8e012258c1e3bb complete

Storage job closed b6cd11b89faf4cdca93a9ccaaa4fc67d complete

Storage job closed 16e04a79560f4ea8aa5fff19185b00d3 complete

Storage job closed 485300fcd6da4838815c83d7282c4a16 complete

Storage job closed 468c4fbb23ca4f84bec996f70cb5aed0 complete

The following 4 native reviewer diagnostic jobs remain **held (`failed`)** to preserve original fault/contention evidence (in addition to prior-session held diagnostic job `77550ad1490a4266884fa3f3f11a5c70`):

- `557d6ea2029a42b1b47a44b9a67348b8` — `R199` guest-learner 0/10 timeout under concurrent 845-test GUT CPU contention.
- `2f54ee5949d648aab87689581e5b7ca4` — `R214` `shared-victory` (`bob hosting`) pre-R212 `wp23_shared_victory_probe.gd` paid-projectile wait race.
- `410ca4a6e54844b7ba89ca18cb2a9548` — `R204` rendered `verify_clock.py` legitimate tick-90,041 combat defeat during 2-second notice wait.
- `a9abd383512a4043a84216a6b44d6cb9` — `R219` `bob hosting` guest-probe PNG-capture race (`WP27-R219-N1`).
