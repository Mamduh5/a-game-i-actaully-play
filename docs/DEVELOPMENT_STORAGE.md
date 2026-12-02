# Development storage on Windows

Use the workstation's Python 3.11 or later and Windows PowerShell. The registry uses the standard library and the existing local Git and Godot tools. The [repository storage policy](../AGENTS.md#agents-storage) applies to writers and both kinds of independent reviewers.

## Startup and planning

```powershell
python -B tools/storage.py preflight startup
python -B tools/storage.py status
python -B tools/storage.py cleanup-plan --output .qa-evidence/<change-id>/scratch-plan.json
python -B tools/storage_inventory.py --allocated --output .qa-evidence/<change-id>/storage-inventory.json
```

Preflight reports capacity, current free bytes, protected space, outstanding reservations, peak job demand and the remaining margin for each affected volume. A near-reserve flag indicates limited margin for the requested workload. The inventory recognizes registered worktrees and shared Git and LFS storage. Add `--root 'category=absolute path'` for other local folders. Use `--only-roots` for a specific footprint measurement. Inventory rows hold unclassified artifacts for inspection. Allocated bytes summarize observed file allocations and exclude directory and NTFS metadata overhead.

The shared registry lives in the Windows Local AppData known folder under `AGIP-Storage`. Keep that registry shared across roles, worktrees and both volumes. `AGIP_STORAGE_HOME` is available for isolated tests. Scratch defaults to the primary working checkout's `.qa-evidence/AGIP-Scratch`. Set `AGIP_SCRATCH_ROOT` in the task's process environment to use a dedicated `AGIP-Scratch` directory on another authorized local volume. A new or empty directory is initialized with an ownership marker. Paths inside a checkout must be under its `.qa-evidence`. The runner sets only the job's child TEMP and TMP and preserves the existing profile environment unless a verifier supplies its own.

## Reserve the peak before starting

Use `tools/import_project.ps1`, `tools/run_gut.ps1` and `tools/export_project.ps1` for the pinned Godot workflows. They reserve storage, preserve explicit caller output files and close their temporary directories after successful runs. Import keeps the two-step SQLite bootstrap. Export consumes the pinned templates visible to the engine. Use the ordinary installed engine and templates for routine exports and isolate runtime profiles after export. For an isolated export, stage only the exact required template files when the prior qualification permits that setup. Keep the portable editor matrix and its provenance wherever that boundary is under test.

```powershell
$env:AGIP_STORAGE_TASK = 'WP25 example'
$env:AGIP_STORAGE_ROLE = 'reviewer'
powershell -NoProfile -File tools/import_project.ps1 -LogDirectory .qa-evidence/<change-id>/reviewer/import
powershell -NoProfile -File tools/run_gut.ps1 -JUnit .qa-evidence/<change-id>/reviewer/gut.xml -Log .qa-evidence/<change-id>/reviewer/gut.log
powershell -NoProfile -File tools/export_project.ps1 -Destination build/qa/Player.exe -Log .qa-evidence/<change-id>/reviewer/export.log
```

For exact Git archives and executable-only reproductions set `AGIP_CANDIDATE_COMMIT` to the full source SHA when the engine project has no Git HEAD or the native binary came from a different candidate. Review `status` and the receipt before handoff. Failed runs retain sole diagnostics and explicit evidence. The storage record preserves a run's job ID, task, role, worktree, candidate, state and reservations.

Use the shared runner for direct worktree/clone operations, existing standalone verifiers without an integrated reservation and jobs that generate recordings, traces or archives. Set `--project` to the project or source repository and `--output` to the planned destination. The child receives `AGIP_JOB_SCRATCH` for its ephemeral intermediates. Write caller evidence to its own explicit output. For playback or profiling commands that write into multiple paths, reserve every additional volume and estimate it with `--bytes 'PATH=COUNT'`.

```powershell
python -B tools/storage.py run worktree --task WP-review --role reviewer --output D:/authorized/checkout -- git worktree add --detach D:/authorized/checkout <candidate-sha>
python -B tools/storage.py run native-peers --task WP-review --role reviewer --output .qa-evidence/<change-id>/reviewer -- python -B tools/qualification/<standalone-verifier>.py <exe> <fresh-evidence-dir>
python -B tools/storage.py run capture --task WP-capture --bytes 'D:/authorized/capture=268435456' -- <recorder-command>
```

The workload profiles reflect the workstation's observed source archives, Godot imports, exports and verification output. The defaults reserve 3 GiB on C:, 2 GiB on D: and 1 GiB on other local volumes. Set the per-process JSON map `AGIP_STORAGE_RESERVES` to override the protected floor for an authorized workload. Protected reserves are a floor alongside the modeled peak. Archive, capture and generic batch operations need explicit estimates. Increase them for extra export variants, separately staged raw or compressed data, long traces or portable templates. A full installed template bundle measured about 1.86 GB on this machine.

The registry subtracts the outstanding peak of every active, paused or interrupted reservation from current free space. The allocation retry rechecks eligible scratch under the registry lock and calculates the remaining margin again. If necessary serialize the jobs or choose authorized scratch. A failed preflight stops the operation before allocation. The model uses measured estimates and is a cooperative guard for participating jobs. Other processes' allocations still affect measured free bytes.

## Handoff and retirement

For a long-running manual job use `storage.py begin` with its owner process ID, a full task and role, and the applicable workload and project/output paths. Keep the returned lease in the owning process. Finish with `storage.py finish <id> complete --lease <lease> --auto` once all children are finished and evidence is retained. Use `paused`, `failed` or `interrupted` to hold the scratch. Successful disposable scratch records are sealed, planned and revalidated before removal. Application data, worktrees, ordinary output paths and legacy folders remain outside automatic cleanup.

Review a saved cleanup plan before using `python -B tools/storage.py cleanup <plan.json>`. A changed identity, changed retained hash, reparse point, shared file, open lease or uncertain path holds the affected artifact. Partial cleanup can be planned again against the original seal. To reconcile a held job after a crash, inspect the writer/reviewer claim, verify that all children are stopped and preserve required diagnostics. Record the exact closure line `Storage job closed <id> <complete-or-failed>` in committed `docs/records/` and use `storage.py recover <id> --record <path> --outcome <complete-or-failed>`. Plan cleanup again once the recovered job is complete. Preserve paused and unresolved work.

Record temporary worktrees with writer and reviewer, exact base/head, expected paths, evidence location and intended retirement. Cache and export cleanup may occur independently of checkout retirement when the artifacts are verified. For a closed linked worktree use `storage.py worktree-check <path> --record <closure.md>`. The committed record must include `Storage worktree closed <head> <resolved-path>` after checking live editor/session use, pending reviews, evidence and reachable commits. Recheck immediately before normal `git worktree remove`. Untracked, changed or ignored content requires classification. Branches and candidate refs remain available for review.

## Archive closed evidence

Preserve original relative filenames and bytes, the recorded SHA-256 identities and a tested retrieval path. Use a dedicated local archive destination that the owner authorized.

```powershell
python -B tools/storage_archive.py create <evidence-dir> <new-archive.zip> <new-manifest.json>
python -B tools/storage_archive.py verify <archive.zip> <manifest.json> --restore <new-retrieval-dir>
```

Record the archive and manifest hashes, its local location and the verified retrieval in the owning change record. The tool validates bounded member sizes, the exact member set and SHA-256, then checks retrieved files again. Keep the underlying evidence available. Apply the same retention checks before deleting any verified original or redundant copy. [QA retention and evidence](../.qa-evidence/README.md)
