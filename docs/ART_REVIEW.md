# Art and technical review

### Artistic reviewer brief

Work independently of the writer. Inspect the actual clean gameplay frames, full actions in motion, adjacent frames around turns/contact, gameplay-scale stills and close-ups. Use comparable cameras and tick/lighting settings. Look for both failures and reference strengths. Review silhouette, composition, identity, craftsmanship, planted weight, continuity, useful variation, material treatment, effect quality, impact and readability. Compare the inspection view to real gameplay and identify which forms survive at runtime. Record the frames actually seen and whether playback was continuous, sampled, or live. State any evidence or capability gaps. A code audit, assertion count or file inventory supplies no artistic verdict.

**Finding template**

| Field | Required entry |
|---|---|
| Subject | Stable asset and candidate IDs, full immutable revision, reviewer's identity and role |
| Preview | Build, view, lighting, scale, direction, loadout, graphics preset, seed and camera as applicable |
| Witness | Original media file and SHA-256, frame/tick, animation state or timestamp and location in the frame |
| Observation | What moves, vanishes, reads ambiguously or succeeds; impact on recognition or play |
| Cause | Confirmed with specific evidence, or probable and explicitly labeled |
| Severity | Blocking, high, medium or low, with consequence and affected scope |
| Correction | Specific editable shape, timing, contrast, spatial registration or other actionable change |
| Retest | Matched setup plus adverse case. Identify the observable improvement and behavior to preserve |
| Disposition | Return for correction, recommend for owner review, or insufficient visual evidence; link correction and recheck |

### Direction and motion acceptance

Start with the full-figure designs and state how each communicates the character fantasy with its silhouette, anatomy and posture. Compare the paintings to a native gameplay-size view. Specify whether the input brief or a reused rig narrowed the alternatives before the differences were visible. An owner rejection ends further production and review of that revision except for preservation and retrospective investigation.

For motion submissions inspect all eight facings in a matched camera. Track a specific asymmetric feature and the equipped hand through both rear diagonals and both profiles. Compare lateral travel with aim pointed elsewhere, including a diagonal or opposed pair. Inspect planted foot position against a fixed floor mark, the side that bears weight, passing poses, acceleration, deceleration, follow-through, and repeated deliveries. Record the frames where the direction, contact, weapon socket or overlay changes. Compare normal-speed output, slow playback and adjacent authored poses. Record which playback modes the reviewer actually inspected.

Missing views, reversed handedness, incorrect facing, sliding contacts, rigid movement or inadequate authored variation are findings. Give the candidate revision, action, facing pair, equipment, frame or timestamp, specific visual defect, severity, correction and matched retest. State the measured authored counts and the remaining actions that await owner selection. A failing counterexample stays open even if the animation loop plays without an error. Apply these criteria to every applicable hero, enemy and other animated asset.

### Technical reviewer brief

Review the named base and head independently, identify the actual normal callers and challenge a relevant counterexample. Verify local presentation versus authoritative state, realm/life/sight and tick boundaries, inputs, resource and UID resolution, Player exclusion, journal persistence, determinism, performance and applicable QAS. Separate static review, writer runs, independent runs and hardware observations. Record exact SHA, reviewer, findings, severity, correction, retest and verdict. Owner choice permits full production of the selected candidate. Final art acceptance and technical acceptance each have a separate recorded disposition.

### Qualification procedure

The coordinator freezes representative historical problem material and known reference material before dispatch. Retain the baseline and source hashes, assign opaque specimen IDs, remove revealing filenames and keep the decoding key and expected observations outside the reviewer's packet. Supply the same questions, native frames, motion samples and full clips. The reviewer can choose additional adjacent frames. Seal the independent report and its hash **before** revealing the key. Attach the source identity and configuration to each finding after unblinding.

Qualification requires concrete observable issues in the historical problem footage, at least one accurately described reference strength, temporal evidence for a motion claim, a plausible cause distinguished from observation, and corrections with repeatable retests. Record misses, false claims, coverage and limits. Qualify particular evidence modes only. Continuous motion cadence, performance and interactive responsiveness require their respective instruments. Preserve the brief, report, key, original clips and cited frames. [AWP-00 result](records/AWP-00-art-qualification.md)
