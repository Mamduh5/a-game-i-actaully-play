# WP25 Final-arena preparation clock

The [native countdown handoff](WP25-arena-native-countdown.md#independent-review-handoff) follows both authenticated gateway routes through the inclusive 600-tick deadline with the transported corpse still present.

## Writer claim

Codex owns the closed-clock query for both final gateways and its focused unit and native gateway witnesses on isolated `work/wp25-arena-preparation`. The candidate uses the approved normal and PR04 gateway transfer, existing progression checkpoint and original-host authority. [WP25](../IMPLEMENTATION_PLAN.md#wp25) · [GDS 11.5 and O35](../GDS.md#gds-world) · [QA49 and QA52](../QAS.md#qas-scenarios)

Both gateways expose a detached preparation state after the closed, settled transfer. The provisional duration is ten active seconds. `PartyProgression` supplies the retained entry for the matching run and epoch, and `RunAuthority` supplies the closed tick and validates the early entry marker. The same successful transfer gives both the countdown's origin and the persisted recovery input. The countdown is ready at entry plus 600 ticks, regardless of corpse state. Existing authority/progression image formats are sufficient. `WP28` still owns boss activation and terminal integration, and `WP24` owns full recovery proof.

## R12 review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `b244745126775a36461cc84ac8033a51de70f7b5..890ea5b2caa49393afa7db19ae4c054b09de891c` on `work/wp25-arena-preparation`. The composition retains original implementation `9d6565e` and the verified C24 baseline. Scope covers both gateway clock readers, the existing retained progression frontier, and their unit and native witnesses.

Pinned Godot `4.7.stable.official.5b4e0cb0f` passed cold import, **461/461 GUT with 20,225 assertions**, the **277-file** Windows Player audit and isolated boot. The late-entry test advanced through the exact boundary and read 600, one and zero ticks at the expected settled instants. It reopened the same authority/progression frontier one tick before the deadline. The settlement-wait test returned no preparation state before the commit.

The Windows Dev two-process normal gateway checked 600 ticks at settled entry and 599 after the acknowledged guest move, preserving the corpse's wait and 17-unit settlement. Its receipt matched the independently approved native checkpoint. Seed 3 reached the early arena at tick 169 through the inscription and four turns, with the same 600-tick check. Headless and rendered receipts matched. The rendered `arena.png` shows the same Unfinished Canvas arrival as the approved PR04 fixture.

Use the pinned import and GUT scripts with isolated profiles and `GODOT_MCP_RUNTIME=off`. Re-run `tests/unit/test_run_final_gateway.gd` and challenge a mismatched early tick or an unrelated progression owner. Export `res://dev/fixtures/wp25_native_gateway_probe.tscn` with the Windows Dev preset and run `python -B tools/qualification/verify_wp25_native_passage.py <exe> <fresh-evidence-directory> --gateway`. Export `wp25_early_observatory_probe.tscn` and use `--fixed-fps 60 -- <capture-directory>` in headless and rendered 960×540 runs. Authored unfinished-event outcomes, full playable composition and real-time early/late boss evidence remain open.

| File in `.qa-evidence/R12-writer/wp25-890ea5b/` | SHA-256 |
|---|---|
| `gut.xml` | `d60c93650831ecce6a6b6ad7be6130b2d7bcfab8b9328114a39360e329d3c349` |
| `player-manifest.txt` | `fd799f479663e1d0fde528b4f38840c9db03a936f2a8294839faa9b7b95e70ee` |
| `native-normal/receipt.json` | `0b46c7d512d653d0d83c250048719aa0f55c34a3502c2126d8f29f226d42072c` |
| `early-headless/receipt.json` and `early-rendered/receipt.json` | `3169b17037b7fc70dd62d26126b39e5b95bc60d3cb0b40ec47cc44403c9258bc` |
| `early-rendered/arena.png` | `d684fffb4e3a5e7df5c2bba198fb57dbcc922c25ef6b4467c6dadb55e8d5febe` |

## Independent R12 arena preparation clock review (890ea5b)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `work/wp25-arena-preparation` `b244745..890ea5b` (`890ea5b2caa49393afa7db19ae4c054b09de891c`).
- **Verdict:** **`CHECKPOINT APPROVED FOR INTEGRATION`** (no blocking findings).
- **Writer evidence verification:** All 4 tracked digests under `.qa-evidence/R12-writer/wp25-890ea5b/` matched on disk.
- **Independent verification performed:**
  - Clean archive of `890ea5b`: cold import passed; full GUT passed **461/461 (20,220 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**277** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `890ea5b:tests/unit/test_run_final_gateway.gd` onto base `b244745` failed as expected before `RunAuthority.arena_preparation()` and `ARENA_PREPARATION_TICKS` existed.
  - Native `Windows Dev` two-process regular-gateway witness (`verify_wp25_native_passage.py --gateway`) passed with receipt `0b46c7d512d6...`; early Observatory fixture (`wp25_early_observatory_probe.tscn`) passed both headless and `960x540` rendered runs with byte-identical receipts (`bac4a31ac6c7...`, `seed=3`, `turns=4`, `entry_tick=169`, `crossed=true`). Visually inspected `observatory-rendered/arena.png`, confirming the clean Unfinished Canvas arrival state.
  - Independent adversarial probes (`adv_r12_wp25_arena.gd`, **4/4** checks, 0 script errors): confirmed `null` before gateway entry and on null/unrelated `PartyProgression`, exact 600-tick countdown (`entered_at + 599 -> 1`, `entered_at + 600 -> 0`, `entered_at + 650 -> 0`), fail-closed `null` on `QUIT`/`SUSPEND` exits, and int64 overflow rejection (`entered_at > MAX_TICK - 600`).
- **Scope limits retained:** Covers the authoritative 600-tick final-arena preparation clock and both gateway readers; Creator activation, authored arena phases, and playable arena outcomes stay in downstream WP25/C26 checkpoints.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `wp25-arena-890ea5b/gut-unit.xml` | `e96d1949f19d9a08bdf7f138a11c060eee3ca1abbc699d20dd4e98f9da01fe04` |
| `wp25-arena-890ea5b/player-manifest.txt` | `9fec81b83df8d70a58395880bcadfdda4a122f5865776efa22c1467a69b84683` |
| `wp25-arena-890ea5b/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `wp25-arena/gateway/receipt.json` | `0b46c7d512d653d0d83c250048719aa0f55c34a3502c2126d8f29f226d42072c` |
| `wp25-arena/observatory-headless/receipt.json` | `bac4a31ac6c77d352a05142f733070a947ff504617c30b370bf4d3606b758e20` |
| `wp25-arena/observatory-rendered/receipt.json` | `bac4a31ac6c77d352a05142f733070a947ff504617c30b370bf4d3606b758e20` |
| `wp25-arena/observatory-rendered/arena.png` | `d684fffb4e3a5e7df5c2bba198fb57dbcc922c25ef6b4467c6dadb55e8d5febe` |
| `negative-counterexamples/wp25-arena-preparation.log` | `435c8f816de6523bdad0541e234d241c1fa1679b1d206db00384f490dd62d7c0` |
| `adversarial-probes/wp25-arena.log` | `7c014cedc846d805008c5c7d34dd974160bb55da39c53831c0b001f5aa2399c0` |
