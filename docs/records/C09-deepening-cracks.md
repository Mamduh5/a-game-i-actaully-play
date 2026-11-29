# C09 Deepening Cracks

## Writer claim

Codex owns P08 ranks three and four on `dev` from `43c333205362e60e9c1c7c07399314d46dd95a0d`. Antigravity/Gemini independently reviews the owned stock calculation, its pre-wave mitigation and native Sword witness. The rank-one and rank-two foundation is approved at `3174339`. Challenge a refresh across ranks, another owner's cap contribution, and the inclusive expiry. [P08](../GDS.md#catalog-p08) · [R11 approval](C09.md#independent-r11-vital-exchange-reprisal-pulse-and-fracture-review-9071116--470e27e--3174339)

## Independent review handoff

**REVIEW REQUIRED.** Writer claim released. Antigravity/Gemini reviews `43c333205362e60e9c1c7c07399314d46dd95a0d..51ca82f6bd0966bc0cd536c181ce100bbfaea5a0` on `dev`. This range covers the P08 rank-three and rank-four stock curves and their witnesses. It uses the R11-approved Fracture path. Total Exposure, both evolutions, ordinary XP acquisition and separate-peer witnesses remain open.

- Cold import passed on Godot `4.7.stable.official.5b4e0cb0f`. GUT passed 463/463 with 20,324 assertions. A rank change reprices the applying owner's stock on refresh, preserves a prior private snapshot, and allows a later-expiring stock to contribute its original reduction after the other owner expires. The rank-four stock restarts at 8% after expiry.
- Four Windows Dev headless/rendered pairs matched on seed 3207. The rank-three and rank-four arms selected actual reward offers, struck an armored creature on ticks 1, 61, 121 and 181, and ended at 357.150513 and 356.829616 HP respectively. Rank two ended at 379.61039 HP on its second hit. The covered creature remained at 400 HP and hidden. Visually inspected the rank-three and rank-four tick-181 cues and the covered control. The 277-file Windows Player exclusion audit and release boot passed.
- Reproduce using the same pinned cold import, GUT and Player procedure. In a disposable archive change the Windows Dev entry to `res://dev/fixtures/c09_fracture_probe.tscn`. Run `two`, `three`, `four` and `covered` with `--headless --fixed-fps 60 -- <arm> <existing-directory>` and at 960×540. Challenge the second and third marginal contributions, a simultaneous teammate hit, a stale snapshot across refresh and the inclusive 180-tick expiry.

The relative filenames and SHA-256 digests of the logs, receipts, captures and pack manifest are in `.qa-evidence/C09/deepening-cracks-51ca82f/evidence.sha256` (35 files, SHA-256 `0e2fadbca4651aa7f5e81785c1d7b3cf4b2d312011dcacd35a2e406f0a2f7370`).

## Independent R12 Deepening Cracks review (51ca82f)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `dev` `43c3332..51ca82f` (`51ca82f6bd0966bc0cd536c181ce100bbfaea5a0`, verified at `dev` `f31f4f0`).
- **Verdict:** **`CHECKPOINT APPROVED`** (no blocking findings).
- **Writer evidence verification:** Confirmed `.qa-evidence/C09/deepening-cracks-51ca82f/evidence.sha256` manifest digest and all **35/35** listed artifact digests on disk.
- **Independent verification performed:**
  - Clean archive of `dev` `f31f4f0`: cold import passed; full GUT passed **468/468 (20,409 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**277** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `51ca82f:tests/unit/test_combat_fracture.gd` onto base `43c3332` failed (`rc=1`) before rank 3/4 progressive `REDUCTION_BY_RANK` tables existed.
  - Native `Windows Dev` fixture (`c09_fracture_probe.tscn`) executed across `two`, `three`, `four`, and `covered` in both headless and `960x540` rendered runs: all 8 runs passed with byte-identical headless/rendered receipts per mode. Visually inspected `four-rendered/fracture-181.png`, confirming the Fracture cue on the armored target and absence of an ordinary enemy overhead HP bar (`092f117`).
  - Independent adversarial probes (`adv_r12_dev.gd`, 3 P08 checks): confirmed exact rank-3 (`750/1650/2700` bps, capped at 3 stacks on 4th hit) and rank-4 (`800/1800/3000` bps) curves, mid-fight rank upgrade repricing (`rank 2 1-stack 750 -> rank 4 2-stack 1800`), multi-owner shared 30% cap (`3000`) with independent owner expiry preserving the surviving owner's full stock, and `CombatFracture.copy()` deep isolation.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `dev-f31f4f0/gut-unit.xml` | `169bdf2d7e39f00ba0eb771b6b8afc0e7f4a1e8af19c2c77351bf00da3f38315` |
| `dev-f31f4f0/player-manifest.txt` | `9fec81b83df8d70a58395880bcadfdda4a122f5865776efa22c1467a69b84683` |
| `dev-f31f4f0/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `c09-deepening-cracks/two-rendered/receipt.json` | `9eae68c71b10bf2700b20e09d4d8710c77596bf3f04ac171d0cd9815d3482466` |
| `c09-deepening-cracks/three-rendered/receipt.json` | `e9e6bc9700818fbf4667757ca6293cc4b9f9062413d6acb8c281dde86c4e9b21` |
| `c09-deepening-cracks/four-headless/receipt.json` | `ca54bddc8f6f7507b6f3b7d7c587f67a3306ec64738a6aa0e6550ac93e447966` |
| `c09-deepening-cracks/four-rendered/receipt.json` | `ca54bddc8f6f7507b6f3b7d7c587f67a3306ec64738a6aa0e6550ac93e447966` |
| `c09-deepening-cracks/four-rendered/fracture-181.png` | `f415fc91185f2f9977c911fe44503a8f2b3c126587d71735a37bed74312f2aab` |
| `c09-deepening-cracks/covered-rendered/receipt.json` | `ee3d7d13765c6cdb7d94a34ff635a199fdd6f5b26f5260f6fff20c2cd57d7f6b` |
| `negative-counterexamples/c09-deepening-cracks.log` | `81d4ef7d7457d30e247771efda508ab8312125abc35661ecb000199ad8a77ea4` |
| `adversarial-probes/dev-f31f4f0.log` | `07927486899bc3cef838f2467a7ba581858701e4bdcd1e42e02c9255fda7356a` |
