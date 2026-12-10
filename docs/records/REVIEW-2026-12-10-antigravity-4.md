# Independent Review Disposition — 2026-12-10 Batch 4 (Antigravity / Gemini)

- **Reviewer:** Antigravity / Gemini (independent non-writing reviewer)
- **Writer:** Codex
- **Repository head at review close:** `a9e4ce84` (`dev`, clean working tree)
- **Scope:** One pending `WP27` `REVIEW REQUIRED` scope:
  - `WP27` `R286` (`ababb495..6d318486`, Dev + `tools/pilot` — ordinary solo endurance through Collapse tiers 1–3, late gateway entry, 600-tick arena preparation, and cold profile reconciliation)
- **Independent reviewer evidence root:** `.qa-evidence/REVIEW-2026-12-10-antigravity-4/`
- **Previous batch:** [2026-12-10 Batch 3 Review](REVIEW-2026-12-10-antigravity-3.md)

## Summary disposition

| Scope | Package | Candidate range | Tree SHA | Classification | Disposition | Key findings / notes |
|---|---|---|---|---|---|---|
| `R286` | WP27 | `ababb495..6d318486` | `bf9f2bf68419...` | Dev + `tools/pilot` | **APPROVED FOR INTEGRATION** | Zero `src/`/`tests/` diff; strict visible-only pilot boundary verified; `17/17` writer hashes & `4/4` binaries verified; independent native `smoke` (`9d0aa564`, `4,500` ticks) and full real-time `long` (`7466a5dd`, fresh seed `9135543720173839385`, `105,305` ticks in `1,824.49 s`, entry `104,705`, `600`-tick prep, `currency: 45`, `generation: 15`, `clear: true`) both passed on first attempt with verified captures |

**Provenance audit (`.qa-evidence/REVIEW-2026-12-10-antigravity-2/queue-integrity-all6.json` + local binary check):** Exact `merge-base` (`ababb495c6e5af52093cc6ac80a439a52ac2f392`) and tree SHA (`bf9f2bf684190e21894e34fb5e4732c8e4e9bee0`), clean writer worktree `%LOCALAPPDATA%/AGIP-QA/R286/ordinary-endurance-worktree`, **`17/17` cited writer SHA-256 hashes matched (`0` mismatches)**, and **`4/4` stamped Windows Dev binaries** in `%LOCALAPPDATA%/AGIP-QA/R286/endurance-dev-6d318486` verified 100% against `.qa-evidence/R286/build-6d318486/build-stamp.json` (and re-verified automatically by `verify_wp27_endurance.py` on every run).

Newly queued `REVIEW REQUIRED` scope next in queue: `WP24` `R294` (`2fa37dff`).

<a id="wp27-r286-disposition"></a>

## WP27 `R286` disposition

### `R286` — Ordinary solo endurance and late arena entry (`ababb495..6d318486`)

- **Disposition:** **APPROVED FOR INTEGRATION** (qualifies the ordinary solo endurance, three-tier Collapse survival, real late gateway entry, 600-tick arena preparation, and cold profile reconciliation portion of `QA52`; authored Hunter combat/rewards, Creator combat, comparative early/late arena scaling, and cooperative endurance retain their downstream gates).
- **Source and observation-boundary audit:**
  - Verified exact range `ababb495c6e5af52093cc6ac80a439a52ac2f392..6d3184868aca122ad839418a76d86e1ee6607cb3` touches only five Dev/pilot files (`dev/fixtures/wp27_ordinary_endurance.gd`, `dev/fixtures/wp27_ordinary_endurance.gd.uid`, `dev/fixtures/wp27_ordinary_endurance.tscn`, `tools/pilot/verify_wp27_endurance.py`, `tools/pilot/wp27_endurance_policy.py` — `764` diff lines, **`0` `src/` or `tests/` changes**). Production, GUT, and Player export inputs remain byte-identical to `R284` (`a536c48a`).
  - Audited `dev/fixtures/wp27_ordinary_endurance.gd` and `tools/pilot/wp27_endurance_policy.py` line-by-line against the `TDS.md#tds-pilot` / `QAS.md#qas-modes` visible-input boundary:
    - `_observe()` reads exclusively from the rendered recipient view (`_run._stage._view`), filtering explored cells/edges/threats through `_visible()` and exposing `view.gateway` only when `_run._collapse_map.visible` is true (`>= 25:00`). No seed, hidden RNG, enemy AI internals, or offscreen unrevealed geography enter the policy payload.
    - The separate child Python policy process enforces an exact 9-key observation schema (`OBSERVATION_KEYS`) and returns only movement/interact intents routed through real Godot viewport mouse/keyboard input events (`_press_button`, `_select_option`, `_inject_motion`, `_send_interact`).
    - `verify_wp27_endurance.py` enforces isolated `APPDATA`/`LOCALAPPDATA` profile storage, `GODOT_MCP_RUNTIME=off`, build-stamp SHA-256 verification for all 4 binaries plus `policy_sha256`, zero `ERROR:`/`SCRIPT ERROR:` lines in `game.log` and `cold.log`, monotonic ticks and wall-clock timestamps, `1280×720` PNG headers, and exact cold-read verification.
- **Independent native Windows verification (`r286-smoke`, job `9d0aa564`; `r286-long`, job `7466a5dd`):**
  - **`smoke` (`r286-smoke`, first-attempt pass):**
    - Fresh generated seed `-9066721707493923250`, ordinary recipe `16`, visible menu selection `The Undying` + `Bow`, `4,500` sequential closed ticks in `91.207 s` (`wall_seconds: 94.365`), `cells: 2`, `inputs: 78`, `HP 100 / 100`, `Barrier 22`, `currency: 6`, `generation: 3`, `passed: true`, `returned: true`.
    - Visually inspected all 4 `1280×720` captures (`profile.png`, `preparation.png`, `at-0000.png`, `at-0060.png`): clean profile login, Bow preparation menu, tick-0 combat with active threat warning, and `Run time 1:00` `Encounter cleared` / `Return to preparation`.
  - **`long` (`r286-long`, first-attempt pass at native real-time cadence):**
    - Fresh generated seed `9135543720173839385`, ordinary recipe `16`, `weapon: "Bow"`, `run: "solo-1924037f9cf8c77eb409c18fe7b6e170"`, `105,305` sequential closed ticks in `1,824.488 s` (`wall_seconds: 1,828.125`), `cells: 10`, `inputs: 498`, `passed: true`, `returned: true`.
    - Survived all three Collapse escalation boundaries at `HP 100 / 100` and `Barrier 30`:
      - Tick `90,000` (`Run time 25:00`, `wall_msec: 1,560,318.8`, `Collapse tier 1 · Next 2:00`, `Common currency 42`, `warnings: 1`, `Collapse — final gateway` map revealed).
      - Tick `97,200` (`Run time 27:00`, `wall_msec: 1,686,316.5`, `Collapse tier 2 · Next 2:00`, `Common currency 42`, active Collapse hazard warning circle rendered next to player).
      - Tick `104,400` (`Run time 29:00`, `wall_msec: 1,809,371.8`, `Collapse tier 3 · Next 2:00`, `Common currency 45`, player routed onto the disclosed purple final gateway).
    - Late gateway interaction transitioned to epoch `2` (`unfinished_canvas`) at `entry_tick: 104,705` (`Run time 29:05`, `Final arena · Preparing for 10 s`), completed all `600` preparation ticks to `tick: 105,305` (`Run time 29:15`, `Final arena · Preparation complete`), and returned via the ordinary button.
    - Separate cold headless readback (`r286-long/cold.log`) verified exact settlement: `WP27_ENDURANCE_COLD {"clear":true,"currency":45,"generation":15,"profile":"player"}` with zero engine or script errors.
    - Visually inspected all 5 decisive `1280×720` captures (`at-1500.png`, `at-1620.png`, `at-1740.png`, `late-arena.png`, `arena-ready.png`) alongside the writer's 5 captures: every Collapse tier label, disclosed gateway minimap, active hazard tell, arena transition, and preparation completion frame rendered cleanly.

## Reviewer evidence index and storage accounting

Both managed reviewer jobs (`9d0aa564138440e19beddd1ac59e6fc8` for `smoke`, `7466a5ddd5544509b6c05e0aef3c5965` for `long`) completed on their first attempt and retired all disposable scratch automatically (`0` failed jobs, `0` active reviewer reservations).

| Reviewer evidence under `.qa-evidence/REVIEW-2026-12-10-antigravity-4/` | SHA-256 |
|---|---|
| `r286-smoke/summary.json` | `1af8e0f32f2136a130b0b477c4495d1be5ca4fa0f59a6f1c8cfe7cd28bfeea0d` |
| `r286-smoke/timeline.jsonl` | `6cb7866a89c0ad0041a50f98b0b08c5ca6a1bba6a08c4fada061d3ae3643ee7e` |
| `r286-smoke/game.log` | `c62c667041910f260619efca8ac807bcf6c3fa4f71967f40f704a741a022d23a` |
| `r286-smoke/profile.png` | `7548a4edb2c6da49e2ce6422bc4d3080a3f62eb90fd64208c61d9b7cc20541ca` |
| `r286-smoke/preparation.png` | `07f3cc4d8bebdf2ee38ac653555a45e030173d2b23fbfe8f9e9eab87a371ac17` |
| `r286-smoke/at-0000.png` | `a52e16332f44a7b6ed2b9ce1a9361f824005e102733226c431342fc8fb59fac7` |
| `r286-smoke/at-0060.png` | `dfb03d76b6f0e78c960ad4cf4f9283d63374dba2771459f63d5c1a79cf3ff535` |
| `r286-long/summary.json` | `abbab2cb4fc499f75a750d4a2f0d7dd7f54a357ff0bd4bb4bd7d6da77564ab9a` |
| `r286-long/timeline.jsonl` | `1d13fb9929b756e2270766fba25e6611fb52c7af25276c056d7304aedfe4a838` |
| `r286-long/game.log` | `7fe5d0b8b8ac6e47fb7b6f46ae78138a1b5e115e9c576a10019890edd46b5995` |
| `r286-long/cold.log` | `570a4bbe0c6775d53da3a82bda9a15722d652d9dc0443387b335ad233d045762` |
| `r286-long/at-1500.png` | `ef267ec0b8b5d22171c0f14d73f8f24017a7da59dfb5c95a847ca2d5c297d34f` |
| `r286-long/at-1620.png` | `f9d9f5aec7fe216cd949e840dba91b816607d3f5592832bfcb8422e895de4dc8` |
| `r286-long/at-1740.png` | `160f58fa38fcf6dcfd5656f6d25b3345336d44f40fcbf49dea48a6d8f39f7cfd` |
| `r286-long/late-arena.png` | `99d5c846d376b30b0959153196316a1db46806d3b36d7cbee37c53d7f198fae6` |
| `r286-long/arena-ready.png` | `9929ccc7a4fd63ef8f657a2415e3ecffd688aa32ecb4a13d84274a0575a0973e` |
