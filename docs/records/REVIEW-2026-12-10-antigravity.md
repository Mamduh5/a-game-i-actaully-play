# Independent Review Disposition — 2026-12-10 (Antigravity / Gemini)

- **Reviewer:** Antigravity / Gemini (independent non-writing reviewer)
- **Writer:** Codex
- **Repository head at review close:** `1f6ba8f3b9f61c9a86675832cb1c5561f75c1d88` (`dev`, clean working tree)
- **Scope:** `WP27` `R282` Fallen Citadel Structural Collapse (`6199f40983e866a3e7a93dbb06bab96c9ca3b0f5..89aa4e0ddfdb1add29c1b4f8006edd27d02a76ff`, tree `c3e38ab0c55b7009b56b650965526fc829c1f7bd`, production + tests + GDS + Dev fixtures).
- **Independent reviewer evidence root:** `.qa-evidence/REVIEW-2026-12-10-antigravity/`
- **Previous batch:** [2026-12-09 Batch 4](REVIEW-2026-12-09-antigravity-4.md)

## Summary disposition

| Scope | Package | Candidate range | Tree SHA | Classification | Disposition | Key findings / notes |
|---|---|---|---|---|---|---|
| `R282` | WP27 | `6199f409..89aa4e0d` | `c3e38ab0c55b...` | Production + Tests + GDS + Dev | **APPROVED FOR INTEGRATION** | Clean-archive `871/871` GUT (`0` failures), `3/3` independent adversarial (`940` assertions), `4/4` native Citadel (`solo` + `rooms`), `2/2` native Foundry `rooms` |

`WP27` remains `IN PROGRESS` (Hunter content and sustained Collapse qualification remain open). Newly released `WP24` `R281` (`74fab648`) remains queued for independent review.

<a id="wp27-r282-disposition"></a>

## WP27 `R282` disposition

### `R282` — Fallen Citadel Structural Collapse (`6199f409..89aa4e0d`)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Provenance and writer evidence audit (`r282-integrity.json`, SHA-256 `595329a148a9b403f0c5bdcced100f7df2bcb9271804100bbbada35c7a34a201`):**
  - Exact Git lineage confirmed (`merge-base == 6199f409`, tree `c3e38ab0c55b7009b56b650965526fc829c1f7bd`, clean worktree at `%LOCALAPPDATA%/AGIP-QA/R282/citadel-collapse-worktree`).
  - Confirmed `899902ff..89aa4e0d` modifies **only** `dev/fixtures/wp27_scaled_room_probe.gd` (`non_dev = []`), so `899902ff` Player audit/boot and `89aa4e0d` share byte-identical production, test, and Player export inputs.
  - Verified `dispatch-89aa4e0d/dispatch-source.json` commit match, `3/3` Windows dispatch binaries (`game.exe`, `game.pck`, `libgdsqlite.windows.template_debug.x86_64.dll`), and **`21/21` writer SHA-256 hashes** in `docs/records/WP27.md` (`0` mismatches).
- **Source and specification audit (`6199f409..89aa4e0d`):**
  - Audited all 8 changed files line-by-line (`src/world/world_activity.gd`, `src/run/starter_encounter.gd`, `src/app/solo_starter_run.gd`, `docs/GDS.md`, `tests/unit/test_solo_opening_frontier.gd`, `tests/unit/test_world_activity.gd`, `dev/fixtures/wp27_scaled_solo_probe.gd`, `dev/fixtures/wp27_scaled_room_probe.gd`).
  - Generalized `WorldActivity` Collapse strikes into typed `CollapseStrike` entries in `_collapse_strikes` preserving Foundry Flame Vent (`90,000` warning / `90,090` impact, radius `32`, `8` base magical, `1,800`-tick base period) and adding Fallen Citadel Structural Collapse (`90,720` warning / `90,840` impact, radius `30`, `12` base physical, `2,520`-tick base period, +12.5%/tier capped at 2x base frequency).
  - Audited every `FOUNDRY_VENT_VERSION`, `OPENING_VERSION`, and `_vent_*` caller across `src/`, `tests/`, and `dev/`; zero stale or missed version gates. Recipe `15` remains Foundry-only; recipe `16` schedules both independently; `OWNER-T04` provisional rule is properly registered in `docs/GDS.md` §23.7.
- **Clean-archive GUT (`r282-gut-2/gut.xml`):**
  - Exported a fresh `git archive` of `89aa4e0ddfdb1add29c1b4f8006edd27d02a76ff` into managed scratch, ran exact cold SQLite bootstrap + `--import`, and passed **`871/871` GUT tests (`0` failures, `0` errors)** (including `test_citadel_debris_is_a_separate_warned_physical_strike` and recipe 10–16 cold rebuild).
- **Independent adversarial verification (`r282-adv-4/adv-r282.xml`, job `7aec2ad4`):**
  - Passed **`3/3` adversarial tests (`940` assertions, `0` failures, `0` errors)** on the clean `89aa4e0d` archive:
    1. **64-seed placement and escape clearance (`seeds 1..64`):** Every seed places Fallen Citadel strike at `(citadel.x + 56, citadel.y)` without blocker contact, rejects duplicate scheduling, and preserves a clear passable retreat 55 units west toward module center.
    2. **Physical vs magical compatibility, deduplication, and neutrality:** At tick `90,840`, a `magical.immune` hero with duplicate overlapping geometry shapes took exact `15` physical damage once (`100→85`), a `physical.immune` hero took `0`, a `physical.rating = 50` armored hero mitigated `15` to exact `10` (`100→90`), airborne (`ground_reachable = false`), invulnerable (`prevents_hit = true`), and off-realm (`hall_of_echoes`) targets took `0` (with zero off-realm threats), and a neutral enemy with duplicate shapes took exact `15` once (`100→85`) with `neutral_cause = &"fallen_citadel/structural_collapse"`, `source = &""`, and `CombatOrigin.Provenance.ENVIRONMENT`.
    3. **Tier locking at warning open, Tier-10 frequency cap, and real final-arena cutoff:** Warning opened at tick `97,100` (Tier 1) and striking at tick `97,220` (Tier 2 tick) dealt exact Tier-1 damage (`15`) and rescheduled at base `2,520` ticks; Tier 2 dealt exact `18.75` damage and rescheduled at `2,240` ticks; Tier 10 dealt exact `12 * 1.25^10 = 111.758709` (`111,758,709` micros) and capped frequency at 2x base (`1,260` ticks); `activity.enter_arena()` refused before kernel transition, then after real `kernel.stage_arena` + `kernel.enter_arena` cleared active warnings and `_collapse_strikes`, refused re-scheduling, and dealt `0` on the former due tick.
- **Independent native Windows verification:**
  - **Citadel solo + cooperative rooms (`r282-citadel`, job `5fc7a86a`):** Passed all four arms on first attempt on recipe `16`:
    - `rendered-occupy`: warning `90,720`, strike `90,840`, combined HP+barrier `104→89` (exact `15`), cold wallet passed.
    - `rendered-evade`: moved `55.0` units, combined HP+barrier `104→104`, cold wallet passed.
    - `alice` & `bob` cooperative rooms: Primeval arrivals preserved (`due: 7200`, `recipe: 16`), Citadel warning `90,720` / strike `90,840` (radius `30`, `[696.0, 128.0]`), host lost exact `15` (`91.2→76.2` on `alice`, `93.2→78.2` on `bob`), guest moved `57.57` units with `ack: 3` retaining `86.717619` / `100.0` untouched. Visually inspected `alice-host-citadel-warning.png` (`25:12`, `Collapse tier 1 · Next 1:48`, red ground warning ring) and `alice-guest-citadel-resolved.png` (`25:14`, warning cleared, guest safely outside ring).
  - **Foundry cooperative regression (`r282-foundry`, job `d0b4b57f`):** Passed both `alice` and `bob` rooms on first attempt on recipe `16`: warning `90,000`, strike `90,090`, radius `32`, host `91.2→81.2` (exact `10`), guest `55.43` units with `ack: 3` retaining `86.717619` untouched. Visually inspected `alice-host-foundry-warning.png` (`25:00`, `Collapse tier 1 · Next 2:00`).

<a id="reviewer-evidence-and-storage-reconciliation"></a>

## Reviewer evidence and Storage-01 reconciliation

### Retained reviewer evidence SHA-256 index (`.qa-evidence/REVIEW-2026-12-10-antigravity/`)

| Artifact relative to `.qa-evidence/REVIEW-2026-12-10-antigravity/` | SHA-256 |
|---|---|
| `r282-integrity.json` | `595329a148a9b403f0c5bdcced100f7df2bcb9271804100bbbada35c7a34a201` |
| `r282-gut-2/gut.xml` | `c32fdb1e22d212b2b43b610a35a5afedc8bcc168cea1c278299b2ce884d4602d` |
| `r282-gut-2/gut.log` | `67a3a806797c4d48eccecc5ff1ec133fcfd97fb78f6e6286f4a53bddd887ba62` |
| `r282-adv-4/adv-r282.xml` | `8d88f26ea59277ad249313132ca22a90c5c463cd56fb41ea8658445144ec2cd1` |
| `r282-adv-4/adv-r282.log` | `25a92473d4bf6f1409b98b9a25a7f61c6461e5bbee1d7a0ec222847ed682143c` |
| `r282-citadel/hazard-opening.json` | `3fe1544b356af0a70d2a201f7a8da3f5644df77247e5192367abf7838a6fd198` |
| `r282-citadel/cooperative-strike.json` | `cd82ddd3cba5487e924c4b4f50bccc3a3c3fa503407c47532574477780ddfd75` |
| `r282-citadel/rooms/alice-host-citadel-warning.png` | `c2036954fdb8f663d0b9f71994a2a7d5893cb2a97a801c84ee8b22d3bc8a24a1` |
| `r282-citadel/rooms/alice-guest-citadel-resolved.png` | `cf8fef90934588eea54e3bf74ff15d955e3069c533bb641f4e521c51c16dd1bf` |
| `r282-citadel/rooms/bob-host-citadel-warning.png` | `0e9cc036fe9d5ed467af9d3b3bec428cd70b93c7a5a561295482a8917518cdc7` |
| `r282-citadel/rooms/bob-guest-citadel-resolved.png` | `aef73bc803336a5c3a46639a53ac54642eb5a8eabb5c6cec90e7081c6f1d46aa` |
| `r282-foundry/cooperative-strike.json` | `1be7de8d1d4744c2caa7d07f7ef50c8e35f70bf74c95bf3f70f5ae287902f1bb` |
| `r282-foundry/rooms/alice-host-foundry-warning.png` | `af20abb926b1186f104ebec1a44cbff56730e45779d8d4cfe2c304c6285fcce1` |
| `r282-foundry/rooms/bob-guest-foundry-resolved.png` | `3725744d58134dadf6ade14acd6d3c4bafe9c9b13e8158edbdf311f359a90781` |

### Storage-01 reviewer jobs

| Job ID | Task | State | Notes |
|---|---|---|---|
| `6f504cf0dba34d56b55056479b0b9a93` | `review-R282-clean-archive-gut-and-adv` | `failed` | Missing `--import` UID cache step in reviewer harness (`869/871`); superseded by `r282-gut-2` |
| `40b042614bab4424920311812bf6e775` | `review-R282-clean-archive-gut-and-adv-2` | `failed` | `871/871` clean-archive GUT passed (`0` failures); outer script flag assertion on `-gtest` superseded by `7aec2ad4` |
| `7346d0f795d14fd8939605fea3a54af0` | `review-R282-adversarial-citadel` | `failed` | Reviewer test-script preload typo (`wp10_combat_room.gd`); superseded by `7aec2ad4` |
| `d8b72e6dec1b48a1b50a14e0353e4a7f` | `review-R282-adversarial-citadel-2` | `failed` | Reviewer test-script API setup (`enter_arena`/`reduction`); superseded by `7aec2ad4` |
| `7059032b10264f5ab66a785ac1913fef` | `review-R282-adversarial-citadel-3` | `failed` | Reviewer test-script field name (`Hit.hp_loss`); superseded by `7aec2ad4` |
| `7aec2ad47359478691817d60ca1b0b35` | `review-R282-adversarial-citadel-4` | `complete` | Retained (`required-evidence`: `3/3` adversarial, `940` assertions) |
| `5fc7a86a2cc649faa0bce4332e7fce7d` | `review-R282-native-citadel` | `complete` | Retained (`required-evidence`: `4/4` native Citadel solo + rooms) |
| `d0b4b57f22234d2482b052de6a8f8756` | `review-R282-native-foundry` | `complete` | Retained (`required-evidence`: `2/2` native Foundry rooms) |

All reviewer jobs closed cleanly (`0` active jobs; `D:\` free `28.44 GB`, margin `26.29 GB`).
