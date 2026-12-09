# Independent Review Disposition — 2026-12-09 Batch 4 (Antigravity / Gemini)

- **Reviewer:** Antigravity / Gemini (independent non-writing reviewer)
- **Writer:** Codex
- **Repository head at review close:** `717bf60bce936cbfb0e12452186fd4e4c0501718` (`dev`, clean working tree)
- **Scope:** All seven pending `REVIEW REQUIRED` scopes across `WP21` and `WP24` (`R275`, `R271`, `R272`, `R277`, `R278`, `R279`, `R280`). All seven are **Dev-only** (`zero` non-`dev/` diff against their respective bases).
- **Independent reviewer evidence root:** `.qa-evidence/REVIEW-2026-12-09-antigravity-4/`
- **Previous batches:** [Batch 1](REVIEW-2026-12-09-antigravity.md) · [Batch 2](REVIEW-2026-12-09-antigravity-2.md) · [Batch 3](REVIEW-2026-12-09-antigravity-3.md)

## Summary disposition table

| Scope | Package | Candidate range | Tree SHA | Classification | Disposition | Key findings / notes |
|---|---|---|---|---|---|---|
| `R275` | WP21 | `460c679a..313184c9` | `c2d879ddde41...` | Dev-only | **APPROVED FOR INTEGRATION** | Closes `WP21-R258-F1` / `WP21-R237-F1`; non-blocking harness notes `WP21-R275-N1`, `WP21-R275-N2` |
| `R271` | WP24 | `bbb97b6c..dc6b4ce1` | `0c855e4f6132...` | Dev-only | **CHANGES REQUESTED** | **`WP24-R271-F1`**: 0/2 independent native runs passed (`85aed939` TLS `-30464` / `-0x7700` after `179,007 ms`; `c7ff8da1` self-interrupted at `remaining_msec: 3631`) |
| `R272` | WP24 | `dc6b4ce1..b966ddcc` | `bfc7d6771deb...` | Dev-only | **APPROVED FOR INTEGRATION** (exclusive diff only) | Passed `timely` (`29,551`/`29,560 ms`) and `late` (`30,056`/`30,055 ms`) in both roles; do not carry unapproved `R271` (`bbb97b6c..dc6b4ce1`) when landing |
| `R277` | WP24 | `3014d41c..670fdb2a` | `54a49950608d...` | Dev-only | **APPROVED FOR INTEGRATION** | Passed both roles (`22,511`/`22,931 ms` natural ENet drop, unchanged `view_tick`, retained currency, absent cold suffix) |
| `R278` | WP24 | `1c394d65..16516257` | `5a84d654f72d...` | Dev-only | **APPROVED FOR INTEGRATION** | Passed `ordinary` and `recover` in both roles; byte-identical offer digest & rendered card order, rank `0→1`, gen 2 settlement |
| `R279` | WP24 | `ca360557..02a1d4e6` | `b07d8a5b410e...` | Dev-only | **APPROVED FOR INTEGRATION** | Passed missing-observation (`30,032`/`30,031 ms` expiry, zero baseline/gen-2, competing writer `BUSY`) and matched-observation controls in both roles |
| `R280` | WP24 | `c1cb743f..c818ade4` | `f877e3edb1ba...` | Dev-only | **APPROVED FOR INTEGRATION** | Passed exact `30,000 ms` (`resumed: true`, gen 2, `ack: 4`) and `30,001 ms` (`resumed: false`, held tick `27`, `ack: 2`) in both roles |

No package (`WP21`, `WP24`, `WP27`, `C10`) or milestone (`M4`) closes in this batch; newly released `WP27` `R282` (`89aa4e0d`) remains queued for independent review and `R281` remains `IN PROGRESS` with Codex.

<a id="batch-4-provenance-and-integrity-audit"></a>

## Batch 4 provenance and integrity audit

Automated provenance verification (`queue-integrity-batch4.json`, SHA-256 `dde5b49a3e0162f589ea8ecbb09cf8dbd298c2f01301831df5843ff79a813fdf`) confirmed:

- **Git lineage and Dev-only isolation (`7/7`):** Every scope has `merge-base(base, head) == base`, exact tree SHA match, clean worktree at the exact candidate head, and **empty `git diff <base>..<head> -- :!dev/`**. Because production, test, and Player export inputs are byte-identical to their previously qualified `dev` bases, clean-archive GUT and Player export evidence carry forward unchanged.
- **Stamped build binaries (`21/21`):** Every scope's `dispatch-source.json` matches its full 40-character candidate SHA, and all three dispatched Windows binaries (`game.exe`, `game.pck`, `libgdsqlite.windows.template_debug.x86_64.dll`) across all seven stamps match their recorded SHA-256 digests (`0` mismatches).
- **Writer evidence SHA-256 verification (`73/73`):** All 22 cited writer hashes for `R275` (`WP21-enduring-influence.md`) and all 51 cited writer hashes across `R271` (8), `R272` (9), `R277` (7), `R278` (9), `R279` (7), and `R280` (11) (`WP24.md`) match the retained files on disk (`0` mismatches).
- **Diff audit (`7/7`):** All seven `dev/fixtures/*` diffs were read line-by-line and confirmed to exercise authentic production admission, recovery, combat, and settlement code paths without synthetic receipts or hidden bypasses.

<a id="wp21-r275-disposition"></a>

## WP21 `R275` disposition

### `R275` — Enduring Influence via visible Bow targeting and ordinary return (`460c679a..313184c9`, Dev-only)

- **Disposition:** **APPROVED FOR INTEGRATION** (resolves `WP21-R258-F1` and `WP21-R237-F1`).
- **Source audit:** Changes only `dev/fixtures/c27_wildborn_room_probe.gd` (virtual `_approach_goal`) and `dev/fixtures/wp23_enduring_influence_room_probe.gd` (removes `_pace_host_shots` and `_alternate_target`, targets durable `>= 150` max-HP Wildborn foes visible inside the rendered viewport using `Aim.aim_at` and viewport-clamped `BOW_STANDOFF = 210.0`, navigates around visible cover, logs diagnostic `WP23_P16_ROUTE`, and returns via ordinary `guest-first` departure).
- **Independent native execution:** Ran `.qa-evidence/R275/verify_core_enduring_influence.py` against `.qa-evidence/R275/build-313184c9` across five fresh rooms in two managed reviewer jobs (`440488a1`: `host-1`, `host-2`, `host-3`, `guest-4`; `bb47022b`: `guest-1`):
  - **2/2 eligible (`max HP >= 150`) rooms earned `P16` on the first attempt via pure visible Bow aiming:**
    - `host-3` (`Dreadstalker` `162.00 HP`, `Quillstorm` `153.00 HP`): **passed full live + cold profile verification end-to-end** on the first room (`target: wildborn/quillstorm/0`, `began: 387`, `verified_at: 598`, `elapsed: 210`, `owner: host`, `recipient: alice`, `active: W02`, `order: guest-first`, `guest_ack: 6`, cold `alice` `discovered: true, count: 1, pending: 0, clear: true`, cold `bob` `discovered: false, count: 0, pending: 0, clear: true`). Rendered captures `host-enduring.png` and `guest-enduring.png` were visually inspected and show genuine Wildborn room combat with Quillstorm telegraphs and Bow projectiles.
    - `host-2` (`Dreadstalker` `162.00 HP`, `Quillstorm` `153.00 HP`): **earned `P16` on the first room** (`target: wildborn/dreadstalker/0`, `began: 379`, `verified_at: 590`, `elapsed: 210`, `owner: host`, `recipient: alice`, `bob` isolated `count: 0`) and closed cleanly on both peers (`WP23_NORMAL_PLAY ... order: guest-first, clear: true, balance: 9, guest_ack: 7`, `WP23_PRIVATE_ROOM passed: true`). The older `R177/verify_room.py` log parser rejected the room solely because Godot's three known DTLS teardown lines (`ERROR: Parameter "p_mutex->mutex" is null.`) logged immediately before `WP23_NORMAL_PLAY host-draining`.
  - **3/3 non-passing rooms (`host-1`, `guest-4`, `guest-1`) were ineligible low-multiplier random opening regions:** Every single one spawned with `Dreadstalker` max HP at `135.00 HP` and `Quillstorm` max HP at `127.50 HP` (`< 150 HP` GDS P16 threshold), so `_durable_target()` legitimately declined to target them.
  - **Guest earner corroboration:** Audited writer's verified `fresh-guest-2-313184c9` (`enduring-influence-room.json` + `host.log` + visually inspected `guest-enduring.png`): `Dreadstalker` `162.00 HP`, `began: 249`, `verified_at: 460`, `elapsed: 210`, `owner: guest`, `recipient: alice`, cold `ack_generation: 12`, `bob` isolated (`count: 0`), plus `fresh-guest-1-313184c9` (`verified_at: 416`, `ack_generation: 10`, same `host-draining` log-ordering quirk). Combined across writer + reviewer, **8/8 eligible rooms** earned `P16` cleanly on attempt 1.
- **Non-blocking reviewer notes:**
  - **`WP21-R275-N1`:** Under `guest-first` departure on a single random seed (`range(1, 2)`), `verify_core_enduring_influence.py` wrapping `R177/verify_room.py` can still fail an eligible passing room when DTLS teardown prints `p_mutex->mutex` ahead of `WP23_NORMAL_PLAY host-draining` (reproduced in reviewer `host-2` and writer `9e372224`/`20dc890d`), and random single-attempt seeds can spawn in `< 150 HP` low-multiplier regions.
  - **`WP21-R275-N2`:** When the guest earner is defeated early on an ineligible `< 150 HP` room (`guest-4`, `guest-1`), the non-earner host remains in `_fight()` until its 42-second deadline because `_play._ending` stays `false` after guest exit, tripping `R177/verify_room.py`'s `server.wait(timeout=22)`.

<a id="wp24-r271-r272-r277-r280-dispositions"></a>

## WP24 `R271`, `R272`, `R277`–`R280` dispositions

### `R271` — Original host returns near the retained 179-second point (`bbb97b6c..dc6b4ce1`, Dev-only)

- **Disposition:** **CHANGES REQUESTED (`WP24-R271-F1`)**.
- **Finding `WP24-R271-F1` (Dev fixture / harness timing race — 0/2 independent passes):**
  - **Trial 1 (`r271-native`, job `85aed939`, `alice` hosting):** Host reopened with `WP24_LATE_RETURN_ARMED {"remaining_msec":4534}` and accepted reclaim via `_delay_authenticated_return` at `WP24_LATE_RETURN_HOST {"elapsed_msec":179007,"remaining_msec":993}`. Immediately afterward the host logged `ERROR: TLS handshake error: -30464` (`mbedtls error: returned -0x7700`) and timed out at `WP24_PREPARATION_RECOVERY_FAILURE Waiting for bob to return to the original run.` (`exit 2`). Because the surviving guest's `180,000 ms` `RunRecoveryWindow` starts `~950–1,000 ms` earlier than the host's sealed `RecoveryElapsedClock` (even in the writer's own passing run, guests barely cleared at `179,963 ms` and `179,948 ms` — just `37 ms` and `52 ms` below expiry), holding `_before_reclaim` via synchronous `OS.delay_msec(remaining)` up to `host_deadline - 1000` pushes the guest past its own `180,000 ms` window under normal scheduling jitter, causing the guest to abort DTLS (`-0x7700`).
  - **Trial 2 (`r271-retry`, job `c7ff8da1`, `alice` hosting):** Host reopened after `verify_late_authentication.py`'s hardcoded `169 s` sleep with only `WP24_LATE_RETURN_ARMED {"remaining_msec":3631}`. Rejecting early reconnects whenever `remaining > 2300` pushed the guest's retry backoff past the host's remaining `3.63 s` budget, so the host self-interrupted (`WP24_PREPARATION_RECOVERY_FAILURE Run interrupted. The original connection could not be restored.`, `exit 2`) without ever emitting `WP24_LATE_RETURN_HOST`.
- **Production verdict:** Both peers' production `180,000 ms` clocks and DTLS teardown behaved faithfully; this is a Dev-only timing-harness defect.
- **Required fix:** Launch the reopened host earlier than `stopped + 169 s` so the listener reliably arms well above the guest's retry cadence, remove the `< 50 ms` guest-window overrun and blocking `OS.delay_msec` freeze inside `_before_reclaim`, and prove repeatable passing execution in both host assignments (or supersede cleanly via an approved `R281` return-deadline witness).

### `R272` — Completion near the synchronization cutoff after generation acknowledgement (`dc6b4ce1..b966ddcc`, Dev-only)

- **Disposition:** **APPROVED FOR INTEGRATION (exclusive `dc6b4ce1..b966ddcc` diff only)**.
- **Integration constraint:** `R272` branched from `dc6b4ce1` (`R271`). When integrating onto `dev`, cherry-pick or carry only `R272`'s exclusive `AGIP_WP24_HOLD_GENERATION_ACK` slice (`_release_generation_ack`, `_read_expired_generation`, and its guest branch); do **not** pull unapproved `R271` (`bbb97b6c..dc6b4ce1`) until `WP24-R271-F1` is resolved.
- **Independent native execution:**
  - **`timely` (`r272-timely`, job `91da203e`):** Both host roles passed on first attempt: `alice` held gen-2 ack (`received: 2,859 ms`) and applied at `29,551 ms` (`completed: 29,583 ms`, `restored: true`, gen `2`, guest `64→78`, host `87`, `ack: 4`, matching `/open`→`/settled`); `bob` applied at `29,560 ms` (`completed: 29,604 ms`, `restored: true`, gen `2`, guest `64→81`, host `91`, `ack: 4`). Inspected `alice-guest-cold-resumed.png` (active resumed arena, `Run time 0:01`, `Leave run`).
  - **`late` (`r272-late`, job `d743ea8f`):** Both host roles passed on first attempt: `alice` applied at `30,056 ms` (`completed: 30,063 ms`, `restored: false`, `reserved: true`, `victory: false`, host `held: 64`, guest `held: 27 == after: 27`, `sync_elapsed_msec: 30,032`); `bob` applied at `30,055 ms` (`completed: 30,061 ms`, `restored: false`, `reserved: true`, `victory: false`, host `held: 72`, guest `held: 30 == after: 30`, `sync_elapsed_msec: 30,032`). Inspected `alice-guest-interrupted.png` (clean interruption HUD and `Return to preparation`).

### `R277` — Abrupt native host loss and missing-proof interruption (`3014d41c..670fdb2a`, Dev-only)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Independent native execution (`r277-abrupt`, job `23d06971`):** Both host roles passed on first attempt (`alice`: killed owned PID `24136`, `rtt_msec: 75.0`, live `peer_state: 5` and frozen `view_tick: 30` from `5,014 ms` through `20,030 ms` while `packet_loss` climbed `0→1024`, natural ENet disconnect and clean suspension at `22,511 ms`; `bob`: killed owned PID `1792`, `rtt_msec: 83.0`, live `peer_state: 5` and frozen `view_tick: 48` through `20,032 ms`, natural ENet disconnect at `22,931 ms`). Both retained settled currency and confirmed absent cold suffixes. Combined with writer's `34,246`/`41,128 ms` samples under higher RTT variance, this decisively explains the `R274-F1` 35-second timeout. Inspected `alice-guest-suspended.png` (`Waiting for the original host.`) and `alice-guest-interrupted.png` (`Run interrupted. The original connection could not be restored.`).

### `R278` — Unspent host power choice through ordinary cold recovery (`1c394d65..16516257`, Dev-only)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Independent native execution:**
  - **`ordinary` (`r278-ordinary`, job `6d33ca2b`):** Both roles passed on first attempt (`alice`: `P01` `Spinning Blade` digest `c80b1856...`, gen `1`, tick `71`, rank `0→1`; `bob`: `P03` `Runic Mine` digest `83b083b9...`, gen `1`, tick `71`, rank `0→1`).
  - **`recover` (`r278-recover`, job `6092ba72`):** Both roles passed on first attempt through cold preparation recovery to generation `2` + guest resumed movement (`ack: 4`): `alice` preserved exact offer digest `bbc7f8b9...` and button order (`Fracture · Rank 1`, `Runic Mine · Rank 1`, `Spinning Blade · Rank 1`, `Choose later`) from `earned_at: 8` through tick `95` (`P08` rank `0→1`, consumed); `bob` preserved exact offer digest `d5a6621a...` and order (`Collision Burst · Rank 1`, `Sharpsight · Rank 1`, `Fracture · Rank 1`, `Choose later`) through tick `101` (`P11` rank `0→1`, consumed), with original settlement on both. Visually inspected `alice-host-reward.png`, `alice-host-frozen-choice-restored.png`, and `bob-host-frozen-choice-restored.png` confirming exact before/after panel fidelity.

### `R279` — Original guest admission without a recovery observation (`ca360557..02a1d4e6`, Dev-only)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Independent native execution:**
  - **`missing-observation` (`r279-missing`, job `2174b5d1`):** Both roles passed on first attempt: genuine original-seat admission with omitted application request (`missing: true`, `baseline_issued: false`, `reserved: false`, `outbox: 1`), competing local profile writers refused with `BUSY`, guests held tick `27 == after: 27` through real expiry at `30,032 ms` (`alice`) and `30,031 ms` (`bob`), hosts recorded sealed cuts `64` and `96` at gen `1`. Inspected `alice-guest-interrupted.png`.
  - **Matched-observation positive control (`r279-positive`, job `9c939de3`):** Same `02a1d4e6` stamp via `R264/verify_preparation_recovery.py` passed both `alice` and `bob` host assignments (gen `2`, guest movement, original settlement).

### `R280` — Guest resume dispatch at the exact synchronization cutoff (`c1cb743f..c818ade4`, Dev-only)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Independent native execution:**
  - **`at` (`r280-at`, job `da99ece8`):** Both roles passed at exact guard clock `dispatch_msec: 30000` (`resumed: true`, gen `2`): `alice` resumed tick `65` (from tick-`64` baseline, supported by host confirmed `held: 65`), movement `65→66`, `ack: 4`, settled tick `69`; `bob` resumed tick `72` (from tick-`71` baseline, supported by host confirmed `held: 74`), movement `72→81`, `ack: 4`, settled tick `91`. Inspected `alice-guest-cold-resumed.png` (active arena with Bow projectile in flight).
  - **`after` (`r280-after`, job `c2e6914a`):** Both roles refused at exact guard clock `dispatch_msec: 30001` (`resumed: false`): guests held `27 == after: 27` with `movement: null` and interruption HUD, while independently resumed hosts settled with `ack: 2` (`alice` tick `65`, `bob` tick `67`). Inspected `alice-guest-interrupted.png`.

<a id="reviewer-evidence-and-storage-reconciliation"></a>

## Reviewer evidence and Storage-01 reconciliation

### Retained reviewer evidence SHA-256 index (`.qa-evidence/REVIEW-2026-12-09-antigravity-4/`)

| Artifact relative to `.qa-evidence/REVIEW-2026-12-09-antigravity-4/` | SHA-256 |
|---|---|
| `queue-integrity-batch4.json` | `dde5b49a3e0162f589ea8ecbb09cf8dbd298c2f01301831df5843ff79a813fdf` |
| `r275-core/host-1/rooms/host/1/host.log` | `0e2a17e819ea7ff144d53c0612b7127f7f75f73e08614579f35971a905f8aadc` |
| `r275-core/host-2/rooms/host/1/host.log` | `b84d6ed74b3d87fa5b186ab70a7b6ea3b6ae3af473f831b01c64ac6ea71c628c` |
| `r275-core/host-3/enduring-influence-room.json` | `aaa716118b9eb80e4d807ff00e315b6f44a711cd50404c3c42576209ff6ccdf9` |
| `r275-core/host-3/rooms/host/1/host-enduring.png` | `93b7cc5b9ab7e6ba321cf7e8f2e4da45f5b0dc54c01dd3378525ce8ba5637fc8` |
| `r275-core/host-3/rooms/host/1/guest-enduring.png` | `9e2316caaa8ca5398f5af50f3b3f8e505f5e0332bde8d6bd6d347e506db80311` |
| `r275-core/guest-4/rooms/guest/1/host.log` | `11200915b84374debc7e83ead98e5941c9c54869d22a6414108aae09315a6631` |
| `r275-guest/guest-1/rooms/guest/1/host.log` | `78c8a5bc2c3be4b3bb3a1049caff92e4512acd2b8159e344156fc442948895e4` |
| `r278-ordinary/frozen-choice.json` | `103de962246b4b72955292edb7c63d9be0b6f9b20a12de0baf1a390a77b8948c` |
| `r278-recover/frozen-choice.json` | `f3620c5872e63b54f82ec76148bf81db37665fd8228420d058c4d8f1db4dad15` |
| `r278-recover/preparation-recovery.json` | `c1776cbe429f0ed1ba650ee1abcf143f3b61c3cc8339c58f7de61d00a53dc742` |
| `r278-recover/alice-host-reward.png` | `3278dfa3c70d8c902387770939a601d52e3ac9ecdec67719f6f3d5cd06e5d653` |
| `r278-recover/alice-host-frozen-choice-restored.png` | `2727c22cb9983013505f3e946a8e2eca08289f207c5d00252df9fac6f85bdf10` |
| `r278-recover/bob-host-frozen-choice-restored.png` | `df47c095b2c3822bab32aeeb23c059e5128642d746e2a26283686ed19bacd652` |
| `r279-missing/missing-observation.json` | `b7c47fd1fe4285a5df779c8e76e7f4dce9ed2d4a136ddc63a4d533d0f7795ef8` |
| `r279-missing/alice-guest-interrupted.png` | `26820a6d6c5a5559b871568c7ce7420dc9a01f140a1a99529c83e7c466fbe7ed` |
| `r279-positive/preparation-recovery.json` | `05551ecfe8dba6ad46ddca166b0ebac1511efa2cfac61886698b5cf260749f1b` |
| `r277-abrupt/abrupt-loss-observation.json` | `73e120d35215d7cd564a48e97b5cccfdee41ff735bf239c03e0a800516bea690` |
| `r277-abrupt/host-process-loss.json` | `1d92c8d9f899032f46c2cc77efba0ceeb9c80ddee7506ad39d50fcbe6ceca7cc` |
| `r277-abrupt/alice-guest-suspended.png` | `2dc6ce5be0b20ad6c136a92d2c9e16a1e7c8ba4d526dc909c77dd8c93a35cbe2` |
| `r277-abrupt/alice-guest-interrupted.png` | `eabc2a5df66640109a354291ed39c64691663c70f4b84aacc13327b488c965e7` |
| `r272-timely/generation-cutoff.json` | `f4ffb9df5bc9df7b1e48f96c5bff1ab446b877609c3b2a97d318343247c8815e` |
| `r272-timely/alice-guest-cold-resumed.png` | `bee4872f9eaa31567d601cd59f32284205c6cc88feee06e0f4ff3ee015e566f0` |
| `r272-late/generation-cutoff.json` | `7d419fa05fd175dd4cedc6076eafa469c39818a62fc7b579180edc4fca832aac` |
| `r272-late/alice-guest-interrupted.png` | `eb47b4e6bc2211e4ccb9ab0e9f6d7d150b59cdc062b508d117d0370aaf417175` |
| `r280-at/resume-cutoff.json` | `31435aa6f022c40aa7a62734e0f9b1632498ef78f229313d82c4d4b325702a15` |
| `r280-at/alice-guest-cold-resumed.png` | `129634c2fff7aa9e3e1468221ffecee405177f5a1bbca23d7f099e2da13b47be` |
| `r280-after/resume-cutoff.json` | `0a5c708a2f97d5a3824bee5bda7fa7049e1d7fd4aab8802a0a64eb7dc11d159d` |
| `r280-after/alice-guest-interrupted.png` | `eb47b4e6bc2211e4ccb9ab0e9f6d7d150b59cdc062b508d117d0370aaf417175` |
| `r271-native/alice-cold-preparation.log` | `09a84e0f5eb13af2824f26d24cfbc56b3e135a52aede7644accb2f4edb3f2a8d` |
| `r271-native/alice-guest.log` | `e2d7dc0c3f36c33082947dd615c630b8e41cea7be53850490c9456a965f1d3e2` |
| `r271-retry/alice-cold-preparation.log` | `a24e712ac7e9acce7931d6701048ac121652a9e52d6bf3c793ee51826348f805` |
| `r271-retry/alice-guest.log` | `1ead629b8f2e7c4306c29526bf28f18c8712726fce7af54c43dca3d0cc01ea63` |

### Storage-01 reviewer jobs

| Job ID | Task | State | Retention / Disposition |
|---|---|---|---|
| `440488a1a4b54dbdb7204612f37c2230` | `review-R275-enduring-influence` | `failed` | Retained (`required-evidence`: `host-3` pass + `host-2` DTLS ordering + `< 150 HP` adverse seeds) |
| `bb47022bc13c494e8d10bbb2b6b10cfb` | `review-R275-guest-witness` | `failed` | Retained (`required-evidence`: `< 150 HP` guest defeat + `WP21-R275-N2` timeout) |
| `6d33ca2b12d446ad98a1ed4a84b634b3` | `review-R278-frozen-choice-ordinary` | `complete` | Retained (`required-evidence`) |
| `6092ba72553c42f6a0614ab1036776f7` | `review-R278-frozen-choice-recover` | `complete` | Retained (`required-evidence`) |
| `2174b5d160b54a77aff87f7c91e3b85b` | `review-R279-missing-observation` | `complete` | Retained (`required-evidence`) |
| `9c939de392ec4048a8da8f4fe194e211` | `review-R279-positive-control` | `complete` | Retained (`required-evidence`) |
| `23d0697192a24f009af49e3b2a1e5d1f` | `review-R277-abrupt-loss` | `complete` | Retained (`required-evidence`) |
| `91da203eda4d47dda37b0956c9ba36e5` | `review-R272-late-sync-timely` | `complete` | Retained (`required-evidence`) |
| `d743ea8f01084487a51165631847b65a` | `review-R272-late-sync-late` | `complete` | Retained (`required-evidence`) |
| `85aed939caf643dfb96a4070545ee032` | `review-R271-late-authentication` | `failed` (reconciled via `storage.py recover`) | Held fault diagnostic (`WP24-R271-F1` Trial 1: TLS `-30464` after `179,007 ms`) |
| `da99ece84e25485ba0573145bae11945` | `review-R280-resume-cutoff-at` | `complete` | Retained (`required-evidence`) |
| `c2e6914a43d24c25986aef88382ea96d` | `review-R280-resume-cutoff-after` | `complete` | Retained (`required-evidence`) |
| `c7ff8da1ba4445c7b66d169836e07388` | `review-R271-late-authentication-retry` | `failed` | Held fault diagnostic (`WP24-R271-F1` Trial 2: `remaining_msec: 3631` self-interruption) |

Storage job closed 440488a1a4b54dbdb7204612f37c2230 failed

Storage job closed bb47022bc13c494e8d10bbb2b6b10cfb failed

Storage job closed 85aed939caf643dfb96a4070545ee032 failed

Storage job closed c7ff8da1ba4445c7b66d169836e07388 failed
