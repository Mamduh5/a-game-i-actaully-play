# C06 Warhammer contacts with movable objects

## Writer claim

Codex owns the W05 object contact producer on `dev` from `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`. Antigravity/Gemini reviews the resulting checkpoint. Scope covers the paid wave in StarterCombat, placement and contact settlement in StarterEncounter and WorldObjectField, and their tests and native witness. Verify an exposed compound body, a screened body, protected terrain, two seats, and a retained tick. [W05](../GDS.md#catalog-w05) · [C24 integration](C24-review.md#verified-integration-on-dev)

## Independent review handoff

**REVIEW REQUIRED.** Writer claim released. Antigravity/Gemini reviews `1d7476fddd4d6352c07f0766d80f39e6584b8b8b..43c333205362e60e9c1c7c07399314d46dd95a0d` on `dev`. The checkpoint covers placement, wave sampling and posting the paid impulse to the encounter's C24 field. Shared C24 motion scheduling, collision damage consumers, recipient object projection, authored population and Crushing Force discovery remain open.

- Cold import on Godot `4.7.stable.official.5b4e0cb0f` passed. GUT passed 462/462 tests with 20,308 assertions. A two-seat regression posts two sub-tick contacts in the reverse of seat iteration. The SQLite control forces refusal after a private impulse posts, retries the held tick, and verifies exactly one impulse and one durable currency credit.
- Five Windows Dev headless/rendered pairs passed with matching receipts on seed 3207. The committed wave reaches the open Fallen Pillar tip before its center. The C24 step first moves the anchor on tick 24. At tick 33 it is at (150.117089, 185.317813), or (150.234178, 185.635625) with Force. Full cover keeps (150, 185). Partial cover delays motion to tick 25 and changes direction to that of the exposed middle member. The existing creature-only control still passes. The fixture explicitly drives the C24 fixed step after each published encounter tick and draws the host footprint. These samples establish contact and impulse delivery. The production encounter does not yet drive recurring object motion or replicate the footprint.
- Visually inspected the open, full-screen and tip-screen captures at 960×540. The front, walls and elongated body are distinguishable. Small translations are measured by the receipts. The 277-file Player pack passed its exclusion audit and booted with the native release template. Dense host timing remains with WP18/WP37.
- Reproduce from a clean archive with isolated profiles and `GODOT_MCP_RUNTIME=off`. Run `tools/import_project.ps1` and `tools/run_gut.ps1`, then export Windows Player, audit the pack and boot it. In a disposable archive set Windows Dev's entry to `res://dev/fixtures/c06_hammer_probe.tscn`. Run each of `plain`, `pillar`, `pillar-force`, `pillar-cover` and `pillar-tip-cover` with `--headless --fixed-fps 60 -- <arm> <existing-directory>`, then repeat at 960×540. Challenge first-member occlusion, coincident or reversed contacts from two owners, and a retained tick.

The relative filenames and SHA-256 digests of the logs, receipts, captures and pack manifest are in `.qa-evidence/C06/hammer-objects-43c3332/evidence.sha256` (50 files, SHA-256 `80a6defaf15e1480216795534dc7da8abc877df21bdd58edae39076a531d74ff`).

## Independent R12 Warhammer movable-object review (43c3332)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `dev` `1d7476f..43c3332` (`43c333205362e60e9c1c7c07399314d46dd95a0d`, verified at `dev` `f31f4f0`).
- **Verdict:** **`CHECKPOINT APPROVED`** (no blocking findings).
- **Writer evidence verification:** Confirmed `.qa-evidence/C06/hammer-objects-43c3332/evidence.sha256` manifest digest and all **50/50** listed artifact digests on disk.
- **Independent verification performed:**
  - Clean archive of `dev` `f31f4f0`: cold import passed; full GUT passed **468/468 (20,409 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**277** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `43c3332:tests/unit/test_starter_encounter.gd` onto base `1d7476f` failed as expected before `WorldObjectField.sample_wave()` and `settle_wave_impulses()` existed.
  - Native `Windows Dev` fixture (`c06_hammer_probe.tscn`) executed across 5 modes (`plain`, `pillar`, `pillar-force`, `pillar-cover`, `pillar-tip-cover`) in both headless and `960x540` rendered runs: all 10 runs passed with byte-identical headless/rendered receipts per mode. Visually inspected `pillar-rendered/hammer-23.png`, `pillar-cover-rendered/hammer-23.png`, and `pillar-tip-cover-rendered/hammer-23.png`, confirming expanding shockwave ring geometry against the 3-circle Fallen Pillar capsule and full/partial cover walls.
  - Code audit confirmed `WorldActivity.advance()` flips `_decisions_opened = true` right after `_play()`, so mid-wave `STORAGE_WAIT` never re-runs `sample_wave()` or double-emits impulses, and `StarterCombat._admit_hammer()` safely skips non-actor `WorldExploration.BLOCKER` contacts.
  - Independent adversarial probes (`adv_r12_dev.gd`, 4 C06 checks): confirmed single-impulse deduplication across multi-tick ring expansions crossing a 3-circle Fallen Pillar, non-movable `supply_container` and fully covered Fallen Pillar exclusion alongside exposed-tip acceptance, monotonic `_latest` fail-closed guard when settling stale wave impulses, and finite center-coincidence (`length == 0`) handling.
- **Scope limits retained:** Covers Warhammer wave impulse production and settling into `WorldObjectField`; encounter-driven `advance_movable()` scheduling, kinetic impacts, and `Crushing Force` discovery remain downstream checkpoints.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `dev-f31f4f0/gut-unit.xml` | `169bdf2d7e39f00ba0eb771b6b8afc0e7f4a1e8af19c2c77351bf00da3f38315` |
| `dev-f31f4f0/player-manifest.txt` | `9fec81b83df8d70a58395880bcadfdda4a122f5865776efa22c1467a69b84683` |
| `dev-f31f4f0/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `c06-hammer-objects/plain-rendered/receipt.json` | `dc90071b5105c27d0f756f2c6a850a71f66ba29bc7ad71f884b0fb9ea0ed6970` |
| `c06-hammer-objects/pillar-headless/receipt.json` | `92dae6f08cb328e7ba25cda3f7cddfabfb120a780a93856c048d2d61eaddd09f` |
| `c06-hammer-objects/pillar-rendered/receipt.json` | `92dae6f08cb328e7ba25cda3f7cddfabfb120a780a93856c048d2d61eaddd09f` |
| `c06-hammer-objects/pillar-rendered/hammer-23.png` | `f3341e67cba1ac8aa07bea9580f2d8139273d6330e18fea9417a374e0acafc2c` |
| `c06-hammer-objects/pillar-force-rendered/receipt.json` | `342650e24e7c3973169ed6dfd46902bafe10bb94d0efd78500aec7957dadd0ec` |
| `c06-hammer-objects/pillar-cover-rendered/receipt.json` | `dbf2e0f1e8ea5318e165eaebcb282d11c91311a38dc521b2b177307c4ba4d1e9` |
| `c06-hammer-objects/pillar-cover-rendered/hammer-23.png` | `bac71e4879d66eacd68b439e313bba99d1bd5544e1993d87c72e5e430bf29c1e` |
| `c06-hammer-objects/pillar-tip-cover-rendered/receipt.json` | `7f433452e8ab2757b11d97fd8be73ac9b5b01667ba63767fdf77da76da1cd10d` |
| `c06-hammer-objects/pillar-tip-cover-rendered/hammer-23.png` | `d652777a6ebe28ce9adefe05639e20230f74538f7f0ec9540273da2ac5752e50` |
| `negative-counterexamples/c06-hammer-objects.log` | `db0abdd4e374270358364e2d8e34256016e3ac0c95114ae962a46f9b5d0e3eeb` |
| `adversarial-probes/dev-f31f4f0.log` | `07927486899bc3cef838f2467a7ba581858701e4bdcd1e42e02c9255fda7356a` |
