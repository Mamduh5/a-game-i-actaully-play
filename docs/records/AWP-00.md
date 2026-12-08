# AWP-00 — Art Production Foundation — Awaiting Owner Tool and Workflow Review

**Owner handoff.** Launch [Art-Studio.ps1](../../Art-Studio.ps1) from the persistent local `art/production` checkout. The [operating guide](../ART_STUDIO.md) gives the exact workstation command, controls, evidence commands and manifest format. The next owner decision is whether this tool and workflow are suitable for the first hero batch. [Roadmap](../ART_PRODUCTION.md) · [Art bible](../ART_BIBLE.md) · [Review protocol](../ART_REVIEW.md)

### Baseline reconciliation

| Revision | Disposition and integration decision |
|---|---|
| `50465c6aacbe9eff9cf8017f7d278ea49eef0579` | Common ancestor of current dev and STYLE-01B. INT-02 added the Kite Weir solo bridge and local visible combat projections. |
| `2240a01ae88b83bd64f9727a630093bfb2941227` | Latest technically accepted, landed gameplay integration R209. Production composition source `4f1adbb980cde36f039e374ff9a4857f94f1a250`. [R209 evidence](DEV-INTEGRATION-R209.md) |
| `eae99c8ff4171550733042cc8f1d618cc664c437` | Dedicated branch base and local dev tip at reconciliation. Its complete tree outside `docs/` matches R209. Later review and claim records include pending WP24 recovery and WP27 reinforcement work on other branches. [Independent dispositions](REVIEW-2026-12-08-antigravity.md) |
| `8bedc6657b85adafe9c2138f8d171dbc90662b98` | INT-02 reviewed runtime, used as the historical problem specimen. No gameplay history was merged wholesale. |
| `d6bffd56e1ffed7344a25a744381e4267214b137` | Final technically reviewed STYLE-01B runtime. The evidence and retirement tip is `9222a3afcad2f9f83943612f84f8543bde503df4`. Owner selected the direction in the AWP-00 brief. |
| `e2efe138b0b4455c92726e5a9a1609fc7a02e640` | Reconciled gameplay, Studio and benchmark implementation. `f8888cc16c98b2ed0e3d296b1c37a2382a1faed5` adds content-bound evidence and court-control spacing. |

The 325 paths changed on dev since the common ancestor include 73 under `src/`. Current gameplay retains the landed co-op room, recipient movement and disclosed terrain, shared rewards and settlement, solo replay, expanded combat/power interactions, Wildborn behavior, world scaling and Collapse HUD. Independently reviewed side-lane candidates awaiting integration retain their package ownership. The main authoring checkout remains on `art/art-04g`. The managed AWP checkout is `.qa-evidence/AWP-00/checkout` relative to that primary checkout. Retain both source and evidence through owner review.

### Presentation integration

Imported the selected illustrated court, shaders, editable figure and pose masters, diagnostic rendering base, local pilot, test driver and required terrain geometry at their stable Godot paths. Used the actual `StarterEncounter`, `WorldActivity`, `PlayerInputRouter`, `RunIntent` and production catalog/weapon/ability logic. The selected court supplies its own materials. Omitted the unused historical INT-02 raster set, earlier regional masters and alternative style branches. The two earlier illustrated figure revisions use one shared identical pose master and retain their own source revisions.

Ported the local combat contact and impact data onto the newer dev close/publish path. The solo court opts into illustrated feedback. Ordinary callers retain the existing reward, barrier-total and tick order. Threat lookup uses dev's actor-aware API, including its existing quill warnings. Current life, realm, sight, closed tick and host-opening fences govern local residue. The existing enemy-rule factory is exposed by name for fixture placement. The normal main scene, Player preset, wire codec and save schema retain their dev inputs. [View integration](../../src/run/starter_encounter.gd) · [Court setup](../../dev/fixtures/kite_weir/trial.gd)

Existing tooling reused includes the storage runner, SQLite-aware cold import, GUT, Windows export and PCK inspector, the normal input pilot, actual gameplay capture driver, FFmpeg and FFprobe. The older standalone STYLE-01B export override, legacy application identity and unrelated experiments stay in their original revisions. The WP15 fixture remains the source for its separate sprite-pivot, editable-master, swap and audio checks. [WP15](WP15.md)

### Review and evidence

The historical artistic qualification is complete for rendered stills and sampled motion. Its six findings and coverage limits are recorded separately. [Sealed result and source key](AWP-00-art-qualification.md)

The runtime evidence directory is `.qa-evidence/AWP-00/` in the primary checkout. Use the [Studio comparison](../../../writer/owner-studio/comparison.png), [closed combat verification](../../../writer/exact-gameplay/benchmark-verify.json), [court recording](../../../writer/court-movie/combat-movie.mp4) and [Player manifest](../../../writer/final-player/player-manifest.txt) to inspect the integrated path. Subsequent verification and final reviewer disposition are recorded below.

### Boundaries

The Studio is a native Windows development tool. The benchmark exercises three heroes, three weapons, three rune families and Watchers in a bounded physical court. The bridge and upper shelves are scenery beyond the combat bounds. Inspection clips can set pose inputs directly. Live gameplay verifies only actions actually accepted by the authority. The historical R209 clock is a functionally landed production asset. Final category artwork, full content, co-op artistic acceptance, continuous-speed artistic review and other GPU/Web performance remain future gates. AWP-01 is planned.

### Final technical verdict and measured evidence

**Antigravity/Gemini APPROVE** on final runtime `90df9a90ca4e1527b0cbc0719a0d879857b624d0`, following three initial blocking findings. The reviewer inspected source and independently checked the distinct figure hashes. The writer performed native Godot verification. [Original findings](../../../technical-review/correction-request.md) · [Final independent disposition](../../../technical-review/disposition.md)

| Check | Result and evidence |
|---|---|
| Studio workflow | 28/28 native checks. Three source revisions, non-empty rendered panels, independent/synchronized timeline, stable same-millisecond ordering, early/actual hit frames, clock back/replay/wrap, changed-art rejection and selection isolation passed. A fresh process replayed the saved comparison as a byte-identical PNG. [Final comparison](../../../writer/owner-studio/comparison.png) · [Acceptance receipt](../../../writer/owner-studio/verify.json) · [Recorded comparison](../../../writer/studio-movie/movie.mp4) |
| Gameplay | All 63 loadouts assembled and stepped. All 24 checks passed. The two 240-tick traces matched SHA-256 `0fc46712094d7563c97379b52a42e4364d32b539e6cc9897acaf3aac6bbdb1ac`, with 24 damage outcomes. The sight-blocked tick-63 lethal hit cleared hidden impact and corpse visuals. [Receipt](../../../writer/exact-gameplay/benchmark-verify.json) |
| Regression | 842/842 GUT in 83 scripts, 50,959 assertions. A run overlapping native export and recording failed the solo discovery fixture at line 273. The serialized rerun passed the full suite. The failure's cause was not established. Production and unit-test inputs are identical on the final revision. [Failed run](../../../writer/exact-gut.xml) · [Passing rerun](../../../writer/serialized-gut.xml) |
| Player boundary | Pinned cold import succeeded. Final Windows Player boot returned 0 and contained 373 files, with the main scene present and all Studio, court, candidate, test and editor-plugin files excluded. The audit JSON's `entries` counts the manifest header as well as the 373 paths. [Cold import](../../../writer/exact-import/import.log) · [Final pack manifest](../../../writer/final-player/player-manifest.txt) · [Final boot](../../../writer/final-player/boot.log) |
| Motion and visual fidelity | Reconciled benchmark MP4, 1280×720, 30 FPS, 1,281 frames, 42.70 seconds. Its SHA-256 is byte-identical to the independently reviewed STYLE-01B owner recording. Recorded on integration `e2efe138`; subsequent court changes reposition only its controls. Final court and diagnostic stills capture the same closed tick and actual environment. Side-by-side MP4 has 121 frames including engine startup, with 120 sampled presentation frames. Both clips decoded completely. [Court movie](../../../writer/court-movie/combat-movie.mp4) · [Final court](../../../writer/owner-studio/combat-court.png) · [Diagnostics](../../../writer/owner-studio/combat-diagnostics.png) |
| Performance | Intel UHD 620 / i7-8650U, six Watchers, night, VSync off, 1280×720 window. Full 1920×1080 internal measured median **18.28 ms**, p95 **31.57 ms**, peak 151 draw calls. Reduced 1440×810 measured **12.61 / 23.89 ms**, peak 92. Each arm closed 1,200 ticks with 73 damage events. Both p95s exceed 16.67 ms. [Timing](../../../writer/final-timing/benchmark-timing.json) |

The [verified evidence index](../../../evidence.sha256) covers 91 files, including the blind brief, original review reports, sampled frames, recordings, native receipts, failed regressions and their retests. Its SHA-256 is `f930938724728964af5ab2ceafc792e381e83b54ef804a0f5fa96103835e6bb4`.

### Storage handoff

Retain the writer checkout, original evidence, historic references and review transcripts. The technical reviewer finished at the reachable final runtime. Its only ignored path was the regenerable Godot cache. The six reconciled failed jobs had no live owner PID and contained either zero files or shader cache only. Preserve the actual outcomes in the cited logs. The first blind-packet attempt lacked Pillow, the first reviewer-frame command failed on quoting, the first Studio run rejected a nonconstant direction initializer, and two subsequent runs stopped on isolated-journal path matching. GUT's failed XML remains available. After correction, all six disposable scratch leases can close. The separate ART-04B active lease remains held.

Storage job closed 0dbc5cd9603346148d713d6b166298b5 complete
Storage job closed d972af1929f84d7d848fd620a9b4d62b complete
Storage job closed 91598981b0ae4ee89383730b6900a77c complete
Storage job closed 7099e65a04b24ffc94b33967369d6543 complete
Storage job closed 404eb5cbff264affb7c5d7ae547efd62 complete
Storage job closed f94243a765884562b576803d6625fc05 complete

Storage worktree closed 90df9a90ca4e1527b0cbc0719a0d879857b624d0 D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\AWP-00\technical-review\checkout

The six-entry manifest retired 1,101,802 logical scratch bytes. The detached reviewer passed the final reachability, clean-source, process and lease gate and was removed normally. The writer checkout remains available for owner review. Observed free space on D: rose by 51,228,672 bytes across storage closeout, ending at 23,057,653,760 bytes. ART-04B was the only remaining open lease. [Dry-run manifest](../../../storage-plan.json) · [Cleanup receipts](../../../storage-cleanup.json) · [Final worktree gate](../../../technical-review/worktree-final-gate.json) · [Measured space](../../../storage-closeout.json)
