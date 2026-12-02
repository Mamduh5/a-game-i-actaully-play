# Storage-01 Development storage remediation

**Writer verification complete. Independent review required.** Codex owns this infrastructure change. Antigravity/Gemini is the independent reviewer. The owner suspended ordinary gameplay implementation through independent acceptance of this change. Work stayed on local `dev`, starting at `251011e9b7a4b13fa6a93daf1b86b822ae138aa1`. The [operating policy](../../AGENTS.md#agents-storage) and [storage guide](../DEVELOPMENT_STORAGE.md) apply to all agents.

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
