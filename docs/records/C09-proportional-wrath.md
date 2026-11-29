# C09 Proportional Wrath

## Writer claim

Codex owns P12 ranks three and four from `b8507261f684ea6188202acb5484316362a65775` on `dev`. Antigravity/Gemini reviews the Reprisal rule, its settled component receipts and the native witness. Challenge full absorption, mixed HP and barrier loss, prevention, overkill and a capped hit. [P12](../GDS.md#catalog-p12) · [R11 approval](C09.md#independent-r11-vital-exchange-reprisal-pulse-and-fracture-review-9071116--470e27e--3174339)

## Independent review handoff

**REVIEW REQUIRED.** Writer claim released. Antigravity/Gemini reviews `b8507261f684ea6188202acb5484316362a65775..2b5e77047059820c212031a24ea300e0099814fb`. The pulse reads only the triggering hit's posted hostile HP and absorbed barrier debits. Cold import passed on Godot `4.7.stable.official.5b4e0cb0f`. GUT passed 465/465 tests with 20,351 assertions. A 19-point physical hit against armor plus 1,000 immune magical damage counted exactly 9.5 settled points, with four absorbed by a ward. A lethal 1,000-point hit counted just three points on a hero with three HP. Rank four also stopped at the 50-point damage budget on a full-health hero.

Six Windows Dev headless/rendered pairs matched. At tick 19 a 16-point barrier-only hit returned 13.92 magical damage at rank three and 14.88 at rank four. Across barrier and HP a 25-point hit returned 15. The 80-point hit reached the rank-three cap of 18. Moving outside the warned impact preserved HP and barrier and produced zero pulses. The mixed-hit and evasion captures were visually inspected. The 277-file Windows Player exclusion audit and isolated release boot passed.

Use a clean archive, isolated profiles and MCP runtime off. Run the repository import, full GUT and Player export/audit/boot. In the disposable archive select `res://dev/fixtures/c09_reprisal_probe.tscn` as Windows Dev's entry. Run `two`, `three`, `four`, `mixed`, `capped` and `wrath-evade` with `--headless --fixed-fps 60 -- <arm> <existing-directory>` and rendered at 960 by 540. Challenge fractional debits, several barriers and the distinction between the winning hit and other damage in its group. Rank five, evolutions, ordinary XP acquisition and separate-peer play remain open.

The relative filenames and SHA-256 digests of the logs, receipts, captures and pack manifest are in `.qa-evidence/C09/proportional-wrath-2b5e770/evidence.sha256` (45 files, SHA-256 `5d80b70a984715bb72aed9c295978b8f01563926ff3871a0ac436320f02e9337`).

## Independent R12 Proportional Wrath review (2b5e770)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `dev` `b850726..2b5e770` (`2b5e77047059820c212031a24ea300e0099814fb`, verified at `dev` `f31f4f0`).
- **Verdict:** **`CHECKPOINT APPROVED`** (no blocking findings).
- **Writer evidence verification:** Confirmed `.qa-evidence/C09/proportional-wrath-2b5e770/evidence.sha256` manifest digest and all **45/45** listed artifact digests on disk.
- **Independent verification performed:**
  - Clean archive of `dev` `f31f4f0`: cold import passed; full GUT passed **468/468 (20,409 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**277** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `2b5e770:tests/unit/test_reprisal_pulse.gd` onto base `b850726` failed (`rc=1`) before `ReprisalRule.damage_for()` proportional wrath scaling existed.
  - Native `Windows Dev` fixture (`c09_reprisal_probe.tscn`) executed across 6 modes (`two`, `three`, `four`, `mixed`, `capped`, `wrath-evade`) in both headless and `960x540` rendered runs: all 12 runs passed with byte-identical headless/rendered receipts per mode. Visually inspected `mixed-rendered/reprisal-19.png` and `wrath-evade-rendered/reprisal-19.png`, confirming the purple Reprisal Pulse ring on mixed ward/HP loss vs intact ward and zero retaliation on evasion.
  - Independent adversarial probes (`adv_r12_dev.gd`, 2 P12 checks): confirmed exact integer, fractional mixed (`7.5 + 2.5 = 10.0 -> 13.2` at rank 3), and 50-point capped (`80` loss == `50` loss -> `18` at rank 3, `21` at rank 4) damage scaling, zero retaliation on prevented hits, 60-tick cooldown enforcement, and fresh per-hit loss calculation after cooldown without stale carry-over.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `dev-f31f4f0/gut-unit.xml` | `169bdf2d7e39f00ba0eb771b6b8afc0e7f4a1e8af19c2c77351bf00da3f38315` |
| `dev-f31f4f0/player-manifest.txt` | `9fec81b83df8d70a58395880bcadfdda4a122f5865776efa22c1467a69b84683` |
| `dev-f31f4f0/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `c09-proportional-wrath/two-rendered/receipt.json` | `cbc254b28841efca30188e63e46cf869c7428ad52b1cd9705724b935ae3155df` |
| `c09-proportional-wrath/three-rendered/receipt.json` | `b909c0084255db0866d922f6c2e9310e4d65ac0e82971d7093883ce22db46f85` |
| `c09-proportional-wrath/four-rendered/receipt.json` | `a54b47f4908cbbf4771949848b5ec4205fdead4ce0270a9b37456fedad515be1` |
| `c09-proportional-wrath/mixed-headless/receipt.json` | `19c4f219a5856b2f481167320e3f5fed1b3ad75ba872601c2d453f1e64bf88cf` |
| `c09-proportional-wrath/mixed-rendered/receipt.json` | `19c4f219a5856b2f481167320e3f5fed1b3ad75ba872601c2d453f1e64bf88cf` |
| `c09-proportional-wrath/mixed-rendered/reprisal-19.png` | `0547f802fcfda319487ff6cce4750cd082ce4cd86d3746be374693de58225bc3` |
| `c09-proportional-wrath/capped-rendered/receipt.json` | `be877039e08ef985ca18aec35551022880fbb10912d8b54b0b98de4188b4dc37` |
| `c09-proportional-wrath/wrath-evade-rendered/receipt.json` | `2be5dd04a23a0e9156712ec9428a7945d9d873d8f4d7080b0f2a3f532ae5b1d4` |
| `c09-proportional-wrath/wrath-evade-rendered/reprisal-19.png` | `784de79b2799dc71e456b0531ee97e4eb5be7ad6b82e82a2837a2e3c8a47e40a` |
| `negative-counterexamples/c09-proportional-wrath.log` | `bc23c7587bf9173eb38a427272bd8ac3440331d2ad5685d6c11098d2da45be1b` |
| `adversarial-probes/dev-f31f4f0.log` | `07927486899bc3cef838f2467a7ba581858701e4bdcd1e42e02c9255fda7356a` |
