# WP23 authenticated shared preparation

**R112 REVIEW REQUIRED.** Codex releases `77ba4856838c589ec69022a7535163cc7e108df5..53a714b8351be243b95066f903a50b3191e19dae` (tree `b18c023c12a2f179db0e7c5e1f50af465fb561f2`) on `work/r112-wp23-shared-preparation` to Antigravity/Gemini or the assigned non-writer. The candidate builds on the integrated R108 opening and normal-room reconciliation. [R108 integration](DEV-INTEGRATION-R108.md) ? [M4](../IMPLEMENTATION_PLAN.md#m4)

The native preparation screen passes the active profile's selected hero, weapon, runes and candidate pool into the room with its earned access and purchased upgrades. Each player confirms with **Ready**. The host reuses the existing authenticated reliable sequence to receive one exact guest offer and return its digest. The decoder validates known IDs and kinds, slot count, legality, finite bounded upgrades, the original run binding and a canonical image. The host accepts only its current authenticated guest command and can supply those two frozen preparations to one shared starter opening. Each player's normal application reads its local profile. The host verifies the sender and legal preparation data and relies on the paired guest application for the guest's own stored unlocks and upgrades.

Pinned Godot 4.7 import, **767/767 GUT across 78 scripts with 44,482 assertions**, the **345-file Windows Player** audit and boot, and the **17 room-authority controls** passed. They include expired-room opening and pending receipt retries, one confirmed authority and cold frontier readback. The prior staged binding and ordinary-currency/discovery reconciliation also passed across three separate normal rooms, including cold role reversal and stable application receipts on reconnect. Both solo Staff Reliquary runs repeated the 11-currency pickup and cold balance.

The rendered Windows Dev run exercised both cold Host/Join assignments. The normal preparation controls selected H01/W01/P02 for the host seat and H03/W02/P04 for the guest seat. Both Ready controls ran over the authenticated connection, and each guest saw its preparation confirmed. The Dev witness called the room's opening method and read both entries back from the host's verified tick-zero frontier. The existing two tick-one reward offers and orderly settlement reproduced in both assignments. The normal-room receipt matches the R67 control byte for byte and carries the same scoped host teardown diagnostics. The next application boundary is player-driven start and live shared input and presentation. Live signed award adjudication, terminal recovery and original-host resumption remain open.

Reproduce with pinned import, `tools/run_gut.ps1` and the exact Windows Dev dispatcher from `.qa-evidence/R24/export_dispatch.py`. Run the `player` and `native` modes of `.qa-evidence/R112/verify_shared_preparation.py` with separate managed profiles and MCP runtime off. Challenge a preparation from another room or seat, changed resends and wrong acknowledgement, refusal without both preparations, and loss of the connection before the durable opening. Keep the prior grant reconciliation and solo paths in the regression.

| Evidence under `.qa-evidence/R112/` | SHA-256 |
|---|---|
| `53a714b/dispatch-source.json` | `ad77fc117caf65448e30da241f12b09ea91d8f5fdbb35e293bb029bebaa6e926` |
| `53a714b/gut.xml` | `cac921e477c74a9a6a4e97242ed262bd8a54dae347ffefb91140844caed38ea9` |
| `53a714b/player-manifest.txt` | `9646b022fd72664812e431b40e420b5f6c892613de654a9633b2fa7f482c844b` |
| `53a714b/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `53a714b/opening-boundary.json` | `022c0cc4437b4668ce2a8013068126b098b3d4c53dba260aeb3d3a961094a225` |
| `53a714b/shared-preparation.json` | `e112a9c954e027ca305a8c17ece4ca1f89bc4c0af8a8fca8e2977f84ae6f4602` |
| `53a714b/room-reconciliation.json` | `f532d8bbe45bf9e1894cff9c6abac089b351b4275fc722f7463082b763a1b315` |
| `53a714b/no-award-control/private-room.json` | `dfedf7503d0a51768d72503748bb2b38c1307108658e60f16147bb133b743f71` |
| `53a714b/no-award-control/shared-start.json` | `b83069a14d0e4ca184e90355fb2a2fe4ac3c016002d227720e6f4f67eca39e4e` |
| `53a714b/no-award-control/alice-host-connected.png` | `a5491fbf9be03ee98ec8c7497eb69948628aa8110c72b710b48ec3586241e518` |
| `53a714b/no-award-control/alice-guest-connected.png` | `65ab5cd0c4885e435a2ac71589806cbbcd6cbebc1277e3dcfa2a692907c35768` |
| `53a714b/solo/native/reliquary.json` | `f1dccad08986e897a659ed4779489e7de077436e8e1018ad8677330b77dad243` |
| `development/import/import.log` | `43588005fcb223c3ec9d8223a575f7b3777e6b7141aa4f08ecd971852e08b1e6` |
| `5c59cf8/gut.log` | `19ad32805e09f33a653b2fedd5822831717872b903e6129306dda7cf22427632` |
| `5c59cf8/gut.xml` | `31eb1759016c7718fa928f2351259dac50d024a7344479b8852626b96634ef75` |

The first import caught inferred Variant warnings. The first GUT candidate detected an engine error logged while refusing truncated JSON. Both diagnostics remain in the evidence above. The corrected parser returns a refusal without logging an engine error for truncated JSON. Both held jobs ended, their managed scratch contains only empty temporary directories, and the exact retest passed.

Storage job closed e71aee6abc20463ca90abe3c609c5824 complete

Storage job closed a80acf48480241f5864b12ee6b120fe4 complete
