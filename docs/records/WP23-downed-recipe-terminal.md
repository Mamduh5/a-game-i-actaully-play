# WP23 Off-cadence room defeat after a downed recipe choice

**R178 APPROVED FOR INTEGRATION.** Both guest assignments passed on the reviewed composed source and kept the private receipt through resync and cold reopen. [Independent disposition](REVIEW-2026-12-07.md#independent-cooperative-movement-and-terminal-settlement)

**R178 REVIEW REQUIRED.** Codex releases `0b9684f8edb051f9e12a2d4934e3ee75c53c2403..50c87a2d208ee7dee1b34c799cb1f6001bf142fb` (tree `82c60448e3acdc43346d3a42d753c83b7eed2199`) on `work/r178-room-defeat` to Antigravity/Gemini. The managed checkout is `.qa-evidence/R178/defeat-room-worktree`. [R160 downed recipe disposition](REVIEW-2026-12-06.md#personal-recipe-and-summoner-witnesses) [R164 terminal clue](WP23-terminal-clue.md)

The exact pre-change `d10872485ae5ecd040338d5f90a0cc79772ba3b8` adds the Dev witness with the same production sources. The connected guest chose the recipe at zero HP and the original host confirmed the application and acknowledgement on tick 272. The host settled and displayed defeat with a visible clue at tick 304. The client stayed at active tick 303. The normal three-tick publication filter skipped the final tick, then the authority stopped advancing combat.

The correction publishes the final baseline and matching visible view reliably on the settled defeat tick. An authenticated resync can request a newer baseline at that same closed frontier. The shared display closes reward controls and preserves the defeat HUD when the host leaves. The existing terminal settlement runs before publication. The Creator victory transaction, authored clue acquisition and teammate spectator camera retain their separate gates.

Both rendered normal Host/Join assignments used the controlled signed recipe catalog. With Alice hosting, the guest went down at tick 183, the recipe settled at 199 and both displays reached defeat with the same clue at 239. With Bob hosting the cuts were 240, 256 and 296. Each connected guest requested a resync and received the same final tick and clue under a newer baseline. Host departure preserved the result. Four cold reopens reported clear ordinary activity. Only the original guest held recipe knowledge and the original issuer held the acknowledgement. Two additional rendered active-room arms preserved the original host and guest recipe selection contracts.

Pinned import and **815/815 GUT across 81 scripts with 49,527 assertions** passed. The **365-file Windows Player** exclusion audit and isolated boot passed. The first corrected Alice-hosted arm passed before the verifier attempted to reuse the same temporary paths for the opposite assignment. The final matrix created independent profiles for each assignment.

Repeat from the exact build with `.qa-evidence/R174/export_dispatch_pack.py`, `.qa-evidence/R178/verify_downed_defeat.py` and `.qa-evidence/R178/verify_active_recipes.py` under managed storage. Use the pre-change build with `--before` to challenge the missing cut. The R168 live-circle candidate overlaps the publisher. The [R179 preview](WP23-movement-defeat-composition.md) verified the combined movement and terminal paths. The R171 input and R172 terminal receipt candidates merge without a source conflict at these exact tips and retain their review gates.

| Evidence under `.qa-evidence/R178/` | SHA-256 |
|---|---|
| `d108724/downed-room-recipe.json` | `7ffcccc2d11a4ba10619e75b781638e462e208dead62756d6b589488f2985208` |
| `50c87a2/dispatch-source.json` | `0fd01ab1df752317faa2ba4c3e2e6bd985ea7574ee826b701130b08c73d15f0e` |
| `50c87a2/gut.xml` | `ad22b38e35aa7934ac71c08a216b91e70b4f1cd06b0ff953e4b0cda60f629424` |
| `50c87a2/player-manifest.txt` | `1edc43cf355271b244d24e920981dde959f43a922ac9e016fbfee48bfe26aecf` |
| `50c87a2/downed-matrix/downed-room-recipe.json` | `b00efcf1b0d2937f1d00a13568c99057c8024c6685225c88ee5f0a62b2c0af8f` |
| `50c87a2/downed-matrix/bob-hosts/guest-terminal.png` | `c21777b3f2f47ae4463b35464b38fe8fba111f01e3feab4f576100feed5f7b8f` |
| `50c87a2/active-recipes/signed-room-recipes.json` | `94102024dab425612f386495e174a1b3b0217110aeeaea1f3b095d715fa306e1` |
