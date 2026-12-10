# Independent Review Disposition — 2026-12-10 Batch 5 (Antigravity / Gemini)

- **Reviewer:** Antigravity / Gemini (independent non-writing reviewer)
- **Writer:** Codex
- **Repository head at review close:** `e209fb67` (`dev`, clean working tree)
- **Scope:** Both remaining `REVIEW REQUIRED` scopes across `WP24` and `C10`:
  - `WP24` `R294` (`b1f0820c..2fa37dff`, Dev-only — measured later original-host checkpoint and replay recovery at `2,100`+ ticks)
  - `C10` `R296` (`9fedc299..457533a7`, Dev + `tools/qualification` — Manifest Guardian Lingering Essence lifetime on native peers)
- **Independent reviewer evidence root:** `.qa-evidence/REVIEW-2026-12-10-antigravity-5/`
- **Previous batch:** [2026-12-10 Batch 4 Review](REVIEW-2026-12-10-antigravity-4.md)

## Summary disposition

| Scope | Package | Candidate range | Tree SHA | Classification | Disposition | Key findings / notes |
|---|---|---|---|---|---|---|
| `R294` | WP24 | `b1f0820c..2fa37dff` | `ec77c577574c...` | Dev-only | **APPROVED FOR INTEGRATION** | Zero non-`dev/` diff vs integrated `R295`; `9/9` writer hashes & `3/3` binaries verified; independent native `verify_later_park.py 2100` (`cfd13aca`) passed both host assignments on first attempt (`alice`/`bob` cut `2,104`, exact 64-hex world & combatant digest match in `97,174`/`41,997 ms`, sync `1,450`/`1,583 ms`, gen `2`, `ack: 4`, exact settlement, verified PNGs) |
| `R296` | C10 | `9fedc299..457533a7` | `64e48686b495...` | Dev + `tools/qualification` | **APPROVED FOR INTEGRATION** | Zero `src/`/`tests/` diff; `7/7` writer hashes & `3/3` binaries verified; independent `12/12` native rooms (`85439e58`: both casters × `unlearned`/`ranked`/`late` × headless/rendered) matched writer's `matrix.json`, receipts, and rendered PNGs byte-for-byte |

**Provenance audit across both scopes (`queue-integrity-r294.json`, `queue-integrity-r296.json`):** `2/2` exact `merge-base` and tree SHAs verified, `2/2` clean writer worktrees verified, **`16/16` cited writer SHA-256 hashes matched (`0` mismatches)** (`9/9` on `R294`, `7/7` on `R296`), and **`6/6` stamped Windows binaries matched** (`3/3` on `R294` `build-2fa37dff-verified`, `3/3` on `R296` `build-457533a7`).

**Review queue status:** `0` pending `REVIEW REQUIRED` scopes remain (`WP27` `R297` is `IN PROGRESS`).

<a id="wp24-r294-disposition"></a>

## WP24 `R294` disposition

### `R294` — Measured original-host recovery at a later closed cut (`b1f0820c..2fa37dff`)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Provenance and source audit:**
  - Verified exact range `b1f0820c3d2cec44c7f2427586ff22b2617be6f2..2fa37dff2ea142801e317a123d9b3bb7403853d7` (tree `ec77c577574c6354331478d017741ddd56ce9b8e`), clean worktree `%LOCALAPPDATA%/AGIP-QA/R294/later-park-worktree`, `9/9` writer SHA-256 hashes, and `3/3` binaries in `build-2fa37dff-verified`.
  - Confirmed `b1f0820c..6f835d7e` (`R295`) touches only `docs/`, so all production, test, and Player export inputs match the reviewed `R295` build byte-for-byte.
  - **Dev-only:** `git diff --name-only b1f0820c..2fa37dff` touches only `dev/fixtures/wp24_live_link_probe.gd` (`+43/-9` lines). Audited every hunk: instruments checkpoint latency/size (`WP24_LATE_CHECKPOINT`), cold preparation duration and 64-hex world/combatant digests (`WP24_LATE_PREPARATION`), pre-park active play (`WP24_LATE_PARK_TIMING`), and post-return synchronization latency (`WP24_LATE_SYNCHRONIZATION`), and widens fixture wait allowances (`LATE_PARK_PLAY_LIMIT_MSEC = 150_000`, `RunRecoveryWindow.SYNC_MSEC`) without relaxing any production recovery or deadline guard.
- **Independent native Windows verification (`r294-2100`, job `cfd13aca`, first-attempt pass in both roles):**
  - `alice` hosting: played ticks `64→2,104` (`103,821 ms`), sealed `2,104` frames (`12` compressed blocks, `8,976` input bytes, `702` publications, `5` reward offers, `1` result), durable checkpoint ready in `311,879 us` (`311.88 ms`, `49,524` bytes); fresh host `pid 26424` (from original `pid 1848`) matched both 64-hex digests (`world: 096a2ad6...`, `combatants: 4200bd5a...`) in `97,174 ms`, guest observed return at `103,898 ms`, synchronized in `1,450 ms` to generation `2` (baseline `5`), resumed tick `2,118` (`ack: 4`), and settled the exact original `/open`→`/settled` opening at tick `2,133`.
  - `bob` hosting: played ticks `64→2,104` (`54,151 ms`), sealed `2,104` frames (`12` compressed blocks, `9,008` input bytes, `702` publications, `4` reward offers, `1` result), durable checkpoint ready in `341,838 us` (`341.84 ms`, `49,444` bytes); fresh host `pid 25288` (from original `pid 19636`) matched both 64-hex digests (`world: 8b07d007...`, `combatants: c9f2dbc8...`) in `41,997 ms`, guest observed return at `49,181 ms`, synchronized in `1,583 ms` to generation `2` (baseline `5`), resumed tick `2,118` (`ack: 4`), and settled the exact original `/open`→`/settled` opening at tick `2,131`.
  - Visually inspected both independent captures (`r294-2100/alice-guest-cold-resumed.png` at `Run time 0:35`, `HP 100 / 100` with guest arrow flying; `r294-2100/bob-guest-cold-resumed.png` at `Run time 0:35`, wounded `HP 33.999457 / 100` preserved cleanly with active `Recipes` / `Power reward` / `Leave run` controls) alongside both writer captures.

<a id="c10-r296-disposition"></a>

## C10 `R296` disposition

### `R296` — Manifest Guardian lifetime on native peers (`9fedc299..457533a7`)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Provenance and source audit:**
  - Verified exact range `9fedc299a498811c2c9b2191445d70eb30a266c5..457533a7b7ef22627eafb58f8f089afd45a29733` (tree `64e48686b4956ab39dbe54b78b7d14936afcfe87`), clean worktree `%LOCALAPPDATA%/AGIP-QA/R296/guardian-lifetime-worktree`, `7/7` writer SHA-256 hashes, and `3/3` binaries in `build-457533a7`.
  - Audited all four changed files (`dev/fixtures/c10_guardian_lifetime_peer_probe.{gd,gd.uid,tscn}` + `tools/qualification/verify_c10_lingering_peers.py`, `116` insertions / `2` deletions, **`0` `src/` or `tests/` changes**): adds keyword-only `completion_timeout=22` to `run_status_peers` (preserving default behavior for all prior callers) and implements the native peer probe validating `GDS.md#catalog-p16` paid-snapshot duration on Summoner's Manifest Guardian (`CAST_TICK = 2`: unlearned base `300` ticks → inclusive expiry `302` / retire `303`; rank-5 `+75%` `525` ticks → inclusive expiry `527` / retire `528`; late rank-5 learned at `LEARN_TICK = 30` keeps paid `302` expiry with `rank` observed `0→5` on host).
- **Independent native Windows verification (`r296-guardian`, job `85439e58`, first-attempt pass across all 12 rooms):**
  - Passed all `12/12` authenticated native rooms (`host`/`guest` caster × `unlearned`/`ranked`/`late` × `headless`/`rendered`), confirming matching host/guest recipient cues, authoritative vitals/body/shield retirement, `guest["authority_presence"] == []`, ordered guest input acknowledgements (`[1, 533, 534]` for guest-caster, `[1]` for host-caster), and scoped WP06 host drain diagnostics.
  - Independent `r296-guardian/matrix.json`, `headless-host-late/receipt.json`, `rendered-guest-ranked/receipt.json`, `guardian-lifetime-522.png`, and `guardian-lifetime-532.png` matched the writer's hashes **5/5 byte-for-byte**.
  - Visually inspected `rendered-guest-ranked/guardian-lifetime-522.png` (active dual-ring Manifest Guardian present next to guest caster) and `532.png` (cleanly retired, zero shield) plus `rendered-host-late/guardian-lifetime-297.png` (active) and `307.png` (retired despite late rank-5 at tick `30`).

## Reviewer evidence index and storage accounting

Both managed reviewer jobs (`cfd13acadaf14143afb4c21c60edbacb` for `R294`, `85439e5890d54321851bcdb830af8db7` for `R296`) passed on their first attempt and retired all disposable scratch cleanly (`0` failed jobs, `0` active reviewer reservations).

| Reviewer evidence under `.qa-evidence/REVIEW-2026-12-10-antigravity-5/` | SHA-256 |
|---|---|
| `queue-integrity-r294.json` | `f44ad86d2b0ebaf6737b49faf9b7fe7694e986dba11b4423240827766ce40c3f` |
| `r294-2100/later-park.json` | `3bf512afd175f74f293066d61f56be1701bb958698c41547513139bd300374d6` |
| `r294-2100/preparation-recovery.json` | `d85c7b117c1f759094e3115c31fb035b2714dc1efa30cab02ebc948086082d8f` |
| `r294-2100/alice-guest-cold-resumed.png` | `db6fefbd4f4d97df3293396f1b0111e723d71e4b1348a8dcfce0c3decd5f454a` |
| `r294-2100/bob-guest-cold-resumed.png` | `ddc6cac9fb846a65a3b0e2d553231e26a8b02f65df700da6638e9b1ccf75f24f` |
| `r294-2100/alice-cold-preparation.log` | `8265d866d82107a9d929bd02497ddca3c74026a280e0fde73f106c3a13bc29ef` |
| `r294-2100/bob-cold-preparation.log` | `2e38a36864dee852daf199478734ba2c80824f6fdd7d2d1cdb54e93561fd48b` |
| `queue-integrity-r296.json` | `9670160d7fb992946e0c330a126aeff5b871da1176f52108d47b61fa9d937238` |
| `r296-guardian/matrix.json` | `11c76297d110e64fb527be10af17b735468199a6438f18c5835abbf0db783b76` |
| `r296-guardian/headless-host-late/receipt.json` | `a926875baef891510b72048a092f173e7e7a895cb70aa05ffd4e6ddd49173133` |
| `r296-guardian/rendered-guest-ranked/receipt.json` | `cd0003b965a63335d1f3eecc407570dd91ebb2b97b1f11e91fb754525c79ccda` |
| `r296-guardian/rendered-guest-ranked/guardian-lifetime-522.png` | `608567ef58f913d6c4a380d93b2bf552ee43c0025866c1923ab309426f82d109` |
| `r296-guardian/rendered-guest-ranked/guardian-lifetime-532.png` | `da4503808d3694983df23e2eba33aece34ce4f6d90e481e41bf54e38ba4f8a31` |
| `r296-guardian/rendered-host-late/guardian-lifetime-297.png` | `dac011a708d7e02e171252945d1853fb0bd693ff66cffcfad19cab57ba64f4a4` |
| `r296-guardian/rendered-host-late/guardian-lifetime-307.png` | `dfedb8c78c0fb4b77e8b69727c67c18c55fefe3f3db1ef1be0b2293acaee52c7` |
