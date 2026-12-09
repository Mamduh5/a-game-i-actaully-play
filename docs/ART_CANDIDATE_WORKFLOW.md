# Producing and reviewing a hero candidate

**Undying silhouette exploration, 2026-12-09.** For the fresh fifteen-version H01 study, use **Explorations → The Undying · Silhouette exploration** in Art Studio. The owner selection checkpoint and the source, comparison and review receipts are in the [AWP-01.1H01-S record](records/AWP-01.1H01-S.md).

**Current handoff, 2026-12-09.** The owner stopped AWP-01.1 after The Undying and deferred The Acrobat. H01 has three unselected replacement candidates available for comparison. The original three are owner-rejected. H02 and H03 have historical Studio references only. Wait for a new owner instruction before beginning either hero. A later agent can launch and reproduce H01 with the steps below. The [package record](records/AWP-01.1.md) contains the exact revisions, original findings, performance results and remaining limitations.

### Find the reviewed checkout

On the owner workstation, open PowerShell in the managed art checkout. Its `.git` file refers to the same repository as the normal project. Other worktrees contain different art experiments. Use the full revision in the package record to locate the reviewed work even if the branch has advanced.

```powershell
Set-Location 'D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\AWP-00\checkout'
git branch --show-current
git status --short --branch
git worktree list
python -B tools/storage.py preflight startup
.\Art-Studio.ps1
```

The expected branch is `art/production`. The reviewed H01 integration is `e0fae8887627465c01b1c6ef73277c6b97b63552`. The ordinary Player and the Studio have different entry points. In the Studio, open **The Undying**, compare the three paintings at 60, 75 and 90 px, then choose **Walk**, **Travel circle**, **Reverse travel circle**, **Transitions**, **Repeat attack** and **Cross-step attack**. Select a single target slot before **Open combat court**. The journal records the exact revisions. Technical fixtures use their own journal. [Studio controls](ART_STUDIO.md)

### Make three designs worth choosing between

1. Read the owner's latest decision, the hero's GDS entry, its accepted identity study and the STYLE-01B art bible. Write down the features that identify the hero in motion. Choose three different silhouettes, material constructions, attitudes and movement rhythms that express the same fantasy. For H01 the owner explicitly freed costume, anatomy and hairstyle. A later authorized Leaf Spring study would retain its pale wedge plate, open torso, forked arms and recurved springs. A Living Shadow study would retain its bodiless hooked folds, negative spaces and independent weapon manipulation.
2. Give each cut its own brief and editable source directory. For H01, the three initial ImageGen requests used text alone, one transparent full figure per request. The briefs specified a particular posture, sign of regenerated tissue, dominant shape, material, palette and camera. Each painting then became the visual reference for its **own** motion sheets. When the service supplies a result, retain the original bytes and identify its cut and requested sheet before retrying missing work. [Graft Regent brief](../dev/art_studio/candidates/perfect_vessel/graft/source/brief.txt) · [Second Guest brief](../dev/art_studio/candidates/perfect_vessel/molt/source/brief.txt) · [Nacre Anchorite brief](../dev/art_studio/candidates/perfect_vessel/nacre/source/brief.txt)
3. Mount the paintings in the existing Studio as soon as there is a real choice to see. Compare full figures and matched gameplay-height silhouettes. Invite an independent reviewer to explain what distinguishes each character and what becomes ambiguous at 60 px. Let the owner interrupt or reject any cut at any stage. Preserve its final source, review record and rejection in history. Continue routine decisions autonomously within the current authorization.

### Build a representative native motion proof

For each candidate, establish eight headings against the gameplay camera. Verify anatomy, costume and handedness from both sides, in front and behind. Produce an actual stride and a delivery with functioning equipment early enough to expose construction problems. Alternate the support leg, compress the weight-bearing side, allow the free foot to clear the ground and give the secondary mass its own follow-through. Use the candidate's appropriate technique. The H01 painted approach used eight independent twelve-drawing cycles; a mechanical hero can use authored joint poses if the rendered articulation proves the same qualities.

For a reproducible painted sheet, keep the pose order explicit in the brief. For example, ask for one character, one heading, four columns by three rows, twelve distinct successive poses, a consistent ground plane and transparent gutters. Feed the specific cut's directional guide. Retain the raw result alongside the packed atlas. For a weapon action, label the four phases in source order and distinguish the anatomical right wrist from the left. H01 uses removable magenta and cyan wrist marks. The operator inspected the integrated nock, string and palms, then repainted the axial bow poses when the lateral span of the hands contradicted the shot. For directly front and rear shots, inspect a tilted depth axis and a foreshortened forearm at full draw. For moving attacks, inspect both sides of the pelvis seam and the stance foot against actual terrain.

Use the representative Sword, Bow and Staff. Drive deliveries and abilities from the existing encounter view at their actual ticks. Capture the same cut, weapon, light, gameplay scale and facing in the Studio and six-Watcher court. The Undying's Life Harvest and Siphon Pulse present two protection sources. The [painted actor](../dev/art_studio/candidates/perfect_vessel/painted_actor.gd) shows the adapter contract. The [source recipe](../dev/art_studio/candidates/perfect_vessel/source/README.md) documents atlas packing, landmarks and rebuild verification.

### Bind, review and hand off

- Commit the source art first. Then bind each exact resource to its full source SHA and SHA-256 input hashes in the hero's Studio manifest. Include runtime scripts, source textures, their import settings, and editable runtime data such as the wrist sockets. Compare to Git blobs and the actual checkout. Commit the manifest separately. Preserve old revision IDs and journal decisions, including owner-rejected studies. The [H01 manifest](../dev/art_studio/registry/H01.json) and [Studio library](../dev/art_studio/library.gd) show the schema and validation.
- Use a **fresh evidence directory** for each attempt. The managed launchers record logs and supply scratch. H01's direction capture expects the painted actor's source-sheet, frame and contact fields. Adapt its inspection fields and hero-specific encounter witness when another authorized hero uses a different technique. Verify the evidence against that hero's actual cues. [Capture implementation](../dev/art_studio/direction_capture.gd)
- Give the independent artistic reviewer native frames, a normal-speed movie, original paintings, adverse frame pairs and matched court images. Request the actual file, zero-based frame or tick, observation, suspected or proven cause, severity, correction and same-frame retest. Keep every counterexample. The H01 sheets distinguished a reversed west strike, a false north matte and duplicate hands; consecutive terrain frames exposed shins passing below the ground. Specify which playback modes the reviewer actually saw. [Review brief](ART_REVIEW.md)
- Have an independent technical reviewer check a clean import, exact Git inputs, a real Studio binding, authoritative closed-tick traces, equipment, old journal IDs, ordinary Player pack contents and boot. For timing, use the same court conditions, hardware and existing reference. Record render preset, median and p95, texture memory, run order and sustained-load limitations. Keep technical approval, artistic recommendation and owner selection as distinct entries.
- Finish one hero's representative candidates and review before starting another. Count only actual authored poses or distinct drawings. A subsequent full directional library belongs to the owner's selected design. At handoff record the branch, full art and integration SHAs, launcher, evidence paths and hashes, author/reviewer roles, residual risks and the owner's latest stopping instruction.

### Reproduce the H01 evidence

From the managed checkout above, these PowerShell commands use a fresh local destination on each run. The direction capture produces eight gait charts, eight four-phase bow charts, a 500-frame three-way comparison, day/night court captures and a JSON receipt. Each performance arm runs about twenty seconds. Run timing by itself on the GPU.

```powershell
$evidence = Join-Path (Resolve-Path '..\..') 'AWP-01.1'
$run = Get-Date -Format 'yyyyMMdd-HHmmss'
.\Art-Studio.ps1 -Mode direction-review -Hero H01 -Destination (Join-Path $evidence "direction-$run")
.\Art-Studio.ps1 -Mode performance -Hero H01 -Destination (Join-Path $evidence "timing-$run")
```

The retained writer evidence is under `AWP-01.1/designs/vessel-motion-5/` and `AWP-01.1/designs/perf-undying-five/` in that evidence tree. Independent findings and technical receipts live under `AWP-01.1/reviewer/` and `AWP-01.1/technical-review/`. On another machine, use the repository's authorized evidence transfer and verify hashes. All runtime artwork, raw masters and the reconstruction tools are versioned on the art branch.
