# Independent Review Disposition — 2026-12-10 Batch 3 (Antigravity / Gemini)

- **Reviewer:** Antigravity / Gemini (independent non-writing reviewer)
- **Writer:** Codex
- **Repository head at review close:** `0bf0f778` (`dev`, clean working tree)
- **Scope:** Two pending `WP24` `REVIEW REQUIRED` scopes:
  - `WP24` `R291` (`d9f8300e..3f0bd1bb`, Dev-only — original host process loss during generation handoff and longer normal preparation re-entry)
  - `WP24` `R292` (`9628aa02..e0a57f92`, Production + Tests — stop detached cold replay when the original return window expires)
- **Independent reviewer evidence root:** `.qa-evidence/REVIEW-2026-12-10-antigravity-3/`
- **Previous batch:** [2026-12-10 Batch 2 Review](REVIEW-2026-12-10-antigravity-2.md)

## Summary disposition

| Scope | Package | Candidate range | Tree SHA | Classification | Disposition | Key findings / notes |
|---|---|---|---|---|---|---|
| `R291` | WP24 | `d9f8300e..3f0bd1bb` | `da4051cf83a6...` | Dev-only | **APPROVED FOR INTEGRATION** | Zero non-`dev/` diff; both roles passed native generation-handoff host kill (`58cfc2c3`: `unproved_restart` `head_delta: 1→0`, retained `common: 3`/`6`, `30,032 ms` guest expiry) and 720+-tick normal re-entry (`79fc11e0`: gen `2`, `ack: 4`) with verified PNGs |
| `R292` | WP24 | `9628aa02..e0a57f92` | `d13706bd1482...` | Production + Tests | **APPROVED FOR INTEGRATION** | Clean-archive `871/871` GUT (`0` failures), `1/1` adversarial (`38` asserts: zero/final-1/exact-inclusive/null cutoffs + unchanged ledger), retained tick-727 `verify_deadline.py` (`cb400d16`: `30,000 ms` matched in `16,525 ms`, `600 ms` refused in `629 ms`), native `verify_preparation_recovery.py` (`a90e77ca`) both roles + verified PNGs, and clean stock Player boot (`c2deb1e7`) |

**Provenance audit across both scopes (`queue-integrity-r291-r292.json`):** `2/2` exact `merge-base` and tree SHAs verified, `2/2` clean writer worktrees verified, **`31/31` cited writer SHA-256 hashes matched (`0` mismatches)** (`20/20` on `R291`, `11/11` on `R292`), and **`6/6` stamped Windows binaries matched** (`3/3` on `R291` `build-3f0bd1bb`, `3/3` on `R292` `build-e0a57f92`).

Remaining `REVIEW REQUIRED` scope queued next: `WP27` `R286` (`6d318486`).

<a id="wp24-r291-disposition"></a>

## WP24 `R291` disposition

### `R291` — Original host process loss during generation handoff and longer preparation re-entry (`d9f8300e..3f0bd1bb`)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Provenance and source audit:**
  - Verified exact range `d9f8300ebb374844c8755005fca9f1cc64ddc2e9..3f0bd1bb7b7a26566158fa82d5cfa365bbb3b3cf` (tree `da4051cf83a6625ea758d207d68e36f9b932546d`), clean worktree `%LOCALAPPDATA%/AGIP-QA/R291/sync-process-loss-worktree`, `20/20` writer SHA-256 hashes, and `3/3` stamped Windows binaries in `build-3f0bd1bb`.
  - **Dev-only:** `git diff --name-only` touches only `dev/fixtures/wp24_live_link_probe.gd` (`213` diff lines, `0` non-`dev/` changes). Audited all hunks: adds the generation-handoff kill hook (`_stop_after_generation_reserved`) that terminates only the owned host process after confirming the reserved generation-2 receipt and holding before resume, updates probe observation limits to follow the real return and synchronization windows for longer (`720`+-tick) preparation re-entry, and leaves production runtime and Player export inputs byte-identical to base `d9f8300e`.
- **Independent native Windows verification (`r291-loss`, job `58cfc2c3`; `r291-long`, job `79fc11e0`):**
  - **`verify_sync_process_loss.py` (`r291-loss`, first-attempt pass in both host roles):**
    - `alice` hosting: original host `pid 12164` sealed cut at tick `71` (`71` frames, `24` publications, `1` reward offer/result) and exited; second host `pid 5920` reserved generation `2` (`common: 3`, `listener_available: false`, `next_missing: true`, `victory_missing: true`) and was terminated mid-handoff; third host `pid 4788` reopened via **Open local identity**, recorded one `unproved_restart` cut referencing the original opening (`head_delta: 1`), preserved `common: 3` and status `"The previous private run was interrupted. Settled progress was retained."`; fourth host `pid 25104` confirmed idempotent reopen (`head_delta: 0`, `common: 3`, `next_missing: true`, `victory_missing: true`); surviving guest held view tick `27` through `return_elapsed_msec: 10,049` and `sync_elapsed_msec: 30,032` with `unchanged: true` retained state.
    - `bob` hosting: original host `pid 26424` sealed cut at tick `87` (`87` frames, `30` publications, `1` reward offer/result) and exited; second host `pid 9996` reserved generation `2` (`common: 6`) and was terminated mid-handoff; third host `pid 24468` wrote one `unproved_restart` (`head_delta: 1`); fourth host `pid 22680` confirmed idempotent reopen (`head_delta: 0`, `common: 6`, `next_missing: true`, `victory_missing: true`); surviving guest held view tick `27` through `return_elapsed_msec: 10,049` and `sync_elapsed_msec: 30,032` with `unchanged: true` retained state.
    - Visually inspected `r291-loss/alice-guest-interrupted.png` and `r291-loss/bob-guest-interrupted.png`: clean `"Run interrupted. The original connection could not be restored."` and `Return to preparation` controls.
  - **`verify_long_preparation.py` (`r291-long`, first-attempt pass in both host roles):**
    - `alice` hosting: original host `pid 24804` sealed tick `720` (`guest_baseline`: `held: 711`, `elapsed_msec: 49,290`); new host `pid 24620` restored generation `2` (`before: 720 → tick: 746`, `baseline: 4`, `ack: 4`, exact original `/open`→`/settled` markers, `passed: true`); surviving guest resumed generation `2` (`before: 721 → tick: 738`, `ack: 4`, `passed: true`).
    - `bob` hosting: original host `pid 19868` sealed tick `727` (`guest_baseline`: `held: 717`, `elapsed_msec: 18,117`); new host `pid 16964` restored generation `2` (`before: 727 → tick: 735`, `baseline: 4`, `ack: 4`, exact original `/open`→`/settled` markers, `passed: true`); surviving guest resumed generation `2` (`before: 728 → tick: 732`, `ack: 4`, `passed: true`).
    - Visually inspected `r291-long/alice-guest-suspended.png`, `r291-long/bob-guest-suspended.png` (`Run time 0:11`, `"Waiting for the original host."`, disabled `Recipes`) and `r291-long/alice-guest-cold-resumed.png`, `r291-long/bob-guest-cold-resumed.png` (`Run time 0:12`, active `Recipes` / `Power reward` / `Leave run`, resumed combat with live projectiles).

<a id="wp24-r292-disposition"></a>

## WP24 `R292` disposition

### `R292` — Stop detached cold replay when the original return window expires (`9628aa02..e0a57f92`)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Provenance and source audit:**
  - Verified exact range `9628aa0273f815fc8589c0473045eaffff0628a3..e0a57f9279f9097c4203ec3329e1643e0fec9f3b` (tree `d13706bd1482fd5d356556180563c49b4b57d488`), clean worktree `%LOCALAPPDATA%/AGIP-QA/R292/deadline-bounded-replay-worktree`, `11/11` writer SHA-256 hashes, and `3/3` stamped Windows binaries in `build-e0a57f92`.
  - Audited both changed files (`src/app/shared_starter_opening.gd`, `tests/unit/test_wp23_host_opening.gd`, `65` diff lines):
    - `SharedStarterOpening._verify_parked_replay` accepts an optional `return_window: RunRecoveryWindow = null` parameter (preserving compatibility with existing unguarded callers). Inside `verify_cut(closed_tick)`, it checks `if return_window != null and not return_window.check(Time.get_ticks_msec()): return false` on opening tick `0` and every subsequent closed tick, discarding the detached reconstruction immediately upon expiry without touching profile state.
    - `SharedStarterOpening.prepare_parked_room` forwards the retained `window` into `_verify_parked_replay` while preserving the existing post-replay `window.check(Time.get_ticks_msec())` check before opening the listener. Zero overlap or semantic conflict with approved `R281` (`e6838251`).
- **Clean-archive GUT, adversarial checks, and stock Player boot (`r292-gut`, `r292-adv-2`, `r292-player-boot.log`):**
  - Clean `git archive` of `e0a57f9279f9097c4203ec3329e1643e0fec9f3b` passed cold SQLite bootstrap + `--import` and **`871/871` GUT tests (`0` failures, `0` errors)** (`r292-gut/gut.xml`).
  - Independent adversarial test `test_adv_r292.gd` passed **`1/1` (`38` assertions, `0` failures, job `74f3f499`)** on a 5-tick parked opening (after settling ordinary currency with `flush_ordinary_currency()`):
    1. Already-expired window (`_return_due = 0`) aborted immediately on opening cut `0` (`checks == 1`, `_expired == true`, unchanged ledger checkpoint).
    2. Window expiring on the final closed cut (`_return_due = CUT = 5`) failed on cut `5` (`checks == 6`, `_expired == true`, unchanged ledger checkpoint).
    3. Exact inclusive final closed cut (`_return_due = CUT + 1 = 6`) succeeded (`checks == 6`, `_expired == false`, `replayed.witness == expected_world`, `_detached_replay == true`, unchanged ledger checkpoint).
    4. `null` `return_window` preserved unguarded compatibility (`unguarded.witness == expected_world`, unchanged ledger checkpoint).
  - Clean stock Windows Player cold boot on `build-e0a57f92/player/game.exe` passed (`c2deb1e7`), matching writer's `player-boot.log` byte-for-byte (`debug_build=false flavor=player has_dev_fixtures=false has_gut=false has_mcp_runtime=false has_tests=false`).
- **Independent retained-cut deadline and native preparation verification (`r292-deadline`, job `cb400d16`; `r292-native`, job `a90e77ca`):**
  - `R292/verify_deadline.py` on an isolated copy of the retained `R291` tick-727 profile: with `long_budget_msec: 30,000`, detached replay reproduced the exact world in `16,525 ms` (`world_matched: true`); with `short_budget_msec: 600`, replay stopped and refused in `629 ms` (`refused: true`); `ledger_unchanged: true`.
  - `R264/verify_preparation_recovery.py` against `build-e0a57f92` passed both host roles on first attempt:
    - `alice` hosting: `old_process` `pid 17260` sealed tick `64` (`guest_baseline`: `held: 27`, `elapsed_msec: 10,574`); `new_process` `pid 4708` restored generation `2` (`before: 64 → tick: 88`, `ack: 4`, `baseline: 4`, exact original `/open`→`/settled`, `passed: true`); `surviving_guest` resumed generation `2` (`before: 66 → tick: 78`, `ack: 4`, `passed: true`).
    - `bob` hosting: `old_process` `pid 10940` sealed tick `64` (`guest_baseline`: `held: 27`, `elapsed_msec: 10,784`); `new_process` `pid 20028` restored generation `2` (`before: 64 → tick: 81`, `ack: 4`, `baseline: 4`, exact original `/open`→`/settled`, `passed: true`); `surviving_guest` resumed generation `2` (`before: 65 → tick: 72`, `ack: 4`, `passed: true`).
    - Visually inspected `r292-native/alice-guest-cold-resumed.png` and `r292-native/bob-guest-cold-resumed.png`: clean resumed active co-op HUD (`HP 100 / 100  Barrier 0  Run time 0:01`, `Recipes`, `Leave run`, live combat).

## Reviewer evidence index and storage accounting

Three reviewer-only adversarial test-helper iterations failed before `74f3f499` passed cleanly (zero product defects found):
- `d2fdf9c404a449798653ca24c7b1e9c5` (`r292-gut`, failed): `871/871` GUT passed (`0` failures), followed by a `CryptoKey` binding-type typo in the reviewer's `test_adv_r292.gd`.
- `bc73fd29ce1d42d6a46c4068f45f7561` (`r292-adv`, failed) and `2484b2f6789444f5b8ee4b15ecc097fb` (`r292-adv-diag`, failed): `test_adv_r292.gd` parked `seed = 42` without calling `encounter.flush_ordinary_currency()`, which properly tripped `R251`'s read-only replay unsettled-earning guard (`fault=combat_observer`). Adding `flush_ordinary_currency()` before parking passed `1/1` (`38` asserts) in `74f3f499`.

All failed logs remain preserved under `.qa-evidence/REVIEW-2026-12-10-antigravity-3/`, and `tools/storage.py` retired all managed reviewer scratch cleanly (`0` active reviewer reservations).

| Reviewer evidence under `.qa-evidence/REVIEW-2026-12-10-antigravity-3/` | SHA-256 |
|---|---|
| `queue-integrity-r291-r292.json` | `e5071b94e25c809301c485859a1b71129fc1ac8fdb1fb6acd065a8ad40cf7182` |
| `r291-loss/sync-process-loss.json` | `f5b0fc93238aa6a9f02c31aa3982436c60c704040f92b719f8da9580a610d364` |
| `r291-loss/alice-guest-interrupted.png` | `e012ab53a79f410ae0dd17b111b8594b043fdb2205c1a147ac138fe4887acfc7` |
| `r291-loss/bob-guest-interrupted.png` | `877c7baadbd4335aa1987581c7df5def8661ddf57e73b2dea9902efa2023aada` |
| `r291-long/preparation-recovery.json` | `ac16b72f93a3278ae31cc0f634029f0c76380d8ce9dd17d4fdd26ee3dc8643a5` |
| `r291-long/alice-guest-suspended.png` | `5b28168a69f6f5d29e9da1aa22c2c39ffc883a8609ab5eceefb52cfeb7226e9b` |
| `r291-long/alice-guest-cold-resumed.png` | `6be675b5d137298893928246b78dad91322b1b46fe12703b2fab46f0351f1fac` |
| `r291-long/bob-guest-suspended.png` | `b2a51d335ee56d23b1e1d5cbea52c9c59f17f8c1b7a4daed2efa270c45df9751` |
| `r291-long/bob-guest-cold-resumed.png` | `ffa97de1af32e450c0d1a4bc9fd50ff5adc3cd5b667c2a8bf8edbf9cdc041b06` |
| `r292-gut/gut.xml` | `bbd3c722bcd225d499f09fe8d0820f23312082a96d0941c7965377ac2b549f1a` |
| `r292-gut/test_adv_r292.log` | `c471e7884de533d3e4bee5a664fa40cff6627a777c40d08f78b995f949f90408` |
| `r292-adv/test_adv_r292.log` | `c0476e6e6a567cbfb85eb6408029d1d82c51b9028f8d6396ce19013c53599530` |
| `r292-adv-diag/test_adv_r292.log` | `5ef382235a3bb7379c6acb48c0b6aba8b06e3c75eabc85273673d93907ef3b41` |
| `r292-adv-2/test_adv_r292.xml` | `5bb1d8184b61670dd6ca18f7b37b5119a41f21efaf5f9a5dfd66dd3d6c800379` |
| `r292-adv-2/test_adv_r292.log` | `ce18505342c9d84700c380e2b727c3c1a83365d6a29798440a1ac51290849e33` |
| `r292-deadline/deadline.json` | `731e3126caf2dacc61e352cb9ee524cd83151bd6d994ef1b4a29a1fe1a8efdc0` |
| `r292-deadline/deadline.log` | `8e94536a589550457ce85458c5790a08dcb5c0e1beed0bcc4dd498c769194103` |
| `r292-native/preparation-recovery.json` | `4ee2f62d97d1ad344b63da39c17e1a5c19e42afa36657e068bc5711d662a4c41` |
| `r292-native/alice-guest-cold-resumed.png` | `70e78f6d1036a438bf749e6915788128d8e708bf0fca3f110bac4cd71878f892` |
| `r292-native/bob-guest-cold-resumed.png` | `b1d81a7598ea349be3815ffdd2cea0fc7fae076e74aedb6bfa6bc9d9fe78a658` |
| `r292-player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
