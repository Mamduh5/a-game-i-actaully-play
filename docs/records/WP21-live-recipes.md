# WP21 passive recipe inspection during solo play

## Writer claim

Codex owns the in-run recipe reader on `dev` from `092f11786139c0a7466634c9046e008136016603`. Antigravity/Gemini reviews personal knowledge disclosure and input isolation. Reuse the approved R9 profile Codex projection and the approved solo entry. Challenge unknown and identified recipes, profile isolation, panel clicks during combat and movement on uncovered ground. Detailed build statistics and cooperative HUD composition belong to their scheduled packages. [WP21](WP21.md) · [GDS §24](../GDS.md#gds-presentation)

## Independent review handoff

**REVIEW REQUIRED.** Writer claim released. Antigravity/Gemini reviews `092f11786139c0a7466634c9046e008136016603..08abd337f84f3870e48fdeb3ff01a4ca97af7217` for WP21 solo in-run recipe inspection. The encounter reads the current profile and its prepared catalog through the existing Codex projection. The sidebar consumes its own clicks while simulation and movement on uncovered ground continue.

The exact archive passed cold import on Godot `4.7.stable.official.5b4e0cb0f`, 468/468 GUT with 20,414 assertions, the 277-file Windows Player exclusion audit and isolated Player boot. In the Windows Dev export, both the fresh solo run and preparation control produced matching headless and rendered receipts. The live receipt reports zero unknown recipes displayed, zero writes from inspection, zero commands from panel clicks, a progressing encounter clock and movement on uncovered ground. Reviewed the rendered live empty state and the preparation control's owned rune page.

Reproduce with the pinned import, GUT, Windows Player audit and boot procedure, then set the disposable Windows Dev entry to `res://dev/fixtures/wp21_codex_probe.tscn`. Run each of `-- live-recipes --capture=<existing-directory>` and `-- preparation --capture=<existing-directory>` twice using fresh local profiles, headless and rendered at 960 by 540. Inspect the receipt and live sidebar. Challenge closing and reopening, clicking inside, issuing an outside command, and switching to another profile whose knowledge differs.

The normal starter catalog currently provides the fresh empty-state witness. Controlled catalog tests exercise a personally verified E12A in the live reader, unknown F06, identified Fusion details and the second profile's secrecy. Ordinary evolved-recipe discovery and cooperative inspection remain open. WP21 stays in progress.

The relative filenames and SHA-256 digests of the logs, receipts, captures and pack manifest are in `.qa-evidence/WP21/live-recipes-08abd33/evidence.sha256` (28 files, SHA-256 `cd426f3bd733364ae441ffbf469a0f3cca64cba44f531476e9857e0ba14a83f1`).

## Independent R12 solo live recipes review (08abd33)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `dev` `092f117..08abd33` (`08abd337f84f3870e48fdeb3ff01a4ca97af7217`, verified at `dev` `f31f4f0`).
- **Verdict:** **`CHECKPOINT APPROVED`** (no blocking findings).
- **Writer evidence verification:** Confirmed `.qa-evidence/WP21/live-recipes-08abd33/evidence.sha256` manifest digest and all **28/28** listed artifact digests on disk.
- **Independent verification performed:**
  - Clean archive of `dev` `f31f4f0`: cold import passed; full GUT passed **468/468 (20,409 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**277** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `08abd33:tests/unit/test_profile_progression.gd` onto base `092f117` failed as expected before `ProfileCodexPanel.configure_recipe_sidebar()` and live recipe sidebar integration existed.
  - Native `Windows Dev` fixture (`wp21_codex_probe.tscn`) executed in both `live-recipes` and default `preparation` modes across headless and `960x540` rendered runs: all 4 runs passed with byte-identical headless/rendered receipts (`live-recipes` confirming `unknown_recipes=0`, `clock_advanced=true`, `panel_commands=0`, `ground_moved=true`, `inspection_writes=0`; `preparation` confirming `fresh_runes=3`, `established_runes=5`, `generation_unchanged=true`). Visually inspected `live-recipes-rendered/live-recipes.png` and `preparation-rendered/preparation.png`, confirming the right-anchored `Known recipes` panel leaves the left arena ground visible and clickable, hides `_recipes_button` cleanly while open, never overlaps `End run`, and keeps combat live.
  - Independent adversarial probes (`adv_r12_dev.gd`, 4 WP21 checks): confirmed lazy sidebar instantiation, fresh profile showing `No recipes discovered.` with hidden tabs while ticks advance (`1 -> 6`), clean return to preparation, non-recipe rune discovery (`R04`) not leaking into the recipe list, and non-overlapping `1280x720` button layout (`Recipes` `[870..1012]` vs `End run` `[1030..1240]`).
- **Scope limits retained:** Covers solo in-run personal recipe inspection only; cooperative in-run inspection and broader discovery producers stay in downstream WP21 checkpoints.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `dev-f31f4f0/gut-unit.xml` | `169bdf2d7e39f00ba0eb771b6b8afc0e7f4a1e8af19c2c77351bf00da3f38315` |
| `dev-f31f4f0/player-manifest.txt` | `9fec81b83df8d70a58395880bcadfdda4a122f5865776efa22c1467a69b84683` |
| `dev-f31f4f0/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `wp21-live-recipes/live-recipes-headless/receipt.json` | `32237001918b26a9a46982c797a8365166a67be1c930d0d76889129dd11814cf` |
| `wp21-live-recipes/live-recipes-rendered/receipt.json` | `32237001918b26a9a46982c797a8365166a67be1c930d0d76889129dd11814cf` |
| `wp21-live-recipes/live-recipes-rendered/live-recipes.png` | `e58dd786276264b3663c269ee16e3e6dd29a1b4fa9bc4c6763d63812ba066827` |
| `wp21-live-recipes/preparation-rendered/receipt.json` | `a24f9d78da9fb72b905aa9dbd3d2c6b5eebc415d2e644ad17067333b7b198237` |
| `wp21-live-recipes/preparation-rendered/preparation.png` | `abd997794a4d497a4faa4ec7b1cb08ccbf2a4800eba69dd623dc4464d87e6874` |
| `negative-counterexamples/wp21-live-recipes.log` | `9440200560a10e1a5fd2825ec08c7b0e154afcd8e67e4de0909ac3345ccef443` |
| `adversarial-probes/dev-f31f4f0.log` | `07927486899bc3cef838f2467a7ba581858701e4bdcd1e42e02c9255fda7356a` |
