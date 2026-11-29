# C08 Sharpsight Adaptive Prediction

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the P06 rank-three initial aim on `work/c08-adaptive-prediction` from `b244745126775a36461cc84ac8033a51de70f7b5`. Scope covered consecutive seat-local motion samples, bounded acceleration in the shared launch aim and opposing verification. The R11 rank-one and rank-two approval remains the foundation. [P06 and OWNER-T04](../GDS.md#catalog-p06) · [R11 linear prediction approval](C08.md#independent-r11-sharpsight-review-b88c502)

## R12 review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `b244745126775a36461cc84ac8033a51de70f7b5..12c97294805a067cb12d169d7d8e730ab4fecf60` on `work/c08-adaptive-prediction`. Production code is `c1dc3701fc57ab43428e492c9f90c7a5a37fc2e9`. Valid adjacent visible samples for the same target life supply the velocity change. Rank three caps acceleration at 0.5 units per tick squared and projects up to eight ticks of that change before a single refinement of the linear prediction. The previous linear fallback still handles incomplete observations.

- Pinned Godot `4.7.stable.official.5b4e0cb0f` passed cold import, **461/461 GUT** with 20,189 assertions, the 277-file Windows Player pack audit and isolated boot. GUT covers the acceleration cap, deceleration, reversal, missing samples, rank-two parity, and the existing Bow, Ink Dart and Spectral Lance launch consumers.
- All six Windows Dev arms produced identical headless and 960×540 Compatibility receipts for each scenario. Both rank two and rank three hit the initial stationary target. The rank-three shot launched at 61 and hit the accelerating target at 72, leaving 52 HP. Rank two missed that second shot and left 76 HP. In the rank-three dodge, the second shot used the same launch heading as the positive arm and missed after the target reversed. Both inspected tick-65 frames showed the same arrow trajectory with the target on opposite sides of it. The prior `lead`, `plain` and `dodge` logical receipts matched R11.
- The initial fixture assumed Sharpsight would appear on every offer. The final fixture finds it through the approved reward rotation on the controlled clock. The production code is the same on both commits.
- Reproduce with pinned cold import, full GUT and Windows Player audit under isolated profiles and `GODOT_MCP_RUNTIME=off`. Export Windows Dev using `res://dev/fixtures/c08_sharpsight_probe.tscn`. Run each of `adaptive`, `rank-two`, `adaptive-dodge`, `lead`, `plain` and `dodge` using `--headless --fixed-fps 60 -- <arm> <capture-directory>` and repeat rendered at 960×540 in fresh directories. Challenge forced displacement or temporary loss of visibility before a launch, and rank-three aim near the reach cap.
- The new native arms use controlled target motion and local recipient-codec replay. Ordinary XP acquisition, native Ink Dart and Lance witnesses, separate native seats, higher ranks and C08's other powers remain open.

| File under `.qa-evidence/R12-writer/c08-12c9729/` | SHA-256 |
|---|---|
| `gut.xml` | `7372b7eaa083698acc8492c1cc49932c12f1a8d432e48e712644096f267a7e0d` |
| `player-manifest.txt` | `fd799f479663e1d0fde528b4f38840c9db03a936f2a8294839faa9b7b95e70ee` |
| Adaptive `receipt.json` (both modes) | `89dafbd00791466993f063ae1dc9eeda05b5019bbde8099b314c946e22823c47` |
| Rank two `receipt.json` (both modes) | `6126207c1304508b61c3f0bce85cdf96c3d205048efc121b7d66a2833a9ee730` |
| Adaptive dodge `receipt.json` (both modes) | `fe570f8c476aa017594fec5444712ca6c0e6e94c63a2797431a1be11c575d514` |
| `adaptive-rendered/sharpsight-65.png` | `98e951a78cccaf3b321f1f1f522c3bad441b2b05b0743139069acdfeb2dc474d` |
| `adaptive-dodge-rendered/sharpsight-65.png` | `3c301878983174af5cee4623e7bf92d8cd019a87c1e44bee345477da8b106a5f` |

## Independent R12 Sharpsight Adaptive Prediction review (12c9729)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `work/c08-adaptive-prediction` `b244745..12c9729` (`12c97294805a067cb12d169d7d8e730ab4fecf60`).
- **Verdict:** **`CHECKPOINT APPROVED FOR INTEGRATION`** (no blocking findings).
- **Writer evidence verification:** All 4 tracked digests under `.qa-evidence/R12-writer/c08-12c9729/` matched on disk.
- **Independent verification performed:**
  - Clean archive of `12c9729`: cold import passed; full GUT passed **461/461 (20,184 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**277** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `12c9729:tests/unit/test_sharpsight.gd` onto base `b244745` failed (`rc=1`) before rank-3 adaptive acceleration lead and `previous_velocity` tracking existed.
  - Native `Windows Dev` fixture (`c08_sharpsight_probe.tscn`) executed across all 6 modes (`adaptive`, `rank-two`, `adaptive-dodge` headless + `960x540` rendered; `lead`, `plain`, `dodge` headless): all 9 runs passed with byte-identical headless/rendered receipts (`adaptive` hitting `[15, 72]`, `rank-two` missing the curved follow-up, `adaptive-dodge` proving fixed post-launch trajectory remains dodgeable). Visually inspected `adaptive-rendered/sharpsight-65.png` and `rank-two-rendered/sharpsight-65.png`, confirming the steeper downward lead pitch at rank 3 vs linear rank 2.
  - Code audit confirmed `StarterEncounter._observe_wave()` erases `seat.aim_samples[hit.target]` on forced displacement and `_targets()` resets both `velocity` and `previous_velocity` on nonconsecutive visibility ticks or replacement `life`.
  - Independent adversarial probes (`adv_r12_c08_adaptive.gd`, **4/4** checks, 0 script errors): confirmed rank 3 equals linear rank 2 at zero acceleration, curves ahead of rank 2 while clamping extreme acceleration strictly at `ADAPTIVE_ACCELERATION_LIMIT = 0.5`, falls back to linear rank 2 when `previous_velocity == null`, and falls back cleanly to settled `target` on rank 0, `NAN` speed, and uninterceptable targets.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `c08-adaptive-12c9729/gut-unit.xml` | `b1a8b68862803e03a1f0e67e6050c2d82fc3c0b3849c470d09de712b4dcc185b` |
| `c08-adaptive-12c9729/player-manifest.txt` | `9fec81b83df8d70a58395880bcadfdda4a122f5865776efa22c1467a69b84683` |
| `c08-adaptive-12c9729/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `c08-adaptive-prediction/adaptive-headless/receipt.json` | `08a8078c77365c3f6d5f947d4911fd17914064f44c61e7b27b883e8a64c99feb` |
| `c08-adaptive-prediction/adaptive-rendered/receipt.json` | `08a8078c77365c3f6d5f947d4911fd17914064f44c61e7b27b883e8a64c99feb` |
| `c08-adaptive-prediction/adaptive-rendered/sharpsight-65.png` | `98e951a78cccaf3b321f1f1f522c3bad441b2b05b0743139069acdfeb2dc474d` |
| `c08-adaptive-prediction/rank-two-rendered/receipt.json` | `b1babef203543d507589da032f8102738ce00f3a9256e2eb50b45ce8aa291505` |
| `c08-adaptive-prediction/rank-two-rendered/sharpsight-65.png` | `daaa9a2411d0cf99b3c3c6e2a6d60511f30b6da58303a7ebe0553c59a0581b92` |
| `c08-adaptive-prediction/adaptive-dodge-rendered/receipt.json` | `ae64e4cb0dacace6adc1a4f2ca8b3e78800c7de99eb87dade43dd2a2a097ce22` |
| `negative-counterexamples/c08-adaptive-prediction.log` | `54a30e0e5fc8f29581995d68fba9444f994af82ffe72aa2955785f45f2de491f` |
| `adversarial-probes/c08-adaptive.log` | `d5f740dbbc1dcbe9456c42e0e701bdbbf9acde8aad2feac02fe5a4cb96338365` |
