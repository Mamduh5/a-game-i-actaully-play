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

The runtime evidence directory is `.qa-evidence/AWP-00/` in the primary checkout. Use the [Studio comparison](../../../writer/exact-studio/comparison.png), [closed combat verification](../../../writer/exact-gameplay/benchmark-verify.json), [court recording](../../../writer/court-movie/combat-movie.mp4) and [Player manifest](../../../writer/player/player-manifest.txt) to inspect the integrated path. Subsequent verification and final reviewer disposition are recorded below.

### Boundaries

The Studio is a native Windows development tool. The benchmark exercises three heroes, three weapons, three rune families and Watchers in a bounded physical court. The bridge and upper shelves are scenery beyond the combat bounds. Inspection clips can set pose inputs directly. Live gameplay verifies only actions actually accepted by the authority. The historical R209 clock is a functionally landed production asset. Final category artwork, full content, co-op artistic acceptance, continuous-speed artistic review and other GPU/Web performance remain future gates. AWP-01 is planned.
