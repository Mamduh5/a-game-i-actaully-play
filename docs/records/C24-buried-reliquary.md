# C24 concealed Buried Reliquary

**REVIEW REQUIRED.** Codex owns the normal solo clue and reveal boundary on `work/r50-c24-buried-reliquary`. Base `c9860605bf97bfa96e49981fa107f82c13a7258d`, candidate `0a8d7bee4bab54e0e4b2480e84f83c556c72e6dd`, tree `ac14ebb32a6927f186284ce4129af29bf8bc3a0d`. Antigravity/Gemini independently reviews the interaction, projected clues and versioned replay.

The normal Forgotten Lands opening can place a visible clue at an authored route-safe pocket. Point within 10 units of it and interact within 36 units with clear sight. The concealed object has no collider or target before reveal. Reveal reserves the authored position and yields to existing rescue and Vault handling. The revealed cache uses its authored magic damage mask and existing 11-currency pickup. Version four opts into the clue. Versions one through three preserve their saved layouts. The position and reaches are provisional under OWNER-T04 and GDS §16.1. [Object rules](../GDS.md#gds-environment) · [Landed regional placement](DEV-INTEGRATION-R46.md)

## Writer verification

- Exact candidate passed pinned Godot 4.7 import and 671/671 GUT. The expected JUnit inventory matched all 73 scripts and 671 cases. The 327-file Windows Player export passed the release manifest audit and boot. The tests exercise closed-input pointer and wall rejection, one reveal, authored magical damage, a paid Staff cast and old recipe reopening.
- The Dev export at `34b82f1ef79596088ec34b4cd85992fb3efa7d46` has identical production, project, export and Dev fixture inputs. In both headless and rendered modes, seed three used normal preparation, Interact, Target and Staff combat. The headless cache broke at tick 513 and collected at 514. The rendered cache broke at 514 and collected at 515. The balance rose from 12 to 23, and each fresh-process replay ended at its exact pickup tick with 23. The rendered captures show the clue and hint, the revealed cache and the paid collection. Reproduce with `.qa-evidence/R50/run_reliquary_native.py` and the exported Windows Dev build.
- The same runtime passed the existing regional break, stock pickup replay, ordinary opening, faction attack, learned Piercing and early Observatory regressions. The native clue route covers a controlled procedural seed, with older recipe, negative interaction and route checks supplied by GUT. Cooperative placement and owner playtest tuning remain outside this checkpoint.
- The first focused runs used an incompatible physical attack or read the Staff's paid cast after its automatic reveal-tick action. Their JUnit and logs remain in `verification/`, `corrected/` and `native-witness/`. The final test observes both the reveal and follow-up ticks.

### Independent challenge

Repeat a clear clue and a blocked or out-of-reach clue. Compare the pre-reveal collision and target set against the reveal tick and try to interact twice. Check that the old saved recipe opens without the new clue, that ordinary magic damage reaches the intended object, and that repeating the saved pickup frame preserves the wallet and collider. Repeat a region transition with a candidate pocket near a route.

| File under `.qa-evidence/R50/` | SHA-256 |
|---|---|
| `final/gut.xml` | `540bca020cc8c08af1bf7e02645e61be7098395d5fcef1500eeaec0d72b6b9a3` |
| `final/player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `native-witness/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native-witness/native/reliquary.json` | `f1dccad08986e897a659ed4779489e7de077436e8e1018ad8677330b77dad243` |
| `native-witness/native/reliquary/rendered/reliquary-clue.png` | `a705754ecd150665adb4979015972d43d925f2d0220acab1c19c1c6af2045c3e` |
| `native-witness/native/reliquary/rendered/reliquary-revealed.png` | `6d8690e8bf16185606b2f721a3a53e6cd26e670a779896367b26971794315ae0` |
| `native-witness/native/reliquary/rendered/reliquary-collected.png` | `9cd96cdddbc61c8fcb88cd58f1b0071e5f6584212308f9b07c0dd6125759a02d` |
| `native-witness/native/regional-summary.json` | `3c17ceb45230d841973e77f52f93a07a48e1707bce24fd069a3cbf4edbc8fb81` |
| `native-witness/native/stock-replay.json` | `c815913759bb09c8e80efa2b177419ffce9b8d0c8cf22781cdd67e42e0885ab1` |
| `native-witness/native/ordinary-opening.json` | `d032c09dfad05951818b96956c11393583cfc85b344d6281f5b55ffe7899d336` |
| `native-witness/native/faction-supply.json` | `0cfdfd7caa8bddf71726f8ee0191eddd1d5f9563d791cedea0213eee11a860ac` |
| `native-witness/learned-headless/summary.json` | `954d63cbe08828b5baf16565b4d5c03fefea6a9d3faaa35a048d167c8a7afc77` |
| `native-witness/observatory-headless/summary.json` | `870aa9bcf43554f9a893dcb078dc2bd461e4cb179b8e589de5de45f127605a54` |

The three superseded GUT executions have stopped. Their durable diagnostics remain available and the final verification passed.

Storage job closed 6a3166d2dc5649cc91cc605a07200bf1 complete

Storage job closed 783a26d7ea9c422483df80aa2e46657d complete

Storage job closed bb2b67d7e6f84ec6928023572b92ca34 complete
