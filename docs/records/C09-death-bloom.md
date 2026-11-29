# C09 Death Bloom

## Writer claim

Codex owns P09 ranks one and two on isolated `work/c09-death-bloom`. Antigravity/Gemini independently reviews after writer verification. The candidate uses the approved WP09 combat frontier, WP19 reward selection and WP32 encounter interfaces. The P07, P08 and P12 review ranges retain their exact candidates. [Death Bloom](../GDS.md#catalog-p09) · [Causal groups](../TDS.md#tds-groups) · [C09](../IMPLEMENTATION_PLAN.md#c09)

**IMPLEMENTED — VERIFICATION PENDING** on `cb3ffe5c87228c7546862c12927d8598516be066..69e6473732438e05794da7694d2a4a5687dda230`. Each eligible player-credited creature defeat emits a burst from that creature's primary body. The settled realm geometry limits reach, clips blocked paths and admits each reached creature at most once per burst. A descendant increments its branch's amplification through a 75% cap. Each genuine later elimination can continue the chain at the cap. Independent kills start at their base value. The burst, attribution and terminal result publish when the immediate descendants finish. A valid already committed Bleed can trigger a burst while its owner is down, using the last active rank.

## Verification queue

- Git whitespace, sidecar uniqueness and Dev resource references passed. An independent static check of the fixture layout confirmed one Sword root, six adjacent burst contacts and a wall between the first and second creatures. Arithmetic checks matched the two expected damage sequences. Godot import, GUT, Player and Dev exports, rendered behavior and performance remain unrun during R11.
- Source-only `git merge-tree --write-tree` checks composed `69e6473` with C24's `fffacbb` (tree `838cc720fd44c1a02ac0d8a0664f20b0418abf13`), WP25's `9d6565e` (tree `241b8d8bbe04d6bf9fd0f5f49f70f4ce98c549f0`) and C10's `38de4d7` (tree `6d3c11f6948104474575b5d73a591b90e8939356`). No branch ref moved. Runtime coexistence and each review remain open.
- Cold import and run GUT on the exact candidate with pinned Godot `4.7.stable.official.5b4e0cb0f`, isolated profiles and `GODOT_MCP_RUNTIME=off`. Run `tests/unit/test_combat_death_bloom.gd` and the full WP09, C02, C03, C07 and C09 regressions. Compare wave budgets one and 64. Expect seven eliminations and the child incoming damage sequences `12,15,18,21,21,21` and `16,20,24,28,28,28`. Check the new root's reset, a missed covered path, compound shapes, an unlearned teammate's kill, an object broken by the owner, and rank gained while dead. Confirm an immediate qualifying burst can kill the Creator in the last survivor's lethal group. Repeat the zero-progress WP09 counterexample.
- Export `res://dev/fixtures/c09_death_bloom_probe.tscn` as the Windows Dev entry. Run `--headless --fixed-fps 60 -- <plain|one|two|covered> <capture-directory>` and repeat with a rendered 960×540 Compatibility window in separate existing directories. Match `C09_DEATH_BLOOM` receipts. Expect one elimination and zero cues for `plain`, seven eliminations and seven cues for `one` and `two`, and one elimination and one cue with cover. Inspect `death-bloom.png` and the ordinary Player exclusion audit. The fixture uses a local recipient codec round-trip. Separate native seats and deep-group timing require their own evidence.
- Owner-T04 values in the GDS are provisional. Expanding Bloom, rank four, Bloom Convergence, linked forms, complete legal acquisition and full catalog qualification remain open. Collect writer evidence before releasing the exact range to Antigravity/Gemini.

## R12 review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `b244745126775a36461cc84ac8033a51de70f7b5..8ee6f1d7b2cd13b28046b7bced4de3764624d375` on `work/c09-death-bloom`. The exact archive includes the independently approved and verified C24 integration. Earlier queue commits remain in its history.

- Pinned Godot 4.7 stable `5b4e0cb0f` passed cold import with isolated profiles and `GODOT_MCP_RUNTIME=off`, **464/464 GUT** with 20,495 assertions, the 279-file Windows Player pack exclusion audit and an isolated Player boot. GUT covers chain budget parity, continuation at the cap, a committed Bleed after its owner's death, and terminal order.
- The four Windows Dev arms above each matched between headless and 960×540 Compatibility. Both learned ranks eliminated seven creatures, including two descendants after the amplification cap was reached. Each arm emitted one burst per credited elimination. The plain arm dealt the weapon's single elimination with no burst. The covered arm emitted the first burst and left the next creature alive. The inspected frames showed the chain turn through the bend and the screened creature beyond its blocking wall.
- Challenge the chain with wave budget one and an independently eligible elimination at the capped end. Ranks three through five, forms, ordinary acquisition, separate native seats and deep-group timing remain open. C09 stays **IN PROGRESS**.

| File under `.qa-evidence/R12-writer/c09-8ee6f1d/` | SHA-256 |
|---|---|
| `gut.xml` | `d713a1f936e71aec6c0743cfd5c94b23f8e61f8bde4c0f045e0b0fed4859d525` |
| `player-manifest.txt` | `2eba6e1a02941a4d381d8df3951390651a5cee5a352b3ceb762294182af7476d` |
| Plain `receipt.json` (both modes) | `69df8a6de9d53b0a84f65c69e4e741c0d5fdaba51255d2b0bde5ca7fcbb1e588` |
| Rank one `receipt.json` (both modes) | `b748c2cd867c77f4ebf38ce74301746cc2b6de18106d31c76fb3c8eb0c772051` |
| Rank two `receipt.json` (both modes) | `9d6cf492bb9bdb5ab60f04d035ea57952c643918167ffeec23081cbd774479c8` |
| Covered `receipt.json` (both modes) | `110ff9b720e7a9e8011af40850587aa448b4ba11c33987f7028d15ea7f76afde` |
| `one-rendered/death-bloom.png` | `071a669a82409d4f613cc562180e80ceb6925fcce4a0c8e3e100a8e12b34c278` |
| `covered-rendered/death-bloom.png` | `7bbc0e875e216f7e78bb2332f830f921399acc09b53743f1043854495b544233` |

## Independent R12 Death Bloom review (8ee6f1d)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `work/c09-death-bloom` `b244745..8ee6f1d` (`8ee6f1d7b2cd13b28046b7bced4de3764624d375`).
- **Verdict:** **`CHECKPOINT APPROVED FOR INTEGRATION`** (no blocking findings).
- **Writer evidence verification:** All 4 tracked digests under `.qa-evidence/R12-writer/c09-8ee6f1d/` matched on disk.
- **Independent verification performed:**
  - Clean archive of `8ee6f1d`: cold import passed; full GUT passed **464/464 (20,490 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**279** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `8ee6f1d:tests/unit/test_combat_death_bloom.gd` onto base `b244745` failed as expected before `CombatDeathBloom` existed.
  - Native `Windows Dev` fixture (`c09_death_bloom_probe.tscn`) executed across all 4 arms (`plain`, `one`, `two`, `covered`) in both headless and `960x540` rendered runs: all 8 runs passed with byte-identical headless/rendered receipts per arm. Visually inspected `one-rendered/death-bloom.png` and `covered-rendered/death-bloom.png`, confirming the 7-ring cascade along the open L-formation and immediate termination at the solid cover wall.
  - Independent adversarial probes (`adv_r12_c09_bloom.gd`, **4/4** checks, 0 script errors): confirmed rank 1 (`12 -> 15 -> 18 -> 21`) and rank 2 (`16 -> 20 -> 24 -> 28`) cascade amplification tables up to `MAX_CASCADE_STEP = 3`, five-enemy chain continuation at the capped damage (`21`) stopping cleanly on a damaged survivor (`100 -> 79`), solid cover line-of-sight blocking, and zero bloom on enemy-only kills.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `c09-bloom-8ee6f1d/gut-unit.xml` | `bcb4cc8d1b7847d1ece99a998d5ead98616cdcbf80bf86b7efe22ad4acf3241c` |
| `c09-bloom-8ee6f1d/player-manifest.txt` | `3f25af3f7205eb31aa8778e766b1232d606b23a2decdbcddebe0f1563e524b46` |
| `c09-bloom-8ee6f1d/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `c09-death-bloom/plain-rendered/receipt.json` | `b0a32e696b05d1c8efb32524a235e7d080bfcb9ec37a3a60bc7f7c139480a357` |
| `c09-death-bloom/one-headless/receipt.json` | `64c4e90356fd3dd229556fe30d12fe3e9d9d2ac77be30cdbda6b49fe9849e8c6` |
| `c09-death-bloom/one-rendered/receipt.json` | `64c4e90356fd3dd229556fe30d12fe3e9d9d2ac77be30cdbda6b49fe9849e8c6` |
| `c09-death-bloom/one-rendered/death-bloom.png` | `071a669a82409d4f613cc562180e80ceb6925fcce4a0c8e3e100a8e12b34c278` |
| `c09-death-bloom/two-rendered/receipt.json` | `fdbe100390407638cba123063d4145f4a0d864054c3d7835c97f50835dc1be34` |
| `c09-death-bloom/covered-rendered/receipt.json` | `23b4bc49fc840a941a8632e729030aa62bd0c83a2115d2d1984a62fb170acbb1` |
| `c09-death-bloom/covered-rendered/death-bloom.png` | `7bbc0e875e216f7e78bb2332f830f921399acc09b53743f1043854495b544233` |
| `negative-counterexamples/c09-death-bloom.log` | `5bdce18840ef864ceaa8c0e407dad6b483078d34f73f4b67bd4c2c7c0686e1c2` |
| `adversarial-probes/c09-bloom.log` | `c5d58726eddf80322a1493a82b7c1f21e2c78f10efe45cca8877cef8d3bc4006` |
