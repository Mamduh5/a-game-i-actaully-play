# Local QA evidence

Raw screenshots, logs, traces, receipts and export manifests live in `.qa-evidence/<change-id>/`.
Everything here except this file and `.gdignore` is ignored by Git. The tracked record
`docs/records/<change-id>.md` lists relative filenames, capture conditions and SHA-256 hashes
so a reviewer on this workstation can verify the files, and a reviewer elsewhere can request an
authorized transfer and check the hashes. The `.gdignore` file keeps Godot from importing evidence.

Use separate writer and reviewer directories. Write only retained observations to a
`<change-id>` directory. Place disposable build staging, extraction, profiles and
intermediate captures in the managed scratch assigned to the job. Supply explicit
log, JUnit and capture paths when their bytes support verification, including a
failure worth reproducing.

Protect evidence for current or paused work, pending review, unresolved findings,
qualification, acceptance and complete runs. Preserve original receipts and
fault-boundary captures, unique reproduction files and anything cited by a tracked
record. A closed package may use a lossless local archive after a successful
hash-verified retrieval. Record the original relative names, archive location,
hashes and retrieval steps before retiring redundant copies.

Reconcile disposable scratch at batch completion, worktree retirement and
handoff. Hold interrupted and unidentified artifacts for review. [Storage guide](../docs/DEVELOPMENT_STORAGE.md) · [QAS evidence requirements](../docs/QAS.md#qas-layers)
