# Storage-01 Development storage remediation

**ACCEPTED / CLOSED (2026-12-02).** Antigravity/Gemini independently re-reviewed and accepted the Storage-01 corrections (`1be5cc60e0da701deba45eeba2bd22edf4fb6fee`, handoff `af26fde9d83ffa3d332c7dc485cc5cf2b7024a59`) and lifted the Storage-01 development hold. [Final independent review](#storage-01-final-review) · [Operating policy](../../AGENTS.md#agents-storage) · [Storage guide](../DEVELOPMENT_STORAGE.md)

## A. Workstation and root causes

Measured on 2026-12-02 in the primary Windows checkout at `D:\Mamduh\Personal\a-game-i-actaully-play`. Both volumes are NTFS. Windows user, TEMP and application data resolve on C:. The Godot launcher resolves to `D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64_console.exe` at `4.7.stable.official.5b4e0cb0f`. The installed x86_64 editor SHA-256 is `b2ca888d5115a6cedee564764a2ee494a625f2ec2edbabd010fe33c9a88a6bf8`. The roaming Godot template install is `%APPDATA%\Godot\export_templates\4.7.stable`. Keep the pinned 1.279 GB template archive, the original installer and qualification inputs, licenses and provenance. [WP01 toolchain pin](WP01.md#2-recorded-toolchain-versions-and-provenance) · [TDS dependency register](../TDS.md#tds-performance)

Before cleanup the primary D: QA batches occupied 213,190,987,921 logical bytes in 792,303 files, after carving out registered worktrees and other separately measured roots. Files with export and library suffixes accounted for 178.06 GB. Archives accounted for 15.99 GB and diagnostics and image or recording suffixes together accounted for 0.52 GB. The largest three batches were R17–R18 integration (33.11 GB), C07 (21.42 GB) and the November 30 substitute reviewer batch (17.50 GB). Source archives, executable exports and each verification profile's own template copies had accumulated across matrix arms and reruns.

On C:, project-named TEMP artifacts occupied 17.98 GB, including the 15.03 GB R19 staging tree. External project QA stages occupied 10.11 GB. Exports and libraries in these two groups accounted for 25.00 GB. The C: toolchain staging and packages occupied 2.61 GB, of which 1.52 GB was downloads. The installed Godot templates accounted for a separate 1.86 GB. Registered worktree source and local files accounted for 2.26 GB across both volumes. Registered `.godot` caches accounted for 64.0 MB, ordinary `build` roots 212.4 MB, shared Git metadata and objects 33.75 MB and the measured Git LFS store and temp area had zero files. The R20 record describes an earlier out-of-space export failure and partially staged template. [R20 integration](DEV-INTEGRATION-R20.md) · [R22 rehearsal](R22-checkpoint-rehearsal.md)

The initial process check found Codex desktop and VS Code Codex processes and VS Code editors. No Godot or Antigravity runtime was observed in that snapshot. Process absence provided one input to classification. The 150 Git worktrees were inventoried individually. There were 14 on C: and 136 on D:. All were present. The three detached heads with unique history had 11, 7 and 1 commits outside branch, tag and remote refs. The first status pass saw one untracked file, the inventory script created for this assignment. Other worktree status, evidence references and the exact heads are in the machine-local inventory. Retained R23 writer work and review candidates include WP21 opening ownership, closed admission and reward input, and WP23 trusted identity selection. The six `agip-*` sibling directories with Git markers were registered linked worktrees. The similarly named sibling `a-game-i-actaally-play` held QA files with no Git marker at its root. Source archives and unidentified temporary roots remain held.

## B. Disk recovery

All values below are bytes. The first free-space sample was taken before the storage audit. The last two readings bracket the successful legacy cleanup. Other workstation activity can change available bytes during both intervals.

| Volume | Capacity | First available | Immediately before cleanup | Immediately after cleanup | Observed increase |
|---|---:|---:|---:|---:|---:|
| C: | 522,609,790,976 | 9,853,747,200 | 8,524,189,696 | 16,817,278,976 | 8,293,089,280 |
| D: | 475,915,087,872 | 22,430,334,976 | 22,400,765,952 | 45,978,660,864 | 23,577,894,912 |

File-level allocations and the observed free-space increases are separate measurements. The inventory sums disjoint roots and accounts for hardlink aliases and skipped reparse points. Allocations came from Windows file-allocation metadata. Filesystem directory metadata and unrelated activity can affect the volume reading.

The final sample after verification and handoff cleanup showed **16,045,248,512 bytes available on C:** and **45,999,128,576 bytes available on D:**. C: free space varied during the audit and verification. The cleanup interval in the table isolates the observed recovery from that longer period.

| Volume | Remaining directly attributable logical bytes | Observed file allocation bytes | Largest remaining groups |
|---|---:|---:|---|
| C: | 24,504,264,875 | 24,681,880,920 | External QA stages 10.11 GB, project-named TEMP 9.69 GB, toolchain validation and packages 2.61 GB, installed Godot data and templates 1.90 GB. |
| D: | 196,727,757,285 | 197,823,943,864 | Primary QA batches 189.61 GB, other checkout and QA roots 4.53 GB, registered checkout source and local files 2.11 GB. |

Project, QA and toolchain roots contribute to these totals. Agent installations, mixed caches, user profiles and unattributed TEMP are listed separately. The ranked inventory contains 1,096 rows, 145 skipped reparse points, 18,426 hardlink aliases and two read errors in primary QA material. The affected roots remain held. The largest held D: batches are C07 (21.42 GB), R17–R18 integration (21.22 GB) and WP23 (17.35 GB).

## C. Cleanup and retained material

The only removed legacy files were 450 independent copies of the x86_64 Windows release template, debug template and debug console launcher. Each matched the installed template by SHA-256. The manifest records the exact original path, bytes, allocation, owning batch, SHA-256 and retained path. The checks covered stable path identity, open job claims and processes, tracked records, raw manifests, alternate data streams and linked-worktree boundaries. None of the removals was inside a registered linked worktree. The first execution held all entries because the retained canonical templates had legitimate NTFS aliases. A synthetic control verified read-only validation of shared retained bytes and continued rejection of shared deletion targets before the second execution used the same dry-run manifest.

| Legacy batch | Files | File allocation bytes | Disposition basis |
|---|---:|---:|---|
| C: TEMP `AgipR19-8d330467` | 117 | 8,284,164,096 | Canonical template copies from the completed R19 independent matrix. [R19 record](R19-independent-review.md) |
| D: `.qa-evidence/temporary-codex-review-2026-11-30` | 102 | 7,222,091,776 | Canonical template staging in the recorded substitute review batch. [Review record](TEMP-CODEX-REVIEW-2026-11-30.md) |
| D: `.qa-evidence/R17-R18-integration` | 168 | 11,895,209,984 | Canonical copies in historical integration witnesses. [Integration record](DEV-INTEGRATION-R17-R18.md) |
| D: `.qa-evidence/r17-r18-codex-review` | 63 | 4,460,703,744 | Canonical copies in the independent R17–R18 review. [Integration evidence links](DEV-INTEGRATION-R17-R18.md) |

To reproduce a historical isolated export, preflight and obtain the three named files from the installed template directory at their recorded hashes. Restage only the required template files at the original relative identity if the old procedure needs an isolated profile. Existing packages keep their original receipts, reported binaries, captures, logs, reproduction inputs and review gates. The post-cleanup check verified 3,302 retained members across four manifests with zero missing or mismatched files. Unresolved or unmatched evidence, unclassified TEMP, player profiles and application state remain held.

Application storage was measured separately. Codex CLI reports `0.171.0-alpha.13.2` and the Windows desktop package in `C:\Program Files\WindowsApps` reports `26.1120.6357.0`. `%USERPROFILE%\.codex` occupied 2.06 GB, including 600.54 MB of session files. One snapshot measured 101.27 MB of log database and sidecars and 171.58 MB of thread history database and sidecars. The VS Code Codex extension installs occupied 2.28 GB and packaged application data occupied 0.32 GB. The three Windows Codex packages occupied 3.44 GB after counting shared hardlinked files once.

Antigravity `2.35.1` installed under `%LOCALAPPDATA%\Programs\antigravity` and occupied 615 MB. Its separate `%USERPROFILE%\.gemini\antigravity` state occupied 6.68 GB, including 6.49 GB in `brain`, and the roaming IDE state occupied 111 MB. Session archives in Codex preserve persisted threads. Antigravity documents CLI inspection and compaction for idle conversations. A supported cleanup path for this installation's `brain` tree remains unverified. Application-managed history, authentication, configuration and caches were preserved. npm caches (4.20 GB), Windows crash dumps (51 MB) and the unattributed TEMP remainder (2.68 GB) were also held because ownership or safe disposition was unverified. [Codex session handling](https://learn.chatgpt.com/docs/cli/reference) · [Antigravity conversation management](https://antigravity.google/docs/cli/conversations/)

## D. Permanent measures

- `tools/storage.py` handles volume preflight, shared peak reservations, scratch leases, ownership and retention, dry-run plans, revalidation, cleanup, recovery and worktree retirement checks. A Windows registry lock serializes allocation and cleanup. Closure records protect paused and interrupted work. `tools/storage_inventory.py` measures disjoint roots including shared Git/LFS and `tools/storage_archive.py` verifies lossless local ZIP evidence creation and retrieval.
- `tools/storage_budgets.json` sets a 3 GiB C: reserve, a 2 GiB D: reserve and a 1 GiB default for other volumes. C: carries the OS, agent and TEMP workload and showed more than 1 GB of background variation during the audit. D: carries source and QA staging, with a measured native verification peak below 145 MB and occasional separately budgeted portable template loads. The checkout, output, scratch and application-data forecasts vary by job. Windows Player export reserves 160 MiB for the destination and 128 MiB for scratch, alongside the project and application allowances. The floors and explicit peak estimates are configurable. Archive, recording and generic batch commands require workload-specific estimates.
- The PowerShell import, GUT and native export entry points reserve storage and retire successful internal scratch. Caller-named outputs remain in place. Failure and interruption preserve diagnostics. GUT still rejects empty discovery, failed tests and script-load diagnostics. WP04 allocation, WP05 portable SQLite observability, WP06 native transport, WP25 passage and WP32 peer entry points participate in the same registry. Other expensive commands use the storage runner.
- The policy calls for startup checks, cleanup after verification and at handoff, separate writer and reviewer evidence, candidate-preserving worktree retirement and lossless archive retrieval verification. The existing QAS and portable qualification conditions remain in force. [QAS layers](../QAS.md#qas-layers)

## E. Writer verification

The 14 synthetic tests exercised active, paused, failed and required evidence, untracked and changed source, shared or mismatching copies, unknown files, protected and traversing paths, NTFS junctions, stale manifests, concurrent reservations, interrupted processes and cleanup, insufficient-space retry and refusal, and archive retrieval and invalid data. The legacy cleanup control separately proved that matching copies could be removed while shared retained bytes, mismatches, referenced members and required sentinels stayed intact.

Two cold archives of `251011e9b7a4b13fa6a93daf1b86b822ae138aa1` used explicit and default outputs respectively. Both imported with the pinned SQLite bootstrap and passed 609/609 GUT tests. The deliberate probe reported a failing child exit for one discovered case and the failure-propagation check passed. Both Windows Player exports passed the 319-resource pack boundary and isolated boot. The largest sampled staging allocation was 144,407,320 bytes in each run. Each returned to zero managed staging bytes after closure. Required explicit logs, JUnit, pack audit and boot evidence were kept.

| Allocated bytes at sample | Cold run with explicit outputs | Cold run with default outputs |
|---|---:|---:|
| Before staging | 0 | 0 |
| After exact archive extraction | 26,222,920 | 26,222,920 |
| After cold import | 30,763,408 | 30,767,504 |
| After GUT | 30,820,752 | 30,820,752 |
| After export and Player boot | 144,407,320 | 144,407,320 |
| After retirement | 0 | 0 |

The exact prior WP25 source `2128aad26ce73e84e02bdcc50c380740de162b3d` was cold-imported. The Windows Dev export used the named early Observatory fixture entry in scratch. The two-peer headless and rendered runs both returned the earlier exact receipt SHA-256 `29f7ac25d91b817c3028d1d6008f7424c13f41f5abffff673955c9fa29f820d7`. Both 960×540 captures were inspected. They show the guest beside the gateway at tick 7 and the guest beside the downed host in the arena at tick 8. The stage reached 136,227,608 allocated bytes and returned to zero. This reproduces the scoped private-loopback witness with the new storage lifecycle. [Original WP25 review](WP25-early-native.md)

An initial cold run exposed multiple Python candidates on the Windows path. The wrapper now selects one executable and uses that same interpreter for finalization. The failed command log is retained at `writer/cold-explicit/import-command.log`. Inspection matched the 1,663 unchanged files in the held checkout to the source archive and confirmed the isolated folders were empty. After the owner process exited, the recorded closure allowed recovery and a single-entry cleanup plan. That removed 24,356,419 logical bytes of staged copies. The final registry reported zero open jobs and scratch held a single 31-byte ownership marker.

Storage job closed b3e15c18205a48b4b1e03e4f59b9b3bc complete

## F. Repository integrity

The primary branch stays on `dev`. `main` stayed at `3adf0e3d9fb55b7f2275015e564a55199fdc816f`. The local remote-tracking branch stayed at `5380271a90ef6f29955ae0bd0347a907d73ad79b`. The before and after Git inventories matched all 149 linked worktree paths, heads and checked-out branches. The diff against the base preserved gameplay code, tests, addons, the project and export presets, and GDD, GDS, TDS and QAS. Application-managed sessions were preserved. Gameplay implementation remains suspended.

## G. Independent review handoff

Review the implementation at `2b76436227dd1049002a129309be69f4ba323b26` against base `251011e9b7a4b13fa6a93daf1b86b822ae138aa1`. The local `dev` follow-up records the evidence and handoff. Use a separate reviewer directory. Challenge an interrupted job, a retained-copy mismatch or a simultaneous reservation. Review the legacy dry-run and the per-file execution results, then check the four retained evidence manifests.

```powershell
git diff 251011e9b7a4b13fa6a93daf1b86b822ae138aa1 2b76436227dd1049002a129309be69f4ba323b26
python -B tools/storage.py preflight startup
python -B tools/test_storage.py -v
$env:AGIP_STORAGE_ROLE = 'reviewer'
python -B .qa-evidence/Storage-01/reproduce.py reviewer-first
python -B tools/storage.py status
```

The workstation evidence is under `.qa-evidence/Storage-01/`. The writer manifest enumerates **72 files** with SHA-256 `5c77a4db40e715edb69b89f9dbae8ea2639676fc083ec937017e4454ff45c24a`. It records the relative file paths, including the reproduction scripts, raw trial outputs, two PNGs, status inventories and cleanup logs. Keep evidence on authorized local storage. A reviewer on another workstation can use an authorized transfer and verify the hashes.

| Evidence | SHA-256 |
|---|---|
| `inventory-before.json` | `87a5923739167c95c8d5c0edf8edbb77f1f4d89b70d712ca471ed880300e4d49` |
| `inventory-after.json` | `65bbbc24f69229c3ed8255594880f04ca9065fed8c60d4123a3a01802e647dc7` |
| `inventory-ranked.csv` | `9e0721bab70ef6fbc5dab93960a48ad5f258c2b688961f5c330c2ae1ba8285c3` |
| `legacy-cleanup-plan.json` | `344682154e29d9bd4ba5dc02d848eca42e3da313d48fd9d07594d4d2dbf36a93` |
| `legacy-cleanup-result-retry.json` | `b3fa672c7246977facd0ca946efc955d45f7780dd4bf581a35e2c34bc8d16a20` |
| `retained-manifests.json` | `0f7c5420066640913cbee9147d9824a91c4b6360bd3ae57d0bcfe78c0d106e1e` |
| `writer-verified/storage-samples.json` | `80ceb3150379d4572fd10345d73cc29801549e4077fe45b606db3bd73df8666e` |
| `synthetic-controls-2b76436.log` | `24dfa1065f22decde889715cb946262bbf2055d14b8cf41de13377939316b42d` |
| `final-space-and-jobs.json` | `9426d4350d3625b5f6d05ab6c051bdf4ef9c0ef5ae8df6f31f99c9c7fd3b009f` |

Record independent acceptance or findings on the implementation SHA. The Windows checks above cover the representative storage workflow and WP25 witness. Web export and package-specific qualification retain their existing verification gates. The owner hold stays in effect pending independent acceptance.

## H. Independent review (Antigravity/Gemini, 2026-12-02)

- **Disposition:** **CHANGES REQUIRED** — withhold acceptance and keep the owner hold on ordinary gameplay implementation in effect until targeted corrections `F-01` through `F-04` are resolved on `dev` and re-verified.
- **Reviewer:** Antigravity / Gemini (independent non-writing reviewer).
- **Audited revisions:** Base `251011e9b7a4b13fa6a93daf1b86b822ae138aa1` → implementation `2b76436227dd1049002a129309be69f4ba323b26` → handoff `4e5c811581c0bfeb0d33ab02652e2783863932b9` / merge head `555c1b4723964c8bbf43fa12be8a9526ef66a1b9`.
- **Reviewer evidence root:** `.qa-evidence/Storage-01/reviewer-first/` (`reviewer-evidence.sha256`, **50 files**, SHA-256 `ca98e96eff253bd0826b30ed2d151a3dbbc55ec193eabe1a26ab8f2c19662f4a`).

### 1. Independently verified controls and claims

- **Repository diff and governance/QAS integrity:** `git diff --stat 251011e9..555c1b47` touches exactly 21 files (storage tooling, wrappers, 6 qualification integrations, `.qa-evidence/README.md`, `AGENTS.md`, `docs/DEVELOPMENT_STORAGE.md`, `docs/IMPLEMENTATION_PLAN.md`, `docs/records/Storage-01.md`). Gameplay code (`src/`), tests (`tests/`), `addons/`, `project.godot`, `export_presets.cfg`, `GDD.md`, `GDS.md`, `TDS.md` and `QAS.md` are untouched. `main` stayed at `3adf0e3d9fb55b7f2275015e564a55199fdc816f`. No testing requirement, GUT failure/empty-discovery check, pack exclusion, qualification gate or independent review gate was weakened (`run_gut.ps1` strengthened error handling to reject JUnit `errors > 0`).
- **Legacy cleanup manifest, disk recovery and retained evidence:**
  - Verified all 9 hashes in the Section G table and all **72/72** files in `writer-evidence.sha256` (`5c77a4db40e715edb69b89f9dbae8ea2639676fc083ec937017e4454ff45c24a`).
  - Confirmed `legacy-cleanup-plan.json` and `legacy-cleanup-result-retry.json` removed strictly 450 copies of the 3 canonical Windows Godot 4.7 templates (`windows_release_x86_64.exe`, `windows_debug_x86_64.exe`, `windows_debug_x86_64_console.exe`, 150 each) across the 4 documented scopes, recovering **8,293,089,280 bytes on C:** and **23,577,894,912 bytes on D:** (~31.87 GB total). None of the 450 paths existed inside any of the 149 linked worktrees, and all 3 canonical installed templates under `%APPDATA%\Godot\export_templates\4.7.stable` remain intact at their recorded SHA-256 digests.
  - Independently re-hashed **5,574/5,574** retained evidence files across all 6 historical manifests with **0 failures**: `R17-R18-integration/composed` (267), `R17-R18-integration/cue-composition` (123), `r19-codex-review` (1,438), `r17-r18-codex-review` (1,474), `temporary-codex-review-2026-11-30` (589, manifest `d835c9a425980ae818b64eb04453cccc57c7e0d9f479fb4dd14242164aeb01fc`), and `r20-antigravity-review` (1,683, manifest `f223afd926de51ae26e431add77d7cc703f20360a587c7ee6d609e8e48d22921`). Combined with `writer-evidence.sha256` (72), **5,646/5,646** files verified intact.
  - Verified all **149/149** linked worktrees match `worktrees-before.json` and `worktrees-after.json` (paths, heads, branches, directories present).
- **Baseline synthetic suite and independent adversarial synthetic controls:**
  - `python -B tools/test_storage.py -v` passed **14/14** tests.
  - Independent adversarial controls (`reviewer-first/independent-challenges.py`, isolated `TemporaryDirectory` fixtures only) passed **9/9** baseline challenge suites (`C01`–`C09`): Windows path containment (17 dangerous paths including trailing dots/spaces, NTFS ADS colons, UNC/device paths, reserved names and file-as-ancestor), checkout `.qa-evidence` scratch containment, hardlink attacks before sealing and post-plan swaps, cross-job lease/double-close/tampered-seal/duplicate-plan ownership checks, 4-way multi-process reservation lock serialization and case-variant `godot_cache` exclusion, nested interrupted-cleanup resume and mid-delete tamper holds, insufficient-space CLI/open-state/PowerShell-wrapper preflight rejection without scratch creation, archive manifest/symlink rejection and bounded decompression against forged `file_size` headers, and worktree retirement guards (primary, uncommitted closure, open lease, locked worktree).
  - Separate CLI end-to-end verification confirmed `storage_archive.py create`/`verify`/`verify --restore` roundtrip integrity and `storage.py run` passing retirement vs failing diagnostic retention.
- **End-to-end real workflow reproduction (`AGIP_STORAGE_ROLE=reviewer`):**
  - Ran `python -B .qa-evidence/Storage-01/reproduce.py reviewer-first`. Both `cold-explicit` and `cold-default` archives of `251011e9` passed cold SQLite bootstrap/import, **609/609 GUT** (plus failing probe propagation on `cold-explicit`), 319-file Windows Player pack audit and isolated boot (`has_dev_fixtures=false`, `flavor=player`), peaking at **144,407,320 allocated bytes** and returning to **0 bytes** after retirement.
  - Exact WP25 source `2128aad2` reproduced both headless and rendered early-gateway witnesses at the exact receipt SHA-256 `29f7ac25d91b817c3028d1d6008f7424c13f41f5abffff673955c9fa29f820d7`, peaking at **136,227,608 allocated bytes** and returning to **0 bytes**. Both 960×540 guest captures (`approach.png` at tick 7, `arena.png` at tick 8 beside downed host) were visually inspected.
  - Post-run `python -B tools/storage.py status` returned `[]`, and `.qa-evidence/AGIP-Scratch` returned to only the 31-byte `.agip-storage` marker.

### 2. Targeted findings requiring correction before acceptance

- **`F-01` (High — Live process detection bypass on forward-slash paths):**
  - **Location:** `tools/storage.py:515-533` (`live_processes`), used by `check_worktree()` (`tools/storage.py:557`) and `recover` (`tools/storage.py:677`).
  - **Defect:** `live_processes()` performs substring matching against canonical backslash `$needle` without normalizing `\` and `/` on `$_.ExecutablePath` and `$_.CommandLine` (unlike `legacy_template_cleanup.py:83`, which normalized `.Replace('\','/')`). On Windows, Git, Python (`Path.as_posix()`), Godot and `docs/DEVELOPMENT_STORAGE.md:35` routinely pass forward-slash paths (`D:/...`).
  - **Reproduction (`reviewer-first/independent-challenges.py`, `F-01`):** A live process referencing a linked worktree via forward slashes (`C:/.../f01_linked`) was missed by `check_worktree()`, which returned `eligible_for_normal_git_removal: true` with empty holds, whereas the same process with backslashes was properly held. The same bypass affects `storage.py recover`.
  - **Required fix:** Normalize path separators (`\` ↔ `/`) case-insensitively on both `$needle` and process `ExecutablePath`/`CommandLine` in `live_processes()`, and add a Windows synthetic regression test in `tools/test_storage.py` covering forward-slash command lines for both `worktree-check` and `recover` (or `live_processes`).

- **`F-02` (High — Failed WP25 and WP32 qualification runs falsely close as `complete`/`deleted` and delete peer scratch):**
  - **Location:** `tools/qualification/verify_wp25_native_passage.py:267-280` and `tools/qualification/verify_wp32_peers.py:531-546`.
  - **Defect:** Both scripts place `return 0 if result["passed"] else 1` / `return 0 if passed else 1` **outside** the `with managed_job(...)` block (unlike `verify_wp06_link.py:150-151` and `verify_wp06_session.py:286-287`, which raise `SystemExit(1)` inside the `with` block). When a peer check fails (`passed == False`), `managed_job()` exits without exception, records the job as `complete`, and immediately auto-deletes the job's scratch directory (`secrets`/`private`, holding peer runtime `APPDATA`/`LOCALAPPDATA` profiles, keygen/enrollment state and child `TEMP`/`TMP` diagnostics).
  - **Reproduction (`reviewer-first/independent-challenges.py`, `F-02`):** Exiting `managed_job()` normally before returning `1` produced `state: "deleted"` and `scratch_exists: False` despite failure.
  - **Required fix:** Raise `SystemExit(1)` inside the `with managed_job(...)` block whenever `not result["passed"]` (`verify_wp25_native_passage.py`) or `not passed` (`verify_wp32_peers.py`), and add a synthetic test verifying `managed_job()` retains scratch in `state: "failed"` on `SystemExit(1)`.

- **`F-03` (Medium — `verified-redundant` pressure-retry auto-deletion and read-only canonical path rejection):**
  - **Location:** `tools/storage.py:291-297` (`check`), `tools/storage.py:373, 388` (`finish_row` / `verify_retained`).
  - **Defect:** (a) While `finish_row(..., auto=True)` deliberately withholds automatic deletion for `retention == "verified-redundant"` so it requires explicit cleanup planning, `check(..., try_cleanup=True)` runs `self.execute(self.plan())` across all eligible jobs and silently auto-deletes closed `verified-redundant` jobs under disk pressure. (b) `finish_row` and `verify_retained` validate the read-only `--retained` reference path with `local_path(retained, managed=True)`, which rejects canonical installed toolchain paths containing `Godot` or `export_templates` even though `verify_retained` only hashes files read-only.
  - **Reproduction (`reviewer-first/independent-challenges.py`, `F-03`):** Both behaviors reproduced cleanly in isolated fixtures.
  - **Required fix:** Restrict pressure-retry automatic cleanup in `check(..., try_cleanup=True)` to `retention == "disposable"` (leaving `verified-redundant` for explicit `cleanup-plan` + `cleanup`), and use `local_path(retained)` (keeping the `agip-scratch` exclusion and plain-ancestor/non-reparse checks) for read-only verification in `finish_row`/`verify_retained`, with synthetic tests in `tools/test_storage.py`.

- **`F-04` (Low — Rejecting an unowned `AGIP-Storage` directory leaves behind a side-effect `registry.lock`):**
  - **Location:** `tools/storage.py:210-215` (`Storage.locked()`).
  - **Defect:** `locked()` creates `registry.lock` inside `self.home` before verifying that an existing directory lacking `.agip-storage` is empty, leaving a newly created 1-byte `registry.lock` in the rejected unowned directory.
  - **Reproduction (`reviewer-first/independent-challenges.py`, `F-04`):** Rejecting an unowned `AGIP-Storage` containing `existing.txt` mutated it to `['existing.txt', 'registry.lock']`.
  - **Required fix:** Reject an existing non-empty directory lacking `.agip-storage` before creating `registry.lock` (and recheck under the lock), and add a synthetic test asserting zero directory mutation on rejection.

### 3. Reviewer evidence hashes (`.qa-evidence/Storage-01/reviewer-first/`)

| Reviewer evidence | SHA-256 |
|---|---|
| `reviewer-evidence.sha256` (50 files) | `ca98e96eff253bd0826b30ed2d151a3dbbc55ec193eabe1a26ab8f2c19662f4a` |
| `storage-samples.json` | `59cfd4b07aa8f1175deebe764d24f4b0309a6268d7c937e5fe97ce65f8e318d6` |
| `independent-challenges.py` | `8de04e6ee2ad72be612f2783883b070743bd0879690052f891da8c27f5e1b731` |
| `independent-challenges.json` | `a4c8afc6a64420dbf8a44bacf0a826281298b58383d151dc7c1facd104e83948` |
| `independent-challenges.log` | `1406058a0d477f31789c3f2d80985d3f023143d225720df40ccd2ec11ac91af4` |
| `test-storage-reviewer.log` | `a21d1d744ca9fb35337a7de26ff7cfafe9706e55a41af6f2bbffa8fa325c7aa4` |
| `retained-manifests-recheck.json` | `df9d24839595ea90e34c765365a16b800f91fd163e0c4ae46a3c5163ea9adf98` |
| `cold-explicit/gut.xml` | `8e2e7dec5fe5052a015795bbd3e883971789a05496c3f94273b0940f95d9a461` |
| `cold-explicit/probe.xml` | `d505c47a600470910d54f13831fcf886e2ad68022023eee0e7ca32b58b7cf82d` |
| `cold-explicit/player-pack.txt` | `3efa5416e9f795138876cfc88c58be1e5bba51c2bed352a52cb53dfa587b7cca` |
| `wp25-exact/headless/receipt.json` | `29f7ac25d91b817c3028d1d6008f7424c13f41f5abffff673955c9fa29f820d7` |
| `wp25-exact/rendered/receipt.json` | `29f7ac25d91b817c3028d1d6008f7424c13f41f5abffff673955c9fa29f820d7` |

<a id="storage-01-corrections"></a>

## I. Targeted corrections and review handoff (2026-12-02)

**REVIEW REQUIRED.** Review corrected candidate `1be5cc60e0da701deba45eeba2bd22edf4fb6fee` against independent review base `8c7aba47a96474bc65193c1c45e10db5e527cce7`. The candidate contains the corrections and tests. This follow-up records the writer evidence for Antigravity/Gemini.

| Finding | Affected files and correction | Focused writer verification |
|---|---|---|
| F-01 | `tools/storage.py` normalizes both path separators in the Windows process lookup and retains case-insensitive substring matching. Worktree checks and recovery share this lookup. | Live Windows subprocesses covered backslashes, uppercase forward slashes, mixed separators, a possible prefix reference and a recovery owner PID. An otherwise eligible synthetic linked worktree was held for a live forward-slash reference. A failed CIM lookup stopped the eligibility check. |
| F-02 | `tools/qualification/verify_wp25_native_passage.py` and `tools/qualification/verify_wp32_peers.py` write the verdict receipt and raise `SystemExit(1)` inside `managed_job()` for a failed verdict. | Each script ran as a Python subprocess with synthetic peer results. Passing runs exited `0` and retired scratch. Failed verdicts exited `1`, wrote a failing receipt and kept both profiles and child TEMP diagnostics in `failed` jobs. Injected exceptions also exited `1` and retained those diagnostics. |
| F-03 | `tools/storage.py` limits pressure retry to disposable scratch. Retained copies use read-only canonical path validation and SHA-256 checks, including the managed-scratch exclusion during cleanup revalidation. | Pressure reclaimed disposable scratch and refused allocation when the only reclaimable copy required explicit cleanup. An explicit plan retired a verified duplicate. The canonical template fixture stayed intact under wrong-hash and forged-target controls. Retained junctions and originals inside managed scratch were rejected. |
| F-04 | `tools/storage.py` checks registry ownership before creating its internal lock. A sibling `AGIP-Storage.init.lock` serializes cold initialization. The initializer rechecks emptiness under that lock and validates the marker again under `registry.lock`. | Sentinel-only, foreign-marker and lock-only directories were rejected with their contents and directory write times intact. A newly inserted file blocked initialization when the initializer rechecked the directory. An empty directory initialized successfully, and the concurrent reservation test admitted one worker and retained the crashed worker's scratch. |

The six focused pre-fix test methods reproduced all four findings after the first trial exposed two fixture setup issues. The corrected candidate passed **20/20** storage tests on Windows with Python 3.13.12, including the six subprocess verdict cases across WP25 and WP32. `tools/test_storage.py` contains the counterexamples and opposing controls. The candidate used synthetic Git worktrees, live Windows process queries and NTFS junctions. The peer verifier changes affect finalization after the runtime verdict, so the writer exercised the real Python entry points with synthetic peer runs.

Section H remains applicable to the recorded legacy cleanup, canonical Godot templates, 5,646 retained files, 149 linked worktrees, cold imports, 609 GUT tests per run, Windows Player exports and representative native WP25 receipts. The prior findings document the failures on the earlier revision. Corrected behavior awaits independent re-review. The native and Web qualification gates still apply to their respective packages.

Each managed batch reserved 4 MiB on D: and 256 KiB on C:. The candidate run peaked at **50,768 sampled file allocation bytes** across its synthetic scratch and retained-copy fixtures on D:, excluding directory metadata. All three managed jobs closed as `deleted`. Scratch returned to its preexisting 31-byte marker. The four writer evidence files occupy **23,848 logical bytes** on D:, and the three job records and cleanup receipts occupy **7,509 logical bytes** on C:. Startup preflight after the tests reported 45,931,671,552 free bytes on D: and 11,923,705,856 free bytes on C:, with an empty status and cleanup plan.

| Evidence under `.qa-evidence/Storage-01/writer-targeted/` | SHA-256 |
|---|---|
| `baseline-negative.log` (first fixture trial) | `946bd08f2f5cdba4aed04a2af6676a41f4cd8f2d730ec0d1892ca750152fa1b9` |
| `baseline-confirmed.log` (six pre-fix tests) | `f3f1927f277591a61302a0eaf259660ebdd336c434acb6e510359b505278873a` |
| `candidate-suite.log` (20 passing tests) | `271e1653cbec588efccd8317e230de73828c9ac86a18bde413b555abd56bf721` |
| `candidate-storage.json` (124 storage samples) | `aef5aa9043528fddde82a620005bd18b77ae203be5c90709ffcc01bdeee60294` |

### Targeted independent re-review

Review the exact diff and run the storage suite from the correction or its documentation-only successor. Use a fresh reviewer evidence directory. Challenge the live Windows path match and owner PID check, both verifiers' failed-job state and caller exit codes, the pressure retry with a verified redundant copy, and initialization around a non-empty unowned registry. Record the independent disposition against the candidate SHA above.

```powershell
git diff 8c7aba47a96474bc65193c1c45e10db5e527cce7 1be5cc60e0da701deba45eeba2bd22edf4fb6fee
python -B tools/storage.py preflight startup
$reviewEvidence = '.qa-evidence/Storage-01/reviewer-targeted'
New-Item -ItemType Directory -Path $reviewEvidence -ErrorAction Stop
python -B tools/storage.py run batch --task 'Storage-01 targeted re-review' --role reviewer --output $reviewEvidence --bytes "$($PWD.Path)=4194304" --bytes "$($env:LOCALAPPDATA)=262144" -- python -B tools/test_storage.py -v 2>&1 | Tee-Object -FilePath (Join-Path $reviewEvidence 'storage-tests.log')
$LASTEXITCODE
python -B tools/storage.py status
```

<a id="storage-01-final-review"></a>

## J. Final targeted independent re-review and closure (Antigravity/Gemini, 2026-12-02)

- **Disposition:** **ACCEPTED / CLOSED** — `F-01` through `F-04` are resolved. Storage-01 is closed and its storage development hold is lifted on `dev`. The separate finish-first governance review hold introduced at `b1c9c545129c493133c5dd6860b9fe945bc2f386` remains untouched and outside this session's scope.
- **Reviewer:** Antigravity / Gemini (independent non-writing reviewer).
- **Audited revisions:** Previous reviewed revision `8c7aba47a96474bc65193c1c45e10db5e527cce7` → correction candidate `1be5cc60e0da701deba45eeba2bd22edf4fb6fee` → documentation handoff `af26fde9d83ffa3d332c7dc485cc5cf2b7024a59` (recorded on `dev` on top of unrelated governance commit `b1c9c545129c493133c5dd6860b9fe945bc2f386`, which did not modify Storage-01 code or records).
- **Reviewer evidence root:** `.qa-evidence/Storage-01/reviewer-targeted/` (`reviewer-targeted-evidence.sha256`, **4 files**, SHA-256 `bcdf52c4dd818bced181bf5fb5e9dae04be52be3e62f022a62e13a26958ea426`).

### 1. Diff integrity, writer evidence and reused Section H evidence

- **Scope integrity:** `git diff --stat 8c7aba47..1be5cc60` touches strictly 4 files (`tools/storage.py`, `tools/test_storage.py`, `tools/qualification/verify_wp25_native_passage.py`, `tools/qualification/verify_wp32_peers.py`), and `1be5cc60..af26fde9` touches only `docs/records/Storage-01.md`. Gameplay code (`src/`), tests (`tests/`), `addons/`, `project.godot`, `export_presets.cfg` and product specifications were not altered. `main` stayed at `3adf0e3d9fb55b7f2275015e564a55199fdc816f`, and all 149 linked worktrees (150 total worktree entries) remain registered and present.
- **Writer-targeted evidence hashes:** Independently re-hashed all 4 files under `.qa-evidence/Storage-01/writer-targeted/` (`baseline-negative.log`, `baseline-confirmed.log`, `candidate-suite.log`, `candidate-storage.json`); all 4/4 matched the SHA-256 digests recorded in Section I (`23,848` logical bytes total).
- **Reused Section H evidence:** Previously accepted independent verification of the legacy cleanup (450 canonical template copies, ~31.87 GB recovered), 5,646 retained evidence files across 6 manifests, 149 linked worktrees, cold SQLite imports, 609/609 GUT + failure probe, 319-resource Windows Player exports and isolated boot, and WP25 headless/rendered exact receipts (`29f7ac25...`) remains valid because `1be5cc60` does not alter export/import wrappers, legacy manifests or gameplay/peer runtimes.

### 2. Independent verification of `F-01` through `F-04`

- **Storage regression suite:** Executed `python -B tools/test_storage.py -v` inside managed reviewer batch `e2dfc6bafd2e460dbadbc856e3e7abf8` (`tools/storage.py run batch --role reviewer`, 4 MiB D: / 256 KiB C: reservation). Passed **20/20** tests in `12.373s` (`exit 0`), automatically retiring scratch to `deleted` (`status` returned `[]`, `.qa-evidence/AGIP-Scratch` held only the 31-byte `.agip-storage` marker).
- **Independent adversarial suite:** Executed `.qa-evidence/Storage-01/reviewer-targeted/targeted-adversarial.py` exclusively against isolated `TemporaryDirectory` fixtures inside managed reviewer batch `dff454197a324990bfa751bbab7b4e8c` (`exit 0`, automatically retired to `deleted`). All four targeted finding suites passed:

| Finding | Resolution status | Independent adversarial verification |
|---|---|---|
| `F-01` | **RESOLVED** | Matched all 6 literal special-character Windows path variants (spaces, `[brackets]`, `(parens)`, `$var`, single quotes; backslash, posix, uppercase posix, mixed lower, nested posix and conservative prefix) via `live_processes()` without regex/wildcard/variable expansion. Verified CLI `storage.py worktree-check` holds live forward-slash and mixed-nested references while excluding its own caller PID, CLI `storage.py recover` refuses both a live `owner_pid` and a live forward-slash scratch reference after owner exit, and mocked CIM failure propagates conservatively. |
| `F-02` | **RESOLVED** | Verified `verify_wp32_peers.py` two-arm partial failure (`sword` pass + `bow` fail) exits `1`, writes failing `receipt.json`, closes the job in `state: "failed"`, retains both arms' peer scratch and child `TEMP` diagnostics, and stays excluded from `cleanup-plan`. Verified `verify_wp25_native_passage.py --early-gateway --rendered` failing verdict exits `1` and retains host/guest profiles + `TEMP` in `state: "failed"`, `KeyboardInterrupt` holds scratch in `state: "interrupted"`, `--replay-return` failure exits `1` with zero storage jobs, and subsequent pressure retries preserve all failed/interrupted diagnostics. Audited all remaining `managed_job` callers in `tools/` with no further bypasses found. |
| `F-03` | **RESOLVED** | Verified mixed-retention pressure retry reclaims only closed `disposable` scratch while preserving closed `verified-redundant`, `required-evidence`, `archivable` and `failed` jobs, and refuses allocation when only `verified-redundant` remains. Verified a read-only (`S_IREAD`) NTFS-hardlinked canonical fixture under `Godot/export_templates/4.7.stable` retains unchanged `mtime_ns` and bytes through `close(..., auto=True)` (stays `complete`, not auto-deleted) and explicit `plan` + `execute`. Confirmed scratch-to-canonical hardlinks fail sealing, job-JSON `retained` paths rewritten into `AGIP-Scratch` are held by `verify_retained()`, and nested NTFS junctions inside `retained` are rejected as reparse points. |
| `F-04` | **RESOLVED** | Verified 9 unowned/hostile registry shapes (ordinary file, subdir-only, foreign marker, corrupt non-UTF8 marker, directory `.agip-storage`, lock-only, pre-existing sibling `AGIP-Storage.init.lock`, regular file at `AGIP-Storage`, and NTFS junction at `AGIP-Storage.init.lock`) are all rejected with zero mutation to directory contents, `mtime_ns` or parent directory. Verified 8 simultaneous Windows subprocesses racing cold initialization on both nonexistent and pre-existing empty `AGIP-Storage` directories all exit `0` with 8/8 serialized jobs created and retired. Verified a concurrent waiter encountering an empty half-written `.agip-storage` while `AGIP-Storage.init.lock` is held blocks cleanly and succeeds after ownership write completes, and a pre-existing owned registry does not create a spurious `AGIP-Storage.init.lock`. |

### 3. Reviewer harness scratch reconciliation and evidence hashes

Two initial reviewer runs of `targeted-adversarial.py` failed on test-harness script typos (`f1460703d5e0426ba6e851bdbbf4dff3` and `3ddc44add56b4629bb784355053fa4cd`) and were held in `failed` state with only empty `temp/` directories remaining after `TemporaryDirectory` cleanup. Their tracked closure lines below authorize live `storage.py recover` and cleanup reconciliation on the workstation registry:

Storage job closed f1460703d5e0426ba6e851bdbbf4dff3 complete
Storage job closed 3ddc44add56b4629bb784355053fa4cd complete

| Reviewer evidence under `.qa-evidence/Storage-01/reviewer-targeted/` | SHA-256 |
|---|---|
| `reviewer-targeted-evidence.sha256` (4 files) | `bcdf52c4dd818bced181bf5fb5e9dae04be52be3e62f022a62e13a26958ea426` |
| `storage-tests.log` (20/20 passing) | `4b61e53324bfec277d0e17412fca66326ff557d67520ca3526c3429b434acda6` |
| `targeted-adversarial.py` | `1d74af5bff904942cb31ee6c432cf3cee4747c0de87793bd45664efc695cab31` |
| `targeted-adversarial.json` | `94f1dda4d98ec4f9d2074633c240a37accd8c3c8118b9f29373ee30c2c71deaa` |
| `targeted-adversarial.log` | `2788c230c5f8333ffc873f28b7699fc26d40166b4b0772989335cab7d81837cf` |
