# R12 candidate compatibility check

Codex composed the nine exact R12 review candidates on a detached worktree at `.qa-evidence/R12-writer/composition-worktree`. The verified commit is `5fa6837660e98f5f57cbaec7fc82abaead63491e` with tree `5e872dc01aafa36d7d4a93b4ab6d94aedcff0007` and starting `dev` commit `9a683f4d9644afb751e67b80bd80bdde7abd002c`. The WP23 local identity candidate is already in that base's ancestry. The [R12 review queue](../IMPLEMENTATION_PLAN.md#r12-review-queue) assigns each checkpoint to Antigravity/Gemini at its individual commit and range. Compatibility evidence leaves those review assignments pending.

The only manual source merge was at `09064eab3bd0e9d078db6e63a61264ac253a2746`. It retained both adjacent `CombatKernel.Posting` fields, `glacial_position` and `cinder_offer`. Other source merges used Git's clean result. The worktree is available for comparison during later integration.

## Writer verification

- The exact archive passed pinned Godot `4.7.stable.official.5b4e0cb0f` cold import, **478/478 GUT** with 21,081 assertions, the 281-file Windows Player pack exclusion audit, and an isolated boot. All runtime checks ran serially with isolated profiles and `GODOT_MCP_RUNTIME=off`.
- Three Windows Dev exports repeated their individual headless receipts byte for byte. Glacial Impact dealt one 3 HP collision hit at 61. Cinder Transfer delivered the receiver's one 3.5 HP Burn tick at 121. Rank-three Sharpsight landed its second Bow shot at 72 with the same launch heading and HP result as its individual candidate.
- Reproduce from `git archive 5fa6837660e98f5f57cbaec7fc82abaead63491e` using `tools/import_project.ps1` and `tools/run_gut.ps1` on the pinned Windows toolchain. Export and audit Windows Player with the existing forbidden patterns for Dev fixtures, GUT, MCP, tools and documentation. Use the Windows Dev entries and `creature`, `clear` and `adaptive` arms in the three linked individual handoffs.
- This detached tree supplies compatibility evidence for the initial candidate set. Check the independently reviewed ranges and repeat applicable integration verification before merging into `dev`. Dense shared-host timing, separate native seats for the content fixtures and full-content readiness remain open.

| File under `.qa-evidence/R12-writer/composition-5fa6837/` | SHA-256 |
|---|---|
| `gut.xml` | `3d90bbbc635fe80e918170db5f473d570a860f7fb3f0bea4d007038693774a58` |
| `player-manifest.txt` | `c4564a11cf3e20f6d344ad4bbec2d06ac1b6699703fc39845f37f7422e49c206` |
| `glacial-creature/receipt.json` | `9a36b33f15700bd091adba6446827674605964d6ca0c1d16de8bec7df5ddb927` |
| `cinder-clear/receipt.json` | `6600446c41530cb632afdc294f47d3a90376162c1e0ba40fd69ace356dbca053` |
| `sharpsight-adaptive/receipt.json` | `89dafbd00791466993f063ae1dc9eeda05b5019bbde8099b314c946e22823c47` |

[Glacial Impact](C07-glacial-creature.md#r12-review-handoff) · [Cinder Transfer](C07-cinder-transfer.md#r12-review-handoff) · [Adaptive Prediction](C08-adaptive-prediction.md#r12-review-handoff)

## Independent R12 composition verification (5fa6837)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed revision:** Detached compatibility commit `5fa6837660e98f5f57cbaec7fc82abaead63491e` (including manual merge `09064eab3bd0e9d078db6e63a61264ac253a2746` combining `C07` Glacial Impact creature contacts and Cinder Transfer).
- **Verdict:** **`COMPATIBILITY VERIFIED`** (all 8 isolated R12 `work/*` candidates verified individually and together; no defects).
- **Writer evidence verification:** All 5 tracked digests under `.qa-evidence/R12-writer/composition-5fa6837/` matched on disk.
- **Independent verification performed:**
  - Clean archive of `5fa6837`: cold import passed; full GUT passed **478/478 (21,076 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**281** files); isolated Player boot exited 0 cleanly.
  - Native `Windows Dev` probe repeats on `5fa6837`: `c07_glacial_probe` (`creature` `4953f4bce628...`, `solid` `1b1a321f53ad...`), `c07_cinder_transfer_probe` (`clear` `1cf739a93f66...`, `tangent` `596f2f500052...`), and `c08_sharpsight_probe` (`adaptive` `08a8078c7736...`, `adaptive-dodge` `ae64e4cb0dac...`) all passed and matched their isolated-branch receipts **byte-for-byte**.
  - Independent adversarial composition probe (`adv_r12_composition.gd`, **3/3** checks, 0 script errors): confirmed manual merge `09064ea` preserves both `CombatKernel.Posting` fields (`glacial_position` and `cinder_offer`) simultaneously on a single displacement of a Lingering-2 Chilled + Burning enemy into a living creature (Glacial Impact `3` dmg at `x=26.0` + exact 2 transferred Burn ticks on receiver), confirmed a Glacial Impact kill cleanly chains into a Death Bloom blast (`50 -> 38` HP on bystander), and confirmed coexistence of `PiercingMastery`, `RunAuthority.ARENA_PREPARATION_TICKS`, `Sharpsight` rank 3, and `P16`.
  - **Integration note for `dev`:** A read-only `git merge-tree --write-tree f31f4f0 5fa6837` confirmed `docs/GDS.md`, `src/delivery/starter_combat.gd`, and `src/run/starter_encounter.gd` auto-merge cleanly against `dev` `f31f4f0`, with only a localized content merge point in `src/combat/combat_kernel.gd` (where `dev` updated `VitalExchangeBinding`/`ReprisalRule` ranks 3–4 while `5fa6837` added `bind_death_bloom`, `equip_cinder_transfer`, and `_measure_glacial_impact`). Keep the standard writer integration + retest step when landing onto `dev`.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `composition-5fa6837/gut-unit.xml` | `a0e3f2ca0ca7794834c33a7a305cb1ca4898c52a34b3793d7e9d5a3c96fe4abf` |
| `composition-5fa6837/player-manifest.txt` | `9732a35a7add9827c292bcd6a38c59a07dd26ec4a426c477fb8bfda6eb9afc2b` |
| `composition-5fa6837/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `composition-5fa6837-probes/glacial/creature-headless/receipt.json` | `4953f4bce628bd4f07c879ce488993a183a11bc7f37e2cabc6f5cfeb08116eb7` |
| `composition-5fa6837-probes/cinder/clear-headless/receipt.json` | `1cf739a93f669be6e3723546319e9215f27eb99e31058a15cb38a4f690937932` |
| `composition-5fa6837-probes/adaptive/adaptive-headless/receipt.json` | `08a8078c77365c3f6d5f947d4911fd17914064f44c61e7b27b883e8a64c99feb` |
| `adversarial-probes/composition-5fa6837.log` | `3169cf5a7fe4c60ca3d06d9edc2ba759da273aa8814fda5636d259e78cb4231c` |

## Integration on dev

Codex integrated the eight approved R12 candidates at `8c690f79beed63ec735a208b1c2ce61250eb35fc`. Its parents are the independent review record `932c9f1c19fa8a3dae1a3064f744c14e5e14b9fb` and the reviewed composition `5fa6837660e98f5f57cbaec7fc82abaead63491e`. Git ancestry includes each reviewed source in the R12 queue. The sole conflict in `src/combat/combat_kernel.gd` retained the composition's creature impact measurement and the current instance method for rank-dependent recovery.

A cold archive of the merge on pinned Godot 4.7 passed **486/486 GUT tests, 21,313 assertions**. Windows Player exported, passed the seven-pattern exclusion audit across 281 files and booted its normal entry in an isolated profile. The serial Windows Dev runs used the fixture as the archive's temporary entry and fixed 60 FPS. Each headless and 960×540 rendered receipt matched its R12 independent control by JSON value.

| Fixture | Repeated arms |
|---|---|
| Glacial Impact and Cinder Transfer | creature, solid / clear, tangent |
| Sharpsight | adaptive, adaptive-dodge |
| Vital Exchange, Reprisal Pulse and Fracture | critical, four / mixed, four / four |
| Death Bloom and Lingering Essence | two / 2 |
| Piercing Mastery | aligned |

The native gateway and local identity drivers also reproduced their R12 two-process receipts, including role reversal and the recorded host drain diagnostic. Repeat with `verify_wp25_native_passage.py <dev-exe> <directory> --gateway` and `verify_wp23_local_identity.py <dev-exe> <directory>` on their respective fixture exports. Raw captures, receipts, logs, JUnit and Player audit are in `.qa-evidence/R12-integration/dev-integration-8c690f7-r13/`. The 146-file manifest `evidence.sha256` has SHA-256 `01651bbd41f77acdf60627bce85e090d3d06389350d2e1831e0a6ed301688921`. This internal integration retains the individual package gates and outstanding R13 assignments.
