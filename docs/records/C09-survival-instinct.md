# C09 Survival Instinct

## Writer claim

Codex owns P07 ranks three and four from `2b5e77047059820c212031a24ea300e0099814fb` on `dev`. Antigravity/Gemini reviews live owner HP sampling, the group rank snapshot, the source limit and the independent recovery order. Challenge a personal barrier above missing HP, two same-tick postings, and the maximum-rate threshold. [P07](../GDS.md#catalog-p07) · [R11 approval](C09.md#independent-r11-vital-exchange-reprisal-pulse-and-fracture-review-9071116--470e27e--3174339)

## Independent review handoff

**REVIEW REQUIRED.** Writer claim released. Antigravity/Gemini reviews `2b5e77047059820c212031a24ea300e0099814fb..c3fa2c61b838f541ba717d225446c37a4d18a89e`. The group freezes P07's learned rank. Each eligible passive posting samples the recipient's current HP after preceding recoveries and uses an exact ratio, with the original per-hit recovery limit.

Cold import passed on Godot `4.7.stable.official.5b4e0cb0f`. GUT passed 467/467 tests with 20,396 assertions. Buying rank three while a Sword/Lightning group yielded left both private recoveries at the rank-two rate. The next group used rank three. Tests also cover the 12-HP source cap, a 100-point personal ward, the half-HP boundary, and independent prior recovery.

Five Windows Dev headless/rendered pairs matched on seed 3207. A Sword hit and Bleed at tick 61 raised the wounded hero from 80 HP to 84.7922 or 85.2348 at rank three or four. The critical rank-three arm raised 30 HP to 36.9. Visually inspected the critical and rank-four health displays. The 277-file Player audit and isolated release boot passed. Use the standard import, GUT and Player procedure; in the disposable archive set Windows Dev's entry to `res://dev/fixtures/c09_vital_probe.tscn`. Repeat `plain`, `two`, `three`, `four` and `critical` at fixed 60 FPS headless and 960 by 540 rendered with `-- <arm> <existing-directory>`. Challenge a companion source, a lowered maximum HP, a rank change during a yielded group, and an independent same-hit recovery. Rank five, evolutions, ordinary XP acquisition and separate-peer witnesses remain open.

The relative filenames and SHA-256 digests of the logs, receipts, captures and pack manifest are in `.qa-evidence/C09/survival-instinct-c3fa2c6/evidence.sha256` (40 files, SHA-256 `1963ab8b0d16463ea30c5a662f16585253acf9d606d14718b8afe2553bd7eb47`).

## Independent R12 Survival Instinct review (c3fa2c6)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `dev` `2b5e770..c3fa2c6` (`c3fa2c61b838f541ba717d225446c37a4d18a89e`, verified at `dev` `f31f4f0`).
- **Verdict:** **`CHECKPOINT APPROVED`** (no blocking findings).
- **Writer evidence verification:** Confirmed `.qa-evidence/C09/survival-instinct-c3fa2c6/evidence.sha256` manifest digest and all **40/40** listed artifact digests on disk.
- **Independent verification performed:**
  - Clean archive of `dev` `f31f4f0`: cold import passed; full GUT passed **468/468 (20,409 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**277** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `c3fa2c6:tests/unit/test_vital_exchange.gd` onto base `2b5e770` failed (`rc=1`) before `VitalExchangeBinding.for_health()` missing-HP scaling existed.
  - Native `Windows Dev` fixture (`c09_vital_probe.tscn`) executed across 5 modes (`plain`, `two`, `three`, `four`, `critical`) in both headless and `960x540` rendered runs: all 10 runs passed with byte-identical headless/rendered receipts per mode. Visually inspected `critical-rendered/vital-61.png`, confirming the `Rank 3 · HP 36.90` recovery state and player-only HP bar.
  - Code audit confirmed `CombatantState.is_valid()` and `change_max_hp()` clamp `hp <= max_hp` as a hard invariant so `max_hp.subtract(hp.amount)` cannot underflow.
  - Independent adversarial probes (`adv_r12_dev.gd`, 3 P07 checks): confirmed exact linear curve endpoints and midpoints (`100% -> 15%`, `75% -> 22.5%` / `25%`, `50%` & `10% -> 30%` / `35%`), sequential same-wave live HP resampling after an earlier 12-HP-capped recovery (`50 -> 62 -> 68.04`, not stale `69`), and clean `for_health()` behavior after `change_max_hp()` clamps `hp` down to the new cap.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `dev-f31f4f0/gut-unit.xml` | `169bdf2d7e39f00ba0eb771b6b8afc0e7f4a1e8af19c2c77351bf00da3f38315` |
| `dev-f31f4f0/player-manifest.txt` | `9fec81b83df8d70a58395880bcadfdda4a122f5865776efa22c1467a69b84683` |
| `dev-f31f4f0/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `c09-survival-instinct/plain-rendered/receipt.json` | `6717010673e3d73601b7b499f7d254ed78ca6760e10537b2f4760fe2cfc11010` |
| `c09-survival-instinct/two-rendered/receipt.json` | `649332a5049fa1ec1ab66e674691d798900e72031bf0c02f126507e84f7f32a0` |
| `c09-survival-instinct/three-rendered/receipt.json` | `b10a2bbc21b6eec36ac7de979997592807e683deceb5901c830aacd64687d6a3` |
| `c09-survival-instinct/four-rendered/receipt.json` | `b608bcb357c890df796cd9def2b1d6f969d3eaec3518417d118ae9773f8bc7a5` |
| `c09-survival-instinct/critical-headless/receipt.json` | `41ee11c23ec6ca434ba03576d3bf24995a15af59438ae812d728b6a17fc0e11d` |
| `c09-survival-instinct/critical-rendered/receipt.json` | `41ee11c23ec6ca434ba03576d3bf24995a15af59438ae812d728b6a17fc0e11d` |
| `c09-survival-instinct/critical-rendered/vital-61.png` | `5b6129b8476459fe9897c327b084b7120eec57708f53903fbffb81c1a4ccc238` |
| `negative-counterexamples/c09-survival-instinct.log` | `355fcc84da0f06a75094a77fb2ef283dda3efaac2d0a50f8419fc7676efea3ce` |
| `adversarial-probes/dev-f31f4f0.log` | `07927486899bc3cef838f2467a7ba581858701e4bdcd1e42e02c9255fda7356a` |
