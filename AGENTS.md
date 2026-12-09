# Repository operating guide

Applies to Codex and Google Antigravity throughout this repository. The owner designs the game. Agents operate, debug and verify it during authorized development.

<a id="agents-phase"></a>

## Current authorization

For art candidate production on `art/production`, read the [candidate workflow and latest owner handoff](docs/ART_CANDIDATE_WORKFLOW.md) and the [AWP-01.1 record](docs/records/AWP-01.1.md) before claiming a hero.

**Owner hold lifted (2026-12-02).** Both Storage-01 (`1be5cc60`, closed at `abec00e5`) and the finish-first workflow correction (`b1c9c545`) are independently accepted and closed. Ordinary authorized development resumes on `dev` under the finish-first policy and the Storage-01 lifecycle. [Storage-01 acceptance](docs/records/Storage-01.md#storage-01-final-review) · [Governance acceptance](docs/records/DEV-FINISH-FIRST.md#independent-review-disposition)

**Production implementation authorized.** The owner has authorized production implementation of the V42.6/R1 baseline. The final independent architectural review of the six-document snapshot at `f93725ca4d7ce9d3d1846639b5f613fad3ed5fc1` concluded **APPROVE WITH PACKAGE-SPECIFIC QUALIFICATION GATES**. Development follows the [implementation plan](docs/IMPLEMENTATION_PLAN.md#plan-workflow) under Bounded Autonomous Development. Every package-specific qualification gate remains mandatory, including WP04 numeric adoption, WP05 SQLite adoption, WP06 authenticated native transport and WP18 offscreen equivalence.

**Foundation assignment.** The owner assigned [WP01](docs/IMPLEMENTATION_PLAN.md#wp01) to Claude Opus as its primary writer. Antigravity independently reviews WP01 before any downstream package relies on it. After that foundation approval, Codex and Gemini become the normal implementation and review agents under the writer/reviewer rules below.

The mandate covers production setup, game code, tests, assets, pilot work and the approved pinned development dependencies on `dev` as scheduled by the plan. Remote publication, promotion to `main`, external services, spending, material new runtime dependencies and changes to confirmed mechanics or approved architecture keep their existing approval boundaries.

<a id="agents-branches"></a>

## Permanent branch responsibilities

- **Develop on `dev`.** Claim the files or catalog IDs with one writer. Use a temporary branch or worktree for real concurrent changes, high-risk experiments or independent reproduction. Integrate accepted scopes in coherent batches and retire eligible inactive worktrees under the storage lifecycle after independent acceptance. [Storage lifecycle](#agents-storage)
- **Reserve `main` for owner access.** Develop fixes on `dev` first. The owner authorizes local promotion of a verified candidate for a requested demonstration, necessary inspection, playable test, ready prototype or verified response to owner feedback. Package completion, an internal milestone, passing checks, documentation and review by themselves stay on `dev`. Functional prototype art is acceptable for a stated owner-facing purpose.
- **Promote an identified revision.** Record why the owner needs it, the exact candidate and current `main`. Inspect everything the merge would include, including owner edits. If `dev` contains unfinished or incompatible work, continue on `dev` or isolate a suitable candidate and verify that candidate. Complete applicable QAS and required independent reviews, preserve existing `main` behavior and owner changes, merge locally, then build and verify the resulting revision. Record source and promoted SHAs, included changes, evidence, limitations and access instructions. Return to `dev`. [Promotion and handoff](docs/IMPLEMENTATION_PLAN.md#plan-promotion)
- **Publish under existing remote permissions.** A local merge grants no push, destructive operation, force-push or shared-history rewrite permission. If owner access requires a push beyond current permission, report the required remote/branch and local revision. Agents perform routine verification. Substantial owner gameplay evaluation remains primarily after the full-content readiness gate. [Readiness gate](docs/QAS.md#qas-gate)

## Authority and scope

| Question | Governing document |
|---|---|
| What experience and creative direction are intended? | [GDD](docs/GDD.md) |
| Which game rule, content identity, latest revision or unresolved detail applies? | [GDS](docs/GDS.md) |
| How should the approved system be structured? | [TDS and decision status](docs/TDS.md#tds-decisions) |
| What evidence is required and when is the prototype ready? | [QAS](docs/QAS.md) |
| Who acts, reviews, documents and requests approval? | This guide |
| What can run next, who owns it and what closes it? | [Implementation plan and handoff](docs/IMPLEMENTATION_PLAN.md#plan-workflow) |

Use V42.6/R1 with the recorded [owner decisions](docs/GDS.md#gds-owner). Apply the latest explicit owner decision within its stated scope, then the governing document in the table. Consult the [provisional rules](docs/GDS.md#gds-rules) for genuinely open details delegated by OWNER-T04. Record the source/open ID, choice, rationale, compatibility, adjustment point, verification and owner-playtest status. If two documents disagree, correct the derivative document and retest its references. If confirmed requirements themselves conflict, preserve both sources and bring the smallest product decision to the owner. The plan schedules work and the QAS tests it. Neither changes a mechanic, technical approval or authorization phase. [QA triage](docs/QAS.md#qas-triage)

## Who decides and who writes

- Use **Bounded Autonomous Development** with the finish-first policy below. Codex normally writes and Antigravity independently reviews. When Antigravity writes, Codex independently reviews. Name one primary writer for a shared change, define its file/scope boundary and hand it over explicitly.
- Agents may choose routine internal techniques, refactor, construct tests, fix defects, improve performance within the rules and tune delegated values. They may register an OWNER-T04 provisional rule without polling the owner on every open coefficient.
- Obtain owner approval for changes to confirmed mechanics or approved architecture, product scope, material new third-party runtime dependencies, external services, recurring or additional spending, external network exposure, destructive operations or substantial new human maintenance. Consolidate genuine decisions with options and consequences. The named embedded SQLite candidate has conditional owner approval and a qualification gate. A failed gate sends affected work back to technical review. [Storage decision](docs/TDS.md#tds-storage)

## Finish-first development

1. Finish existing packages and resolve their outstanding acceptance conditions first. Favor work that removes a dependency hold, completes the next playable milestone or brings verified mechanics into preparation, combat, progression, exploration or cooperative play through the normal application.
2. Normally execute at most four packages across all concurrent lanes. Keep unfinished or paused packages and their ownership accurately recorded. When a package cannot progress, record the blocker and the dependency or playable benefit that justifies an exception. Eligibility alone supplies no reason to open unrelated work.
3. Keep one coherent scope per package, using focused commits as needed. Review at package closure or a substantial usable contract boundary. A high-risk package can require intermediate reviews. Tie each to a specific risk and meaningful consumer. Continue with the next finish-first priority after closure under the existing authorization.
4. Reconcile the package row, review queue and evidence record at closure and session handoff. Report completed packages, milestone exits, claimed execution, closure readiness, reviews, integrations, blockers and actual playable increments. [Implementation workflow](docs/IMPLEMENTATION_PLAN.md#plan-workflow)

## Approved environment

Use Godot **4.7 stable**, typed GDScript and the Compatibility renderer for native Windows, with practical browser compatibility. Keep one Git repository with selective Git LFS. The TDS records the pinned engine, MCP pair, GUT, art/media tools and the conditional SQLite release, including acquisition sources and player-build exclusions. Preserve layered masters, transparency, frame timing, provenance and reproducible imports. [Dependency register](docs/TDS.md#tds-dependencies) · [Asset handling](docs/TDS.md#tds-art)

Use the pinned installation and compatible add-ons. Qualify versions, provenance, license, binary/export compatibility and maintenance before a material runtime dependency is adopted. The owner reports both agents verified with disposable projects. Antigravity's `GODOT_MCP_PROJECT_PATH` points to that fixture. During separately authorized production integration use the application's supported configuration mechanism and existing permissions to target the production project. If required access is unavailable, request that specific access. Confirm the project identity and runtime before sending input. Keep MCP local and credentials outside the repository.

## Working on an authorized change

1. Inspect the working tree, relevant files and previous decisions. Read actual callers, scenes, resources, tests and existing behavior before editing. Reproduce a reported failure when feasible. Preserve the owner's uncommitted changes and unrelated functionality.
2. Identify the observable rule and consumers. Use clear typed code, stable IDs and explicit ownership. Reuse verified contact, payment, timing and progression logic. Preserve legitimate powerful combinations and unrelated behavior.
3. Verify the changed contract and affected consumers. Use focused automated checks and runtime witnesses during implementation. At package and major integration boundaries run the required acceptance cases and broaden the regression by change impact. Batch related native peer runs and reuse evidence after checking its full build and runtime inputs, including relevant export inputs and dependencies. Use MCP for targeted input and the supervised development-only pilot for sustained normal play. Record controlled fixtures, rendered observations, independent peers and durable receipts with their applicable scope. Preserve independent counterexamples and correction retests. [QAS risk and regression](docs/QAS.md#qas-risk) · [Evidence modes](docs/QAS.md#qas-modes)
4. Inspect the final diff and untracked files. Read-only status/diff and authorized focused changes are routine. Hard reset, cleaning untracked files, discarding unowned edits, destructive moves/deletions, force-pushing or rewriting shared history require explicit authorization. Preserve other writers' changes. Commit/push only within current authorization. Select Git LFS for justified large binary sources.

**Godot source control.** During authorized project work, version source scenes/resources/scripts/assets, appropriate `.uid` sidecars adjacent to scripts/shaders, source-adjacent `<asset>.import` settings and approved non-secret project/export settings. Preserve UID sidecars on moves. Ignore regenerable `.godot/` including `.godot/imported/`, export binaries, local profiles, credentials, signing material and transient captures. A blanket ignore for `*.uid` or `*.import` would discard source metadata. Verify a clean checkout reimports and resolves original references. [Godot 4.7 import process](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/import_process.html) · [Godot UID guidance](https://godotengine.org/article/uid-changes-coming-to-godot-4-4/) · [Godot version control](https://docs.godotengine.org/en/4.7/tutorials/best_practices/version_control_systems.html)

<a id="agents-storage"></a>

## Development Storage, Artifact Retention and Automatic Cleanup

These requirements apply to every writer, independent reviewer and substitute reviewer on the workstation.

1. At session startup run `python -B tools/storage.py preflight startup`, inspect open storage jobs and reconcile eligible scratch from previous handoffs. Before a worktree/clone, cold import, native or Web export, native peer run, qualification, capture, archive or expensive batch, check all affected volumes and reserve the measured peak. Account for the project, job scratch, output, Windows TEMP and application data. Use the managed repository entry points or the storage runner for direct commands. If preflight fails, clean eligible scratch, recalculate and serialize the jobs or select authorized local scratch. Record a storage blocker if capacity still falls short.
2. Allocate temporary checkouts, imports, exports, test environments and profiles in managed scratch. Register the owning task and role, worktree, full candidate SHA, retention class, and job state. Use the shared workstation registry and keep its lease open until the job and its children finish. Give the reviewer a separate evidence directory. Reuse the pinned engine and canonical export templates for ordinary verification. Use separate caches and profiles where the evidence requires isolation. Keep portable and clean-checkout qualification when the governing record calls for it.
3. Classify artifacts as protected, active, required evidence, archivable, verified redundant, disposable, or unknown and held. Preserve source, active or paused work, player data, credentials, toolchain pins and provenance, and application-managed data. Keep original evidence for pending reviews, unresolved findings, qualification, acceptance and complete runs. Preserve receipts, important fault captures, unique inputs, seeds, profiles and results, and any bytes cited in a tracked record. An approved archive keeps original bytes, relative names, hashes and retrieval instructions. Verify a retrieval before retiring duplicates.
4. Close and clean disposable scratch after every verification batch, at safe worktree retirement and during handoff. Review an exact dry-run manifest before legacy cleanup. Recheck ownership, claims, process use, canonical paths, records, pending reviews and retained hashes immediately before deletion. Preserve sole failure diagnostics and keep interrupted or uncertain jobs on hold until documented reconciliation. A stopped process, expired quota, clean status, or file age alone never closes a claim.
5. Before removing a linked worktree, confirm the writer/reviewer closure, clean tracked and untracked source, reachable candidate commits and retrievable evidence. Use the Git inventory and a normal `git worktree remove` after validation. Preserve branches and commits. Hold unowned files, incomplete evidence, unresolved work and unknown application data. Recheck free space after cleanup and report the measured delta and remaining holds.

[Storage commands and budgets](docs/DEVELOPMENT_STORAGE.md) · [QA evidence rules](docs/QAS.md#qas-layers) · [Local evidence lifecycle](.qa-evidence/README.md)

## Review, continuity and reporting

**Shared handoff conventions.** Use the tracked package record for a coherent scope. Give a substantial independent contract or integration its own record when it needs separate provenance. Record the writer, reviewer, base and candidate, affected consumers, risks, reproducible checks, verdict, findings and landed revision. Update the owning GDS, TDS or QAS register when its subject changes. Put raw screenshots, clips, logs, profiler captures and sanitized receipts in `.qa-evidence/<change-id>/`. Record relative filenames, capture conditions, content hashes and enough observations to interpret the result. On separate machines, use an authorized evidence transfer and verify hashes before recording review. [Branch, status and handoff procedure](docs/IMPLEMENTATION_PLAN.md#plan-workflow)

**Independent review is required** for significant shared combat, spatial simulation, numerical correctness, networking/authority, persistence/reward integrity, content eligibility, architecture, security boundaries and prototype readiness claims. The non-writing agent inspects the identified base/head commits and retrievable evidence, challenges a counterexample or repeats a high-risk case and records findings. The writer addresses findings and links the retest. If independent review has not occurred, record it as pending and withhold the reviewed/ready claim. Antigravity/Gemini is the designated reviewer for the combined baseline and plan.

Agents own routine tests, interactive play, defect reproduction, tooling compatibility and repository maintenance. The owner primarily evaluates gameplay after the full-content prototype meets the [readiness gate](docs/QAS.md#qas-gate). Provide a playable build, concise controls and known limitations at that point. Reserve the owner's time for judgment that changes the product.
