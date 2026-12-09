# Independent Review Record — 2026-12-09 Batch 2 (Antigravity / Gemini)

**Reviewer:** Antigravity / Gemini (independent non-writing reviewer)  
**Date:** 2026-12-09  
**Scope:** Independent review of the 11 `REVIEW REQUIRED` implementation candidates across three coherent contract boundaries (`WP21` `R258`; `WP27` `R265`; `WP24` `R253`, `R254`, `R259`, `R260`, `R261`, `R262`, `R263`, `R264`, `R266`) under `AGENTS.md`, `docs/IMPLEMENTATION_PLAN.md`, `docs/GDS.md`, `docs/TDS.md`, and `docs/QAS.md`. Newly released downstream candidates `R267`–`R270` and active claims `R271`–`R272` remain queued for subsequent review.  
**Reviewer Evidence Root:** `.qa-evidence/REVIEW-2026-12-09-antigravity-2/`  
**Environment:** Pinned Godot `4.7.stable.official.5b4e0cb0f`, Windows x86_64 Compatibility renderer, managed Storage-01 serial runs (`--role reviewer --retention required-evidence`).

---

## Queue Provenance and Integrity Audit

1. **Git commits and trees (`11/11` matched):** Every candidate base, head, ancestry, and Git tree hash matches its handoff record (`R258` `5ed6e7ef`, `R265` `fe9fd7ab`, `R253` `7fed5e68`, `R254` `43f8715d`, `R259` `ddca29ff`, `R260` `0770511b`, `R261` `faac806d`, `R262` `c56f4062`, `R263` `dd33cdd4`, `R264` `cb22947c`, `R266` `9243cbcb`).
2. **Stamped builds (`11/11` stamps, `33/33` output binaries matched):** Every `dispatch-source.json` matches its exact candidate commit SHA and every output binary (`game.exe`, `game.pck`, `libgdsqlite.windows.template_debug.x86_64.dll`) matches on disk.
3. **Non-`dev/` byte-identity claims (`4/4` matched):** Verified zero diff outside `dev/` for `R258` (`82ee6199..460c679a`), `R265` (`6aa9f8f7..3eadeedf`), `R260` (`6baba9b5..d4443304`), and `R261` (`1eb461fc..951b5542`).
4. **Writer SHA-256 evidence digests (`91/93` exact, `2` non-blocking transcription typos):** All 93 referenced writer artifacts exist and are intact on disk (`queue-integrity.json` + `R266` direct verification). Two 1-character writer transcription typos were found in [`WP24.md`](WP24.md) (actual on-disk artifacts verified intact):
   - `.qa-evidence/R262/build-2db75ce2/gut.xml`: actual SHA-256 `eedba3fc7de4163815d77c4f71c89e68b39a81685c022707e31b370cec691187` (64 hex; `WP24.md` omitted `c` at character 21).
   - `.qa-evidence/R263/native-04a1494a/bob-guest-cold-resumed.png`: actual SHA-256 `f3664f67e06ba11e95a16ca8b2a9aaedd2a5d9dc725652f9f8f3c5ef54285170` (`WP24.md` transcribed `b` instead of `d` at character 36).

---

## Disposition Summary

| ID | Package | Base → Candidate | Disposition | Decisive Independent Evidence |
|---|---|---|---|---|
| `R258` | WP21 | `82ee6199..460c679a` (Dev-only) | **CHANGES REQUESTED (`WP21-R258-F1`)** | Zero non-`dev/` diff; `guest` passed `1/1`, `host` passed `1/8` (`1/3` batches: `0/3` in `92c781cd`, `1/2` in `85c44a83`, `0/3` in `4dac519d`). `WP21-R237-F1` remains unresolved. |
| `R265` | WP27 | `7afdbc63..3eadeedf` | **APPROVED FOR INTEGRATION** | Clean-archive `860/860` GUT, `3/3` adversarial (`381` asserts across 64 seeds, immunities, tier-boundary lock, tier-10 cap, tamper guards), `4/4` native `verify_foundry_opening.py` + rendered PNGs. |
| `R253` | WP24 | `5854680c..449d4eb4` | **APPROVED FOR INTEGRATION** | Verified cumulatively via `R266` (`be9ae6d8`) + `R253`/`R259` merge audit. Integrate via `R266` (`be9ae6d8`) or later reviewed tip. |
| `R254` | WP24 | `449d4eb4..065a4207` | **APPROVED FOR INTEGRATION** | Verified via source audit, `R261` native detached sync / consumed-cut / second-owner refusals, and cumulatively on `R266` (`be9ae6d8`). |
| `R259` | WP24 | `82ee6199..265bfd0d` | **APPROVED FOR INTEGRATION** | Verified `ProfileStore` `latest_verified_frontier` + `frontier_keys` + `receipt_keys` coexistence in `adv_r266` and cumulatively via `R266` (`be9ae6d8`). |
| `R260` | WP24 | `265bfd0d..d4443304` | **APPROVED FOR INTEGRATION** | Audited `RecoveryElapsedClock` conservative cross-process QPC math (no int64 overflow at `MAX_COUNTER_SCALE`), passed `adv_r266` + `R261` native `retained_deadline` & `unwitnessed_refused` + `R266` native runs. |
| `R261` | WP24 | `d4443304..951b5542` | **APPROVED FOR INTEGRATION** | Independent `R261/verify_ready_generation.py` on exact `951b5542` passed both roles (`alice` tick 71, `bob` tick 86: SQLite refusal, unchanged retry, cold gen-2 readback) + cumulatively on `R266`. |
| `R262` | WP24 | `951b5542..2db75ce2` | **APPROVED FOR INTEGRATION** | Audited `NativeAdmission`/`NativeSessionHost`/`NativeSessionGuest` gen-2 transition + `adv_r266` ratchet/old-gen/bogus-gen checks + native `R264` preparation recovery & `R207` warm controls on `R266`. |
| `R263` | WP24 | `2db75ce2..04a1494a` | **APPROVED FOR INTEGRATION** | Audited `ProfileOrdinarySession.reopen_confirmed` & `_activate_detached_shared` + `adv_r266` zero-duplicate-open tamper checks + native `R264` exact `/open`→`/settled` settlement on `R266`. |
| `R264` | WP24 | `04a1494a..dba60ab2` | **APPROVED FOR INTEGRATION** | Independent `verify_preparation_recovery.py` passed both roles on `be9ae6d8` (normal **Open Local Identity**, gen 2, guest movement, original settlement, rendered PNG) + `R227` missing-proof control. |
| `R266` | WP24 | `dba60ab2..be9ae6d8` | **APPROVED FOR INTEGRATION** | Cumulative WP24 tip (`R253`–`R266`): clean-archive `869/869` GUT, `6/6` adversarial (including awaited credential write across expiry and premature/late `RESUME` refusal), `R266` native 30s sync cutoff (`30,032 ms` both roles, clean HUD PNGs), `R264` normal recovery, `R207` warm 4/4, and `R227` missing-proof control. |

**Package / Milestone status:** `WP21`, `WP24`, `WP27`, `C10`, and `M4` remain **IN PROGRESS**; all mandatory qualification and acceptance gates are preserved.

---

<a id="wp21-r258-disposition"></a>

## Boundary A — WP21 `R258` Host-Learner Correction (`460c679a`)

**Disposition:** **`CHANGES REQUESTED` (`WP21-R258-F1` — `WP21-R237-F1` remains unresolved).**

- **Scope & production integrity:** `git diff 82ee6199..460c679a -- ':!dev/'` is empty. Production `P16` predicate and signed guest delivery remain intact: in `r258-native`, the `guest` learner passed on attempt 1 (`wildborn/dreadstalker/0`, `elapsed: 210`, cold `discovered: true`, `ack_generation: 15`, `pending: 0`, observer locked).
- **Finding `WP21-R258-F1` (host-learner engagement remains non-repeatable under submitted 3-attempt driver):**
  - **Batch 1 (`r258-native`, held fault job `92c781cda7294ffdb8074ed040acbd12`):** `guest` passed `1/1`, **`host` failed `0/3`** (`AssertionError: dict_keys(['guest'])`): attempts 1 and 2 recorded `0` verified Bleed ticks (patrol never sighted Dreadstalker); attempt 3 sighted `wildborn/dreadstalker/0` at tick `304`, triggered `contact` at tick `376`, never triggered `refresh`, and expired with `173` verified Bleed ticks.
  - **Batch 2 (`r258-host-repeat`, job `85c44a839ede4c1e80afd5fb279903cd`):** **`host` passed `1/2`**: attempt 1 sighted Dreadstalker at tick `302` and `contact` at tick `542` without `refresh`; attempt 2 sighted Dreadstalker at tick `382`, `contact` at `430`, `refresh` at `550`, and earned `P16` at tick `639` (`began: 428`, `elapsed: 210`, `source_life: 1`, `target_life: 1`, cold `alice` `discovered: true`, `count: 1`, observer `bob` `discovered: false`; inspected `r258-host-repeat/rooms/host/2/host-enduring.png`).
  - **Batch 3 (`r258-host-repeat-2`, held fault job `4dac519de7414575bd73408204878441`):** **`host` failed `0/3`** (`AssertionError: dict_keys([])`): attempt 1 reached `contact` tick `374` → `refresh` tick `550` (`176`-tick gap) and fell 3 ticks short at `207` verified Bleed ticks before deadline; attempt 2 hit `contact` tick `352` and ended in host defeat during pursuit at tick `1062`; attempt 3 recorded `0` verified Bleed ticks.
- **Total independent host rate:** **`1/8` attempts (`12.5%`), `1/3` runs of submitted `verify_enduring_scout.py` (`33.3%`)**. While attempt 2 of batch 2 proves the pacing strategy can earn `P16`, the three observed failure modes—patrol failing to locate `wildborn/dreadstalker/0` (3/7), `contact`→`refresh` timing/target attrition missing 210 ticks (3/7, including `207`), and host defeat during kiting (1/7)—prevent repeatable closure of `WP21-R237-F1`. Both diagnostic fault jobs (`92c781cd`, `4dac519d`) remain held.

---

<a id="wp27-r265-disposition"></a>

## Boundary B — WP27 `R265` Neutral Collapse Flame Vent (`3eadeedf`)

**Disposition:** **`APPROVED FOR INTEGRATION`.**

- **Source & GDS audit (`src/combat/combat_action.gd`, `combat_kernel.gd`, `quantity_formula.gd`, `solo_starter_run.gd`, `starter_encounter.gd`, `world_activity.gd`, `docs/GDS.md`):**
  - Recipe `15` schedules the Ancient Foundry Flame Vent while legacy recipes `10`–`14` retain original schedules.
  - Exact GDS §23.7 formula `HazardBaseDamage * 1.25^n` (`QuantityFormula.collapse_tier_factor`), tier locked at warning open, frequency capped at `2.0x` (`900`-tick period at tier ≥ 9), `_advance_foundry_vent` executes after `_decisions_opened = true` (storage-wait retry safe and observes live `_frame.airborne`), `_environment_target` enforces airborne, revival-protection, alive, and realm-scope immunity, `CombatAction`/`EnvironmentalContact` reject `collapse_damage_tier` on non-`ENVIRONMENT` origins, and `enter_arena()` clears all Foundry vent state.
- **Clean-archive GUT & independent adversarial suite:**
  - `860/860` GUT (`0` failures, `0` errors) on clean archive `3eadeedfe0bafc483e59fa04b299b10e262c389b` (`r265-gut-adv/gut.xml`).
  - `3/3` independent adversarial tests (`381` assertions, job `215ce8e9da594e858886ad8889af7010`, `r265-adv-done/adv.xml`): 64-seed recipe-15 topology sweep & escape clearance; duplicate shape single-hit deduplication + `4` barrier / `6` HP consumption (`100+4 → 94+0`); airborne, revival-protection, and other-realm immunity; neutral `ENVIRONMENT` enemy kill awarding zero seat credit; `enter_arena()` clearing; tier-boundary commitment (`97,170 → 97,260` deals tier-1 `10`, not `12.5`); tier-10 `900`-tick frequency cap & exact `8 * 1.25^10` damage; and tamper rejection on `CombatAction`/`EnvironmentalContact`.
- **Native Windows witness (`r265-native`, job `33e1fc915e46452e80d29bcb7918e4b8`):**
  - `verify_foundry_opening.py` passed all 4 arms on `R265/dispatch-3eadeedf`: `rendered-occupy` warning `90,000` → strike `90,090` (`104,000,000 → 94,000,000`, `-10` HP+barrier); `rendered-evade` stepped `55.0` units clear (`104,000,000 → 104,000,000`); both co-op recipe 15 assignments (`alice` and `bob` hosting) verified Primeval warning/arrival (`7110`/`7200`) and clean ordinary closure. Visually inspected `foundry-warning.png` and `foundry-resolved.png`.
- **Retained gates:** Native co-op vent exposure (`R270`), Hunter and remaining hazards, and sustained Collapse qualification remain open.

---

<a id="wp24-cold-recovery-chain-dispositions"></a>

## Boundary C — WP24 Cold Original-Host Recovery Chain (`R253`, `R254`, `R259`–`R264`, `R266`)

**Disposition:** **`APPROVED FOR INTEGRATION`** across all nine scopes (`R253`, `R254`, `R259`, `R260`, `R261`, `R262`, `R263`, `R264`, `R266`). Integrate via cumulative tip `R266` (`be9ae6d8711d1d54f7a8d4ce6d2f236830b9da06`) or a subsequent reviewed cumulative tip (`R267`+).

- **Source & invariant audit (`82ee6199..be9ae6d8` + `R253`/`R259` merges):**
  - `R253`/`R259` merges preserve `ProfileStore.latest_verified_frontier` alongside `frontier_keys` and `receipt_keys` and retain scaled HUD/freeze behavior.
  - `R254` detached snapshot projection requires fenced publication interval, verified prefix match, newer baseline, and `_allow_parked_projection()` strictly bounded to detached replay.
  - `R260` `RecoveryElapsedClock` uses conservative cross-process Windows QPC bracketing (`_lower_offset_usec = counter_usec - after - 1` when saving the earliest deadline; `_upper_offset_usec = counter_usec - before + 1` plus millisecond remainder `999` usec when reopening), volatile HKCU epoch binding, `MAX_COUNTER_SCALE = 9_223_372_036_854` preventing int64 overflow, and refuses missing/stale/rolled-back clocks.
  - `R261`/`R262` reserve durable `host-restart-generation/<run_hash>/<next>` strictly after exact authenticated `READY`, advance `NativeAdmission` + `NativeSessionHost` + `NativeSessionGuest` monotonically to generation 2 (dropping non-transition connections, ignoring in-flight previous-generation packets without delivering commands, rejecting wrong-generation packets), and guard `ProfileGuestReclaim` ratcheting monotonically by generation.
  - `R263`/`R264` reattach the exact original `ProfileOrdinarySession` (`reopen_confirmed`) without writing a duplicate `/open` marker, bind the original encounter owner to `PrivateRunBinding` for reward authority, recover eligible rooms automatically through normal **Open Local Identity**, and route missing/expired proofs to durable `SharedRunInterruption`.
  - `R266` enforces `has_recovery_time()` before `confirm_recovery_link`, `_ready_recovery_view`, `receive_recovery`, `_advance_host_recovery`, `_finish_host_recovery`, and `start_restored`, re-validates `window.check(Time.get_ticks_msec())` after awaiting `advance_guest_recovery_generation` (blocking late `GENERATION` ack and `RESUME` even if credential retention finishes across expiry), and renders run notices at `y=84.0` clear of the top run clock and buttons.
- **Clean-archive GUT & independent adversarial suite:**
  - `869/869` GUT (`0` failures, `0` errors) on clean archive `be9ae6d8711d1d54f7a8d4ce6d2f236830b9da06` (`r266-gut-adv/gut.xml`).
  - `6/6` independent adversarial tests (job `ab9dab4678e047078a5cb626baf33c5a`, `r266-adv-pass/adv.xml`): 10 MHz QPC conservative bracketing and tamper rejection; premature `RESUME` refused while `_generation_offered` lacks ack; late `RESUME`/`GENERATION` refused after expiry without periodic poll; awaited credential write crossing real wall-clock expiry on live `NativeSessionGuest` + old-gen drop & bogus-gen fail; `ProfileOrdinarySession.reopen_confirmed` tamper rejection + zero duplicate `/open` + `R259` `ProfileStore` query coexistence; `NativeAdmission` generation ratchet & old-credential refusal; and `SharedRecoveryFrame.Stage.GENERATION` validation.
- **Five decisive native Windows witnesses (`100%` first-attempt pass):**
  1. **`R266` 30s live synchronization cutoff (`r266-native-cutoff`, job `55b48120e2e249fb91754ad6da4a7f9f`):** Both host roles (`alice` sealed tick `71`, PID `17524→11640`; `bob` sealed tick `88`, PID `4080→3236`) authenticated on time (`9,719 ms` / `9,956 ms`), held application recovery, interrupted at `30,032 ms` each with `reserved: false`, guest frontiers frozen at ticks `27` and `78`, and `readable_hud: true`. Visually inspected `alice-guest-interrupted.png` (and writer `R266` PNGs): full interruption text sits cleanly below `"Run time 0:00"`.
  2. **`R264` normal preparation recovery (`r266-native-preparation`, job `8b6fb803e57b4c379341b75a8f95e038` on `be9ae6d8`):** Both host roles recovered via normal **Open Local Identity** after hard PID kill (`alice` cut `88 → 98`, guest `89 → 93`, `ack: 4`; `bob` cut `102 → 121`, guest `103 → 111`, `ack: 4`), adopted generation `2`, and settled the exact original `/open` → `/settled` activity. Visually inspected `alice-guest-cold-resumed.png`.
  3. **`R261` SQLite refusal, no-clock & ready-generation witness (`r261-native-gen`, job `ac8a9fdd88de463a8b37c83183c9494e` on exact `951b5542`):** Both roles (`alice` tick `71`, `bob` tick `86`) proved retained deadline, `unwitnessed_refused`, `retained_cut_refused_after_return`, `second_owner_refused`, injected SQLite refusal + unchanged idempotent retry, and exact cold generation-2 readback.
  4. **`R207` warm live-link compatibility (`r266-native-warm`, job `2978ff55b4604aadbe88fadef7da347c` on `be9ae6d8`):** Passed `4/4` (`listener` and `guest-link` in both host assignments).
  5. **`R227` missing-proof cold interruption (`r266-native-missing-proof`, job `3de4d830caf7454fad6f32d82ae91492` on `be9ae6d8`):** Terminated host PIDs (`27372`, `12992`), retained settled currency, and kept unproved suffix absent in both roles.
- **Retained WP24 gates:** Downstream `R267`–`R270` (`REVIEW REQUIRED`) and `R271`–`R272` (`IN PROGRESS`) cover repeated restart, partition/competing observation, interrupted grant reconciliation, and deadline-edge native matrices.

---

## Independent Reviewer Evidence SHA-256 Inventory

All paths are relative to `.qa-evidence/REVIEW-2026-12-09-antigravity-2/`.

| Artifact | SHA-256 |
|---|---|
| `queue-integrity.json` | `5471d98851fec1978b35ffa919c96632a421eff05a136cbcaf3b423a387066a1` |
| `r258-native/rooms/guest/1/guest-enduring.png` | `eff04b2244d04d618fe126540755aee9022c34a8fd6ed44e996e052711aa212a` |
| `r258-native/rooms/host/1/host.log` | `0a3ed5f2ddd2e08cbf437f9e7434fd113919ccf4b7453c35b0b11e4a901fad45` |
| `r258-native/rooms/host/2/host.log` | `54c363391d22fc455f982604b3f1a43713d67ce900b890d4c02fd82ddb484089` |
| `r258-native/rooms/host/3/host.log` | `b8d47bb13f02d408d7b60cd5fa0f0e4ac9ab6fc14e918ce6568381dd1a336527` |
| `r258-host-repeat/enduring-influence-room.json` | `7e403f37874564bfbc27175f0d2bf4abd91d1d25992997a274bdf771a2293c5e` |
| `r258-host-repeat/rooms/host/2/host-enduring.png` | `6429723b0428938e1fb450bd1feadf95493b390af6f8a363f54664cd5009a0d2` |
| `r258-host-repeat-2/rooms/host/1/host.log` | `f1889e0fad5396dadd6f6ea678ea8fb4b6e692c2dd9d061b4d3a4da8ed8986b2` |
| `r258-host-repeat-2/rooms/host/2/host.log` | `0c9c0fa4a7752b066a850ce80aa7d51ef83d2c66ab9fa2f2f14ee729b26e7108` |
| `r258-host-repeat-2/rooms/host/3/host.log` | `b1eee02a4905ea1f3c7db1c833e931a0fc156aea5f3e5aec3e0a6156d9371a30` |
| `adv_r265_foundry_flame_vent.gd` | `63557fb5a4ee386af0f8328bfe333b5a0209469cab8d7c9105eb8cb16b707099` |
| `r265-gut-adv/gut.xml` | `b736e000c495592205e31b8c8871b6d21fa75e88a371d64f20e9ccb80f717557` |
| `r265-adv-done/adv.xml` | `ea4036f304e3fd66c7bdad8d4e43682433f697bae40102b6085e84e2bf336238` |
| `r265-native/foundry-opening.json` | `40d605f5d5c747f58827f087b81b5569a2b15b4c81d03827ad284a282a5b5dc2` |
| `r265-native/scaled-openings.json` | `a1be8b3bbb7164bf9d0b5642a561a9e1bf62d2983c90500c3c9b658a5342f81e` |
| `r265-native/rendered-occupy/foundry-warning.png` | `b466e9f9310cda86e1a11ff7e6a81f292ba2d7eed0316d186e9de296b0c09415` |
| `r265-native/rendered-evade/foundry-resolved.png` | `dd7c62220d7867f98fdc9adb4a1f7f746f180c28b50b9c2d5296510f58660435` |
| `adv_r266_wp24_cold_recovery_chain.gd` | `4e8567795ab785a6156344b13e5d1385295883f600aba45ef86add09026291d6` |
| `r266-gut-adv/gut.xml` | `f9ee06014f7bdaf26b7d03376c835789abe4063c0b4f869664b01959e578b0a5` |
| `r266-adv-pass/adv.xml` | `fcdf11b1e3123d58d82c6a1cc12c9cb90a5401b3edf09403f45a7a0a18e5cbaf` |
| `r266-native-cutoff/sync-cutoff.json` | `96e5f0ce29a68dd1b9375935414d759ac166a1dbb3f2eb1d3e4087309c1e0b99` |
| `r266-native-cutoff/alice-guest-interrupted.png` | `bd52adf7c0585b70b04478739928643f7848bdf813a4c10bf73ca0b6ec0481fd` |
| `r266-native-cutoff/bob-guest-interrupted.png` | `ac9a45ca616b3c86e9febaf9d2ab453d2492a2cf27c051947b9ec8ae0abbd045` |
| `r266-native-preparation/preparation-recovery.json` | `119184b59e6ecb9f627c83124d2d2d04d9cdd21ded090f9fe5e061faa86ef1aa` |
| `r266-native-preparation/alice-guest-cold-resumed.png` | `33da605d5563195400b72193ab45aa00480700ec9a97e57aeb6b545d5c8341fa` |
| `r266-native-preparation/bob-guest-cold-resumed.png` | `982227bc38835aa340c1a0735ce9daae46f22d93f8c9189ddfff44305f9c1415` |
| `r261-native-gen/ready-generation.json` | `fb04a853bb7bd0aadae92c83fc121977872010a770a5efe84f0e854e8a5e703f` |
| `r266-native-warm/live-link-results.json` | `abecaf5d03247d4c18ca814f630b53b6961a03352a326b5f8bef1af887c1b3d5` |
| `r266-native-missing-proof/host-process-loss.json` | `391661b3c5e409ffac7feaf5a7cdd2fb876c8ce679e25164fa7de8853a0c410c` |

---

## Storage-01 Job Disposition

- **Retained required-evidence passing jobs:** `85c44a839ede4c1e80afd5fb279903cd` (`r258-host-repeat`), `215ce8e9da594e858886ad8889af7010` (`r265-adv-done`), `33e1fc915e46452e80d29bcb7918e4b8` (`r265-native`), `ab9dab4678e047078a5cb626baf33c5a` (`r266-adv-pass`), `55b48120e2e249fb91754ad6da4a7f9f` (`r266-native-cutoff`), `8b6fb803e57b4c379341b75a8f95e038` (`r266-native-preparation`), `ac8a9fdd88de463a8b37c83183c9494e` (`r261-native-gen`), `2978ff55b4604aadbe88fadef7da347c` (`r266-native-warm`), `3de4d830caf7454fad6f32d82ae91492` (`r266-native-missing-proof`).
- **Held unresolved fault-diagnostic jobs (preserved for `WP21-R258-F1`):** `92c781cda7294ffdb8074ed040acbd12` (`r258-native`: host `0/3`), `4dac519de7414575bd73408204878441` (`r258-host-repeat-2`: host `0/3`).
- **Closed reviewer script-iteration / transient-import failures (no production/candidate defect; superseded by passing re-runs above):**

Storage job closed 26e62ddadcb04f8c875c800fb5c3c527 failed

Storage job closed 63023cec8e994ae989e910c6adfc5d96 failed

Storage job closed f7445bc13bfb413b8393a7e80e88e509 failed

Storage job closed 94e38799ad2441478981ad248ef8a6e0 failed

Storage job closed 6baa21148c7f4a5e8d8ab47c4b0f8c35 failed

Storage job closed 1de24d0ddb564bff90e7278c3d543904 failed

Storage job closed 4358eddeffb247169b44296ba2d922bb failed

Storage job closed b3cf43b854ce4456b8d7644cecb21a79 failed

Storage job closed 9f0fec461bc947cebec18e2caabf37da failed

Storage job closed 9b091bb005034c4aa8339e747afe63a1 failed

Storage job closed 47cc011655fc40fd9aa8e9808f7d9435 failed

Storage job closed fe53c95f3b0c49d9b219d436e23df162 failed

Storage job closed 0197c8e5ef3846909f89bdeb5d55c0da failed

Storage job closed 714814a392c04f39a6f57f3e79d5f7e6 failed
